import Foundation
import SwiftUI

/// 【职责说明】：全应用共享工作区门面状态容器（ViewModel），统一编排书斋、费曼工作室、图解盘、口述与 FSRS 复盘操作。
/// 【设计模式】：外观模式 (Facade) + 观察者订阅 + 命令调度。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)，令各 Feature 视图无需跨层直连多个引擎或数据库。
@Observable
@MainActor
public final class KataruWorkspaceViewModel {
    public let container: KataruAppContainer

    public var decks: [StudyDeck] = []
    public var concepts: [ConceptUnit] = []
    public var activeDeckId: UUID?
    public var activeConceptId: UUID?
    public var activeGraph: ConceptGraph?
    public var activeReport: GapDiagnosticReport?
    public var activeWorkflowSnapshot: FeynmanWorkflowSnapshot?
    public var activeTopologyReport: DetailedGraphTopologyReport?
    public var activeHeatmapReport: BlindSpotHeatmapReport?
    public var socraticTurns: [SocraticDialogueTurn] = []
    public var currentPrompt: SocraticPrompt?
    public var currentScaffoldingTier: ScaffoldingTier = .t0Initial
    public var reviewCards: [ReviewCard] = []
    public var reviewLogs: [ReviewLog] = []
    public var disciplineSummaries: [DisciplineProgressSummary] = []
    public var searchResults: [SearchMatchResult] = []
    public var profile: LearnerProfile = LearnerProfile()
    public var selectedTagPath: String?
    public var selectedDisciplineFilter: StudyDiscipline?
    public var searchQuery: String = ""
    public var toastMessage: String?
    public var isLoaded: Bool = false

    private var eventSubscriptionToken: UUID?

    public init(container: KataruAppContainer) {
        self.container = container
        self.eventSubscriptionToken = container.eventBus.subscribe { [weak self] event in
            guard let self else { return }
            if case .reviewSubmitted = event {
                self.refreshAnalyticsAndQueues()
            }
        }
    }

    // MARK: - 派生只读计算属性

    /// 当前正在研究或编辑的活跃概念单元。
    public var activeConcept: ConceptUnit? {
        if let activeConceptId, let found = concepts.first(where: { $0.id == activeConceptId }) {
            return found
        }
        return concepts.first
    }

    /// 当前所属专题卡组。
    public var activeDeck: StudyDeck? {
        if let activeDeckId, let found = decks.first(where: { $0.id == activeDeckId }) {
            return found
        }
        if let conceptDeckId = activeConcept?.deckId, let found = decks.first(where: { $0.id == conceptDeckId }) {
            return found
        }
        return decks.first
    }

