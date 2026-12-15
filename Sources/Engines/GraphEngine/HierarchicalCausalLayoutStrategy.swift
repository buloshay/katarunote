import Foundation

/// 【职责说明】：Sugiyama 分层因果图谱的流向方向枚举。
/// 【设计模式】：枚举配置值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum HierarchicalFlowDirection: String, Codable, Hashable, Sendable {
    /// 自上而下（原因在上，机制在中，结论在下）。
    case topToBottom
    /// 自左向右（适合横屏 iPad 演绎条文要件与推演序列）。
    case leftToRight

    public var japaneseTitle: String {
        switch self {
        case .topToBottom: return "上から下へ"
        case .leftToRight: return "左から右へ"
        }
    }
}

/// 【职责说明】：Sugiyama 分层因果布局算法参数配置。
/// 【设计模式】：参数对象 (Parameter Object)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct HierarchicalLayoutParameters: Codable, Hashable, Sendable {
    /// 同层相邻两张卡片之间的最小净空距。
    public var siblingGap: Double
    /// 相邻两层之间的最小层间距。
    public var layerGap: Double
    /// 虚拟中间层通道宽度（用于绕行长跨边）。
    public var dummyNodeWidth: Double
    /// 交叉最小化上下扫掠最大轮次。
    public var maxCrossingSweeps: Int
    /// 坐标居中对齐松弛迭代次数。
    public var alignmentRelaxationPasses: Int
    /// 是否执行拓扑层紧缩优化以缩短总连线跨度。
    public var enableLayerTightening: Bool
    /// 孤立节点收纳区与主因果图之间的垂直间隙。
    public var isolatedShelfGap: Double

    public static let standard = HierarchicalLayoutParameters()

    public init(
        siblingGap: Double = 36.0,
        layerGap: Double = 78.0,
        dummyNodeWidth: Double = 32.0,
        maxCrossingSweeps: Int = 24,
        alignmentRelaxationPasses: Int = 12,
        enableLayerTightening: Bool = true,
        isolatedShelfGap: Double = 92.0
    ) {
        self.siblingGap = max(12.0, siblingGap)
        self.layerGap = max(28.0, layerGap)
        self.dummyNodeWidth = max(12.0, dummyNodeWidth)
        self.maxCrossingSweeps = max(2, min(48, maxCrossingSweeps))
        self.alignmentRelaxationPasses = max(2, min(32, alignmentRelaxationPasses))
        self.enableLayerTightening = enableLayerTightening
        self.isolatedShelfGap = max(40.0, isolatedShelfGap)
    }
}

/// 【职责说明】：Sugiyama 算法各阶段的内部拓扑统计，便于检验破环、虚拟节点数与交叉消除成效。
/// 【设计模式】：诊断指标快照。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct HierarchicalLayoutDiagnostics: Hashable, Sendable {
    public let layerCount: Int
    public let reversedBackEdgeCount: Int
    public let insertedDummyNodeCount: Int
    public let initialCrossings: Int
    public let finalCrossings: Int
    public let isolatedNodeCount: Int
}

/// 【职责说明】：完整实现 Sugiyama 五阶段有向分层布局引擎（自动临时破环 → 最长路径分层及紧缩 → 虚拟节点插层 → Barycenter/Transpose 交叉最小化 → 矩形防碰撞中心对齐坐标分配）。
/// 【设计模式】：策略模式 (Concrete Strategy) + 分阶段管道 (Pipeline)。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP)与里氏替换原则(LSP)。
public struct HierarchicalCausalLayoutStrategy: IGraphLayoutStrategy, Sendable {
    public let layoutMode: GraphLayoutMode = .hierarchicalCausal
    private let parameters: HierarchicalLayoutParameters
    private let topologyAnalyzer: any IGraphTopologyAnalyzer

    public init(
        parameters: HierarchicalLayoutParameters = .standard,
        topologyAnalyzer: any IGraphTopologyAnalyzer = GraphTopologyAnalyzer()
    ) {
        self.parameters = parameters
        self.topologyAnalyzer = topologyAnalyzer
    }

    /// 执行 Sugiyama 五阶段分层因果排版，保证因果前因位于上游、长跨边绕行不压卡且零矩形碰撞。
    ///
    /// 【业务意图】：将知识网络整理成清晰的「前提 → 構造メカニズム → 帰結・反例」因果流向树。
    /// 【边界条件】：
    /// 1. 存在有向环时自动通过启发式反馈弧临时反转成无环图完成布局，绝不死循环。
    /// 2. 孤立卡片统一收拢到底部/侧方整洁队列，不污染核心层序。
    /// 3. `isPinnedPosition == true` 节点在最终落位中保持原坐标不变。
    /// 【副作用说明】：纯函数无副作用，输出新节点坐标以及长跨边虚拟拐点映射。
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

        let flowDirection: HierarchicalFlowDirection = options.preferLeftToRightHierarchy ? .leftToRight : .topToBottom
        let effectiveSiblingGap = max(parameters.siblingGap, options.cardClearancePadding)
        let effectiveLayerGap = max(parameters.layerGap, options.cardClearancePadding * 2.1)

