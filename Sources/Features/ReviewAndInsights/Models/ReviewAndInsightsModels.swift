import Foundation

/// 【职责说明】：复盘与洞察工作台的顶层双工作台标签枚举（理解度テスト vs 記憶・習得インサイト）。
/// 【设计模式】：视图工作台分段策略枚举。
/// 【设计原则】：遵循单一职责原则(SRP)与 100% 原生日语体验红线。
public enum ReviewWorkspaceTab: String, CaseIterable, Identifiable, Sendable {
    /// 理解度テスト（復習アリーナ）：白紙ゼロ再現・欠損図解の補完・境界反例テスト。
    case arena
    /// 記憶・習得インサイト（統計）：FSRS 30日忘却曲線・負荷予測・6学科分布・熱力図・沼ハマり救済。
    case insights

    public var id: String { rawValue }

    /// 地道日语页签主标题。
    public var japaneseTitle: String {
        switch self {
        case .arena: return "理解度テスト（復習アリーナ）"
        case .insights: return "記憶・習得インサイト（統計）"
        }
    }

    /// 紧凑屏幕适配短标题。
    public var compactJapaneseTitle: String {
        switch self {
        case .arena: return "復習アリーナ"
        case .insights: return "記憶インサイト"
        }
    }

    /// SF Symbols 图标名。
    public var symbolName: String {
        switch self {
        case .arena: return "flame.circle.fill"
        case .insights: return "chart.xyaxis.line"
        }
    }
}

/// 【职责说明】：记忆忘却曲线图表的展示模式切换枚举。
/// 【设计模式】：图表模式策略键。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum ForgettingCurveViewMode: String, CaseIterable, Identifiable, Sendable {
    /// 单个概念的 30 日功率衰减轨迹与黄金复习窗口带。
    case selectedConcept
    /// 若今日分别采取「再挑戦／あいまい／説明できた／完璧」四种评分后 30 日曲线对比。
    case comparativeRatings
    /// 全体知识卡池平均保持率 30 日自然衰退汇总。
    case deckAggregate

    public var id: String { rawValue }

    /// 地道日语模式名称。
    public var japaneseTitle: String {
        switch self {
        case .selectedConcept: return "個別30日曲線"
        case .comparativeRatings: return "4評価分岐予測"
        case .deckAggregate: return "全体記憶推移"
        }
    }
}

/// 【职责说明】：未来 30 天复习负荷预测面板的三视角分析切换枚举。
/// 【设计模式】：图表视角枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum WorkloadForecastViewMode: String, CaseIterable, Identifiable, Sendable {
    /// 每日到期复盘卡片柱状负荷预测。
    case dailyLoad30Days
    /// 目标保持率（80%〜94%）与每日复习投入时间权衡曲线。
    case retentionTradeoff
    /// 指定资格考试日之前的考场保持率模拟与高危补强清单。
    case examSimulation

    public var id: String { rawValue }

    /// 地道日语标题。
    public var japaneseTitle: String {
        switch self {
        case .dailyLoad30Days: return "30日負荷予測"
        case .retentionTradeoff: return "保持率と負荷"
        case .examSimulation: return "試験日シミュレーション"
        }
    }
}

/// 【职责说明】：用于 Swift Charts 6 大学科 × L0–L3 掌握度堆叠分布图的单段数据点。
/// 【设计模式】：图表视图只读模型 (Chart Projection DTO)。
/// 【设计原则】：遵循单一职责原则(SRP)与 `Sendable` 并发安全契约。
public struct DisciplineChartSegment: Identifiable, Hashable, Sendable {
    public var id: String { "\(discipline.rawValue)-\(masteryLevel.rawValue)" }
    public let discipline: StudyDiscipline
    public let disciplineShortLabel: String
    public let masteryLevel: MasteryLevel
    public let conceptCount: Int

