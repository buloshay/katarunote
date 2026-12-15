import Foundation

/// 【职责说明】：力导向布局退火与力学超参数配置模型。
/// 【设计模式】：参数对象 (Configuration Object)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)。
public struct ForceDirectedParameters: Codable, Hashable, Sendable {
    /// 最大退火迭代步数。
    public var maxIterations: Int
    /// 收敛判定阈值（平均单步位移低于此像素即提前停机）。
    public var convergenceDisplacementThreshold: Double
    /// 理想弹簧尺度倍增系数。
    public var idealDistanceMultiplier: Double
    /// 居中引力强度（防止孤立分量漂移）。
    public var centerGravityStrength: Double
    /// 矩形卡片碰撞斥力增益系数。
    public var boxRepulsionGain: Double
    /// 因果边纵向轻度导向偏置（让原因略高于结果，保持可读性）。
    public var causalVerticalBias: Double
    /// 同分组（`groupLabel`）内部凝聚引力系数。
    public var groupCohesionStrength: Double
    /// 启用 Barnes-Hut 四叉树远场加速的节点阈值。
    public var barnesHutNodeThreshold: Int
    /// Barnes-Hut 近似展开角度阈值 `theta`。
    public var barnesHutTheta: Double
    /// 初始退火温度相对于理想距离的比例。
    public var initialTemperatureRatio: Double

    public static let standard = ForceDirectedParameters()

    public init(
        maxIterations: Int = 140,
        convergenceDisplacementThreshold: Double = 0.45,
        idealDistanceMultiplier: Double = 1.28,
        centerGravityStrength: Double = 0.085,
        boxRepulsionGain: Double = 2.4,
        causalVerticalBias: Double = 0.14,
        groupCohesionStrength: Double = 0.06,
        barnesHutNodeThreshold: Int = 72,
        barnesHutTheta: Double = 0.72,
        initialTemperatureRatio: Double = 0.55
    ) {
        self.maxIterations = max(20, min(400, maxIterations))
        self.convergenceDisplacementThreshold = max(0.05, convergenceDisplacementThreshold)
        self.idealDistanceMultiplier = max(0.5, idealDistanceMultiplier)
        self.centerGravityStrength = max(0.0, centerGravityStrength)
        self.boxRepulsionGain = max(0.5, boxRepulsionGain)
        self.causalVerticalBias = max(0.0, causalVerticalBias)
        self.groupCohesionStrength = max(0.0, groupCohesionStrength)
        self.barnesHutNodeThreshold = max(24, barnesHutNodeThreshold)
        self.barnesHutTheta = max(0.3, min(1.2, barnesHutTheta))
        self.initialTemperatureRatio = max(0.1, min(1.5, initialTemperatureRatio))
    }
}

/// 【职责说明】：记录力导向算法每阶段退火的能量与位移轨迹（用于调试与性能验证）。
/// 【设计模式】：只读诊断遥测对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ForceAnnealingSnapshot: Hashable, Sendable {
    public let iteration: Int
    public let temperature: Double
    public let meanDisplacement: Double
    public let maxDisplacement: Double
    public let activeOverlapCount: Int
}

/// 【职责说明】：实现带矩形卡片碰撞排斥、GEM 震荡阻尼、Barnes-Hut 加速与退火降温的 Fruchterman-Reingold 力导向布局策略。
/// 【设计模式】：策略模式 (Concrete Strategy)。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP)与里氏替换原则(LSP)，严格保护 `isPinnedPosition` 节点不动。
public struct ForceDirectedLayoutStrategy: IGraphLayoutStrategy, Sendable {
    public let layoutMode: GraphLayoutMode = .forceDirected
    private let parameters: ForceDirectedParameters
    private let topologyAnalyzer: any IGraphTopologyAnalyzer

    public init(
        parameters: ForceDirectedParameters = .standard,
        topologyAnalyzer: any IGraphTopologyAnalyzer = GraphTopologyAnalyzer()
    ) {
        self.parameters = parameters
        self.topologyAnalyzer = topologyAnalyzer
    }