        // 分离孤立节点与参与连通图谱的节点
        var activeNodeIndices: [Int] = []
        var isolatedNodeIndices: [Int] = []
        for idx in 0..<n {
            if adjacency.totalDegree(of: idx) == 0 {
                isolatedNodeIndices.append(idx)
            } else {
                activeNodeIndices.append(idx)
            }
        }

        // 若全图均无连线（全孤立卡片），整洁网格排列并返回
        if activeNodeIndices.isEmpty {
            let gridNodes = arrangeIsolatedGrid(
                indices: isolatedNodeIndices,
                adjacency: adjacency,
                origin: GraphPoint2D(x: canvasSize.width * 0.5, y: canvasSize.height * 0.5),
                canvasWidth: canvasSize.width,
                siblingGap: effectiveSiblingGap,
                layerGap: effectiveLayerGap * 0.75,
                centered: true
            )
            return GraphStrategyExecutionResult(
                nodes: gridNodes,
                suggestedEdgeWaypoints: [:],
                iterationCount: 1,
                converged: true,
                strategyNote: "接続線がないため整列グリッド配置を適用"
            )
        }

        // Phase 1：自动临时破环（仅反转反馈弧，保留核心因果主干方向）
        let dagProjection = breakCyclesIntoDAG(
            graph: graph,
            adjacency: adjacency,
            activeIndices: activeNodeIndices
        )

        // Phase 2：最长路径分层 + 节点提升紧缩（缩短长跨边）
        let layerByActiveNode = assignBalancedLayers(
            dag: dagProjection,
            enableTightening: parameters.enableLayerTightening
        )

        // Phase 3：虚拟中间节点插入（把跨越 >= 2 层的长跨边分解为单位层段）
        let layeredGraph = insertDummyVertices(
            adjacency: adjacency,
            dag: dagProjection,
            layerByActiveNode: layerByActiveNode,
            flowDirection: flowDirection
        )

        // Phase 4：Barycenter + Weighted Median + Transpose 交叉最小化
        let (orderedLayers, initialCrossings, finalCrossings) = minimizeEdgeCrossings(
            layeredGraph: layeredGraph,
            maxSweeps: parameters.maxCrossingSweeps
        )

        // Phase 5：矩形感知的中心对齐坐标分配
        let coordResult = assignRectangularCoordinates(
            layeredGraph: layeredGraph,
            orderedLayers: orderedLayers,
            flowDirection: flowDirection,
            canvasSize: canvasSize,
            siblingGap: effectiveSiblingGap,
            layerGap: effectiveLayerGap,
            relaxationPasses: parameters.alignmentRelaxationPasses
        )

        // 提取长跨边中间虚拟节点路径点（若有反转回边，保持从源到汇的正向顺序）
        let waypoints = extractEdgeWaypoints(
            layeredGraph: layeredGraph,
            positions: coordResult.positions,
            dag: dagProjection
        )

        // 写回主图非孤立节点坐标（严格保留 isPinnedPosition）
        var resultNodes = adjacency.nodes
        for v in layeredGraph.vertices where !v.isDummy {
            if let origIdx = v.originalNodeIndex, !resultNodes[origIdx].isPinnedPosition {
                let pt = coordResult.positions[v.id]
                resultNodes[origIdx].positionX = pt.x
                resultNodes[origIdx].positionY = pt.y
            }
        }

        // 若存在孤立节点，将其置于主 DAG 包围盒下方的整洁托盘区
        if !isolatedNodeIndices.isEmpty {
            let activeRects = activeNodeIndices.map { resultNodes[$0].boundingRect }
            let mainBounds = GraphRect2D.boundingRect(of: activeRects) ?? GraphRect2D(
                x: 0,
                y: 0,
                width: canvasSize.width,
                height: canvasSize.height * 0.5
            )
            let shelfCenter = GraphPoint2D(
                x: mainBounds.midX,
                y: mainBounds.maxY + parameters.isolatedShelfGap
            )
            let placedIsolated = arrangeIsolatedGrid(
                indices: isolatedNodeIndices,
                adjacency: adjacency,
                origin: shelfCenter,
                canvasWidth: max(canvasSize.width, mainBounds.width),
                siblingGap: effectiveSiblingGap,
                layerGap: effectiveLayerGap * 0.72,
                centered: false
            )
            let placedById = Dictionary(uniqueKeysWithValues: placedIsolated.map { ($0.id, $0) })
            for idx in isolatedNodeIndices where !resultNodes[idx].isPinnedPosition {
                if let placed = placedById[resultNodes[idx].id] {
                    resultNodes[idx].positionX = placed.positionX
                    resultNodes[idx].positionY = placed.positionY
                }
            }
        }

        let note: String
        if dagProjection.reversedEdges.isEmpty {
            note = "\(orderedLayers.count)階層・交差\(initialCrossings)→\(finalCrossings)箇所へ整列"
        } else {
            note = "\(orderedLayers.count)階層・逆流\(dagProjection.reversedEdges.count)本を仮反転して整列"
        }

