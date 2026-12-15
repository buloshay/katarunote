import Foundation
import SwiftData
#if canImport(WidgetKit)
import WidgetKit
#endif

/// 【职责说明】：基于 SwiftData 的核心持久化仓库实现，统一管理 6 大学科概念、知识图谱、FSRS 复习队列、日语全文检索引擎、Widget 共享快照与版本号校验 JSON 备份恢复。
/// 【设计模式】：仓库模式 (Repository) + 外观协调 (Facade)。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)，仅通过 `IConceptRepository` 暴露抽象读写契约。
@MainActor
public final class SwiftDataConceptRepository: IConceptRepository {
    private let modelContext: ModelContext
    private let searchIndex: JapaneseBigramSearchIndex
    private weak var eventBus: IDomainEventBus?
    private var isSearchIndexWarmed: Bool = false
    /// 检索热路径轻量概念缓存：避免每次键入查询都触发 SwiftData 全表 JSON Blob 解码。
    private var cachedConceptMap: [UUID: ConceptUnit] = [:]

    /// 使用指定的 SwiftData `ModelContext` 与可选领域事件总线初始化仓库。
    ///
    /// 【业务意图】：允许生产环境传入磁盘容器主上下文，单元测试传入纯内存隔离上下文。
    /// 【边界条件】：调用者需位于 `@MainActor` 上下文。
    /// 【副作用说明】：无立即数据库写操作。
    public init(
        modelContext: ModelContext,
        searchIndex: JapaneseBigramSearchIndex = JapaneseBigramSearchIndex(),
        eventBus: IDomainEventBus? = nil
    ) {
        self.modelContext = modelContext
        self.searchIndex = searchIndex
        self.eventBus = eventBus
    }

    /// 便捷构造器：直接从 `ModelContainer` 提取 `mainContext` 装配仓库。
    ///
    /// 【业务意图】：简化应用启动注入与单元测试构建，无需手动解包 `container.mainContext`。
    /// 【边界条件】：必须在 `@MainActor` 下创建。
    /// 【副作用说明】：无立即数据库写入操作。
    public convenience init(container: ModelContainer, eventBus: IDomainEventBus? = nil) {
        self.init(modelContext: container.mainContext, eventBus: eventBus)
    }

    // MARK: - 种子包引导与索引预热

    /// 若本地数据库尚无任何学科合集，则自动注入 6 大学科高含金量日语种子课程库与 28 天历史记录。
    ///
    /// 【业务意图】：保障应用首次打开即呈现完整、立体的费曼概念工房、知识图谱与复习分析图表。
    /// 【边界条件】：幂等保护——一旦检测到已有 `SDStudyDeck` 记录立即跳过注入，仅预热检索索引。
    /// 【副作用说明】：首次运行写入全量种子数据并同步 `SharedWidgetStore`。
    public func bootstrapSeedDataIfNeeded() throws {
        let existingDeckDescriptor = FetchDescriptor<SDStudyDeck>()
        let existingCount = try modelContext.fetchCount(existingDeckDescriptor)
        if existingCount > 0 {
            try warmSearchIndexIfNeeded()
            try syncWidgetSnapshot()
            return
        }

        let bundle = SeedCatalogAssembler.buildBundle(referenceDate: Date())
        try insertSeedBundle(bundle, profile: bundle.defaultProfile, action: "bootstrapSeedData")
        KataruLogger.storage.info("种子课程库引导注入完成：\(bundle.decks.count) 学科 / \(bundle.concepts.count) 概念 / \(bundle.reviewLogs.count) 条历史复盘日志")
    }

    /// 清空全部本地学习数据，并将库状态原子重构为初始 6 学科・24 概念・6 图谱・28 天样本种子库。
    ///
    /// 【业务意图】：支持用户在设置中主动重置体验数据集，同时保持 `hasCompletedOnboarding = true` 以避免突然退回首次引导页。
    /// 【边界条件】：先删除全部 6 张表并持久化清空提交（防止与确定性种子 UUID 发生冲突），再注入全新种子并重建缓存与倒排索引；异常时回滚上下文并透传错误。
    /// 【副作用说明】：清空并重写本地 SwiftData 6 张持久化表、更新 `cachedConceptMap` 与 `searchIndex`、刷新小组件共享快照及 `WidgetCenter.shared.reloadAllTimelines()`。
    public func resetAllDataToInitialSeed() throws {
        do {
            try clearAllTables()
            try persistContextChanges(action: "clearForSeedReset")

            let bundle = SeedCatalogAssembler.buildBundle(referenceDate: Date())
            var resetProfile = bundle.defaultProfile
            resetProfile.hasCompletedOnboarding = true

            try insertSeedBundle(bundle, profile: resetProfile, action: "resetAllDataToInitialSeed")
            KataruLogger.storage.info("初期シードデータ再構成完了：\(bundle.decks.count) 学科 / \(bundle.concepts.count) 概念 / \(bundle.reviewLogs.count) 条历史复盘日志")
        } catch {
            modelContext.rollback()
            KataruLogger.storage.error("初期シードデータ再構成失败并已回滚: \(error.localizedDescription)")
            throw error
        }
    }

