import Foundation

/// 【职责说明】：图谱边关系语义权重与拓扑分析辅助扩展，为拓扑排序、关键路径与反馈边削减提供统一语义度量。
/// 【设计模式】：扩展策略映射 (Metadata Strategy Extension)。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public extension EdgeRelationType {
    /// 关系边在因果推理深度上的结构权重（数值越高越代表核心正向因果支柱）。
    var causalReasoningWeight: Double {
        switch self {
        case .causal: return 1.00
        case .prerequisite: return 0.90
        case .component: return 0.78
        case .counterexample: return 0.55
        case .contrast: return 0.42
        case .analogy: return 0.30
        }
    }

    /// 关系边是否属于构建有向推导主干的强因果/前置类别。
    var isCoreCausalSpine: Bool {
        switch self {
        case .causal, .prerequisite, .component: return true
        case .analogy, .counterexample, .contrast: return false
        }
    }
}

/// 【职责说明】：带索引的高性能有向图与无向邻接表投影容器，将 `UUID` 映射为紧凑整数下标 `0..<nodeCount`。
/// 【设计模式】：邻接索引适配器 (Indexed Graph Adapter)。
/// 【设计原则】：遵循单一职责原则(SRP)与代码复用原则(DRY)，供拓扑分析、分层布局、放射布局与盲点传播共用。
public struct DirectedAdjacencyGraph: Sendable {
    /// 按确定性排序后的节点数组。
    public let nodes: [GraphNode]
    /// 节点 `UUID` 到紧凑数组下标的映射表。
    public let indexByNodeId: [UUID: Int]
    /// 过滤掉悬空端点后的有效有向边列表（含自环）。
    public let validEdges: [GraphEdge]
    /// 过滤掉自环后的简单有向边列表。
    public let nonSelfEdges: [GraphEdge]
    /// 检出的自环边列表（`sourceNodeId == targetNodeId`）。
    public let selfLoopEdges: [GraphEdge]
    /// 忽略了悬空端点（节点不存在）的无效边数量。
    public let danglingEdgeCount: Int
    /// 出边索引邻接表：`outgoingEdgeIndices[u]` 存放以 `u` 为起点的 `validEdges` 下标。
    public let outgoingEdgeIndices: [[Int]]
    /// 入边索引邻接表：`incomingEdgeIndices[v]` 存放以 `v` 为终点的 `validEdges` 下标。
    public let incomingEdgeIndices: [[Int]]
    /// 无自环出邻节点下标集合（保持确定性去重顺序）。
    public let outNeighbors: [[Int]]
    /// 无自环入邻节点下标集合（保持确定性去重顺序）。
    public let inNeighbors: [[Int]]
    /// 无向邻接节点下标集合（用于弱连通分量与割点/桥识别）。
    public let undirectedNeighbors: [[Int]]

    public var nodeCount: Int { nodes.count }
    public var edgeCount: Int { validEdges.count }

    /// 从领域层 `ConceptGraph` 构建确定性压缩邻接索引结构。
    ///
    /// 【业务意图】：将基于 `UUID` 的字典查找降维为常数时间 `Int` 数组随机访问，并隔离悬空边与重复节点。
    /// 【边界条件】：若输入存在重复 `UUID` 节点，仅保留首次出现项；悬空边（起终点任一缺失）计入 `danglingEdgeCount` 后剔除。
    /// 【副作用说明】：纯构造，无副作用。
    public init(graph: ConceptGraph) {
        var seenIds = Set<UUID>()
        var deduplicated: [GraphNode] = []
        deduplicated.reserveCapacity(graph.nodes.count)
        for node in graph.nodes {
            if seenIds.insert(node.id).inserted {
                deduplicated.append(node.sanitized())
            }
        }
        // 按 UUID 字符串稳定排序，确保所有算法结果在 Swift 集合遍历下严格可复现
        deduplicated.sort { $0.id.uuidString < $1.id.uuidString }
        self.nodes = deduplicated

        var idToIndex: [UUID: Int] = [:]
        idToIndex.reserveCapacity(deduplicated.count)
        for (idx, node) in deduplicated.enumerated() {
            idToIndex[node.id] = idx
        }
        self.indexByNodeId = idToIndex

        // 对边也进行确定性排序，避免因为序列化顺序差异引起环提取或拓扑序抖动
        let sortedEdges = graph.edges.sorted {
            if $0.sourceNodeId.uuidString != $1.sourceNodeId.uuidString {
                return $0.sourceNodeId.uuidString < $1.sourceNodeId.uuidString
            }
            if $0.targetNodeId.uuidString != $1.targetNodeId.uuidString {
                return $0.targetNodeId.uuidString < $1.targetNodeId.uuidString
            }
            return $0.id.uuidString < $1.id.uuidString
        }

        let n = deduplicated.count
        var valid: [GraphEdge] = []
        var nonSelf: [GraphEdge] = []
        var selfLoops: [GraphEdge] = []
        var dangling = 0

        var outEdgeIdx = Array(repeating: [Int](), count: n)
        var inEdgeIdx = Array(repeating: [Int](), count: n)
        var outAdjSets = Array(repeating: Set<Int>(), count: n)
        var inAdjSets = Array(repeating: Set<Int>(), count: n)
        var undirSets = Array(repeating: Set<Int>(), count: n)

        for edge in sortedEdges {
            guard let u = idToIndex[edge.sourceNodeId], let v = idToIndex[edge.targetNodeId] else {
                dangling += 1
                continue
            }
            let edgePosition = valid.count
            valid.append(edge)
            outEdgeIdx[u].append(edgePosition)
            inEdgeIdx[v].append(edgePosition)

            if u == v {
                selfLoops.append(edge)
            } else {
                nonSelf.append(edge)
                outAdjSets[u].insert(v)
                inAdjSets[v].insert(u)
                undirSets[u].insert(v)
                undirSets[v].insert(u)
            }
        }

        self.validEdges = valid
        self.nonSelfEdges = nonSelf
        self.selfLoopEdges = selfLoops
        self.danglingEdgeCount = dangling
        self.outgoingEdgeIndices = outEdgeIdx
        self.incomingEdgeIndices = inEdgeIdx
        self.outNeighbors = outAdjSets.map { $0.sorted() }
        self.inNeighbors = inAdjSets.map { $0.sorted() }
        self.undirectedNeighbors = undirSets.map { $0.sorted() }
    }

    /// 获取节点总度数（无自环入度 + 无自环出度 + 自环数*2）。
    public func totalDegree(of index: Int) -> Int {
        guard index >= 0 && index < nodeCount else { return 0 }
        return incomingEdgeIndices[index].count + outgoingEdgeIndices[index].count
    }

    /// 获取唯一去重后的入邻点数。
    public func uniqueInDegree(of index: Int) -> Int {
        guard index >= 0 && index < nodeCount else { return 0 }
        return inNeighbors[index].count
    }

    /// 获取唯一去重后的出邻点数。
    public func uniqueOutDegree(of index: Int) -> Int {
        guard index >= 0 && index < nodeCount else { return 0 }
        return outNeighbors[index].count
    }

    /// 查询节点 `u` 到 `v` 之间的全部有向边。
    public func edges(from u: Int, to v: Int) -> [GraphEdge] {
        guard u >= 0, u < nodeCount, v >= 0, v < nodeCount else { return [] }
        let targetId = nodes[v].id
        return outgoingEdgeIndices[u]
            .map { validEdges[$0] }
            .filter { $0.targetNodeId == targetId }
    }
}

/// 【职责说明】：Tarjan 强连通分量提取结果，精准识别所有循环论证团块。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct TarjanSCCResult: Hashable, Sendable {
    /// 按拓扑逆序排列的所有强连通分量（每个子数组为节点 ID 列表）。
    public let components: [[UUID]]
    /// 真正形成有向环的分量（节点数 `>= 2`，或节点数为 `1` 且存在自环）。
    public let cyclicComponents: [[UUID]]
    /// 所有落入任意有向环中的节点 ID 集合。
    public let cyclicNodeIds: Set<UUID>

    public var hasCycle: Bool { !cyclicComponents.isEmpty }
}