    /// 执行融合矩形防重叠力场与自适应退火的 Fruchterman-Reingold 布局演算。
    ///
    /// 【业务意图】：使相关概念自然聚拢、跨概念距离均衡且卡片矩形彼此不压盖。
    /// 【边界条件】：
    /// 1. `isPinnedPosition == true` 的节点在整轮演化中保持原始坐标完全不动。
    /// 2. 初始堆叠或重合节点先按黄金螺旋展开，避免零距离导致斥力奇异。
    /// 3. 不连通子图先做分离分量预安置，并通过温和的中心引力牵引回视觉焦点。
    /// 【副作用说明】：纯函数无副作用，返回新坐标节点列表及收敛统计。
    public func computeLayout(
        graph: ConceptGraph,
        canvasSize: GraphCanvasSize,
        options: GraphLayoutOptions
    ) -> GraphStrategyExecutionResult {
        simulateWithTelemetry(
            graph: graph,
            canvasSize: canvasSize,
            options: options,
            recordSnapshots: false
        ).strategyResult
    }

    /// 执行力导向布局并采集完整退火能量轨迹快照，供测试断言收敛性及性能调优。
    ///
    /// 【业务意图】：验证降温曲线平滑单调下降且碰撞数目持续趋近于零。
    /// 【边界条件】：单节点或空图快速返回零迭代轨迹。
    /// 【副作用说明】：纯函数无副作用。
    public func simulateWithTelemetry(
        graph: ConceptGraph,
        canvasSize: GraphCanvasSize,
        options: GraphLayoutOptions = .standard,
        recordSnapshots: Bool = true
    ) -> ForceLayoutTelemetryReport {
        let adjacency = DirectedAdjacencyGraph(graph: graph)
        let n = adjacency.nodeCount
        guard n >= 2 else {
            let trivial = GraphStrategyExecutionResult(nodes: graph.nodes, iterationCount: 0, converged: true)
            return ForceLayoutTelemetryReport(strategyResult: trivial, snapshots: [])
        }

        // 1. 准备可扩展的模拟节点状态
        let canvasCenter = computeAnchorCenter(nodes: adjacency.nodes, canvasSize: canvasSize)
        var positions = initializeDeterministicPositions(
            adjacency: adjacency,
            canvasCenter: canvasCenter,
            canvasSize: canvasSize,
            padding: options.cardClearancePadding
        )

        let pinnedFlags = adjacency.nodes.map(\.isPinnedPosition)
        let cardWidths = adjacency.nodes.map(\.width)
        let cardHeights = adjacency.nodes.map(\.height)

        // 计算考虑卡片尺寸后的理想弹簧长度 k
        let avgCardDiag = adjacency.nodes.reduce(0.0) { $0 + hypot($1.width, $1.height) } / Double(n)
        let effectiveArea = max(
            canvasSize.width * canvasSize.height,
            Double(n) * (avgCardDiag + options.cardClearancePadding) * (avgCardDiag + options.cardClearancePadding) * 2.2
        )
        let rawK = sqrt(effectiveArea / Double(n)) * parameters.idealDistanceMultiplier
        let optimalK = max(avgCardDiag * 1.18 + options.cardClearancePadding, rawK)

        // 预提取有效无向/有向连接对（合并平行边权重）
        let springEdges = buildWeightedSpringEdges(adjacency: adjacency)
        let groupBuckets = buildGroupBuckets(adjacency: adjacency, enabled: options.clusterByGroupLabel)

        // GEM 局部震荡阻尼记忆：跟踪上一步速度方向以抑制来回打摆
        var previousSteps = Array(repeating: GraphVector2D.zero, count: n)
        var localImpulseGain = Array(repeating: 1.0, count: n)

        let initialTemp = max(80.0, optimalK * parameters.initialTemperatureRatio)
        let maxIterations = parameters.maxIterations
        var currentTemp = initialTemp
        var completedIterations = 0
        var didConverge = false
        var snapshots: [ForceAnnealingSnapshot] = []

        // 2. 主退火迭代循环
        for iter in 0..<maxIterations {
            completedIterations = iter + 1
            let progress = Double(iter) / Double(max(1, maxIterations - 1))
            var forces = Array(repeating: GraphVector2D.zero, count: n)

            // 2a. 节点间长程点斥力（小规模全对精确 / 大规模 Barnes-Hut 四叉树近似）
            if n <= parameters.barnesHutNodeThreshold {
                accumulateExactPairwiseRepulsion(
                    positions: positions,
                    optimalK: optimalK,
                    into: &forces
                )
            } else {
                accumulateBarnesHutRepulsion(
                    nodes: adjacency.nodes,
                    positions: positions,
                    optimalK: optimalK,
                    into: &forces
                )
            }

            // 2b. 矩形卡片包围盒各向异性防重叠斥力（即使远场不重，近场也保证不重叠）
            accumulateRectangularCollisionRepulsion(
                positions: positions,
                widths: cardWidths,
                heights: cardHeights,
                padding: options.cardClearancePadding,
                gain: parameters.boxRepulsionGain * (0.85 + 0.55 * progress),
                into: &forces
            )

            // 2c. 边弹簧引力 + 因果微弱垂直极性牵引
            accumulateEdgeAttractions(
                edges: springEdges,
                positions: positions,
                widths: cardWidths,
                heights: cardHeights,
                optimalK: optimalK,
                padding: options.cardClearancePadding,
                causalBias: parameters.causalVerticalBias,
                into: &forces
            )

            // 2d. 同标签分组凝聚引力
            if !groupBuckets.isEmpty && parameters.groupCohesionStrength > 0.0 {
                accumulateGroupCohesion(
                    buckets: groupBuckets,
                    positions: positions,
                    strength: parameters.groupCohesionStrength,
                    into: &forces
                )
            }

            // 2e. 中心引力与画布长宽比平衡约束（牵引不连通群岛，同时控制竖直/水平过长形变）
            let gravityScale = parameters.centerGravityStrength * (1.0 - 0.35 * progress)
            let aspectBalanceX = canvasSize.width >= canvasSize.height ? 0.85 : 1.15
            let aspectBalanceY = canvasSize.height >= canvasSize.width ? 0.85 : 1.15
            for i in 0..<n where !pinnedFlags[i] {
                let toCenter = positions[i].vector(to: canvasCenter)
                let dist = toCenter.magnitude
                if dist > optimalK * 0.6 {
                    forces[i].dx += toCenter.dx * gravityScale * aspectBalanceX
                    forces[i].dy += toCenter.dy * gravityScale * aspectBalanceY
                }
            }

            // 2f. 应用带 GEM 震荡检测与退火温度限幅的位移更新
            var totalDisplacement = 0.0
            var maxDispThisIter = 0.0
            var movableCount = 0

            for i in 0..<n where !pinnedFlags[i] {
                movableCount += 1
                let rawForce = forces[i]
                let forceMag = rawForce.magnitude
                guard forceMag > 1e-6 else { continue }

                let dir = rawForce.normalized()
                let prev = previousSteps[i]
                if prev.magnitudeSquared > 1e-4 {
                    let cosAngle = dir.dot(prev.normalized())
                    if cosAngle < -0.55 {
                        // 检测到方向剧烈反转震荡，主动衰减局部步长
                        localImpulseGain[i] = max(0.22, localImpulseGain[i] * 0.65)
                    } else if cosAngle > 0.72 {
                        // 稳定顺畅移动时适度恢复步长
                        localImpulseGain[i] = min(1.25, localImpulseGain[i] * 1.08)
                    } else {
                        localImpulseGain[i] = 0.92 * localImpulseGain[i] + 0.08
                    }
                }

                let stepLength = min(forceMag * 0.38, currentTemp * localImpulseGain[i])
                let step = dir * stepLength
                positions[i] = positions[i].translated(by: step)
                previousSteps[i] = step
                totalDisplacement += step.magnitude
                maxDispThisIter = max(maxDispThisIter, step.magnitude)
            }

            let meanDisp = movableCount > 0 ? (totalDisplacement / Double(movableCount)) : 0.0
            if recordSnapshots && (iter == 0 || iter % 10 == 0 || iter == maxIterations - 1) {
                let overlaps = countCurrentOverlaps(positions: positions, widths: cardWidths, heights: cardHeights)
                snapshots.append(
                    ForceAnnealingSnapshot(
                        iteration: iter + 1,
                        temperature: currentTemp,
                        meanDisplacement: meanDisp,
                        maxDisplacement: maxDispThisIter,
                        activeOverlapCount: overlaps
                    )
                )
            }

            // 降温表：前 60% 温和线性/余弦退火，后 40% 指数细调降温
            if progress < 0.6 {
                let phase = progress / 0.6
                currentTemp = initialTemp * (0.25 + 0.75 * 0.5 * (1.0 + cos(.pi * phase)))
            } else {
                let tailPhase = (progress - 0.6) / 0.4
                currentTemp = max(1.2, initialTemp * 0.25 * pow(0.06, tailPhase))
            }

            if iter >= 24 && meanDisp < parameters.convergenceDisplacementThreshold {
                didConverge = true
                break
            }
        }

        // 2.9 轻量 Kamada-Kawai 应力主化精修（仅对 <= 64 节点且未触发大规模近似时优化全局图论测地距与欧氏距一致性）
        if n <= 64 && springEdges.count >= 2 {
            positions = polishWithStressMajorization(
                adjacency: adjacency,
                positions: positions,
                pinnedFlags: pinnedFlags,
                widths: cardWidths,
                heights: cardHeights,
                optimalK: optimalK,
                padding: options.cardClearancePadding,
                passes: 10
            )
        }

        // 3. 收尾：多弱连通岛屿紧致打包与整体重心居中
        if !pinnedFlags.contains(true) {
            positions = packDisconnectedComponentsIfNeeded(
                adjacency: adjacency,
                positions: positions,
                targetCenter: canvasCenter,
                padding: options.cardClearancePadding
            )
            positions = recenterPositions(positions, targetCenter: canvasCenter)
        }

        // 4. 构造输出节点
        var outputNodes: [GraphNode] = []
        outputNodes.reserveCapacity(n)
        for i in 0..<n {
            var updated = adjacency.nodes[i]
            if !pinnedFlags[i] {
                updated.positionX = positions[i].x
                updated.positionY = positions[i].y
            }
            outputNodes.append(updated)
        }

        let note = didConverge
            ? "\(completedIterations)回の力学シミュレーションで安定収束"
            : "\(completedIterations)回の焼きなましステップで配置最適化"

        let strategyRes = GraphStrategyExecutionResult(
            nodes: outputNodes,
            suggestedEdgeWaypoints: [:],
            iterationCount: completedIterations,
            converged: didConverge,
            strategyNote: note
        )
        return ForceLayoutTelemetryReport(strategyResult: strategyRes, snapshots: snapshots)
    }