    // MARK: - 学科合集读写

    /// 读取全部学习主题合集，按创建时间稳定排序。
    ///
    /// 【业务意图】：为书斋首页和学科切换器提供有序主题列表。
    /// 【边界条件】：库为空时返回空数组。
    /// 【副作用说明】：只读查询。
    public func fetchDecks() throws -> [StudyDeck] {
        var descriptor = FetchDescriptor<SDStudyDeck>(
            sortBy: [SortDescriptor(\SDStudyDeck.coverSeed, order: .forward)]
        )
        descriptor.includePendingChanges = true
        let models = try modelContext.fetch(descriptor)
        return models.map(DomainModelMappers.toDomain)
    }

    /// 新增或更新单个学科主题合集。
    ///
    /// 【业务意图】：支持学习者创建自定义专题或修改主题描述。
    /// 【边界条件】：若 ID 已存在则原地更新，否则新插记录。
    /// 【副作用说明】：写入 SwiftData。
    public func saveDeck(_ deck: StudyDeck) throws {
        let targetId = deck.id
        var descriptor = FetchDescriptor<SDStudyDeck>(
            predicate: #Predicate { $0.id == targetId }
        )
        descriptor.fetchLimit = 1

        if let existing = try modelContext.fetch(descriptor).first {
            DomainModelMappers.apply(deck, to: existing)
        } else {
            modelContext.insert(DomainModelMappers.makeModel(from: deck))
        }
        try persistContextChanges(action: "saveDeck")
    }

    // MARK: - 概念聚合根增删改查

    /// 查询全部或指定学科合集下的概念列表（置顶优先，其次按更新时间降序）。
    ///
    /// 【业务意图】：支撑书斋卡片网格、侧栏标签过滤与复习调度队列关联。
    /// 【边界条件】：`deckId == nil` 时返回全库概念。
    /// 【副作用说明】：只读查询。
    public func fetchConcepts(in deckId: UUID?) throws -> [ConceptUnit] {
        var descriptor: FetchDescriptor<SDConceptUnit>
        if let targetDeckId = deckId {
            descriptor = FetchDescriptor<SDConceptUnit>(
                predicate: #Predicate { $0.deckId == targetDeckId },
                sortBy: [SortDescriptor(\SDConceptUnit.updatedAt, order: .reverse)]
            )
        } else {
            descriptor = FetchDescriptor<SDConceptUnit>(
                sortBy: [SortDescriptor(\SDConceptUnit.updatedAt, order: .reverse)]
            )
        }
        descriptor.includePendingChanges = true
        let models = try modelContext.fetch(descriptor)
        return models
            .map(DomainModelMappers.toDomain)
            .sorted { lhs, rhs in
                if lhs.isPinned != rhs.isPinned {
                    return lhs.isPinned && !rhs.isPinned
                }
                return lhs.updatedAt > rhs.updatedAt
            }
    }

    /// 按唯一 ID 读取单个概念。
    ///
    /// 【业务意图】：供工作室编辑、三眼诊断及图谱节点点击定位使用。
    /// 【边界条件】：未命中返回 `nil`。
    /// 【副作用说明】：只读查询。
    public func fetchConcept(id: UUID) throws -> ConceptUnit? {
        let targetId = id
        var descriptor = FetchDescriptor<SDConceptUnit>(
            predicate: #Predicate { $0.id == targetId }
        )
        descriptor.fetchLimit = 1
        descriptor.includePendingChanges = true
        guard let model = try modelContext.fetch(descriptor).first else {
            return nil
        }
        return DomainModelMappers.toDomain(model)
    }

