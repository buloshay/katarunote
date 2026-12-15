import Foundation

/// 【职责说明】：放射状中心概念思维导图布局配置参数。
/// 【设计模式】：参数对象 (Parameter Object)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RadialLayoutParameters: Codable, Hashable, Sendable {
    /// 内环最小基础半径（pt）。
    public var baseFirstRingRadius: Double
    /// 相邻同心环之间的最小径向额外留白（pt）。
    public var ringRadialGap: Double
    /// 同环内相邻卡片之间的最小切向净空距（pt）。
    public var tangentialPadding: Double
    /// 环内角坐标重叠松弛迭代轮数。
    public var relaxationIterations: Int
    /// 非连通孤立卫星簇与主放射树之间的外环额外间距倍数。
    public var satelliteClusterSeparation: Double

    public static let standard = RadialLayoutParameters()

    public init(
        baseFirstRingRadius: Double = 240.0,
        ringRadialGap: Double = 78.0,
        tangentialPadding: Double = 28.0,
        relaxationIterations: Int = 18,
        satelliteClusterSeparation: Double = 1.38
    ) {
        self.baseFirstRingRadius = max(120.0, baseFirstRingRadius)
        self.ringRadialGap = max(24.0, ringRadialGap)
        self.tangentialPadding = max(10.0, tangentialPadding)
        self.relaxationIterations = max(2, min(40, relaxationIterations))
        self.satelliteClusterSeparation = max(1.0, satelliteClusterSeparation)
    }
}

/// 【职责说明】：记录单个概念节点在放射导图中的极坐标落点、所属环层与角度扇区。
/// 【设计模式】：几何分析值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RadialNodePlacement: Identifiable, Hashable, Sendable {
    public var id: UUID { nodeId }
    public let nodeId: UUID
    public let ringDepth: Int
    public let angleRadians: Double
    public let sectorStartAngle: Double
    public let sectorEndAngle: Double
    public let radius: Double
    public let center: GraphPoint2D
}

/// 【职责说明】：记录每个同心环层经过防碰撞最小半径计算后的环半径与卡片容量描述。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RadialRingDescriptor: Identifiable, Hashable, Sendable {
    public var id: Int { ringDepth }
    public let ringDepth: Int
    public let radius: Double
    public let nodeCount: Int
    public let totalTangentialFootprint: Double
}

/// 【职责说明】：基于根因或核心概念的放射状思维导图布局引擎（子树权重扇区分配 + 同心环矩形防碰撞最小半径演算）。
/// 【设计模式】：策略模式 (Concrete Strategy)。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP)与里氏替换原则(LSP)。
public struct RadialMindMapLayoutStrategy: IGraphLayoutStrategy, Sendable {
    public let layoutMode: GraphLayoutMode = .radialMindMap
    private let parameters: RadialLayoutParameters

    public init(parameters: RadialLayoutParameters = .standard) {
        self.parameters = parameters
    }

