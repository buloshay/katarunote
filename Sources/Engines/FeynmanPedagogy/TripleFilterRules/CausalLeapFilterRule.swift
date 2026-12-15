import Foundation

/// 【职责说明】：三眼照妖镜第二眼——「因果断層（因果跳跃）」专项诊断插件，检验因果连接词密度、中间机制动词、`CausalCheckpoint` 达成度及裸断言句群跳步。
/// 【设计模式】：策略模式具体规则实现 (Concrete Rule Strategy)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)。
public final class CausalLeapFilterRule: ITripleFilterRule {

    public let category: GapCategory = .causalLeap

    private let registry: DisciplineLexiconRegistry

    /// 使用可注入的学科词典注册表初始化因果断层诊断规则插件。
    ///
    /// 【业务意图】：借助词典同义扩展机制识别“去黑话后的平易等价因果表达”，防止学习者因换用大白话而被误判漏点。
    /// 【边界条件】：默认采用 `DisciplineLexiconRegistry.shared` 不可变只读实例。
    /// 【副作用说明】：纯构造器无副作用。
    public init(registry: DisciplineLexiconRegistry = .shared) {
        self.registry = registry
    }

    /// 审查草稿是否打通了“起因 → 中间作用机制 → 结果”的因果闭环，防止低汉字率但空洞无因果的假通俗描述蒙混过关。
    ///
    /// 【业务意图】：
    /// 1. 强制要求必须存在真实的日语因果或机制衔接词，缺失时封顶得分并触发硬阻断；
    /// 2. 结合词典平易同义扩展检验 `CausalCheckpoint` 的实质打通情况；
    /// 3. 精准定位连续未连接因果的“裸断言句群”片段。
    /// 【边界条件】：
    /// - 检查点为空时退回学科标准 3 步因果模板检验；
    /// - 短于 15 字草稿返回阻塞与具体起步引导。
    /// 【副作用说明】：纯函数无副作用。
    public func evaluate(context: TripleFilterContext) -> TripleFilterRuleOutput {
        guard context.histogram.contentCharacters >= 15 else {
            return TripleFilterRuleOutput(
                category: .causalLeap,
                normalizedScore: 0.10,
                gaps: [
                    DetectedGap(
                        category: .causalLeap,
                        severity: 3,
                        title: "因果の流れがまだ書かれていません",
                        explanation: "単語や短い一文だけでは「なぜそうなるのか」の仕組みが確認できません。",
                        actionablePrompt: "「〜が起きる。なぜなら〜だから。その結果〜になる。」という3拍子で1本つなげてみましょう。",
                        highlightedSnippet: context.draftText.trimmingCharacters(in: .whitespacesAndNewlines)
                    )
                ],
                hasHardBlockingFailure: true
            )
        }

        let normalizedDraft = JapaneseScriptClassifier.normalizeTextForAnalysis(context.draftText)
        let scan = context.scanResult
        var gaps: [DetectedGap] = []
        var highlights: [String] = []

        // 1. 因果接続詞・メカニズム接続密度の定量評価 (0.0 ~ 1.0)
        let causalMarkerCount = scan.causalConnectorCount + scan.mechanismBridgeCount
        let mechanismVerbHits = context.disciplineProfile.mechanismActionVerbs.filter {
            normalizedDraft.contains($0)
        }.count

        let connectorDensityScore: Double
        if causalMarkerCount == 0 {
            connectorDensityScore = 0.0
        } else if causalMarkerCount == 1 {
            connectorDensityScore = 0.56
        } else if causalMarkerCount == 2 {
            connectorDensityScore = 0.80
        } else {
            connectorDensityScore = min(1.0, 0.85 + Double(causalMarkerCount - 2) * 0.05)
        }

        let verbScore = min(1.0, Double(mechanismVerbHits) / 3.0)
        let linkCoverageScore = min(1.0, scan.causalLinkDensity * 1.15)
        let discourseComponent = connectorDensityScore * 0.52 + verbScore * 0.24 + linkCoverageScore * 0.24

        // 因果接続詞ゼロは漢字率がどれほど低くても重大な因果断層（L1上限）として即ブロック
        if causalMarkerCount == 0 {
            let targetSnippet = scan.weakestCausalJumpSnippet.isEmpty
                ? (context.sentences.first?.trimmedText ?? "")
                : scan.weakestCausalJumpSnippet
            gaps.append(
                DetectedGap(
                    category: .causalLeap,
                    severity: 3,
                    title: "「なぜそうなるか」を繋ぐ因果の橋がありません",
                    explanation: "平易な言葉や事実が並んでいても、「なぜなら」「そのため」「〜によって」「結果として」といった因果の歯車が確認できません。",
                    actionablePrompt: "主張と結論の間に「なぜなら〜が働くため、その結果〜になる」と中間メカニズムを1文差し込みましょう。",
                    highlightedSnippet: targetSnippet
                )
            )
            highlights.append("因果接続詞の欠如")
        } else if causalMarkerCount == 1 && context.sentences.count >= 3 {
            gaps.append(
                DetectedGap(
                    category: .causalLeap,
                    severity: 2,
                    title: "文の繋がりが1箇所しかなく途中が飛躍しています",
                    explanation: "複数文ある中で因果の橋渡しが1回しかないため、原因から結論へ一気に飛び越えている箇所が残っています。",
                    actionablePrompt: "途中の歯車が回る順番を「〜が起きると → 〜が働き → その結果〜」と2段階以上に分けて書くと閉環します。",
                    highlightedSnippet: scan.weakestCausalJumpSnippet
                )
            )
        }

        // 2. 連続裸断言（文と文の因果ジャンプ）検知
        var jumpPenalty = 0.0
        if scan.maxConsecutiveNakedAssertions >= 3 ||
            (scan.maxConsecutiveNakedAssertions >= 2 && causalMarkerCount <= 1) {
            jumpPenalty = min(0.24, Double(scan.maxConsecutiveNakedAssertions - 1) * 0.09)
            if !scan.weakestCausalJumpSnippet.isEmpty {
                gaps.append(
                    DetectedGap(
                        category: .causalLeap,
                        severity: scan.maxConsecutiveNakedAssertions >= 3 ? 3 : 2,
                        title: "根拠や仕組みのない事実羅列（\(scan.maxConsecutiveNakedAssertions)文連続）を検知しました",
                        explanation: "次の箇所は「何が起きるか」の断言だけで、「なぜ前の文からこの結果が導かれるのか」が繋がっていません。",
                        actionablePrompt: "この文の頭に「なぜなら〜だから」または「これによって〜が起き」を補って前後の文と噛み合わせましょう。",
                        highlightedSnippet: scan.weakestCausalJumpSnippet
                    )
                )
                highlights.append(scan.weakestCausalJumpSnippet)
            }
        }

        // 3. CausalCheckpoint（概念ごとの必須因果キー）の検証（辞書平易同義語でも合格認定）
        var satisfiedCheckpointIds: [UUID] = []
        let checkpoints = context.concept.checkpoints
        let checkpointScore: Double

        if !checkpoints.isEmpty {
            var missedCheckpoints: [CausalCheckpoint] = []
            var partialRichnessSum = 0.0

            for cp in checkpoints {
                let coverage = checkpointCoverage(cp, in: normalizedDraft, discipline: context.concept.discipline)
                if coverage.isSatisfied {
                    satisfiedCheckpointIds.append(cp.id)
                } else {
                    missedCheckpoints.append(cp)
                }
                partialRichnessSum += coverage.richness
            }

            let countScore = Double(satisfiedCheckpointIds.count) / Double(checkpoints.count)
            let richnessScore = partialRichnessSum / Double(checkpoints.count)
            checkpointScore = countScore * 0.78 + richnessScore * 0.22

            for missed in missedCheckpoints.prefix(2) {
                gaps.append(
                    DetectedGap(
                        category: .causalLeap,
                        severity: 3,
                        title: "必須の因果チェックポイント「\(missed.title)」が抜けています",
                        explanation: "この概念の核心である「\(missed.causalQuestion)」への筋道が本文から読み取れませんでした。",
                        actionablePrompt: "「\(missed.causalQuestion)」に対する答えを、専門語を噛み砕いた日常表現で1〜2文書き加えましょう。",
                        highlightedSnippet: scan.weakestCausalJumpSnippet
                    )
                )
                highlights.append(missed.title)
            }
        } else {
            // チェックポイント未登録の概念では学科の標準3ステップ因果骨格で代替評価
            let steps = context.disciplineProfile.canonicalSteps
            var hitSteps = 0
            for step in steps {
                let matchedStep = step.signalKeywords.contains { kw in
                    normalizedDraft.contains(kw)
                }
                if matchedStep {
                    hitSteps += 1
                } else {
                    gaps.append(
                        DetectedGap(
                            category: .causalLeap,
                            severity: 2,
                            title: "「\(step.stepTitle)」の視点が不足しています",
                            explanation: step.guidancePrompt,
                            actionablePrompt: step.guidancePrompt,
                            highlightedSnippet: ""
                        )
                    )
                }
            }
            checkpointScore = steps.isEmpty ? 0.7 : Double(hitSteps) / Double(steps.count)
        }

        // 4. 学科特有の「因果短絡トラップ」検出
        var trapPenalty = 0.0
        for trap in context.disciplineProfile.causalLeapTraps {
            if let hit = trap.triggerKeywords.first(where: { normalizedDraft.contains($0) }), causalMarkerCount <= 1 {
                trapPenalty += 0.10
                gaps.append(
                    DetectedGap(
                        category: .causalLeap,
                        severity: 2,
                        title: trap.trapName,
                        explanation: trap.warningMessage,
                        actionablePrompt: trap.repairPrompt,
                        highlightedSnippet: hit
                    )
                )
            }
        }

        // 総合スコア合成
        var totalScore: Double
        if !checkpoints.isEmpty {
            totalScore = discourseComponent * 0.56 + checkpointScore * 0.44 - jumpPenalty - trapPenalty
        } else {
            totalScore = discourseComponent * 0.72 + checkpointScore * 0.28 - jumpPenalty - trapPenalty
        }

        // 絶対鉄則：因果表現（causalConnector / mechanismBridge）がゼロのとき、
        // チェックポイント偶然一致があっても絶対に L2 閾値（0.58）には届かせない！
        var hardBlocking = false
        if causalMarkerCount == 0 {
            totalScore = min(totalScore, 0.36)
            hardBlocking = true
        } else if !checkpoints.isEmpty && Double(satisfiedCheckpointIds.count) / Double(checkpoints.count) < 0.5 {
            totalScore = min(totalScore, 0.52)
            hardBlocking = true
        } else if scan.maxConsecutiveNakedAssertions >= 3 && causalMarkerCount < 2 {
            totalScore = min(totalScore, 0.54)
            hardBlocking = true
        }

        return TripleFilterRuleOutput(
            category: .causalLeap,
            normalizedScore: totalScore,
            gaps: gaps,
            satisfiedCheckpointIds: satisfiedCheckpointIds,
            diagnosticHighlights: highlights,
            hasHardBlockingFailure: hardBlocking
        )
    }

