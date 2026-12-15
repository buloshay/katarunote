import Foundation
import SwiftUI

/// 【职责说明】：理解度测试（復習アリーナ）状态编排视图模型，统一调度 FSRS 优先队列、白纸零再现三眼诊断、欠损图解拓扑同构挑战及境界反例测试。
/// 【设计模式】：外观视图模型 (Facade ViewModel) + 命令调度协调器。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)与迪米特法则(LoD)，严格标明 `@Observable @MainActor`。
@Observable
@MainActor
public final class ReviewArenaViewModel {
    private let workspace: KataruWorkspaceViewModel
    private let router: AppRouter
    private let boundaryVerifier: BoundaryResponseVerifier

    // MARK: - 队列与会期总体状态

    /// 是否包含未来 3 天内即将到期的卡片用于超前预习。
    public var includeUpcomingPreview: Bool = false {
        didSet { rebuildDueQueue(preserveSelection: true) }
    }

    /// 今日复盘可用时间预算（分钟，0 代表不限预算展示全部到期项）。
    public var dailyBudgetMinutes: Int = 25 {
        didSet { rebuildDailyPlan() }
    }

    /// 按紧迫度排序的待复盘队列条目。
    public var prioritizedQueue: [ReviewQueuePriorityItem] = []

    /// 基于分钟预算计算出的今日高性价比精选清单。
    public var dailySessionPlan: DailyReviewSessionPlan?

    /// 当前在复盘舞台中聚焦的概念 ID。
    public var selectedConceptId: UUID?

    /// 当前主动召回练习模式（白紙ゼロ再現 / 欠損図解の補完 / 境界・反例テスト）。
    public var selectedMode: ReviewPracticeMode = .blankSheetRecall {
        didSet {
            guard oldValue != selectedMode else { return }
            prepareCurrentModeWorkspace()
            refreshRatingPreviews()
        }
    }

    /// 本次竞技场会话已完成提交的概念 ID 集合。
    public var sessionCompletedConceptIds: Set<UUID> = []

    /// 本次会话累计提交次数。
    public var sessionReviewedCount: Int = 0

    /// 最近一次提交的 FSRS-5 详细演算拆解（用于展示“なぜ次回は N 日後なのか”）。
    public var lastSubmissionBreakdown: FSRSScheduleBreakdown?

    /// 最近一次提交对应的概念标题快照。
    public var lastSubmittedConceptTitle: String?

    /// 供学习者点击查看细节的当前选定评分演算拆解。
    public var inspectedBreakdown: FSRSScheduleBreakdown?

    /// 是否展开 FSRS-5 算法透明度说明抽屉。
    public var showFSRSFormulaDetail: Bool = false

    // MARK: - 模式 1：白紙ゼロ再現 状态

    /// 隐藏原典后的空白回忆草稿文本。
    public var blankDraftText: String = ""

    /// 本次白纸讲解面向的假想听众层级。
    public var targetAudience: AudienceLevel = .highSchoolPeer {
        didSet {
            if blankDiagnosticReport != nil {
                runBlankSheetTripleFilter(triggerHaptics: false)
            }
        }
    }

    /// 是否展开因果检查点的提问清单（仅显示問題，不泄露原典答案）。
    public var showCheckpointPrompts: Bool = false

    /// 是否解锁对照原本范文与原典抜粋。
    public var showOriginalComparison: Bool = false

    /// 最近一次三眼照妖镜诊断结果。
    public var blankDiagnosticReport: GapDiagnosticReport?

    /// 是否已将本次优质白纸改写同步覆盖回概念草稿库。
    public var didSyncBlankDraftToLibrary: Bool = false

    // MARK: - 模式 2：欠損図解の補完 状态

    /// 挖空图谱挑战难度级别。
    public var challengeDifficulty: ChallengeDifficulty = .standard {
        didSet {
            guard oldValue != challengeDifficulty else { return }
            regenerateBrokenGraphChallenge(advanceSeed: true)
        }
    }

    /// 当前生成的图谱挖空挑战题目包。
    public var activeGraphChallenge: BrokenGraphChallenge?

    /// 当前点选准备填充的空栏槽位 `placeholderNodeId`。
    public var selectedSlotPlaceholderId: UUID?

    /// 槽位已填候选映射：`[placeholderNodeId: candidateOption.id]`。
    public var slotSelections: [UUID: UUID] = [:]

    /// 用户手动在图上连接补齐的有向边列表。
    public var reconstructedEdges: [GraphEdge] = []

    /// 正在交互式连线时已点选的起点节点 ID（nil 表示尚未处于连线起手）。
    public var pendingEdgeSourceNodeId: UUID?