    /// 初始化单学科单掌握等级图元分段。
    ///
    /// 【业务意图】：将多维学科统计展平为 `Swift Charts` `BarMark` 可直接堆叠绑定的扁平序列。
    /// 【边界条件】：概念数为负数时钳位为 `0`。
    /// 【副作用说明】：纯不可变值构造，无副作用。
    public init(
        discipline: StudyDiscipline,
        masteryLevel: MasteryLevel,
        conceptCount: Int
    ) {
        self.discipline = discipline
        self.disciplineShortLabel = discipline.shortJapaneseTitle
        self.masteryLevel = masteryLevel
        self.conceptCount = max(0, conceptCount)
    }
}

/// 【职责说明】：用于对比 FSRS 4 档模拟未来保持率曲面的带系列标识图表数据点。
/// 【设计模式】：图表序列点值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ComparativeCurveSeriesPoint: Identifiable, Hashable, Sendable {
    public var id: String { "\(seriesId)-\(dayOffset)" }
    public let seriesId: String
    public let seriesJapaneseLabel: String
    public let dayOffset: Double
    public let date: Date
    public let retentionPercent: Double
    public let isBaseline: Bool
    public let rating: ReviewRating?

    /// 初始化对比曲面的单点记录。
    ///
    /// 【业务意图】：方便在同一个 Swift Charts `Chart` 中通过 `foregroundStyle(by:)` 渲染多条保持率推演曲线。
    /// 【边界条件】：`retentionPercent` 钳制于 `0.0...100.0`。
    /// 【副作用说明】：纯值对象构造。
    public init(
        seriesId: String,
        seriesJapaneseLabel: String,
        dayOffset: Double,
        date: Date,
        retrievability: Double,
        isBaseline: Bool,
        rating: ReviewRating?
    ) {
        self.seriesId = seriesId
        self.seriesJapaneseLabel = seriesJapaneseLabel
        self.dayOffset = dayOffset
        self.date = date
        self.retentionPercent = min(100.0, max(0.0, retrievability * 100.0))
        self.isBaseline = isBaseline
        self.rating = rating
    }
}

/// 【职责说明】：尚不构成严重“沼ハマり（Leech）”但值得重点留意的观察名单概念条目。
/// 【设计模式】：轻量诊断值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct LeechWatchCandidate: Identifiable, Hashable, Sendable {
    public var id: UUID { conceptId }
    public let conceptId: UUID
    public let conceptTitle: String
    public let discipline: StudyDiscipline
    public let masteryLevel: MasteryLevel
    public let reps: Int
    public let lapses: Int
    public let reasonJapanese: String
}

/// 【职责说明】：境界与反例测试（Boundary & Counterexample Test）对用户自主推理文本的定量评价结果。
/// 【设计模式】：评测结果值对象 (Verification Result)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct BoundaryVerificationResult: Hashable, Sendable {
    public let score: Double
    public let detectedBoundaryConnectors: [String]
    public let matchedReferenceTerms: [String]
    public let missingReferenceTerms: [String]
    public let hasCausalBacking: Bool
    public let recommendedRating: ReviewRating
    public let japaneseEvaluationSummary: String
    public let actionableTip: String

    /// 构建边界推理评测报告。
    ///
    /// 【业务意图】：将用户的自由日语表述量化为可信的覆盖度、连接词密度与推荐 FSRS 评级。
    /// 【边界条件】：评分钳位在 `0.0...100.0`。
    /// 【副作用说明】：纯不可变值构造，无副作用。
    public init(
        score: Double,
        detectedBoundaryConnectors: [String],
        matchedReferenceTerms: [String],
        missingReferenceTerms: [String],
        hasCausalBacking: Bool,
        recommendedRating: ReviewRating,
        japaneseEvaluationSummary: String,
        actionableTip: String
    ) {
        self.score = min(100.0, max(0.0, score))
        self.detectedBoundaryConnectors = detectedBoundaryConnectors
        self.matchedReferenceTerms = matchedReferenceTerms
        self.missingReferenceTerms = missingReferenceTerms
        self.hasCausalBacking = hasCausalBacking
        self.recommendedRating = recommendedRating
        self.japaneseEvaluationSummary = japaneseEvaluationSummary
        self.actionableTip = actionableTip
    }
}

