import Foundation

/// 【职责说明】：学习主题合集（对应一个资格学科或专著专题）。
/// 【设计模式】：领域实体 (Domain Entity)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 并发安全契约（纯值 `Sendable`）。
public struct StudyDeck: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var title: String
    public var subtitle: String
    public var discipline: StudyDiscipline
    public var tags: [String]
    public var coverSeed: Int
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        subtitle: String,
        discipline: StudyDiscipline,
        tags: [String] = [],
        coverSeed: Int = 101,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.discipline = discipline
        self.tags = tags
        self.coverSeed = coverSeed
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

/// 【职责说明】：文献/教材/条文摘录实体（MarginNote 风格原典锚定来源）。
/// 【设计模式】：领域实体 (Domain Entity)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SourceExcerpt: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let documentTitle: String
    public let chapterLabel: String
    public let pageNumber: Int
    public var highlightedText: String
    public var userMarginNote: String
    public var accentCategory: EdgeRelationType
    public let createdAt: Date

    public init(
        id: UUID = UUID(),
        documentTitle: String,
        chapterLabel: String,
        pageNumber: Int,
        highlightedText: String,
        userMarginNote: String = "",
        accentCategory: EdgeRelationType = .causal,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.documentTitle = documentTitle
        self.chapterLabel = chapterLabel
        self.pageNumber = pageNumber
        self.highlightedText = highlightedText
        self.userMarginNote = userMarginNote
        self.accentCategory = accentCategory
        self.createdAt = createdAt
    }
}

/// 【职责说明】：某一个待攻克概念必须被打通的因果逻辑检查点。
/// 【设计模式】：领域实体。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct CausalCheckpoint: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var title: String
    public var causalQuestion: String
    public var expectedKeywords: [String]
    public var isSatisfied: Bool

    public init(
        id: UUID = UUID(),
        title: String,
        causalQuestion: String,
        expectedKeywords: [String],
        isSatisfied: Bool = false
    ) {
        self.id = id
        self.title = title
        self.causalQuestion = causalQuestion
        self.expectedKeywords = expectedKeywords
        self.isSatisfied = isSatisfied
    }
}

/// 【职责说明】：用户在日语费曼写作中记录的一次草稿修订版本。
/// 【设计模式】：值历史快照 (Snapshot Entity)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct DraftRevision: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let versionNumber: Int
    public let content: String
    public let audience: AudienceLevel
    public let jargonCount: Int
    public let readabilityScore: Double
    public let createdAt: Date

    public init(
        id: UUID = UUID(),
        versionNumber: Int,
        content: String,
        audience: AudienceLevel,
        jargonCount: Int,
        readabilityScore: Double,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.versionNumber = versionNumber
        self.content = content
        self.audience = audience
        self.jargonCount = jargonCount
        self.readabilityScore = readabilityScore
        self.createdAt = createdAt
    }
}

/// 【职责说明】：日语术语被三眼照妖镜检出后的平易化改写建议。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct JargonRewriteSuggestion: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let term: String
    public let readingKana: String
    public let plainReplacements: [String]
    public let everydayAnalogyHint: String
    public let occurrenceRangeStart: Int
    public let occurrenceRangeLength: Int

    public init(
        id: UUID = UUID(),
        term: String,
        readingKana: String,
        plainReplacements: [String],
        everydayAnalogyHint: String,
        occurrenceRangeStart: Int,
        occurrenceRangeLength: Int
    ) {
        self.id = id
        self.term = term
        self.readingKana = readingKana
        self.plainReplacements = plainReplacements
        self.everydayAnalogyHint = everydayAnalogyHint
        self.occurrenceRangeStart = occurrenceRangeStart
        self.occurrenceRangeLength = occurrenceRangeLength
    }
}

/// 【职责说明】：三眼照妖镜检出的单个具体认知漏洞条目。
/// 【设计模式】：领域实体。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct DetectedGap: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let category: GapCategory
    public let severity: Int
    public let title: String
    public let explanation: String
    public let actionablePrompt: String
    public let highlightedSnippet: String

    public init(
        id: UUID = UUID(),
        category: GapCategory,
        severity: Int,
        title: String,
        explanation: String,
        actionablePrompt: String,
        highlightedSnippet: String = ""
    ) {
        self.id = id
        self.category = category
        self.severity = min(3, max(1, severity))
        self.title = title
        self.explanation = explanation
        self.actionablePrompt = actionablePrompt
        self.highlightedSnippet = highlightedSnippet
    }
}