        return GraphStrategyExecutionResult(
            nodes: resultNodes,
            suggestedEdgeWaypoints: waypoints,
            iterationCount: parameters.maxCrossingSweeps,
            converged: true,
            strategyNote: note
        )
    }

    // MARK: - Phase 1：自动临时破环

    /// 【职责说明】：Sugiyama Phase 1 破环后生成的有向无环投影边条目。
    /// 【设计模式】：内部图边投影值对象。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct DAGEdge {
        let originalEdgeId: UUID
        let fromActiveIdx: Int
        let toActiveIdx: Int
        let isReversed: Bool
        let weight: Double
    }

    /// 【职责说明】：移除自环与反馈环后的临时有向无环投影图。
    /// 【设计模式】：只读邻接投影。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct DAGProjection {
        let activeNodeIndices: [Int]
        let activePosByOriginalIndex: [Int: Int]
        let edges: [DAGEdge]
        let outEdges: [[Int]]
        let inEdges: [[Int]]
        let reversedEdges: [GraphEdge]
    }

    private func breakCyclesIntoDAG(
        graph: ConceptGraph,
        adjacency: DirectedAdjacencyGraph,
        activeIndices: [Int]
    ) -> DAGProjection {
        var activePosByOrig: [Int: Int] = [:]
        for (pos, origIdx) in activeIndices.enumerated() {
            activePosByOrig[origIdx] = pos
        }

        let m = activeIndices.count
        let summary = topologyAnalyzer.analyzeTopology(graph: graph)
        var fasEdgeIds = Set<UUID>()
        if summary.hasCycle {
            let concrete = (topologyAnalyzer as? GraphTopologyAnalyzer) ?? GraphTopologyAnalyzer()
            let sccResult = concrete.computeTarjanSCC(adjacency: adjacency)
            let fasSuggestions = concrete.computeGreedyFeedbackArcSuggestions(
                adjacency: adjacency,
                scc: sccResult
            )
            fasEdgeIds = Set(fasSuggestions.map(\.edgeId))
        }

        var edges: [DAGEdge] = []
        var outEdges = Array(repeating: [Int](), count: m)
        var inEdges = Array(repeating: [Int](), count: m)
        var reversedRecords: [GraphEdge] = []

        for edge in adjacency.nonSelfEdges {
            guard let origU = adjacency.indexByNodeId[edge.sourceNodeId],
                  let origV = adjacency.indexByNodeId[edge.targetNodeId],
                  let u = activePosByOrig[origU],
                  let v = activePosByOrig[origV] else { continue }

            let shouldReverse = fasEdgeIds.contains(edge.id)
            let fromIdx = shouldReverse ? v : u
            let toIdx = shouldReverse ? u : v
            if shouldReverse {
                reversedRecords.append(edge)
            }

            let weight = edge.relationType.causalReasoningWeight * max(0.2, edge.strength)
            let edgePos = edges.count
            edges.append(
                DAGEdge(
                    originalEdgeId: edge.id,
                    fromActiveIdx: fromIdx,
                    toActiveIdx: toIdx,
                    isReversed: shouldReverse,
                    weight: weight
                )
            )
            outEdges[fromIdx].append(edgePos)
            inEdges[toIdx].append(edgePos)
        }

        // 防御性二轮检查：确保经过反转后的图严格无环（若仍因平行同向/反向组合残余局部环则打破剩余后向边）
        let safeDAG = enforceStrictAcyclic(
            nodeCount: m,
            activeIndices: activeIndices,
            activePosByOrig: activePosByOrig,
            edges: edges,
            originalEdges: adjacency.nonSelfEdges,
            reversedRecords: reversedRecords
        )
        return safeDAG
    }

    private func enforceStrictAcyclic(
        nodeCount: Int,
        activeIndices: [Int],
        activePosByOrig: [Int: Int],
        edges initialEdges: [DAGEdge],
        originalEdges: [GraphEdge],
        reversedRecords initialReversed: [GraphEdge]
    ) -> DAGProjection {
        var edges = initialEdges
        var reversedRecords = initialReversed
        let originalById = Dictionary(uniqueKeysWithValues: originalEdges.map { ($0.id, $0) })

        // DFS 三色着色消除任何极罕见残留回边
        var state = Array(repeating: 0, count: nodeCount) // 0: 未访, 1: 栈上, 2: 完成
        var outAdj = Array(repeating: [Int](), count: nodeCount)
        for (idx, e) in edges.enumerated() {
            outAdj[e.fromActiveIdx].append(idx)
        }

        func dfs(_ u: Int) {
            state[u] = 1
            for edgeIdx in outAdj[u] {
                let v = edges[edgeIdx].toActiveIdx
                if state[v] == 1 {
                    // 发现回边，翻转该边方向
                    let old = edges[edgeIdx]
                    edges[edgeIdx] = DAGEdge(
                        originalEdgeId: old.originalEdgeId,
                        fromActiveIdx: old.toActiveIdx,
                        toActiveIdx: old.fromActiveIdx,
                        isReversed: !old.isReversed,
                        weight: old.weight
                    )
                    if let orig = originalById[old.originalEdgeId], !old.isReversed {
                        reversedRecords.append(orig)
                    }
                } else if state[v] == 0 {
                    dfs(v)
                }
            }
            state[u] = 2
        }

        for i in 0..<nodeCount where state[i] == 0 {
            dfs(i)
        }

        var outEdges = Array(repeating: [Int](), count: nodeCount)
        var inEdges = Array(repeating: [Int](), count: nodeCount)
        for (idx, e) in edges.enumerated() {
            outEdges[e.fromActiveIdx].append(idx)
            inEdges[e.toActiveIdx].append(idx)
        }

        return DAGProjection(
            activeNodeIndices: activeIndices,
            activePosByOriginalIndex: activePosByOrig,
            edges: edges,
            outEdges: outEdges,
            inEdges: inEdges,
            reversedEdges: reversedRecords
        )
    }

    // MARK: - Phase 2：最长路径分层 + 层级紧缩

    private func assignBalancedLayers(dag: DAGProjection, enableTightening: Bool) -> [Int] {
        let m = dag.activeNodeIndices.count
        var inDeg = (0..<m).map { dag.inEdges[$0].count }
        var queue = (0..<m).filter { inDeg[$0] == 0 }.sorted()
        var topoOrder: [Int] = []
        topoOrder.reserveCapacity(m)
        var head = 0

        while head < queue.count {
            let u = queue[head]
            head += 1
            topoOrder.append(u)
            for edgeIdx in dag.outEdges[u] {
                let v = dag.edges[edgeIdx].toActiveIdx
                inDeg[v] -= 1
                if inDeg[v] == 0 {
                    queue.append(v)
                }
            }
        }

        // 最长路径向下推进，确保所有边严格满足 rank[v] >= rank[u] + 1
        var rank = Array(repeating: 0, count: m)
        for u in topoOrder {
            for edgeIdx in dag.outEdges[u] {
                let v = dag.edges[edgeIdx].toActiveIdx
                if rank[u] + 1 > rank[v] {
                    rank[v] = rank[u] + 1
                }
            }
        }

        // 若开启层紧缩：从下游往上游拉近“仅有较远子节点、自己悬浮过高”的节点
        if enableTightening {
            for u in topoOrder.reversed() {
                guard !dag.outEdges[u].isEmpty else { continue }
                let minChildRank = dag.outEdges[u]
                    .map { rank[dag.edges[$0].toActiveIdx] }
                    .min() ?? (rank[u] + 1)
                let candidateRank = minChildRank - 1
                if candidateRank > rank[u] {
                    // 仅当保持所有入边合法时才允许向下提升
                    let maxParentRank = dag.inEdges[u]
                        .map { rank[dag.edges[$0].fromActiveIdx] }
                        .max() ?? -1
                    if candidateRank > maxParentRank {
                        rank[u] = candidateRank
                    }
                }
            }
        }

        // 归一化最小层号从 0 开始
        let minRank = rank.min() ?? 0
        if minRank != 0 {
            for i in 0..<m {
                rank[i] -= minRank
            }
        }
        return rank
    }

    // MARK: - Phase 3：虚拟节点插层

    /// 【职责说明】：Sugiyama 分层图上的顶点统一封装（区分真实卡片与虚拟长跨边中继点）。
    /// 【设计模式】：统一图顶点模型。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct SugiyamaVertex {
        let id: Int
        let layer: Int
        let isDummy: Bool
        let originalNodeIndex: Int?
        let width: Double
        let height: Double
        let isPinned: Bool
        let originalPosition: GraphPoint2D
    }

    /// 【职责说明】：跨越两层以上长边的虚拟插层节点序号链条记录。
    /// 【设计模式】：路径链元数据。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct LongEdgeDummyChain {
        let originalEdgeId: UUID
        let isReversed: Bool
        let dummyVertexIds: [Int]
    }

    /// 【职责说明】：完成虚拟插层后的分层有向无环完整工作图。
    /// 【设计模式】：内部工作图容器。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct LayeredSugiyamaGraph {
        let vertices: [SugiyamaVertex]
        let layers: [[Int]]
        let outNeighbors: [[Int]]
        let inNeighbors: [[Int]]
        let longEdgeChains: [LongEdgeDummyChain]
    }

    private func insertDummyVertices(
        adjacency: DirectedAdjacencyGraph,
        dag: DAGProjection,
        layerByActiveNode: [Int],
        flowDirection: HierarchicalFlowDirection
    ) -> LayeredSugiyamaGraph {
        let maxLayer = layerByActiveNode.max() ?? 0
        var vertices: [SugiyamaVertex] = []
        var activeToVertexId = Array(repeating: -1, count: dag.activeNodeIndices.count)

        for (activePos, origIdx) in dag.activeNodeIndices.enumerated() {
            let node = adjacency.nodes[origIdx]
            let vid = vertices.count
            activeToVertexId[activePos] = vid
            vertices.append(
                SugiyamaVertex(
                    id: vid,
                    layer: layerByActiveNode[activePos],
                    isDummy: false,
                    originalNodeIndex: origIdx,
                    width: node.width,
                    height: node.height,
                    isPinned: node.isPinnedPosition,
                    originalPosition: node.centerPoint
                )
            )
        }

        var unitEdges: [(u: Int, v: Int)] = []
        var longChains: [LongEdgeDummyChain] = []

        for dagEdge in dag.edges {
            let uVid = activeToVertexId[dagEdge.fromActiveIdx]
            let vVid = activeToVertexId[dagEdge.toActiveIdx]
            let layerU = vertices[uVid].layer
            let layerV = vertices[vVid].layer
            let span = layerV - layerU

            if span <= 1 {
                unitEdges.append((uVid, vVid))
            } else {
                var prevVid = uVid
                var chainDummies: [Int] = []
                for stepLayer in (layerU + 1)..<layerV {
                    let dummyVid = vertices.count
                    let dummyW = flowDirection == .topToBottom ? parameters.dummyNodeWidth : 20.0
                    let dummyH = flowDirection == .topToBottom ? 20.0 : parameters.dummyNodeWidth
                    vertices.append(
                        SugiyamaVertex(
                            id: dummyVid,
                            layer: stepLayer,
                            isDummy: true,
                            originalNodeIndex: nil,
                            width: dummyW,
                            height: dummyH,
                            isPinned: false,
                            originalPosition: .zero
                        )
                    )
                    unitEdges.append((prevVid, dummyVid))
                    chainDummies.append(dummyVid)
                    prevVid = dummyVid
                }
                unitEdges.append((prevVid, vVid))
                longChains.append(
                    LongEdgeDummyChain(
                        originalEdgeId: dagEdge.originalEdgeId,
                        isReversed: dagEdge.isReversed,
                        dummyVertexIds: chainDummies
                    )
                )
            }
        }

        let totalVertices = vertices.count
        var layers = Array(repeating: [Int](), count: maxLayer + 1)
        for v in vertices {
            layers[v.layer].append(v.id)
        }

        var outNeighbors = Array(repeating: [Int](), count: totalVertices)
        var inNeighbors = Array(repeating: [Int](), count: totalVertices)
        for (u, v) in unitEdges {
            outNeighbors[u].append(v)
            inNeighbors[v].append(u)
        }

        return LayeredSugiyamaGraph(
            vertices: vertices,
            layers: layers,
            outNeighbors: outNeighbors,
            inNeighbors: inNeighbors,
            longEdgeChains: longChains
        )
    }

    // MARK: - Phase 4：Barycenter + Transpose 交叉最小化 + Fenwick 计数

    private func minimizeEdgeCrossings(
        layeredGraph: LayeredSugiyamaGraph,
        maxSweeps: Int
    ) -> (layers: [[Int]], initialCrossings: Int, finalCrossings: Int) {
        var current = layeredGraph.layers
        guard current.count >= 2 else { return (current, 0, 0) }

        // 按已有位置做初始拓扑顺序预排，减少冷启动无序交叉
        for layerIdx in current.indices {
            current[layerIdx].sort { lhs, rhs in
                let xL = layeredGraph.vertices[lhs].originalPosition.x
                let xR = layeredGraph.vertices[rhs].originalPosition.x
                if abs(xL - xR) > 1e-3 { return xL < xR }
                return lhs < rhs
            }
        }

        let initialCrossings = totalGraphCrossings(layers: current, layeredGraph: layeredGraph)
        var bestLayers = current
        var bestCrossings = initialCrossings

        if initialCrossings == 0 {
            return (bestLayers, 0, 0)
        }

        for sweep in 0..<maxSweeps {
            let downward = (sweep % 2 == 0)
            if downward {
                for l in 1..<current.count {
                    reorderLayerByBarycenter(
                        layerIndex: l,
                        fixedNeighborLayer: current[l - 1],
                        useIncomingNeighbors: true,
                        layers: &current,
                        layeredGraph: layeredGraph
                    )
                }
            } else {
                for l in stride(from: current.count - 2, through: 0, by: -1) {
                    reorderLayerByBarycenter(
                        layerIndex: l,
                        fixedNeighborLayer: current[l + 1],
                        useIncomingNeighbors: false,
                        layers: &current,
                        layeredGraph: layeredGraph
                    )
                }
            }

            // 相邻交换局部搜素（Transpose Polish）进一步榨干残余交叉
            transposePolish(layers: &current, layeredGraph: layeredGraph)

            let crossings = totalGraphCrossings(layers: current, layeredGraph: layeredGraph)
            if crossings < bestCrossings {
                bestCrossings = crossings
                bestLayers = current
                if bestCrossings == 0 { break }
            }
        }

        return (bestLayers, initialCrossings, bestCrossings)
    }

    private func reorderLayerByBarycenter(
        layerIndex: Int,
        fixedNeighborLayer: [Int],
        useIncomingNeighbors: Bool,
        layers: inout [[Int]],
        layeredGraph: LayeredSugiyamaGraph
    ) {
        var fixedOrderMap: [Int: Int] = [:]
        for (pos, vid) in fixedNeighborLayer.enumerated() {
            fixedOrderMap[vid] = pos
        }

        let existing = layers[layerIndex]
        var scored: [(vid: Int, barycenter: Double, originalPos: Int)] = []
        scored.reserveCapacity(existing.count)

        for (pos, vid) in existing.enumerated() {
            let neighbors = useIncomingNeighbors ? layeredGraph.inNeighbors[vid] : layeredGraph.outNeighbors[vid]
            let neighborPositions = neighbors.compactMap { fixedOrderMap[$0] }.sorted()
            let metric: Double
            if neighborPositions.isEmpty {
                metric = Double(pos)
            } else if neighborPositions.count % 2 == 1 {
                // 使用带权中位数 + 质心微调避免偶数邻居偏置
                let sum = neighborPositions.reduce(0, +)
                let avg = Double(sum) / Double(neighborPositions.count)
                let median = Double(neighborPositions[neighborPositions.count / 2])
                metric = 0.65 * avg + 0.35 * median
            } else {
                let mid = neighborPositions.count / 2
                let median = Double(neighborPositions[mid - 1] + neighborPositions[mid]) * 0.5
                let avg = Double(neighborPositions.reduce(0, +)) / Double(neighborPositions.count)
                metric = 0.65 * avg + 0.35 * median
            }
            scored.append((vid, metric, pos))
        }

        scored.sort { lhs, rhs in
            if abs(lhs.barycenter - rhs.barycenter) > 1e-6 {
                return lhs.barycenter < rhs.barycenter
            }
            return lhs.originalPos < rhs.originalPos
        }

        layers[layerIndex] = scored.map(\.vid)
    }

    private func transposePolish(layers: inout [[Int]], layeredGraph: LayeredSugiyamaGraph) {
        var improved = true
        var pass = 0
        while improved && pass < 4 {
            improved = false
            pass += 1
            for l in layers.indices where layers[l].count >= 2 {
                for idx in 0..<(layers[l].count - 1) {
                    let before = localPairCrossings(layerIndex: l, layers: layers, layeredGraph: layeredGraph)
                    layers[l].swapAt(idx, idx + 1)
                    let after = localPairCrossings(layerIndex: l, layers: layers, layeredGraph: layeredGraph)
                    if after < before {
                        improved = true
                    } else {
                        layers[l].swapAt(idx, idx + 1)
                    }
                }
            }
        }
    }

    private func localPairCrossings(
        layerIndex: Int,
        layers: [[Int]],
        layeredGraph: LayeredSugiyamaGraph
    ) -> Int {
        var total = 0
        if layerIndex > 0 {
            total += countBipartiteCrossings(
                upperLayer: layers[layerIndex - 1],
                lowerLayer: layers[layerIndex],
                outNeighbors: layeredGraph.outNeighbors
            )
        }
        if layerIndex + 1 < layers.count {
            total += countBipartiteCrossings(
                upperLayer: layers[layerIndex],
                lowerLayer: layers[layerIndex + 1],
                outNeighbors: layeredGraph.outNeighbors
            )
        }
        return total
    }

    private func totalGraphCrossings(
        layers: [[Int]],
        layeredGraph: LayeredSugiyamaGraph
    ) -> Int {
        guard layers.count >= 2 else { return 0 }
        var total = 0
        for l in 0..<(layers.count - 1) {
            total += countBipartiteCrossings(
                upperLayer: layers[l],
                lowerLayer: layers[l + 1],
                outNeighbors: layeredGraph.outNeighbors
            )
        }
        return total
    }

    /// 使用树状数组（Fenwick Tree）在 O(E log V) 时间内精确计算相邻两层之间的交叉边数（公开方法以支持单测断言）。
    ///
    /// 【业务意图】：精准统计相邻层级间真实产生相交的边对数，用于衡量 Sugiyama 交叉消除成效。
    /// 【边界条件】：同源节点 `1->N` 扇出的目标按下层序号严格升序排列，避免同源扇出误计为交叉。
    /// 【副作用说明】：纯函数无副作用。
    public func countBipartiteCrossings(
        upperLayer: [Int],
        lowerLayer: [Int],
        outNeighbors: [[Int]]
    ) -> Int {
        guard !upperLayer.isEmpty, !lowerLayer.isEmpty else { return 0 }
        var lowerRank: [Int: Int] = [:]
        lowerRank.reserveCapacity(lowerLayer.count)
        for (idx, vid) in lowerLayer.enumerated() {
            lowerRank[vid] = idx + 1 // 1-based for Fenwick
        }

        // 按上层从左到右扫描，若同一上层节点有多条出边，按目标下层下标升序排列，确保 1->N 扇出自身不会计为交叉
        var targetSequence: [Int] = []
        for u in upperLayer {
            let targets = outNeighbors[u].compactMap { lowerRank[$0] }.sorted(by: <)
            targetSequence.append(contentsOf: targets)
        }

        let treeSize = lowerLayer.count
        var bit = Array(repeating: 0, count: treeSize + 1)

        func add(_ idx: Int, _ val: Int) {
            var i = idx
            while i <= treeSize {
                bit[i] += val
                i += i & (-i)
            }
        }

        func prefixSum(_ idx: Int) -> Int {
            var i = idx
            var s = 0
            while i > 0 {
                s += bit[i]
                i -= i & (-i)
            }
            return s
        }

        var crossings = 0
        var insertedTotal = 0
        for targetRank in targetSequence {
            // 当前已插入且下标严格大于 targetRank 的边均与之形成交叉
            let leqCount = prefixSum(targetRank)
            crossings += (insertedTotal - leqCount)
            add(targetRank, 1)
            insertedTotal += 1
        }
        return crossings
    }

    // MARK: - Phase 5：矩形感知的中心对齐坐标分配

    private func assignRectangularCoordinates(
        layeredGraph: LayeredSugiyamaGraph,
        orderedLayers: [[Int]],
        flowDirection: HierarchicalFlowDirection,
        canvasSize: GraphCanvasSize,
        siblingGap: Double,
        layerGap: Double,
        relaxationPasses: Int
    ) -> (positions: [GraphPoint2D], totalBounds: GraphRect2D) {
        let totalV = layeredGraph.vertices.count
        var primaryCoord = Array(repeating: 0.0, count: totalV) // 层内坐标（T2B 时为 X，L2R 时为 Y）
        var depthCoord = Array(repeating: 0.0, count: totalV)   // 层间坐标（T2B 时为 Y，L2R 时为 X）

        // 1. 计算每一层的层厚度（该层最大卡片高/宽）及层中心坐标
        var layerCenterDepths: [Double] = []
        var cursorDepth = 0.0
        for (lIdx, layer) in orderedLayers.enumerated() {
            let maxLayerThickness = layer.map { vid -> Double in
                let v = layeredGraph.vertices[vid]
                return flowDirection == .topToBottom ? v.height : v.width
            }.max() ?? 94.0

            if lIdx == 0 {
                cursorDepth = maxLayerThickness * 0.5
            } else {
                let prevThickness = orderedLayers[lIdx - 1].map { vid -> Double in
                    let v = layeredGraph.vertices[vid]
                    return flowDirection == .topToBottom ? v.height : v.width
                }.max() ?? 94.0
                cursorDepth += prevThickness * 0.5 + layerGap + maxLayerThickness * 0.5
            }
            layerCenterDepths.append(cursorDepth)
            for vid in layer {
                depthCoord[vid] = cursorDepth
            }
        }

        // 2. 初始层内紧凑排布（按真实矩形宽度/高度 + siblingGap 居中放置）
        func spanExtent(_ vid: Int) -> Double {
            let v = layeredGraph.vertices[vid]
            return flowDirection == .topToBottom ? v.width : v.height
        }

        for layer in orderedLayers {
            let widths = layer.map { spanExtent($0) }
            let totalWidth = widths.reduce(0.0, +) + siblingGap * Double(max(0, layer.count - 1))
            var xCursor = -totalWidth * 0.5
            for (idx, vid) in layer.enumerated() {
                let w = widths[idx]
                primaryCoord[vid] = xCursor + w * 0.5
                xCursor += w + siblingGap
            }
        }

        // 3. 多轮上下向质心对齐 + 严格保序无重叠推挤（类似 Brandes-Köpf 的直链拉直）
        for pass in 0..<relaxationPasses {
            let downSweep = (pass % 2 == 0)
            let layerRange: [Int] = downSweep ? Array(1..<orderedLayers.count) : Array((0..<(orderedLayers.count - 1)).reversed())

            for l in layerRange {
                let layer = orderedLayers[l]
                guard !layer.isEmpty else { continue }

                var targets = Array(repeating: 0.0, count: layer.count)
                for (pos, vid) in layer.enumerated() {
                    let parents = layeredGraph.inNeighbors[vid]
                    let children = layeredGraph.outNeighbors[vid]
                    let refs = downSweep ? (parents.isEmpty ? children : parents) : (children.isEmpty ? parents : children)

                    if refs.isEmpty {
                        targets[pos] = primaryCoord[vid]
                    } else {
                        let refCoords = refs.map { primaryCoord[$0] }.sorted()
                        let mid = refCoords.count / 2
                        let median = refCoords.count % 2 == 1
                            ? refCoords[mid]
                            : (refCoords[mid - 1] + refCoords[mid]) * 0.5
                        // 对虚拟节点赋予更快拉直权重，使跨层线尽可能垂直笔直
                        let alpha = layeredGraph.vertices[vid].isDummy ? 0.85 : 0.62
                        targets[pos] = primaryCoord[vid] * (1.0 - alpha) + median * alpha
                    }
                }

                // 左向右、右向左双向推挤约束，保证既居中又不互相重叠且严格保持交叉最小化排好的序
                enforceLayerMonotonicSpacing(
                    layer: layer,
                    desiredCoords: &targets,
                    spanExtent: spanExtent,
                    siblingGap: siblingGap
                )
                for (pos, vid) in layer.enumerated() {
                    primaryCoord[vid] = targets[pos]
                }
            }
        }

        // 4. 转换回二维平面坐标，并将整体重心对齐到画布中央（若有固定节点则尽量靠近原重心或居中）
        var rawPositions = Array(repeating: GraphPoint2D.zero, count: totalV)
        for vid in 0..<totalV {
            if flowDirection == .topToBottom {
                rawPositions[vid] = GraphPoint2D(x: primaryCoord[vid], y: depthCoord[vid])
            } else {
                rawPositions[vid] = GraphPoint2D(x: depthCoord[vid], y: primaryCoord[vid])
            }
        }

        // 仅基于非虚拟真实卡片计算外接框进行画布居中偏移
        let realRects = layeredGraph.vertices.compactMap { v -> GraphRect2D? in
            guard !v.isDummy else { return nil }
            return GraphRect2D(center: rawPositions[v.id], width: v.width, height: v.height)
        }
        let rawBounds = GraphRect2D.boundingRect(of: realRects) ?? GraphRect2D(x: 0, y: 0, width: 300, height: 300)
        let targetCenter = GraphPoint2D(x: canvasSize.width * 0.5, y: canvasSize.height * 0.5)
        let shift = rawBounds.center.vector(to: targetCenter)

        let shiftedPositions = rawPositions.map { $0.translated(by: shift) }
        let finalBounds = GraphRect2D(
            origin: rawBounds.origin.translated(by: shift),
            size: rawBounds.size
        )
        return (shiftedPositions, finalBounds)
    }

    private func enforceLayerMonotonicSpacing(
        layer: [Int],
        desiredCoords: inout [Double],
        spanExtent: (Int) -> Double,
        siblingGap: Double
    ) {
        guard layer.count >= 2 else { return }

        // 先保留原始重心以便防偏移漂移
        let originalMean = desiredCoords.reduce(0.0, +) / Double(desiredCoords.count)

        // 左到右扫描：确保右边卡片不压入左边卡片
        for i in 1..<layer.count {
            let minAllowed = desiredCoords[i - 1] + (spanExtent(layer[i - 1]) + spanExtent(layer[i])) * 0.5 + siblingGap
            if desiredCoords[i] < minAllowed {
                desiredCoords[i] = minAllowed
            }
        }

        // 右到左拉回：尽量消解向右单边挤压造成的偏心，保持中段对齐感
        for i in stride(from: layer.count - 2, through: 0, by: -1) {
            let maxAllowed = desiredCoords[i + 1] - ((spanExtent(layer[i]) + spanExtent(layer[i + 1])) * 0.5 + siblingGap)
            if desiredCoords[i] > maxAllowed {
                desiredCoords[i] = maxAllowed
            }
        }

        // 恢复局部均值锚点
        let shiftedMean = desiredCoords.reduce(0.0, +) / Double(desiredCoords.count)
        let recenterDelta = originalMean - shiftedMean
        for i in desiredCoords.indices {
            desiredCoords[i] += recenterDelta
        }
    }

    // MARK: - 拐点提取与孤立托盘区排列

    private func extractEdgeWaypoints(
        layeredGraph: LayeredSugiyamaGraph,
        positions: [GraphPoint2D],
        dag: DAGProjection
    ) -> [UUID: [GraphPoint2D]] {
        var result: [UUID: [GraphPoint2D]] = [:]
        for chain in layeredGraph.longEdgeChains where !chain.dummyVertexIds.isEmpty {
            let pts = chain.dummyVertexIds.map { positions[$0] }
            result[chain.originalEdgeId] = chain.isReversed ? Array(pts.reversed()) : pts
        }
        return result
    }

    private func arrangeIsolatedGrid(
        indices: [Int],
        adjacency: DirectedAdjacencyGraph,
        origin: GraphPoint2D,
        canvasWidth: Double,
        siblingGap: Double,
        layerGap: Double,
        centered: Bool
    ) -> [GraphNode] {
        guard !indices.isEmpty else { return [] }
        let sampleW = indices.map { adjacency.nodes[$0].width }.max() ?? 216.0
        let sampleH = indices.map { adjacency.nodes[$0].height }.max() ?? 94.0
        let cellW = sampleW + siblingGap
        let cellH = sampleH + layerGap * 0.65

        let maxCols = max(1, min(4, Int(max(canvasWidth, cellW) / cellW)))
        let cols = min(indices.count, maxCols)
        let rows = (indices.count + cols - 1) / cols
        let totalH = Double(max(1, rows - 1)) * cellH

        var arranged: [GraphNode] = []
        arranged.reserveCapacity(indices.count)
        for (i, origIdx) in indices.enumerated() {
            let row = i / cols
            let col = i % cols
            let itemsInThisRow = (row == rows - 1) ? (indices.count - row * cols) : cols
            let rowSpan = Double(max(0, itemsInThisRow - 1)) * cellW
            let x = origin.x - rowSpan * 0.5 + Double(col) * cellW
            let yOffset = centered ? (Double(row) * cellH - totalH * 0.5) : (Double(row) * cellH)
            let y = origin.y + yOffset

            var node = adjacency.nodes[origIdx]
            if !node.isPinnedPosition {
                node.positionX = x
                node.positionY = y
            }
            arranged.append(node)
        }
        return arranged
    }
}
