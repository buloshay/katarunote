import Foundation

/// 【职责说明】：三眼照妖镜第三眼——「境界脆弱（适用边界与反例缺失）」专项诊断插件，检测极限条件、成立前提崩塌条件、例外反例与权衡分析是否完备。
/// 【设计模式】：策略模式具体规则实现 (Concrete Rule Strategy)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)。
public final class BoundaryFragilityFilterRule: ITripleFilterRule {

    public let category: GapCategory = .boundaryFragility

    private let scanner: CausalAndBoundaryScanner
    private let registry: DisciplineLexiconRegistry

    /// 使用可注入的因果边界扫描器与学科词典初始化边界脆弱规则插件。
    ///
    /// 【业务意图】：支持依赖注入以对 `boundaryCounterexample` 执行二次扫描并查询词条专属边界反例提示。
    /// 【边界条件】：默认采用标准不可变扫描器与共享只读词典注册表。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        scanner: CausalAndBoundaryScanner = CausalAndBoundaryScanner(),
        registry: DisciplineLexiconRegistry = .shared
    ) {
        self.scanner = scanner
        self.registry = registry
    }

    /// 评估概念讲稿是否交代了成立边界、例外场景、极限条件及与对立方案的权衡取舍。
    ///
    /// 【业务意图】：杜绝“只讲理想顺风情境”的脆弱理解，引导学习者思考「何时失效、有何禁忌、极限值会怎样」，为冲击 L3 掌握度印章把关。
    /// 【边界条件】：
    /// 1. 综合考察正文本文、`ConceptUnit.boundaryCounterexample` 以及 `AnalogyCard.breakingBoundary` 三处来源；
    /// 2. 检测到「必ず・絶対・常に」等绝对断言且缺乏「ただし・限界・例外」对冲时自动减分；
    /// 3. 短于 15 字草稿返回低分。
    /// 【副作用说明】：纯函数无副作用。
    public func evaluate(context: TripleFilterContext) -> TripleFilterRuleOutput {
        guard context.histogram.contentCharacters >= 15 else {
            return TripleFilterRuleOutput(
                category: .boundaryFragility,
                normalizedScore: 0.15,
                gaps: [
                    DetectedGap(
                        category: .boundaryFragility,
                        severity: 2,
                        title: "成立する前提と限界がまだ書かれていません",
                        explanation: "概念の輪郭をくっきりさせるには「どんな極端なときに壊れるか」という境界線が不可欠です。",
                        actionablePrompt: "「ただし〜のときは成り立たない」「もし〜がゼロなら破綻する」と1文添えてみましょう。",
                        highlightedSnippet: ""
                    )
                ],
                hasHardBlockingFailure: true
            )
        }

        let normalizedDraft = JapaneseScriptClassifier.normalizeTextForAnalysis(context.draftText)
        let draftScan = context.scanResult
        var gaps: [DetectedGap] = []
        var highlights: [String] = []

        // 1. 本文中の境界・例外・極限・トレードオフ指標の評価
        let draftBoundaryCount = draftScan.boundaryMarkerCount
        let draftExtremeCount = draftScan.extremeCollapseMarkerCount

        // 2. ConceptUnit に登録された専用「境界反例フィールド」の実質品質検査
        let trimmedCounter = context.concept.boundaryCounterexample.trimmingCharacters(in: .whitespacesAndNewlines)
        let counterScan = trimmedCounter.isEmpty ? CausalAndBoundaryScanResult() : scanner.scan(text: trimmedCounter)
        let counterChars = JapaneseScriptClassifier.analyzeHistogram(in: trimmedCounter).contentCharacters
        let hasValidCounterField = counterChars >= 12 &&
            !isPlaceholderCounterexample(trimmedCounter) &&
            (counterScan.boundaryMarkerCount > 0 || counterScan.extremeCollapseMarkerCount > 0 || counterChars >= 22)

        // 3. 比喩カード上の「比喩が壊れる境界 (breakingBoundary)」の充実度検査
        let hasSubstantiveAnalogyBreak = context.concept.analogies.contains { card in
            let b = card.breakingBoundary.trimmingCharacters(in: .whitespacesAndNewlines)
            return b.count >= 12 && !isPlaceholderCounterexample(b)
        }

        // スコアリング：本文での境界記述＋極端反例＋専用反例フィールドの3軸から算出
        var score = 0.20

        if draftBoundaryCount >= 2 {
            score += 0.44
        } else if draftBoundaryCount == 1 {
            score += 0.30
        }

        if draftExtremeCount >= 1 {
            score += 0.22
        }

        if hasValidCounterField {
            score += 0.26
            if counterScan.extremeCollapseMarkerCount > 0 {
                score += 0.08
            }
        }

        if hasSubstantiveAnalogyBreak {
            score += 0.08
        }

        // 4. 過度な絶対断定トラップ（「必ず・絶対・常に・例外なく」があるのに反例・例外がない）
        var overclaimPenalty = 0.0
        for trap in context.disciplineProfile.boundaryTraps {
            if let hit = trap.triggerKeywords.first(where: { normalizedDraft.contains($0) }),
               draftBoundaryCount == 0 && !hasValidCounterField {
                overclaimPenalty += 0.14
                gaps.append(
                    DetectedGap(
                        category: .boundaryFragility,
                        severity: 3,
                        title: "万能な断定表現「\(hit)」に例外の歯止めがありません",
                        explanation: trap.warningMessage,
                        actionablePrompt: trap.repairPrompt,
                        highlightedSnippet: sentenceContaining(hit, in: context.sentences) ?? hit
                    )
                )
                highlights.append(hit)
            }
        }
        score -= overclaimPenalty

        // 5. 境界・反例が不足している場合の具体的フィードバック生成
        let specificBoundaryHint = resolveConceptSpecificBoundaryHint(context: context)

        if draftBoundaryCount == 0 && !hasValidCounterField {
            gaps.append(
                DetectedGap(
                    category: .boundaryFragility,
                    severity: 3,
                    title: "成り立たなくなる境界・例外条件が書かれていません",
                    explanation: "正常に動くケースだけの説明になっており、「前提が崩れたとき・極端な値のとき・例外で覆るとき」の境界が見えません。",
                    actionablePrompt: "「ただし〜」「極端な場合〜」「前提が崩れると成り立たない」を用いて限界を1つ足しましょう。具体例：\(specificBoundaryHint)",
                    highlightedSnippet: context.sentences.last?.trimmedText ?? ""
                )
            )
            highlights.append("境界・反例の欠如")
        } else if draftExtremeCount == 0 && counterScan.extremeCollapseMarkerCount == 0 {
            gaps.append(
                DetectedGap(
                    category: .boundaryFragility,
                    severity: 1,
                    title: "対比だけでなく「どこで破綻・逆転するか」の極限境界があるとL3に届きます",
                    explanation: "「一方で／ただし」の補足はありますが、仕組み自体が壊れる臨界点や禁忌の明示を強めると揺るぎない理解になります。",
                    actionablePrompt: "「もし限界や閾値を超えると何が破綻するか」を1文補いましょう。着眼点：\(specificBoundaryHint)",
                    highlightedSnippet: ""
                )
            )
        }

        let clampedScore = min(1.0, max(0.0, score))
        let hasHardFailure = (draftBoundaryCount == 0 && !hasValidCounterField) || clampedScore < 0.45

        return TripleFilterRuleOutput(
            category: .boundaryFragility,
            normalizedScore: clampedScore,
            gaps: gaps,
            satisfiedCheckpointIds: [],
            diagnosticHighlights: highlights,
            hasHardBlockingFailure: hasHardFailure
        )
    }

    private func resolveConceptSpecificBoundaryHint(context: TripleFilterContext) -> String {
        // 1. 概念タイトルまたは本文に含まれる辞書エントリの境界警告を最優先
        if let titleEntry = registry.lookup(termOrAlias: context.concept.title, discipline: context.concept.discipline) {
            return titleEntry.boundaryWarningHint
        }
        if let firstMatch = context.lexiconMatches.first {
            return firstMatch.entry.boundaryWarningHint
        }
        let searchHits = registry.searchEntries(matching: context.concept.title, discipline: context.concept.discipline)
        if let hit = searchHits.first {
            return hit.boundaryWarningHint
        }
        // 2. 学科プロファイルの境界視点ヒントへフォールバック
        return context.disciplineProfile.boundaryConditionHints.first
            ?? "前提条件がゼロまたは過剰になった極端なケースを考えてみましょう。"
    }

    private func isPlaceholderCounterexample(_ text: String) -> Bool {
        let lower = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let placeholders = ["なし", "特になし", "わからない", "不明", "テスト", "test", "todo", "未記入", "n/a"]
        return placeholders.contains(lower)
    }

    private func sentenceContaining(_ keyword: String, in sentences: [JapaneseSentenceSegment]) -> String? {
        sentences.first(where: { $0.trimmedText.contains(keyword) })?.trimmedText
    }
}