/// 【职责说明】：基于 `CausalAndBoundaryScanner` 与日语词元提取算法实现的「境界・反例テスト」自主推演校验引擎。
/// 【设计模式】：策略验证器 (Stateless Domain Verifier)。
/// 【设计原则】：遵循单一职责原则(SRP)与代码复用原则(DRY)，直接复用语言学引擎不重造轮子。
public struct BoundaryResponseVerifier: Sendable {
    private let scanner: CausalAndBoundaryScanner
    private let tokenizer: JapaneseTokenizerEngine

    /// 初始化边界推理校验引擎。
    ///
    /// 【业务意图】：注入复用已编译正则表达式的 `CausalAndBoundaryScanner` 与词元提取器。
    /// 【边界条件】：无可变状态，可跨并发域安全共享。
    /// 【副作用说明】：无副作用。
    public init(
        scanner: CausalAndBoundaryScanner = CausalAndBoundaryScanner(),
        tokenizer: JapaneseTokenizerEngine = JapaneseTokenizerEngine()
    ) {
        self.scanner = scanner
        self.tokenizer = tokenizer
    }

    /// 评估用户在揭晓参考答案前自主写下的边界失效假设与反例推演文本。
    ///
    /// 【业务意图】：判断用户是否真正说清了「前提条件が崩れると何が起きるか」以及核心限定语是否命中原典边界。
    /// 【边界条件】：
    /// 1. 文本不足 10 字或空白直接判定需要重练（`.again`）并给出日语起步模板。
    /// 2. 自动合并 `concept.boundaryCounterexample` 与 `concept.analogies.map(\.breakingBoundary)` 提取关键参照词根。
    /// 【副作用说明】：纯函数无副作用。
    public func evaluateHypothesis(
        _ userText: String,
        for concept: ConceptUnit
    ) -> BoundaryVerificationResult {
        let trimmed = userText.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanUser = JapaneseScriptClassifier.stripMarkdownDecorations(
            from: JapaneseScriptClassifier.stripRubyAnnotations(from: trimmed).plainText
        )
        let charCount = cleanUser.filter { !$0.isWhitespace && !$0.isNewline }.count

        if charCount < 10 {
            return BoundaryVerificationResult(
                score: 8.0,
                detectedBoundaryConnectors: [],
                matchedReferenceTerms: [],
                missingReferenceTerms: extractReferenceKeywords(for: concept),
                hasCausalBacking: false,
                recommendedRating: .again,
                japaneseEvaluationSummary: "記述が短すぎるため境界条件を判定できませんでした。まずは「どの前提が欠けると成り立たなくなるか」を1〜2文で書いてみましょう。",
                actionableTip: "例：「ただし〜の条件を満たさない場合、逆の現象が起きて破綻する」のように条件語を入れてみましょう。"
            )
        }

        let scan = scanner.scan(text: cleanUser)
        let boundaryConnectors = Array(
            Set(
                scan.matches
                    .filter {
                        $0.category == .exceptionLimitation ||
                        $0.category == .extremeOrCollapse ||
                        $0.category == .tradeOffContrast
                    }
                    .map(\.canonicalLabel)
            )
        ).sorted()

        let hasCausal = (scan.causalConnectorCount + scan.mechanismBridgeCount) > 0
        let referenceTerms = extractReferenceKeywords(for: concept)
        let normalizedUser = JapaneseScriptClassifier.normalizeTextForAnalysis(cleanUser)

        var matched: [String] = []
        var missing: [String] = []
        for term in referenceTerms {
            let normTerm = JapaneseScriptClassifier.normalizeTextForAnalysis(term)
            if !normTerm.isEmpty && normalizedUser.contains(normTerm) {
                matched.append(term)
            } else if normTerm.count >= 3 {
                // 对 3 字以上复合词允许至少连续 2 字词干命中（兼顾活用变化）
                let prefixStem = String(normTerm.prefix(2))
                if normalizedUser.contains(prefixStem) {
                    matched.append(term)
                } else {
                    missing.append(term)
                }
            } else {
                missing.append(term)
            }
        }

        // 综合评分模型：边界限定语 32% + 因果支撑 23% + 核心参考词命中 35% + 充分阐释长度 10%
        let connectorScore = min(1.0, Double(boundaryConnectors.count) / 2.0) * 32.0
        let causalScore = hasCausal ? 23.0 : (scan.synthesisMarkerCount > 0 ? 12.0 : 0.0)
        let termRatio = referenceTerms.isEmpty
            ? (charCount >= 40 ? 0.85 : 0.45)
            : Double(matched.count) / Double(referenceTerms.count)
        let termScore = min(1.0, termRatio * 1.25) * 35.0
        let lengthScore = min(1.0, Double(charCount) / 65.0) * 10.0

        let totalScore = min(100.0, max(10.0, connectorScore + causalScore + termScore + lengthScore))

        let rating: ReviewRating
        if totalScore >= 82.0 && !boundaryConnectors.isEmpty {
            rating = .easy
        } else if totalScore >= 60.0 {
            rating = .good
        } else if totalScore >= 36.0 {
            rating = .hard
        } else {
            rating = .again
        }

        let summary: String
        let tip: String
        if totalScore >= 80.0 {
            summary = "優れた境界洞察です。例外条件（\(boundaryConnectors.joined(separator: "・"))）と根拠が明確で、破綻パターンを的確に押さえています。"
            tip = "下の公式境界解説と照らし合わせ、見落としがなければ「60秒で完璧に語れた」または「因果を説明できた」で記録しましょう。"
        } else if totalScore >= 56.0 {
            summary = "中心となる例外の方向性は掴めています（命中キーワード \(matched.count)/\(max(1, referenceTerms.count))）。"
            tip = missing.isEmpty
                ? "「なぜその極端条件で結論が覆るのか」の理由語を1つ足すとさらに盤石になります。"
                : "見落とし候補：「\(missing.prefix(3).joined(separator: "」「"))」の視点が抜け落ちていないか照合してみましょう。"
        } else {
            summary = "境界条件を区切る論理語または極端ケースの具体像がまだ薄めです。"
            tip = "下の「例外条件・反例を見る」を開き、前提が崩れるメカニズムを確認してから再定着（再挑戦／要補強）を選びましょう。"
        }

        return BoundaryVerificationResult(
            score: totalScore,
            detectedBoundaryConnectors: boundaryConnectors,
            matchedReferenceTerms: matched,
            missingReferenceTerms: missing,
            hasCausalBacking: hasCausal,
            recommendedRating: rating,
            japaneseEvaluationSummary: summary,
            actionableTip: tip
        )
    }

