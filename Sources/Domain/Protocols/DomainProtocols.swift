import Foundation

/// 【职责说明】：离线日语文本语言学分析器接口（词性、复合汉语、片假名、汉字率与连接词识别）。
/// 【设计模式】：策略模式接口 (Strategy Interface)。
/// 【设计原则】：遵循接口隔离原则(ISP)与依赖倒置原则(DIP)，领域与 UI 仅依赖此抽象。
public protocol IJapaneseTextAnalyzer: Sendable {
    /// 分析指定日语文本在目标听众下的语言学可读性指标。
    ///
    /// 【业务意图】：定量计算日语文本汉字率、句子复杂度与逻辑标志词覆盖。
    /// 【边界条件】：空字符串返回全部为零的健康默认结构体，不可除以零。
    /// 【副作用说明】：纯函数无副作用。
    func analyzeReadability(text: String, audience: AudienceLevel) -> ReadabilityMetrics

    /// 检测文本中尚未转换为通俗日语的専門用語与复合汉语并给出平易替换建议。
    ///
    /// 【业务意图】：为费曼编辑器的实时波浪划线和“用語逃げ”诊断提供结构化依据。
    /// 【边界条件】：若文本无术语返回空数组；保持各条目的字符索引有效不越界。
    /// 【副作用说明】：纯函数无副作用。
    func detectJargonTerms(in text: String, discipline: StudyDiscipline) -> [JargonRewriteSuggestion]

    /// 计算两个修订版本之间的核心术语减少量与平易化演进摘要。
    ///
    /// 【业务意图】：驱动“初稿 vs 推敲稿”并排对比界面的定量变化提示。
    /// 【边界条件】：版本任意一方为空时稳健处理。
    /// 【副作用说明】：纯函数无副作用。
    func compareRevisions(older: String, newer: String, discipline: StudyDiscipline) -> RevisionComparisonResult
}

/// 【职责说明】：两版草稿对比的量化摘要结构。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RevisionComparisonResult: Sendable, Hashable {
    public let olderJargonCount: Int
    public let newerJargonCount: Int
    public let resolvedTerms: [String]
    public let introducedConnectors: [String]
    public let clarityDelta: Double

    public init(
        olderJargonCount: Int,
        newerJargonCount: Int,
        resolvedTerms: [String],
        introducedConnectors: [String],
        clarityDelta: Double
    ) {
        self.olderJargonCount = olderJargonCount
        self.newerJargonCount = newerJargonCount
        self.resolvedTerms = resolvedTerms
        self.introducedConnectors = introducedConnectors
        self.clarityDelta = clarityDelta
    }
}

/// 【职责说明】：费曼三眼照妖镜（用語逃げ・因果断層・境界脆弱）诊断引擎接口。
/// 【设计模式】：策略模式 (Strategy)。
/// 【设计原则】：遵循接口隔离原则(ISP)与开闭原则(OCP)。
public protocol IFeynmanTripleFilter: Sendable {
    /// 对给定概念与用户的费曼解释文本执行三眼审查并生成完整诊断报告。
    ///
    /// 【业务意图】：准确识别专业名词逃避、因果跳跃与极端边界缺失，客观评定 L0-L3 掌握等级。
    /// 【边界条件】：草稿过短（< 15 字）时明确归类为未达标并给出引导提示。
    /// 【副作用说明】：纯计算无持久层副作用。
    func evaluate(concept: ConceptUnit, draftText: String, audience: AudienceLevel) -> GapDiagnosticReport
}

/// 【职责说明】：Ethan Mollick 三级渐进苏格拉底追问与即时释惑教练接口。
/// 【设计模式】：策略模式 (Strategy)。
/// 【设计原则】：遵循接口隔离原则(ISP)。
public protocol ISocraticCoach: Sendable {
    /// 基于概念与最新诊断报告生成下一条指定阶梯的苏格拉底提问。
    ///
    /// 【业务意图】：保证每次有且仅有一道聚焦核心漏洞的单步追问，防止问题连环轰炸。
    /// 【边界条件】：无漏洞时生成边界迁徙高阶题。
    /// 【副作用说明】：纯计算无副作用。
    func nextPrompt(for concept: ConceptUnit, report: GapDiagnosticReport, tier: ScaffoldingTier) -> SocraticPrompt

