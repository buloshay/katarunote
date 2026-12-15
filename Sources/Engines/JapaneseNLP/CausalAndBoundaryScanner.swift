import Foundation

/// 【职责说明】：标识日语说明文中逻辑标志词所属的话语功能类别。
/// 【设计模式】：值对象枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum DiscourseMarkerCategory: String, Codable, CaseIterable, Sendable {
    /// 顺接因果推导（そのため、したがって、ゆえに、結果として、よって 等）。
    case forwardConsequence
    /// 逆溯理由说明（なぜなら、というのも、〜からだ、〜ためだ、背景には 等）。
    case backwardReason
    /// 作用机制桥梁（〜によって、〜を通じて、〜を引き起こす、〜につながる 等）。
    case mechanismBridge
    /// 换言归结（つまり、すなわち、言い換えると、要するに 等）。
    case synthesisConclusion
    /// 例外与前提限定（ただし、一方で、例外として、〜に限る、〜でない限り 等）。
    case exceptionLimitation
    /// 极限与成立失效边界（極端な場合、成り立たない、限界、前提が崩れると、破綻 等）。
    case extremeOrCollapse
    /// 权衡与反例代价（トレードオフ、逆効果、副作用、デメリット、背反 等）。
    case tradeOffContrast
    /// 日常比喻与具体例示（たとえば、〜に例えると、まるで〜のように、〜のようなもの 等）。
    case analogyIllustration
}

/// 【职责说明】：在日语文本中扫描到的单个话语逻辑标志词命中记录。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct DiscourseMarkerMatch: Identifiable, Hashable, Sendable {
    public let id: Int
    public let surface: String
    public let canonicalLabel: String
    public let category: DiscourseMarkerCategory
    public let weight: Double
    public let sentenceIndex: Int
    public let utf16Start: Int
    public let utf16Length: Int

    /// 构建单条日语话语逻辑标志词命中记录。
    ///
    /// 【业务意图】：记录命中标志词的表层形式、规范标签、逻辑分类、权重及句子/UTF-16 定位。
    /// 【边界条件】：`utf16Start >= 0` 且 `utf16Length > 0`。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        id: Int,
        surface: String,
        canonicalLabel: String,
        category: DiscourseMarkerCategory,
        weight: Double,
        sentenceIndex: Int,
        utf16Start: Int,
        utf16Length: Int
    ) {
        self.id = id
        self.surface = surface
        self.canonicalLabel = canonicalLabel
        self.category = category
        self.weight = weight
        self.sentenceIndex = sentenceIndex
        self.utf16Start = utf16Start
        self.utf16Length = utf16Length
    }
}

/// 【职责说明】：逐句级逻辑衔接诊断画像，标识该句是否具备因果桥、比喻接地或边界条件。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SentenceDiscourseProfile: Identifiable, Hashable, Sendable {
    public let id: Int
    public let sentence: JapaneseSentenceSegment
    public let hasCausalLink: Bool
    public let hasMechanismBridge: Bool
    public let hasBoundaryMarker: Bool
    public let hasAnalogyMarker: Bool
    public let isNakedAssertion: Bool

    /// 构建单句级话语逻辑衔接诊断画像。
    ///
    /// 【业务意图】：标记句子是否包含因果连接、机制桥、边界条件或生活比喻，以及是否为未连接因果的裸断言。
    /// 【边界条件】：短标题句（少于 14 个实质字符）不判为裸断言。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        id: Int,
        sentence: JapaneseSentenceSegment,
        hasCausalLink: Bool,
        hasMechanismBridge: Bool,
        hasBoundaryMarker: Bool,
        hasAnalogyMarker: Bool,
        isNakedAssertion: Bool
    ) {
        self.id = id
        self.sentence = sentence
        self.hasCausalLink = hasCausalLink
        self.hasMechanismBridge = hasMechanismBridge
        self.hasBoundaryMarker = hasBoundaryMarker
        self.hasAnalogyMarker = hasAnalogyMarker
        self.isNakedAssertion = isNakedAssertion
    }
}

