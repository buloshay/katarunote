import Foundation

/// 【职责说明】：概念盲点风险传播与热力图权重配置参数。
/// 【设计模式】：参数对象 (Configuration Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct BlindSpotPropagationConfig: Codable, Hashable, Sendable {
    /// 逐跳因果衰减系数（`0.0 ~ 1.0`，控制深层下游传染力度）。
    public var hopDecayFactor: Double
    /// 不动点迭代最大次数（兼容带环图谱）。
    public var maxIterations: Int
    /// 收敛误差阈值。
    public var convergenceEpsilon: Double
    /// 触发卡片盲点脉冲警示（`hasBlindSpotWarning`）的综合热力阈值。
    public var warningActivationThreshold: Double
    /// 对高危根因进行反向责任归因时的衰减系数。
    public var reverseBlameDecay: Double

    public static let standard = BlindSpotPropagationConfig()

    public init(
        hopDecayFactor: Double = 0.78,
        maxIterations: Int = 36,
        convergenceEpsilon: Double = 1e-5,
        warningActivationThreshold: Double = 0.42,
        reverseBlameDecay: Double = 0.72
    ) {
        self.hopDecayFactor = min(0.98, max(0.1, hopDecayFactor))
        self.maxIterations = max(4, min(100, maxIterations))
        self.convergenceEpsilon = max(1e-8, convergenceEpsilon)
        self.warningActivationThreshold = min(0.95, max(0.1, warningActivationThreshold))
        self.reverseBlameDecay = min(0.98, max(0.1, reverseBlameDecay))
    }
}

/// 【职责说明】：热力风险严峻程度分级枚举（用于着墨色带分级与脉冲频率映射）。
/// 【设计模式】：枚举策略描述。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum ThermalSeverityTier: Int, Codable, Comparable, CaseIterable, Hashable, Sendable {
    case clear = 0
    case mildCaution = 1
    case fragileDependency = 2
    case criticalBlindSpot = 3

    public static func < (lhs: ThermalSeverityTier, rhs: ThermalSeverityTier) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    public var japaneseLabel: String {
        switch self {
        case .clear: return "安定定着"
        case .mildCaution: return "軽微な揺らぎ"
        case .fragileDependency: return "前提脆弱"
        case .criticalBlindSpot: return "重大盲点"
        }
    }
}

/// 【职责说明】：单个概念节点经双向前向扩散＋反向归因后的全维度盲点热力诊断值对象。
/// 【设计模式】：分析数据实体 (Analytical Read Model)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct NodeBlindSpotHeat: Identifiable, Hashable, Sendable {
    public var id: UUID { nodeId }
    public let nodeId: UUID
    public let title: String
    public let masteryLevel: MasteryLevel
    /// 自身固有风险（源自自身 L0/L1 等级与三眼照妖镜漏洞数）。
    public let intrinsicRisk: Double
    /// 从上游未掌握前置/原因节点沿着有向边传导过来的依赖脆弱风险（`0.0 ~ 1.0`）。
    public let inheritedDependencyRisk: Double
    /// 结合自身风险与上游传导风险的综合热力强度（`0.0 ~ 1.0`）。
    public let combinedHeatIntensity: Double
    /// 从该节点出发向下游传导的波及影响力（该节点垮塌会连累多少下游节点）。
    public let downstreamBlastRadiusCount: Int
    /// 反向溯源归因得分（本节点作为上游瓶颈对全局脆弱度的贡献度）。
    public let rootCauseBlameScore: Double
    /// 直接导致本节点脆弱的上游前置风险源 ID 列表（按风险贡献排序）。
    public let primaryUpstreamRiskSources: [UUID]
    /// 综合风险层级。
    public let severityTier: ThermalSeverityTier
    /// 是否建议在图谱卡片上开启红色脉冲警示标记。
    public let shouldFlagBlindSpotWarning: Bool
    /// 面向学习者的地道日语风险说明。
    public let japaneseRiskReason: String
}

/// 【职责说明】：单条图谱有向边上的脆弱热力权重描述符（用于高亮闪烁高危依赖连线）。
/// 【设计模式】：分析值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct EdgeFragilityHeat: Identifiable, Hashable, Sendable {
    public var id: UUID { edgeId }
    public let edgeId: UUID
    public let sourceNodeId: UUID
    public let targetNodeId: UUID
    public let relationType: EdgeRelationType
    /// 本条连线向目标节点传递的脆弱度权重（`0.0 ~ 1.0`）。
    public let transmittedRiskWeight: Double
    public let isFragileConduit: Bool
}