/// 【职责说明】：日语语言学与可读性定量分析报告。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ReadabilityMetrics: Codable, Hashable, Sendable {
    public let totalCharacters: Int
    public let sentenceCount: Int
    public let averageSentenceLength: Double
    public let kanjiRatio: Double
    public let katakanaTermCount: Int
    public let compoundKangoCount: Int
    public let causalConnectorCount: Int
    public let analogyMarkerCount: Int
    public let boundaryMarkerCount: Int
    public let plainJapaneseScore: Double

    public init(
        totalCharacters: Int = 0,
        sentenceCount: Int = 0,
        averageSentenceLength: Double = 0,
        kanjiRatio: Double = 0,
        katakanaTermCount: Int = 0,
        compoundKangoCount: Int = 0,
        causalConnectorCount: Int = 0,
        analogyMarkerCount: Int = 0,
        boundaryMarkerCount: Int = 0,
        plainJapaneseScore: Double = 0
    ) {
        self.totalCharacters = totalCharacters
        self.sentenceCount = sentenceCount
        self.averageSentenceLength = averageSentenceLength
        self.kanjiRatio = kanjiRatio
        self.katakanaTermCount = katakanaTermCount
        self.compoundKangoCount = compoundKangoCount
        self.causalConnectorCount = causalConnectorCount
        self.analogyMarkerCount = analogyMarkerCount
        self.boundaryMarkerCount = boundaryMarkerCount
        self.plainJapaneseScore = plainJapaneseScore
    }
}

/// 【职责说明】：三眼照妖镜诊断完整输出报告（合并术语检测、因果断层、边界脆弱与建议掌握度）。
/// 【设计模式】：聚合报告对象 (Diagnostic Aggregate)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct GapDiagnosticReport: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let conceptId: UUID
    public let evaluatedAt: Date
    public let audience: AudienceLevel
    public let readability: ReadabilityMetrics
    public let jargonSuggestions: [JargonRewriteSuggestion]
    public let gaps: [DetectedGap]
    public let satisfiedCheckpointIds: [UUID]
    public let recommendedMastery: MasteryLevel
    public let clarityScore: Double
    public let causalClosureScore: Double
    public let boundaryCompletenessScore: Double
    public let overallFeynmanScore: Double
    public let summaryFeedback: String

    public init(
        id: UUID = UUID(),
        conceptId: UUID,
        evaluatedAt: Date = Date(),
        audience: AudienceLevel,
        readability: ReadabilityMetrics,
        jargonSuggestions: [JargonRewriteSuggestion],
        gaps: [DetectedGap],
        satisfiedCheckpointIds: [UUID],
        recommendedMastery: MasteryLevel,
        clarityScore: Double,
        causalClosureScore: Double,
        boundaryCompletenessScore: Double,
        overallFeynmanScore: Double,
        summaryFeedback: String
    ) {
        self.id = id
        self.conceptId = conceptId
        self.evaluatedAt = evaluatedAt
        self.audience = audience
        self.readability = readability
        self.jargonSuggestions = jargonSuggestions
        self.gaps = gaps
        self.satisfiedCheckpointIds = satisfiedCheckpointIds
        self.recommendedMastery = recommendedMastery
        self.clarityScore = clarityScore
        self.causalClosureScore = causalClosureScore
        self.boundaryCompletenessScore = boundaryCompletenessScore
        self.overallFeynmanScore = overallFeynmanScore
        self.summaryFeedback = summaryFeedback
    }
}

/// 【职责说明】：Ethan Mollick T1-T3 苏格拉底阶梯追问卡片模型。
/// 【设计模式】：领域实体。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SocraticPrompt: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let conceptId: UUID
    public let tier: ScaffoldingTier
    public let targetGap: GapCategory
    public let questionText: String
    public let hintExample: String
    public let binaryChoiceOptions: [String]
    public let instantRevealAnswer: String
    public let rampVerificationQuestion: String

    public init(
        id: UUID = UUID(),
        conceptId: UUID,
        tier: ScaffoldingTier,
        targetGap: GapCategory,
        questionText: String,
        hintExample: String = "",
        binaryChoiceOptions: [String] = [],
        instantRevealAnswer: String,
        rampVerificationQuestion: String
    ) {
        self.id = id
        self.conceptId = conceptId
        self.tier = tier
        self.targetGap = targetGap
        self.questionText = questionText
        self.hintExample = hintExample
        self.binaryChoiceOptions = binaryChoiceOptions
        self.instantRevealAnswer = instantRevealAnswer
        self.rampVerificationQuestion = rampVerificationQuestion
    }
}