    // MARK: - 初始化与分量布局预处理

    private func computeAnchorCenter(nodes: [GraphNode], canvasSize: GraphCanvasSize) -> GraphPoint2D {
        let pinned = nodes.filter(\.isPinnedPosition)
        if !pinned.isEmpty {
            let sumX = pinned.reduce(0.0) { $0 + $1.positionX }
            let sumY = pinned.reduce(0.0) { $0 + $1.positionY }
            return GraphPoint2D(x: sumX / Double(pinned.count), y: sumY / Double(pinned.count))
        }
        return GraphPoint2D(x: canvasSize.width * 0.5, y: canvasSize.height * 0.5)
    }

    private func initializeDeterministicPositions(
        adjacency: DirectedAdjacencyGraph,
        canvasCenter: GraphPoint2D,
        canvasSize: GraphCanvasSize,
        padding: Double
    ) -> [GraphPoint2D] {
        let n = adjacency.nodeCount
        var positions = adjacency.nodes.map(\.centerPoint)

        // 判断未锁定节点是否存在大面积重迭或全部挤在原点附近
        let unpinnedIndices = (0..<n).filter { !adjacency.nodes[$0].isPinnedPosition }
        guard !unpinnedIndices.isEmpty else { return positions }

        var stackedPairCount = 0
        for a in 0..<unpinnedIndices.count {
            for b in (a + 1)..<unpinnedIndices.count {
                let pA = positions[unpinnedIndices[a]]
                let pB = positions[unpinnedIndices[b]]
                if pA.distanceSquared(to: pB) < 64.0 {
                    stackedPairCount += 1
                }
            }
        }

        let shouldScatter = stackedPairCount > max(0, unpinnedIndices.count / 3)
        if !shouldScatter {
            // 仅对彼此几乎完全重合的极少数节点加微米级确定性破对称扰动，其余保留原有位置作热启动
            for idx in 0..<n where !adjacency.nodes[idx].isPinnedPosition {
                let angle = Double(idx) * 2.399963229728653
                positions[idx].x += cos(angle) * 2.5
                positions[idx].y += sin(angle) * 2.5
            }
            return positions
        }

        // 若节点大多未排布过，则利用黄金角螺旋 + 弱连通分量分区做确定性播种
        let goldenAngle = 2.399963229728653 // pi * (3 - sqrt(5))
        let baseStep = max(145.0, min(canvasSize.width, canvasSize.height) * 0.22) + padding
        for (rank, idx) in unpinnedIndices.enumerated() {
            let radius = baseStep * sqrt(Double(rank + 1)) * 0.68
            let theta = Double(rank) * goldenAngle
            positions[idx] = GraphPoint2D(
                x: canvasCenter.x + cos(theta) * radius,
                y: canvasCenter.y + sin(theta) * radius
            )
        }
        return positions
    }