    /// 是否处于“点选两点连线”模式。
    public var isEdgeDrawingMode: Bool = false {
        didSet {
            if !isEdgeDrawingMode {
                pendingEdgeSourceNodeId = nil
            }
        }
    }

    /// 准备追加连线时选择的语义关系类型。
    public var pendingEdgeRelationType: EdgeRelationType = .causal

    /// 每个空栏当前已揭示的渐进提示阶梯数（0〜3）。
    public var revealedHintCountBySlot: [UUID: Int] = [:]

    /// 是否在图谱画布显示缺失边虚线引导幽灵线。
    public var showMissingEdgeGhostGuides: Bool = false

    /// 图谱同构校验引擎返回的完整批改结果。
    public var graphVerificationResult: ChallengeVerificationResult?

    private var challengeSeed: UInt64 = 20261208

    // MARK: - 模式 3：境界・反例テスト 状态

    /// 学习者在揭晓答案前书写的成立边界与破绽假说。
    public var boundaryHypothesisDraft: String = ""

    /// 是否已揭晓概念原典边界反例说明。
    public var isBoundaryTruthRevealed: Bool = false

    /// 境界假设自动评估结果。
    public var boundaryVerification: BoundaryVerificationResult?

    /// 学习者自我核验勾选的边界准则索引集合。
    public var checkedBoundaryCriteria: Set<Int> = []

    // MARK: - FSRS 实时预览与计时锚点

    /// 四个评分档位对应的实时间隔预览。
    public var ratingPreviews: [RatingIntervalPreview] = []

    /// 进入当前概念练习的开始时间戳（用于测算真实复盘耗时秒数）。
    public var practiceStartedAt: Date = Date()

    /// 缓存来自仓库的各专题原始图谱，避免重复 SwiftData 查表。
    private var graphCacheByDeckId: [UUID: ConceptGraph] = [:]

    // MARK: - 构造器

    /// 初始化复盘竞技场视图模型。
    ///
    /// 【业务意图】：注入全局工作区门面与路由协调器，拉齐预算、听众偏好与初始队列。
    /// 【边界条件】：若工作区尚未完成加载，队列安全维持空集合等待同步刷新。
    /// 【副作用说明】：构建后自动同步队列与当前焦点概念准备状态。
    public init(
        workspace: KataruWorkspaceViewModel,
        router: AppRouter,
        boundaryVerifier: BoundaryResponseVerifier = BoundaryResponseVerifier()
    ) {
        self.workspace = workspace
        self.router = router
        self.boundaryVerifier = boundaryVerifier
        self.dailyBudgetMinutes = max(5, workspace.profile.dailyTargetMinutes)
        self.targetAudience = workspace.profile.preferredAudience
        synchronizeWithWorkspace()
    }

    // MARK: - 派生只读视图属性

    /// 当前选中的待复盘概念单元。
    public var activeConcept: ConceptUnit? {
        if let selectedConceptId, let found = workspace.concepts.first(where: { $0.id == selectedConceptId }) {
            return found
        }
        if let firstQueue = prioritizedQueue.first,
           let found = workspace.concepts.first(where: { $0.id == firstQueue.card.conceptId }) {
            return found
        }
        return workspace.activeConcept
    }

    /// 当前概念关联的 FSRS 调度卡片（若缺失则合成一张临时初始卡防崩溃）。
    public var activeCard: ReviewCard? {
        guard let concept = activeConcept else { return nil }
        if let found = workspace.reviewCards.first(where: { $0.conceptId == concept.id }) {
            return found
        }
        return ReviewCard(
            conceptId: concept.id,
            stability: 1.5,
            difficulty: 5.2,
            preferredMode: selectedMode
        )
    }

    /// 根据概念 ID 查找概念实体（通过工作区快照查询，严守迪米特法则）。
    public func concept(for conceptId: UUID) -> ConceptUnit? {
        workspace.concepts.first { $0.id == conceptId }
    }

    /// 当前所有概念总数量。
    public var totalConceptCount: Int {
        workspace.concepts.count
    }

    /// 今日仍需复盘的概念数量（不含本次会话刚完成且已推后到期的）。
    public var remainingDueCount: Int {
        let now = Date()
        return workspace.reviewCards.filter { $0.dueDate <= now }.count
    }

    /// 当前用户配置的日语振假名显示开关。
    public var showRubyAnnotations: Bool {
        workspace.profile.showRubyAnnotations
    }