/// 【职责说明】：有向环的精确闭合路径条目，支持高亮显示具体循环论证链路。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ElementaryCycle: Identifiable, Hashable, Sendable {
    /// 【职责说明】：有向环的几何结构分类（自环、二元相互循环、多元因果循环）。
    /// 【设计模式】：枚举值对象。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public enum CycleKind: String, Codable, Hashable, Sendable {
        case selfLoop
        case mutualPair
        case multiHopLoop

        public var japaneseTitle: String {
            switch self {
            case .selfLoop: return "自己循環"
            case .mutualPair: return "相互循環論法"
            case .multiHopLoop: return "多段因果ループ"
            }
        }
    }

    public let id: String
    /// 按闭环顺序排列的节点 ID（首尾相接，不含末尾重复节点）。
    public let nodeIds: [UUID]
    /// 组成该环的有向边 ID 列表（长度等于 `nodeIds.count`）。
    public let edgeIds: [UUID]
    /// 节点日语标题顺序展示。
    public let nodeTitles: [String]
    /// 环类别。
    public let kind: CycleKind
    /// 环中涉及核心因果/前置边的比例。
    public let causalPurityRatio: Double
    /// 面向日本学习者的自然日语循环论证提示文本。
    public let japaneseDescription: String
}

/// 【职责说明】：消除图谱有向环的反馈弧切分建议（建议打破或反向哪一条连线以理清因果方向）。
/// 【设计模式】：建议值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FeedbackArcSuggestion: Identifiable, Hashable, Sendable {
    public var id: UUID { edgeId }
    public let edgeId: UUID
    public let sourceNodeId: UUID
    public let targetNodeId: UUID
    public let relationType: EdgeRelationType
    public let japaneseReason: String
}

/// 【职责说明】：Kahn 拓扑排序与关键因果链分析结果。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct TopologicalSortResult: Hashable, Sendable {
    /// 若整张图（或忽略自环后）为 DAG，则为完整拓扑序列；有环时为已剥离出的前置无环前缀序列。
    public let orderedNodeIds: [UUID]
    /// 每个节点在最长因果链中的层级深度（`0` 表示根因层）。
    public let layerByNodeId: [UUID: Int]
    /// 因陷入环路或被环路下游阻断而未能进入 Kahn 序列的节点 ID。
    public let blockedNodeIds: [UUID]
    /// 最长无环因果路径的节点序列。
    public let longestCausalPathNodeIds: [UUID]
    /// 最长无环因果路径的加权总得分。
    public let longestCausalPathWeight: Double
    /// 图谱是否为严格有向无环图（DAG）。
    public let isStrictlyAcyclic: Bool
}

/// 【职责说明】：基于无向图的弱连通分量、桥边与割点（结构咽喉节点）检测结果。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct BridgeAnalysisResult: Hashable, Sendable {
    /// 弱连通分量集合（每个子数组为同属一张连通网的节点 ID）。
    public let weaklyConnectedComponents: [[UUID]]
    /// 最大连通子图节点数占总节点数的比例（`0.0 ~ 1.0`）。
    public let giantComponentRatio: Double
    /// 割点（Articulation Point）节点 ID：移除该概念后，知识网会分裂为多个碎片。
    public let articulationNodeIds: [UUID]
    /// 桥接边（Bridge Edge）ID：图谱中不可替代的单点脆弱连线。
    public let bridgeEdgeIds: [UUID]
}

/// 【职责说明】：图谱节点结构角色分类与介数中心度指标。
/// 【设计模式】：分析数据实体。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct NodeStructuralMetrics: Identifiable, Hashable, Sendable {
    /// 【职责说明】：概念节点在有向知识网络中的拓扑结构角色分类。
    /// 【设计模式】：角色描述枚举。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public enum StructuralRole: String, Codable, Hashable, Sendable {
        /// 孤立概念（无入边且无出边）。
        case isolated
        /// 根因起点（入度为 0，出度 > 0）。
        case rootCause
        /// 结论汇点（入度 > 0，出度为 0）。
        case conclusionSink
        /// 因果枢纽 / 咽喉桥梁（高度数或高介数）。
        case causalHub
        /// 处于循环论证中的节点。
        case cyclicMember
        /// 常规中间推理节点。
        case intermediate

        public var japaneseLabel: String {
            switch self {
            case .isolated: return "孤立ノード"
            case .rootCause: return "根本原因・前提"
            case .conclusionSink: return "帰結・結論"
            case .causalHub: return "中核ハブ"
            case .cyclicMember: return "循環ループ内"
            case .intermediate: return "中間メカニズム"
            }
        }
    }

    public var id: UUID { nodeId }
    public let nodeId: UUID
    public let title: String
    public let inDegree: Int
    public let outDegree: Int
    public let betweennessCentrality: Double
    public let causalDepth: Int
    public let role: StructuralRole
}

/// 【职责说明】：图谱拓扑健康诊断单条可操作建议（全日语呈现）。
/// 【设计模式】：诊断条目值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct TopologyDiagnosticItem: Identifiable, Hashable, Sendable {
    /// 【职责说明】：图谱拓扑健康诊断告警的严重等级枚举。
    /// 【设计模式】：可比分级枚举。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public enum Severity: Int, Codable, Comparable, Hashable, Sendable {
        case info = 1
        case warning = 2
        case critical = 3

        public static func < (lhs: Severity, rhs: Severity) -> Bool {
            lhs.rawValue < rhs.rawValue
        }

        public var japaneseLabel: String {
            switch self {
            case .info: return "改善ヒント"
            case .warning: return "構造注意"
            case .critical: return "重大欠陥"
            }
        }
    }

    public let id: String
    public let severity: Severity
    public let title: String
    public let detail: String
    public let relatedNodeIds: [UUID]
    public let relatedEdgeIds: [UUID]
}

/// 【职责说明】：图谱结构完整度评分明细分解，让评分透明可解释。
/// 【设计模式】：评分分解值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct StructuralIntegrityBreakdown: Hashable, Sendable {
    /// 连通性得分（`0 ~ 25`）。
    public let connectivityScore: Double
    /// 无环性得分（`0 ~ 25`）。
    public let acyclicityScore: Double
    /// 核心因果边占比得分（`0 ~ 20`）。
    public let causalEdgeRatioScore: Double
    /// 费曼 L2/L3 掌握度覆盖得分（`0 ~ 20`）。
    public let masteryCoverageScore: Double
    /// 因果推理深度与根-果完备度得分（`0 ~ 10`）。
    public let reasoningDepthScore: Double
    /// 综合结构完整度（`0.0 ~ 100.0`）。
    public let totalScore: Double
}

/// 【职责说明】：完整版图谱拓扑深度分析报告（涵盖环路、拓扑排序、最长因果链、割点桥边、中心度与日语评语）。
/// 【设计模式】：只读聚合分析报告 (Analytical Read Model)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct DetailedGraphTopologyReport: Hashable, Sendable {
    public let summary: GraphTopologySummary
    public let sccResult: TarjanSCCResult
    public let elementaryCycles: [ElementaryCycle]
    public let feedbackArcSuggestions: [FeedbackArcSuggestion]
    public let topologicalSort: TopologicalSortResult
    public let bridgeAnalysis: BridgeAnalysisResult
    public let conclusionSinkNodeIds: [UUID]
    public let nodeMetrics: [NodeStructuralMetrics]
    public let integrityBreakdown: StructuralIntegrityBreakdown
    public let causalEdgeRatio: Double
    public let l2OrHigherCoverageRatio: Double
    public let edgeCountByRelation: [EdgeRelationType: Int]
    public let diagnostics: [TopologyDiagnosticItem]
    public let japaneseOverallEvaluation: String
}

/// 【职责说明】：图谱拓扑与完整度分析引擎，实现 Tarjan SCC、Johnson 精确环路提取、Kahn 拓扑排序、DAG 最长因果链、割点桥边与结构完整度评估。
/// 【设计模式】：分析引擎外观 + 策略分解 (Analyzer Facade)。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)，严格实现 `IGraphTopologyAnalyzer` 并保持无状态 `Sendable`。
public struct GraphTopologyAnalyzer: IGraphTopologyAnalyzer, Sendable {
    private let maxTrackedCycles: Int
    private let maxCycleHopLength: Int