    // MARK: - 力学分量积累计算

    /// 【职责说明】：合并平行边后的加权力学弹簧描述符。
    /// 【设计模式】：内部几何边代理对象。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct WeightedSpringEdge {
        let u: Int
        let v: Int
        let weight: Double
        let causalDirectionWeight: Double
        let hasCausalPolarity: Bool
    }

    private func buildWeightedSpringEdges(adjacency: DirectedAdjacencyGraph) -> [WeightedSpringEdge] {
        var pairMap: [String: (u: Int, v: Int, maxWeight: Double, causalWeight: Double, hasCausal: Bool)] = [:]

        for edge in adjacency.nonSelfEdges {
            guard let u = adjacency.indexByNodeId[edge.sourceNodeId],
                  let v = adjacency.indexByNodeId[edge.targetNodeId] else { continue }
            let a = min(u, v)
            let b = max(u, v)
            let key = "\(a)-\(b)"
            let w = max(0.25, min(2.0, edge.strength)) * (0.65 + 0.55 * edge.relationType.causalReasoningWeight)
            let causal = edge.relationType.isCoreCausalSpine ? edge.relationType.causalReasoningWeight : 0.0

            if var existing = pairMap[key] {
                existing.maxWeight = max(existing.maxWeight, w)
                if causal > existing.causalWeight {
                    existing.u = u
                    existing.v = v
                    existing.causalWeight = causal
                    existing.hasCausal = true
                }
                pairMap[key] = existing
            } else {
                pairMap[key] = (u, v, w, causal, edge.relationType.isCoreCausalSpine)
            }
        }

        return pairMap.keys.sorted().compactMap { key in
            guard let item = pairMap[key] else { return nil }
            return WeightedSpringEdge(
                u: item.u,
                v: item.v,
                weight: item.maxWeight,
                causalDirectionWeight: item.causalWeight,
                hasCausalPolarity: item.hasCausal
            )
        }
    }

    private func buildGroupBuckets(adjacency: DirectedAdjacencyGraph, enabled: Bool) -> [[Int]] {
        guard enabled else { return [] }
        var map: [String: [Int]] = [:]
        for (idx, node) in adjacency.nodes.enumerated() {
            let trimmed = node.groupLabel.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            map[trimmed, default: []].append(idx)
        }
        return map.values.filter { $0.count >= 2 }.sorted { ($0.first ?? 0) < ($1.first ?? 0) }
    }

    private func accumulateExactPairwiseRepulsion(
        positions: [GraphPoint2D],
        optimalK: Double,
        into forces: inout [GraphVector2D]
    ) {
        let n = positions.count
        let kSq = optimalK * optimalK
        for i in 0..<(n - 1) {
            for j in (i + 1)..<n {
                var diff = positions[i] - positions[j]
                var dist = diff.magnitude
                if dist < 1.0 {
                    // 确定性微小退化破除方向
                    let angle = Double((i * 17 + j * 31) % 360) * (.pi / 180.0)
                    diff = GraphVector2D(angleRadians: angle, magnitude: 1.0)
                    dist = 1.0
                }
                let repMag = kSq / dist
                let unit = GraphVector2D(dx: diff.dx / dist, dy: diff.dy / dist)
                let repVec = unit * repMag
                forces[i] = forces[i] + repVec
                forces[j] = forces[j] - repVec
            }
        }
    }

    private func accumulateBarnesHutRepulsion(
        nodes: [GraphNode],
        positions: [GraphPoint2D],
        optimalK: Double,
        into forces: inout [GraphVector2D]
    ) {
        let entries: [SpatialCardEntry] = nodes.enumerated().map { idx, node in
            let rect = GraphRect2D(center: positions[idx], width: node.width, height: node.height)
            return SpatialCardEntry(
                nodeId: node.id,
                title: node.title,
                bounds: rect,
                zOrder: idx,
                masteryLevel: node.masteryLevel,
                isPinnedPosition: node.isPinnedPosition,
                massWeight: 1.0
            )
        }
        let quadTree = QuadTreeSpatialIndex(entries: entries)
        for i in 0..<nodes.count {
            let rep = quadTree.computeBarnesHutRepulsion(
                for: nodes[i].id,
                at: positions[i],
                optimalDistanceK: optimalK,
                theta: parameters.barnesHutTheta
            )
            forces[i] = forces[i] + rep
        }
    }

    private func accumulateRectangularCollisionRepulsion(
        positions: [GraphPoint2D],
        widths: [Double],
        heights: [Double],
        padding: Double,
        gain: Double,
        into forces: inout [GraphVector2D]
    ) {
        let n = positions.count
        for i in 0..<(n - 1) {
            for j in (i + 1)..<n {
                let reqX = (widths[i] + widths[j]) * 0.5 + padding
                let reqY = (heights[i] + heights[j]) * 0.5 + padding

                let dx = positions[j].x - positions[i].x
                let dy = positions[j].y - positions[i].y
                let absDX = abs(dx)
                let absDY = abs(dy)

                guard absDX < reqX && absDY < reqY else { continue }

                let penX = reqX - absDX
                let penY = reqY - absDY
                // 优先沿较小穿透轴分离两张矩形卡片，避免生硬对角甩飞
                let pushVector: GraphVector2D
                if penX < penY * 1.35 {
                    let signX = dx >= 0.0 ? 1.0 : -1.0
                    let normPen = penX / max(1.0, reqX)
                    pushVector = GraphVector2D(dx: signX * penX * (1.0 + normPen) * gain, dy: 0.0)
                } else {
                    let signY = dy >= 0.0 ? 1.0 : -1.0
                    let normPen = penY / max(1.0, reqY)
                    pushVector = GraphVector2D(dx: 0.0, dy: signY * penY * (1.0 + normPen) * gain)
                }

                forces[i] = forces[i] - pushVector
                forces[j] = forces[j] + pushVector
            }
        }
    }

    private func accumulateEdgeAttractions(
        edges: [WeightedSpringEdge],
        positions: [GraphPoint2D],
        widths: [Double],
        heights: [Double],
        optimalK: Double,
        padding: Double,
        causalBias: Double,
        into forces: inout [GraphVector2D]
    ) {
        for edge in edges {
            let pU = positions[edge.u]
            let pV = positions[edge.v]
            let diff = pV - pU
            let dist = max(1.0, diff.magnitude)

            // 计算卡片边界所需的最小安全间距，仅当超出安全边界时才施加较强拉力
            let minGapX = (widths[edge.u] + widths[edge.v]) * 0.5 + padding
            let minGapY = (heights[edge.u] + heights[edge.v]) * 0.5 + padding
            let direction = diff.normalized()
            let radialMinClearance = hypot(direction.dx * minGapX, direction.dy * minGapY)

            if dist > radialMinClearance {
                let effectiveDist = dist - radialMinClearance * 0.45
                let attractMag = (effectiveDist * effectiveDist / optimalK) * edge.weight
                let pullVec = direction * attractMag
                forces[edge.u] = forces[edge.u] + pullVec
                forces[edge.v] = forces[edge.v] - pullVec
            }

            // 轻微因果极性牵引：鼓励前置/原因卡片位于结果卡片略上方
            if edge.hasCausalPolarity && causalBias > 0.0 {
                let desiredDeltaY = (heights[edge.u] + heights[edge.v]) * 0.5 + padding * 1.4
                let currentDeltaY = pV.y - pU.y
                if currentDeltaY < desiredDeltaY {
                    let verticalCorrection = (desiredDeltaY - currentDeltaY) * causalBias * edge.causalDirectionWeight
                    forces[edge.u].dy -= verticalCorrection * 0.5
                    forces[edge.v].dy += verticalCorrection * 0.5
                }
            }
        }
    }

    private func accumulateGroupCohesion(
        buckets: [[Int]],
        positions: [GraphPoint2D],
        strength: Double,
        into forces: inout [GraphVector2D]
    ) {
        for group in buckets {
            var sumX = 0.0
            var sumY = 0.0
            for idx in group {
                sumX += positions[idx].x
                sumY += positions[idx].y
            }
            let count = Double(group.count)
            let centroid = GraphPoint2D(x: sumX / count, y: sumY / count)
            for idx in group {
                let toGroup = positions[idx].vector(to: centroid)
                forces[idx] = forces[idx] + toGroup * strength
            }
        }
    }

    private func recenterPositions(_ positions: [GraphPoint2D], targetCenter: GraphPoint2D) -> [GraphPoint2D] {
        guard !positions.isEmpty else { return positions }
        let sumX = positions.reduce(0.0) { $0 + $1.x }
        let sumY = positions.reduce(0.0) { $0 + $1.y }
        let n = Double(positions.count)
        let offset = GraphVector2D(
            dx: targetCenter.x - sumX / n,
            dy: targetCenter.y - sumY / n
        )
        return positions.map { $0.translated(by: offset) }
    }

    private func countCurrentOverlaps(positions: [GraphPoint2D], widths: [Double], heights: [Double]) -> Int {
        var count = 0
        for i in 0..<(positions.count - 1) {
            let rA = GraphRect2D(center: positions[i], width: widths[i], height: heights[i])
            for j in (i + 1)..<positions.count {
                let rB = GraphRect2D(center: positions[j], width: widths[j], height: heights[j])
                if rA.strictlyOverlaps(rB) {
                    count += 1
                }
            }
        }
        return count
    }

    /// 当图谱存在多个彼此不连通的子岛时，将孤立岛屿紧致打包到主连通分量侧边安全格网中，防止远程飞逸造成空洞过大的画布。
    private func packDisconnectedComponentsIfNeeded(
        adjacency: DirectedAdjacencyGraph,
        positions: [GraphPoint2D],
        targetCenter: GraphPoint2D,
        padding: Double
    ) -> [GraphPoint2D] {
        let concrete = (topologyAnalyzer as? GraphTopologyAnalyzer) ?? GraphTopologyAnalyzer()
        let bridgeInfo = concrete.computeWeakComponentsAndBridges(adjacency: adjacency)
        let components = bridgeInfo.weaklyConnectedComponents
        guard components.count >= 2 else { return positions }

        var updated = positions
        // 计算最大分量外接矩形作为中心大陆
        let mainCompIndices = components[0].compactMap { adjacency.indexByNodeId[$0] }
        let mainRects = mainCompIndices.map { idx -> GraphRect2D in
            let node = adjacency.nodes[idx]
            return GraphRect2D(center: updated[idx], width: node.width, height: node.height)
        }
        guard let packedEnvelope = GraphRect2D.boundingRect(of: mainRects) else { return updated }

        // 将其余较小岛屿沿着中心大陆下方/右侧紧致靠泊，保持可读留白
        let islandGap = max(64.0, padding * 2.2)
        var shelfCursorX = packedEnvelope.minX
        var shelfTopY = packedEnvelope.maxY + islandGap
        let rowMaxWidth = max(packedEnvelope.width, 760.0)
        var currentRowHeight = 0.0

        for comp in components.dropFirst() {
            let indices = comp.compactMap { adjacency.indexByNodeId[$0] }
            guard !indices.isEmpty else { continue }
            let rects = indices.map { idx in
                GraphRect2D(center: updated[idx], width: adjacency.nodes[idx].width, height: adjacency.nodes[idx].height)
            }
            guard let compBounds = GraphRect2D.boundingRect(of: rects) else { continue }

            // 若当前行已经超过主图宽度，则换下一行并推进 Y 坐标基准
            if shelfCursorX > packedEnvelope.minX && (shelfCursorX + compBounds.width) > (packedEnvelope.minX + rowMaxWidth) {
                shelfCursorX = packedEnvelope.minX
                shelfTopY += currentRowHeight + islandGap
                currentRowHeight = 0.0
            }

            let targetOrigin = GraphPoint2D(x: shelfCursorX, y: shelfTopY)
            let shift = GraphVector2D(
                dx: targetOrigin.x - compBounds.minX,
                dy: targetOrigin.y - compBounds.minY
            )

            for idx in indices {
                updated[idx] = updated[idx].translated(by: shift)
            }
            shelfCursorX += compBounds.width + islandGap
            currentRowHeight = max(currentRowHeight, compBounds.height)
        }

        // 消除极少数靠泊后意外边缘贴碰
        return recenterPositions(updated, targetCenter: targetCenter)
    }

    /// 局部应力主化（SMACOF）后处理精修：依据图论无向最短跳数 `d_ij` 与卡片理想距离，柔顺拉直折曲路径并均衡跨区张力。
    ///
    /// 【业务意图】：弥补单纯 Fruchterman-Reingold 在链状或环状结构上容易出现局部弯曲或边长不均的瑕疵。
    /// 【边界条件】：不跨越不同弱连通分量（不可达对跳过）；严格保护 `pinnedFlags[i] == true` 的节点绝对静止。
    /// 【副作用说明】：纯函数无副作用。
    private func polishWithStressMajorization(
        adjacency: DirectedAdjacencyGraph,
        positions initialPositions: [GraphPoint2D],
        pinnedFlags: [Bool],
        widths: [Double],
        heights: [Double],
        optimalK: Double,
        padding: Double,
        passes: Int
    ) -> [GraphPoint2D] {
        let n = adjacency.nodeCount
        guard n >= 3 else { return initialPositions }

        // BFS 计算全对无向图论最短路径跳数（仅在连通分内部生效）
        var hopDistances = Array(repeating: Array(repeating: -1, count: n), count: n)
        for src in 0..<n {
            hopDistances[src][src] = 0
            var queue = [src]
            var head = 0
            while head < queue.count {
                let u = queue[head]
                head += 1
                for v in adjacency.undirectedNeighbors[u] where hopDistances[src][v] == -1 {
                    hopDistances[src][v] = hopDistances[src][u] + 1
                    queue.append(v)
                }
            }
        }

        // 基于卡片等效直径修正单位跳数理想步长
        let avgCardSpan = (0..<n).reduce(0.0) { $0 + hypot(widths[$1], heights[$1]) * 0.5 } / Double(n)
        let unitHopDist = max(optimalK, avgCardSpan * 1.45 + padding)

        var positions = initialPositions
        for _ in 0..<max(1, passes) {
            var nextPositions = positions
            for i in 0..<n where !pinnedFlags[i] {
                var weightedSumX = 0.0
                var weightedSumY = 0.0
                var totalWeight = 0.0

                for j in 0..<n where i != j {
                    let hops = hopDistances[i][j]
                    guard hops > 0 else { continue }
                    // 仅对 3 跳以内邻域施加应力约束，保留大尺度自由延展
                    guard hops <= 3 else { continue }

                    let targetDist = Double(hops) * unitHopDist
                    let weight = 1.0 / Double(hops * hops)
                    let diff = positions[i] - positions[j]
                    let currentDist = diff.magnitude
                    let dir = currentDist > 1e-6 ? (diff * (1.0 / currentDist)) : GraphVector2D(dx: 1.0, dy: 0.0)

                    // 理想位置 = P_j + targetDist * unit(P_i - P_j)
                    let idealPt = positions[j].translated(by: dir * targetDist)
                    weightedSumX += weight * idealPt.x
                    weightedSumY += weight * idealPt.y
                    totalWeight += weight
                }

                if totalWeight > 1e-9 {
                    let majorized = GraphPoint2D(x: weightedSumX / totalWeight, y: weightedSumY / totalWeight)
                    // 以温和步长 0.45 混合，防止破坏前期卡片矩形防重叠成果
                    let candidate = positions[i].interpolated(to: majorized, factor: 0.45)
                    // 检查候选移动是否与相邻节点发生矩形碰撞；若碰撞则回退保持安全间距
                    let probeRect = GraphRect2D(center: candidate, width: widths[i], height: heights[i])
                        .expandedBy(dx: padding * 0.35, dy: padding * 0.35)
                    var collides = false
                    for j in 0..<n where j != i {
                        let otherRect = GraphRect2D(center: positions[j], width: widths[j], height: heights[j])
                            .expandedBy(dx: padding * 0.35, dy: padding * 0.35)
                        if probeRect.strictlyOverlaps(otherRect) {
                            collides = true
                            break
                        }
                    }
                    if !collides {
                        nextPositions[i] = candidate
                    }
                }
            }
            positions = nextPositions
        }
        return positions
    }
}

/// 【职责说明】：力导向退火布局含能量轨迹快照的遥测报告结构体。
/// 【设计模式】：遥测输出容器。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ForceLayoutTelemetryReport: Hashable, Sendable {
    public let strategyResult: GraphStrategyExecutionResult
    public let snapshots: [ForceAnnealingSnapshot]
}