    /// 保存对已有概念的修改（若目标不存在则会抛出 `KataruError.conceptNotFound` 并在内部安全同步索引）。
    ///
    /// 【业务意图】：持久化用户在工作室修改的草稿、新増修订版本、比喻卡与诊断结果。
    /// 【边界条件】：如果不存在对应概念则抛出 `KataruError.conceptNotFound(concept.id)`。
    /// 【副作用说明】：写入 SwiftData、增量更新日语检索索引、刷新小组件并发布 `conceptUpdated` 事件。
    public func saveConcept(_ concept: ConceptUnit) throws {
        let targetId = concept.id
        var descriptor = FetchDescriptor<SDConceptUnit>(
            predicate: #Predicate { $0.id == targetId }
        )
        descriptor.fetchLimit = 1

        guard let existing = try modelContext.fetch(descriptor).first else {
            throw KataruError.conceptNotFound(concept.id)
        }

        var updated = concept
        updated.updatedAt = Date()
        DomainModelMappers.apply(updated, to: existing)
        try persistContextChanges(action: "saveConcept")

        try warmSearchIndexIfNeeded()
        cachedConceptMap[updated.id] = updated
        searchIndex.upsert(updated)
        try syncWidgetSnapshot()
        eventBus?.publish(.conceptUpdated(conceptId: updated.id))
    }

    /// 创建全新的概念单元并自动为其建立配套 FSRS 初始复习卡。
    ///
    /// 【业务意图】：保证用户在任意学科新建“白纸概念”后即可进入 S1-S5 流程及间隔复盘系统。
    /// 【边界条件】：若同 ID 已存在则转调更新路径以保持幂等性。
    /// 【副作用说明】：插入 `SDConceptUnit`、若无对应复习卡则插入 `SDReviewCard`、更新检索索引与小组件。
    public func createConcept(_ concept: ConceptUnit) throws {
        let targetId = concept.id
        var descriptor = FetchDescriptor<SDConceptUnit>(
            predicate: #Predicate { $0.id == targetId }
        )
        descriptor.fetchLimit = 1

        if let existing = try modelContext.fetch(descriptor).first {
            DomainModelMappers.apply(concept, to: existing)
        } else {
            modelContext.insert(DomainModelMappers.makeModel(from: concept))
            // 自动为新概念创建一张当日可进入主动召回的初始 FSRS 复习卡。
            var cardDesc = FetchDescriptor<SDReviewCard>(
                predicate: #Predicate { $0.conceptId == targetId }
            )
            cardDesc.fetchLimit = 1
            if try modelContext.fetch(cardDesc).isEmpty {
                let initialCard = ReviewCard(
                    conceptId: concept.id,
                    stability: 1.5,
                    difficulty: 5.0,
                    elapsedDays: 0,
                    scheduledDays: 0,
                    reps: 0,
                    lapses: 0,
                    stateRaw: 0,
                    dueDate: Date(),
                    lastReviewDate: nil,
                    preferredMode: .blankSheetRecall
                )
                modelContext.insert(DomainModelMappers.makeModel(from: initialCard))
            }
        }

        try persistContextChanges(action: "createConcept")
        try warmSearchIndexIfNeeded()
        cachedConceptMap[concept.id] = concept
        searchIndex.upsert(concept)
        try syncWidgetSnapshot()
        eventBus?.publish(.conceptUpdated(conceptId: concept.id))
    }

    /// 删除指定概念及其关联的复习卡。
    ///
    /// 【业务意图】：允许学习者清理测试卡片或拆分后的冗余条目，同时防止产生孤立卡片污染复习队列。
    /// 【边界条件】：目标不存在时不报错，安全保持幂等。
    /// 【副作用说明】：从 SwiftData 删除概念与关联复习卡、从倒排索引移除、更新小组件。
    public func deleteConcept(id: UUID) throws {
        let targetId = id
        let conceptDescriptor = FetchDescriptor<SDConceptUnit>(
            predicate: #Predicate { $0.id == targetId }
        )
        let matchingConcepts = try modelContext.fetch(conceptDescriptor)
        for model in matchingConcepts {
            modelContext.delete(model)
        }

        let cardDescriptor = FetchDescriptor<SDReviewCard>(
            predicate: #Predicate { $0.conceptId == targetId }
        )
        let matchingCards = try modelContext.fetch(cardDescriptor)
        for card in matchingCards {
            modelContext.delete(card)
        }

        try persistContextChanges(action: "deleteConcept")
        cachedConceptMap.removeValue(forKey: id)
        searchIndex.remove(conceptId: id)
        try syncWidgetSnapshot()
    }

    // MARK: - 概念图谱持久化

    /// 按学科合集 ID 获取对应的 2D 概念图谱。
    ///
    /// 【业务意图】：进入图解盘工作台时还原全部节点位置、因果标签连线及手写墨迹。
    /// 【边界条件】：目标学科尚未生成图谱时返回 `nil`。
    /// 【副作用说明】：只读查询。
    public func fetchGraph(for deckId: UUID) throws -> ConceptGraph? {
        let targetDeckId = deckId
        var descriptor = FetchDescriptor<SDConceptGraph>(
            predicate: #Predicate { $0.deckId == targetDeckId }
        )
        descriptor.fetchLimit = 1
        descriptor.includePendingChanges = true
        guard let model = try modelContext.fetch(descriptor).first else {
            return nil
        }
        return DomainModelMappers.toDomain(model)
    }