/// 【职责说明】：用户与费曼教练之间的一次问答对话记录。
/// 【设计模式】：领域实体。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SocraticDialogueTurn: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let prompt: SocraticPrompt
    public var userResponse: String
    public var didRequestInstantReveal: Bool
    public var coachEvaluation: String
    public var resolvedMasteryDelta: Int
    public let timestamp: Date

    public init(
        id: UUID = UUID(),
        prompt: SocraticPrompt,
        userResponse: String = "",
        didRequestInstantReveal: Bool = false,
        coachEvaluation: String = "",
        resolvedMasteryDelta: Int = 0,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.prompt = prompt
        self.userResponse = userResponse
        self.didRequestInstantReveal = didRequestInstantReveal
        self.coachEvaluation = coachEvaluation
        self.resolvedMasteryDelta = resolvedMasteryDelta
        self.timestamp = timestamp
    }
}

/// 【职责说明】：跨学科比喻实验室（Analogy Lab）卡片实体。
/// 【设计模式】：领域实体。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct AnalogyCard: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var sourceDomainThing: String
    public var mappingExplanation: String
    public var breakingBoundary: String
    public var resonanceScore: Double

    public init(
        id: UUID = UUID(),
        sourceDomainThing: String,
        mappingExplanation: String,
        breakingBoundary: String,
        resonanceScore: Double = 0.0
    ) {
        self.id = id
        self.sourceDomainThing = sourceDomainThing
        self.mappingExplanation = mappingExplanation
        self.breakingBoundary = breakingBoundary
        self.resonanceScore = resonanceScore
    }
}

/// 【职责说明】：60秒口述讲解中的停顿或语言犹豫标记点。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OralHesitationMarker: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let secondOffset: Double
    public let durationSeconds: Double
    public let reasonLabel: String

    public init(
        id: UUID = UUID(),
        secondOffset: Double,
        durationSeconds: Double,
        reasonLabel: String
    ) {
        self.id = id
        self.secondOffset = secondOffset
        self.durationSeconds = durationSeconds
        self.reasonLabel = reasonLabel
    }
}

/// 【职责说明】：一次口述费曼讲解训练会话及声学/摩尔语速解析结果。
/// 【设计模式】：领域实体。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OralSession: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let conceptId: UUID
    public let recordedAt: Date
    public let durationSeconds: Double
    public var transcript: String
    public let moraePerMinute: Double
    public let normalizedWaveformSamples: [Double]
    public let hesitationMarkers: [OralHesitationMarker]
    public let detectedJargonCount: Int
    public let fluencyScore: Double

    public init(
        id: UUID = UUID(),
        conceptId: UUID,
        recordedAt: Date = Date(),
        durationSeconds: Double,
        transcript: String,
        moraePerMinute: Double,
        normalizedWaveformSamples: [Double],
        hesitationMarkers: [OralHesitationMarker],
        detectedJargonCount: Int,
        fluencyScore: Double
    ) {
        self.id = id
        self.conceptId = conceptId
        self.recordedAt = recordedAt
        self.durationSeconds = durationSeconds
        self.transcript = transcript
        self.moraePerMinute = moraePerMinute
        self.normalizedWaveformSamples = normalizedWaveformSamples
        self.hesitationMarkers = hesitationMarkers
        self.detectedJargonCount = detectedJargonCount
        self.fluencyScore = fluencyScore
    }
}