    public init(maxTrackedCycles: Int = 24, maxCycleHopLength: Int = 14) {
        self.maxTrackedCycles = max(1, maxTrackedCycles)
        self.maxCycleHopLength = max(2, maxCycleHopLength)
    }

    /// 执行标准图谱拓扑分析并返回领域接口摘要。
    ///
    /// 【业务意图】：满足 `IGraphTopologyAnalyzer` 协议契约，为 UI 顶栏与诊断徽章提供核心拓扑指标。
    /// 【边界条件】：空图返回无环、零度、满分 0 摘要；单节点图谱正确识别为孤立节点并避免除以零。
    /// 【副作用说明】：纯函数无副作用。
    public func analyzeTopology(graph: ConceptGraph) -> GraphTopologySummary {
        analyzeDetailed(graph: graph).summary
    }

    /// 执行全量深度拓扑分析并生成详尽的结构化诊断报告与日语评语。
    ///
    /// 【业务意图】：在图谱面板侧边检验区、欠损図解生成前、以及盲点扩散前一次性获取完整图论指标。
    /// 【边界条件】：支持含自环、平行多重边、悬空引用、非连通子岛与稠密环路的任意图结构，时间复杂度与递归深度均受安全限制。
    /// 【副作用说明】：纯计算无持久层或可变共享状态副作用。
    public func analyzeDetailed(graph: ConceptGraph) -> DetailedGraphTopologyReport {
        let adjacency = DirectedAdjacencyGraph(graph: graph)

        guard adjacency.nodeCount > 0 else {
            return emptyReport()
        }

        let sccResult = computeTarjanSCC(adjacency: adjacency)
        let cycles = extractElementaryCycles(adjacency: adjacency, scc: sccResult)
        let topoResult = computeKahnAndLongestCausalPath(adjacency: adjacency, scc: sccResult)
        let bridgeResult = computeWeakComponentsAndBridges(adjacency: adjacency)
        let feedbackArcs = computeGreedyFeedbackArcSuggestions(adjacency: adjacency, scc: sccResult)
        let betweenness = computeBrandesBetweenness(adjacency: adjacency)

        var isolatedIds: [UUID] = []
        var rootCauseIds: [UUID] = []
        var conclusionSinkIds: [UUID] = []
        var cyclicIdsArray: [UUID] = []
        var degreeSum = 0

        for idx in 0..<adjacency.nodeCount {
            let nodeId = adjacency.nodes[idx].id
            let inDeg = adjacency.incomingEdgeIndices[idx].count
            let outDeg = adjacency.outgoingEdgeIndices[idx].count
            degreeSum += (inDeg + outDeg)

            if inDeg == 0 && outDeg == 0 {
                isolatedIds.append(nodeId)
            } else {
                if inDeg == 0 && outDeg > 0 {
                    rootCauseIds.append(nodeId)
                }
                if outDeg == 0 && inDeg > 0 {
                    conclusionSinkIds.append(nodeId)
                }
            }
            if sccResult.cyclicNodeIds.contains(nodeId) {
                cyclicIdsArray.append(nodeId)
            }
        }

        let averageDegree = Double(degreeSum) / Double(adjacency.nodeCount)
        let articulationSet = Set(bridgeResult.articulationNodeIds)

        var nodeMetrics: [NodeStructuralMetrics] = []
        nodeMetrics.reserveCapacity(adjacency.nodeCount)
        for idx in 0..<adjacency.nodeCount {
            let node = adjacency.nodes[idx]
            let inDeg = adjacency.incomingEdgeIndices[idx].count
            let outDeg = adjacency.outgoingEdgeIndices[idx].count
            let centrality = betweenness[idx]
            let depth = topoResult.layerByNodeId[node.id] ?? 0
            let role = classifyNodeRole(
                nodeId: node.id,
                inDeg: inDeg,
                outDeg: outDeg,
                centrality: centrality,
                isCyclic: sccResult.cyclicNodeIds.contains(node.id),
                isArticulation: articulationSet.contains(node.id)
            )
            nodeMetrics.append(
                NodeStructuralMetrics(
                    nodeId: node.id,
                    title: node.title,
                    inDegree: inDeg,
                    outDegree: outDeg,
                    betweennessCentrality: centrality,
                    causalDepth: depth,
                    role: role
                )
            )
        }

        var edgeByRelation: [EdgeRelationType: Int] = [:]
        var coreCausalCount = 0
        for edge in adjacency.validEdges {
            edgeByRelation[edge.relationType, default: 0] += 1
            if edge.relationType.isCoreCausalSpine {
                coreCausalCount += 1
            }
        }

        let causalEdgeRatio = adjacency.edgeCount > 0
            ? Double(coreCausalCount) / Double(adjacency.edgeCount)
            : 0.0

        let l2OrHigherCount = adjacency.nodes.filter { $0.masteryLevel >= .l2CausalClosure }.count
        let l2CoverageRatio = Double(l2OrHigherCount) / Double(adjacency.nodeCount)

        let integrity = computeStructuralIntegrity(
            adjacency: adjacency,
            sccResult: sccResult,
            bridgeResult: bridgeResult,
            topoResult: topoResult,
            isolatedCount: isolatedIds.count,
            rootCauseCount: rootCauseIds.count,
            conclusionSinkCount: conclusionSinkIds.count,
            causalEdgeRatio: causalEdgeRatio,
            l2CoverageRatio: l2CoverageRatio
        )

        let summary = GraphTopologySummary(
            hasCycle: sccResult.hasCycle,
            cyclicNodeIds: cyclicIdsArray,
            isolatedNodeIds: isolatedIds,
            rootCauseNodeIds: rootCauseIds,
            averageDegree: averageDegree,
            structuralIntegrityScore: integrity.totalScore
        )

        let diagnostics = buildJapaneseDiagnostics(
            adjacency: adjacency,
            sccResult: sccResult,
            cycles: cycles,
            feedbackArcs: feedbackArcs,
            isolatedIds: isolatedIds,
            rootCauseIds: rootCauseIds,
            conclusionSinkIds: conclusionSinkIds,
            bridgeResult: bridgeResult,
            topoResult: topoResult,
            causalEdgeRatio: causalEdgeRatio,
            l2CoverageRatio: l2CoverageRatio
        )

        let overallEvaluation = synthesizeOverallEvaluation(
            adjacency: adjacency,
            integrity: integrity,
            hasCycle: sccResult.hasCycle,
            isolatedCount: isolatedIds.count,
            longestChainCount: topoResult.longestCausalPathNodeIds.count
        )

        return DetailedGraphTopologyReport(
            summary: summary,
            sccResult: sccResult,
            elementaryCycles: cycles,
            feedbackArcSuggestions: feedbackArcs,
            topologicalSort: topoResult,
            bridgeAnalysis: bridgeResult,
            conclusionSinkNodeIds: conclusionSinkIds,
            nodeMetrics: nodeMetrics,
            integrityBreakdown: integrity,
            causalEdgeRatio: causalEdgeRatio,
            l2OrHigherCoverageRatio: l2CoverageRatio,
            edgeCountByRelation: edgeByRelation,
            diagnostics: diagnostics,
            japaneseOverallEvaluation: overallEvaluation
        )
    }

    // MARK: - 1. 迭代式 Tarjan 强连通分量算法