    private func checkpointCoverage(
        _ checkpoint: CausalCheckpoint,
        in normalizedDraft: String,
        discipline: StudyDiscipline
    ) -> (isSatisfied: Bool, richness: Double) {
        let keywords = checkpoint.expectedKeywords.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        guard !keywords.isEmpty else { return (true, 1.0) }

        var matchedCount = 0
        for kw in keywords {
            let normalizedKW = JapaneseScriptClassifier.normalizeTextForAnalysis(kw)
            let equivalents = registry.plainEquivalents(for: normalizedKW, discipline: discipline)
            let directHit = equivalents.contains { candidate in
                let clean = JapaneseScriptClassifier.normalizeTextForAnalysis(candidate)
                guard !clean.isEmpty else { return false }
                if normalizedDraft.contains(clean) {
                    return true
                }
                if japaneseInflectionVariants(of: clean).contains(where: { normalizedDraft.contains($0) }) {
                    return true
                }
                // 平易表現の長いフレーズに含まれる重要語幹（3文字以上）の部分照合も許容
                return clean.count >= 4 && splitMeaningfulChunks(clean).contains(where: { normalizedDraft.contains($0) })
            }
            if directHit {
                matchedCount += 1
            }
        }

        // チェックポイント1件内のキーワード群（多くは同義・言い換え候補）に対し、1〜4語では1語以上、5語以上では1/3以上で達成認定
        let requiredMatches = keywords.count <= 4 ? 1 : max(2, keywords.count / 3)
        let richness = Double(matchedCount) / Double(keywords.count)
        return (matchedCount >= requiredMatches, min(1.0, richness))
    }