    /// 基于当前练习进展与诊断/图谱结果推算的最优推荐评分档位（用于高亮对应评分钮）。
    public var recommendedRatingHighlight: ReviewRating? {
        switch selectedMode {
        case .blankSheetRecall:
            guard let report = blankDiagnosticReport else { return nil }
            switch report.recommendedMastery {
            case .l0Unstarted: return .again
            case .l1JargonEcho: return .hard
            case .l2CausalClosure: return .good
            case .l3TransferMastery: return .easy
            }
        case .brokenGraphFill:
            return graphVerificationResult?.recommendedRating
        case .boundaryCounterChallenge:
            return boundaryVerification?.recommendedRating
        }
    }

    /// 当前用于 FSRS 调度及预览的有效掌握度（若用户在白纸自测刚测出更高或更实时的级别则同步参与评估）。
    public var effectiveMasteryForScheduling: MasteryLevel {
        guard let concept = activeConcept else { return .l1JargonEcho }
        if selectedMode == .blankSheetRecall, let report = blankDiagnosticReport {
            return report.recommendedMastery
        }
        return concept.masteryLevel
    }

    // MARK: - 队列同步与概念切换

    /// 与工作区最新卡片、概念及路由深链状态保持同步。
    ///
    /// 【业务意图】：冷启动、外部修改草稿或通过 `katarunote://recall` 唤起时自动聚焦最紧迫待复习卡片。
    /// 【边界条件】：幂等防抖，保留用户当前未提交输入，仅当目标概念无效时回退至队首。
    /// 【副作用说明】：更新队列缓存与额定预览值。
    public func synchronizeWithWorkspace() {
        rebuildDueQueue(preserveSelection: true)

        if router.isBlankRecallPresented {
            selectedMode = .blankSheetRecall
            if let firstDue = prioritizedQueue.first {
                selectConceptForReview(conceptId: firstDue.card.conceptId, applyPreferredMode: false)
            }
            router.isBlankRecallPresented = false
            return
        }

        if let routedConceptId = router.selectedConceptId,
           workspace.concepts.contains(where: { $0.id == routedConceptId }),
           selectedConceptId == nil {
            selectConceptForReview(conceptId: routedConceptId, applyPreferredMode: false)
            return
        }

        if selectedConceptId == nil || activeConcept == nil {
            if let first = prioritizedQueue.first {
                selectConceptForReview(conceptId: first.card.conceptId, applyPreferredMode: true)
            } else if let fallback = workspace.concepts.first {
                selectConceptForReview(conceptId: fallback.id, applyPreferredMode: false)
            }
        } else {
            refreshRatingPreviews()
        }
    }

    /// 重建按 FSRS 遗忘风险和掌握度紧迫性加权排序的待复盘队列。
    public func rebuildDueQueue(preserveSelection: Bool) {
        let masteryMap = Dictionary(uniqueKeysWithValues: workspace.concepts.map { ($0.id, $0.masteryLevel) })
        let daysAhead = includeUpcomingPreview ? 3 : 0
        var items = workspace.container.fsrsEngine.prioritizeDueQueue(
            cards: workspace.reviewCards,
            masteryByConceptId: masteryMap,
            at: Date(),
            includeUpcomingWithinDays: daysAhead
        )

        // 若今日已全部完成且未勾选超前预习，保留最近即将到期的 6 张卡片以供“自由練習”而不出现冷场空页
        if items.isEmpty && !workspace.reviewCards.isEmpty {
            items = workspace.container.fsrsEngine.prioritizeDueQueue(
                cards: workspace.reviewCards,
                masteryByConceptId: masteryMap,
                at: Date(),
                includeUpcomingWithinDays: 30
            )
            if items.isEmpty {
                items = workspace.reviewCards.prefix(6).map { card in
                    let mastery = masteryMap[card.conceptId] ?? .l1JargonEcho
                    return ReviewQueuePriorityItem(
                        card: card,
                        masteryLevel: mastery,
                        currentRetrievability: 0.94,
                        overdueDays: 0,
                        urgencyScore: 10,
                        japaneseUrgencyTag: "定着強化（任意練習）"
                    )
                }
            }
        }

        self.prioritizedQueue = items
        rebuildDailyPlan()

        if !preserveSelection, let first = items.first {
            selectConceptForReview(conceptId: first.card.conceptId, applyPreferredMode: true)
        }
    }

    private func rebuildDailyPlan() {
        let masteryMap = Dictionary(uniqueKeysWithValues: workspace.concepts.map { ($0.id, $0.masteryLevel) })
        let budget = dailyBudgetMinutes > 0 ? dailyBudgetMinutes : 240
        dailySessionPlan = workspace.container.fsrsEngine.planDailyReviewSession(
            cards: workspace.reviewCards,
            masteryByConceptId: masteryMap,
            budgetMinutes: budget,
            at: Date()
        )
    }