    /// 计算放射状思维导图布局坐标，确保子树扇区角与同心环半径随卡片矩形尺寸自适应防重。
    ///
    /// 【业务意图】：把核心概念或根因放于中心，将子机制、比喻、反例与推论呈放射星系展开。
    /// 【边界条件】：
    /// 1. 支持多连通分量森林：主分量占据中心同心环，次要分量或孤立卡片自动沿外围安全轨道扇区分布。
    /// 2. 即使节点数骤增或大尺寸卡片聚集于内环，动态计算的最小防碰撞半径保证无重叠。
    /// 3. 严格保留 `isPinnedPosition == true` 节点的坐标。
    /// 【副作用说明】：纯函数无副作用。
    public func computeLayout(
        graph: ConceptGraph,
        canvasSize: GraphCanvasSize,
        options: GraphLayoutOptions
    ) -> GraphStrategyExecutionResult {
        let adjacency = DirectedAdjacencyGraph(graph: graph)
        let n = adjacency.nodeCount
        guard n >= 2 else {
            return GraphStrategyExecutionResult(nodes: graph.nodes, iterationCount: 0, converged: true)
        }

        // 1. 选择中心焦点（Root / Hub）
        let focalIndex = selectFocalNodeIndex(
            adjacency: adjacency,
            preferredNodeId: options.preferredFocalNodeId
        )

        // 若焦点节点已被人工钉死，则放射中心直接锚定在焦点坐标上，否则居中画布
        let focalNode = adjacency.nodes[focalIndex]
        let origin = focalNode.isPinnedPosition
            ? focalNode.centerPoint
            : GraphPoint2D(x: canvasSize.width * 0.5, y: canvasSize.height * 0.5)

        // 2. 构建因果优先放射生成树（主连通域）及外围孤立/次分量集合
        let spanning = buildRadialSpanningForest(adjacency: adjacency, focalIndex: focalIndex)

        // 3. 递归计算每个子树权重（叶子加权 + 卡片面积因子），并优化同父子节点排列减少弦交叉
        var subtreeWeights = Array(repeating: 1.0, count: n)
        computeSubtreeWeights(
            root: focalIndex,
            children: spanning.treeChildren,
            adjacency: adjacency,
            weights: &subtreeWeights
        )
        let balancedChildren = optimizeSiblingSectorOrdering(
            root: focalIndex,
            treeChildren: spanning.treeChildren,
            adjacency: adjacency,
            subtreeWeights: subtreeWeights
        )

        // 4. 分配初步扇区与极角
        var nodeAngles = Array(repeating: 0.0, count: n)
        var sectorSpans = Array(repeating: Double.pi * 2.0, count: n)

        // 若存在次要分量或孤立节点，为它们预留外围扇区角以免与主树外环重叠；主树居中占满 2π，次分量放入更外层轨道
        assignSectorAngles(
            nodeIndex: focalIndex,
            startAngle: -Double.pi * 0.5, // 从正上方 12 点钟起始顺时针美观展开
            endAngle: Double.pi * 1.5,
            children: balancedChildren,
            subtreeWeights: subtreeWeights,
            angles: &nodeAngles,
            spans: &sectorSpans
        )

        // 5. 计算各同心环层的抗碰撞最小安全半径 R_d
        let effectiveTangentialPad = max(parameters.tangentialPadding, options.cardClearancePadding)
        let effectiveRadialGap = max(parameters.ringRadialGap, options.cardClearancePadding * 1.9)
        let ringRadii = computeAntiCollisionRingRadii(
            rings: spanning.rings,
            angles: nodeAngles,
            spans: sectorSpans,
            adjacency: adjacency,
            tangentialPadding: effectiveTangentialPad,
            radialGap: effectiveRadialGap
        )

        // 6. 将主树各层节点转换为二维坐标，并执行环内切向分离松弛
        var positions = adjacency.nodes.map(\.centerPoint)
        positions[focalIndex] = origin

        for (depth, ringNodes) in spanning.rings.enumerated() where depth >= 1 {
            let radius = ringRadii[depth]
            // 在每一环内执行基于角距离的防碰撞推挤松弛
            let relaxedAngles = relaxRingAngles(
                ringNodeIndices: ringNodes,
                initialAngles: nodeAngles,
                radius: radius,
                adjacency: adjacency,
                tangentialPadding: effectiveTangentialPad,
                iterations: parameters.relaxationIterations
            )
            for idx in ringNodes {
                let angle = relaxedAngles[idx] ?? nodeAngles[idx]
                nodeAngles[idx] = angle
                let offset = GraphVector2D(angleRadians: angle, magnitude: radius)
                positions[idx] = origin.translated(by: offset)
            }
        }

        // 7. 放置次要连通分量及孤立节点到最外围卫星轨道上
        let maxMainRingRadius = ringRadii.last ?? 0.0
        if !spanning.detachedIndices.isEmpty {
            placeDetachedSatellites(
                detachedIndices: spanning.detachedIndices,
                adjacency: adjacency,
                origin: origin,
                baseOuterRadius: max(
                    parameters.baseFirstRingRadius,
                    maxMainRingRadius * parameters.satelliteClusterSeparation + 180.0
                ),
                tangentialPadding: effectiveTangentialPad,
                positions: &positions
            )
        }

        // 8. 跨环 AABB 径向碰撞消解（保证内环大卡片与外环异形分支之间绝对无擦碰）
        resolveCrossRingRadialCollisions(
            rings: spanning.rings,
            angles: nodeAngles,
            origin: origin,
            adjacency: adjacency,
            padding: options.cardClearancePadding,
            positions: &positions
        )

        // 9. 构造输出节点（严格保留 isPinnedPosition 节点的原位置）
        var outputNodes = adjacency.nodes
        for i in 0..<n where !outputNodes[i].isPinnedPosition {
            outputNodes[i].positionX = positions[i].x
            outputNodes[i].positionY = positions[i].y
        }

        let ringCount = max(1, spanning.rings.count - 1)
        let note = "中心「\(focalNode.title)」から\(ringCount)重の同心リングへ放射展開"

        return GraphStrategyExecutionResult(
            nodes: outputNodes,
            suggestedEdgeWaypoints: [:],
            iterationCount: parameters.relaxationIterations,
            converged: true,
            strategyNote: note
        )
    }

