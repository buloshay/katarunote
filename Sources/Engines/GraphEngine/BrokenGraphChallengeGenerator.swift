import Foundation

/// 【职责说明】：“欠損図解の補完”主动召回挑战的难度分级。
/// 【设计模式】：枚举配置值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum ChallengeDifficulty: String, Codable, CaseIterable, Hashable, Sendable {
    /// 标准（1 处核心缺口，附带 2 个干扰选项）。
    case standard
    /// 进阶（最多 2 处缺口＋关系类型判断，附带 3 个干扰选项）。
    case advanced
    /// 熟达（最多 3 处多跳因果链缺口＋反向陷阱干扰）。
    case mastery

    public var japaneseTitle: String {
        switch self {
        case .standard: return "標準（1〜2箇所の穴埋め）"
        case .advanced: return "応用（因果接続の再構築）"
        case .mastery: return "熟達（複数ノード＆関係判定）"
        }
    }

    public var targetMaskedNodeCount: Int {
        switch self {
        case .standard: return 1
        case .advanced: return 2
        case .mastery: return 3
        }
    }

    public var distractorCount: Int {
        switch self {
        case .standard: return 2
        case .advanced: return 3
        case .mastery: return 4
        }
    }
}

/// 【职责说明】：图谱填空题中的挖空概念卡槽位描述。
/// 【设计模式】：领域题元值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MissingNodeSlot: Identifiable, Hashable, Sendable {
    public var id: UUID { placeholderNodeId }
    /// 在脱敏题面图谱中占位的节点 ID（与原真实节点 ID 故意隔离，防止 UI 泄露答案）。
    public let placeholderNodeId: UUID
    /// 真实图谱中被遮蔽的源节点 ID（仅用于校验）。
    public let expectedOriginalNodeId: UUID
    public let slotLabel: String
    public let expectedTitle: String
    public let expectedSubtitle: String
    public let incomingContextTitles: [String]
    public let outgoingContextTitles: [String]
    /// T1〜T3 渐进式日语提示文本。
    public let progressiveHints: [String]
}

/// 【职责说明】：图谱填空题中被抹除的待重连有向边槽位描述。
/// 【设计模式】：领域题元值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MissingEdgeSlot: Identifiable, Hashable, Sendable {
    public var id: UUID { originalEdgeId }
    public let originalEdgeId: UUID
    /// 题面图谱中的起点 ID（若起点本身是挖空节点，则为对应 `placeholderNodeId`）。
    public let maskedSourceNodeId: UUID
    /// 题面图谱中的终点 ID（若终点本身是挖空节点，则为对应 `placeholderNodeId`）。
    public let maskedTargetNodeId: UUID
    public let expectedSourceOriginalId: UUID
    public let expectedTargetOriginalId: UUID
    public let expectedRelationType: EdgeRelationType
    public let expectedAnnotation: String
}

/// 【职责说明】：供学习者拖拽或点选填入图谱槽位的候选项（包含真值项与拟真日语干扰项）。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ChallengeCandidateOption: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let title: String
    public let subtitle: String
    public let isDistractor: Bool
    /// 若为真值项，记录其对应的原图谱节点 ID；干扰项可为 `nil` 或来自外部干扰概念。
    public let originNodeId: UUID?
    public let distractorReason: String
}

/// 【职责说明】：“欠損図解の補完”完整复盘挑战包，包含遮蔽后图谱、槽位清单、候选词池与日语题目指导。
/// 【设计模式】：挑战题目聚合根 (Challenge Aggregate)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct BrokenGraphChallenge: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let sourceGraphId: UUID
    public let discipline: StudyDiscipline
    public let difficulty: ChallengeDifficulty
    public let maskedGraph: ConceptGraph
    public let originalGroundTruthGraph: ConceptGraph
    public let missingNodeSlots: [MissingNodeSlot]
    public let missingEdgeSlots: [MissingEdgeSlot]
    public let candidateOptions: [ChallengeCandidateOption]
    public let japanesePromptSummary: String
    public let seed: UInt64
}

/// 【职责说明】：用户提交的“欠損図解の補完”重连答卷载荷。
/// 【设计模式】：命令输入值对象 (Submission DTO)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ChallengeUserSubmission: Hashable, Sendable {
    /// 槽位节点填充映射：`[placeholderNodeId: chosenCandidateOption.id]`。
    public let nodeSlotSelections: [UUID: UUID]
    /// 用户补充绘制/恢复的有向边集合（端点使用 `maskedGraph` 中的节点 ID）。
    public let reconstructedEdges: [GraphEdge]
    /// 答题花费时长（秒）。
    public let elapsedSeconds: Int

    public init(
        nodeSlotSelections: [UUID: UUID],
        reconstructedEdges: [GraphEdge],
        elapsedSeconds: Int = 30
    ) {
        self.nodeSlotSelections = nodeSlotSelections
        self.reconstructedEdges = reconstructedEdges
        self.elapsedSeconds = max(1, elapsedSeconds)
    }
}