    /// 在顶部复盘队列横条中选中目标概念并初始化练习上下文。
    ///
    /// 【业务意图】：切换概念时同步更新工作区上下文、清空上一张卡的暂存回答并预热对应模式题目。
    /// 【边界条件】：若 `applyPreferredMode == true`，在目标卡模式不同时自动切换到卡片推荐练习法。
    /// 【副作用说明】：重置本地作答草稿与图谱填充状态，触发轻触触觉。
    public func selectConceptForReview(conceptId: UUID, applyPreferredMode: Bool = false) {
        guard let concept = workspace.concepts.first(where: { $0.id == conceptId }) else { return }
        selectedConceptId = concept.id
        workspace.selectConcept(concept)
        practiceStartedAt = Date()
        inspectedBreakdown = nil
        lastSubmissionBreakdown = nil

        if applyPreferredMode,
           let card = workspace.reviewCards.first(where: { $0.conceptId == conceptId }),
           selectedMode != card.preferredMode {
            selectedMode = card.preferredMode
        } else {
            prepareCurrentModeWorkspace()
            refreshRatingPreviews()
        }
        workspace.container.haptics.triggerSoftSelection()
    }

    private func prepareCurrentModeWorkspace() {
        practiceStartedAt = Date()
        switch selectedMode {
        case .blankSheetRecall:
            blankDraftText = ""
            blankDiagnosticReport = nil
            showCheckpointPrompts = false
            showOriginalComparison = false
            didSyncBlankDraftToLibrary = false
            targetAudience = activeConcept?.targetAudience ?? workspace.profile.preferredAudience

        case .brokenGraphFill:
            regenerateBrokenGraphChallenge(advanceSeed: false)

        case .boundaryCounterChallenge:
            boundaryHypothesisDraft = ""
            isBoundaryTruthRevealed = false
            boundaryVerification = nil
            checkedBoundaryCriteria = []
        }
    }

    // MARK: - 模式 1：白紙ゼロ再現 业务逻辑