    private func japaneseInflectionVariants(of word: String) -> [String] {
        guard word.count >= 2, let last = word.last else { return [] }
        let stem = String(word.dropLast())
        var variants: [String] = []

        // 複合表現（例：「遅くなる」「なくなる」「防げる」）の語幹部抽出
        if word.hasSuffix("くなる") && word.count >= 4 {
            variants.append(String(word.dropLast(2))) // 遅く
        }
        if last == "る" && stem.count >= 2 {
            // 一段動詞・五段ラ行（消える→消え、崩れる→崩れ、壊れる→壊れ）
            variants.append(stem)
        }

        // 五段動詞の基本活用列展開（1字漢語+1字語尾: 防ぐ、守る、減る、増す、勝つ等）
        let godanRows: [Character: [Character]] = [
            "く": ["か", "き", "け", "い"],
            "ぐ": ["が", "ぎ", "げ", "い"],
            "す": ["さ", "し", "せ"],
            "つ": ["た", "ち", "て", "っ"],
            "ぬ": ["な", "に", "ね", "ん"],
            "ぶ": ["ば", "び", "べ", "ん"],
            "む": ["ま", "み", "め", "ん"],
            "る": ["ら", "り", "れ", "っ"],
            "う": ["わ", "い", "え", "っ"]
        ]
        if let endings = godanRows[last], let first = stem.first, JapaneseScriptClassifier.classifyCharacter(first) == .kanji {
            for ending in endings {
                variants.append(stem + String(ending))
            }
        }
        if last == "い" && stem.count >= 1, let first = stem.first, JapaneseScriptClassifier.classifyCharacter(first) == .kanji {
            variants.append(stem + "く")
            variants.append(stem + "さ")
        }

        return variants
    }

    private func splitMeaningfulChunks(_ phrase: String) -> [String] {
        // 「〜」や助詞的な接続を避けつつ、内容のある3〜4文字フレーズを切り出す
        let separators = CharacterSet(charactersIn: "・、。のをにがはへとでや／ ")
        return phrase.components(separatedBy: separators).filter { $0.count >= 3 }
    }
}