    /// 使用显式栈迭代实现 Tarjan 强连通分量识别，完全消除深度递归导致的栈溢出隐患。
    ///
    /// 【业务意图】：精准圈定所有直接或间接互为因果的循环论证节点集合。
    /// 【边界条件】：孤立节点形成单元素 SCC，仅当存在自环边时才计为 `cyclicComponents`。
    /// 【副作用说明】：纯函数无副作用。
    public func computeTarjanSCC(adjacency: DirectedAdjacencyGraph) -> TarjanSCCResult {
        let n = adjacency.nodeCount
        guard n > 0 else {
            return TarjanSCCResult(components: [], cyclicComponents: [], cyclicNodeIds: [])
        }

        var indices = Array(repeating: -1, count: n)
        var lowlink = Array(repeating: 0, count: n)
        var onStack = Array(repeating: false, count: n)
        var tarjanStack: [Int] = []
        tarjanStack.reserveCapacity(n)

        var currentIndex = 0
        var components: [[UUID]] = []
        var cyclicComponents: [[UUID]] = []
        var cyclicNodeSet = Set<UUID>()

        /// 【职责说明】：迭代式 Tarjan 强连通分量算法的显式递归栈帧。
        /// 【设计模式】：显式栈帧值对象。
        /// 【设计原则】：遵循单一职责原则(SRP)。
        struct Frame {
            let node: Int
            var neighborCursor: Int
        }

        var callStack: [Frame] = []
        callStack.reserveCapacity(n)

        for start in 0..<n where indices[start] == -1 {
            indices[start] = currentIndex
            lowlink[start] = currentIndex
            currentIndex += 1
            tarjanStack.append(start)
            onStack[start] = true
            callStack.append(Frame(node: start, neighborCursor: 0))

            while !callStack.isEmpty {
                let topIdx = callStack.count - 1
                let u = callStack[topIdx].node
                let cursor = callStack[topIdx].neighborCursor
                let neighbors = adjacency.outNeighbors[u]

                if cursor < neighbors.count {
                    let v = neighbors[cursor]
                    callStack[topIdx].neighborCursor = cursor + 1

                    if indices[v] == -1 {
                        indices[v] = currentIndex
                        lowlink[v] = currentIndex
                        currentIndex += 1
                        tarjanStack.append(v)
                        onStack[v] = true
                        callStack.append(Frame(node: v, neighborCursor: 0))
                    } else if onStack[v] {
                        lowlink[u] = min(lowlink[u], indices[v])
                    }
                } else {
                    callStack.removeLast()
                    if let parent = callStack.last?.node {
                        lowlink[parent] = min(lowlink[parent], lowlink[u])
                    }

                    if lowlink[u] == indices[u] {
                        var sccIndices: [Int] = []
                        while let w = tarjanStack.popLast() {
                            onStack[w] = false
                            sccIndices.append(w)
                            if w == u { break }
                        }

                        // 恢复确定性顺序
                        let nodeIds = sccIndices.reversed().map { adjacency.nodes[$0].id }
                        components.append(nodeIds)

                        if sccIndices.count > 1 {
                            cyclicComponents.append(nodeIds)
                            for nid in nodeIds {
                                cyclicNodeSet.insert(nid)
                            }
                        } else if let onlyIdx = sccIndices.first {
                            let onlyId = adjacency.nodes[onlyIdx].id
                            let hasSelfLoop = adjacency.selfLoopEdges.contains { $0.sourceNodeId == onlyId }
                            if hasSelfLoop {
                                cyclicComponents.append(nodeIds)
                                cyclicNodeSet.insert(onlyId)
                            }
                        }
                    }
                }
            }
        }

        return TarjanSCCResult(
            components: components,
            cyclicComponents: cyclicComponents,
            cyclicNodeIds: cyclicNodeSet
        )
    }

    // MARK: - 2. 有界 Johnson 精确基本有向环提取

    /// 在非平凡强连通分量内部精确提取所有基本有向环路径，供 UI 逐条高亮并解释循环论证错误。
    ///
    /// 【业务意图】：将笼统的“有环”细化为具体的「概念A → 概念B → 概念C → 概念A」有向路径。
    /// 【边界条件】：受 `maxTrackedCycles` 与 `maxCycleHopLength` 双重护栏约束，即使面对全连接稠密图亦能在毫秒内返回。
    /// 【副作用说明】：纯函数无副作用。
    public func extractElementaryCycles(
        adjacency: DirectedAdjacencyGraph,
        scc: TarjanSCCResult
    ) -> [ElementaryCycle] {
        var collected: [ElementaryCycle] = []
        var seenCanonicalKeys = Set<String>()

        // 先录入所有自环（长度为 1 的基本环）
        for selfLoop in adjacency.selfLoopEdges {
            guard collected.count < maxTrackedCycles else { break }
            guard let nodeIdx = adjacency.indexByNodeId[selfLoop.sourceNodeId] else { continue }
            let node = adjacency.nodes[nodeIdx]
            let key = "self:\(node.id.uuidString)"
            if seenCanonicalKeys.insert(key).inserted {
                let desc = "「\(node.title)」が自分自身へ矢印を向けており、自己循環の説明になっています。"
                collected.append(
                    ElementaryCycle(
                        id: key,
                        nodeIds: [node.id],
                        edgeIds: [selfLoop.id],
                        nodeTitles: [node.title],
                        kind: .selfLoop,
                        causalPurityRatio: selfLoop.relationType.isCoreCausalSpine ? 1.0 : 0.0,
                        japaneseDescription: desc
                    )
                )
            }
        }

        // 对节点数 >= 2 的强连通分量执行受限 Johnson DFS 提取基本环
        for compIds in scc.cyclicComponents where compIds.count >= 2 {
            guard collected.count < maxTrackedCycles else { break }
            let compIndices = compIds.compactMap { adjacency.indexByNodeId[$0] }.sorted()
            let compSet = Set(compIndices)

            for startIdx in compIndices {
                guard collected.count < maxTrackedCycles else { break }

                // 仅探索下标 >= startIdx 的节点，确保每条基本环以最小下标节点为起点被发现一次
                var blocked = Set<Int>()
                var blockedMap: [Int: Set<Int>] = [:]
                var pathNodes: [Int] = []
                var pathEdges: [GraphEdge] = []

                func unblock(_ u: Int) {
                    var stack = [u]
                    while let curr = stack.popLast() {
                        if blocked.remove(curr) != nil {
                            if let dependents = blockedMap[curr] {
                                for dep in dependents {
                                    stack.append(dep)
                                }
                                blockedMap[curr] = []
                            }
                        }
                    }
                }

                @discardableResult
                func johnsonDFS(_ v: Int) -> Bool {
                    guard collected.count < maxTrackedCycles else { return false }
                    if pathNodes.count > maxCycleHopLength { return false }

                    var foundCycle = false
                    pathNodes.append(v)
                    blocked.insert(v)

                    let outEdges = adjacency.outgoingEdgeIndices[v].map { adjacency.validEdges[$0] }
                    var visitedTargetsThisStep = Set<Int>()

                    for edge in outEdges {
                        guard let w = adjacency.indexByNodeId[edge.targetNodeId] else { continue }
                        guard compSet.contains(w), w >= startIdx, w != v else { continue }
                        // 平行边去重，防止两节点间存在多条边时重复展开同一环组合
                        guard visitedTargetsThisStep.insert(w).inserted else { continue }

                        if w == startIdx {
                            var cycleEdges = pathEdges
                            cycleEdges.append(edge)
                            let cycleNodes = pathNodes
                            let canonicalKey = cycleNodes.map { adjacency.nodes[$0].id.uuidString }.joined(separator: "->")
                            if seenCanonicalKeys.insert(canonicalKey).inserted {
                                let built = buildElementaryCycle(
                                    id: canonicalKey,
                                    nodeIndices: cycleNodes,
                                    edges: cycleEdges,
                                    adjacency: adjacency
                                )
                                collected.append(built)
                            }
                            foundCycle = true
                            if collected.count >= maxTrackedCycles {
                                break
                            }
                        } else if !blocked.contains(w) && pathNodes.count < maxCycleHopLength {
                            pathEdges.append(edge)
                            if johnsonDFS(w) {
                                foundCycle = true
                            }
                            pathEdges.removeLast()
                        }
                    }

                    if foundCycle {
                        unblock(v)
                    } else {
                        for edge in outEdges {
                            if let w = adjacency.indexByNodeId[edge.targetNodeId],
                               compSet.contains(w),
                               w >= startIdx,
                               w != v {
                                blockedMap[w, default: []].insert(v)
                            }
                        }
                    }

                    pathNodes.removeLast()
                    return foundCycle
                }

                _ = johnsonDFS(startIdx)
            }
        }

        return collected.sorted {
            if $0.nodeIds.count != $1.nodeIds.count {
                return $0.nodeIds.count < $1.nodeIds.count
            }
            return $0.id < $1.id
        }
    }