/// 【职责说明】：系统最优先建议攻克的瓶颈根因节点修复排序项。
/// 【设计模式】：行动建议值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RemediationPriorityItem: Identifiable, Hashable, Sendable {
    public var id: UUID { nodeId }
    public let nodeId: UUID
    public let title: String
    public let currentMastery: MasteryLevel
    public let impactedDownstreamCount: Int
    /// 修复本节点升至 L2 后预计能消除的全局累积热力收益（`0.0 ~ 100.0`）。
    public let expectedStabilityRecoveryScore: Double
    public let japaneseGuidance: String
}

/// 【职责说明】：整张概念图谱的盲点热力诊断总报告。
/// 【设计模式】：只读聚合报告 (Diagnostic Aggregate)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct BlindSpotHeatmapReport: Hashable, Sendable {
    public let nodeHeats: [UUID: NodeBlindSpotHeat]
    public let edgeHeats: [UUID: EdgeFragilityHeat]
    public let remediationPriorities: [RemediationPriorityItem]
    public let globalFragilityIndex: Double
    public let flaggedNodeCount: Int
    public let healthyNodeCount: Int
    public let japaneseHeatmapSummary: String

    /// 便捷获取指定节点热力强度的安全查询。
    public func heatIntensity(for nodeId: UUID) -> Double {
        nodeHeats[nodeId]?.combinedHeatIntensity ?? 0.0
    }
}

/// 【职责说明】：概念图谱盲点风险双向传播引擎，基于 Noisy-OR 不动点模型沿有向因果链向下扩散前置 L0/L1 脆弱性，并反向溯源上游根因瓶颈。
/// 【设计模式】：图信号扩散分析引擎 (Graph Risk Propagation Engine)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 无状态契约。
public struct BlindSpotHeatmapEngine: Sendable {
    private let config: BlindSpotPropagationConfig
    private let topologyAnalyzer: any IGraphTopologyAnalyzer

    public init(
        config: BlindSpotPropagationConfig = .standard,
        topologyAnalyzer: any IGraphTopologyAnalyzer = GraphTopologyAnalyzer()
    ) {
        self.config = config
        self.topologyAnalyzer = topologyAnalyzer
    }