    /// 保存或更新概念图谱状态。
    ///
    /// 【业务意图】：持久化节点拖拽位置、连线修改、布局模式及 Apple Pencil 手写批注数据。
    /// 【边界条件】：优先按图谱 `id` 查找，若未命中则检查 `deckId` 匹配行避免单学科重复多图。
    /// 【副作用说明】：写入 SwiftData 并发布 `graphModified` 事件。
    public func saveGraph(_ graph: ConceptGraph) throws {
        let targetId = graph.id
        let targetDeckId = graph.deckId
        var descriptor = FetchDescriptor<SDConceptGraph>(
            predicate: #Predicate { $0.id == targetId || $0.deckId == targetDeckId }
        )
        descriptor.fetchLimit = 1

        var updated = graph
        updated.updatedAt = Date()
        if let existing = try modelContext.fetch(descriptor).first {
            DomainModelMappers.apply(updated, to: existing)
        } else {
            modelContext.insert(DomainModelMappers.makeModel(from: updated))
        }
        try persistContextChanges(action: "saveGraph")
        eventBus?.publish(.graphModified(deckId: updated.deckId))
    }

    // MARK: - FSRS 复习队列与日志

    /// 获取全库所有记忆调度卡片，按到期时间升序排列（最急迫复盘排在前面）。
    ///
    /// 【业务意图】：为复盘引擎筛选今日待复习队列及计算未来 30/90 天预测曲线。
    /// 【边界条件】：空库返回空数组。
    /// 【副作用说明】：只读查询。
    public func fetchReviewCards() throws -> [ReviewCard] {
        var descriptor = FetchDescriptor<SDReviewCard>(
            sortBy: [SortDescriptor(\SDReviewCard.dueDate, order: .forward)]
        )
        descriptor.includePendingChanges = true
        let models = try modelContext.fetch(descriptor)
        return models.map(DomainModelMappers.toDomain)
    }

    /// 保存或更新单张复习卡片状态。
    ///
    /// 【业务意图】：在 FSRS-5 计算完成新稳定度、难度和下次到期日后落库。
    /// 【边界条件】：支持按 `id` 或 `conceptId` 匹配更新，避免产生重复复习卡。
    /// 【副作用说明】：写入 SwiftData 并同步更新桌面小组件的待复盘计数。
    public func saveReviewCard(_ card: ReviewCard) throws {
        let targetId = card.id
        let targetConceptId = card.conceptId
        var descriptor = FetchDescriptor<SDReviewCard>(
            predicate: #Predicate { $0.id == targetId || $0.conceptId == targetConceptId }
        )
        descriptor.fetchLimit = 1

        if let existing = try modelContext.fetch(descriptor).first {
            DomainModelMappers.apply(card, to: existing)
        } else {
            modelContext.insert(DomainModelMappers.makeModel(from: card))
        }
        try persistContextChanges(action: "saveReviewCard")
        try syncWidgetSnapshot()
    }

    /// 追加一条不可变复习提交日志，并同步刷新事件与学习快照。
    ///
    /// 【业务意图】：为 28 天学习热力图、遗忘曲线与总学习时长积累客观实证。
    /// 【边界条件】：若同 ID 日志已存在则跳过插入。
    /// 【副作用说明】：写入 `SDReviewLog` 并同步小组件快照。
    public func appendReviewLog(_ log: ReviewLog) throws {
        let targetId = log.id
        var descriptor = FetchDescriptor<SDReviewLog>(
            predicate: #Predicate { $0.id == targetId }
        )
        descriptor.fetchLimit = 1
        if try modelContext.fetch(descriptor).isEmpty {
            modelContext.insert(DomainModelMappers.makeModel(from: log))
            try persistContextChanges(action: "appendReviewLog")
        }
        try syncWidgetSnapshot()
    }

    /// 读取最近的复习历史日志，按复习时间倒序返回。
    ///
    /// 【业务意图】：供洞察看板统计连击、每日复习分布及模式占比。
    /// 【边界条件】：当 `limit <= 0` 时返回空数组；超出实际条数时返回全部可用记录。
    /// 【副作用说明】：只读查询。
    public func fetchReviewLogs(limit: Int) throws -> [ReviewLog] {
        guard limit > 0 else { return [] }
        var descriptor = FetchDescriptor<SDReviewLog>(
            sortBy: [SortDescriptor(\SDReviewLog.reviewedAt, order: .reverse)]
        )
        descriptor.fetchLimit = limit
        descriptor.includePendingChanges = true
        let models = try modelContext.fetch(descriptor)
        return models.map(DomainModelMappers.toDomain)
    }

