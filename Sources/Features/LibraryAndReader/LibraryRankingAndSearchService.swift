import Foundation
import SwiftUI

/// 【职责说明】：书斋概念卡片排序策略标识枚举，支持以认知盲点紧迫度、FSRS 提取概率、掌握度或更新时间排序。
/// 【设计模式】：策略选择键枚举 (Strategy Key)。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public enum LibrarySortMode: String, Codable, CaseIterable, Sendable, Identifiable {
    /// 優先補強・盲点優先（未達L2・ギャップ多・復習期日超過を最上位へ）。
    case blindSpotPriority
    /// 復習緊急度順（FSRS-5 記憶保持率 R が低い順）。
    case retentionUrgency
    /// 習得段階順（L0 未着手 → L3 自由自在）。
    case masteryAscending
    /// 更新日時順（最近編集した概念を上へ）。
    case recentlyUpdated

    public var id: String { rawValue }

    /// 地道日语排序名称。
    public var japaneseTitle: String {
        switch self {
        case .blindSpotPriority: return "盲点優先"
        case .retentionUrgency: return "記憶危機順"
        case .masteryAscending: return "習得段階順"
        case .recentlyUpdated: return "更新順"
        }
    }

    /// SF Symbols 图标名。
    public var symbolName: String {
        switch self {
        case .blindSpotPriority: return "exclamationmark.triangle.fill"
        case .retentionUrgency: return "clock.badge.exclamationmark"
        case .masteryAscending: return "stairs"
        case .recentlyUpdated: return "calendar.badge.clock"
        }
    }
}

/// 【职责说明】：书斋侧栏与顶部快筛胶囊使用的智能过滤视图范围。
/// 【设计模式】：筛选规格枚举 (Filter Specification)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum LibrarySmartScope: String, Codable, CaseIterable, Sendable, Identifiable {
    /// すべての概念。
    case all
    /// 要補強・認知盲点（L0/L1 または三眼診断ギャップが残存）。
    case blindSpotsOnly
    /// 本日の復習待ち（FSRS 期日到来カード）。
    case dueToday
    /// ピン留め済み重要概念。
    case pinnedOnly
    /// L3 自由自在の達人印。
    case masteredL3

    public var id: String { rawValue }

    /// 地道日语范围标题。
    public var japaneseTitle: String {
        switch self {
        case .all: return "すべて"
        case .blindSpotsOnly: return "要補強・盲点"
        case .dueToday: return "今日の復習"
        case .pinnedOnly: return "ピン留め"
        case .masteredL3: return "L3 達人"
        }
    }

    /// SF Symbols 图标名。
    public var symbolName: String {
        switch self {
        case .all: return "books.vertical"
        case .blindSpotsOnly: return "eye.trianglebadge.exclamationmark"
        case .dueToday: return "bell.badge"
        case .pinnedOnly: return "pin.fill"
        case .masteredL3: return "seal.fill"
        }
    }
}

/// 【职责说明】：单个概念在书斋中呈现的实时认知盲点诊断与 FSRS 记忆保持率评估结果。
/// 【设计模式】：不可变诊断投影值对象 (Diagnostic Projection DTO)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约。
public struct ConceptBlindSpotAssessment: Sendable, Hashable {
    public let conceptId: UUID
    public let urgencyScore: Double
    public let retrievability: Double
    public let isDueToday: Bool
    public let overdueDays: Int
    public let jargonGapCount: Int
    public let causalGapCount: Int
    public let boundaryGapCount: Int
    public let satisfiedCheckpoints: Int
    public let totalCheckpoints: Int
    public let needsReinforcement: Bool
    public let primaryReasonLabel: String
    public let actionHintLabel: String