    /// 计算图谱全量盲点热力分布、脆弱连线权重及优先修復建议序列。
    ///
    /// 【业务意图】：
    /// 即使学習者自以为某个下游高阶概念已达到 L2/L3，只要其前提基础卡片仍停留在 L0/L1 或带着三眼漏洞，
    /// 系统就自动在图谱上亮起因果薄弱热力警告，揭露“空中楼阁式伪理解”。
    /// 【边界条件】：
    /// 1. 面对含循环论证（Cycles）的图谱，借助 Noisy-OR 有界阻尼不动点迭代保证严格收敛於 `[0, 1]`，永不发散。
    /// 2. 空图谱返回零热力与温馨引导文案。
    /// 【副作用说明】：纯函数无副作用。
    public func computeHeatmap(for graph: ConceptGraph) -> BlindSpotHeatmapReport {
        let adjacency = DirectedAdjacencyGraph(graph: graph)
        let n = adjacency.nodeCount
        guard n > 0 else {
            return BlindSpotHeatmapReport(
                nodeHeats: [:],
                edgeHeats: [:],
                remediationPriorities: [],
                globalFragilityIndex: 0.0,
                flaggedNodeCount: 0,
                healthyNodeCount: 0,
                japaneseHeatmapSummary: "概念カードがまだ登録されていないため、盲点ヒートマップは待機中です。"
            )
        }

        // 1. 计算每个节点的自身固有盲点风险 intrinsicRisk ∈ [0, 1]
        let intrinsicRisks = adjacency.nodes.map { computeIntrinsicRisk(for: $0) }

        // 2. 构建有向传递边权矩阵（对平行边保留最大传染通道权重）
        var forwardEdges: [[(target: Int, weight: Double, edge: GraphEdge)]] = Array(repeating: [], count: n)
        var reverseEdges: [[(source: Int, weight: Double)]] = Array(repeating: [], count: n)

        for edge in adjacency.nonSelfEdges {
            guard let u = adjacency.indexByNodeId[edge.sourceNodeId],
                  let v = adjacency.indexByNodeId[edge.targetNodeId] else { continue }
            let w = transmissionWeight(for: edge)
            forwardEdges[u].append((target: v, weight: w, edge: edge))
            reverseEdges[v].append((source: u, weight: w))
        }

        // 3. Noisy-OR 前向依赖传染不动点迭代：
        // 若前置节点 u 处于 L0/L1 或存在高漏洞，则下游依赖节点 v 继承因果薄弱风险
        var combinedRisks = intrinsicRisks
        var inheritedRisks = Array(repeating: 0.0, count: n)

        for _ in 0..<config.maxIterations {
            var nextInherited = Array(repeating: 0.0, count: n)
            var nextCombined = Array(repeating: 0.0, count: n)
            var maxDelta = 0.0

            for v in 0..<n {
                // P(inherited failure at v) = 1 - Π_{u -> v} (1 - hopDecay * w_uv * combinedRisk(u))
                var survivalProduct = 1.0
                for incoming in reverseEdges[v] {
                    let sourceRisk = combinedRisks[incoming.source]
                    let transmitted = min(0.96, config.hopDecayFactor * incoming.weight * sourceRisk)
                    survivalProduct *= (1.0 - transmitted)
                }
                let inherited = min(1.0, max(0.0, 1.0 - survivalProduct))
                // 自身风险与上游继承风险协同合成（Noisy-OR，确保既有基础薄弱或自身薄弱均会被拉高）
                let combined = 1.0 - (1.0 - intrinsicRisks[v]) * (1.0 - inherited * 0.88)

                nextInherited[v] = inherited
                nextCombined[v] = min(1.0, max(0.0, combined))
                maxDelta = max(maxDelta, abs(nextCombined[v] - combinedRisks[v]))
            }

            inheritedRisks = nextInherited
            combinedRisks = nextCombined
            if maxDelta < config.convergenceEpsilon {
                break
            }
        }

        // 4. 沿有向图逆向溯源（反向传播脆弱归因）：计算每个节点对整个图谱造成的连带冲击半径
        let downstreamReachCounts = computeDownstreamReachCounts(adjacency: adjacency)
        let blameScores = computeReverseBlameAttribution(
            nodeCount: n,
            intrinsicRisks: intrinsicRisks,
            combinedRisks: combinedRisks,
            forwardEdges: forwardEdges
        )

        // 5. 构建每条边的热力权重
        var edgeHeatMap: [UUID: EdgeFragilityHeat] = [:]
        edgeHeatMap.reserveCapacity(adjacency.edgeCount)
        for edge in adjacency.validEdges {
            guard let u = adjacency.indexByNodeId[edge.sourceNodeId],
                  adjacency.indexByNodeId[edge.targetNodeId] != nil else { continue }
            let transWeight = transmissionWeight(for: edge)
            let transmitted = min(1.0, combinedRisks[u] * transWeight)
            let isFragile = transmitted >= 0.35
            edgeHeatMap[edge.id] = EdgeFragilityHeat(
                edgeId: edge.id,
                sourceNodeId: edge.sourceNodeId,
                targetNodeId: edge.targetNodeId,
                relationType: edge.relationType,
                transmittedRiskWeight: transmitted,
                isFragileConduit: isFragile
            )
        }

        // 6. 构建每个节点的结构化热力条目与日语解释
        var nodeHeatMap: [UUID: NodeBlindSpotHeat] = [:]
        nodeHeatMap.reserveCapacity(n)
        var flaggedCount = 0
        var healthyCount = 0

        for idx in 0..<n {
            let node = adjacency.nodes[idx]
            let intrinsic = intrinsicRisks[idx]
            let inherited = inheritedRisks[idx]
            let combined = combinedRisks[idx]

            // 找出贡献度最高的直接前置危险源
            let riskSources: [(id: UUID, title: String, contrib: Double)] = reverseEdges[idx]
                .compactMap { incoming in
                    let contrib = combinedRisks[incoming.source] * incoming.weight
                    guard contrib >= 0.20 else { return nil }
                    let srcNode = adjacency.nodes[incoming.source]
                    return (srcNode.id, srcNode.title, contrib)
                }
                .sorted { $0.contrib > $1.contrib }

            let tier = classifyTier(combinedHeat: combined)
            let shouldFlag = combined >= config.warningActivationThreshold || node.hasBlindSpotWarning
            if shouldFlag {
                flaggedCount += 1
            } else {
                healthyCount += 1
            }

            let reason = synthesizeNodeRiskReason(
                node: node,
                intrinsic: intrinsic,
                inherited: inherited,
                combined: combined,
                blastCount: downstreamReachCounts[idx],
                topSources: riskSources
            )

            nodeHeatMap[node.id] = NodeBlindSpotHeat(
                nodeId: node.id,
                title: node.title,
                masteryLevel: node.masteryLevel,
                intrinsicRisk: intrinsic,
                inheritedDependencyRisk: inherited,
                combinedHeatIntensity: combined,
                downstreamBlastRadiusCount: downstreamReachCounts[idx],
                rootCauseBlameScore: blameScores[idx],
                primaryUpstreamRiskSources: riskSources.map(\.id),
                severityTier: tier,
                shouldFlagBlindSpotWarning: shouldFlag,
                japaneseRiskReason: reason
            )
        }

        // 7. 反事实模拟：评估修复每个 L0/L1 节点能带来多大的全局热力下降收益，生成修复优先级榜
        let priorities = buildRemediationPriorities(
            adjacency: adjacency,
            intrinsicRisks: intrinsicRisks,
            baselineCombined: combinedRisks,
            forwardEdges: forwardEdges,
            reverseEdges: reverseEdges,
            downstreamReachCounts: downstreamReachCounts
        )

        let globalIndex = combinedRisks.reduce(0.0, +) / Double(n)
        let summary = synthesizeGlobalSummary(
            totalNodes: n,
            flaggedCount: flaggedCount,
            globalIndex: globalIndex,
            topPriority: priorities.first
        )

        return BlindSpotHeatmapReport(
            nodeHeats: nodeHeatMap,
            edgeHeats: edgeHeatMap,
            remediationPriorities: priorities,
            globalFragilityIndex: globalIndex,
            flaggedNodeCount: flaggedCount,
            healthyNodeCount: healthyCount,
            japaneseHeatmapSummary: summary
        )
    }