/// 【职责说明】：核心学习概念单元聚合根（连接原典抜粋、费曼草稿、比喻卡、检查点与口述记录）。
/// 【设计模式】：领域聚合根 (Aggregate Root)。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)。
public struct ConceptUnit: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let deckId: UUID
    public var title: String
    public var rubyTitle: String
    public var discipline: StudyDiscipline
    public var tags: [String]
    public var currentStage: FeynmanStage
    public var masteryLevel: MasteryLevel
    public var targetAudience: AudienceLevel
    public var coreThesis: String
    public var markdownDraft: String
    public var modelPlainDraft: String
    public var boundaryCounterexample: String
    public var excerpts: [SourceExcerpt]
    public var checkpoints: [CausalCheckpoint]
    public var revisions: [DraftRevision]
    public var analogies: [AnalogyCard]
    public var oralSessions: [OralSession]
    public var lastReport: GapDiagnosticReport?
    public var isPinned: Bool
    public let createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        deckId: UUID,
        title: String,
        rubyTitle: String,
        discipline: StudyDiscipline,
        tags: [String] = [],
        currentStage: FeynmanStage = .s1SourceExcerpt,
        masteryLevel: MasteryLevel = .l0Unstarted,
        targetAudience: AudienceLevel = .highSchoolPeer,
        coreThesis: String = "",
        markdownDraft: String = "",
        modelPlainDraft: String = "",
        boundaryCounterexample: String = "",
        excerpts: [SourceExcerpt] = [],
        checkpoints: [CausalCheckpoint] = [],
        revisions: [DraftRevision] = [],
        analogies: [AnalogyCard] = [],
        oralSessions: [OralSession] = [],
        lastReport: GapDiagnosticReport? = nil,
        isPinned: Bool = false,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.deckId = deckId
        self.title = title
        self.rubyTitle = rubyTitle
        self.discipline = discipline
        self.tags = tags
        self.currentStage = currentStage
        self.masteryLevel = masteryLevel
        self.targetAudience = targetAudience
        self.coreThesis = coreThesis
        self.markdownDraft = markdownDraft
        self.modelPlainDraft = modelPlainDraft
        self.boundaryCounterexample = boundaryCounterexample
        self.excerpts = excerpts
        self.checkpoints = checkpoints
        self.revisions = revisions
        self.analogies = analogies
        self.oralSessions = oralSessions
        self.lastReport = lastReport
        self.isPinned = isPinned
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

/// 【职责说明】：2D 概念图谱中的单个概念卡片节点。
/// 【设计模式】：领域实体。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct GraphNode: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let conceptId: UUID?
    public var title: String
    public var subtitle: String
    public var positionX: Double
    public var positionY: Double
    public var width: Double
    public var height: Double
    public var masteryLevel: MasteryLevel
    public var hasBlindSpotWarning: Bool
    public var gapCount: Int
    public var isPinnedPosition: Bool
    public var groupLabel: String

    public init(
        id: UUID = UUID(),
        conceptId: UUID? = nil,
        title: String,
        subtitle: String = "",
        positionX: Double,
        positionY: Double,
        width: Double = 216,
        height: Double = 94,
        masteryLevel: MasteryLevel = .l1JargonEcho,
        hasBlindSpotWarning: Bool = false,
        gapCount: Int = 0,
        isPinnedPosition: Bool = false,
        groupLabel: String = ""
    ) {
        self.id = id
        self.conceptId = conceptId
        self.title = title
        self.subtitle = subtitle
        self.positionX = positionX
        self.positionY = positionY
        self.width = width
        self.height = height
        self.masteryLevel = masteryLevel
        self.hasBlindSpotWarning = hasBlindSpotWarning
        self.gapCount = gapCount
        self.isPinnedPosition = isPinnedPosition
        self.groupLabel = groupLabel
    }
}

/// 【职责说明】：2D 概念图谱中的带方向与因果标签关系边。
/// 【设计模式】：领域实体。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct GraphEdge: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let sourceNodeId: UUID
    public let targetNodeId: UUID
    public var relationType: EdgeRelationType
    public var annotation: String
    public var strength: Double

    public init(
        id: UUID = UUID(),
        sourceNodeId: UUID,
        targetNodeId: UUID,
        relationType: EdgeRelationType,
        annotation: String = "",
        strength: Double = 1.0
    ) {
        self.id = id
        self.sourceNodeId = sourceNodeId
        self.targetNodeId = targetNodeId
        self.relationType = relationType
        self.annotation = annotation
        self.strength = strength
    }
}

/// 【职责说明】：单个专题或学科的知识图谱完整状态容器。
/// 【设计模式】：聚合实体。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ConceptGraph: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let deckId: UUID
    public var title: String
    public var layoutMode: GraphLayoutMode
    public var nodes: [GraphNode]
    public var edges: [GraphEdge]
    public var inkDrawingData: Data?
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        deckId: UUID,
        title: String,
        layoutMode: GraphLayoutMode = .hierarchicalCausal,
        nodes: [GraphNode] = [],
        edges: [GraphEdge] = [],
        inkDrawingData: Data? = nil,
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.deckId = deckId
        self.title = title
        self.layoutMode = layoutMode
        self.nodes = nodes
        self.edges = edges
        self.inkDrawingData = inkDrawingData
        self.updatedAt = updatedAt
    }
}