    /// 向当前白纸草稿中智能追加一条日语逻辑连接引导词。
    ///
    /// 【业务意图】：帮助在白纸前不知从何落笔的学习者快速建立因果结构句型。
    /// 【边界条件】：若草稿非空且末尾无换行/句号，自动补充换行间隔。
    /// 【副作用说明】：修改 `blankDraftText` 并触发轻选触觉。
    public func insertCausalStarter(_ connector: String) {
        let trimmed = blankDraftText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            blankDraftText = connector
        } else if blankDraftText.hasSuffix("\n") || blankDraftText.hasSuffix("。") {
            blankDraftText += connector
        } else {
            blankDraftText += "\n" + connector
        }
        workspace.container.haptics.triggerSoftSelection()
    }

    /// 调用三眼照妖镜引擎对当前白纸回忆文本执行实时语言学、术语与因果闭环诊断。
    ///
    /// 【业务意图】：真实验证学习者是否脱离教材还能用平易日语讲清“为什么”，并动态刷新 FSRS 间隔预览。
    /// 【边界条件】：文本为空白时依然安全调用引擎得出 `.l0Unstarted` 报告并给出清晰起步建议。
    /// 【副作用说明】：更新 `blankDiagnosticReport`、刷新 FSRS 间隔预览并按掌握度触发不同触觉反馈。
    public func runBlankSheetTripleFilter(triggerHaptics: Bool = true) {
        guard let concept = activeConcept else { return }
        let report = workspace.container.tripleFilter.evaluate(
            concept: concept,
            draftText: blankDraftText,
            audience: targetAudience
        )
        blankDiagnosticReport = report
        refreshRatingPreviews()

        if triggerHaptics {
            if report.recommendedMastery >= .l2CausalClosure && report.gaps.isEmpty {
                workspace.container.haptics.triggerStageAdvance()
            } else {
                workspace.container.haptics.triggerGapAlert()
            }
        }
    }

    /// 在白纸回忆稿中一键把专业术语替换为平易日语词汇，并自动重新执行三眼检查。
    ///
    /// 【业务意图】：形成“写出黑话 → 发现警告 → 一键平易化改写 → 分数立即提升”的闭环体验。
    /// 【边界条件】：仅替换非空匹配术语；替换后立即重跑 `runBlankSheetTripleFilter`。
    /// 【副作用说明】：修改 `blankDraftText` 并触发节点吸附触觉。
    public func applyBlankDraftJargonReplacement(_ suggestion: JargonRewriteSuggestion, with replacement: String) {
        guard !suggestion.term.isEmpty else { return }
        let updated = blankDraftText.replacingOccurrences(of: suggestion.term, with: replacement)
        guard updated != blankDraftText else { return }
        blankDraftText = updated
        workspace.container.haptics.triggerNodeSnap()
        runBlankSheetTripleFilter(triggerHaptics: false)
    }

    /// 若本次白纸重述质量更佳，将其保存为概念的新修订草稿版本。
    ///
    /// 【业务意图】：不浪费学习者在复盘竞技场写出的精彩通俗讲解，直接沉淀入个人书斋笔记。
    /// 【边界条件】：文本过短（< 12 字符）时拒绝覆盖并给出温柔日语提示。
    /// 【副作用说明】：调用 `workspace.updateActiveDraft` 写入 SwiftData 并标记 `didSyncBlankDraftToLibrary`。
    public func saveBlankDraftAsRevision() {
        let count = blankDraftText.trimmingCharacters(in: .whitespacesAndNewlines).count
        guard count >= 12 else {
            workspace.showToast("12文字以上入力すると執筆工房の履歴に保存できます")
            return
        }
        workspace.updateActiveDraft(
            markdownText: blankDraftText,
            audience: targetAudience,
            recordRevision: true
        )
        didSyncBlankDraftToLibrary = true
        workspace.showToast("白紙テストの表現を執筆工房の新バージョンとして保存しました")
    }

    // MARK: - 模式 2：欠損図解の補完 业务逻辑

    /// 为当前选中概念所属图谱重新生成一份挖空因果挑战。
    ///
    /// 【业务意图】：调用 `BrokenGraphChallengeGenerator` 遮蔽关键枢纽节点与因果有向边，生成带干扰项的图谱挑战。
    /// 【边界条件】：若所属专题无图谱则回退构造包含当前概念检查点的最小图谱，绝不空屏。
    /// 【副作用说明】：重置槽位选择、用户追加边、揭示提示级与批改结果。
    public func regenerateBrokenGraphChallenge(advanceSeed: Bool) {
        guard let concept = activeConcept else {
            activeGraphChallenge = nil
            return
        }
        if advanceSeed {
            challengeSeed = challengeSeed &+ 7919
        }

        let sourceGraph = resolveGraph(for: concept)
        let externalDistractors = workspace.concepts.filter { $0.id != concept.id }
        let challenge = workspace.container.brokenGraphChallengeGenerator.generateChallenge(
            from: sourceGraph,
            discipline: concept.discipline,
            difficulty: challengeDifficulty,
            focusConceptId: concept.id,
            externalDistractorConcepts: externalDistractors,
            seed: challengeSeed
        )

        activeGraphChallenge = challenge
        selectedSlotPlaceholderId = challenge.missingNodeSlots.first?.placeholderNodeId
        slotSelections = [:]
        reconstructedEdges = []
        pendingEdgeSourceNodeId = nil
        revealedHintCountBySlot = [:]
        graphVerificationResult = nil
    }

    private func resolveGraph(for concept: ConceptUnit) -> ConceptGraph {
        if let active = workspace.activeGraph, active.deckId == concept.deckId, active.nodes.count >= 2 {
            graphCacheByDeckId[concept.deckId] = active
            return active
        }
        if let cached = graphCacheByDeckId[concept.deckId], cached.nodes.count >= 2 {
            return cached
        }
        if let fetched = try? workspace.container.repository.fetchGraph(for: concept.deckId), fetched.nodes.count >= 2 {
            graphCacheByDeckId[concept.deckId] = fetched
            return fetched
        }
        if let anyGraph = workspace.activeGraph, anyGraph.nodes.count >= 2 {
            return anyGraph
        }
        // 为自建单概念专题构造由“前提→本概念→帰結”组成的安全最小图谱
        let n1 = GraphNode(title: "基本前提・動機", subtitle: concept.discipline.shortJapaneseTitle, positionX: 160, positionY: 220)
        let n2 = GraphNode(conceptId: concept.id, title: concept.title, subtitle: concept.coreThesis, positionX: 460, positionY: 220)
        let n3 = GraphNode(title: "適用結果・効果", subtitle: "因果の到達点", positionX: 760, positionY: 220)
        let e1 = GraphEdge(sourceNodeId: n1.id, targetNodeId: n2.id, relationType: .prerequisite, annotation: "土台となる前提")
        let e2 = GraphEdge(sourceNodeId: n2.id, targetNodeId: n3.id, relationType: .causal, annotation: "仕組みが導く帰結")
        return ConceptGraph(deckId: concept.deckId, title: concept.title, nodes: [n1, n2, n3], edges: [e1, e2])
    }

    /// 选中迷你图谱中的某一个空栏占位节点。
    public func selectSlot(_ placeholderId: UUID) {
        selectedSlotPlaceholderId = placeholderId
        workspace.container.haptics.triggerSoftSelection()
    }

    /// 将候选概念卡填入当前激活的空栏（或指定的空栏）；若该候选项此前已填在别处，先自动从原处腾空。
    public func assignCandidate(_ candidate: ChallengeCandidateOption, to slotId: UUID? = nil) {
        guard let challenge = activeGraphChallenge else { return }
        let targetSlotId: UUID?
        if let slotId {
            targetSlotId = slotId
        } else if let selectedSlotPlaceholderId {
            targetSlotId = selectedSlotPlaceholderId
        } else {
            targetSlotId = challenge.missingNodeSlots.first(where: { slotSelections[$0.placeholderNodeId] == nil })?.placeholderNodeId
        }
        guard let resolvedSlotId = targetSlotId else { return }

        // 若同一候选项之前填在别的槽位，先移除旧绑定避免重复占位
        for (existingSlot, chosenCandidate) in slotSelections where chosenCandidate == candidate.id {
            slotSelections.removeValue(forKey: existingSlot)
        }
        slotSelections[resolvedSlotId] = candidate.id
        graphVerificationResult = nil
        workspace.container.haptics.triggerNodeSnap()

        // 自动焦点跳到下一个尚未填充的空栏
        if let nextEmpty = challenge.missingNodeSlots.first(where: { slotSelections[$0.placeholderNodeId] == nil }) {
            selectedSlotPlaceholderId = nextEmpty.placeholderNodeId
        }
    }

    /// 清除指定空栏里已填的候选项。
    public func clearSlot(_ placeholderId: UUID) {
        slotSelections.removeValue(forKey: placeholderId)
        selectedSlotPlaceholderId = placeholderId
        graphVerificationResult = nil
        workspace.container.haptics.triggerSoftSelection()
    }

    /// 在迷你因果图上点击节点时的统一交互分发（点空栏选中、在连线模式下建立有向因果箭头）。
    public func handleGraphNodeTap(_ node: GraphNode) {
        guard let challenge = activeGraphChallenge else { return }
        let isSlot = challenge.missingNodeSlots.contains(where: { $0.placeholderNodeId == node.id })

        if isEdgeDrawingMode {
            if let sourceId = pendingEdgeSourceNodeId {
                if sourceId == node.id {
                    pendingEdgeSourceNodeId = nil
                } else {
                    addReconstructedEdge(from: sourceId, to: node.id, relation: pendingEdgeRelationType)
                    pendingEdgeSourceNodeId = nil
                }
            } else {
                pendingEdgeSourceNodeId = node.id
                workspace.container.haptics.triggerSoftSelection()
            }
            return
        }

        if isSlot {
            selectedSlotPlaceholderId = node.id
            workspace.container.haptics.triggerSoftSelection()
        } else if let missingEdgeNeed = challenge.missingEdgeSlots.first(where: {
            $0.maskedSourceNodeId == node.id || $0.maskedTargetNodeId == node.id
        }) {
            // 若未开连线模式，智能提示可开启连线或自动起手连接缺失边
            _ = missingEdgeNeed
            pendingEdgeSourceNodeId = node.id
            isEdgeDrawingMode = true
            workspace.container.haptics.triggerSoftSelection()
        }
    }

    /// 追加一条用户重建的有向边（相同起点-终点-关系去重）。
    public func addReconstructedEdge(from sourceId: UUID, to targetId: UUID, relation: EdgeRelationType) {
        guard sourceId != targetId else { return }
        let alreadyExists = reconstructedEdges.contains {
            $0.sourceNodeId == sourceId && $0.targetNodeId == targetId && $0.relationType == relation
        }
        guard !alreadyExists else { return }
        let edge = GraphEdge(
            sourceNodeId: sourceId,
            targetNodeId: targetId,
            relationType: relation,
            annotation: "補完接続"
        )
        reconstructedEdges.append(edge)
        graphVerificationResult = nil
        workspace.container.haptics.triggerNodeSnap()
    }

    /// 反转某条用户重连边的因果方向（A → B 变为 B → A）。
    public func flipReconstructedEdge(_ edgeId: UUID) {
        guard let idx = reconstructedEdges.firstIndex(where: { $0.id == edgeId }) else { return }
        let old = reconstructedEdges[idx]
        reconstructedEdges[idx] = GraphEdge(
            id: old.id,
            sourceNodeId: old.targetNodeId,
            targetNodeId: old.sourceNodeId,
            relationType: old.relationType,
            annotation: old.annotation,
            strength: old.strength
        )
        graphVerificationResult = nil
        workspace.container.haptics.triggerSoftSelection()
    }

    /// 删除指定用户补全的有向边。
    public func removeReconstructedEdge(_ edgeId: UUID) {
        reconstructedEdges.removeAll { $0.id == edgeId }
        graphVerificationResult = nil
        workspace.container.haptics.triggerSoftSelection()
    }

    /// 揭示指定空栏的下一级渐进提示（最多 T1 -> T3）。
    public func revealNextHint(for slot: MissingNodeSlot) {
        let current = revealedHintCountBySlot[slot.placeholderNodeId] ?? 0
        let maxHints = slot.progressiveHints.count
        guard current < maxHints else { return }
        revealedHintCountBySlot[slot.placeholderNodeId] = current + 1
        workspace.container.haptics.triggerSoftSelection()
    }

    /// 调用 `BrokenGraphChallengeGenerator.verifySubmission` 实时判定因果方向与子图同构率。
    ///
    /// 【业务意图】：即刻反馈空栏命中、因果箭头反转、关系标签相違或等价对称同构满分。
    /// 【边界条件】：即便尚未填满全部空栏或边也能安全批改得分并指向具体欠缺点。
    /// 【副作用说明】：写入 `graphVerificationResult`，并依据通过率触发奖励或警告触觉。
    public func verifyBrokenGraphChallenge() {
        guard let challenge = activeGraphChallenge else { return }
        let elapsed = max(5, Int(Date().timeIntervalSince(practiceStartedAt).rounded()))
        let submission = ChallengeUserSubmission(
            nodeSlotSelections: slotSelections,
            reconstructedEdges: reconstructedEdges,
            elapsedSeconds: elapsed
        )
        let result = workspace.container.brokenGraphChallengeGenerator.verifySubmission(submission, against: challenge)
        graphVerificationResult = result

        if result.accuracyScore >= 0.85 || result.isTopologicallyIsomorphic {
            workspace.container.haptics.triggerStageAdvance()
        } else {
            workspace.container.haptics.triggerGapAlert()
        }
    }

    /// 返回题面图谱节点当前应当显示给用户的标题（已选候选替换空栏占位标题）。
    public func displayedTitle(for node: GraphNode) -> String {
        guard let challenge = activeGraphChallenge else { return node.title }
        if let chosenId = slotSelections[node.id],
           let opt = challenge.candidateOptions.first(where: { $0.id == chosenId }) {
            return opt.title
        }
        return node.title
    }

    /// 判断图谱节点是否属于挖空槽位。
    public func slotForNode(_ nodeId: UUID) -> MissingNodeSlot? {
        activeGraphChallenge?.missingNodeSlots.first(where: { $0.placeholderNodeId == nodeId })
    }

    // MARK: - 模式 3：境界・反例テスト 业务逻辑

    /// 向边界假说输入框快速插入结构化引导句首。
    public func insertBoundaryStarter(_ phrase: String) {
        let trimmed = boundaryHypothesisDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            boundaryHypothesisDraft = phrase
        } else {
            boundaryHypothesisDraft += "\n" + phrase
        }
        workspace.container.haptics.triggerSoftSelection()
    }

    /// 检验用户书写的边界反例假说，并自动揭晓原典边界解析进行对照。
    ///
    /// 【业务意图】：防止还没思考就直接偷看答案；先诊断因果边界词与核心反例词覆盖率，再展示原典答案对照。
    /// 【边界条件】：即使输入框为空也能安全判低分并揭晓原典边界引导重学。
    /// 【副作用说明】：更新 `boundaryVerification` 与 `isBoundaryTruthRevealed`。
    public func evaluateAndRevealBoundaryChallenge() {
        guard let concept = activeConcept else { return }
        let result = boundaryVerifier.evaluateHypothesis(boundaryHypothesisDraft, for: concept)
        boundaryVerification = result
        isBoundaryTruthRevealed = true

        if result.score >= 72.0 {
            workspace.container.haptics.triggerStageAdvance()
        } else {
            workspace.container.haptics.triggerGapAlert()
        }
    }

    /// 切换边界条件自我核对条目勾选态。
    public func toggleBoundaryCriterion(index: Int) {
        if checkedBoundaryCriteria.contains(index) {
            checkedBoundaryCriteria.remove(index)
        } else {
            checkedBoundaryCriteria.insert(index)
        }
        workspace.container.haptics.triggerSoftSelection()
    }

    // MARK: - FSRS-5 间隔预览与正式评分提交

    /// 调用 `container.fsrsEngine.previewAllRatings` 实时刷新四个档位的下次复盘间隔与预测稳定度。
    ///
    /// 【业务意图】：在按下 FSRS 评分前透明呈现「詰まった」「あいまい」「説明できた」「完璧」各档位对应的具体日数/小时跨度。
    /// 【边界条件】：无活跃卡片时清零预览数组。
    /// 【副作用说明】：只读模拟推演，不修改数据库。
    public func refreshRatingPreviews() {
        guard let card = activeCard else {
            ratingPreviews = []
            return
        }
        ratingPreviews = workspace.container.fsrsEngine.previewAllRatings(
            card: card,
            mastery: effectiveMasteryForScheduling,
            practiceMode: selectedMode,
            at: Date()
        )
    }

    /// 预演并展示某一个评分按钮背后的完整 FSRS-5 + 费曼调制数学分解报告。
    public func inspectFormulaBreakdown(for rating: ReviewRating) {
        guard let card = activeCard else { return }
        inspectedBreakdown = workspace.container.fsrsEngine.scheduleWithBreakdown(
            card: card,
            rating: rating,
            mastery: effectiveMasteryForScheduling,
            practiceMode: selectedMode,
            at: Date()
        )
        showFSRSFormulaDetail = true
        workspace.container.haptics.triggerSoftSelection()
    }

    /// 提交 FSRS-5 复盘评级至核心工作区，记录日志、触发奖励触觉并自动切换下一张到期概念。
    ///
    /// 【业务意图】：完成一次真实以“能否讲透/能否补图/能否辨别反例”为核心的理解度复习闭环。
    /// 【边界条件】：若用户在白纸模式尚未运行三眼检查但已写入充分解释，先自动补充一次实时诊断更新概念状态。
    /// 【副作用说明】：写入 SwiftData `ReviewCard` / `ReviewLog`，广播领域事件，更新 `SharedWidgetStore`，刷新队列并推进焦点。
    public func submitRating(_ rating: ReviewRating) {
        guard let concept = activeConcept, let card = activeCard else { return }
        let elapsed = max(8, Int(Date().timeIntervalSince(practiceStartedAt).rounded()))

        // 计算一次详细演算报告用于提交后的即时反馈横幅展示
        let breakdown = workspace.container.fsrsEngine.scheduleWithBreakdown(
            card: card,
            rating: rating,
            mastery: effectiveMasteryForScheduling,
            practiceMode: selectedMode,
            at: Date()
        )

        workspace.submitReview(
            concept: concept,
            card: card,
            rating: rating,
            mode: selectedMode,
            durationSeconds: elapsed
        )

        lastSubmissionBreakdown = breakdown
        lastSubmittedConceptTitle = concept.title
        sessionCompletedConceptIds.insert(concept.id)
        sessionReviewedCount += 1

        if rating == .easy && effectiveMasteryForScheduling >= .l2CausalClosure {
            workspace.container.haptics.triggerMasterySeal()
        }

        rebuildDueQueue(preserveSelection: false)
        // 若下一张依然选中了刚才那张（例如全库只有这 1 张或点了 Again 15分钟重练），尝试切到下一张未完成卡片
        if selectedConceptId == concept.id,
           let nextCandidate = prioritizedQueue.first(where: { !sessionCompletedConceptIds.contains($0.card.conceptId) }) {
            selectConceptForReview(conceptId: nextCandidate.card.conceptId, applyPreferredMode: true)
        } else {
            prepareCurrentModeWorkspace()
            refreshRatingPreviews()
        }
    }

    // MARK: - 跨模块导航快捷指令

    /// 携带当前概念直接跳转「執筆工房」进行比喻或草稿重构。
    public func jumpToStudio(for concept: ConceptUnit) {
        workspace.selectConcept(concept)
        router.navigate(to: .studio, conceptId: concept.id)
        workspace.container.haptics.triggerSoftSelection()
    }

    /// 携带当前概念直接跳转「図解盤」查看完整 2D 概念网络。
    public func jumpToGraph(for concept: ConceptUnit) {
        workspace.selectConcept(concept)
        router.navigate(to: .graph, conceptId: concept.id)
        workspace.container.haptics.triggerSoftSelection()
    }
}