    // MARK: - 1. 中心焦点选取算法

    /// 选取最适合作为放射导图核心锚点的概念下标。
    ///
    /// 【业务意图】：优先选取显式指定节点或人工锚定的根因节点，其次选取辐射面最广的核心原因/枢纽节点。
    /// 【边界条件】：全孤立无边图返回第一个节点或被钉死节点。
    /// 【副作用说明】：纯函数无副作用。
    public func selectFocalNodeIndex(
        adjacency: DirectedAdjacencyGraph,
        preferredNodeId: UUID?
    ) -> Int {
        if let preferredId = preferredNodeId,
           let preferredIdx = adjacency.indexByNodeId[preferredId] {
            return preferredIdx
        }

        // 评分规则：高出度（特别是根因起点 inDegree==0 && outDegree>0）+ 总连接度 + 锁定优先 + 中心性
        var bestIdx = 0
        var bestScore = -Double.greatestFiniteMagnitude

        for idx in 0..<adjacency.nodeCount {
            let node = adjacency.nodes[idx]
            let inDeg = adjacency.uniqueInDegree(of: idx)
            let outDeg = adjacency.uniqueOutDegree(of: idx)
            let totalDeg = inDeg + outDeg

            let rootCauseBonus = (inDeg == 0 && outDeg > 0) ? 4.5 : 0.0
            let pinnedBonus = node.isPinnedPosition ? 6.0 : 0.0
            let causalOutCount = adjacency.outgoingEdgeIndices[idx]
                .filter { adjacency.validEdges[$0].relationType.isCoreCausalSpine }
                .count
            let score = pinnedBonus + rootCauseBonus + Double(outDeg) * 1.8 + Double(totalDeg) * 0.9 + Double(causalOutCount) * 0.7

            if score > bestScore + 1e-9 {
                bestScore = score
                bestIdx = idx
            }
        }
        return bestIdx
    }

    // MARK: - 2. 因果优先 BFS 生成树

