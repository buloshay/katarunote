import Foundation

/// 【职责说明】：费曼三眼照妖镜总调度引擎，协调语言学分析与三类插件诊断规则，执行严格的 L0–L3 Rubric 掌握度评定并生成地道日语反馈，严格实现 `IFeynmanTripleFilter`。
/// 【设计模式】：外观模式 (Facade) + 插件化策略编排 (Strategy Pipeline)。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP)与依赖倒置原则(DIP)。
public final class FeynmanTripleFilterEngine: IFeynmanTripleFilter {

    private let textAnalyzer: IJapaneseTextAnalyzer
    private let scanner: CausalAndBoundaryScanner
    private let registry: DisciplineLexiconRegistry
    private let rules: [any ITripleFilterRule]

    /// 使用默认三眼插件或自定义规则集构建三眼诊断引擎。
    ///
    /// 【业务意图】：允许测试与依赖注入容器灵活替换语言学引擎或追加第四眼自定义规则插件。
    /// 【边界条件】：未传入自定义规则时默认装配「用語逃げ」「因果断層」「境界脆弱」三条正交规则。
    /// 【副作用说明】：无副作用。
    public init(
        textAnalyzer: IJapaneseTextAnalyzer = JapaneseTextAnalyzer(),
        scanner: CausalAndBoundaryScanner = CausalAndBoundaryScanner(),
        registry: DisciplineLexiconRegistry = .shared,
        rules: [any ITripleFilterRule]? = nil
    ) {
        self.textAnalyzer = textAnalyzer
        self.scanner = scanner
        self.registry = registry
        self.rules = rules ?? [
            JargonCopOutFilterRule(),
            CausalLeapFilterRule(registry: registry),
            BoundaryFragilityFilterRule(scanner: scanner, registry: registry)
        ]
    }

    /// 对指定概念草稿执行三眼全面审查并输出量化三维分数、精准漏洞清单及 L0–L3 建议掌握等级。
    ///
    /// 【业务意图】：严格执行「宁缺毋滥」的费曼 Rubric：汉字少却无因果闭环最高只能拿 L1；L2 必须因果闭环；L3 必须兼备清晰平易、完整因果与边界反例。
    /// 【边界条件】：
    /// 1. 文本过短（< 15 实质字符）或仅照抄标题时，直接定级 `.l0Unstarted` 并给出清晰起步指南；
    /// 2. 缺失任何一项学科协议依赖时依然稳健聚合；
    /// 3. 总分与建议等级保持单调一致性，杜绝“L1 却给 88 分”的自相矛盾。
    /// 【副作用说明】：纯计算无持久层副作用。
    public func evaluate(
        concept: ConceptUnit,
        draftText: String,
        audience: AudienceLevel
    ) -> GapDiagnosticReport {
        let readability = textAnalyzer.analyzeReadability(text: draftText, audience: audience)
        let jargonSuggestions = textAnalyzer.detectJargonTerms(in: draftText, discipline: concept.discipline)

        let rubyStripped = JapaneseScriptClassifier.stripRubyAnnotations(from: draftText).plainText
        let cleanText = JapaneseScriptClassifier.stripMarkdownDecorations(from: rubyStripped)
        let histogram = JapaneseScriptClassifier.analyzeHistogram(in: cleanText, stripMarkdownAndRuby: false)
        let sentences = JapaneseScriptClassifier.segmentSentences(in: cleanText)
        let scanResult = scanner.scan(text: cleanText)
        let lexiconMatches = registry.scanMatches(
            in: JapaneseScriptClassifier.normalizeTextForAnalysis(cleanText),
            discipline: concept.discipline
        )
        let profile = DisciplineDiagnosticProfile.profile(for: concept.discipline)

        let context = TripleFilterContext(
            concept: concept,
            draftText: draftText,
            audience: audience,
            readability: readability,
            histogram: histogram,
            sentences: sentences,
            scanResult: scanResult,
            detectedJargons: jargonSuggestions,
            lexiconMatches: lexiconMatches,
            disciplineProfile: profile
        )

        var outputsByCategory: [GapCategory: TripleFilterRuleOutput] = [:]
        for rule in rules {
            outputsByCategory[rule.category] = rule.evaluate(context: context)
        }

        let jargonOutput = outputsByCategory[.jargonCopOut] ?? TripleFilterRuleOutput(category: .jargonCopOut, normalizedScore: 0.0)
        let causalOutput = outputsByCategory[.causalLeap] ?? TripleFilterRuleOutput(category: .causalLeap, normalizedScore: 0.0)
        let boundaryOutput = outputsByCategory[.boundaryFragility] ?? TripleFilterRuleOutput(category: .boundaryFragility, normalizedScore: 0.0)

        let clarityScore = jargonOutput.normalizedScore
        let causalScore = causalOutput.normalizedScore
        let boundaryScore = boundaryOutput.normalizedScore

        // 厳格 L0〜L3 Rubric 判定
        let mastery = determineStrictMasteryLevel(
            concept: concept,
            cleanText: cleanText,
            histogram: histogram,
            sentences: sentences,
            scanResult: scanResult,
            jargonSuggestions: jargonSuggestions,
            jargonOutput: jargonOutput,
            causalOutput: causalOutput,
            boundaryOutput: boundaryOutput
        )

        // ギャップを深刻度降順→優先順位（因果断層 > 用語逃げ > 境界脆弱）で整列
        let mergedGaps = (causalOutput.gaps + jargonOutput.gaps + boundaryOutput.gaps)
            .sorted { lhs, rhs in
                if lhs.severity != rhs.severity {
                    return lhs.severity > rhs.severity
                }
                return categoryPriority(lhs.category) < categoryPriority(rhs.category)
            }

        let rawOverall = (clarityScore * 0.35 + causalScore * 0.40 + boundaryScore * 0.25) * 100.0
        let calibratedOverall = calibrateOverallScore(rawOverall, for: mastery)

        let summary = buildJapaneseSummary(
            mastery: mastery,
            audience: audience,
            clarityScore: clarityScore,
            causalScore: causalScore,
            boundaryScore: boundaryScore,
            scanResult: scanResult,
            jargonSuggestions: jargonSuggestions,
            gaps: mergedGaps
        )

        return GapDiagnosticReport(
            conceptId: concept.id,
            evaluatedAt: Date(),
            audience: audience,
            readability: readability,
            jargonSuggestions: jargonSuggestions,
            gaps: mergedGaps,
            satisfiedCheckpointIds: causalOutput.satisfiedCheckpointIds,
            recommendedMastery: mastery,
            clarityScore: clarityScore,
            causalClosureScore: causalScore,
            boundaryCompletenessScore: boundaryScore,
            overallFeynmanScore: calibratedOverall,
            summaryFeedback: summary
        )
    }