    /// 将计算得出的盲点告警状态写回 `ConceptGraph` 节点的 `hasBlindSpotWarning` 标记，保持不可变值返回。
    ///
    /// 【业务意图】：在用户更新某个前置概念的费曼掌握度后，即时同步更新整张图谱下游节点的警示脉冲。
    /// 【边界条件】：不修改节点位置坐标或掌握度本身，仅同步更新 `hasBlindSpotWarning`。
    /// 【副作用说明】：返回更新后的 `ConceptGraph` 副本。
    public func applyingHeatmapWarnings(to graph: ConceptGraph) -> ConceptGraph {
        let report = computeHeatmap(for: graph)
        var updated = graph
        updated.nodes = graph.nodes.map { node in
            var copy = node
            if let heat = report.nodeHeats[node.id] {
                copy.hasBlindSpotWarning = heat.shouldFlagBlindSpotWarning
            }
            return copy
        }
        updated.updatedAt = Date()
        return updated
    }

    /// 在二维空间任意坐标处评估连续高斯热力场强度（用于 Canvas 底层绘制柔和的朱紅/黄土光晕）。
    ///
    /// 【业务意图】：把离散节点的盲点权重平滑扩散到二维空间背景，让薄弱知识片区一眼可见。
    /// 【边界条件】：`bandwidth <= 0` 回退至默认 `160.0`。
    /// 【副作用说明】：纯数学核密度计算，无副作用。
    public func evaluateThermalField(
        at point: GraphPoint2D,
        graph: ConceptGraph,
        report: BlindSpotHeatmapReport,
        bandwidth: Double = 175.0
    ) -> Double {
        let sigma = max(24.0, bandwidth.isFinite ? bandwidth : 175.0)
        let twoSigmaSq = 2.0 * sigma * sigma
        var totalHeat = 0.0

        for node in graph.nodes {
            let weight = report.heatIntensity(for: node.id)
            guard weight > 0.12 else { continue }
            let dSq = point.distanceSquared(to: node.centerPoint)
            // 当距离超过 3.5 * sigma 时指数项极小，提前剪枝
            guard dSq < twoSigmaSq * 6.2 else { continue }
            totalHeat += weight * exp(-dSq / twoSigmaSq)
        }
        return min(1.0, totalHeat)
    }