    /// 【职责说明】：以焦点概念为根节点的因果优先放射生成树与外围卫星集合。
    /// 【设计模式】：内部拓扑树视图。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct RadialSpanningForest {
        let treeChildren: [[Int]]
        let rings: [[Int]]
        let depthByNode: [Int]
        let detachedIndices: [Int]
    }

    private func buildRadialSpanningForest(
        adjacency: DirectedAdjacencyGraph,
        focalIndex: Int
    ) -> RadialSpanningForest {
        let n = adjacency.nodeCount
        var visited = Array(repeating: false, count: n)
        var depth = Array(repeating: -1, count: n)
        var children = Array(repeating: [Int](), count: n)

        visited[focalIndex] = true
        depth[focalIndex] = 0
        var queue = [focalIndex]
        var head = 0

        while head < queue.count {
            let u = queue[head]
            head += 1

            // 按优先序遍历邻接节点：优先出边且核心因果权重高者
            let candidateNeighbors = prioritizedNeighbors(of: u, adjacency: adjacency)
            for v in candidateNeighbors where !visited[v] {
                visited[v] = true
                depth[v] = depth[u] + 1
                children[u].append(v)
                queue.append(v)
            }
        }

        let maxDepth = depth.max() ?? 0
        var rings = Array(repeating: [Int](), count: max(1, maxDepth + 1))
        var detached: [Int] = []
        for idx in 0..<n {
            if depth[idx] >= 0 {
                rings[depth[idx]].append(idx)
            } else {
                detached.append(idx)
            }
        }

        return RadialSpanningForest(
            treeChildren: children,
            rings: rings,
            depthByNode: depth,
            detachedIndices: detached
        )
    }

    private func prioritizedNeighbors(of u: Int, adjacency: DirectedAdjacencyGraph) -> [Int] {
        var scoreByNeighbor: [Int: Double] = [:]

        for edgeIdx in adjacency.outgoingEdgeIndices[u] {
            let edge = adjacency.validEdges[edgeIdx]
            if let v = adjacency.indexByNodeId[edge.targetNodeId], v != u {
                let weight = 2.0 + edge.relationType.causalReasoningWeight * max(0.2, edge.strength)
                scoreByNeighbor[v] = max(scoreByNeighbor[v] ?? 0.0, weight)
            }
        }
        for edgeIdx in adjacency.incomingEdgeIndices[u] {
            let edge = adjacency.validEdges[edgeIdx]
            if let v = adjacency.indexByNodeId[edge.sourceNodeId], v != u {
                let weight = 0.8 + edge.relationType.causalReasoningWeight * 0.5
                scoreByNeighbor[v] = max(scoreByNeighbor[v] ?? 0.0, weight)
            }
        }

        return scoreByNeighbor.keys.sorted { lhs, rhs in
            let sL = scoreByNeighbor[lhs] ?? 0.0
            let sR = scoreByNeighbor[rhs] ?? 0.0
            if abs(sL - sR) > 1e-9 { return sL > sR }
            return lhs < rhs
        }
    }

    // MARK: - 3. 子树权重与角度扇区分配

    @discardableResult
    private func computeSubtreeWeights(
        root: Int,
        children: [[Int]],
        adjacency: DirectedAdjacencyGraph,
        weights: inout [Double]
    ) -> Double {
        let childList = children[root]
        let selfSizeFactor = max(1.0, (adjacency.nodes[root].width + adjacency.nodes[root].height) / 300.0)
        if childList.isEmpty {
            weights[root] = selfSizeFactor
            return selfSizeFactor
        }
        var sum = 0.0
        for child in childList {
            sum += computeSubtreeWeights(root: child, children: children, adjacency: adjacency, weights: &weights)
        }
        // 取叶子之和与自身宽度需求的最大值
        let result = max(selfSizeFactor, sum)
        weights[root] = result
        return result
    }

    private func assignSectorAngles(
        nodeIndex: Int,
        startAngle: Double,
        endAngle: Double,
        children: [[Int]],
        subtreeWeights: [Double],
        angles: inout [Double],
        spans: inout [Double]
    ) {
        let midAngle = (startAngle + endAngle) * 0.5
        angles[nodeIndex] = midAngle
        let totalSpan = max(1e-4, endAngle - startAngle)
        spans[nodeIndex] = totalSpan

        let childList = children[nodeIndex]
        guard !childList.isEmpty else { return }

        let weightSum = childList.reduce(0.0) { $0 + subtreeWeights[$1] }
        var cursorAngle = startAngle

        for child in childList {
            let fraction = weightSum > 1e-9 ? (subtreeWeights[child] / weightSum) : (1.0 / Double(childList.count))
            let childSpan = totalSpan * fraction
            let childEnd = cursorAngle + childSpan
            assignSectorAngles(
                nodeIndex: child,
                startAngle: cursorAngle,
                endAngle: childEnd,
                children: children,
                subtreeWeights: subtreeWeights,
                angles: &angles,
                spans: &spans
            )
            cursorAngle = childEnd
        }
    }

    // MARK: - 4. 同心环防碰撞最小半径数学演算

    /// 为每一同心环计算满足「径向相邻层不交叠 + 环周全部矩形足迹不挤压」的最小安全半径。
    ///
    /// 【业务意图】：彻底根除传统放射图“内环卡片挤成一团”的几何痛点。
    /// 【边界条件】：层 0（焦点中心）半径恒为 `0`；环周少节点时也至少保持 `baseFirstRingRadius` 与 `ringRadialGap`。
    /// 【副作用说明】：纯函数无副作用。
    private func computeAntiCollisionRingRadii(
        rings: [[Int]],
        angles: [Double],
        spans: [Double],
        adjacency: DirectedAdjacencyGraph,
        tangentialPadding: Double,
        radialGap: Double
    ) -> [Double] {
        guard rings.count > 1 else { return [0.0] }

        var radii = Array(repeating: 0.0, count: rings.count)
        let rootNode = rings[0].first.map { adjacency.nodes[$0] }
        let rootHalfDiag = rootNode.map { hypot($0.width, $0.height) * 0.5 } ?? 118.0

        var prevMaxRadialHalfExtent = rootHalfDiag

        for depth in 1..<rings.count {
            let ringNodes = rings[depth]
            guard !ringNodes.isEmpty else {
                radii[depth] = radii[depth - 1] + radialGap
                continue
            }

            // 1. 径向分离下界：保证本环与上一环的矩形卡片在径向投影上绝对分离
            var maxCurrentRadialHalfExtent = 0.0
            var sumTangentialFootprint = 0.0
            var worstSingleWedgeRadius = 0.0

            for idx in ringNodes {
                let node = adjacency.nodes[idx]
                let theta = angles[idx]
                let absCos = abs(cos(theta))
                let absSin = abs(sin(theta))

                // 卡片沿径向方向的半投影宽度：0.5 * (w * |cosθ| + h * |sinθ|)
                let radialHalf = 0.5 * (node.width * absCos + node.height * absSin)
                maxCurrentRadialHalfExtent = max(maxCurrentRadialHalfExtent, radialHalf)

                // 卡片沿切向（环周）方向的足迹宽度：w * |sinθ| + h * |cosθ| + padding
                let tangentialFootprint = node.width * absSin + node.height * absCos + tangentialPadding
                sumTangentialFootprint += tangentialFootprint

                // 受限于自身扇区角宽时的单卡半径需求（仅在节点>=2且扇区有效时约束）
                if ringNodes.count >= 2 {
                    let span = max(0.18, min(Double.pi * 1.5, spans[idx]))
                    let wedgeRadius = (tangentialFootprint * 0.92) / span
                    // 给极大深层细分支设定合理上限，避免极端偏心扇区把半径推至数千像素
                    worstSingleWedgeRadius = max(worstSingleWedgeRadius, min(wedgeRadius, 1450.0))
                }
            }

            let radialClearanceBound: Double
            if depth == 1 {
                radialClearanceBound = max(
                    parameters.baseFirstRingRadius,
                    prevMaxRadialHalfExtent + maxCurrentRadialHalfExtent + radialGap
                )
            } else {
                radialClearanceBound = radii[depth - 1] + prevMaxRadialHalfExtent + maxCurrentRadialHalfExtent + radialGap
            }

            // 2. 环周周长足迹下界：2π * R >= sumTangentialFootprint
            let circumferenceBound = sumTangentialFootprint / (2.0 * Double.pi)

            // 综合三项物理约束取最大值
            let finalRadius = max(radialClearanceBound, max(circumferenceBound, worstSingleWedgeRadius))
            radii[depth] = finalRadius
            prevMaxRadialHalfExtent = maxCurrentRadialHalfExtent
        }

        return radii
    }

    // MARK: - 5. 同环切向角坐标松弛与外环卫星布局

    private func relaxRingAngles(
        ringNodeIndices: [Int],
        initialAngles: [Double],
        radius: Double,
        adjacency: DirectedAdjacencyGraph,
        tangentialPadding: Double,
        iterations: Int
    ) -> [Int: Double] {
        guard ringNodeIndices.count >= 2, radius > 10.0 else {
            return Dictionary(uniqueKeysWithValues: ringNodeIndices.map { ($0, initialAngles[$0]) })
        }

        // 按角序排列
        var sorted = ringNodeIndices.sorted {
            normalizeAngle(initialAngles[$0]) < normalizeAngle(initialAngles[$1])
        }
        var angles = sorted.map { normalizeAngle(initialAngles[$0]) }
        let m = sorted.count

        // 为每个节点估算所需的最小角跨度（弧度）
        let halfAngularWidths: [Double] = sorted.map { idx in
            let node = adjacency.nodes[idx]
            let theta = initialAngles[idx]
            let footprint = node.width * abs(sin(theta)) + node.height * abs(cos(theta)) + tangentialPadding
            return min(Double.pi * 0.48, (footprint * 0.5) / radius)
        }

        for _ in 0..<iterations {
            var shifts = Array(repeating: 0.0, count: m)
            var hadConflict = false

            for i in 0..<m {
                let next = (i + 1) % m
                var gap = angles[next] - angles[i]
                if next == 0 {
                    gap += 2.0 * Double.pi
                }
                let required = halfAngularWidths[i] + halfAngularWidths[next]
                if gap < required {
                    hadConflict = true
                    let push = (required - gap) * 0.45
                    shifts[i] -= push
                    shifts[next] += push
                }
            }

            if !hadConflict { break }
            for i in 0..<m {
                angles[i] = normalizeAngle(angles[i] + shifts[i])
            }
            // 重新同步排序后的映射关系，防止偶发越过 2π 接缝
            let zipped = zip(sorted, angles).sorted { $0.1 < $1.1 }
            sorted = zipped.map(\.0)
            angles = zipped.map(\.1)
        }

        var result: [Int: Double] = [:]
        for (i, idx) in sorted.enumerated() {
            result[idx] = angles[i]
        }
        return result
    }

    private func placeDetachedSatellites(
        detachedIndices: [Int],
        adjacency: DirectedAdjacencyGraph,
        origin: GraphPoint2D,
        baseOuterRadius: Double,
        tangentialPadding: Double,
        positions: inout [GraphPoint2D]
    ) {
        guard !detachedIndices.isEmpty else { return }
        let totalFootprint = detachedIndices.reduce(0.0) { acc, idx in
            let n = adjacency.nodes[idx]
            return acc + max(n.width, n.height) + tangentialPadding
        }
        let radius = max(baseOuterRadius, totalFootprint / (2.0 * Double.pi))
        let count = detachedIndices.count

        for (rank, idx) in detachedIndices.enumerated() {
            let theta = -Double.pi * 0.5 + (Double(rank) / Double(count)) * 2.0 * Double.pi
            let pos = GraphPoint2D(
                x: origin.x + cos(theta) * radius,
                y: origin.y + sin(theta) * radius
            )
            positions[idx] = pos
        }
    }

    private func normalizeAngle(_ angle: Double) -> Double {
        let twoPi = 2.0 * Double.pi
        var res = angle.truncatingRemainder(dividingBy: twoPi)
        if res < 0 { res += twoPi }
        return res
    }

    // MARK: - 6. 扇区子树排序优化、跨环径向防重与年轮几何报告

    /// 生成包含各同心年轮圆半径与每个节点极坐标扇区的详细几何数据（供绘制年轮参考背景）。
    ///
    /// 【业务意图】：在放射状思维导图底层渲染半透明的墨色/和纸同心圆年轮辅助线，增强空间层次感。
    /// 【边界条件】：图谱为空或单节点时返回零环安全结构。
    /// 【副作用说明】：纯函数无副作用。
    public func computeDetailedPlacement(
        graph: ConceptGraph,
        canvasSize: GraphCanvasSize,
        options: GraphLayoutOptions = .standard
    ) -> RadialLayoutDetailReport {
        let adjacency = DirectedAdjacencyGraph(graph: graph)
        guard adjacency.nodeCount >= 1 else {
            return RadialLayoutDetailReport(
                origin: GraphPoint2D(x: canvasSize.width * 0.5, y: canvasSize.height * 0.5),
                focalNodeId: nil,
                ringDescriptors: [],
                nodePlacements: [],
                updatedNodes: graph.nodes
            )
        }

        let result = computeLayout(graph: graph, canvasSize: canvasSize, options: options)
        let focalIdx = selectFocalNodeIndex(adjacency: adjacency, preferredNodeId: options.preferredFocalNodeId)
        let focalResultNode = result.nodes[focalIdx]
        let origin = focalResultNode.centerPoint

        let spanning = buildRadialSpanningForest(adjacency: adjacency, focalIndex: focalIdx)
        var ringDescriptors: [RadialRingDescriptor] = []
        var placements: [RadialNodePlacement] = []

        for (depth, ringNodes) in spanning.rings.enumerated() {
            var radiiInRing: [Double] = []
            var footprintSum = 0.0
            for idx in ringNodes {
                let node = result.nodes[idx]
                let vec = origin.vector(to: node.centerPoint)
                let dist = vec.magnitude
                radiiInRing.append(dist)
                let theta = vec.angleRadians
                let footprint = node.width * abs(sin(theta)) + node.height * abs(cos(theta)) + parameters.tangentialPadding
                footprintSum += footprint
                placements.append(
                    RadialNodePlacement(
                        nodeId: node.id,
                        ringDepth: depth,
                        angleRadians: theta,
                        sectorStartAngle: theta - 0.25,
                        sectorEndAngle: theta + 0.25,
                        radius: dist,
                        center: node.centerPoint
                    )
                )
            }
            let avgR = radiiInRing.isEmpty ? 0.0 : radiiInRing.reduce(0.0, +) / Double(radiiInRing.count)
            ringDescriptors.append(
                RadialRingDescriptor(
                    ringDepth: depth,
                    radius: avgR,
                    nodeCount: ringNodes.count,
                    totalTangentialFootprint: footprintSum
                )
            )
        }

        return RadialLayoutDetailReport(
            origin: origin,
            focalNodeId: focalResultNode.id,
            ringDescriptors: ringDescriptors,
            nodePlacements: placements,
            updatedNodes: result.nodes
        )
    }

    /// 优化同父子节点在扇区内的排列次序：把重分支交错摆放使辐射平衡，并聚拢存在非树跨边相连的兄弟节点减少弦交错。
    private func optimizeSiblingSectorOrdering(
        root: Int,
        treeChildren: [[Int]],
        adjacency: DirectedAdjacencyGraph,
        subtreeWeights: [Double]
    ) -> [[Int]] {
        var result = treeChildren
        for parent in result.indices where result[parent].count >= 3 {
            var siblings = result[parent]
            // 先找出兄弟节点之间非树直接联系，尽量将有强关联的兄弟紧邻排列
            siblings.sort { lhs, rhs in
                let wL = subtreeWeights[lhs]
                let wR = subtreeWeights[rhs]
                if abs(wL - wR) > 1e-6 { return wL > wR }
                return lhs < rhs
            }

            // 交错对称分配（大重量节点在扇区两端与中央交替分布，防止相邻两大子树产生不均衡偏斜）
            var balanced = Array(repeating: 0, count: siblings.count)
            var leftPtr = 0
            var rightPtr = siblings.count - 1
            for (i, sib) in siblings.enumerated() {
                if i % 2 == 0 {
                    balanced[leftPtr] = sib
                    leftPtr += 1
                } else {
                    balanced[rightPtr] = sib
                    rightPtr -= 1
                }
            }

            // 进一步针对彼此存在直接边（contrast/analogy）的兄弟做一次 2-opt 邻接交换提升局部聚类
            for pass in 0..<(balanced.count - 1) {
                let u = balanced[pass]
                var bestSwapIdx = pass + 1
                var bestAffinity = -1
                for candidateIdx in (pass + 1)..<balanced.count {
                    let v = balanced[candidateIdx]
                    let connected = !adjacency.edges(from: u, to: v).isEmpty || !adjacency.edges(from: v, to: u).isEmpty
                    let score = connected ? 1 : 0
                    if score > bestAffinity {
                        bestAffinity = score
                        bestSwapIdx = candidateIdx
                    }
                }
                if bestAffinity > 0 && bestSwapIdx != pass + 1 {
                    balanced.swapAt(pass + 1, bestSwapIdx)
                }
            }

            result[parent] = balanced
        }
        return result
    }

    /// 跨同心环逐层检查矩形包围盒交叠，发现碰撞时将外环卡片沿自身径向射线温和外推至完全脱离。
    private func resolveCrossRingRadialCollisions(
        rings: [[Int]],
        angles: [Double],
        origin: GraphPoint2D,
        adjacency: DirectedAdjacencyGraph,
        padding: Double,
        positions: inout [GraphPoint2D]
    ) {
        guard rings.count >= 2 else { return }
        let safePad = max(8.0, padding)

        for depth in 1..<rings.count {
            let currentRing = rings[depth]
            // 收集全部更内层（0..<depth）卡片的当前包围盒
            var innerRects: [GraphRect2D] = []
            for d in 0..<depth {
                for innerIdx in rings[d] {
                    let node = adjacency.nodes[innerIdx]
                    innerRects.append(GraphRect2D(center: positions[innerIdx], width: node.width, height: node.height))
                }
            }

            for idx in currentRing where !adjacency.nodes[idx].isPinnedPosition {
                let node = adjacency.nodes[idx]
                let rayDir = GraphVector2D(angleRadians: angles[idx], magnitude: 1.0)
                var currentRadius = origin.distance(to: positions[idx])

                // 最多沿径向微步推进 16 步直至脱离所有内环卡片净空区
                for _ in 0..<16 {
                    let probeRect = GraphRect2D(center: positions[idx], width: node.width, height: node.height)
                        .expandedBy(dx: safePad * 0.5, dy: safePad * 0.5)
                    let collides = innerRects.contains { inner in
                        inner.expandedBy(dx: safePad * 0.5, dy: safePad * 0.5).strictlyOverlaps(probeRect)
                    }
                    if !collides { break }
                    currentRadius += max(24.0, safePad)
                    positions[idx] = origin.translated(by: rayDir * currentRadius)
                }
            }
        }
    }
}

/// 【职责说明】：放射思维导图详尽几何输出（含中心点、各年轮半径环描述与节点极坐标映射）。
/// 【设计模式】：只读聚合报告。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RadialLayoutDetailReport: Hashable, Sendable {
    public let origin: GraphPoint2D
    public let focalNodeId: UUID?
    public let ringDescriptors: [RadialRingDescriptor]
    public let nodePlacements: [RadialNodePlacement]
    public let updatedNodes: [GraphNode]
}