    // MARK: - 学习者全局配置

    /// 读取学习者全局配置；若尚未创建则返回一份默认配置。
    ///
    /// 【业务意图】：保证设置页、主题管理器及口述目标随时能获得完整偏好设置。
    /// 【边界条件】：找不到主键 `"primary"` 时自动落库一份默认配置，确保后续更新原地生效。
    /// 【副作用说明】：首次缺失时可能写入默认配置行。
    public func fetchProfile() throws -> LearnerProfile {
        let primaryKey = "primary"
        var descriptor = FetchDescriptor<SDLearnerProfile>(
            predicate: #Predicate { $0.profileKey == primaryKey }
        )
        descriptor.fetchLimit = 1
        descriptor.includePendingChanges = true

        if let existing = try modelContext.fetch(descriptor).first {
            return DomainModelMappers.toDomain(existing)
        }

        let fallback = LearnerProfile()
        modelContext.insert(DomainModelMappers.makeModel(from: fallback))
        try persistContextChanges(action: "createDefaultProfile")
        return fallback
    }

    /// 保存学习者主题、字体、Ruby 注音与连续目标配置。
    ///
    /// 【业务意图】：将用户在设置界面的外观或学习目标变动持久保存到本地库。
    /// 【边界条件】：固定定位 `profileKey == "primary"` 行原地更新。
    /// 【副作用说明】：写入 SwiftData 并触发小组件同步与主题偏好事件。
    public func saveProfile(_ profile: LearnerProfile) throws {
        let primaryKey = "primary"
        var descriptor = FetchDescriptor<SDLearnerProfile>(
            predicate: #Predicate { $0.profileKey == primaryKey }
        )
        descriptor.fetchLimit = 1

        if let existing = try modelContext.fetch(descriptor).first {
            DomainModelMappers.apply(profile, to: existing)
        } else {
            modelContext.insert(DomainModelMappers.makeModel(from: profile))
        }
        try persistContextChanges(action: "saveProfile")
        try syncWidgetSnapshot()
        eventBus?.publish(.themePreferenceChanged(flavor: profile.themeFlavor, appearance: profile.appearancePreference))
    }

    // MARK: - 日语全文检索