    /// 按学科、嵌套标签与全文关键词筛选后的概念列表。
    public var filteredConcepts: [ConceptUnit] {
        if !searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let ids = Set(searchResults.map(\.conceptId))
            let matched = concepts.filter { ids.contains($0.id) }
            if !matched.isEmpty {
                return applyTagAndDisciplineFilter(to: matched)
            }
        }
        return applyTagAndDisciplineFilter(to: concepts)
    }

    /// 当前今日到期需要复盘的概念-卡片对（按紧迫度排序）。
    public var dueReviewPairs: [(concept: ConceptUnit, card: ReviewCard)] {
        let now = Date()
        let dueCards = reviewCards.filter { $0.dueDate <= now }
        let cardByConcept = Dictionary(uniqueKeysWithValues: dueCards.map { ($0.conceptId, $0) })
        let items = concepts.compactMap { concept -> (ConceptUnit, ReviewCard)? in
            guard let card = cardByConcept[concept.id] else { return nil }
            return (concept, card)
        }
        if !items.isEmpty {
            return items.sorted { $0.1.dueDate < $1.1.dueDate }
        }
        return concepts.prefix(4).compactMap { concept in
            guard let card = reviewCards.first(where: { $0.conceptId == concept.id }) else { return nil }
            return (concept, card)
        }
    }

    /// 已达 L3 自由自在掌握度印章的概念数。
    public var masteredL3Count: Int {
        concepts.filter { $0.masteryLevel == .l3TransferMastery }.count
    }

    /// 当前已收集到的嵌套标签层次树根节点。
    public var tagTreeNodes: [TagTreeNode] {
        TagHierarchyTreeBuilder.buildTree(from: concepts)
    }

    // MARK: - 生命周期加载与启动引导

    /// 初始化仓库种子数据并全量载入书斋、图谱与统计状态。
    ///
    /// 【业务意图】：保障应用冷启动及 Gauntlet 参数直达切换时立即可呈现完整饱满的日语知识网络。
    /// 【边界条件】：幂等保护，重复调用仅重新同步最新状态不重复灌入种子。
    /// 【副作用说明】：首次启动写入 SwiftData 种子并更新 `SharedWidgetStore`。
    public func loadInitialWorkspace(
        directive: LaunchDirective = .parseFromProcessArguments(),
        themeManager: ThemeManager
    ) {
        do {
            try container.repository.bootstrapSeedDataIfNeeded()
            decks = try container.repository.fetchDecks()
            concepts = try container.repository.fetchConcepts(in: nil)
            reviewCards = try container.repository.fetchReviewCards()
            reviewLogs = try container.repository.fetchReviewLogs(limit: 240)
            profile = try container.repository.fetchProfile()
            disciplineSummaries = try container.concreteRepository.computeDisciplineSummaries()

            if let forcedTheme = directive.forcedTheme {
                profile.themeFlavor = forcedTheme
            }
            if let forcedAppearance = directive.forcedAppearance {
                profile.appearancePreference = forcedAppearance
            }
            syncThemeManager(themeManager)

            if let targetIdx = directive.targetConceptIndex,
               concepts.indices.contains(targetIdx) {
                selectConcept(concepts[targetIdx])
            } else if let defaultHighlight = concepts.first(where: { $0.masteryLevel == .l1JargonEcho }) ?? concepts.first {
                selectConcept(defaultHighlight)
            }

            try container.concreteRepository.syncWidgetSnapshot()
            isLoaded = true
        } catch {
            showToast(error.localizedDescription)
        }
    }

    /// 选中一个概念单元并同步加载其所属图谱、最新三眼诊断与初始苏格拉底追问。
    public func selectConcept(_ concept: ConceptUnit) {
        activeConceptId = concept.id
        activeDeckId = concept.deckId
        loadGraph(for: concept.deckId)

        let report = container.tripleFilter.evaluate(
            concept: concept,
            draftText: concept.markdownDraft,
            audience: concept.targetAudience
        )
        activeReport = report
        activeWorkflowSnapshot = container.stateMachine.snapshot(
            for: concept,
            latestReport: report,
            dialogueTurns: socraticTurns
        )
        currentScaffoldingTier = .t0Initial
        currentPrompt = container.socraticCoach.nextPrompt(
            for: concept,
            report: report,
            tier: .t0Initial
        )
        socraticTurns = []
        Task {
            await container.concreteSpeechService.registerConceptContext(concept)
        }
    }

    /// 选中一个专题卡组并聚焦其第一个概念和图谱。
    public func selectDeck(_ deck: StudyDeck) {
        activeDeckId = deck.id
        selectedDisciplineFilter = deck.discipline
        if let firstConcept = concepts.first(where: { $0.deckId == deck.id }) {
            selectConcept(firstConcept)
        } else {
            loadGraph(for: deck.id)
        }
    }

    // MARK: - 费曼写作、三眼照妖镜与苏格拉底对话

    /// 保存费曼草稿、运行实时三眼诊断并可选保存一条修订历史。
    ///
    /// 【业务意图】：将学习者的每次改写实时映射为术语清晰度、因果闭环与 L0-L3 等级变化。
    /// 【边界条件】：若文本为空仍安全运行诊断但不污染历史版本列表。
    /// 【副作用说明】：更新数据库概念记录与图谱节点盲点热力徽章。
    public func updateActiveDraft(
        markdownText: String,
        audience: AudienceLevel? = nil,
        boundaryText: String? = nil,
        recordRevision: Bool = false
    ) {
        guard var concept = activeConcept else { return }
        concept.markdownDraft = markdownText
        if let audience {
            concept.targetAudience = audience
        }
        if let boundaryText {
            concept.boundaryCounterexample = boundaryText
        }

        let report = container.tripleFilter.evaluate(
            concept: concept,
            draftText: concept.markdownDraft,
            audience: concept.targetAudience
        )
        activeReport = report

        let previousMastery = concept.masteryLevel
        concept.lastReport = report
        if report.recommendedMastery != concept.masteryLevel {
            concept.masteryLevel = report.recommendedMastery
            if concept.masteryLevel > previousMastery {
                container.haptics.triggerStageAdvance()
                container.eventBus.publish(.masteryPromoted(
                    conceptId: concept.id,
                    from: previousMastery,
                    to: concept.masteryLevel
                ))
            }
        }
        concept.checkpoints = concept.checkpoints.map { cp in
            var copy = cp
            copy.isSatisfied = report.satisfiedCheckpointIds.contains(cp.id)
            return copy
        }
        if recordRevision && !markdownText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let nextVersion = (concept.revisions.map(\.versionNumber).max() ?? 0) + 1
            let revision = DraftRevision(
                versionNumber: nextVersion,
                content: markdownText,
                audience: concept.targetAudience,
                jargonCount: report.jargonSuggestions.count,
                readabilityScore: report.overallFeynmanScore
            )
            concept.revisions.append(revision)
        }
        concept.updatedAt = Date()

        persistUpdatedConcept(concept)
        syncGraphNodeWithConcept(concept, report: report)
        activeWorkflowSnapshot = container.stateMachine.snapshot(
            for: concept,
            latestReport: report,
            dialogueTurns: socraticTurns
        )
        currentPrompt = container.socraticCoach.nextPrompt(
            for: concept,
            report: report,
            tier: currentScaffoldingTier
        )
        container.eventBus.publish(.diagnosticCompleted(
            conceptId: concept.id,
            mastery: concept.masteryLevel,
            score: report.overallFeynmanScore
        ))
    }

    /// 一键将检测到的专业术语替换为平易日语词汇（Undoable 支持或直接落盘）。
    public func applyJargonReplacement(_ suggestion: JargonRewriteSuggestion, with replacement: String) {
        guard let concept = activeConcept else { return }
        let beforeText = concept.markdownDraft
        guard !suggestion.term.isEmpty else { return }
        let updated = beforeText.replacingOccurrences(of: suggestion.term, with: replacement)
        guard updated != beforeText else { return }

        let cmd = SnapshotMutationCommand(
            title: "用語の言い換え（\(suggestion.term)）",
            before: beforeText,
            after: updated
        ) { [weak self] text in
            self?.updateActiveDraft(markdownText: text, recordRevision: false)
        }
        container.commandStack.perform(cmd)
        container.haptics.triggerNodeSnap()
        showToast("「\(suggestion.term)」を「\(replacement)」へ言い換えました")
    }

    /// 推进费曼五阶段状态机至推荐下一阶段。
    public func advanceActiveStage(to target: FeynmanStage) {
        guard var concept = activeConcept else { return }
        let outcome = container.stateMachine.transition(
            concept: concept,
            to: target,
            latestReport: activeReport,
            dialogueTurns: socraticTurns
        )
        concept.currentStage = outcome.newStage
        concept.updatedAt = Date()
        persistUpdatedConcept(concept)
        activeWorkflowSnapshot = container.stateMachine.snapshot(
            for: concept,
            latestReport: activeReport,
            dialogueTurns: socraticTurns
        )
        if outcome.didTransition {
            container.haptics.triggerStageAdvance()
        } else {
            container.haptics.triggerGapAlert()
        }
        showToast(outcome.feedbackMessage)
    }

    /// 提交苏格拉底对话回答，若输入为空或求助词立即触发即时释惑协议。
    public func submitSocraticAnswer(_ answer: String) {
        guard var concept = activeConcept, let prompt = currentPrompt else { return }
        let outcome = container.socraticCoach.evaluateDialogueResponse(
            answer,
            prompt: prompt,
            discipline: concept.discipline
        )
        let turn = SocraticDialogueTurn(
            prompt: prompt,
            userResponse: answer,
            didRequestInstantReveal: outcome.didTriggerInstantReveal,
            coachEvaluation: outcome.feedbackText,
            resolvedMasteryDelta: outcome.masteryBoost
        )
        socraticTurns.append(turn)
        currentScaffoldingTier = outcome.nextRecommendedTier

        if outcome.passed && concept.masteryLevel < .l2CausalClosure {
            concept.masteryLevel = .l2CausalClosure
            persistUpdatedConcept(concept)
            container.haptics.triggerStageAdvance()
        }
        if let report = activeReport {
            currentPrompt = container.socraticCoach.nextPrompt(
                for: concept,
                report: report,
                tier: currentScaffoldingTier
            )
            activeWorkflowSnapshot = container.stateMachine.snapshot(
                for: concept,
                latestReport: report,
                dialogueTurns: socraticTurns
            )
        }
    }

    /// 切换脚手架阶梯等级（T0 ~ T3）或请求即时完整解答。
    public func requestInstantSocraticReveal() {
        submitSocraticAnswer("わからないので、仕組みと答えを教えてください。")
    }

    /// 向当前概念追加一条经评价的比喻卡片。
    public func addAnalogyCard(sourceThing: String, mapping: String, breakingBoundary: String) {
        guard var concept = activeConcept else { return }
        let rawCard = AnalogyCard(
            sourceDomainThing: sourceThing,
            mappingExplanation: mapping,
            breakingBoundary: breakingBoundary
        )
        let eval = container.analogyEvaluator.evaluate(card: rawCard, for: concept)
        concept.analogies.insert(eval.evaluatedCard, at: 0)
        concept.updatedAt = Date()
        persistUpdatedConcept(concept)
        container.haptics.triggerNodeSnap()
        showToast("比喩カードを記録しました（共鳴度 \(Int((eval.resonanceScore * 100).rounded()))%）")
    }

    /// 从文献读者添加新的原典抜粋并联动刷新当前概念。
    public func appendSourceExcerpt(_ excerpt: SourceExcerpt) {
        guard var concept = activeConcept else { return }
        concept.excerpts.append(excerpt)
        concept.updatedAt = Date()
        persistUpdatedConcept(concept)
        container.haptics.triggerNodeSnap()
        showToast("原典ハイライトを概念カードへ抜粋しました")
    }

    /// 保存新的口述训练记录，若表现优秀自动授予 L3 掌握印章。
    public func recordOralSession(_ session: OralSession) {
        guard var concept = activeConcept else { return }
        concept.oralSessions.insert(session, at: 0)
        if S5OralRetentionState.isEligibleForL3OralSeal(concept: concept, latestReport: activeReport) {
            let old = concept.masteryLevel
            concept.masteryLevel = .l3TransferMastery
            concept.currentStage = .s5OralRetention
            container.haptics.triggerMasterySeal()
            container.eventBus.publish(.masteryPromoted(conceptId: concept.id, from: old, to: .l3TransferMastery))
            showToast("L3 自由自在の達人印を獲得しました！")
        } else {
            container.haptics.triggerStageAdvance()
            showToast("口述講義を保存しました（流暢度 \(Int((session.fluencyScore * 100).rounded()))点）")
        }
        concept.updatedAt = Date()
        persistUpdatedConcept(concept)
        syncGraphNodeWithConcept(concept, report: activeReport)
        container.eventBus.publish(.oralSessionRecorded(conceptId: concept.id, durationSeconds: session.durationSeconds))
    }

    // MARK: - 概念新建与检索

    /// 新建一张概念卡并自动将其作为新节点插入当前专题图谱。
    public func createNewConcept(
        title: String,
        rubyTitle: String,
        discipline: StudyDiscipline,
        coreThesis: String,
        excerptText: String
    ) {
        guard let targetDeck = decks.first(where: { $0.discipline == discipline }) ?? decks.first else { return }
        let newId = UUID()
        let excerpt = SourceExcerpt(
            documentTitle: "\(targetDeck.title)・自主メモ",
            chapterLabel: "自作抜粋",
            pageNumber: 1,
            highlightedText: excerptText.isEmpty ? coreThesis : excerptText
        )
        let concept = ConceptUnit(
            id: newId,
            deckId: targetDeck.id,
            title: title,
            rubyTitle: rubyTitle.isEmpty ? title : rubyTitle,
            discipline: discipline,
            tags: [discipline.rootTagPath, "#自作概念"],
            currentStage: .s2NaiveDraft,
            masteryLevel: .l0Unstarted,
            targetAudience: profile.preferredAudience,
            coreThesis: coreThesis,
            markdownDraft: "# \(title)\n\n\(coreThesis)\n",
            excerpts: excerptText.isEmpty && coreThesis.isEmpty ? [] : [excerpt],
            checkpoints: [
                CausalCheckpoint(
                    title: "中心メカニズムの説明",
                    causalQuestion: "\(title)はなぜその仕組みで問題を解決するのか？",
                    expectedKeywords: ["なぜなら", "仕組み", "結果"]
                )
            ]
        )
        do {
            try container.repository.createConcept(concept)
            concepts = try container.repository.fetchConcepts(in: nil)
            reviewCards = try container.repository.fetchReviewCards()
            if var graph = try container.repository.fetchGraph(for: targetDeck.id) {
                let offset = Double(graph.nodes.count % 4) * 40.0
                let node = GraphNode(
                    conceptId: concept.id,
                    title: concept.title,
                    subtitle: concept.discipline.shortJapaneseTitle,
                    positionX: 280 + offset,
                    positionY: 240 + offset,
                    masteryLevel: .l0Unstarted,
                    hasBlindSpotWarning: true,
                    gapCount: 2,
                    groupLabel: concept.discipline.shortJapaneseTitle
                )
                graph.nodes.append(node)
                try container.repository.saveGraph(graph)
            }
            selectConcept(concept)
            container.haptics.triggerNodeSnap()
            showToast("「\(title)」を新しく図解と書斎に追加しました")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    /// 执行日语 Bi-gram 全文检索并更新高亮结果列表。
    public func performSearch(_ query: String) {
        searchQuery = query
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            searchResults = []
            return
        }
        do {
            searchResults = try container.concreteRepository.searchConceptsDetailed(query: trimmed, limit: 30).map(\.match)
        } catch {
            searchResults = []
        }
    }

    // MARK: - 2D 概念图谱交互与撤销栈

    /// 加载指定卡组的图谱并刷新拓扑分析与盲点热力图。
    public func loadGraph(for deckId: UUID) {
        do {
            if let graph = try container.repository.fetchGraph(for: deckId) {
                activeGraph = graph
                recomputeGraphAnalytics(for: graph)
            }
        } catch {
            showToast(error.localizedDescription)
        }
    }

    /// 使用指定算法策略重排当前图谱（支持完整 Undo/Redo）。
    public func applyGraphLayout(_ mode: GraphLayoutMode, canvasSize: GraphCanvasSize = GraphCanvasSize(width: 980, height: 680)) {
        guard let before = activeGraph else { return }
        let laidOut = container.graphLayoutCoordinator.applyLayout(to: before, mode: mode, canvasSize: canvasSize)
        var after = laidOut
        after.layoutMode = mode
        let cmd = SnapshotMutationCommand(
            title: "図解自動整列（\(mode.japaneseTitle)）",
            before: before,
            after: after
        ) { [weak self] state in
            self?.commitGraphState(state)
        }
        container.commandStack.perform(cmd)
        container.haptics.triggerStageAdvance()
    }

    /// 更新单个节点坐标（拖拽结束时提交撤销栈）。
    public func moveGraphNode(nodeId: UUID, to newPosition: CGPoint) {
        guard let before = activeGraph else { return }
        var after = before
        guard let index = after.nodes.firstIndex(where: { $0.id == nodeId }) else { return }
        after.nodes[index].positionX = newPosition.x
        after.nodes[index].positionY = newPosition.y
        after.nodes[index].isPinnedPosition = true
        let cmd = SnapshotMutationCommand(
            title: "ノード配置変更（\(after.nodes[index].title)）",
            before: before,
            after: after
        ) { [weak self] state in
            self?.commitGraphState(state)
        }
        container.commandStack.perform(cmd)
        container.haptics.triggerNodeSnap()
    }

    /// 添加图谱有向关系边。
    public func addGraphEdge(from sourceId: UUID, to targetId: UUID, relation: EdgeRelationType, annotation: String) {
        guard sourceId != targetId, let before = activeGraph else { return }
        var after = before
        let edge = GraphEdge(
            sourceNodeId: sourceId,
            targetNodeId: targetId,
            relationType: relation,
            annotation: annotation
        )
        after.edges.append(edge)
        let cmd = SnapshotMutationCommand(
            title: "関係線の追加（\(relation.japaneseLabel)）",
            before: before,
            after: after
        ) { [weak self] state in
            self?.commitGraphState(state)
        }
        container.commandStack.perform(cmd)
        container.haptics.triggerNodeSnap()
    }

    /// 切换节点手动锁定状态或保存手绘墨迹数据。
    public func updateGraphInkData(_ data: Data?) {
        guard let before = activeGraph else { return }
        var after = before
        after.inkDrawingData = data
        commitGraphState(after)
    }

    /// 执行图谱撤销或重做。
    public func undoGraphOrEdit() {
        container.commandStack.undo()
        container.haptics.triggerSoftSelection()
    }

    public func redoGraphOrEdit() {
        container.commandStack.redo()
        container.haptics.triggerSoftSelection()
    }

    // MARK: - FSRS 复盘提交与配置更新

    /// 提交一次 FSRS-5 理解度复盘评分，记录日志并刷新调度队列。
    public func submitReview(
        concept: ConceptUnit,
        card: ReviewCard,
        rating: ReviewRating,
        mode: ReviewPracticeMode,
        durationSeconds: Int
    ) {
        let now = Date()
        let updatedCard = container.fsrsScheduler.schedule(
            card: card,
            rating: rating,
            mastery: concept.masteryLevel,
            at: now
        )
        let log = ReviewLog(
            cardId: card.id,
            conceptId: concept.id,
            rating: rating,
            mode: mode,
            masteryAtReview: concept.masteryLevel,
            reviewedAt: now,
            durationSeconds: max(5, durationSeconds),
            scheduledDaysAfter: updatedCard.scheduledDays
        )
        do {
            try container.repository.saveReviewCard(updatedCard)
            try container.repository.appendReviewLog(log)
            reviewCards = try container.repository.fetchReviewCards()
            reviewLogs = try container.repository.fetchReviewLogs(limit: 240)
            try container.concreteRepository.syncWidgetSnapshot()
            container.eventBus.publish(.reviewSubmitted(conceptId: concept.id, rating: rating))
            container.haptics.triggerStageAdvance()
            let nextText = container.fsrsEngine.formatJapaneseInterval(days: updatedCard.scheduledDays)
            showToast("次回の復習予定：\(nextText)に設定しました")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    /// 保存学习者配置并同步主题管理器。
    public func updateProfile(_ updated: LearnerProfile, themeManager: ThemeManager) {
        profile = updated
        syncThemeManager(themeManager)
        do {
            try container.repository.saveProfile(updated)
            container.eventBus.publish(.themePreferenceChanged(
                flavor: updated.themeFlavor,
                appearance: updated.appearancePreference
            ))
        } catch {
            showToast(error.localizedDescription)
        }
    }

    /// 导出当前概念学习报告文本/PDF 或全量 JSON 备份。
    public func exportBackupPayload() -> Data? {
        try? container.repository.exportBackupJSON()
    }

    /// 恢复备份数据并重载工作区。
    public func restoreBackupPayload(_ data: Data, themeManager: ThemeManager) {
        do {
            try container.repository.restoreBackupJSON(data)
            loadInitialWorkspace(themeManager: themeManager)
            showToast("バックアップからすべての書斎データを復元しました")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    /// 将工作区及本地数据库重置为初始 6 学科・24 概念学习数据集，同时清空筛选、搜索词与撤销栈。
    ///
    /// 【业务意图】：允许用户在设置中一键清理个人修改并重构初始演示与学习数据，同时保留当前的和纸主题与昼夜外观偏好。
    /// 【边界条件】：若底层重置抛出持久层异常则中止操作并展示日语错误 Toast；不重置 `hasCompletedOnboarding` 以防用户意外被踢回首次引导。
    /// 【副作用说明】：覆写 SwiftData 全表数据、清空 `selectedTagPath`/`selectedDisciplineFilter`/`searchQuery`/`searchResults`/`commandStack`、重载工作区并提示 `"初期学習データを再構成しました"`。
    public func resetWorkspaceToInitialSeed(themeManager: ThemeManager) {
        let preservedFlavor = profile.themeFlavor
        let preservedAppearance = profile.appearancePreference
        do {
            try container.concreteRepository.resetAllDataToInitialSeed()
            selectedTagPath = nil
            selectedDisciplineFilter = nil
            searchQuery = ""
            searchResults = []
            container.commandStack.clear()
            loadInitialWorkspace(themeManager: themeManager)

            let directive = LaunchDirective.parseFromProcessArguments()
            if directive.forcedTheme == nil || directive.forcedAppearance == nil {
                var alignedProfile = profile
                if directive.forcedTheme == nil {
                    alignedProfile.themeFlavor = preservedFlavor
                }
                if directive.forcedAppearance == nil {
                    alignedProfile.appearancePreference = preservedAppearance
                }
                if alignedProfile != profile {
                    updateProfile(alignedProfile, themeManager: themeManager)
                }
            }

            container.haptics.triggerStageAdvance()
            showToast("初期学習データを再構成しました")
        } catch {
            container.haptics.triggerGapAlert()
            showToast(error.localizedDescription)
        }
    }

    /// 将首次引导完成状态重置为未完成，使应用重新呈现「はじめてのガイド」。
    ///
    /// 【业务意图】：方便用户随时从设置页重新浏览 KataruNote 的费曼五阶段与三眼诊断导览，而不改动任何概念与复盘数据。
    /// 【边界条件】：通过 `updateProfile(_:themeManager:)` 持久化并广播变更。
    /// 【副作用说明】：将 `profile.hasCompletedOnboarding` 置为 `false` 并落库。
    public func requestOnboardingReplay(themeManager: ThemeManager) {
        var updated = profile
        updated.hasCompletedOnboarding = false
        updateProfile(updated, themeManager: themeManager)
        container.haptics.triggerSoftSelection()
    }

    // MARK: - 内部同步辅助方法

    public func syncThemeManager(_ themeManager: ThemeManager) {
        themeManager.flavor = profile.themeFlavor
        themeManager.appearancePreference = profile.appearancePreference
        themeManager.bodyFontSize = profile.bodyFontSize
        themeManager.lineSpacingMultiplier = profile.lineSpacingMultiplier
        themeManager.showRubyAnnotations = profile.showRubyAnnotations
    }

    public func showToast(_ message: String) {
        toastMessage = message
    }

    private func persistUpdatedConcept(_ concept: ConceptUnit) {
        do {
            try container.repository.saveConcept(concept)
            if let idx = concepts.firstIndex(where: { $0.id == concept.id }) {
                concepts[idx] = concept
            }
            disciplineSummaries = try container.concreteRepository.computeDisciplineSummaries()
            try container.concreteRepository.syncWidgetSnapshot()
            container.eventBus.publish(.conceptUpdated(conceptId: concept.id))
        } catch {
            showToast(error.localizedDescription)
        }
    }

    private func syncGraphNodeWithConcept(_ concept: ConceptUnit, report: GapDiagnosticReport?) {
        guard var graph = activeGraph, graph.deckId == concept.deckId else { return }
        if let idx = graph.nodes.firstIndex(where: { $0.conceptId == concept.id }) {
            graph.nodes[idx].masteryLevel = concept.masteryLevel
            let gapCount = report?.gaps.count ?? graph.nodes[idx].gapCount
            graph.nodes[idx].gapCount = gapCount
            graph.nodes[idx].hasBlindSpotWarning = (concept.masteryLevel <= .l1JargonEcho) || gapCount > 0
            commitGraphState(graph)
        }
    }

    private func commitGraphState(_ graph: ConceptGraph) {
        var mutable = graph
        mutable.updatedAt = Date()
        activeGraph = mutable
        recomputeGraphAnalytics(for: mutable)
        do {
            try container.repository.saveGraph(mutable)
            container.eventBus.publish(.graphModified(deckId: mutable.deckId))
        } catch {
            showToast(error.localizedDescription)
        }
    }

    private func recomputeGraphAnalytics(for graph: ConceptGraph) {
        activeTopologyReport = container.detailedTopologyAnalyzer.analyzeDetailed(graph: graph)
        activeHeatmapReport = container.blindSpotHeatmapEngine.computeHeatmap(for: graph)
    }

    private func refreshAnalyticsAndQueues() {
        disciplineSummaries = (try? container.concreteRepository.computeDisciplineSummaries()) ?? disciplineSummaries
    }

    private func applyTagAndDisciplineFilter(to source: [ConceptUnit]) -> [ConceptUnit] {
        source.filter { concept in
            let matchesDiscipline = selectedDisciplineFilter == nil || concept.discipline == selectedDisciplineFilter
            let matchesTag: Bool
            if let tag = selectedTagPath, !tag.isEmpty {
                matchesTag = concept.tags.contains { $0 == tag || $0.hasPrefix(tag + "/") }
            } else {
                matchesTag = true
            }
            return matchesDiscipline && matchesTag
        }
    }
}