/// 【职责说明】：单个缺口槽位或重构连线的逐项批改明细（全日语反馈）。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SlotVerificationDetail: Identifiable, Hashable, Sendable {
    /// 【职责说明】：单个缺口槽位或重连有向边的判分匹配结果类别。
    /// 【设计模式】：枚举结果状态。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public enum MatchStatus: String, Codable, Hashable, Sendable {
        case exactMatch
        case isomorphicAlternative
        case reversedDirection
        case relationMismatch
        case wrongOrMissing

        public var japaneseLabel: String {
            switch self {
            case .exactMatch: return "完全一致"
            case .isomorphicAlternative: return "構造同型正解"
            case .reversedDirection: return "因果の向き逆転"
            case .relationMismatch: return "関係ラベル相違"
            case .wrongOrMissing: return "不一致・未補完"
            }
        }
    }

    public let id: String
    public let status: MatchStatus
    public let creditRatio: Double
    public let japaneseExplanation: String
}

/// 【职责说明】：图谱重构拓扑同构校验的完整判分结果，直接联动 FSRS-5 复盘评级。
/// 【设计模式】：判分结果聚合体。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ChallengeVerificationResult: Hashable, Sendable {
    public let challengeId: UUID
    public let accuracyScore: Double
    public let nodeAccuracy: Double
    public let edgeTopologyAccuracy: Double
    public let isTopologicallyIsomorphic: Bool
    public let recommendedRating: ReviewRating
    public let slotDetails: [SlotVerificationDetail]
    public let edgeDetails: [SlotVerificationDetail]
    public let japaneseFeedbackSummary: String
}

/// 【职责说明】：确定性 64 位 SplitMix 伪随机数生成器，保证挑战抽取与选项洗牌在相同种子下严格可复现。
/// 【设计模式】：值语义 PRNG。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 无全局可变状态规则。
private struct SplitMix64PRNG: Sendable {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    mutating func nextInt(upperBound: Int) -> Int {
        guard upperBound > 1 else { return 0 }
        return Int(next() % UInt64(upperBound))
    }

    mutating func shuffled<T>(_ array: [T]) -> [T] {
        var copy = array
        guard copy.count >= 2 else { return copy }
        for i in stride(from: copy.count - 1, through: 1, by: -1) {
            let j = nextInt(upperBound: i + 1)
            if i != j {
                copy.swapAt(i, j)
            }
        }
        return copy
    }
}

/// 【职责说明】：为「欠損図解の補完（Broken Graph Fill）」复盘模式智能生成挖空图谱与多选池，并使用子图同构算法判别重建结构正确率。
/// 【设计模式】：生成器 + 图同构验证器 (Generator & Isomorphism Verifier)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 无状态契约。
public struct BrokenGraphChallengeGenerator: Sendable {
    private let topologyAnalyzer: any IGraphTopologyAnalyzer

    public init(topologyAnalyzer: any IGraphTopologyAnalyzer = GraphTopologyAnalyzer()) {
        self.topologyAnalyzer = topologyAnalyzer
    }