    // MARK: - 厳格 L0–L3 Rubric ロジック

    private func determineStrictMasteryLevel(
        concept: ConceptUnit,
        cleanText: String,
        histogram: ScriptHistogram,
        sentences: [JapaneseSentenceSegment],
        scanResult: CausalAndBoundaryScanResult,
        jargonSuggestions: [JargonRewriteSuggestion],
        jargonOutput: TripleFilterRuleOutput,
        causalOutput: TripleFilterRuleOutput,
        boundaryOutput: TripleFilterRuleOutput
    ) -> MasteryLevel {
        // L0: 15文字未満、またはタイトルの文字をそのまま繰り返しただけで説明になっていない場合
        let trimmed = cleanText.trimmingCharacters(in: .whitespacesAndNewlines)
        let titleCleaned = concept.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if histogram.contentCharacters < 15 || sentences.isEmpty || trimmed == titleCleaned {
            return .l0Unstarted
        }

        let hasAnyCausalBridge = (scanResult.causalConnectorCount + scanResult.mechanismBridgeCount) >= 1
        let checkpointCount = concept.checkpoints.count
        let checkpointRatio = checkpointCount == 0
            ? 1.0
            : Double(causalOutput.satisfiedCheckpointIds.count) / Double(checkpointCount)

        // L1 強制ゲート:
        // どれほど漢字率が低く平易に見えても、「因果接続/メカニズム欠如」「因果スコア未達」「チェックポイント不足」
        // 「重度の用語逃げ」のいずれかに該当すれば絶対に L2 へ上げない。
        let passesCausalClosure = hasAnyCausalBridge &&
            causalOutput.normalizedScore >= 0.58 &&
            !causalOutput.hasHardBlockingFailure &&
            checkpointRatio >= 0.50

        let passesBasicClarity = jargonOutput.normalizedScore >= 0.48 && !jargonOutput.hasHardBlockingFailure

        guard passesCausalClosure && passesBasicClarity else {
            return .l1JargonEcho
        }

        // L2 到達確認済み。ここから L3（境界条件完備＋用語逃げゼロ＋深い因果閉環）の厳格要件を判定
        let passesL3Clarity = jargonOutput.normalizedScore >= 0.72 && jargonSuggestions.isEmpty
        let passesL3Causal = causalOutput.normalizedScore >= 0.74 &&
            (checkpointCount == 0 || checkpointRatio >= 0.80)
        let passesL3Boundary = boundaryOutput.normalizedScore >= 0.62 && !boundaryOutput.hasHardBlockingFailure
        let passesDepthMinimum = histogram.contentCharacters >= 55 && sentences.count >= 2

        if passesL3Clarity && passesL3Causal && passesL3Boundary && passesDepthMinimum {
            return .l3TransferMastery
        }

        return .l2CausalClosure
    }

