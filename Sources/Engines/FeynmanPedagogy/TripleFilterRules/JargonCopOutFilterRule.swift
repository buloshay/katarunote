import Foundation

/// 【职责说明】：三眼照妖镜第一眼——「用語逃げ（术语逃避）」专项诊断插件，检测面向指定听众时的汉字过载、学科黑话未翻译与抽象口号堆砌。
/// 【设计模式】：策略模式具体规则实现 (Concrete Rule Strategy)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)。
public final class JargonCopOutFilterRule: ITripleFilterRule {

    public let category: GapCategory = .jargonCopOut

    /// 初始化「用語逃げ（术语逃避）」诊断规则插件。
    ///
    /// 【业务意图】：创建用于检测听众汉字密度越线、平均句长超标及未释义专业术语的规则实例。
    /// 【边界条件】：无外部可变状态依赖。
    /// 【副作用说明】：纯构造器无副作用。
    public init() {}

    /// 审查当前文本是否存在脱离听众理解能力的专业术语未转换或高汉字率负荷。
    ///
    /// 【业务意图】：精准区分“已当场用白话解释的术语名”与“直接甩出当成解释的术语逃避”，并结合听众汉字容忍阈值给出可操作替换建议。
    /// 【边界条件】：
    /// 1. 草稿内容字数不足 15 字时返回低分阻断结果，避免短语误判通俗；
    /// 2. 所有输出文本 100% 为地道日语。
    /// 【副作用说明】：纯函数无副作用。
    public func evaluate(context: TripleFilterContext) -> TripleFilterRuleOutput {
        guard context.histogram.contentCharacters >= 15 else {
            return TripleFilterRuleOutput(
                category: .jargonCopOut,
                normalizedScore: 0.15,
                gaps: [
                    DetectedGap(
                        category: .jargonCopOut,
                        severity: 3,
                        title: "素描の分量が不足しています",
                        explanation: "まだ\(context.histogram.contentCharacters)文字しか書かれておらず、用語の噛み砕きを判定できません。",
                        actionablePrompt: "専門語を使わずに「そもそも何を解決する仕組みか」をまずは30文字以上で書いてみましょう。",
                        highlightedSnippet: context.draftText.trimmingCharacters(in: .whitespacesAndNewlines)
                    )
                ],
                hasHardBlockingFailure: true
            )
        }

        var score = 1.0
        var gaps: [DetectedGap] = []
        var highlights: [String] = []

        // 1. 聴衆別・漢字率上限チェック
        let maxKanji = context.audience.maxRecommendedKanjiRatio
        let actualKanji = context.readability.kanjiRatio
        let kanjiExcess = max(0.0, actualKanji - maxKanji)

        if kanjiExcess > 0.01 {
            let penalty = min(0.42, kanjiExcess * 1.95)
            score -= penalty

            let actualPct = Int((actualKanji * 100.0).rounded())
            let maxPct = Int((maxKanji * 100.0).rounded())
            let severity = kanjiExcess >= 0.10 ? 3 : 2

            let sampleSnippet = context.sentences
                .max(by: { JapaneseScriptClassifier.kanjiDensity(in: $0.trimmedText) < JapaneseScriptClassifier.kanjiDensity(in: $1.trimmedText) })?
                .trimmedText ?? ""

            gaps.append(
                DetectedGap(
                    category: .jargonCopOut,
                    severity: severity,
                    title: "漢字の密度が高すぎます（\(actualPct)%／目安 \(maxPct)% 以下）",
                    explanation: "「\(context.audience.audienceNoun)」の想定に対して漢字語が詰まりすぎており、読み手が意味を映像化できません。",
                    actionablePrompt: "「〜の仕組み」「〜しやすくなる」など和語や動詞を混ぜて漢字率を\(maxPct)%以下へ和らげましょう。",
                    highlightedSnippet: sampleSnippet
                )
            )
        }

        // 小学生・高校生向けでは難読漢字比率が高い場合に追加減点
        if context.audience == .elementaryChild && context.histogram.advancedKanjiShare > 0.45 {
            score -= min(0.14, (context.histogram.advancedKanjiShare - 0.45) * 0.4)
        }

        // 2. 平均文長チェック（長文による曖昧さ隠蔽）
        let maxLen = Double(context.audience.maxRecommendedSentenceLength)
        if context.readability.averageSentenceLength > maxLen + 8.0 {
            let excessLen = context.readability.averageSentenceLength - maxLen
            score -= min(0.16, excessLen * 0.0045)
            if let longestSentence = context.sentences.max(by: { $0.characterCount < $1.characterCount }) {
                gaps.append(
                    DetectedGap(
                        category: .jargonCopOut,
                        severity: 1,
                        title: "1文が長すぎて主述が掴みにくくなっています",
                        explanation: "平均文長が約\(Int(context.readability.averageSentenceLength.rounded()))文字あり（推奨\(Int(maxLen))文字以内）、因果の切れ目がぼやけています。",
                        actionablePrompt: "1文を「何がどうなる」の1メッセージに分け、接続詞で2文へ分割してみましょう。",
                        highlightedSnippet: longestSentence.trimmedText
                    )
                )
            }
        }

        // 3. 未釈義専門用語（用語逃げ）の重み付きペナルティ
        let weightByTerm = Dictionary(
            context.lexiconMatches.map { ($0.matchedSurface, $0.entry.weight) },
            uniquingKeysWith: { first, _ in first }
        )

        let strictnessMultiplier: Double
        switch context.audience {
        case .elementaryChild: strictnessMultiplier = 1.28
        case .highSchoolPeer: strictnessMultiplier = 1.05
        case .domainNovice: strictnessMultiplier = 0.90
        case .interviewPanel: strictnessMultiplier = 0.72
        }

        var uniqueTermsSeen: Set<String> = []
        var totalWeightedJargon = 0.0
        var highWeightCopOuts = 0

        for suggestion in context.detectedJargons {
            let key = suggestion.term.lowercased()
            let weight = weightByTerm[suggestion.term] ?? 0.76
            if !uniqueTermsSeen.contains(key) {
                uniqueTermsSeen.insert(key)
                totalWeightedJargon += weight
                if weight >= 0.85 {
                    highWeightCopOuts += 1
                }
            } else {
                // 同一用語の反復は軽めの重複負担のみ加算
                totalWeightedJargon += weight * 0.25
            }
        }

        if totalWeightedJargon > 0 {
            let jargonPenalty = min(0.58, totalWeightedJargon * 0.145 * strictnessMultiplier)
            score -= jargonPenalty

            // 代表的な未変換用語（重み順・出現順最大3件）を具体的アドバイスとして出力
            let prioritized = deduplicateSuggestionsByTerm(context.detectedJargons)
                .sorted { (weightByTerm[$0.term] ?? 0.75) > (weightByTerm[$1.term] ?? 0.75) }
                .prefix(3)

            for item in prioritized {
                let replacementText = item.plainReplacements.first ?? "日常的な動きの表現"
                let snippetSentence = sentenceContaining(utf16Start: item.occurrenceRangeStart, in: context.sentences)
                    ?? item.term
                highlights.append(item.term)

                let termDisplay = item.readingKana.isEmpty ? item.term : "\(item.term)（\(item.readingKana)）"
                gaps.append(
                    DetectedGap(
                        category: .jargonCopOut,
                        severity: (weightByTerm[item.term] ?? 0.75) >= 0.88 ? 3 : 2,
                        title: "未変換の専門語「\(item.term)」が残っています",
                        explanation: "「\(termDisplay)」が日常語に置き換えられず、そのまま説明の主役になっています。",
                        actionablePrompt: "「\(replacementText)」へ言い換えるか、直後に「つまり〜のこと」と補足しましょう。ヒント：\(item.everydayAnalogyHint)",
                        highlightedSnippet: snippetSentence
                    )
                )
            }
        }

        // 4. 学科特有の抽象スローガン罠チェック（用語言い換えなしでスローガンのみ使われた場合）
        for trap in context.disciplineProfile.jargonTraps {
            if let hitKeyword = trap.triggerKeywords.first(where: { context.draftText.contains($0) }) {
                if !gaps.contains(where: { $0.highlightedSnippet.contains(hitKeyword) }) {
                    score -= 0.08
                    gaps.append(
                        DetectedGap(
                            category: .jargonCopOut,
                            severity: 2,
                            title: trap.trapName,
                            explanation: trap.warningMessage,
                            actionablePrompt: trap.repairPrompt,
                            highlightedSnippet: hitKeyword
                        )
                    )
                }
            }
        }

        // 5. 平易な具体例・比喩がある場合は自然な理解伝達ボーナス
        if context.scanResult.analogyMarkerCount > 0 && context.detectedJargons.count <= 1 {
            score += 0.06
        }

        let clampedScore = min(1.0, max(0.0, score))
        let hardBlock = clampedScore < 0.48 ||
            highWeightCopOuts >= 2 ||
            uniqueTermsSeen.count >= 4 ||
            kanjiExcess >= 0.14

        return TripleFilterRuleOutput(
            category: .jargonCopOut,
            normalizedScore: clampedScore,
            gaps: gaps,
            satisfiedCheckpointIds: [],
            diagnosticHighlights: highlights,
            hasHardBlockingFailure: hardBlock
        )
    }

    private func deduplicateSuggestionsByTerm(_ items: [JargonRewriteSuggestion]) -> [JargonRewriteSuggestion] {
        var seen: Set<String> = []
        var result: [JargonRewriteSuggestion] = []
        for item in items {
            let key = item.term.lowercased()
            if !seen.contains(key) {
                seen.insert(key)
                result.append(item)
            }
        }
        return result
    }

    private func sentenceContaining(utf16Start: Int, in sentences: [JapaneseSentenceSegment]) -> String? {
        for s in sentences {
            if utf16Start >= s.utf16Start && utf16Start < s.utf16Start + s.utf16Length {
                return s.trimmedText
            }
        }
        return nil
    }
}