    /// 使用 Bi-gram 日语倒排索引执行概念全文检索并按相关性排序返回匹配实体。
    ///
    /// 【业务意图】：满足 `IConceptRepository` 协议检索能力，支持日语无空格输入与假名检索。
    /// 【边界条件】：查询串为空白时直接返回全部概念（按置顶与时间排序），避免列表骤空体验。
    /// 【副作用说明】：首次搜索若索引尚未预热，会自动从本地库拉取全量概念建立内存倒排表。
    public func searchConcepts(query: String) throws -> [ConceptUnit] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return try fetchConcepts(in: nil)
        }
        let detailed = try searchConceptsDetailed(query: trimmed)
        return detailed.map(\.concept)
    }

    /// 执行带学科/标签过滤的高级全文检索，同时返回高亮摘要片段供书斋检索预览卡片使用。
    ///
    /// 【业务意图】：在搜索结果行中直接标红命中原文片段与命中来源角标（概念名 / 読み / 原典抜粋等）。
    /// 【边界条件】：过滤条件可单独或组合生效。
    /// 【副作用说明】：首次调用时按需预热索引。
    public func searchConceptsDetailed(
        query: String,
        discipline: StudyDiscipline? = nil,
        tagPrefix: String? = nil,
        limit: Int = 40
    ) throws -> [(concept: ConceptUnit, match: SearchMatchResult)] {
        try warmSearchIndexIfNeeded()
        let matches = searchIndex.search(
            query: query,
            filterDiscipline: discipline,
            filterTagPrefix: tagPrefix,
            limit: limit
        )
        guard !matches.isEmpty else { return [] }

        var output: [(concept: ConceptUnit, match: SearchMatchResult)] = []
        output.reserveCapacity(matches.count)
        for match in matches {
            if let cached = cachedConceptMap[match.conceptId] {
                output.append((cached, match))
            } else if let fetched = try fetchConcept(id: match.conceptId) {
                cachedConceptMap[fetched.id] = fetched
                output.append((fetched, match))
            }
        }
        return output
    }

    /// 当精确检索无结果时返回相似概念标题建议（「もしかして」）。
    ///
    /// 【业务意图】：改善日语假名拼写微小差异时的检索体验。
    /// 【边界条件】：查询短于 2 字符时返回空列表。
    /// 【副作用说明】：按需预热索引后执行只读计算。
    public func suggestClosestConceptTitles(for query: String, limit: Int = 3) throws -> [(conceptId: UUID, title: String, similarity: Double)] {
        try warmSearchIndexIfNeeded()
        return searchIndex.suggestClosestTitles(for: query, limit: limit)
    }

    /// 汇总六大学科在各掌握度阶梯、待复习数量与费曼综合得分上的即时进度快照。
    ///
    /// 【业务意图】：直接向书斋看板与复盘分析页提供按学科切分的统计切片。
    /// 【边界条件】：未包含概念的学科仍返回零值结构，保持图表维度完整。
    /// 【副作用说明】：只读聚合查询。
    public func computeDisciplineSummaries(asOf date: Date = Date()) throws -> [DisciplineProgressSummary] {
        let concepts = try fetchConcepts(in: nil)
        let cards = try fetchReviewCards()
        let endOfDay = Calendar.current.date(bySettingHour: 23, minute: 59, second: 59, of: date) ?? date
        let dueConceptIds = Set(cards.filter { $0.dueDate <= endOfDay }.map(\.conceptId))

        return StudyDiscipline.allCases.map { discipline in
            let subset = concepts.filter { $0.discipline == discipline }
            let l0 = subset.filter { $0.masteryLevel == .l0Unstarted }.count
            let l1 = subset.filter { $0.masteryLevel == .l1JargonEcho }.count
            let l2 = subset.filter { $0.masteryLevel == .l2CausalClosure }.count
            let l3 = subset.filter { $0.masteryLevel == .l3TransferMastery }.count
            let dueCount = subset.filter { dueConceptIds.contains($0.id) }.count

            let scores = subset.compactMap { $0.lastReport?.overallFeynmanScore }
            let avgScore = scores.isEmpty ? 0.0 : scores.reduce(0.0, +) / Double(scores.count)

            return DisciplineProgressSummary(
                discipline: discipline,
                totalConcepts: subset.count,
                l0Count: l0,
                l1Count: l1,
                l2Count: l2,
                l3Count: l3,
                dueReviewCount: dueCount,
                averageFeynmanScore: avgScore
            )
        }
    }

    /// 提取截至指定时间已到期的待复习概念与卡片配对列表（按最迫切先复习排序）。
    ///
    /// 【业务意图】：直接向 FSRS 主动召回队列输出“概念+调度卡”配对，避免视图层手动拼表。
    /// 【边界条件】：自动过滤已删除概念对应的孤立卡片。
    /// 【副作用说明】：只读查询。
    public func fetchDueReviewQueue(asOf date: Date = Date()) throws -> [(concept: ConceptUnit, card: ReviewCard)] {
        let endOfDay = Calendar.current.date(bySettingHour: 23, minute: 59, second: 59, of: date) ?? date
        let cards = try fetchReviewCards().filter { $0.dueDate <= endOfDay }
        guard !cards.isEmpty else { return [] }

        let concepts = try fetchConcepts(in: nil)
        let conceptLookup = Dictionary(uniqueKeysWithValues: concepts.map { ($0.id, $0) })

        var queue: [(concept: ConceptUnit, card: ReviewCard)] = []
        for card in cards {
            if let concept = conceptLookup[card.conceptId] {
                queue.append((concept, card))
            }
        }
        return queue
    }

    // MARK: - 完整备份导出与版本号校验恢复

    /// 将当前全库数据（学科、概念、图谱、卡片、复习日志、个人设置）序列化为带校验和的 JSON 二进制备份。
    ///
    /// 【业务意图】：保障用户数据可迁移、可跨设备备份及在本地安全归档。
    /// 【边界条件】：读取历史复习日志最多支持 20,000 条记录以完整导出个人积累。
    /// 【副作用说明】：只读数据库并编码 JSON。
    public func exportBackupJSON() throws -> Data {
        let decks = try fetchDecks()
        let concepts = try fetchConcepts(in: nil)
        let graphModels = try modelContext.fetch(FetchDescriptor<SDConceptGraph>())
        let graphs = graphModels.map(DomainModelMappers.toDomain)
        let cards = try fetchReviewCards()
        let logs = try fetchReviewLogs(limit: 20_000)
        let profile = try fetchProfile()

        let payload = KataruBackupPayload(
            decks: decks,
            concepts: concepts,
            graphs: graphs,
            reviewCards: cards,
            reviewLogs: logs,
            profile: profile
        )
        let envelope = KataruBackupEnvelope(payload: payload)

        do {
            return try DomainBlobCodec.makeBackupEncoder().encode(envelope)
        } catch {
            KataruLogger.storage.error("备份 JSON 编码失败: \(error.localizedDescription)")
            throw KataruError.exportGenerationFailed(error.localizedDescription)
        }
    }

    /// 校验 JSON 备份包格式、版本号与 FNV-64 完整性指纹，校验通过后原子级覆盖重建本地数据库。
    ///
    /// 【业务意图】：允许用户在更换设备或重置前导入历史导出备份。
    /// 【边界条件】：若 JSON 解析失败、版本不兼容、引用缺失或校验和不匹配，立即抛出 `KataruError.invalidBackupPayload` 且绝不破坏现有本地数据。
    /// 【副作用说明】：先彻底校验再清空现有表并写回恢复数据，重建倒排索引并更新桌面小组件。
    public func restoreBackupJSON(_ data: Data) throws {
        guard !data.isEmpty else {
            throw KataruError.invalidBackupPayload
        }

        let envelope: KataruBackupEnvelope
        do {
            envelope = try DomainBlobCodec.makeBackupDecoder().decode(KataruBackupEnvelope.self, from: data)
        } catch {
            KataruLogger.storage.error("备份文件解码失败: \(error.localizedDescription)")
            throw KataruError.invalidBackupPayload
        }

        guard envelope.validateIntegrity() else {
            KataruLogger.storage.error("备份文件版本号或校验和校验不通过")
            throw KataruError.invalidBackupPayload
        }

        // 以单次原子上下文事务执行清除与重建，任意步骤异常时立即回滚防止脏状态残留。
        do {
            try clearAllTables()

            let payload = envelope.payload
            for deck in payload.decks {
                modelContext.insert(DomainModelMappers.makeModel(from: deck))
            }
            for concept in payload.concepts {
                modelContext.insert(DomainModelMappers.makeModel(from: concept))
            }
            for graph in payload.graphs {
                modelContext.insert(DomainModelMappers.makeModel(from: graph))
            }
            for card in payload.reviewCards {
                modelContext.insert(DomainModelMappers.makeModel(from: card))
            }
            for log in payload.reviewLogs {
                modelContext.insert(DomainModelMappers.makeModel(from: log))
            }
            modelContext.insert(DomainModelMappers.makeModel(from: payload.profile))

            try persistContextChanges(action: "restoreBackupJSON")

            cachedConceptMap = Dictionary(uniqueKeysWithValues: payload.concepts.map { ($0.id, $0) })
            searchIndex.rebuild(from: payload.concepts)
            isSearchIndexWarmed = true
            try syncWidgetSnapshot()
            KataruLogger.storage.info("备份恢复成功：\(payload.concepts.count) 概念已还原")
        } catch {
            modelContext.rollback()
            KataruLogger.storage.error("备份恢复事务已回滚: \(error.localizedDescription)")
            throw error
        }
    }

    // MARK: - Widget 快照同步与内部维护

    /// 基于最新持久化数据计算今日待复习计数、L3 掌握度占比与焦点提问，并同步写入 `SharedWidgetStore` 与通知 WidgetKit 刷新时间线。
    ///
    /// 【业务意图】：保证桌面 Widget 始终反映最新学习进度与每日一问。
    /// 【边界条件】：无概念时安全回退 `SharedWidgetSnapshot.fallbackSample`。
    /// 【副作用说明】：写入 App Group 共享 `UserDefaults`，并在支持 WidgetKit 的环境下刷新小组件时间线。
    public func syncWidgetSnapshot() throws {
        let concepts = try fetchConcepts(in: nil)
        guard !concepts.isEmpty else {
            SharedWidgetStore.save(.fallbackSample)
            #if canImport(WidgetKit)
            WidgetCenter.shared.reloadAllTimelines()
            #endif
            return
        }

        let cards = try fetchReviewCards()
        let profile = try fetchProfile()
        let endOfToday = Calendar.current.date(bySettingHour: 23, minute: 59, second: 59, of: Date()) ?? Date()

        let dueCards = cards.filter { $0.dueDate <= endOfToday }
        let dueConceptIds = Set(dueCards.map(\.conceptId))
        let masteredL3Count = concepts.filter { $0.masteryLevel == .l3TransferMastery }.count

        // 优先挑选当日到期且尚未 L3 达标的概念作为桌面推荐「白紙講義」题目。
        let featuredConcept = concepts.first(where: { dueConceptIds.contains($0.id) && $0.masteryLevel < .l3TransferMastery })
            ?? concepts.first(where: { dueConceptIds.contains($0.id) })
            ?? concepts.first(where: { $0.isPinned })
            ?? concepts[0]

        let featuredQuestion = featuredConcept.checkpoints.first(where: { !$0.isSatisfied })?.causalQuestion
            ?? featuredConcept.checkpoints.first?.causalQuestion
            ?? featuredConcept.discipline.diagnosticFocusHint

        let snapshot = SharedWidgetSnapshot(
            dueReviewCount: dueCards.count,
            masteredL3Count: masteredL3Count,
            totalConceptCount: concepts.count,
            streakDays: profile.streakDays,
            featuredConceptTitle: featuredConcept.title,
            featuredDisciplineTitle: featuredConcept.discipline.japaneseTitle,
            featuredPromptQuestion: featuredQuestion,
            featuredMasteryLabel: featuredConcept.masteryLevel.japaneseTitle,
            updatedAt: Date()
        )
        SharedWidgetStore.save(snapshot)
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }

    private func insertSeedBundle(_ bundle: SeedCatalogBundle, profile: LearnerProfile, action: String) throws {
        for deck in bundle.decks {
            modelContext.insert(DomainModelMappers.makeModel(from: deck))
        }
        for concept in bundle.concepts {
            modelContext.insert(DomainModelMappers.makeModel(from: concept))
        }
        for graph in bundle.graphs {
            modelContext.insert(DomainModelMappers.makeModel(from: graph))
        }
        for card in bundle.reviewCards {
            modelContext.insert(DomainModelMappers.makeModel(from: card))
        }
        for log in bundle.reviewLogs {
            modelContext.insert(DomainModelMappers.makeModel(from: log))
        }
        modelContext.insert(DomainModelMappers.makeModel(from: profile))

        try persistContextChanges(action: action)

        cachedConceptMap = Dictionary(uniqueKeysWithValues: bundle.concepts.map { ($0.id, $0) })
        searchIndex.rebuild(from: bundle.concepts)
        isSearchIndexWarmed = true
        try syncWidgetSnapshot()
    }

    private func warmSearchIndexIfNeeded() throws {
        guard !isSearchIndexWarmed else { return }
        let concepts = try fetchConcepts(in: nil)
        cachedConceptMap = Dictionary(uniqueKeysWithValues: concepts.map { ($0.id, $0) })
        searchIndex.rebuild(from: concepts)
        isSearchIndexWarmed = true
    }

    private func clearAllTables() throws {
        try modelContext.delete(model: SDStudyDeck.self)
        try modelContext.delete(model: SDConceptUnit.self)
        try modelContext.delete(model: SDConceptGraph.self)
        try modelContext.delete(model: SDReviewCard.self)
        try modelContext.delete(model: SDReviewLog.self)
        try modelContext.delete(model: SDLearnerProfile.self)
    }

    private func persistContextChanges(action: String) throws {
        guard modelContext.hasChanges else { return }
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            KataruLogger.storage.error("SwiftData 保存失败并已回滚 [\(action)]: \(error.localizedDescription)")
            throw KataruError.persistenceFailure(error.localizedDescription)
        }
    }
}