    /// 基于原始知识图谱生成“欠損図解の補完”挑战题。
    ///
    /// 【业务意图】：强迫学习者从因果骨架上下文推断缺失概念节点与关系箭头，验证真正结构理解而非死记硬背。
    /// 【边界条件】：
    /// 1. 节点少于 2 张时无法挖空，仍安全返回一个边/卡基础校验题避免崩溃。
    /// 2. 至少保留 1 张显式锚点卡作为推演抓手，不会把全图挖成全空。
    /// 3. 候选选项池自动注入与学科相符的地道日语拟真干扰项。
    /// 【副作用说明】：纯函数无副作用，若指定 `seed` 则结果完全可复现。
    public func generateChallenge(
        from graph: ConceptGraph,
        discipline: StudyDiscipline = .appliedIT,
        difficulty: ChallengeDifficulty = .standard,
        focusConceptId: UUID? = nil,
        externalDistractorConcepts: [ConceptUnit] = [],
        seed: UInt64 = 20261208
    ) -> BrokenGraphChallenge {
        var rng = SplitMix64PRNG(seed: seed)
        let adjacency = DirectedAdjacencyGraph(graph: graph)
        let concrete = (topologyAnalyzer as? GraphTopologyAnalyzer) ?? GraphTopologyAnalyzer()
        let topology = concrete.analyzeDetailed(graph: graph)

        let n = adjacency.nodeCount
        guard n >= 2 else {
            return fallbackSingleNodeChallenge(
                graph: graph,
                discipline: discipline,
                difficulty: difficulty,
                seed: seed
            )
        }

        // 1. 依据因果桥梁重要性、盲点标志及焦点优先级筛选要挖空的节点
        let maxMaskNodes = min(difficulty.targetMaskedNodeCount, max(1, n - 1))
        let rankedIndices = rankNodesForMasking(
            adjacency: adjacency,
            topology: topology,
            focusConceptId: focusConceptId
        )
        let maskedOrigIndices = Array(rankedIndices.prefix(maxMaskNodes))
        let maskedOrigIdSet = Set(maskedOrigIndices.map { adjacency.nodes[$0].id })

        // 2. 为被遮蔽节点分配脱敏占位 ID（顺序与真实 ID 隔离）
        var placeholderByOriginalId: [UUID: UUID] = [:]
        var placeholderNodesByOrigId: [UUID: GraphNode] = [:]
        let slotLetters = ["A", "B", "C", "D", "E"]

        var missingNodeSlots: [MissingNodeSlot] = []
        var trueCandidates: [ChallengeCandidateOption] = []

        for (slotIdx, origIdx) in maskedOrigIndices.enumerated() {
            let origNode = adjacency.nodes[origIdx]
            let placeholderId = deterministicUUID(seed: seed, salt: UInt64(slotIdx + 1))
            let letter = slotIdx < slotLetters.count ? slotLetters[slotIdx] : "\(slotIdx + 1)"
            let slotTitle = "空欄 \(letter)"

            placeholderByOriginalId[origNode.id] = placeholderId
            var maskedCard = origNode
            // 构造占位节点替换到题面图谱中（保持位置与尺寸，完全擦除文字与个人笔记泄露）
            maskedCard = GraphNode(
                id: placeholderId,
                conceptId: nil,
                title: "［\(slotTitle)］",
                subtitle: "前後の矢印から概念を特定して補完",
                positionX: origNode.positionX,
                positionY: origNode.positionY,
                width: origNode.width,
                height: origNode.height,
                masteryLevel: .l0Unstarted,
                hasBlindSpotWarning: false,
                gapCount: 0,
                isPinnedPosition: origNode.isPinnedPosition,
                groupLabel: origNode.groupLabel
            )
            placeholderNodesByOrigId[origNode.id] = maskedCard

            let inTitles = adjacency.inNeighbors[origIdx].map { idx -> String in
                let id = adjacency.nodes[idx].id
                return maskedOrigIdSet.contains(id) ? "他の空欄" : adjacency.nodes[idx].title
            }
            let outTitles = adjacency.outNeighbors[origIdx].map { idx -> String in
                let id = adjacency.nodes[idx].id
                return maskedOrigIdSet.contains(id) ? "他の空欄" : adjacency.nodes[idx].title
            }

            let hints = buildNodeProgressiveHints(
                node: origNode,
                inTitles: inTitles,
                outTitles: outTitles,
                discipline: discipline
            )

            missingNodeSlots.append(
                MissingNodeSlot(
                    placeholderNodeId: placeholderId,
                    expectedOriginalNodeId: origNode.id,
                    slotLabel: slotTitle,
                    expectedTitle: origNode.title,
                    expectedSubtitle: origNode.subtitle,
                    incomingContextTitles: inTitles,
                    outgoingContextTitles: outTitles,
                    progressiveHints: hints
                )
            )

            trueCandidates.append(
                ChallengeCandidateOption(
                    id: deterministicUUID(seed: seed ^ 0xA5A5, salt: UInt64(slotIdx + 100)),
                    title: origNode.title,
                    subtitle: origNode.subtitle,
                    isDistractor: false,
                    originNodeId: origNode.id,
                    distractorReason: ""
                )
            )
        }

        // 3. 筛选待恢复的缺失有向边（优先关联到挖空槽位或关键因果链上的边）
        let candidateEdges = adjacency.nonSelfEdges.sorted { lhs, rhs in
            let lTouchesMask = maskedOrigIdSet.contains(lhs.sourceNodeId) || maskedOrigIdSet.contains(lhs.targetNodeId)
            let rTouchesMask = maskedOrigIdSet.contains(rhs.sourceNodeId) || maskedOrigIdSet.contains(rhs.targetNodeId)
            if lTouchesMask != rTouchesMask { return lTouchesMask }
            return lhs.relationType.causalReasoningWeight > rhs.relationType.causalReasoningWeight
        }

        let targetMaskedEdgesCount: Int
        switch difficulty {
        case .standard: targetMaskedEdgesCount = min(candidateEdges.count, 1)
        case .advanced: targetMaskedEdgesCount = min(candidateEdges.count, 2)
        case .mastery: targetMaskedEdgesCount = min(candidateEdges.count, 3)
        }

        let selectedMaskedEdges = Array(candidateEdges.prefix(targetMaskedEdgesCount))
        let maskedEdgeIdSet = Set(selectedMaskedEdges.map(\.id))

        let missingEdgeSlots: [MissingEdgeSlot] = selectedMaskedEdges.map { edge in
            let maskedSrc = placeholderByOriginalId[edge.sourceNodeId] ?? edge.sourceNodeId
            let maskedDst = placeholderByOriginalId[edge.targetNodeId] ?? edge.targetNodeId
            return MissingEdgeSlot(
                originalEdgeId: edge.id,
                maskedSourceNodeId: maskedSrc,
                maskedTargetNodeId: maskedDst,
                expectedSourceOriginalId: edge.sourceNodeId,
                expectedTargetOriginalId: edge.targetNodeId,
                expectedRelationType: edge.relationType,
                expectedAnnotation: edge.annotation
            )
        }

        // 4. 组装脱敏后的题面图谱 `maskedGraph`
        let maskedNodes: [GraphNode] = graph.nodes.map { node in
            if let maskedCard = placeholderNodesByOrigId[node.id] {
                return maskedCard
            }
            return node
        }
        let remainingEdges: [GraphEdge] = graph.edges.compactMap { edge in
            guard !maskedEdgeIdSet.contains(edge.id) else { return nil }
            let newSrc = placeholderByOriginalId[edge.sourceNodeId] ?? edge.sourceNodeId
            let newDst = placeholderByOriginalId[edge.targetNodeId] ?? edge.targetNodeId
            return GraphEdge(
                id: edge.id,
                sourceNodeId: newSrc,
                targetNodeId: newDst,
                relationType: edge.relationType,
                annotation: edge.annotation,
                strength: edge.strength
            )
        }
        let maskedGraph = ConceptGraph(
            id: graph.id,
            deckId: graph.deckId,
            title: "\(graph.title)（欠損補完）",
            layoutMode: graph.layoutMode,
            nodes: maskedNodes,
            edges: remainingEdges
        )

        // 5. 生成高迷惑性日语干扰项并混洗候选池
        let distractors = buildDistractors(
            neededCount: difficulty.distractorCount,
            excludingTitles: Set(trueCandidates.map(\.title)),
            externalConcepts: externalDistractorConcepts,
            discipline: discipline,
            seed: seed,
            rng: &rng
        )
        let allCandidates = rng.shuffled(trueCandidates + distractors)

        let promptSummary = synthesizeChallengePrompt(
            nodeSlotCount: missingNodeSlots.count,
            edgeSlotCount: missingEdgeSlots.count,
            difficulty: difficulty
        )

        return BrokenGraphChallenge(
            id: deterministicUUID(seed: seed, salt: 9999),
            sourceGraphId: graph.id,
            discipline: discipline,
            difficulty: difficulty,
            maskedGraph: maskedGraph,
            originalGroundTruthGraph: graph,
            missingNodeSlots: missingNodeSlots,
            missingEdgeSlots: missingEdgeSlots,
            candidateOptions: allCandidates,
            japanesePromptSummary: promptSummary,
            seed: seed
        )
    }