    /// 评估用户针对苏格拉底提问提交的回答，并决定升级脚手架或直接释惑。
    ///
    /// 【业务意图】：贯彻“不死扣答案”的即时释惑协议，当用户表示不懂时直接讲透因果机制并附低门槛小题。
    /// 【边界条件】：识别「わからない」「教えて」「答え」等日语求助信号立即触发即时释惑。
    /// 【副作用说明】：纯计算无副作用。
    func evaluateDialogueResponse(_ response: String, prompt: SocraticPrompt, discipline: StudyDiscipline) -> SocraticEvaluationOutcome
}

/// 【职责说明】：苏格拉底对话评估输出结果。
/// 【设计模式】：数据传输对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SocraticEvaluationOutcome: Sendable, Hashable {
    public let passed: Bool
    public let didTriggerInstantReveal: Bool
    public let feedbackText: String
    public let nextRecommendedTier: ScaffoldingTier
    public let masteryBoost: Int

    public init(
        passed: Bool,
        didTriggerInstantReveal: Bool,
        feedbackText: String,
        nextRecommendedTier: ScaffoldingTier,
        masteryBoost: Int
    ) {
        self.passed = passed
        self.didTriggerInstantReveal = didTriggerInstantReveal
        self.feedbackText = feedbackText
        self.nextRecommendedTier = nextRecommendedTier
        self.masteryBoost = masteryBoost
    }
}

/// 【职责说明】：2D 概念图谱布局引擎协议。
/// 【设计模式】：策略模式 (Strategy)。
/// 【设计原则】：遵循开闭原则(OCP)与接口隔离原则(ISP)。
public protocol IGraphLayoutEngine: Sendable {
    /// 根据指定模式计算图谱中非固定节点的优化坐标。
    ///
    /// 【业务意图】：在力学均衡、因果层次与放射导图间无缝切换，保证卡片不重叠且可读性高。
    /// 【边界条件】：图谱为空或仅单节点时安全返回；被标记 `isPinnedPosition` 的节点保持原坐标不变。
    /// 【副作用说明】：返回更新位置后的新 `ConceptGraph` 值副本。
    func applyLayout(to graph: ConceptGraph, mode: GraphLayoutMode, canvasSize: GraphCanvasSize) -> ConceptGraph
}

/// 【职责说明】：与 UI 框架解耦的纯值 2D 图谱画布尺寸结构。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循依赖倒置原则(DIP)，Domain 层不直接依赖 CoreGraphics `CGSize`。
public struct GraphCanvasSize: Sendable, Hashable, Codable {
    public let width: Double
    public let height: Double

    public init(width: Double, height: Double) {
        self.width = max(320, width)
        self.height = max(320, height)
    }
}

/// 【职责说明】：图谱拓扑与完整度分析接口（环检测、孤立节点、根因提取、盲点密度）。
/// 【设计模式】：分析服务接口。
/// 【设计原则】：遵循接口隔离原则(ISP)。
public protocol IGraphTopologyAnalyzer: Sendable {
    /// 检测有向因果链是否存在循环论证并返回拓扑总结。
    func analyzeTopology(graph: ConceptGraph) -> GraphTopologySummary
}

/// 【职责说明】：图谱拓扑分析结构化摘要。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct GraphTopologySummary: Sendable, Hashable {
    public let hasCycle: Bool
    public let cyclicNodeIds: [UUID]
    public let isolatedNodeIds: [UUID]
    public let rootCauseNodeIds: [UUID]
    public let averageDegree: Double
    public let structuralIntegrityScore: Double

    public init(
        hasCycle: Bool,
        cyclicNodeIds: [UUID],
        isolatedNodeIds: [UUID],
        rootCauseNodeIds: [UUID],
        averageDegree: Double,
        structuralIntegrityScore: Double
    ) {
        self.hasCycle = hasCycle
        self.cyclicNodeIds = cyclicNodeIds
        self.isolatedNodeIds = isolatedNodeIds
        self.rootCauseNodeIds = rootCauseNodeIds
        self.averageDegree = averageDegree
        self.structuralIntegrityScore = structuralIntegrityScore
    }
}

/// 【职责说明】：结合费曼掌握度调制的 FSRS-5 间隔重复调度算法接口。
/// 【设计模式】：策略模式 (Strategy)。
/// 【设计原则】：遵循接口隔离原则(ISP)。
public protocol IFSRSScheduler: Sendable {
    /// 根据复习评分与当前概念费曼掌握等级调度下一次复习日期与稳定度。
    func schedule(card: ReviewCard, rating: ReviewRating, mastery: MasteryLevel, at date: Date) -> ReviewCard

    /// 计算未来指定天数的复习负荷预测。
    func forecastWorkload(cards: [ReviewCard], days: Int, from startDate: Date) -> [DailyForecastPoint]