/// 【职责说明】：日语文本因果连贯性、机制密度、边界完备性与比喻指标的全面扫描报告。
/// 【设计模式】：诊断结果聚合值对象 (Scan Report Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct CausalAndBoundaryScanResult: Hashable, Sendable {
    public let matches: [DiscourseMarkerMatch]
    public let sentenceProfiles: [SentenceDiscourseProfile]
    public let causalConnectorCount: Int
    public let mechanismBridgeCount: Int
    public let synthesisMarkerCount: Int
    public let boundaryMarkerCount: Int
    public let extremeCollapseMarkerCount: Int
    public let analogyMarkerCount: Int
    public let maxConsecutiveNakedAssertions: Int
    public let weakestCausalJumpSnippet: String
    public let distinctConnectorsUsed: [String]
    public let causalLinkDensity: Double

    /// 构建完整的因果连贯性与边界扫描诊断报告。
    ///
    /// 【业务意图】：汇总全篇各维度标志词计数、连续裸断言最长连击数、最弱断层句与因果密度。
    /// 【边界条件】：空文本或纯空白输入时全部数值默认为 0 且字符串字段为空。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        matches: [DiscourseMarkerMatch] = [],
        sentenceProfiles: [SentenceDiscourseProfile] = [],
        causalConnectorCount: Int = 0,
        mechanismBridgeCount: Int = 0,
        synthesisMarkerCount: Int = 0,
        boundaryMarkerCount: Int = 0,
        extremeCollapseMarkerCount: Int = 0,
        analogyMarkerCount: Int = 0,
        maxConsecutiveNakedAssertions: Int = 0,
        weakestCausalJumpSnippet: String = "",
        distinctConnectorsUsed: [String] = [],
        causalLinkDensity: Double = 0
    ) {
        self.matches = matches
        self.sentenceProfiles = sentenceProfiles
        self.causalConnectorCount = causalConnectorCount
        self.mechanismBridgeCount = mechanismBridgeCount
        self.synthesisMarkerCount = synthesisMarkerCount
        self.boundaryMarkerCount = boundaryMarkerCount
        self.extremeCollapseMarkerCount = extremeCollapseMarkerCount
        self.analogyMarkerCount = analogyMarkerCount
        self.maxConsecutiveNakedAssertions = maxConsecutiveNakedAssertions
        self.weakestCausalJumpSnippet = weakestCausalJumpSnippet
        self.distinctConnectorsUsed = distinctConnectorsUsed
        self.causalLinkDensity = causalLinkDensity
    }
}

/// 【职责说明】：扫描日语文本中的因果连接词、作用机制动词、反例极限边界词与日常比喻引导词，并诊断句子间的逻辑断层。
/// 【设计模式】：规则引擎 + 滑动模式扫描器 (Rule Scanner)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 并发安全规范（全部模式表不可变 `Sendable`）。
public final class CausalAndBoundaryScanner: Sendable {

    private struct PatternRule: Sendable {
        let pattern: String
        let canonicalLabel: String
        let category: DiscourseMarkerCategory
        let weight: Double
        let isRegex: Bool
    }

    private let compiledRules: [(rule: PatternRule, regex: NSRegularExpression?)]