    private func calibrateOverallScore(_ raw: Double, for mastery: MasteryLevel) -> Double {
        let clamped = min(100.0, max(0.0, raw))
        let adjusted: Double
        switch mastery {
        case .l0Unstarted:
            adjusted = min(24.0, clamped)
        case .l1JargonEcho:
            adjusted = min(58.0, max(20.0, clamped))
        case .l2CausalClosure:
            adjusted = min(84.0, max(60.0, clamped))
        case .l3TransferMastery:
            adjusted = min(100.0, max(82.0, clamped))
        }
        return (adjusted * 10.0).rounded() / 10.0
    }

    private func categoryPriority(_ category: GapCategory) -> Int {
        switch category {
        case .causalLeap: return 0
        case .jargonCopOut: return 1
        case .boundaryFragility: return 2
        }
    }

    // MARK: - 日語総合講評生成

    private func buildJapaneseSummary(
        mastery: MasteryLevel,
        audience: AudienceLevel,
        clarityScore: Double,
        causalScore: Double,
        boundaryScore: Double,
        scanResult: CausalAndBoundaryScanResult,
        jargonSuggestions: [JargonRewriteSuggestion],
        gaps: [DetectedGap]
    ) -> String {
        switch mastery {
        case .l0Unstarted:
            return "まだ原典の輪郭を書き出す準備段階です。まずは専門語を脇に置き、「結局この仕組みは何を解決するのか」を\(audience.speakingRolePhrase)つもりで2〜3文書いてみましょう。"

        case .l1JargonEcho:
            let hasNoCausal = (scanResult.causalConnectorCount + scanResult.mechanismBridgeCount) == 0
            if clarityScore >= 0.72 && hasNoCausal {
                return "「\(audience.audienceNoun)」向けの平易な言葉づかいはできていますが、「なぜそうなるか」の因果の橋が抜けています（漢字が少なくても因果未閉環のため L1 判定です）。「なぜなら〜／その結果〜」で仕組みを1本繋ぎましょう。"
            }
            if !jargonSuggestions.isEmpty && causalScore < 0.58 {
                let firstTerm = jargonSuggestions[0].term
                return "「\(firstTerm)」などの専門語が未翻訳のままで、さらに原因から結果への中間歯車も飛んでいます。まずは専門語を日常の動作へ言い換えつつ、「なぜそれが起きるのか」を1文補いましょう。"
            }
            if causalScore <= clarityScore && causalScore <= boundaryScore {
                let focusHint = gaps.first(where: { $0.category == .causalLeap })?.title ?? "因果の繋がり不足"
                return "全体の説明は読みやすい一方で、「\(focusHint)」という因果の飛躍が残っています。途中の働きを「〜によって〜となり、その結果〜」と順を追って繋げば一気に L2 へ届きます。"
            }
            let firstTerm = jargonSuggestions.first?.term ?? "専門用語"
            return "「\(firstTerm)」をはじめとする専門語の置き換えがまだ不十分です（平易度 \(Int((clarityScore * 100).rounded()))%）。\(audience.audienceNoun)を相手に、身近なたとえ話で書き直してみましょう。"

        case .l2CausalClosure:
            if boundaryScore < 0.62 {
                return "L2（因果閉環）の合格基準をクリアしました。原因から結論まで一本道で語れています。あとは「ただし〜のときは成り立たない」「極端な場合〜」という限界・反例を1つ添えれば L3 印章に到達します。"
            }
            if !jargonSuggestions.isEmpty {
                let term = jargonSuggestions[0].term
                return "因果の流れはしっかり閉環しています（L2達成）。さらに「\(term)」を日常語へ噛み砕いて用語逃げをゼロにすれば、どの相手にも揺るがない L3 熟達レベルへ昇格します。"
            }
            return "因果の流れは筋道立って説明できています（L2達成）。もう1文だけ背景の仕組みと反例の境界を厚くすると、口述講義でも揺るがない L3 水準になります。"

        case .l3TransferMastery:
            return "素晴らしい解説です。専門語の置き換え（\(Int((clarityScore * 100).rounded()))%）・因果の一貫性（\(Int((causalScore * 100).rounded()))%）・例外境界の明示（\(Int((boundaryScore * 100).rounded()))%）が三拍子揃い、L3（自由自在）基準に達しました。60秒の口述定着へ進みましょう。"
        }
    }
}