    /// 计算自上次复习起经过指定天数后的记忆提取概率 R（0.0 ~ 1.0）。
    func retrievability(stability: Double, elapsedDays: Double) -> Double
}

/// 【职责说明】：口述讲解录音与日语语速/停顿分析服务接口（支持模拟器无麦降级）。
/// 【设计模式】：适配器与里氏替换接口 (Adapter + LSP)。
/// 【设计原则】：遵循里氏替换原则(LSP)与依赖倒置原则(DIP)。
public protocol ISpeechCoachingService: Sendable {
    /// 检查并请求或模拟本地录制状态。
    func prepareAuthorizationStatus() async -> SpeechEngineAvailability
    /// 开始一次 60 秒费曼口述录制。
    func startSession(conceptId: UUID) async throws
    /// 停止录制并生成包含波形采样与犹豫停顿标记的分析结果。
    func finishSession(conceptId: UUID, manualTranscriptOverride: String?) async throws -> OralSession
    /// 返回实时振幅样本（0.0 ~ 1.0）。
    func currentNormalizedAmplitude() async -> Double
}

/// 【职责说明】：语音引擎在真机与无头模拟器下的可用性状态。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum SpeechEngineAvailability: String, Sendable {
    case hardwareReady
    case simulatorAcousticFallback
    case permissionDenied
}

/// 【职责说明】：统一概念与图谱持久化仓库抽象接口。
/// 【设计模式】：仓库模式 (Repository)。
/// 【设计原则】：遵循依赖倒置原则(DIP)，上层用例不感知 SwiftData 实现细节。
@MainActor
public protocol IConceptRepository: AnyObject {
    func bootstrapSeedDataIfNeeded() throws
    func fetchDecks() throws -> [StudyDeck]
    func fetchConcepts(in deckId: UUID?) throws -> [ConceptUnit]
    func fetchConcept(id: UUID) throws -> ConceptUnit?
    func saveConcept(_ concept: ConceptUnit) throws
    func createConcept(_ concept: ConceptUnit) throws
    func deleteConcept(id: UUID) throws
    func fetchGraph(for deckId: UUID) throws -> ConceptGraph?
    func saveGraph(_ graph: ConceptGraph) throws
    func fetchReviewCards() throws -> [ReviewCard]
    func saveReviewCard(_ card: ReviewCard) throws
    func appendReviewLog(_ log: ReviewLog) throws
    func fetchReviewLogs(limit: Int) throws -> [ReviewLog]
    func fetchProfile() throws -> LearnerProfile
    func saveProfile(_ profile: LearnerProfile) throws
    func searchConcepts(query: String) throws -> [ConceptUnit]
    func exportBackupJSON() throws -> Data
    func restoreBackupJSON(_ data: Data) throws
}

/// 【职责说明】：跨平台物理触觉反馈引擎接口。
/// 【设计模式】：策略接口 (Strategy)。
/// 【设计原则】：遵循接口隔离原则(ISP)与里氏替换原则(LSP)。
@MainActor
public protocol IHapticFeedbackEngine: AnyObject {
    func triggerNodeSnap()
    func triggerStageAdvance()
    func triggerGapAlert()
    func triggerMasterySeal()
    func triggerSoftSelection()
}

/// 【职责说明】：支持多种格式导出（Markdown / HTML / PDF / Anki TSV / JSON）的导出服务接口。
/// 【设计模式】：策略模式 (Strategy)。
/// 【设计原则】：遵循开闭原则(OCP)与接口隔离原则(ISP)。
public protocol IDocumentExporter: Sendable {
    func exportMarkdown(concept: ConceptUnit, report: GapDiagnosticReport?) -> String
    func exportHTML(concept: ConceptUnit, report: GapDiagnosticReport?, darkAppearance: Bool) -> String
    func exportPDFData(concept: ConceptUnit, report: GapDiagnosticReport?) -> Data
    func exportAnkiTSV(concepts: [ConceptUnit]) -> String
}

/// 【职责说明】：领域事件总线抽象协议。
/// 【设计模式】：观察者模式 / 发布订阅 (Observer / PubSub)。
/// 【设计原则】：遵循迪米特法则(LoD)与依赖倒置原则(DIP)。
@MainActor
public protocol IDomainEventBus: AnyObject {
    func publish(_ event: DomainEvent)
    func subscribe(_ handler: @escaping @MainActor (DomainEvent) -> Void) -> UUID
    func unsubscribe(_ token: UUID)
}