    // MARK: - 内部数学与风险传播模型

    private func computeIntrinsicRisk(for node: GraphNode) -> Double {
        let baseByMastery: Double
        switch node.masteryLevel {
        case .l0Unstarted:
            baseByMastery = 0.90
        case .l1JargonEcho:
            baseByMastery = 0.66
        case .l2CausalClosure:
            baseByMastery = 0.14
        case .l3TransferMastery:
            baseByMastery = 0.0
        }

        let gapPenalty = min(0.32, Double(max(0, node.gapCount)) * 0.09)
        let manualFlagPenalty = (node.hasBlindSpotWarning && baseByMastery < 0.3) ? 0.15 : 0.0
        return min(1.0, max(0.0, baseByMastery + gapPenalty + manualFlagPenalty))
    }

    private func transmissionWeight(for edge: GraphEdge) -> Double {
        let relationFactor: Double
        switch edge.relationType {
        case .prerequisite: relationFactor = 0.92
        case .causal: relationFactor = 0.84
        case .component: relationFactor = 0.76
        case .counterexample: relationFactor = 0.52
        case .contrast: relationFactor = 0.38
        case .analogy: relationFactor = 0.24
        }
        let strengthFactor = min(1.25, max(0.35, edge.strength))
        return min(1.0, relationFactor * strengthFactor)
    }

    private func computeDownstreamReachCounts(adjacency: DirectedAdjacencyGraph) -> [Int] {
        let n = adjacency.nodeCount
        var reachCounts = Array(repeating: 0, count: n)
        for start in 0..<n {
            var visited = Array(repeating: false, count: n)
            visited[start] = true
            var queue = [start]
            var head = 0
            var count = 0
            while head < queue.count {
                let u = queue[head]
                head += 1
                for v in adjacency.outNeighbors[u] where !visited[v] {
                    visited[v] = true
                    queue.append(v)
                    count += 1
                }
            }
            reachCounts[start] = count
        }
        return reachCounts
    }

    private func computeReverseBlameAttribution(
        nodeCount n: Int,
        intrinsicRisks: [Double],
        combinedRisks: [Double],
        forwardEdges: [[(target: Int, weight: Double, edge: GraphEdge)]]
    ) -> [Double] {
        // 反向累积：每个上游节点 u 对下游节点脆弱性的带权责任总和
        var blame = combinedRisks
        for _ in 0..<min(12, config.maxIterations) {
            var nextBlame = Array(repeating: 0.0, count: n)
            for u in 0..<n {
                var propagatedBack = 0.0
                for out in forwardEdges[u] {
                    propagatedBack += out.weight * blame[out.target]
                }
                // 只有自身确实处于未掌握状态，才背负主要根因责难
                let selfResponsibility = 0.25 + 0.75 * intrinsicRisks[u]
                nextBlame[u] = intrinsicRisks[u] + config.reverseBlameDecay * selfResponsibility * min(4.0, propagatedBack)
            }
            blame = nextBlame
        }
        let maxVal = max(1e-6, blame.max() ?? 1.0)
        return blame.map { min(1.0, $0 / maxVal) }
    }