    private func buildElementaryCycle(
        id: String,
        nodeIndices: [Int],
        edges: [GraphEdge],
        adjacency: DirectedAdjacencyGraph
    ) -> ElementaryCycle {
        let nodeIds = nodeIndices.map { adjacency.nodes[$0].id }
        let titles = nodeIndices.map { adjacency.nodes[$0].title }
        let edgeIds = edges.map(\.id)
        let coreCount = edges.filter { $0.relationType.isCoreCausalSpine }.count
        let purity = edges.isEmpty ? 0.0 : Double(coreCount) / Double(edges.count)

        let kind: ElementaryCycle.CycleKind
        if nodeIndices.count <= 1 {
            kind = .selfLoop
        } else if nodeIndices.count == 2 {
            kind = .mutualPair
        } else {
            kind = .multiHopLoop
        }

        let chainText = (titles + [titles.first ?? ""]).joined(separator: " → ")
        let description: String
        switch kind {
        case .selfLoop:
            description = "「\(titles.first ?? "")」の自己循環が検出されました。"
        case .mutualPair:
            description = "「\(chainText)」の相互循環論法（原因と結果が入れ替わりループ）が起きています。"
        case .multiHopLoop:
            description = "「\(chainText)」の循環経路が存在し、因果の出発点が曖昧になっています。"
        }

        return ElementaryCycle(
            id: id,
            nodeIds: nodeIds,
            edgeIds: edgeIds,
            nodeTitles: titles,
            kind: kind,
            causalPurityRatio: purity,
            japaneseDescription: description
        )
    }

    // MARK: - 3. 最小反馈弧集推荐 (Eades-Lin-Smyth 启发式)

    /// 针对有环图谱推荐最小代价的切断/反转连线，帮助用户打破循环论证并保留主要因果链。
    ///
    /// 【业务意图】：用户陷入循环论证时，给出“建议切断或反转哪一条连线”的精准日语修复指引。
    /// 【边界条件】：无环图直接返回空数组；自环优先标记切断；平行边优先建议移除非因果或强度较低的边。
    /// 【副作用说明】：纯函数无副作用。
    public func computeGreedyFeedbackArcSuggestions(
        adjacency: DirectedAdjacencyGraph,
        scc: TarjanSCCResult
    ) -> [FeedbackArcSuggestion] {
        guard scc.hasCycle else { return [] }

        var suggestions: [FeedbackArcSuggestion] = []

        for loopEdge in adjacency.selfLoopEdges {
            let title = adjacency.indexByNodeId[loopEdge.sourceNodeId].map { adjacency.nodes[$0].title } ?? ""
            suggestions.append(
                FeedbackArcSuggestion(
                    edgeId: loopEdge.id,
                    sourceNodeId: loopEdge.sourceNodeId,
                    targetNodeId: loopEdge.targetNodeId,
                    relationType: loopEdge.relationType,
                    japaneseReason: "「\(title)」への自己参照ループ（\(loopEdge.relationType.japaneseLabel)）を解除すると因果が整理されます。"
                )
            )
        }

        for compIds in scc.cyclicComponents where compIds.count >= 2 {
            let compSet = Set(compIds)
            let compIndices = compIds.compactMap { adjacency.indexByNodeId[$0] }.sorted()
            var remaining = Set(compIndices)

            // 计算仅限于 SCC 内部诱导子图的出/入加权度
            var leftOrder: [Int] = []
            var rightOrder: [Int] = []

            func weightedOut(_ u: Int) -> Double {
                adjacency.outgoingEdgeIndices[u]
                    .map { adjacency.validEdges[$0] }
                    .filter { edge in
                        guard let v = adjacency.indexByNodeId[edge.targetNodeId] else { return false }
                        return v != u && remaining.contains(v)
                    }
                    .reduce(0.0) { $0 + $1.relationType.causalReasoningWeight * max(0.1, $1.strength) }
            }

            func weightedIn(_ u: Int) -> Double {
                adjacency.incomingEdgeIndices[u]
                    .map { adjacency.validEdges[$0] }
                    .filter { edge in
                        guard let src = adjacency.indexByNodeId[edge.sourceNodeId] else { return false }
                        return src != u && remaining.contains(src)
                    }
                    .reduce(0.0) { $0 + $1.relationType.causalReasoningWeight * max(0.1, $1.strength) }
            }

            while !remaining.isEmpty {
                // 优先剥离纯汇点（诱导出度为0）到右侧
                let sinks = remaining.filter { weightedOut($0) <= 1e-9 }.sorted()
                if !sinks.isEmpty {
                    for s in sinks.reversed() {
                        remaining.remove(s)
                        rightOrder.insert(s, at: 0)
                    }
                    continue
                }

                // 优先剥离纯源点（诱导入度为0）到左侧
                let sources = remaining.filter { weightedIn($0) <= 1e-9 }.sorted()
                if !sources.isEmpty {
                    for src in sources {
                        remaining.remove(src)
                        leftOrder.append(src)
                    }
                    continue
                }

                // 选出 (weightedOut - weightedIn) 最大的节点放入左侧序列
                if let best = remaining.max(by: { lhs, rhs in
                    let diffL = weightedOut(lhs) - weightedIn(lhs)
                    let diffR = weightedOut(rhs) - weightedIn(rhs)
                    if abs(diffL - diffR) > 1e-9 { return diffL < diffR }
                    return lhs > rhs
                }) {
                    remaining.remove(best)
                    leftOrder.append(best)
                }
            }

            let linearOrder = leftOrder + rightOrder
            var rankByNodeIdx: [Int: Int] = [:]
            for (rank, nodeIdx) in linearOrder.enumerated() {
                rankByNodeIdx[nodeIdx] = rank
            }

            for edge in adjacency.nonSelfEdges {
                guard compSet.contains(edge.sourceNodeId), compSet.contains(edge.targetNodeId),
                      let u = adjacency.indexByNodeId[edge.sourceNodeId],
                      let v = adjacency.indexByNodeId[edge.targetNodeId],
                      let ru = rankByNodeIdx[u],
                      let rv = rankByNodeIdx[v],
                      ru > rv else { continue }

                let srcTitle = adjacency.nodes[u].title
                let dstTitle = adjacency.nodes[v].title
                let reason = "「\(srcTitle) → \(dstTitle)」の\(edge.relationType.japaneseLabel)が逆流しているため、向きを見直すか比喩・対比関係へ整理することをおすすめします。"
                suggestions.append(
                    FeedbackArcSuggestion(
                        edgeId: edge.id,
                        sourceNodeId: edge.sourceNodeId,
                        targetNodeId: edge.targetNodeId,
                        relationType: edge.relationType,
                        japaneseReason: reason
                    )
                )
            }
        }

        return suggestions
    }

    // MARK: - 4. Kahn 拓扑排序与 DAG 最长因果链提取