    /// 初始化概念认知盲点与记忆保持评估对象。
    ///
    /// 【业务意图】：将三眼诊断报告、检查点完成度与 FSRS-5 记忆保留概率聚合为直观日语提示。
    /// 【边界条件】：所有计数自动钳位非负，`retrievability` 限制在 `0.0...1.0`。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public init(
        conceptId: UUID,
        urgencyScore: Double,
        retrievability: Double,
        isDueToday: Bool,
        overdueDays: Int,
        jargonGapCount: Int,
        causalGapCount: Int,
        boundaryGapCount: Int,
        satisfiedCheckpoints: Int,
        totalCheckpoints: Int,
        needsReinforcement: Bool,
        primaryReasonLabel: String,
        actionHintLabel: String
    ) {
        self.conceptId = conceptId
        self.urgencyScore = urgencyScore
        self.retrievability = min(1.0, max(0.0, retrievability))
        self.isDueToday = isDueToday
        self.overdueDays = max(0, overdueDays)
        self.jargonGapCount = max(0, jargonGapCount)
        self.causalGapCount = max(0, causalGapCount)
        self.boundaryGapCount = max(0, boundaryGapCount)
        self.satisfiedCheckpoints = max(0, satisfiedCheckpoints)
        self.totalCheckpoints = max(0, totalCheckpoints)
        self.needsReinforcement = needsReinforcement
        self.primaryReasonLabel = primaryReasonLabel
        self.actionHintLabel = actionHintLabel
    }

    /// 合计剩余三眼诊断漏洞及未平易化术语数量。
    public var totalAlertCount: Int {
        jargonGapCount + causalGapCount + boundaryGapCount
    }

    /// 格式化的记忆提取概率百分比文本（例如 `78%`）。
    public var formattedRetentionPercent: String {
        JapaneseFormatters.percentageString(retrievability)
    }
}

/// 【职责说明】：书斋概念排序抽象策略协议。
/// 【设计模式】：策略模式 (Strategy Interface)。
/// 【设计原则】：遵循开闭原则(OCP)与接口隔离原则(ISP)。
public protocol LibraryConceptSortStrategy: Sendable {
    /// 对应排序模式标识。
    var mode: LibrarySortMode { get }

    /// 比较两个带评估摘要的概念条目顺序。
    ///
    /// 【业务意图】：为书斋卡片网格提供稳定可预测的优先级比较契约。
    /// 【边界条件】：当核心指标相等时按 `isPinned` 与标题顺序兜底，绝不产生不稳定排序。
    /// 【副作用说明】：纯函数无副作用。
    func areInIncreasingOrder(
        lhs: (concept: ConceptUnit, assessment: ConceptBlindSpotAssessment),
        rhs: (concept: ConceptUnit, assessment: ConceptBlindSpotAssessment)
    ) -> Bool
}

/// 【职责说明】：盲点与需强化概念优先排序策略（兼顾 L0/L1 漏洞、未达标检查点与今日到期状态）。
/// 【设计模式】：具体策略 (Concrete Strategy)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)。
public struct BlindSpotUrgencySortStrategy: LibraryConceptSortStrategy {
    public let mode: LibrarySortMode = .blindSpotPriority

    /// 【业务意图】：构造盲点优先排序策略实例，保证需强化概念默认呈现在书斋首屏顶部。
    /// 【边界条件】：无外部状态依赖。
    /// 【副作用说明】：无副作用。
    public init() {}

    /// 比较两张概念卡的综合盲点紧迫度，置顶且漏洞多者优先。
    ///
    /// 【业务意图】：引导学习者第一时间看见亟待攻克的概念。
    /// 【边界条件】：同分情况下按更新时间倒序与标题稳定排列。
    /// 【副作用说明】：纯函数无副作用。
    public func areInIncreasingOrder(
        lhs: (concept: ConceptUnit, assessment: ConceptBlindSpotAssessment),
        rhs: (concept: ConceptUnit, assessment: ConceptBlindSpotAssessment)
    ) -> Bool {
        if lhs.concept.isPinned != rhs.concept.isPinned {
            return lhs.concept.isPinned && !rhs.concept.isPinned
        }
        if abs(lhs.assessment.urgencyScore - rhs.assessment.urgencyScore) > 0.01 {
            return lhs.assessment.urgencyScore > rhs.assessment.urgencyScore
        }
        if lhs.concept.masteryLevel != rhs.concept.masteryLevel {
            return lhs.concept.masteryLevel < rhs.concept.masteryLevel
        }
        return lhs.concept.updatedAt > rhs.concept.updatedAt
    }
}