    // MARK: - 拓扑同构校验与判分

    /// 校验用户提交的图谱补全结果，支持基于标注子图同构匹配的等价解判定并输出精确 FSRS 推荐等级。
    ///
    /// 【业务意图】：
    /// 避免“结构完全合理却因两个对称空栏互换而误判 0 分”的机械死板判定；
    /// 同时能精准抓出「箭头因果逆转」与「关系类别混淆」并给出针对性日语纠正建议。
    /// 【边界条件】：
    /// 1. 未选满槽位或未补齐边时按比例得分并定位具体漏项。
    /// 2. 在存在同构对称解时自动认可结构同构满分。
    /// 【副作用说明】：纯函数无副作用。
    public func verifySubmission(
        _ submission: ChallengeUserSubmission,
        against challenge: BrokenGraphChallenge
    ) -> ChallengeVerificationResult {
        let candidateById = Dictionary(uniqueKeysWithValues: challenge.candidateOptions.map { ($0.id, $0) })
        let slotByPlaceholderId = Dictionary(uniqueKeysWithValues: challenge.missingNodeSlots.map { ($0.placeholderNodeId, $0) })

        // 1. 构造用户重连映射：将 maskedGraph 中的所有节点映射到原图节点身份（或干扰项虚拟 ID）
        var userNodeMappingToOrigin: [UUID: UUID] = [:]
        for node in challenge.maskedGraph.nodes {
            if let slot = slotByPlaceholderId[node.id] {
                if let chosenOptId = submission.nodeSlotSelections[slot.placeholderNodeId],
                   let opt = candidateById[chosenOptId],
                   let originId = opt.originNodeId {
                    userNodeMappingToOrigin[node.id] = originId
                }
            } else {
                // 非空栏节点直接对应自身原节点 ID
                userNodeMappingToOrigin[node.id] = node.id
            }
        }

        // 2. 检测整体重建图谱是否与原图谱构成带语义标签的有向图同构（允许对称槽位合法互换）
        let reconstructedFullEdges = challenge.maskedGraph.edges + submission.reconstructedEdges
        let isIsomorphic = checkLabeledSubgraphIsomorphism(
            challenge: challenge,
            userNodeMappingToOrigin: userNodeMappingToOrigin,
            userFullMaskedEdges: reconstructedFullEdges
        )

        // 3. 逐槽位核验节点填充正确率
        var slotDetails: [SlotVerificationDetail] = []
        var nodeCreditSum = 0.0

        for slot in challenge.missingNodeSlots {
            guard let chosenOptId = submission.nodeSlotSelections[slot.placeholderNodeId],
                  let chosenOpt = candidateById[chosenOptId] else {
                slotDetails.append(
                    SlotVerificationDetail(
                        id: "slot-\(slot.slotLabel)",
                        status: .wrongOrMissing,
                        creditRatio: 0.0,
                        japaneseExplanation: "\(slot.slotLabel)が未回答です。正解は「\(slot.expectedTitle)」でした。"
                    )
                )
                continue
            }

            if chosenOpt.originNodeId == slot.expectedOriginalNodeId {
                nodeCreditSum += 1.0
                slotDetails.append(
                    SlotVerificationDetail(
                        id: "slot-\(slot.slotLabel)",
                        status: .exactMatch,
                        creditRatio: 1.0,
                        japaneseExplanation: "\(slot.slotLabel)に「\(chosenOpt.title)」を正確に配置できました。"
                    )
                )
            } else if isIsomorphic && !chosenOpt.isDistractor {
                nodeCreditSum += 1.0
                slotDetails.append(
                    SlotVerificationDetail(
                        id: "slot-\(slot.slotLabel)",
                        status: .isomorphicAlternative,
                        creditRatio: 1.0,
                        japaneseExplanation: "\(slot.slotLabel)の配置「\(chosenOpt.title)」は対称構造として論理的に同型・正解です。"
                    )
                )
            } else if chosenOpt.isDistractor {
                slotDetails.append(
                    SlotVerificationDetail(
                        id: "slot-\(slot.slotLabel)",
                        status: .wrongOrMissing,
                        creditRatio: 0.0,
                        japaneseExplanation: "\(slot.slotLabel)に選んだ「\(chosenOpt.title)」はダミー選択肢です（\(chosenOpt.distractorReason)）。正しくは「\(slot.expectedTitle)」が入ります。"
                    )
                )
            } else {
                // 属于把原本应填在另一个空栏的概念放错位置
                nodeCreditSum += 0.25
                slotDetails.append(
                    SlotVerificationDetail(
                        id: "slot-\(slot.slotLabel)",
                        status: .wrongOrMissing,
                        creditRatio: 0.25,
                        japaneseExplanation: "「\(chosenOpt.title)」は必要な概念ですが、\(slot.slotLabel)（正しくは「\(slot.expectedTitle)」）とは因果の位置が入れ替わっています。"
                    )
                )
            }
        }

        let nodeAccuracy = challenge.missingNodeSlots.isEmpty
            ? 1.0
            : nodeCreditSum / Double(challenge.missingNodeSlots.count)

        // 4. 逐条核验缺失有向边的重连正确性（区分：完全一致 / 仅关系标签错 / 方向颠倒 / 缺失）
        var edgeDetails: [SlotVerificationDetail] = []
        var edgeCreditSum = 0.0

        // 将用户新增的边归一化为原图节点 ID 对，方便即使在槽位填入后也能验证连线方向
        let userAddedMapped: [(srcOrigin: UUID?, dstOrigin: UUID?, edge: GraphEdge)] = submission.reconstructedEdges.map { edge in
            let s = userNodeMappingToOrigin[edge.sourceNodeId]
            let d = userNodeMappingToOrigin[edge.targetNodeId]
            return (s, d, edge)
        }

        let truthById = Dictionary(uniqueKeysWithValues: challenge.originalGroundTruthGraph.nodes.map { ($0.id, $0.title) })

        for missingEdge in challenge.missingEdgeSlots {
            let expSrc = missingEdge.expectedSourceOriginalId
            let expDst = missingEdge.expectedTargetOriginalId
            let srcTitle = truthById[expSrc] ?? "始点概念"
            let dstTitle = truthById[expDst] ?? "終点概念"

            // 查找完全同向匹配（或基于 masked ID 直接同向连接）
            let directMatches = userAddedMapped.filter { item in
                let matchedOrigin = (item.srcOrigin == expSrc && item.dstOrigin == expDst)
                let matchedMasked = (item.edge.sourceNodeId == missingEdge.maskedSourceNodeId &&
                                     item.edge.targetNodeId == missingEdge.maskedTargetNodeId)
                return matchedOrigin || matchedMasked
            }

            if let exact = directMatches.first(where: { $0.edge.relationType == missingEdge.expectedRelationType }) {
                edgeCreditSum += 1.0
                edgeDetails.append(
                    SlotVerificationDetail(
                        id: "edge-\(missingEdge.originalEdgeId.uuidString)",
                        status: .exactMatch,
                        creditRatio: 1.0,
                        japaneseExplanation: "「\(srcTitle) → \(dstTitle)」（\(exact.edge.relationType.japaneseLabel)）を正しく復元しました。"
                    )
                )
                continue
            }

            if let relMismatch = directMatches.first {
                edgeCreditSum += 0.65
                edgeDetails.append(
                    SlotVerificationDetail(
                        id: "edge-\(missingEdge.originalEdgeId.uuidString)",
                        status: .relationMismatch,
                        creditRatio: 0.65,
                        japaneseExplanation: "「\(srcTitle) → \(dstTitle)」の向きは正解ですが、関係ラベルは「\(relMismatch.edge.relationType.japaneseLabel)」ではなく「\(missingEdge.expectedRelationType.japaneseLabel)」が適切です。"
                    )
                )
                continue
            }

            // 检查是否画反方向
            let reversedMatches = userAddedMapped.filter { item in
                let revOrigin = (item.srcOrigin == expDst && item.dstOrigin == expSrc)
                let revMasked = (item.edge.sourceNodeId == missingEdge.maskedTargetNodeId &&
                                 item.edge.targetNodeId == missingEdge.maskedSourceNodeId)
                return revOrigin || revMasked
            }

            if reversedMatches.first != nil {
                edgeCreditSum += 0.35
                edgeDetails.append(
                    SlotVerificationDetail(
                        id: "edge-\(missingEdge.originalEdgeId.uuidString)",
                        status: .reversedDirection,
                        creditRatio: 0.35,
                        japaneseExplanation: "「\(dstTitle) → \(srcTitle)」と矢印が逆向きです。原因と結果（\(srcTitle) → \(dstTitle)）の向きを見直しましょう。"
                    )
                )
                continue
            }

            // 若整张图通过对称重排达成了全图同构，同样予以认可
            if isIsomorphic {
                edgeCreditSum += 1.0
                edgeDetails.append(
                    SlotVerificationDetail(
                        id: "edge-\(missingEdge.originalEdgeId.uuidString)",
                        status: .isomorphicAlternative,
                        creditRatio: 1.0,
                        japaneseExplanation: "対称な図解構造として等価な接続が補完されました。"
                    )
                )
            } else {
                edgeDetails.append(
                    SlotVerificationDetail(
                        id: "edge-\(missingEdge.originalEdgeId.uuidString)",
                        status: .wrongOrMissing,
                        creditRatio: 0.0,
                        japaneseExplanation: "「\(srcTitle) → \(dstTitle)」（\(missingEdge.expectedRelationType.japaneseLabel)）の接続が不足しています。"
                    )
                )
            }
        }

        let edgeAccuracy = challenge.missingEdgeSlots.isEmpty
            ? 1.0
            : edgeCreditSum / Double(challenge.missingEdgeSlots.count)

        let totalAccuracy: Double
        if challenge.missingEdgeSlots.isEmpty {
            totalAccuracy = nodeAccuracy
        } else if challenge.missingNodeSlots.isEmpty {
            totalAccuracy = edgeAccuracy
        } else {
            totalAccuracy = nodeAccuracy * 0.55 + edgeAccuracy * 0.45
        }

        let rating = mapAccuracyToFSRSRating(accuracy: totalAccuracy, elapsedSeconds: submission.elapsedSeconds)
        let summary = synthesizeVerificationFeedback(
            totalAccuracy: totalAccuracy,
            isIsomorphic: isIsomorphic,
            rating: rating
        )

        return ChallengeVerificationResult(
            challengeId: challenge.id,
            accuracyScore: totalAccuracy,
            nodeAccuracy: nodeAccuracy,
            edgeTopologyAccuracy: edgeAccuracy,
            isTopologicallyIsomorphic: isIsomorphic,
            recommendedRating: rating,
            slotDetails: slotDetails,
            edgeDetails: edgeDetails,
            japaneseFeedbackSummary: summary
        )
    }