    /// 从概念的 `boundaryCounterexample` 与 `analogies.breakingBoundary` 提取可用于检验的核心日语名词/词干列表。
    public func extractReferenceKeywords(for concept: ConceptUnit) -> [String] {
        var sourcePieces: [String] = []
        if !concept.boundaryCounterexample.isEmpty {
            sourcePieces.append(concept.boundaryCounterexample)
        }
        for analogy in concept.analogies where !analogy.breakingBoundary.isEmpty {
            sourcePieces.append(analogy.breakingBoundary)
        }
        let combined = sourcePieces.joined(separator: "。")
        guard !combined.isEmpty else { return [] }

        let clean = JapaneseScriptClassifier.stripMarkdownDecorations(
            from: JapaneseScriptClassifier.stripRubyAnnotations(from: combined).plainText
        )
        let report = tokenizer.tokenize(clean, discipline: concept.discipline)

        let stopTokens: Set<String> = [
            "場合", "前提", "条件", "例外", "反例", "限界", "破綻", "説明", "結果", "現象",
            "状態", "関係", "可能性", "必要性", "問題", "こと", "もの", "ため", "これ", "それ"
        ]

        var seen = Set<String>()
        var keywords: [String] = []

        for token in report.tokens {
            let word = token.surface.trimmingCharacters(in: .whitespacesAndNewlines)
            guard word.count >= 2 && word.count <= 14 else { continue }
            guard !stopTokens.contains(word) else { continue }
            let isCandidate = token.domainTag == .compoundKango
                || token.domainTag == .katakanaSpecialist
                || token.domainTag == .technicalAcronym
                || (token.scriptKind == .kanji && word.count >= 2)
                || (token.scriptKind == .katakana && word.count >= 3)
            if isCandidate && seen.insert(word).inserted {
                keywords.append(word)
            }
            if keywords.count >= 8 { break }
        }
        return keywords
    }
}