/// 【职责说明】：FSRS-5 遗忘曲线危机排序策略（记忆提取概率最低或逾期最长者排前）。
/// 【设计模式】：具体策略 (Concrete Strategy)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)。
public struct FSRSRetentionSortStrategy: LibraryConceptSortStrategy {
    public let mode: LibrarySortMode = .retentionUrgency

    /// 【业务意图】：构造记忆保持危机排序策略实例。
    /// 【边界条件】：无外部状态依赖。
    /// 【副作用说明】：无副作用。
    public init() {}

    /// 按 FSRS 实时保留概率升序排列（最容易遗忘的概念排在最前）。
    ///
    /// 【业务意图】：帮助考前冲刺者聚焦即将跌破 90% 保留率的知识点。
    /// 【边界条件】：保留率差值极微小时改按逾期天数降序排列。
    /// 【副作用说明】：纯函数无副作用。
    public func areInIncreasingOrder(
        lhs: (concept: ConceptUnit, assessment: ConceptBlindSpotAssessment),
        rhs: (concept: ConceptUnit, assessment: ConceptBlindSpotAssessment)
    ) -> Bool {
        if lhs.assessment.isDueToday != rhs.assessment.isDueToday {
            return lhs.assessment.isDueToday && !rhs.assessment.isDueToday
        }
        if abs(lhs.assessment.retrievability - rhs.assessment.retrievability) > 0.005 {
            return lhs.assessment.retrievability < rhs.assessment.retrievability
        }
        if lhs.assessment.overdueDays != rhs.assessment.overdueDays {
            return lhs.assessment.overdueDays > rhs.assessment.overdueDays
        }
        return lhs.concept.title < rhs.concept.title
    }
}

/// 【职责说明】：掌握度阶梯升序排序策略（L0 → L1 → L2 → L3）。
/// 【设计模式】：具体策略 (Concrete Strategy)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)。
public struct MasteryOrderSortStrategy: LibraryConceptSortStrategy {
    public let mode: LibrarySortMode = .masteryAscending

    /// 【业务意图】：构造掌握阶梯排序策略实例。
    /// 【边界条件】：无外部依赖。
    /// 【副作用说明】：无副作用。
    public init() {}

    /// 按掌握度等级由低到高排列，同级内部按因果得分升序。
    ///
    /// 【业务意图】：按知识熟练阶梯渐进消灭 L0/L1 薄弱卡片。
    /// 【边界条件】：同一掌握等级下比较诊断总分或更新日期。
    /// 【副作用说明】：纯函数无副作用。
    public func areInIncreasingOrder(
        lhs: (concept: ConceptUnit, assessment: ConceptBlindSpotAssessment),
        rhs: (concept: ConceptUnit, assessment: ConceptBlindSpotAssessment)
    ) -> Bool {
        if lhs.concept.masteryLevel != rhs.concept.masteryLevel {
            return lhs.concept.masteryLevel < rhs.concept.masteryLevel
        }
        if lhs.concept.currentStage != rhs.concept.currentStage {
            return lhs.concept.currentStage < rhs.concept.currentStage
        }
        return lhs.assessment.urgencyScore > rhs.assessment.urgencyScore
    }
}

/// 【职责说明】：最近编辑更新排序策略。
/// 【设计模式】：具体策略 (Concrete Strategy)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)。
public struct RecentActivitySortStrategy: LibraryConceptSortStrategy {
    public let mode: LibrarySortMode = .recentlyUpdated

    /// 【业务意图】：构造最近活动时间排序策略实例。
    /// 【边界条件】：无外部依赖。
    /// 【副作用说明】：无副作用。
    public init() {}

