import Foundation

/// 【职责说明】：为三眼照妖镜（用語逃げ・因果断層・境界脆弱）每条规则提供统一且不可变的评估上下文数据包。
/// 【设计模式】：参数对象模式 (Parameter Object) + 不可变上下文。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)，避免每条诊断规则各自重复调用分词器与扫描器。
public struct TripleFilterContext: Sendable {
    public let concept: ConceptUnit
    public let draftText: String
    public let audience: AudienceLevel
    public let readability: ReadabilityMetrics
    public let histogram: ScriptHistogram
    public let sentences: [JapaneseSentenceSegment]
    public let scanResult: CausalAndBoundaryScanResult
    public let detectedJargons: [JargonRewriteSuggestion]
    public let lexiconMatches: [LexiconMatchResult]
    public let disciplineProfile: DisciplineDiagnosticProfile

    /// 构建三眼照妖镜统一诊断输入上下文包。
    ///
    /// 【业务意图】：将预处理后的文本指标、断句列表、因果扫描结果、未释义术语与学科画像一次性打包注入各规则。
    /// 【边界条件】：所有字段均为只读值对象，保障三条诊断规则并发只读安全。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        concept: ConceptUnit,
        draftText: String,
        audience: AudienceLevel,
        readability: ReadabilityMetrics,
        histogram: ScriptHistogram,
        sentences: [JapaneseSentenceSegment],
        scanResult: CausalAndBoundaryScanResult,
        detectedJargons: [JargonRewriteSuggestion],
        lexiconMatches: [LexiconMatchResult],
        disciplineProfile: DisciplineDiagnosticProfile
    ) {
        self.concept = concept
        self.draftText = draftText
        self.audience = audience
        self.readability = readability
        self.histogram = histogram
        self.sentences = sentences
        self.scanResult = scanResult
        self.detectedJargons = detectedJargons
        self.lexiconMatches = lexiconMatches
        self.disciplineProfile = disciplineProfile
    }
}

/// 【职责说明】：单条三眼照妖镜诊断规则运行后的结构化维度评估结果。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct TripleFilterRuleOutput: Sendable, Hashable {
    public let category: GapCategory
    public let normalizedScore: Double
    public let gaps: [DetectedGap]
    public let satisfiedCheckpointIds: [UUID]
    public let diagnosticHighlights: [String]
    public let hasHardBlockingFailure: Bool

    /// 构建单条三眼诊断规则输出评估结果。
    ///
    /// 【业务意图】：承载维度标准化得分、定位到的认知漏洞列表、已打通检查点 ID 及 L2 硬阻断标志。
    /// 【边界条件】：`normalizedScore` 自动钳制在 `[0.0, 1.0]` 区间。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        category: GapCategory,
        normalizedScore: Double,
        gaps: [DetectedGap] = [],
        satisfiedCheckpointIds: [UUID] = [],
        diagnosticHighlights: [String] = [],
        hasHardBlockingFailure: Bool = false
    ) {
        self.category = category
        self.normalizedScore = min(1.0, max(0.0, normalizedScore))
        self.gaps = gaps
        self.satisfiedCheckpointIds = satisfiedCheckpointIds
        self.diagnosticHighlights = diagnosticHighlights
        self.hasHardBlockingFailure = hasHardBlockingFailure
    }
}

/// 【职责说明】：三眼照妖镜（用語逃げ・因果断層・境界脆弱）诊断规则插件抽象协议。
/// 【设计模式】：策略模式 (Strategy Interface) + 插件化规则架构 (Rule Pipeline)。
/// 【设计原则】：遵循开闭原则(OCP)与接口隔离原则(ISP)，新增或替换某一维度审查算法无需修改总调度引擎。
public protocol ITripleFilterRule: Sendable {
    /// 该规则对应的认知漏洞维度类别。
    var category: GapCategory { get }

    /// 针对传入的诊断上下文执行该维度的量化评分与精准漏洞定位。
    ///
    /// 【业务意图】：输出客观的维度得分（0.0~1.0）、漏洞清单及触发阻塞标志，为 L0-L3 总判定提供依据。
    /// 【边界条件】：草稿极短（< 15 字）或为空时应安全降级，返回明确引导缺口而非除零崩溃。
    /// 【副作用说明】：纯函数无副作用。
    func evaluate(context: TripleFilterContext) -> TripleFilterRuleOutput
}