/// 【职责说明】：FSRS-5 记忆调度卡片状态模型。
/// 【设计模式】：领域实体。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ReviewCard: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let conceptId: UUID
    public var stability: Double
    public var difficulty: Double
    public var elapsedDays: Int
    public var scheduledDays: Int
    public var reps: Int
    public var lapses: Int
    public var stateRaw: Int
    public var dueDate: Date
    public var lastReviewDate: Date?
    public var preferredMode: ReviewPracticeMode

    public init(
        id: UUID = UUID(),
        conceptId: UUID,
        stability: Double = 2.0,
        difficulty: Double = 5.0,
        elapsedDays: Int = 0,
        scheduledDays: Int = 0,
        reps: Int = 0,
        lapses: Int = 0,
        stateRaw: Int = 0,
        dueDate: Date = Date(),
        lastReviewDate: Date? = nil,
        preferredMode: ReviewPracticeMode = .blankSheetRecall
    ) {
        self.id = id
        self.conceptId = conceptId
        self.stability = stability
        self.difficulty = difficulty
        self.elapsedDays = elapsedDays
        self.scheduledDays = scheduledDays
        self.reps = reps
        self.lapses = lapses
        self.stateRaw = stateRaw
        self.dueDate = dueDate
        self.lastReviewDate = lastReviewDate
        self.preferredMode = preferredMode
    }
}

/// 【职责说明】：单次复习提交日志记录（用于遗忘曲线拟合、连击统计与学习热力图）。
/// 【设计模式】：审计日志值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ReviewLog: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let cardId: UUID
    public let conceptId: UUID
    public let rating: ReviewRating
    public let mode: ReviewPracticeMode
    public let masteryAtReview: MasteryLevel
    public let reviewedAt: Date
    public let durationSeconds: Int
    public let scheduledDaysAfter: Int

    public init(
        id: UUID = UUID(),
        cardId: UUID,
        conceptId: UUID,
        rating: ReviewRating,
        mode: ReviewPracticeMode,
        masteryAtReview: MasteryLevel,
        reviewedAt: Date = Date(),
        durationSeconds: Int,
        scheduledDaysAfter: Int
    ) {
        self.id = id
        self.cardId = cardId
        self.conceptId = conceptId
        self.rating = rating
        self.mode = mode
        self.masteryAtReview = masteryAtReview
        self.reviewedAt = reviewedAt
        self.durationSeconds = durationSeconds
        self.scheduledDaysAfter = scheduledDaysAfter
    }
}

/// 【职责说明】：FSRS 30/90 天复习负荷预测的日维度数据点。
/// 【设计模式】：只读分析视图模型 (Read Model)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct DailyForecastPoint: Identifiable, Codable, Hashable, Sendable {
    public var id: Date { date }
    public let date: Date
    public let dueCount: Int
    public let estimatedMinutes: Int

    public init(date: Date, dueCount: Int, estimatedMinutes: Int) {
        self.date = date
        self.dueCount = dueCount
        self.estimatedMinutes = estimatedMinutes
    }
}

/// 【职责说明】：学习者全局配置与日语排版偏好模型。
/// 【设计模式】：设置聚合实体。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct LearnerProfile: Codable, Hashable, Sendable {
    public var displayName: String
    public var themeFlavor: ThemeFlavor
    public var appearancePreference: AppearancePreference
    public var bodyFontSize: Double
    public var lineSpacingMultiplier: Double
    public var showRubyAnnotations: Bool
    public var dailyTargetMinutes: Int
    public var streakDays: Int
    public var preferredAudience: AudienceLevel
    public var hasCompletedOnboarding: Bool

    public init(
        displayName: String = "探究者",
        themeFlavor: ThemeFlavor = .wasiSumi,
        appearancePreference: AppearancePreference = .system,
        bodyFontSize: Double = 16.0,
        lineSpacingMultiplier: Double = 1.6,
        showRubyAnnotations: Bool = true,
        dailyTargetMinutes: Int = 25,
        streakDays: Int = 6,
        preferredAudience: AudienceLevel = .highSchoolPeer,
        hasCompletedOnboarding: Bool = true
    ) {
        self.displayName = displayName
        self.themeFlavor = themeFlavor
        self.appearancePreference = appearancePreference
        self.bodyFontSize = bodyFontSize
        self.lineSpacingMultiplier = lineSpacingMultiplier
        self.showRubyAnnotations = showRubyAnnotations
        self.dailyTargetMinutes = dailyTargetMinutes
        self.streakDays = streakDays
        self.preferredAudience = preferredAudience
        self.hasCompletedOnboarding = hasCompletedOnboarding
    }
}