    /// 初始化扫描器并预编译因果、机制、边界与比喻日语语言学模式库。
    ///
    /// 【业务意图】：一次性构建不可变正则与字面量扫描表，实现全文本快速多模式命中定位。
    /// 【边界条件】：正则编译异常安全降级为字面匹配，绝不因模式表崩溃。
    /// 【副作用说明】：无副作用。
    public init() {
        let rules: [PatternRule] = [
            // --- 1. 順接因果・帰結 ---
            PatternRule(pattern: "そのため", canonicalLabel: "そのため", category: .forwardConsequence, weight: 1.0, isRegex: false),
            PatternRule(pattern: "したがって", canonicalLabel: "したがって", category: .forwardConsequence, weight: 1.0, isRegex: false),
            PatternRule(pattern: "ゆえに", canonicalLabel: "ゆえに", category: .forwardConsequence, weight: 1.0, isRegex: false),
            PatternRule(pattern: "よって", canonicalLabel: "よって", category: .forwardConsequence, weight: 0.95, isRegex: false),
            PatternRule(pattern: "結果として", canonicalLabel: "結果として", category: .forwardConsequence, weight: 1.0, isRegex: false),
            PatternRule(pattern: "その結果", canonicalLabel: "その結果", category: .forwardConsequence, weight: 1.0, isRegex: false),
            PatternRule(pattern: "それにより", canonicalLabel: "それにより", category: .forwardConsequence, weight: 0.95, isRegex: false),
            PatternRule(pattern: "それによって", canonicalLabel: "それによって", category: .forwardConsequence, weight: 0.95, isRegex: false),
            PatternRule(pattern: "それゆえ", canonicalLabel: "それゆえ", category: .forwardConsequence, weight: 1.0, isRegex: false),
            PatternRule(pattern: "だからこそ", canonicalLabel: "だからこそ", category: .forwardConsequence, weight: 0.95, isRegex: false),
            PatternRule(pattern: "こうして", canonicalLabel: "こうして", category: .forwardConsequence, weight: 0.85, isRegex: false),
            PatternRule(pattern: "この結果", canonicalLabel: "この結果", category: .forwardConsequence, weight: 0.95, isRegex: false),
            PatternRule(pattern: "ひいては", canonicalLabel: "ひいては", category: .forwardConsequence, weight: 0.90, isRegex: false),
            PatternRule(pattern: "連鎖的に", canonicalLabel: "連鎖的に", category: .forwardConsequence, weight: 0.90, isRegex: false),
            PatternRule(pattern: "その結果として", canonicalLabel: "その結果として", category: .forwardConsequence, weight: 1.0, isRegex: false),

            // --- 2. 理由遡及 (なぜなら / 〜からだ / 〜ためだ) ---
            PatternRule(pattern: "なぜかというと", canonicalLabel: "なぜかというと", category: .backwardReason, weight: 1.0, isRegex: false),
            PatternRule(pattern: "なぜなら", canonicalLabel: "なぜなら", category: .backwardReason, weight: 1.0, isRegex: false),
            PatternRule(pattern: "というのも", canonicalLabel: "というのも", category: .backwardReason, weight: 0.95, isRegex: false),
            PatternRule(pattern: "理由は", canonicalLabel: "理由は", category: .backwardReason, weight: 0.90, isRegex: false),
            PatternRule(pattern: "背景には", canonicalLabel: "背景には", category: .backwardReason, weight: 0.90, isRegex: false),
            PatternRule(pattern: "原因は", canonicalLabel: "原因は", category: .backwardReason, weight: 0.90, isRegex: false),
            PatternRule(pattern: "ことから", canonicalLabel: "〜ことから", category: .backwardReason, weight: 0.85, isRegex: false),
            PatternRule(pattern: #"(?<!いつ)(?<!きょう)(?<!きのう)(?<!あした)(?<!あさって)(?<!らいしゅう)(?<!こんしゅう)(?<!せんしゅう)(?<=[うくぐすつぬぶむるいただん])(?:からだ(?=[。、！\n]|$)|からです|からである)|(?:ためだ|ためです|ためである|せいだ|せいです|せいである|おかげだ|おかげです|おかげである)"#, canonicalLabel: "〜からだ／ためだ", category: .backwardReason, weight: 0.90, isRegex: true),
            PatternRule(pattern: "ので[、, ]", canonicalLabel: "〜ので", category: .backwardReason, weight: 0.78, isRegex: true),
            PatternRule(pattern: "ため[、, ]", canonicalLabel: "〜ため", category: .backwardReason, weight: 0.85, isRegex: true),

            // --- 3. 作用機序・媒介ブリッジ (〜によって / 〜につながる / 〜を引き起こす) ---
            PatternRule(pattern: "によって", canonicalLabel: "〜によって", category: .mechanismBridge, weight: 0.90, isRegex: false),
            PatternRule(pattern: "により", canonicalLabel: "〜により", category: .mechanismBridge, weight: 0.85, isRegex: false),
            PatternRule(pattern: "を通じて", canonicalLabel: "〜を通じて", category: .mechanismBridge, weight: 0.85, isRegex: false),
            PatternRule(pattern: "を介して", canonicalLabel: "〜を介して", category: .mechanismBridge, weight: 0.88, isRegex: false),
            PatternRule(pattern: "が引き金になって", canonicalLabel: "〜が引き金になって", category: .mechanismBridge, weight: 0.95, isRegex: false),
            PatternRule(pattern: "を引き起こす", canonicalLabel: "〜を引き起こす", category: .mechanismBridge, weight: 0.90, isRegex: false),
            PatternRule(pattern: "につながる", canonicalLabel: "〜につながる", category: .mechanismBridge, weight: 0.88, isRegex: false),
            PatternRule(pattern: "を生み出す", canonicalLabel: "〜を生み出す", category: .mechanismBridge, weight: 0.85, isRegex: false),
            PatternRule(pattern: "をもたらす", canonicalLabel: "〜をもたらす", category: .mechanismBridge, weight: 0.85, isRegex: false),
            PatternRule(pattern: "が働くことで", canonicalLabel: "〜が働くことで", category: .mechanismBridge, weight: 0.92, isRegex: false),
            PatternRule(pattern: "の仕組みで", canonicalLabel: "〜の仕組みで", category: .mechanismBridge, weight: 0.90, isRegex: false),
            PatternRule(pattern: "すると[、, ]", canonicalLabel: "〜すると", category: .mechanismBridge, weight: 0.75, isRegex: true),
            PatternRule(pattern: "ことで[、, ]", canonicalLabel: "〜ことで", category: .mechanismBridge, weight: 0.82, isRegex: true),
            PatternRule(pattern: "と[、, ].*?(増え|減り|上が|下が|起き|防ぎ|防げ|崩れ|止まり)", canonicalLabel: "〜と（状態変化）", category: .mechanismBridge, weight: 0.80, isRegex: true),

            // --- 4. 換言・要約帰結 ---
            PatternRule(pattern: "言い換えると", canonicalLabel: "言い換えると", category: .synthesisConclusion, weight: 0.95, isRegex: false),
            PatternRule(pattern: "言い換えれば", canonicalLabel: "言い換えれば", category: .synthesisConclusion, weight: 0.95, isRegex: false),
            PatternRule(pattern: "平たく言えば", canonicalLabel: "平たく言えば", category: .synthesisConclusion, weight: 0.95, isRegex: false),
            PatternRule(pattern: "平たく言うと", canonicalLabel: "平たく言うと", category: .synthesisConclusion, weight: 0.95, isRegex: false),
            PatternRule(pattern: "かみ砕くと", canonicalLabel: "かみ砕くと", category: .synthesisConclusion, weight: 0.95, isRegex: false),
            PatternRule(pattern: "すなわち", canonicalLabel: "すなわち", category: .synthesisConclusion, weight: 0.90, isRegex: false),
            PatternRule(pattern: "要するに", canonicalLabel: "要するに", category: .synthesisConclusion, weight: 0.90, isRegex: false),
            PatternRule(pattern: "つまり", canonicalLabel: "つまり", category: .synthesisConclusion, weight: 0.92, isRegex: false),

            // --- 5. 例外・条件限定境界 ---
            PatternRule(pattern: "例外として", canonicalLabel: "例外として", category: .exceptionLimitation, weight: 1.0, isRegex: false),
            PatternRule(pattern: "例外的には", canonicalLabel: "例外的には", category: .exceptionLimitation, weight: 1.0, isRegex: false),
            PatternRule(pattern: "ただし", canonicalLabel: "ただし", category: .exceptionLimitation, weight: 1.0, isRegex: false),
            PatternRule(pattern: "一方で", canonicalLabel: "一方で", category: .exceptionLimitation, weight: 0.92, isRegex: false),
            PatternRule(pattern: "しかしながら", canonicalLabel: "しかしながら", category: .exceptionLimitation, weight: 0.90, isRegex: false),
            PatternRule(pattern: "しかし", canonicalLabel: "しかし", category: .exceptionLimitation, weight: 0.88, isRegex: false),
            PatternRule(pattern: "ところが", canonicalLabel: "ところが", category: .exceptionLimitation, weight: 0.90, isRegex: false),
            PatternRule(pattern: "反面", canonicalLabel: "反面", category: .exceptionLimitation, weight: 0.92, isRegex: false),
            PatternRule(pattern: "それに対して", canonicalLabel: "それに対して", category: .exceptionLimitation, weight: 0.90, isRegex: false),
            PatternRule(pattern: "でない限り", canonicalLabel: "〜でない限り", category: .exceptionLimitation, weight: 0.95, isRegex: false),
            PatternRule(pattern: "に限る", canonicalLabel: "〜に限る", category: .exceptionLimitation, weight: 0.92, isRegex: false),
            PatternRule(pattern: "を除き", canonicalLabel: "〜を除き", category: .exceptionLimitation, weight: 0.90, isRegex: false),
            PatternRule(pattern: "を除けば", canonicalLabel: "〜を除けば", category: .exceptionLimitation, weight: 0.90, isRegex: false),
            PatternRule(pattern: "を条件として", canonicalLabel: "〜を条件として", category: .exceptionLimitation, weight: 0.95, isRegex: false),

            // --- 6. 極端条件・成立崩壊・限界境界 ---
            PatternRule(pattern: "前提が崩れると", canonicalLabel: "前提が崩れると", category: .extremeOrCollapse, weight: 1.0, isRegex: false),
            PatternRule(pattern: "前提が崩れる", canonicalLabel: "前提が崩れる", category: .extremeOrCollapse, weight: 1.0, isRegex: false),
            PatternRule(pattern: "極端な場合", canonicalLabel: "極端な場合", category: .extremeOrCollapse, weight: 1.0, isRegex: false),
            PatternRule(pattern: "成り立たない", canonicalLabel: "成り立たない", category: .extremeOrCollapse, weight: 1.0, isRegex: false),
            PatternRule(pattern: "成立しない", canonicalLabel: "成立しない", category: .extremeOrCollapse, weight: 1.0, isRegex: false),
            PatternRule(pattern: "適用できない", canonicalLabel: "適用できない", category: .extremeOrCollapse, weight: 0.95, isRegex: false),
            PatternRule(pattern: "通用しない", canonicalLabel: "通用しない", category: .extremeOrCollapse, weight: 0.95, isRegex: false),
            PatternRule(pattern: "機能しない", canonicalLabel: "機能しない", category: .extremeOrCollapse, weight: 0.95, isRegex: false),
            PatternRule(pattern: "効かなくなる", canonicalLabel: "効かなくなる", category: .extremeOrCollapse, weight: 0.92, isRegex: false),
            PatternRule(pattern: "破綻する", canonicalLabel: "破綻する", category: .extremeOrCollapse, weight: 0.98, isRegex: false),
            PatternRule(pattern: "極限では", canonicalLabel: "極限では", category: .extremeOrCollapse, weight: 0.98, isRegex: false),
            PatternRule(pattern: "閾値を超えると", canonicalLabel: "閾値を超えると", category: .extremeOrCollapse, weight: 0.98, isRegex: false),
            PatternRule(pattern: "上限を超えると", canonicalLabel: "上限を超えると", category: .extremeOrCollapse, weight: 0.95, isRegex: false),
            PatternRule(pattern: "ゼロに近づく", canonicalLabel: "ゼロに近づく", category: .extremeOrCollapse, weight: 0.95, isRegex: false),
            PatternRule(pattern: "ゼロになると", canonicalLabel: "ゼロになると", category: .extremeOrCollapse, weight: 0.95, isRegex: false),
            PatternRule(pattern: "限界", canonicalLabel: "限界", category: .extremeOrCollapse, weight: 0.90, isRegex: false),
            PatternRule(pattern: "破綻", canonicalLabel: "破綻", category: .extremeOrCollapse, weight: 0.92, isRegex: false),
            PatternRule(pattern: "崩壊", canonicalLabel: "崩壊", category: .extremeOrCollapse, weight: 0.90, isRegex: false),
            PatternRule(pattern: "(過剰|飽和|枯渇|パンク|不足)(すると|になると|したとき)", canonicalLabel: "過剰・枯渇の極限", category: .extremeOrCollapse, weight: 0.92, isRegex: true),
            PatternRule(pattern: #"もし(?![かもし])[^。！？\n]{1,18}(?:なくな[るりれっ]|なけれ|なかったら|(?:成り立た|成立し|機能し|通用し|働か|動か|効か|足り|届か|保て|守れ|防げ|耐え|存在し|合致し)ない|ゼロ|０|切れ|壊れ|崩れ|失[わっ]|枯渇|パンク|破綻)"#, canonicalLabel: "仮定反例条件", category: .extremeOrCollapse, weight: 0.90, isRegex: true),

            // --- 7. トレードオフ・反面・逆効果 ---
            PatternRule(pattern: "トレードオフ", canonicalLabel: "トレードオフ", category: .tradeOffContrast, weight: 1.0, isRegex: false),
            PatternRule(pattern: "逆効果", canonicalLabel: "逆効果", category: .tradeOffContrast, weight: 0.95, isRegex: false),
            PatternRule(pattern: "裏目に出る", canonicalLabel: "裏目に出る", category: .tradeOffContrast, weight: 0.95, isRegex: false),
            PatternRule(pattern: "副作用として", canonicalLabel: "副作用として", category: .tradeOffContrast, weight: 0.92, isRegex: false),
            PatternRule(pattern: "デメリット", canonicalLabel: "デメリット", category: .tradeOffContrast, weight: 0.88, isRegex: false),
            PatternRule(pattern: "落とし穴", canonicalLabel: "落とし穴", category: .tradeOffContrast, weight: 0.90, isRegex: false),
            PatternRule(pattern: "背反", canonicalLabel: "背反", category: .tradeOffContrast, weight: 0.92, isRegex: false),
            PatternRule(pattern: "犠牲にして", canonicalLabel: "犠牲にして", category: .tradeOffContrast, weight: 0.90, isRegex: false),
            PatternRule(pattern: "弱点", canonicalLabel: "弱点", category: .tradeOffContrast, weight: 0.86, isRegex: false),

            // --- 8. 比喩・日常生活翻訳サイン ---
            PatternRule(pattern: "に例えると", canonicalLabel: "〜に例えると", category: .analogyIllustration, weight: 1.0, isRegex: false),
            PatternRule(pattern: "にたとえると", canonicalLabel: "〜にたとえると", category: .analogyIllustration, weight: 1.0, isRegex: false),
            PatternRule(pattern: "に見立てると", canonicalLabel: "〜に見立てると", category: .analogyIllustration, weight: 1.0, isRegex: false),
            PatternRule(pattern: "に置き換えると", canonicalLabel: "〜に置き換えると", category: .analogyIllustration, weight: 0.95, isRegex: false),
            PatternRule(pattern: "まるで.{1,20}のように", canonicalLabel: "まるで〜のように", category: .analogyIllustration, weight: 1.0, isRegex: true),
            PatternRule(pattern: "のようなもの", canonicalLabel: "〜のようなもの", category: .analogyIllustration, weight: 0.95, isRegex: false),
            PatternRule(pattern: "と同じように", canonicalLabel: "〜と同じように", category: .analogyIllustration, weight: 0.92, isRegex: false),
            PatternRule(pattern: "日常で言えば", canonicalLabel: "日常で言えば", category: .analogyIllustration, weight: 1.0, isRegex: false),
            PatternRule(pattern: "身近な例", canonicalLabel: "身近な例", category: .analogyIllustration, weight: 0.95, isRegex: false),
            PatternRule(pattern: "イメージとしては", canonicalLabel: "イメージとしては", category: .analogyIllustration, weight: 0.92, isRegex: false),
            PatternRule(pattern: "たとえば", canonicalLabel: "たとえば", category: .analogyIllustration, weight: 0.92, isRegex: false),
            PatternRule(pattern: "例えば", canonicalLabel: "例えば", category: .analogyIllustration, weight: 0.92, isRegex: false),
            PatternRule(pattern: "みたいな", canonicalLabel: "〜みたいな", category: .analogyIllustration, weight: 0.82, isRegex: false)
        ]

        // 長いルール優先でマッチさせ重複上書きを抑止
        let sortedRules = rules.sorted { lhs, rhs in
            if lhs.isRegex != rhs.isRegex { return !lhs.isRegex && rhs.isRegex }
            return lhs.pattern.count > rhs.pattern.count
        }

        self.compiledRules = sortedRules.map { rule in
            if rule.isRegex {
                let regex = try? NSRegularExpression(pattern: rule.pattern, options: [])
                return (rule, regex)
            }
            return (rule, nil)
        }
    }

    /// テキスト全体をスキャンして因果・メカニズム・境界・比喩指標と文ごとの論理連結密度を返す。
    ///
    /// 【业务意图】：定量检验讲稿是否用“なぜ／そのため／ただし／成り立たない”串起了因果与边界，并定位最长裸断言断层片段。
    /// 【边界条件】：
    /// 1. 空字符串或纯空白直接返回零值健康默认结构；
    /// 2. 已匹配字符范围按类别去重覆盖，避免 `それによって` 同时计入 `によって`；
    /// 3. 单句超过 1 个因果词只代表本句已连接，但总数真实反映全篇密度。
    /// 【副作用说明】：纯计算无副作用。
    public func scan(text: String) -> CausalAndBoundaryScanResult {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return CausalAndBoundaryScanResult()
        }

        let normalized = JapaneseScriptClassifier.normalizeTextForAnalysis(text)
        let sentences = JapaneseScriptClassifier.segmentSentences(in: normalized)
        let totalUTF16 = normalized.utf16.count
        let nsText = normalized as NSString

        // カテゴリ別・範囲重複を避けつつスキャン（因果系と境界系で別々に占有管理し重なりを正しく許容）
        var occupiedRanges: [(start: Int, end: Int, category: DiscourseMarkerCategory)] = []
        var rawMatches: [(surface: String, label: String, category: DiscourseMarkerCategory, weight: Double, start: Int, length: Int)] = []

        func isOverlapping(start: Int, length: Int, category: DiscourseMarkerCategory) -> Bool {
            let end = start + length
            for item in occupiedRanges {
                if item.category == category || sameBroadGroup(item.category, category) {
                    if max(start, item.start) < min(end, item.end) {
                        return true
                    }
                }
            }
            return false
        }

        for entry in compiledRules {
            if let regex = entry.regex {
                let matches = regex.matches(in: normalized, options: [], range: NSRange(location: 0, length: totalUTF16))
                for m in matches {
                    let r = m.range
                    guard r.location != NSNotFound, r.length > 0, r.location + r.length <= totalUTF16 else { continue }
                    if !isOverlapping(start: r.location, length: r.length, category: entry.rule.category) {
                        let surface = nsText.substring(with: r)
                        occupiedRanges.append((r.location, r.location + r.length, entry.rule.category))
                        rawMatches.append((surface, entry.rule.canonicalLabel, entry.rule.category, entry.rule.weight, r.location, r.length))
                    }
                }
            } else {
                var searchFrom = 0
                while searchFrom < totalUTF16 {
                    let searchRange = NSRange(location: searchFrom, length: totalUTF16 - searchFrom)
                    let found = nsText.range(of: entry.rule.pattern, options: [], range: searchRange)
                    guard found.location != NSNotFound, found.length > 0 else { break }

                    if !isOverlapping(start: found.location, length: found.length, category: entry.rule.category) {
                        let surface = nsText.substring(with: found)
                        occupiedRanges.append((found.location, found.location + found.length, entry.rule.category))
                        rawMatches.append((surface, entry.rule.canonicalLabel, entry.rule.category, entry.rule.weight, found.location, found.length))
                    }
                    searchFrom = found.location + found.length
                }
            }
        }

        rawMatches.sort { $0.start < $1.start }

        // センテンス番号へマッピング
        var structuredMatches: [DiscourseMarkerMatch] = []
        structuredMatches.reserveCapacity(rawMatches.count)

        for (idx, m) in rawMatches.enumerated() {
            let sentenceIdx = sentenceIndex(forUTF16Offset: m.start, in: sentences)
            structuredMatches.append(
                DiscourseMarkerMatch(
                    id: idx,
                    surface: m.surface,
                    canonicalLabel: m.label,
                    category: m.category,
                    weight: m.weight,
                    sentenceIndex: sentenceIdx,
                    utf16Start: m.start,
                    utf16Length: m.length
                )
            )
        }

        // 各文の談話連結プロファイルを構築
        var sentenceProfiles: [SentenceDiscourseProfile] = []
        var currentStreak = 0
        var maxStreak = 0
        var currentStreakIndices: [Int] = []
        var longestStreakIndices: [Int] = []

        for s in sentences {
            let sMatches = structuredMatches.filter { $0.sentenceIndex == s.id }
            let hasCausal = sMatches.contains {
                $0.category == .forwardConsequence || $0.category == .backwardReason || $0.category == .synthesisConclusion
            }
            let hasMechanism = sMatches.contains { $0.category == .mechanismBridge }
            let hasBoundary = sMatches.contains {
                $0.category == .exceptionLimitation || $0.category == .extremeOrCollapse || $0.category == .tradeOffContrast
            }
            let hasAnalogy = sMatches.contains { $0.category == .analogyIllustration }

            // 実質15文字未満の見出し・短い導入文は裸断言連鎖ペナルティから外し、15文字以上で一切論理接続がない文を裸断言とみなす
            let isShortIntro = s.contentCharacterCount < 14
            let hasAnyDiscourseLink = hasCausal || hasMechanism || hasBoundary || hasAnalogy
            let isNaked = !isShortIntro && !hasAnyDiscourseLink

            sentenceProfiles.append(
                SentenceDiscourseProfile(
                    id: s.id,
                    sentence: s,
                    hasCausalLink: hasCausal,
                    hasMechanismBridge: hasMechanism,
                    hasBoundaryMarker: hasBoundary,
                    hasAnalogyMarker: hasAnalogy,
                    isNakedAssertion: isNaked
                )
            )

            if isNaked {
                currentStreak += 1
                currentStreakIndices.append(s.id)
                if currentStreak > maxStreak {
                    maxStreak = currentStreak
                    longestStreakIndices = currentStreakIndices
                }
            } else {
                currentStreak = 0
                currentStreakIndices.removeAll()
            }
        }

        // 最も因果の飛躍が目立つ箇所（最長裸断言ブロック先頭または最初の非連結文）を抜粋
        let weakestSnippet: String
        if let firstNakedIdx = longestStreakIndices.first, firstNakedIdx < sentences.count {
            weakestSnippet = sentences[firstNakedIdx].trimmedText
        } else if let anyNaked = sentenceProfiles.first(where: { $0.isNakedAssertion }) {
            weakestSnippet = anyNaked.sentence.trimmedText
        } else {
            weakestSnippet = ""
        }

        let causalCount = structuredMatches.filter {
            $0.category == .forwardConsequence || $0.category == .backwardReason || $0.category == .synthesisConclusion
        }.count
        let mechanismCount = structuredMatches.filter { $0.category == .mechanismBridge }.count
        let synthesisCount = structuredMatches.filter { $0.category == .synthesisConclusion }.count
        let boundaryCount = structuredMatches.filter {
            $0.category == .exceptionLimitation || $0.category == .extremeOrCollapse || $0.category == .tradeOffContrast
        }.count
        let extremeCount = structuredMatches.filter { $0.category == .extremeOrCollapse }.count
        let analogyCount = structuredMatches.filter { $0.category == .analogyIllustration }.count

        var seenLabels: Set<String> = []
        var distinctLabels: [String] = []
        for match in structuredMatches {
            if !seenLabels.contains(match.canonicalLabel) {
                seenLabels.insert(match.canonicalLabel)
                distinctLabels.append(match.canonicalLabel)
            }
        }

        let meaningfulSentences = max(1, sentences.filter { $0.contentCharacterCount >= 8 }.count)
        let linkedSentences = sentenceProfiles.filter { $0.hasCausalLink || $0.hasMechanismBridge }.count
        let density = sentences.isEmpty ? 0 : Double(linkedSentences) / Double(meaningfulSentences)

        return CausalAndBoundaryScanResult(
            matches: structuredMatches,
            sentenceProfiles: sentenceProfiles,
            causalConnectorCount: causalCount,
            mechanismBridgeCount: mechanismCount,
            synthesisMarkerCount: synthesisCount,
            boundaryMarkerCount: boundaryCount,
            extremeCollapseMarkerCount: extremeCount,
            analogyMarkerCount: analogyCount,
            maxConsecutiveNakedAssertions: maxStreak,
            weakestCausalJumpSnippet: weakestSnippet,
            distinctConnectorsUsed: distinctLabels,
            causalLinkDensity: min(1.0, density)
        )
    }

    private func sameBroadGroup(_ lhs: DiscourseMarkerCategory, _ rhs: DiscourseMarkerCategory) -> Bool {
        func group(_ c: DiscourseMarkerCategory) -> Int {
            switch c {
            case .forwardConsequence, .backwardReason, .mechanismBridge, .synthesisConclusion:
                return 0
            case .exceptionLimitation, .extremeOrCollapse, .tradeOffContrast:
                return 1
            case .analogyIllustration:
                return 2
            }
        }
        return group(lhs) == group(rhs)
    }

    private func sentenceIndex(forUTF16Offset offset: Int, in sentences: [JapaneseSentenceSegment]) -> Int {
        for s in sentences {
            if offset >= s.utf16Start && offset < s.utf16Start + s.utf16Length {
                return s.id
            }
        }
        return max(0, sentences.count - 1)
    }
}