    /// 执行 Kahn 拓扑排序并在无环前缀上以动态规划提取最长因果推理路径。
    ///
    /// 【业务意图】：验证从前提/根因到结论的完整因果推演深度，同时定位被环阻塞的节点。
    /// 【边界条件】：在存在环路的图中仍可安全对环外上游节点完成前缀排序，并标记受阻节点。
    /// 【副作用说明】：纯函数无副作用。
    public func computeKahnAndLongestCausalPath(
        adjacency: DirectedAdjacencyGraph,
        scc: TarjanSCCResult
    ) -> TopologicalSortResult {
        let n = adjacency.nodeCount
        guard n > 0 else {
            return TopologicalSortResult(
                orderedNodeIds: [],
                layerByNodeId: [:],
                blockedNodeIds: [],
                longestCausalPathNodeIds: [],
                longestCausalPathWeight: 0.0,
                isStrictlyAcyclic: true
            )
        }

        var inDegree = (0..<n).map { adjacency.uniqueInDegree(of: $0) }
        var readyQueue = (0..<n).filter { inDegree[$0] == 0 }
        // 优先排入根节点（按出度高→低排序，提升关键链路稳定性）
        readyQueue.sort { lhs, rhs in
            let outL = adjacency.uniqueOutDegree(of: lhs)
            let outR = adjacency.uniqueOutDegree(of: rhs)
            if outL != outR { return outL > outR }
            return lhs < rhs
        }

        var orderedIndices: [Int] = []
        orderedIndices.reserveCapacity(n)
        var head = 0

        while head < readyQueue.count {
            let u = readyQueue[head]
            head += 1
            orderedIndices.append(u)

            for v in adjacency.outNeighbors[u] {
                inDegree[v] -= 1
                if inDegree[v] == 0 {
                    readyQueue.append(v)
                }
            }
        }

        let orderedSet = Set(orderedIndices)
        let blockedIds = (0..<n)
            .filter { !orderedSet.contains($0) }
            .map { adjacency.nodes[$0].id }

        // 在拓扑序（忽略受环阻断子集）上计算最长跳数层与加权因果路径
        var layerDepth = Array(repeating: 0, count: n)
        var bestScore = Array(repeating: 0.0, count: n)
        var predecessor = Array(repeating: -1, count: n)

        for u in orderedIndices {
            for v in adjacency.outNeighbors[u] where orderedSet.contains(v) {
                // 选取 u -> v 平行边中最具因果代表性的边权重
                let edgeWeight = adjacency.edges(from: u, to: v)
                    .map { $0.relationType.causalReasoningWeight * max(0.1, min(2.0, $0.strength)) }
                    .max() ?? 0.5

                if layerDepth[u] + 1 > layerDepth[v] {
                    layerDepth[v] = layerDepth[u] + 1
                }
                let candidateScore = bestScore[u] + edgeWeight
                if candidateScore > bestScore[v] + 1e-9 {
                    bestScore[v] = candidateScore
                    predecessor[v] = u
                }
            }
        }

        // 回溯最长因果链终点
        var bestEnd = orderedIndices.first ?? 0
        for u in orderedIndices {
            if bestScore[u] > bestScore[bestEnd] + 1e-9 {
                bestEnd = u
            } else if abs(bestScore[u] - bestScore[bestEnd]) <= 1e-9 && layerDepth[u] > layerDepth[bestEnd] {
                bestEnd = u
            }
        }

        var longestPathReversed: [UUID] = []
        if !orderedIndices.isEmpty {
            var cursor = bestEnd
            var guardCount = 0
            while cursor != -1 && guardCount <= n {
                longestPathReversed.append(adjacency.nodes[cursor].id)
                cursor = predecessor[cursor]
                guardCount += 1
            }
        }
        let longestPath = Array(longestPathReversed.reversed())

        var layerMap: [UUID: Int] = [:]
        layerMap.reserveCapacity(n)
        for idx in 0..<n {
            layerMap[adjacency.nodes[idx].id] = layerDepth[idx]
        }

        let isAcyclic = !scc.hasCycle && blockedIds.isEmpty
        return TopologicalSortResult(
            orderedNodeIds: orderedIndices.map { adjacency.nodes[$0].id },
            layerByNodeId: layerMap,
            blockedNodeIds: blockedIds,
            longestCausalPathNodeIds: longestPath,
            longestCausalPathWeight: orderedIndices.isEmpty ? 0.0 : bestScore[bestEnd],
            isStrictlyAcyclic: isAcyclic
        )
    }

    // MARK: - 5. 弱连通分量、割点与桥边检测

    /// 基于无向投影识别知识图谱中的孤岛集群（弱连通分量）以及单点咽喉（割点与桥边）。
    ///
    /// 【业务意图】：找出断裂的孤岛概念群，以及“只要这一环没懂整张图就断成两半”的关键桥梁概念。
    /// 【边界条件】：使用迭代版 Tarjan 无向低链算法，防止深度长链递归溢出。
    /// 【副作用说明】：纯函数无副作用。
    public func computeWeakComponentsAndBridges(adjacency: DirectedAdjacencyGraph) -> BridgeAnalysisResult {
        let n = adjacency.nodeCount
        guard n > 0 else {
            return BridgeAnalysisResult(
                weaklyConnectedComponents: [],
                giantComponentRatio: 0.0,
                articulationNodeIds: [],
                bridgeEdgeIds: []
            )
        }

        // 1. BFS 划分弱连通分量
        var visited = Array(repeating: false, count: n)
        var components: [[UUID]] = []

        for start in 0..<n where !visited[start] {
            var queue = [start]
            visited[start] = true
            var comp: [Int] = []
            var head = 0
            while head < queue.count {
                let u = queue[head]
                head += 1
                comp.append(u)
                for v in adjacency.undirectedNeighbors[u] where !visited[v] {
                    visited[v] = true
                    queue.append(v)
                }
            }
            comp.sort()
            components.append(comp.map { adjacency.nodes[$0].id })
        }

        components.sort {
            if $0.count != $1.count { return $0.count > $1.count }
            return ($0.first?.uuidString ?? "") < ($1.first?.uuidString ?? "")
        }

        let maxCompSize = components.first?.count ?? 0
        let giantRatio = Double(maxCompSize) / Double(n)

        // 2. 迭代式无向 Tarjan 算法识别割点与桥边
        var disc = Array(repeating: -1, count: n)
        var low = Array(repeating: 0, count: n)
        var parent = Array(repeating: -1, count: n)
        var isArticulation = Array(repeating: false, count: n)
        var bridgePairs: Set<String> = []
        var timer = 0

        /// 【职责说明】：迭代式无向 Tarjan 割点/桥边算法栈帧。
        /// 【设计模式】：显式栈帧值对象。
        /// 【设计原则】：遵循单一职责原则(SRP)。
        struct UndirFrame {
            let u: Int
            var cursor: Int
            var rootChildCount: Int
        }

        var stack: [UndirFrame] = []
        stack.reserveCapacity(n)

        for root in 0..<n where disc[root] == -1 {
            disc[root] = timer
            low[root] = timer
            timer += 1
            stack.append(UndirFrame(u: root, cursor: 0, rootChildCount: 0))

            while !stack.isEmpty {
                let topIdx = stack.count - 1
                let u = stack[topIdx].u
                let cursor = stack[topIdx].cursor
                let neighbors = adjacency.undirectedNeighbors[u]

                if cursor < neighbors.count {
                    let v = neighbors[cursor]
                    stack[topIdx].cursor = cursor + 1

                    if disc[v] == -1 {
                        parent[v] = u
                        if parent[u] == -1 {
                            stack[topIdx].rootChildCount += 1
                        }
                        disc[v] = timer
                        low[v] = timer
                        timer += 1
                        stack.append(UndirFrame(u: v, cursor: 0, rootChildCount: 0))
                    } else if v != parent[u] {
                        low[u] = min(low[u], disc[v])
                    }
                } else {
                    let finished = stack.removeLast()
                    let p = parent[finished.u]
                    if p == -1 {
                        if finished.rootChildCount > 1 {
                            isArticulation[finished.u] = true
                        }
                    } else {
                        low[p] = min(low[p], low[finished.u])
                        if parent[p] != -1 && low[finished.u] >= disc[p] {
                            isArticulation[p] = true
                        }
                        if low[finished.u] > disc[p] {
                            let a = min(p, finished.u)
                            let b = max(p, finished.u)
                            bridgePairs.insert("\(a)-\(b)")
                        }
                    }
                }
            }
        }

        let articulationIds = (0..<n)
            .filter { isArticulation[$0] }
            .map { adjacency.nodes[$0].id }

        // 仅当两节点间无平行反向/同向重复连线时才认定该唯一边为不可替代桥边
        var pairEdgeCount: [String: [UUID]] = [:]
        for edge in adjacency.nonSelfEdges {
            guard let u = adjacency.indexByNodeId[edge.sourceNodeId],
                  let v = adjacency.indexByNodeId[edge.targetNodeId] else { continue }
            let key = "\(min(u, v))-\(max(u, v))"
            pairEdgeCount[key, default: []].append(edge.id)
        }

        var bridgeEdgeIds: [UUID] = []
        for pairKey in bridgePairs.sorted() {
            if let ids = pairEdgeCount[pairKey], ids.count == 1, let singleId = ids.first {
                bridgeEdgeIds.append(singleId)
            }
        }

        return BridgeAnalysisResult(
            weaklyConnectedComponents: components,
            giantComponentRatio: giantRatio,
            articulationNodeIds: articulationIds,
            bridgeEdgeIds: bridgeEdgeIds
        )
    }