/// 【职责说明】：从 `ReviewLog` 与 `ConceptUnit` 中聚合过去 28 天每日活跃度、连续天数与各学科堆叠数据的无状态计算命名空间。
/// 【设计模式】：只读投影工厂 (Analytics Projection Helper)。
/// 【设计原则】：遵循单一职责原则(SRP)与代码复用原则(DRY)。
public enum ReviewAnalyticsAggregator {
    /// 生成长度为 28 的每日复习/口述活跃频次数组（索引 `0` 为 27 天前，索引 `27` 为今日），直接喂入 `Washi28DayHeatmapCanvas`。
    ///
    /// 【业务意图】：将离散的时间戳日志规整为固定 28 格热力分布序列，保障零越界和精确公历对齐。
    /// 【边界条件】：若跨夏令时或未来时间戳出现，严格过滤 `0..<28` 区间外的异常偏移。
    /// 【副作用说明】：纯计算无副作用。
    public static func buildDailyCounts28Days(
        logs: [ReviewLog],
        concepts: [ConceptUnit],
        referenceDate: Date = Date(),
        timeZone: TimeZone = .current
    ) -> [Int] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let todayStart = calendar.startOfDay(for: referenceDate)
        var counts = Array(repeating: 0, count: 28)

        for log in logs {
            let logDay = calendar.startOfDay(for: log.reviewedAt)
            if let daysAgo = calendar.dateComponents([.day], from: logDay, to: todayStart).day,
               (0..<28).contains(daysAgo) {
                let idx = 27 - daysAgo
                counts[idx] += 1
            }
        }