    // MARK: - 内部算法：带标签子图同构判定 & 挖空节点筛选

    /// 检验用户补全后的有向带标签图是否与原真值图严格同构。
    private func checkLabeledSubgraphIsomorphism(
        challenge: BrokenGraphChallenge,
        userNodeMappingToOrigin: [UUID: UUID],
        userFullMaskedEdges: [GraphEdge]
    ) -> Bool {
        let truthNodes = challenge.originalGroundTruthGraph.nodes
        guard userNodeMappingToOrigin.count == truthNodes.count else { return false }

        // 检查用户是否构建了覆盖原图全部节点 ID 的双射
        let mappedTargets = Set(userNodeMappingToOrigin.values)
        let truthIds = Set(truthNodes.map(\.id))
        guard mappedTargets == truthIds else { return false }

        /// 【职责说明】：标注有向边指纹键值（用于多重边同构集合精确比对）。
        /// 【设计模式】：复合哈希值对象。
        /// 【设计原则】：遵循单一职责原则(SRP)。
        struct EdgeSignature: Hashable {
            let src: UUID
            let dst: UUID
            let relation: EdgeRelationType
        }

        var truthEdgeBag: [EdgeSignature: Int] = [:]
        for edge in challenge.originalGroundTruthGraph.edges {
            let sig = EdgeSignature(src: edge.sourceNodeId, dst: edge.targetNodeId, relation: edge.relationType)
            truthEdgeBag[sig, default: 0] += 1
        }

        var userEdgeBag: [EdgeSignature: Int] = [:]
        for edge in userFullMaskedEdges {
            guard let mappedSrc = userNodeMappingToOrigin[edge.sourceNodeId],
                  let mappedDst = userNodeMappingToOrigin[edge.targetNodeId] else {
                return false
            }
            let sig = EdgeSignature(src: mappedSrc, dst: mappedDst, relation: edge.relationType)
            userEdgeBag[sig, default: 0] += 1
        }

        return truthEdgeBag == userEdgeBag
    }