    private func buildRemediationPriorities(
        adjacency: DirectedAdjacencyGraph,
        intrinsicRisks: [Double],
        baselineCombined: [Double],
        forwardEdges: [[(target: Int, weight: Double, edge: GraphEdge)]],
        reverseEdges: [[(source: Int, weight: Double)]],
        downstreamReachCounts: [Int]
    ) -> [RemediationPriorityItem] {
        let n = adjacency.nodeCount
        let baselineTotalRisk = baselineCombined.reduce(0.0, +)
        guard baselineTotalRisk > 1e-6 else { return [] }

        var candidates: [RemediationPriorityItem] = []

        for idx in 0..<n {
            let node = adjacency.nodes[idx]
            guard node.masteryLevel <= .l1JargonEcho || node.gapCount > 0 else { continue }

            // 模拟“如果把 idx 修复到 L2 且漏洞清零”，全局热力能下降多少
            var hypotheticalIntrinsic = intrinsicRisks
            hypotheticalIntrinsic[idx] = 0.10
            var simCombined = hypotheticalIntrinsic

            for _ in 0..<min(16, config.maxIterations) {
                var next = simCombined
                for v in 0..<n {
                    var survival = 1.0
                    for incoming in reverseEdges[v] {
                        let trans = min(0.96, config.hopDecayFactor * incoming.weight * simCombined[incoming.source])
                        survival *= (1.0 - trans)
                    }
                    let inh = 1.0 - survival
                    next[v] = 1.0 - (1.0 - hypotheticalIntrinsic[v]) * (1.0 - inh * 0.88)
                }
                simCombined = next
            }

            let newTotalRisk = simCombined.reduce(0.0, +)
            let recoveryGain = max(0.0, (baselineTotalRisk - newTotalRisk) / max(1.0, Double(n)) * 100.0)
            let reachCount = downstreamReachCounts[idx]

            let guidance: String
            if reachCount > 0 {
                guidance = "「\(node.title)」が\(node.masteryLevel.japaneseTitle)のため、下流の\(reachCount)件の概念に脆弱性が波及しています。最優先で白紙から説明し直しましょう。"
            } else {
                guidance = "「\(node.title)」の\(node.masteryLevel.japaneseTitle)をL2へ引き上げると、図解の穴が塞がります。"
            }

            candidates.append(
                RemediationPriorityItem(
                    nodeId: node.id,
                    title: node.title,
                    currentMastery: node.masteryLevel,
                    impactedDownstreamCount: reachCount,
                    expectedStabilityRecoveryScore: recoveryGain,
                    japaneseGuidance: guidance
                )
            )
        }

        return candidates.sorted { lhs, rhs in
            if abs(lhs.expectedStabilityRecoveryScore - rhs.expectedStabilityRecoveryScore) > 1e-4 {
                return lhs.expectedStabilityRecoveryScore > rhs.expectedStabilityRecoveryScore
            }
            return lhs.impactedDownstreamCount > rhs.impactedDownstreamCount
        }
    }

    private func classifyTier(combinedHeat: Double) -> ThermalSeverityTier {
        if combinedHeat >= 0.72 { return .criticalBlindSpot }
        if combinedHeat >= config.warningActivationThreshold { return .fragileDependency }
        if combinedHeat >= 0.22 { return .mildCaution }
        return .clear
    }

    private func synthesizeNodeRiskReason(
        node: GraphNode,
        intrinsic: Double,
        inherited: Double,
        combined: Double,
        blastCount: Int,
        topSources: [(id: UUID, title: String, contrib: Double)]
    ) -> String {
        if combined < 0.22 {
            return "「\(node.title)」は前提概念と自身の理解がともに安定しています。"
        }
        if node.masteryLevel >= .l2CausalClosure && inherited >= 0.35, let culprit = topSources.first {
            return "自身は\(node.masteryLevel.code)判定ですが、前提である「\(culprit.title)」が未定着なため土台が揺らいでいます。"
        }
        if node.masteryLevel <= .l1JargonEcho && blastCount >= 2 {
            return "自身が\(node.masteryLevel.japaneseTitle)のまま、下流\(blastCount)件の概念を支えている危険なボトルネックです。"
        }
        if let culprit = topSources.first, inherited > intrinsic * 0.7 {
            return "上流の「\(culprit.title)」からの因果連鎖に弱い箇所があり、連動して不安定になっています。"
        }
        return "専門用語や因果の飛躍（未解決ギャップ\(node.gapCount)件）が残っており、口述で詰まりやすい箇所です。"
    }

    private func synthesizeGlobalSummary(
        totalNodes: Int,
        flaggedCount: Int,
        globalIndex: Double,
        topPriority: RemediationPriorityItem?
    ) -> String {
        if flaggedCount == 0 {
            return "全\(totalNodes)枚の概念カードで因果の足場が安定しています。重大な盲点連鎖は検出されませんでした。"
        }
        let percentage = Int((globalIndex * 100.0).rounded())
        if let top = topPriority {
            return "盲点連鎖リスク指数 \(percentage)%（要注意 \(flaggedCount)/\(totalNodes)件）：まず「\(top.title)」を補強すると連鎖リスクを最も大きく下げられます。"
        }
        return "盲点連鎖リスク指数 \(percentage)%（要注意 \(flaggedCount)/\(totalNodes)件）：L0・L1カードの平易な言語化を進めましょう。"
    }