    /// 按置顶优先和最新修改时间倒序排列概念卡。
    ///
    /// 【业务意图】：快速回到刚刚推敲或摘录原典的概念卡片。
    /// 【边界条件】：相同时间按标题字典序稳定排序。
    /// 【副作用说明】：纯函数无副作用。
    public func areInIncreasingOrder(
        lhs: (concept: ConceptUnit, assessment: ConceptBlindSpotAssessment),
        rhs: (concept: ConceptUnit, assessment: ConceptBlindSpotAssessment)
    ) -> Bool {
        if lhs.concept.isPinned != rhs.concept.isPinned {
            return lhs.concept.isPinned && !rhs.concept.isPinned
        }
        if lhs.concept.updatedAt != rhs.concept.updatedAt {
            return lhs.concept.updatedAt > rhs.concept.updatedAt
        }
        return lhs.concept.title < rhs.concept.title
    }
}

/// 【职责说明】：书斋概念评估、智能筛选与策略排序协调器（结合 FSRS-5 保留率与三眼照妖镜诊断结果）。
/// 【设计模式】：策略注册表 + 评估外观 (Strategy Registry + Facade)。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)，无任何 UI 框架或持久层耦合。
public struct LibraryBlindSpotPrioritizer: Sendable {
    private let fsrsEngine: FSRS5SchedulerEngine
    private let strategies: [LibrarySortMode: any LibraryConceptSortStrategy]

    /// 初始化书斋盲点优先级评估与排序引擎。
    ///
    /// 【业务意图】：统一装配排序策略注册表及 FSRS-5 记忆保持算子。
    /// 【边界条件】：传入自定义策略时自动覆盖同键值默认策略。
    /// 【副作用说明】：纯无状态值初始化，无副作用。
    public init(
        fsrsEngine: FSRS5SchedulerEngine = FSRS5SchedulerEngine(),
        customStrategies: [any LibraryConceptSortStrategy]? = nil
    ) {
        self.fsrsEngine = fsrsEngine
        let list = customStrategies ?? [
            BlindSpotUrgencySortStrategy(),
            FSRSRetentionSortStrategy(),
            MasteryOrderSortStrategy(),
            RecentActivitySortStrategy()
        ]
        var table: [LibrarySortMode: any LibraryConceptSortStrategy] = [:]
        for strategy in list {
            table[strategy.mode] = strategy
        }
        self.strategies = table
    }