    private func rankNodesForMasking(
        adjacency: DirectedAdjacencyGraph,
        topology: DetailedGraphTopologyReport,
        focusConceptId: UUID?
    ) -> [Int] {
        let centralityById = Dictionary(uniqueKeysWithValues: topology.nodeMetrics.map { ($0.nodeId, $0.betweennessCentrality) })

        return (0..<adjacency.nodeCount).sorted { lhs, rhs in
            let nodeL = adjacency.nodes[lhs]
            let nodeR = adjacency.nodes[rhs]

            func score(_ idx: Int, _ node: GraphNode) -> Double {
                let inDeg = adjacency.uniqueInDegree(of: idx)
                let outDeg = adjacency.uniqueOutDegree(of: idx)
                let isBridge = (inDeg > 0 && outDeg > 0) ? 4.0 : 0.0
                let focusBonus = (focusConceptId != nil && node.conceptId == focusConceptId) ? 5.0 : 0.0
                let blindSpotBonus = node.hasBlindSpotWarning ? 2.5 : 0.0
                let centrality = (centralityById[node.id] ?? 0.0) * 6.0
                let degreeScore = Double(min(4, inDeg + outDeg)) * 0.8
                return focusBonus + isBridge + blindSpotBonus + centrality + degreeScore
            }

            let sL = score(lhs, nodeL)
            let sR = score(rhs, nodeR)
            if abs(sL - sR) > 1e-6 { return sL > sR }
            return lhs < rhs
        }
    }