    // MARK: - 因果链级联可靠性分析、分组热力统计与二维空间网格采样

    /// 沿最核心因果推导路径计算该链路“全链一次顺畅口述成功”的联合置信概率与最薄弱环节。
    ///
    /// 【业务意图】：将单卡热力进一步提升为整条考场答题因果链的可靠度评估。
    /// 【边界条件】：图谱为空或无因果链时返回零长度默认报告。
    /// 【副作用说明】：纯函数无副作用。
    public func analyzeCriticalChainVulnerability(
        in graph: ConceptGraph,
        heatmap: BlindSpotHeatmapReport? = nil
    ) -> CausalChainVulnerabilityReport {
        let report = heatmap ?? computeHeatmap(for: graph)
        let concrete = (topologyAnalyzer as? GraphTopologyAnalyzer) ?? GraphTopologyAnalyzer()
        let topo = concrete.analyzeDetailed(graph: graph)
        let chainIds = topo.topologicalSort.longestCausalPathNodeIds
        guard !chainIds.isEmpty else {
            return CausalChainVulnerabilityReport(
                orderedNodeIds: [],
                weakestNodeId: nil,
                weakestNodeTitle: nil,
                chainSurvivalProbability: 0.0,
                chainFailureProbability: 0.0,
                japaneseChainDiagnosis: "まだ有向因果チェーンが結ばれていません。"
            )
        }

        let nodeById = Dictionary(uniqueKeysWithValues: graph.nodes.map { ($0.id, $0) })
        var chainSurvival = 1.0
        var weakestId: UUID?
        var weakestHeat = -1.0

        for nid in chainIds {
            let heat = report.heatIntensity(for: nid)
            let localSurvival = max(0.08, 1.0 - heat * 0.78)
            chainSurvival *= localSurvival
            if heat > weakestHeat {
                weakestHeat = heat
                weakestId = nid
            }
        }

        let failureProb = min(1.0, max(0.0, 1.0 - chainSurvival))
        let weakestTitle = weakestId.flatMap { nodeById[$0]?.title }
        let failPct = Int((failureProb * 100.0).rounded())

        let diagnosis: String
        if let wTitle = weakestTitle, failureProb >= 0.38 {
            diagnosis = "主要因果チェーン（\(chainIds.count)段階）の破断リスクは\(failPct)%です。最弱ボトルネック「\(wTitle)」の強化が急務です。"
        } else {
            diagnosis = "主要因果チェーン（\(chainIds.count)段階）は信頼度\(100 - failPct)%で安定しています。60秒口述での通読に適しています。"
        }

        return CausalChainVulnerabilityReport(
            orderedNodeIds: chainIds,
            weakestNodeId: weakestId,
            weakestNodeTitle: weakestTitle,
            chainSurvivalProbability: chainSurvival,
            chainFailureProbability: failureProb,
            japaneseChainDiagnosis: diagnosis
        )
    }

    /// 按概念节点的 `groupLabel` 聚合并计算各知识板块的平均与峰值盲点热力。
    ///
    /// 【业务意图】：帮助用户在多主题大图谱中一眼锁定哪一个章节模块整体发红。
    /// 【边界条件】：无 `groupLabel` 的卡片自动归入「未分類グループ」。
    /// 【副作用说明】：纯函数无副作用。
    public func summarizeGroupThermalRisks(
        in graph: ConceptGraph,
        heatmap: BlindSpotHeatmapReport? = nil
    ) -> [GroupThermalSummary] {
        guard !graph.nodes.isEmpty else { return [] }
        let report = heatmap ?? computeHeatmap(for: graph)
        let grouped = Dictionary(grouping: graph.nodes) { node -> String in
            let trimmed = node.groupLabel.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? "一般・未分類" : trimmed
        }

        var summaries: [GroupThermalSummary] = []
        for (label, nodes) in grouped {
            let heats = nodes.map { report.heatIntensity(for: $0.id) }
            let meanHeat = heats.reduce(0.0, +) / Double(max(1, heats.count))
            let peakHeat = heats.max() ?? 0.0
            let flagged = nodes.filter { report.nodeHeats[$0.id]?.shouldFlagBlindSpotWarning == true }.count

            summaries.append(
                GroupThermalSummary(
                    groupLabel: label,
                    nodeCount: nodes.count,
                    flaggedCount: flagged,
                    meanHeatIntensity: meanHeat,
                    peakHeatIntensity: peakHeat,
                    severityTier: classifyTier(combinedHeat: meanHeat)
                )
            )
        }

        return summaries.sorted { lhs, rhs in
            if abs(lhs.meanHeatIntensity - rhs.meanHeatIntensity) > 1e-4 {
                return lhs.meanHeatIntensity > rhs.meanHeatIntensity
            }
            return lhs.groupLabel < rhs.groupLabel
        }
    }