        for concept in concepts {
            for oral in concept.oralSessions {
                let oralDay = calendar.startOfDay(for: oral.recordedAt)
                if let daysAgo = calendar.dateComponents([.day], from: oralDay, to: todayStart).day,
                   (0..<28).contains(daysAgo) {
                    let idx = 27 - daysAgo
                    counts[idx] += 1
                }
            }
        }
        return counts
    }

    /// 将 6 大学科汇总数据展平为 `Swift Charts` 堆叠条形图专用序列（按 L3 → L2 → L1 → L0 排序）。
    ///
    /// 【业务意图】：确保每门学科的堆叠柱色块顺序从最高掌握度到未着手严格一致。
    /// 【边界条件】：若 `summaries` 缺失某学科，自动补全 0 计数分段以维持 6 行完整横轴。
    /// 【副作用说明】：纯转换计算，无副作用。
    public static func buildDisciplineChartSegments(
        from summaries: [DisciplineProgressSummary],
        concepts: [ConceptUnit]
    ) -> [DisciplineChartSegment] {
        let summaryByDiscipline = Dictionary(uniqueKeysWithValues: summaries.map { ($0.discipline, $0) })
        let orderedLevels: [MasteryLevel] = [
            .l3TransferMastery,
            .l2CausalClosure,
            .l1JargonEcho,
            .l0Unstarted
        ]

        var result: [DisciplineChartSegment] = []
        result.reserveCapacity(StudyDiscipline.allCases.count * orderedLevels.count)

        for discipline in StudyDiscipline.allCases {
            let summary = summaryByDiscipline[discipline]
            let subset = concepts.filter { $0.discipline == discipline }

            for level in orderedLevels {
                let count: Int
                if let summary {
                    switch level {
                    case .l0Unstarted: count = summary.l0Count
                    case .l1JargonEcho: count = summary.l1Count
                    case .l2CausalClosure: count = summary.l2Count
                    case .l3TransferMastery: count = summary.l3Count
                    }
                } else {
                    count = subset.filter { $0.masteryLevel == level }.count
                }
                result.append(
                    DisciplineChartSegment(
                        discipline: discipline,
                        masteryLevel: level,
                        conceptCount: count
                    )
                )
            }
        }
        return result
    }

    /// 将 `ComparativeCurveBundle` 转换为多线图可用的扁平曲线点数组。
    ///
    /// 【业务意图】：在单一 Swift Charts 图表内叠加“放任不复习”与“各评级后未来走势”。
    /// 【边界条件】：若某评分曲线不存在则跳过；保持评分由 Again 到 Easy 稳定顺序。
    /// 【副作用说明】：纯函数无副作用。
    public static func flattenComparativeCurves(_ bundle: ComparativeCurveBundle) -> [ComparativeCurveSeriesPoint] {
        var rows: [ComparativeCurveSeriesPoint] = []

        for pt in bundle.baselineDecayCurve {
            rows.append(
                ComparativeCurveSeriesPoint(
                    seriesId: "baseline",
                    seriesJapaneseLabel: "復習しない場合",
                    dayOffset: pt.dayOffsetFromAnchor,
                    date: pt.date,
                    retrievability: pt.retrievability,
                    isBaseline: true,
                    rating: nil
                )
            )
        }

        let orderedRatings: [ReviewRating] = [.again, .hard, .good, .easy]
        for rating in orderedRatings {
            guard let curve = bundle.projectedCurvesByRating[rating] else { continue }
            let label: String
            switch rating {
            case .again: label = "再挑戦後"
            case .hard: label = "要補強後"
            case .good: label = "説明できた後"
            case .easy: label = "完璧に語れた後"
            }
            for pt in curve {
                rows.append(
                    ComparativeCurveSeriesPoint(
                        seriesId: "rating-\(rating.rawValue)",
                        seriesJapaneseLabel: label,
                        dayOffset: pt.dayOffsetFromAnchor,
                        date: pt.date,
                        retrievability: pt.retrievability,
                        isBaseline: false,
                        rating: rating
                    )
                )
            }
        }
        return rows
    }

    /// 筛选非高危沼卡但存在轻微失误或停滞 L1 的次级关注列表，避免救济面板在状态好转后骤空。
    ///
    /// 【业务意图】：在所有概念均已走出高危区时仍给出温和巩固建议。
    /// 【边界条件】：自动排除已列入 `detectedLeeches` 的概念 ID。
    /// 【副作用说明】：纯函数无副作用。
    public static func buildWatchCandidates(
        cards: [ReviewCard],
        concepts: [ConceptUnit],
        excludingLeechIds: Set<UUID>
    ) -> [LeechWatchCandidate] {
        let cardByConcept = Dictionary(uniqueKeysWithValues: cards.map { ($0.conceptId, $0) })
        var items: [LeechWatchCandidate] = []

        for concept in concepts where !excludingLeechIds.contains(concept.id) {
            guard let card = cardByConcept[concept.id] else { continue }
            if card.lapses > 0 || concept.masteryLevel <= .l1JargonEcho {
                let reason: String
                if card.lapses > 0 && concept.masteryLevel <= .l1JargonEcho {
                    reason = "過去に\(card.lapses)回の忘却あり。比喩カードを追加してL2因果閉環へ引き上げましょう。"
                } else if card.lapses > 0 {
                    reason = "過去に\(card.lapses)回のつまずき履歴があります。境界・反例テストで定着を盤石にできます。"
                } else {
                    reason = "現在\(concept.masteryLevel.japaneseTitle)段階です。三眼チェックで専門語を噛み砕くと安定度が伸びます。"
                }
                items.append(
                    LeechWatchCandidate(
                        conceptId: concept.id,
                        conceptTitle: concept.title,
                        discipline: concept.discipline,
                        masteryLevel: concept.masteryLevel,
                        reps: card.reps,
                        lapses: card.lapses,
                        reasonJapanese: reason
                    )
                )
            }
        }
        return items.sorted { lhs, rhs in
            if lhs.lapses != rhs.lapses { return lhs.lapses > rhs.lapses }
            return lhs.masteryLevel < rhs.masteryLevel
        }
    }
}