    private func buildNodeProgressiveHints(
        node: GraphNode,
        inTitles: [String],
        outTitles: [String],
        discipline: StudyDiscipline
    ) -> [String] {
        let t1: String
        if !inTitles.isEmpty {
            t1 = "ヒント1（前提からの手掛かり）：「\(inTitles[0])」をきっかけに導かれる概念です。"
        } else if !outTitles.isEmpty {
            t1 = "ヒント1（結論への手掛かり）：この概念が土台となって「\(outTitles[0])」を引き起こします。"
        } else {
            t1 = "ヒント1（分野の手掛かり）：\(discipline.japaneseTitle)における中核概念のひとつです。"
        }

        let firstChar = node.title.first.map { String($0) } ?? ""
        let count = node.title.count
        let t2 = "ヒント2（文字の手掛かり）：先頭は「\(firstChar)」で始まり、全体の長さは\(count)文字です。"

        let subHint = node.subtitle.isEmpty ? discipline.diagnosticFocusHint : node.subtitle
        let t3 = "ヒント3（役割の要旨）：\(subHint)"

        return [t1, t2, t3]
    }

    private func buildDistractors(
        neededCount: Int,
        excludingTitles: Set<String>,
        externalConcepts: [ConceptUnit],
        discipline: StudyDiscipline,
        seed: UInt64,
        rng: inout SplitMix64PRNG
    ) -> [ChallengeCandidateOption] {
        guard neededCount > 0 else { return [] }
        var usedTitles = excludingTitles
        var distractors: [ChallengeCandidateOption] = []

        // 先从同门类其他未入图谱的真实概念抽取强干扰项，严禁跨学科概念混入干扰选项
        let sameDisciplineExternal = externalConcepts.filter { $0.discipline == discipline }
        let shuffledExternal = rng.shuffled(sameDisciplineExternal)
        for concept in shuffledExternal where distractors.count < neededCount {
            guard !usedTitles.contains(concept.title) else { continue }
            usedTitles.insert(concept.title)
            distractors.append(
                ChallengeCandidateOption(
                    id: deterministicUUID(seed: seed ^ 0x5555, salt: UInt64(distractors.count + 500)),
                    title: concept.title,
                    subtitle: concept.coreThesis.isEmpty ? concept.discipline.shortJapaneseTitle : concept.coreThesis,
                    isDistractor: true,
                    originNodeId: nil,
                    distractorReason: "別の論点で使われる関連概念であり、この因果連鎖の直接の部品ではありません"
                )
            )
        }

        // 若外部池不足，则补充按学科定制的地道日语概念混淆项
        let domainPool = rng.shuffled(disciplineDistractorTemplates(for: discipline))
        for item in domainPool where distractors.count < neededCount {
            guard !usedTitles.contains(item.title) else { continue }
            usedTitles.insert(item.title)
            distractors.append(
                ChallengeCandidateOption(
                    id: deterministicUUID(seed: seed ^ 0x7777, salt: UInt64(distractors.count + 700)),
                    title: item.title,
                    subtitle: item.subtitle,
                    isDistractor: true,
                    originNodeId: nil,
                    distractorReason: item.reason
                )
            )
        }
        return distractors
    }

    private func disciplineDistractorTemplates(for discipline: StudyDiscipline) -> [(title: String, subtitle: String, reason: String)] {
        switch discipline {
        case .appliedIT:
            return [
                ("単純タイムアウト延長", "待受時間のみを延ばす対症療法", "過負荷時の本質的な遮断・分離機構ではなく逆効果になる場合があります"),
                ("全件同期ロック", "処理全体を単一ロックで直列化", "可用性やスループットを著しく損なうため該当メカニズムの解ではありません"),
                ("平文キャッシュ永続化", "暗号化せずローカル保存する設計", "セキュリティ要件と衝突する誤った設計パターンです"),
                ("ラウンドロビン固定", "状態を見ずに均等振り分けする方式", "負荷や異常ノードを検知する適応型制御とは役割が異なります")
            ]
        case .civilAdminLaw:
            return [
                ("無過失絶対責任", "帰責事由を一切問わず責任を負わせる原則", "本論点の過失要件や免責構成とは体系が異なります"),
                ("当事者間の信義則のみ", "具体的条文要件を飛ばした一般条項適用", "要件事実の因果連鎖における直接の要件ではありません"),
                ("当然無効・遡及消滅", "取消権者の意思表示を待たず最初から無効とする扱い", "取消し前の善意の第三者保護などとは効果の性質が異なります"),
                ("行政裁量の完全無拘束", "司法審査が一切及ばないとする極論", "裁量権の逸脱・濫用審査の枠組みと相反します")
            ]
        case .accountingFinance:
            return [
                ("現金主義による即時費用化", "入出金時点のみで損益を確定する方式", "発生主義や費用収益対応の原則と噛み合いません"),
                ("簿価の一律据え置き", "時価下落や減損兆候を一切反映しない処理", "資産性の低下を認識する評価基準と異なります"),
                ("資本剰余金への直接振替", "当期純損益を経由せず剰余金を増減する操作", "損益計算上の因果フローとは位置づけが違います"),
                ("棚卸資産の無条件一括償却", "原価配分を行わず期末に全額落とす手法", "原価計算の配賦ロジックと矛盾します")
            ]
        case .nursingPathology:
            return [
                ("交感神経の完全遮断", "生体防御の代償反応を一律に止める機序", "初期の代償メカニズムと方向性が異なります"),
                ("局所浮腫の単なる水分過剰", "膠質浸透圧や静水圧の崩れを無視した解釈", "病態生理の一次原因から外れています"),
                ("免疫応答の無差別亢進", "特異的調整を欠いた過剰反応のみを想定", "当該疾患の慢性化・代償連鎖とは別の病態です"),
                ("筋力低下のみによる二次症状", "循環・代謝メカニズムを経由しない単純原因", "因果の要となる中間生理機序が抜けています")
            ]
        case .physicsStatistics:
            return [
                ("線形単調比例の仮定", "非線形性や飽和限界を無視した近似", "極限条件で破綻する単純モデルに過ぎません"),
                ("標本間の完全独立誤認", "共分散や条件付き依存を切り捨てる仮定", "因果連鎖における媒介変数の働きを見落とします"),
                ("平均値のみの代表化", "分散や裾の重さを切り捨てて判断する指標", "例外境界やリスク評価の核心とズレています"),
                ("時間反転対称の強制", "散逸やエントロピー増大を無視した保存則", "不可逆プロセスの説明としては不適合です")
            ]
        case .classicalJapaneseHistory:
            return [
                ("単一人物の気まぐれ説", "制度や財政背景を省いた個人的動機のみの説明", "歴史構造の因果連鎖として要件を満たしません"),
                ("後世の価値観の投影", "当時の身分秩序や儀礼規範を無視した解釈", "時代制約に基づく利害構造と噛み合いません"),
                ("幕府・朝廷の完全融和", "対立や牽制の力学を一切欠いた静態図", "権力バランスの変化を説明する軸から外れています"),
                ("外来文化の無条件受容", "在来秩序との摩擦や変容を省いた単純化", "受容と反発の因果構造とは異なります")
            ]
        }
    }