    /// 在指定世界矩形内以规则网格采样二维高斯盲点热力场矩阵（可供 Canvas 渲染柔和红晕等高区）。
    ///
    /// 【业务意图】：把图上点状告警转为连片区域视觉热力雾效，使薄弱区域直觉化。
    /// 【边界条件】：行列数安全限制在 `[2, 48]` 内防止过高内存占用；空图谱返回全零矩阵。
    /// 【副作用说明】：纯函数无副作用。
    public func sampleThermalGrid(
        in worldBounds: GraphRect2D,
        graph: ConceptGraph,
        heatmap: BlindSpotHeatmapReport? = nil,
        columns: Int = 20,
        rows: Int = 14,
        bandwidth: Double = 185.0
    ) -> ThermalContourGrid {
        let cols = max(2, min(48, columns))
        let rowsClamped = max(2, min(48, rows))
        let report = heatmap ?? computeHeatmap(for: graph)

        guard !worldBounds.isEmpty, !graph.nodes.isEmpty else {
            return ThermalContourGrid(
                worldBounds: worldBounds,
                columns: cols,
                rows: rowsClamped,
                samples: []
            )
        }

        var samples: [ThermalGridSample] = []
        samples.reserveCapacity(cols * rowsClamped)

        for r in 0..<rowsClamped {
            let v = (Double(r) + 0.5) / Double(rowsClamped)
            let y = worldBounds.minY + worldBounds.height * v
            for c in 0..<cols {
                let u = (Double(c) + 0.5) / Double(cols)
                let x = worldBounds.minX + worldBounds.width * u
                let pt = GraphPoint2D(x: x, y: y)
                let val = evaluateThermalField(at: pt, graph: graph, report: report, bandwidth: bandwidth)
                if val > 0.04 {
                    samples.append(
                        ThermalGridSample(
                            column: c,
                            row: r,
                            worldPoint: pt,
                            normalizedIntensity: val
                        )
                    )
                }
            }
        }

        return ThermalContourGrid(
            worldBounds: worldBounds,
            columns: cols,
            rows: rowsClamped,
            samples: samples
        )
    }
}

/// 【职责说明】：单条核心因果链的抗断裂可靠度分析结果。
/// 【设计模式】：分析值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct CausalChainVulnerabilityReport: Hashable, Sendable {
    public let orderedNodeIds: [UUID]
    public let weakestNodeId: UUID?
    public let weakestNodeTitle: String?
    public let chainSurvivalProbability: Double
    public let chainFailureProbability: Double
    public let japaneseChainDiagnosis: String
}

/// 【职责说明】：按标签分组聚合的盲点风险概览。
/// 【设计模式】：分析值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct GroupThermalSummary: Identifiable, Hashable, Sendable {
    public var id: String { groupLabel }
    public let groupLabel: String
    public let nodeCount: Int
    public let flaggedCount: Int
    public let meanHeatIntensity: Double
    public let peakHeatIntensity: Double
    public let severityTier: ThermalSeverityTier
}

/// 【职责说明】：二维空间盲点热力场中的单个离散网格采样点。
/// 【设计模式】：采样值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ThermalGridSample: Hashable, Sendable {
    public let column: Int
    public let row: Int
    public let worldPoint: GraphPoint2D
    public let normalizedIntensity: Double
}

/// 【职责说明】：包络图谱世界边界的二维高斯热力场栅格矩阵。
/// 【设计模式】：矩阵视图数据容器。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ThermalContourGrid: Hashable, Sendable {
    public let worldBounds: GraphRect2D
    public let columns: Int
    public let rows: Int
    public let samples: [ThermalGridSample]
}