    /// 为单个概念计算实时盲点紧迫度评估快照。
    ///
    /// 【业务意图】：结合三眼诊断结果、检查点达成率、草稿充实度及对应 `ReviewCard` 逾期天数为每张卡片生成明确日语提醒。
    /// 【边界条件】：若缺少 `ReviewCard` 或 `lastReport`，按掌握度安全估算而不抛出空值异常。
    /// 【副作用说明】：纯只读评估计算，无副作用。
    public func assess(
        concept: ConceptUnit,
        card: ReviewCard?,
        referenceDate: Date = Date()
    ) -> ConceptBlindSpotAssessment {
        let endOfToday = Calendar.current.date(bySettingHour: 23, minute: 59, second: 59, of: referenceDate) ?? referenceDate
        let isDueToday = card.map { $0.dueDate <= endOfToday } ?? (concept.masteryLevel <= .l1JargonEcho)

        let overdueDays: Int
        let retrievability: Double
        if let card {
            let elapsedSinceLast: Double
            if let last = card.lastReviewDate {
                elapsedSinceLast = max(0, referenceDate.timeIntervalSince(last) / 86400.0)
            } else {
                elapsedSinceLast = Double(max(0, card.elapsedDays))
            }
            retrievability = fsrsEngine.retrievability(stability: card.stability, elapsedDays: elapsedSinceLast)
            let overdueSeconds = referenceDate.timeIntervalSince(card.dueDate)
            overdueDays = overdueSeconds > 0 ? Int(floor(overdueSeconds / 86400.0)) : 0
        } else {
            retrievability = concept.masteryLevel == .l3TransferMastery ? 0.96 : 0.72
            overdueDays = 0
        }

        let jargonCount = concept.lastReport?.jargonSuggestions.count ?? (concept.masteryLevel == .l1JargonEcho ? 2 : 0)
        let causalCount = concept.lastReport?.gaps.filter { $0.category == .causalLeap }.count ?? 0
        let boundaryCount = concept.lastReport?.gaps.filter { $0.category == .boundaryFragility }.count ?? (concept.boundaryCounterexample.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 1 : 0)

        let totalCheckpoints = concept.checkpoints.count
        let satisfiedCheckpoints = concept.checkpoints.filter(\.isSatisfied).count

        // 综合盲点紧急度评分：低掌握度 + 术语逃避/因果断层 + 到期逾期 + 检查点未完 + 记忆衰减。
        var score = 0.0
        switch concept.masteryLevel {
        case .l0Unstarted: score += 42.0
        case .l1JargonEcho: score += 34.0
        case .l2CausalClosure: score += 12.0
        case .l3TransferMastery: score += 2.0
        }
        score += Double(jargonCount) * 6.5
        score += Double(causalCount) * 8.5
        score += Double(boundaryCount) * 5.5
        if isDueToday {
            score += 18.0 + min(15.0, Double(overdueDays) * 2.5)
        }
        score += (1.0 - retrievability) * 24.0
        if totalCheckpoints > satisfiedCheckpoints {
            score += Double(totalCheckpoints - satisfiedCheckpoints) * 4.0
        }
        if concept.markdownDraft.trimmingCharacters(in: .whitespacesAndNewlines).count < 25 {
            score += 10.0
        }

        let needsReinforcement = concept.masteryLevel <= .l1JargonEcho
            || jargonCount > 0
            || causalCount > 0
            || (isDueToday && concept.masteryLevel < .l3TransferMastery)

        let primaryReason: String
        let actionHint: String
        if concept.masteryLevel == .l0Unstarted {
            primaryReason = "白紙素描が未執筆です"
            actionHint = "専門語なしで3行書き出しましょう"
        } else if causalCount > 0 {
            primaryReason = "因果断層 \(causalCount)件を検知"
            actionHint = "「なぜそうなるか」の歯車を補完"
        } else if jargonCount > 0 {
            primaryReason = "専門語のまま残存 \(jargonCount)語"
            actionHint = "日常の比喩へ言い換えましょう"
        } else if boundaryCount > 0 {
            primaryReason = "例外・反例の境界が未補強"
            actionHint = "成り立たない条件を明記"
        } else if isDueToday {
            primaryReason = "本日の FSRS 復習対象"
            actionHint = "60秒の白紙再現で定着確認"
        } else if concept.masteryLevel == .l3TransferMastery {
            primaryReason = "L3 達人印を取得済み"
            actionHint = "記憶保持率 \(JapaneseFormatters.percentageString(retrievability))"
        } else {
            primaryReason = "L2 因果閉環まで到達"
            actionHint = "口述または反例テストで L3 へ"
        }

        return ConceptBlindSpotAssessment(
            conceptId: concept.id,
            urgencyScore: score,
            retrievability: retrievability,
            isDueToday: isDueToday,
            overdueDays: overdueDays,
            jargonGapCount: jargonCount,
            causalGapCount: causalCount,
            boundaryGapCount: boundaryCount,
            satisfiedCheckpoints: satisfiedCheckpoints,
            totalCheckpoints: totalCheckpoints,
            needsReinforcement: needsReinforcement,
            primaryReasonLabel: primaryReason,
            actionHintLabel: actionHint
        )
    }