    private func mapAccuracyToFSRSRating(accuracy: Double, elapsedSeconds: Int) -> ReviewRating {
        if accuracy >= 0.94 && elapsedSeconds <= 75 {
            return .easy
        } else if accuracy >= 0.72 {
            return .good
        } else if accuracy >= 0.42 {
            return .hard
        } else {
            return .again
        }
    }

    private func synthesizeChallengePrompt(
        nodeSlotCount: Int,
        edgeSlotCount: Int,
        difficulty: ChallengeDifficulty
    ) -> String {
        if edgeSlotCount == 0 {
            return "【\(difficulty.japaneseTitle)】図解内の空欄カード\(nodeSlotCount)箇所に当てはまる概念を候補から選び、因果の流れを復元してください。"
        }
        return "【\(difficulty.japaneseTitle)】空欄カード\(nodeSlotCount)箇所の補完と、欠落した関係矢印\(edgeSlotCount)本の接続・ラベル復元を行ってください。"
    }

    private func synthesizeVerificationFeedback(
        totalAccuracy: Double,
        isIsomorphic: Bool,
        rating: ReviewRating
    ) -> String {
        let pct = Int((totalAccuracy * 100.0).rounded())
        if isIsomorphic || totalAccuracy >= 0.95 {
            return "正答率 \(pct)%：因果構造を完全に再構築できました（推奨評価：\(rating.japaneseTitle)）。"
        } else if totalAccuracy >= 0.70 {
            return "正答率 \(pct)%：骨格は掴めています。指摘された関係ラベルや向きを微調整すれば完璧です。"
        } else if totalAccuracy >= 0.40 {
            return "正答率 \(pct)%：原因と結果の向き、または橋渡し概念の位置に曖昧さが残っています。"
        } else {
            return "正答率 \(pct)%：因果の鎖が途中で切れています。まずは前提カード同士のつながりを確認しましょう。"
        }
    }

    private func fallbackSingleNodeChallenge(
        graph: ConceptGraph,
        discipline: StudyDiscipline,
        difficulty: ChallengeDifficulty,
        seed: UInt64
    ) -> BrokenGraphChallenge {
        BrokenGraphChallenge(
            id: deterministicUUID(seed: seed, salt: 1),
            sourceGraphId: graph.id,
            discipline: discipline,
            difficulty: difficulty,
            maskedGraph: graph,
            originalGroundTruthGraph: graph,
            missingNodeSlots: [],
            missingEdgeSlots: [],
            candidateOptions: [],
            japanesePromptSummary: "図解に2枚以上の概念カードと接続線を追加すると、欠損図解の補完問題が自動生成されます。",
            seed: seed
        )
    }

    private func deterministicUUID(seed: UInt64, salt: UInt64) -> UUID {
        var rng = SplitMix64PRNG(seed: seed ^ (salt &* 0x9E3779B97F4A7C15))
        let a = rng.next()
        let b = rng.next()
        let bytes: uuid_t = (
            UInt8((a >> 56) & 0xFF),
            UInt8((a >> 48) & 0xFF),
            UInt8((a >> 40) & 0xFF),
            UInt8((a >> 32) & 0xFF),
            UInt8((a >> 24) & 0xFF),
            UInt8((a >> 16) & 0xFF),
            UInt8(((a >> 8) & 0x0F) | 0x40),
            UInt8(a & 0xFF),
            UInt8(((b >> 56) & 0x3F) | 0x80),
            UInt8((b >> 48) & 0xFF),
            UInt8((b >> 40) & 0xFF),
            UInt8((b >> 32) & 0xFF),
            UInt8((b >> 24) & 0xFF),
            UInt8((b >> 16) & 0xFF),
            UInt8((b >> 8) & 0xFF),
            UInt8(b & 0xFF)
        )
        return UUID(uuid: bytes)
    }
}