    // MARK: - 6. Brandes 介数中心度计算

    /// 使用 Brandes 算法计算有向图的归一化节点介数中心度，识别概念网络中的核心枢纽。
    ///
    /// 【业务意图】：定量找出处于最多因果链路必经之路上的中枢概念。
    /// 【边界条件】：图节点数 `<= 2` 时直接返回全 `0.0`；超过 250 个节点时限定仅做抽样源点以避免阻塞主线程交互。
    /// 【副作用说明】：纯函数无副作用。
    public func computeBrandesBetweenness(adjacency: DirectedAdjacencyGraph) -> [Double] {
        let n = adjacency.nodeCount
        guard n > 2 else { return Array(repeating: 0.0, count: n) }

        var centrality = Array(repeating: 0.0, count: n)
        // 若图极大，做均匀步长确定性采样保证性能可控
        let strideStep = n > 240 ? max(2, n / 120) : 1
        var sampledSources = 0

        for s in stride(from: 0, to: n, by: strideStep) {
            sampledSources += 1
            var stack: [Int] = []
            stack.reserveCapacity(n)
            var predecessors = Array(repeating: [Int](), count: n)
            var sigma = Array(repeating: 0.0, count: n)
            var distance = Array(repeating: -1, count: n)
            var delta = Array(repeating: 0.0, count: n)

            sigma[s] = 1.0
            distance[s] = 0
            var queue: [Int] = [s]
            var head = 0

            while head < queue.count {
                let v = queue[head]
                head += 1
                stack.append(v)

                for w in adjacency.outNeighbors[v] {
                    if distance[w] < 0 {
                        queue.append(w)
                        distance[w] = distance[v] + 1
                    }
                    if distance[w] == distance[v] + 1 {
                        sigma[w] += sigma[v]
                        predecessors[w].append(v)
                    }
                }
            }

            while let w = stack.popLast() {
                for v in predecessors[w] {
                    if sigma[w] > 0.0 {
                        delta[v] += (sigma[v] / sigma[w]) * (1.0 + delta[w])
                    }
                }
                if w != s {
                    centrality[w] += delta[w]
                }
            }
        }

        let normalizationDenominator = Double((n - 1) * (n - 2))
        let sampleScale = Double(n) / Double(max(1, sampledSources))
        if normalizationDenominator > 0.0 {
            for i in 0..<n {
                centrality[i] = min(1.0, (centrality[i] * sampleScale) / normalizationDenominator)
            }
        }
        return centrality
    }

    // MARK: - 7. 角色分类、结构评分与日语诊断生成

    private func classifyNodeRole(
        nodeId: UUID,
        inDeg: Int,
        outDeg: Int,
        centrality: Double,
        isCyclic: Bool,
        isArticulation: Bool
    ) -> NodeStructuralMetrics.StructuralRole {
        if inDeg == 0 && outDeg == 0 {
            return .isolated
        }
        if isCyclic {
            return .cyclicMember
        }
        if inDeg == 0 && outDeg > 0 {
            return .rootCause
        }
        if outDeg == 0 && inDeg > 0 {
            return .conclusionSink
        }
        if isArticulation || centrality >= 0.22 || (inDeg + outDeg >= 4) {
            return .causalHub
        }
        return .intermediate
    }

    private func computeStructuralIntegrity(
        adjacency: DirectedAdjacencyGraph,
        sccResult: TarjanSCCResult,
        bridgeResult: BridgeAnalysisResult,
        topoResult: TopologicalSortResult,
        isolatedCount: Int,
        rootCauseCount: Int,
        conclusionSinkCount: Int,
        causalEdgeRatio: Double,
        l2CoverageRatio: Double
    ) -> StructuralIntegrityBreakdown {
        let n = Double(adjacency.nodeCount)
        guard n > 0 else {
            return StructuralIntegrityBreakdown(
                connectivityScore: 0,
                acyclicityScore: 0,
                causalEdgeRatioScore: 0,
                masteryCoverageScore: 0,
                reasoningDepthScore: 0,
                totalScore: 0
            )
        }

        // 1. 连通性（25分）：最大连通块占比减去孤立节点惩罚
        let nonIsolatedRatio = max(0.0, (n - Double(isolatedCount)) / n)
        let connectivityScore = 25.0 * (0.65 * bridgeResult.giantComponentRatio + 0.35 * nonIsolatedRatio)

        // 2. 无环性（25分）：若无有向环得满分；否则依据环节点占比扣分
        let acyclicityScore: Double
        if !sccResult.hasCycle {
            acyclicityScore = adjacency.edgeCount > 0 ? 25.0 : 18.0
        } else {
            let cyclicFraction = Double(sccResult.cyclicNodeIds.count) / n
            acyclicityScore = max(0.0, 20.0 * (1.0 - min(1.0, cyclicFraction * 1.15)))
        }

        // 3. 因果边占比（20分）：鼓励使用因果、前提、构成边构建推演骨架
        let causalEdgeRatioScore: Double
        if adjacency.edgeCount == 0 {
            causalEdgeRatioScore = 0.0
        } else {
            causalEdgeRatioScore = 20.0 * min(1.0, causalEdgeRatio / 0.70)
        }

        // 4. L2/L3 费曼掌握度覆盖率（20分），同时考虑图谱内平均漏洞及盲点惩罚
        let blindSpotCount = adjacency.nodes.filter { $0.hasBlindSpotWarning || $0.gapCount > 0 }.count
        let blindPenalty = (Double(blindSpotCount) / n) * 6.0
        let masteryCoverageScore = max(0.0, min(20.0, 20.0 * l2CoverageRatio - blindPenalty))

        // 5. 推理深度与根因-结论闭环（10分）
        let chainDepth = max(0, topoResult.longestCausalPathNodeIds.count - 1)
        let depthComponent = n <= 1.0 ? 0.0 : min(1.0, Double(chainDepth) / min(4.0, max(1.0, n - 1.0)))
        let hasRootAndSink = (rootCauseCount > 0 && conclusionSinkCount > 0) ? 1.0 : 0.4
        let reasoningDepthScore = adjacency.edgeCount == 0 ? 0.0 : 10.0 * (0.65 * depthComponent + 0.35 * hasRootAndSink)

        let total = min(
            100.0,
            max(
                0.0,
                connectivityScore + acyclicityScore + causalEdgeRatioScore + masteryCoverageScore + reasoningDepthScore
            )
        )

        return StructuralIntegrityBreakdown(
            connectivityScore: connectivityScore,
            acyclicityScore: acyclicityScore,
            causalEdgeRatioScore: causalEdgeRatioScore,
            masteryCoverageScore: masteryCoverageScore,
            reasoningDepthScore: reasoningDepthScore,
            totalScore: total
        )
    }