/// 【职责说明】：单个学科维度的概念掌握分布与复盘积压聚合只读模型。
/// 【设计模式】：只读聚合读模型 (Read Model DTO)。
/// 【设计原则】：遵循单一职责原则(SRP)与 `Sendable` 并发安全契约。
public struct DisciplineProgressSummary: Identifiable, Sendable, Hashable {
    public var id: StudyDiscipline { discipline }
    public let discipline: StudyDiscipline
    public let totalConcepts: Int
    public let l0Count: Int
    public let l1Count: Int
    public let l2Count: Int
    public let l3Count: Int
    public let dueReviewCount: Int
    public let averageFeynmanScore: Double

    /// 初始化单学科掌握进度汇总模型。
    ///
    /// 【业务意图】：为书斋汇总卡片与复习洞察页面提供分学科指标投影。
    /// 【边界条件】：所有计数应为非负整数；无评价报告时 `averageFeynmanScore` 为 `0`。
    /// 【副作用说明】：纯只读结构体构造。
    public init(
        discipline: StudyDiscipline,
        totalConcepts: Int,
        l0Count: Int,
        l1Count: Int,
        l2Count: Int,
        l3Count: Int,
        dueReviewCount: Int,
        averageFeynmanScore: Double
    ) {
        self.discipline = discipline
        self.totalConcepts = totalConcepts
        self.l0Count = l0Count
        self.l1Count = l1Count
        self.l2Count = l2Count
        self.l3Count = l3Count
        self.dueReviewCount = dueReviewCount
        self.averageFeynmanScore = averageFeynmanScore
    }

    /// 计算该学科达成因果闭环（L2 及以上）的比例。
    public var closureOrMasteryRatio: Double {
        guard totalConcepts > 0 else { return 0.0 }
        return Double(l2Count + l3Count) / Double(totalConcepts)
    }
}