    /// 对书斋概念列表执行学科、标签、智能范围过滤及策略排序，返回评估聚合条目。
    ///
    /// 【业务意图】：将书斋首屏展示的全部卡片组织逻辑收敛到统一纯函数管线，便于渲染与单测验证。
    /// 【边界条件】：允许空概念集合或任意筛选组合，绝不发生下标越界。
    /// 【副作用说明】：纯函数无副作用。
    public func prioritize(
        concepts: [ConceptUnit],
        reviewCards: [ReviewCard],
        disciplineFilter: StudyDiscipline?,
        tagPathFilter: String?,
        smartScope: LibrarySmartScope,
        sortMode: LibrarySortMode,
        referenceDate: Date = Date()
    ) -> [(concept: ConceptUnit, assessment: ConceptBlindSpotAssessment)] {
        let cardLookup = Dictionary(uniqueKeysWithValues: reviewCards.map { ($0.conceptId, $0) })

        let evaluated: [(concept: ConceptUnit, assessment: ConceptBlindSpotAssessment)] = concepts.compactMap { concept in
            if let disciplineFilter, concept.discipline != disciplineFilter {
                return nil
            }
            if let tagPathFilter, !tagPathFilter.isEmpty {
                let matchesTag = concept.tags.contains { tag in
                    tag == tagPathFilter || tag.hasPrefix(tagPathFilter + "/")
                }
                if !matchesTag { return nil }
            }

            let assessment = assess(concept: concept, card: cardLookup[concept.id], referenceDate: referenceDate)

            switch smartScope {
            case .all:
                break
            case .blindSpotsOnly:
                guard assessment.needsReinforcement else { return nil }
            case .dueToday:
                guard assessment.isDueToday else { return nil }
            case .pinnedOnly:
                guard concept.isPinned else { return nil }
            case .masteredL3:
                guard concept.masteryLevel == .l3TransferMastery else { return nil }
            }

            return (concept, assessment)
        }

        let strategy = strategies[sortMode] ?? BlindSpotUrgencySortStrategy()
        return evaluated.sorted { lhs, rhs in
            strategy.areInIncreasingOrder(lhs: lhs, rhs: rhs)
        }
    }
}

/// 【职责说明】：将底层全文检索结果映射为 `SearchResultHighlightRow` 所需的视图展示条目。
/// 【设计模式】：视图投影适配器 (Presenter Adapter)。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)。
public struct LibrarySearchPresentationItem: Identifiable, Sendable, Hashable {
    public var id: UUID { concept.id }
    public let concept: ConceptUnit
    public let matchedFieldLabel: String
    public let relevanceScore: Double
    public let chunks: [HighlightedTextChunk]
    public let assessment: ConceptBlindSpotAssessment

    /// 构建检索命中展示条目。
    ///
    /// 【业务意图】：将底层 `SearchMatchResult` 与领域 `ConceptUnit` 结合为可直接渲染高亮切片的视图模型。
    /// 【边界条件】：高亮切片数组为空时安全补入概念核心命题首句预览。
    /// 【副作用说明】：纯构造无副作用。
    public init(
        concept: ConceptUnit,
        match: SearchMatchResult,
        assessment: ConceptBlindSpotAssessment
    ) {
        self.concept = concept
        self.matchedFieldLabel = match.matchedField.japaneseLabel
        self.relevanceScore = match.relevanceScore
        if match.snippetSegments.isEmpty {
            let preview = concept.coreThesis.isEmpty ? concept.title : concept.coreThesis
            self.chunks = [HighlightedTextChunk(id: 0, text: preview, isHighlighted: false)]
        } else {
            self.chunks = match.snippetSegments.map { seg in
                HighlightedTextChunk(id: seg.id, text: seg.text, isHighlighted: seg.isHighlighted)
            }
        }
        self.assessment = assessment
    }
}

/// 【职责说明】：在「新しい概念を彫る」新建概念过程中，实时执行日语可读性、专业术语与建议标签分析的分析器。
/// 【设计模式】：轻量诊断适配器 (Draft Analysis Adapter)。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)，依赖抽象 `IJapaneseTextAnalyzer`。
public struct ConceptCreationDraftFeedback: Sendable, Hashable {
    public let readability: ReadabilityMetrics
    public let detectedJargonTerms: [String]
    public let suggestedTags: [String]
    public let hasDuplicateTitle: Bool
    public let validationMessage: String?
    public let isReadyToCreate: Bool