    private func buildJapaneseDiagnostics(
        adjacency: DirectedAdjacencyGraph,
        sccResult: TarjanSCCResult,
        cycles: [ElementaryCycle],
        feedbackArcs: [FeedbackArcSuggestion],
        isolatedIds: [UUID],
        rootCauseIds: [UUID],
        conclusionSinkIds: [UUID],
        bridgeResult: BridgeAnalysisResult,
        topoResult: TopologicalSortResult,
        causalEdgeRatio: Double,
        l2CoverageRatio: Double
    ) -> [TopologyDiagnosticItem] {
        var items: [TopologyDiagnosticItem] = []

        // 循环论证告警（最多列前 3 条典型环）
        for (idx, cycle) in cycles.prefix(3).enumerated() {
            let suggestion = feedbackArcs.first(where: { cycle.edgeIds.contains($0.edgeId) })?.japaneseReason
            let detailText = suggestion.map { "\(cycle.japaneseDescription)\n対処ヒント：\($0)" } ?? cycle.japaneseDescription
            items.append(
                TopologyDiagnosticItem(
                    id: "cycle-\(idx)-\(cycle.id)",
                    severity: .critical,
                    title: "循環論法を検出（\(cycle.kind.japaneseTitle)）",
                    detail: detailText,
                    relatedNodeIds: cycle.nodeIds,
                    relatedEdgeIds: cycle.edgeIds
                )
            )
        }

        // 孤立卡片提示
        if !isolatedIds.isEmpty {
            let sampleTitles = isolatedIds.prefix(3).compactMap { id in
                adjacency.indexByNodeId[id].map { "「\(adjacency.nodes[$0].title)」" }
            }.joined(separator: "・")
            let suffix = isolatedIds.count > 3 ? " など全\(isolatedIds.count)件" : ""
            items.append(
                TopologyDiagnosticItem(
                    id: "isolated-nodes",
                    severity: isolatedIds.count >= max(2, adjacency.nodeCount / 2) ? .warning : .info,
                    title: "孤立している概念カードがあります",
                    detail: "\(sampleTitles)\(suffix)は他の概念と結びついていません。「なぜ起きるか（因果）」または「具体例（比喩）」の線で既存の知識網へ接続しましょう。",
                    relatedNodeIds: isolatedIds,
                    relatedEdgeIds: []
                )
            )
        }

        // 分裂孤岛（多弱连通分量）提示
        if bridgeResult.weaklyConnectedComponents.count >= 2 && isolatedIds.count < adjacency.nodeCount {
            let nonTrivialClusterCount = bridgeResult.weaklyConnectedComponents.filter { $0.count >= 2 }.count
            if nonTrivialClusterCount >= 2 {
                items.append(
                    TopologyDiagnosticItem(
                        id: "fragmented-clusters",
                        severity: .warning,
                        title: "知識ネットワークが\(nonTrivialClusterCount)つの島に分断されています",
                        detail: "別々の論点クラスター同士を「前提基盤」または「対比・トレードオフ」の線で架橋すると、記述試験での全体俯瞰力が飛躍的に高まります。",
                        relatedNodeIds: [],
                        relatedEdgeIds: []
                    )
                )
            }
        }

        // 单点脆弱咽喉节点提示
        if let bottleneckId = bridgeResult.articulationNodeIds.first,
           let idx = adjacency.indexByNodeId[bottleneckId] {
            let bottleneck = adjacency.nodes[idx]
            if bottleneck.masteryLevel <= .l1JargonEcho {
                items.append(
                    TopologyDiagnosticItem(
                        id: "weak-articulation-bridge",
                        severity: .warning,
                        title: "構造上の要となる橋渡し概念が未定着です",
                        detail: "「\(bottleneck.title)」は図解全体をつなぐ重要ハブですが、まだ\(bottleneck.masteryLevel.japaneseTitle)段階です。ここが曖昧だと前後の因果連鎖が一気に崩れます。",
                        relatedNodeIds: [bottleneckId],
                        relatedEdgeIds: bridgeResult.bridgeEdgeIds
                    )
                )
            }
        }

        // 无因果连线提示
        if adjacency.edgeCount >= 2 && causalEdgeRatio < 0.35 {
            items.append(
                TopologyDiagnosticItem(
                    id: "low-causal-ratio",
                    severity: .info,
                    title: "「因果・導出」の線が少ない状態です",
                    detail: "関連線の多くが比喩・対比中心となっています。試験で得点源となる「AゆえにBが起きる」という因果・前提の背骨を追加してみてください。",
                    relatedNodeIds: [],
                    relatedEdgeIds: []
                )
            )
        }

        // 无环图存在明确根因到结论主链的正向反馈
        if !sccResult.hasCycle && topoResult.longestCausalPathNodeIds.count >= 3 && !rootCauseIds.isEmpty && !conclusionSinkIds.isEmpty {
            let chainNames = topoResult.longestCausalPathNodeIds.prefix(5).compactMap { id in
                adjacency.indexByNodeId[id].map { adjacency.nodes[$0].title }
            }.joined(separator: " → ")
            let moreSuffix = topoResult.longestCausalPathNodeIds.count > 5 ? " → …" : ""
            items.append(
                TopologyDiagnosticItem(
                    id: "longest-causal-chain",
                    severity: .info,
                    title: "最長因果チェーン（\(topoResult.longestCausalPathNodeIds.count)段階）を確認済み",
                    detail: "「\(chainNames)\(moreSuffix)」が一貫した無循環の推論ルートとして成立しています。口述講義ではこの順で説明すると明快です。",
                    relatedNodeIds: topoResult.longestCausalPathNodeIds,
                    relatedEdgeIds: []
                )
            )
        }

        // 掌握度覆盖偏低提醒
        if adjacency.nodeCount >= 3 && l2CoverageRatio < 0.4 {
            items.append(
                TopologyDiagnosticItem(
                    id: "low-mastery-coverage",
                    severity: .warning,
                    title: "図解全体の理解定着率がまだ不足しています",
                    detail: "L2（因果閉環）以上に到達している概念が\(Int((l2CoverageRatio * 100).rounded()))%に留まっています。基礎側のカードから順に平易な言葉へ書き直しましょう。",
                    relatedNodeIds: adjacency.nodes.filter { $0.masteryLevel <= .l1JargonEcho }.map(\.id),
                    relatedEdgeIds: []
                )
            )
        }

        return items.sorted { $0.severity > $1.severity }
    }

    private func synthesizeOverallEvaluation(
        adjacency: DirectedAdjacencyGraph,
        integrity: StructuralIntegrityBreakdown,
        hasCycle: Bool,
        isolatedCount: Int,
        longestChainCount: Int
    ) -> String {
        if adjacency.nodeCount == 0 {
            return "まだ概念カードが配置されていません。原典抜粋から最初の概念を追加しましょう。"
        }
        if adjacency.nodeCount == 1 {
            return "概念カードが1枚登録されています。原因や対比となるもう1枚の概念を追加し、矢印で因果をつないでみましょう。"
        }
        let roundedScore = Int(integrity.totalScore.rounded())
        if hasCycle {
            return "構造整合度 \(roundedScore)点：一部に因果の循環ループが含まれています。循環を解消すると口述の論理展開が一気に澄み渡ります。"
        }
        if isolatedCount > 0 && integrity.totalScore < 75.0 {
            return "構造整合度 \(roundedScore)点：無循環で整理されつつありますが、孤立カード\(isolatedCount)枚の接続とL2理解の底上げが次の課題です。"
        }
        if integrity.totalScore >= 85.0 {
            return "構造整合度 \(roundedScore)点（優秀）：無循環の明快な因果ネットワーク（最長\(longestChainCount)段階）が形成されており、口述・記述双方に耐えうる完成度です。"
        }
        return "構造整合度 \(roundedScore)点：基礎的な骨格は整っています。未定着ノードの補強と「例外・反例」エッジの追加でさらに盤石になります。"
    }

    private func emptyReport() -> DetailedGraphTopologyReport {
        let summary = GraphTopologySummary(
            hasCycle: false,
            cyclicNodeIds: [],
            isolatedNodeIds: [],
            rootCauseNodeIds: [],
            averageDegree: 0.0,
            structuralIntegrityScore: 0.0
        )
        return DetailedGraphTopologyReport(
            summary: summary,
            sccResult: TarjanSCCResult(components: [], cyclicComponents: [], cyclicNodeIds: []),
            elementaryCycles: [],
            feedbackArcSuggestions: [],
            topologicalSort: TopologicalSortResult(
                orderedNodeIds: [],
                layerByNodeId: [:],
                blockedNodeIds: [],
                longestCausalPathNodeIds: [],
                longestCausalPathWeight: 0.0,
                isStrictlyAcyclic: true
            ),
            bridgeAnalysis: BridgeAnalysisResult(
                weaklyConnectedComponents: [],
                giantComponentRatio: 0.0,
                articulationNodeIds: [],
                bridgeEdgeIds: []
            ),
            conclusionSinkNodeIds: [],
            nodeMetrics: [],
            integrityBreakdown: StructuralIntegrityBreakdown(
                connectivityScore: 0.0,
                acyclicityScore: 0.0,
                causalEdgeRatioScore: 0.0,
                masteryCoverageScore: 0.0,
                reasoningDepthScore: 0.0,
                totalScore: 0.0
            ),
            causalEdgeRatio: 0.0,
            l2OrHigherCoverageRatio: 0.0,
            edgeCountByRelation: [:],
            diagnostics: [],
            japaneseOverallEvaluation: "まだ概念カードが配置されていません。原典抜粋から最初の概念を追加しましょう。"
        )
    }
}