    /// 【业务意图】：构造新建概念表单的实时质量与标签建议快照。
    /// 【边界条件】：所有文本字段为空时给出中性待输入提示而不报错。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public init(
        readability: ReadabilityMetrics,
        detectedJargonTerms: [String],
        suggestedTags: [String],
        hasDuplicateTitle: Bool,
        validationMessage: String?,
        isReadyToCreate: Bool
    ) {
        self.readability = readability
        self.detectedJargonTerms = detectedJargonTerms
        self.suggestedTags = suggestedTags
        self.hasDuplicateTitle = hasDuplicateTitle
        self.validationMessage = validationMessage
        self.isReadyToCreate = isReadyToCreate
    }
}

/// 【职责说明】：驱动新概念雕琢弹窗中的实时日语可读性检验与标签推荐服务。
/// 【设计模式】：分析服务适配器。
/// 【设计原则】：遵循依赖倒置原则(DIP)。
public struct ConceptDraftCreationAnalyzer: Sendable {
    private let textAnalyzer: IJapaneseTextAnalyzer

    /// 初始化概念新建草案分析器。
    ///
    /// 【业务意图】：在新建概念阶段就鼓励用户用简洁平易日语提炼核心命题。
    /// 【边界条件】：注入任意遵守 `IJapaneseTextAnalyzer` 的分析引擎实例。
    /// 【副作用说明】：无副作用。
    public init(textAnalyzer: IJapaneseTextAnalyzer) {
        self.textAnalyzer = textAnalyzer
    }

    /// 对用户正在输入的新概念标题、命题与原典摘录执行实时分析与去重检查。
    ///
    /// 【业务意图】：在确认创建前识别同名概念冲突、术语堆积并生成学科标签建议。
    /// 【边界条件】：全空输入返回不可提交状态并附带温和日语引导。
    /// 【副作用说明】：纯计算无持久层副作用。
    public func evaluateDraft(
        title: String,
        discipline: StudyDiscipline,
        audience: AudienceLevel,
        coreThesis: String,
        excerptText: String,
        existingConcepts: [ConceptUnit]
    ) -> ConceptCreationDraftFeedback {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedThesis = coreThesis.trimmingCharacters(in: .whitespacesAndNewlines)
        let combinedProse = [trimmedThesis, excerptText.trimmingCharacters(in: .whitespacesAndNewlines)]
            .filter { !$0.isEmpty }
            .joined(separator: "\n")

        let readability = textAnalyzer.analyzeReadability(text: combinedProse, audience: audience)
        let jargon = textAnalyzer.detectJargonTerms(in: trimmedThesis, discipline: discipline).map(\.term)

        let normalizedInputTitle = JapaneseSearchTokenizer.normalizeForSearch(trimmedTitle)
        let hasDuplicate = !normalizedInputTitle.isEmpty && existingConcepts.contains { existing in
            JapaneseSearchTokenizer.normalizeForSearch(existing.title) == normalizedInputTitle
        }

        var suggestedTags = [discipline.rootTagPath]
        if !jargon.isEmpty {
            suggestedTags.append("#要言い換え")
        }
        if excerptText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            suggestedTags.append("#白紙スタート")
        } else {
            suggestedTags.append("#原典抜粋あり")
        }

        let validationMessage: String?
        let isReady: Bool
        if trimmedTitle.isEmpty {
            validationMessage = "概念のタイトルを入力してください。"
            isReady = false
        } else if trimmedTitle.count < 2 {
            validationMessage = "2文字以上の概念名にすると検索と図解盤で見分けやすくなります。"
            isReady = false
        } else if trimmedThesis.isEmpty {
            validationMessage = "まずは1〜2文で「結局なにが起きる仕組みか」を自分の言葉で記しましょう。"
            isReady = false
        } else if hasDuplicate {
            validationMessage = "同じ名称の概念が書斎に存在します（別名や視点の追記をおすすめします）。"
            isReady = true
        } else {
            validationMessage = nil
            isReady = true
        }

        return ConceptCreationDraftFeedback(
            readability: readability,
            detectedJargonTerms: Array(Set(jargon)).sorted(),
            suggestedTags: suggestedTags,
            hasDuplicateTitle: hasDuplicate,
            validationMessage: validationMessage,
            isReadyToCreate: isReady
        )
    }
}
