import Foundation

/// 【职责说明】：Ethan Mollick 动态渐进脚手架（T0→T1→T2→T3）与即时释惑协议教练引擎，严格实现 `ISocraticCoach` 协议。
/// 【设计模式】：策略模式 (Strategy) + 渐进脚手架模板生成器 (Scaffold Builder)。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)与纯函数并发安全契约；100% 输出地道自然日语，绝不死扣答案。
public final class SocraticCoachEngine: ISocraticCoach {

    private let textAnalyzer: IJapaneseTextAnalyzer
    private let scanner: CausalAndBoundaryScanner
    private let registry: DisciplineLexiconRegistry

    /// 求助・放弃信号词表：命中任意信号即刻触发「即時釈惑プロトコル」。
    private static let instantRevealTriggerPhrases: [String] = [
        "わからない", "分からない", "わかんない", "わからん", "わからぬ", "分かりません", "わかりません",
        "教えて", "おしえて", "答え", "こたえ", "ヒント", "無理", "むり", "ギブアップ", "ぎぶあっぷ",
        "降参", "こうさん", "パス", "ぱす", "難しい", "むずかしい", "ピンとこない", "イメージできない",
        "思いつかない", "見当がつかない", "知らない", "しらない", "忘れた", "わすれた", "ギブ", "助けて"
    ]

    /// 使用可注入的日语文本分析器、因果边界扫描器与学科词典初始化苏格拉底教练引擎。
    ///
    /// 【业务意图】：解耦苏格拉底追问与评价算法对底层语言学模块的直接构建，便于单测注入自定义依赖。
    /// 【边界条件】：默认参数全为只读 `Sendable` 标准实现。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        textAnalyzer: IJapaneseTextAnalyzer = JapaneseTextAnalyzer(),
        scanner: CausalAndBoundaryScanner = CausalAndBoundaryScanner(),
        registry: DisciplineLexiconRegistry = .shared
    ) {
        self.textAnalyzer = textAnalyzer
        self.scanner = scanner
        self.registry = registry
    }

    // MARK: - ISocraticCoach 实现

    /// 基于概念与三眼诊断报告生成指定阶梯（T0〜T3）的单个聚焦苏格拉底追问卡片。
    ///
    /// 【业务意图】：坚持“每次只问一个核心漏洞”的轻量交互原则，按 T0 核心追问 → T1 生活类比微线索 → T2 二选一结构拆解 → T3 归谬法悖论逐级赋能，并预置清晰的即时释惑答案与低门槛确认题。
    /// 【边界条件】：
    /// 1. 若当前诊断报告已无高危漏洞（L3 迁移阶段），自动生成跨界边界压测题；
    /// 2. 所有阶梯一律附带 `instantRevealAnswer` 与 `rampVerificationQuestion`。
    /// 【副作用说明】：纯计算无副作用。
    public func nextPrompt(
        for concept: ConceptUnit,
        report: GapDiagnosticReport,
        tier: ScaffoldingTier
    ) -> SocraticPrompt {
        let profile = DisciplineDiagnosticProfile.profile(for: concept.discipline)
        let targetGap = selectPrimaryGapCategory(from: report)
        let primaryGapItem = report.gaps.first { $0.category == targetGap } ?? report.gaps.first
        let matchedEntry = resolveRelevantLexiconEntry(concept: concept, report: report)
        let missedCheckpoint = resolveFirstMissedCheckpoint(concept: concept, report: report)
        let focusTerm = report.jargonSuggestions.first?.term ?? matchedEntry?.term ?? concept.title

        let instantReveal = buildInstantRevealAnswer(
            concept: concept,
            targetGap: targetGap,
            focusTerm: focusTerm,
            entry: matchedEntry,
            checkpoint: missedCheckpoint,
            suggestion: report.jargonSuggestions.first,
            profile: profile
        )

        let rampQuestion = buildRampVerificationQuestion(
            concept: concept,
            targetGap: targetGap,
            focusTerm: focusTerm,
            checkpoint: missedCheckpoint
        )

        let hintAnalogy = matchedEntry?.everydayAnalogyHint
            ?? report.jargonSuggestions.first?.everydayAnalogyHint
            ?? profile.fallbackEverydayAnalogies.first
            ?? "台所の料理の手順や学校の順番待ちに例えてみましょう。"

        switch tier {
        case .t0Initial:
            let question = buildT0Question(
                concept: concept,
                targetGap: targetGap,
                focusTerm: focusTerm,
                primaryGap: primaryGapItem,
                checkpoint: missedCheckpoint
            )
            return SocraticPrompt(
                conceptId: concept.id,
                tier: .t0Initial,
                targetGap: targetGap,
                questionText: question,
                hintExample: hintAnalogy,
                binaryChoiceOptions: [],
                instantRevealAnswer: instantReveal,
                rampVerificationQuestion: rampQuestion
            )

        case .t1MicroClue:
            let question = buildT1Question(
                concept: concept,
                targetGap: targetGap,
                focusTerm: focusTerm,
                analogyHint: hintAnalogy,
                checkpoint: missedCheckpoint
            )
            return SocraticPrompt(
                conceptId: concept.id,
                tier: .t1MicroClue,
                targetGap: targetGap,
                questionText: question,
                hintExample: hintAnalogy,
                binaryChoiceOptions: [],
                instantRevealAnswer: instantReveal,
                rampVerificationQuestion: rampQuestion
            )

        case .t2StructureChoice:
            let choicePack = buildT2BinaryChoice(
                concept: concept,
                targetGap: targetGap,
                focusTerm: focusTerm,
                entry: matchedEntry,
                checkpoint: missedCheckpoint,
                profile: profile
            )
            return SocraticPrompt(
                conceptId: concept.id,
                tier: .t2StructureChoice,
                targetGap: targetGap,
                questionText: choicePack.question,
                hintExample: hintAnalogy,
                binaryChoiceOptions: choicePack.options,
                instantRevealAnswer: choicePack.revealOverride ?? instantReveal,
                rampVerificationQuestion: choicePack.rampOverride ?? rampQuestion
            )

        case .t3Reductio:
            let reductioQuestion = buildT3ReductioQuestion(
                concept: concept,
                targetGap: targetGap,
                focusTerm: focusTerm,
                entry: matchedEntry,
                profile: profile
            )
            return SocraticPrompt(
                conceptId: concept.id,
                tier: .t3Reductio,
                targetGap: targetGap,
                questionText: reductioQuestion,
                hintExample: hintAnalogy,
                binaryChoiceOptions: [],
                instantRevealAnswer: instantReveal,
                rampVerificationQuestion: rampQuestion
            )
        }
    }

    /// 评估学习者对当前苏格拉底追问提交的回答，决定直接放行、阶梯升级或即时释惑。
    ///
    /// 【业务意图】：
    /// 1. 检测到「わからない」「教えて」「答え」「ヒント」「無理」等信号时立刻激活「即時釈惑プロトコル」，绝不死扣答案吊胃口；
    /// 2. 针对 T2 二选一题型支持输入 `"A"` / `"B"` / `"1"` / `"2"` 或复述选项内容；
    /// 3. 对开放式回答检验因果衔接、去术语化与核心机理命中情况，给出具体温和的日语点评。
    /// 【边界条件】：
    /// - 空白或仅输入标点视作请求即时释惑；
    /// - 在 T2 阶段仅输入 `"A"` 或 `"B"` 视为有效选择，绝不误判为过短放弃。
    /// 【副作用说明】：纯计算无副作用。
    public func evaluateDialogueResponse(
        _ response: String,
        prompt: SocraticPrompt,
        discipline: StudyDiscipline
    ) -> SocraticEvaluationOutcome {
        let trimmed = response.trimmingCharacters(in: .whitespacesAndNewlines)

        // 1. 最優先チェック：即時釈惑プロトコル（わからない・教えて・答え・ヒント・無理等）
        if isRequestingInstantReveal(trimmed, tier: prompt.tier) {
            let revealFeedback = """
            大丈夫です、ここで立ち止まって丸暗記し直す必要はありません。仕組みの核心をそのままお伝えしますね。

            【すっきり解説】
            \(prompt.instantRevealAnswer)

            【確認のミニ質問】
            \(prompt.rampVerificationQuestion)
            """
            let recommendedAfterReveal: ScaffoldingTier
            switch prompt.tier {
            case .t0Initial: recommendedAfterReveal = .t1MicroClue
            case .t1MicroClue: recommendedAfterReveal = .t1MicroClue
            case .t2StructureChoice: recommendedAfterReveal = .t2StructureChoice
            case .t3Reductio: recommendedAfterReveal = .t2StructureChoice
            }
            return SocraticEvaluationOutcome(
                passed: false,
                didTriggerInstantReveal: true,
                feedbackText: revealFeedback,
                nextRecommendedTier: recommendedAfterReveal,
                masteryBoost: 0
            )
        }

        // 2. T2 二択構造分解モードの評価
        if prompt.tier == .t2StructureChoice && prompt.binaryChoiceOptions.count >= 2 {
            return evaluateT2ChoiceResponse(trimmed, prompt: prompt, discipline: discipline)
        }

        // 3. 開放記述（T0 / T1 / T3）の評価
        let profile = DisciplineDiagnosticProfile.profile(for: discipline)
        let normalizedResp = JapaneseScriptClassifier.normalizeTextForAnalysis(trimmed)
        let scan = scanner.scan(text: normalizedResp)
        let jargons = textAnalyzer.detectJargonTerms(in: normalizedResp, discipline: discipline)
        let histogram = JapaneseScriptClassifier.analyzeHistogram(in: normalizedResp)

        let hasCausalOrMechanism = (scan.causalConnectorCount + scan.mechanismBridgeCount) >= 1 ||
            profile.mechanismActionVerbs.contains(where: { normalizedResp.contains($0) })
        let hasBoundarySignal = (scan.boundaryMarkerCount + scan.extremeCollapseMarkerCount) >= 1 ||
            normalizedResp.contains("限界") || normalizedResp.contains("例外") || normalizedResp.contains("逆")
        let hasAnalogySignal = scan.analogyMarkerCount >= 1 || normalizedResp.contains("みたい") || normalizedResp.contains("例え")

        // 正解解説文に含まれる重要キーワード（3文字以上）との意味的接点を確認
        let coreNouns = extractSemanticAnchors(from: prompt.instantRevealAnswer)
        let semanticHits = coreNouns.filter { normalizedResp.contains($0) }.count

        let sufficientLength = histogram.contentCharacters >= 12
        let minimalJargonEscape = jargons.count <= 1

        let passed: Bool
        switch prompt.targetGap {
        case .jargonCopOut:
            passed = sufficientLength && minimalJargonEscape && (hasAnalogySignal || hasCausalOrMechanism || semanticHits >= 1)
        case .causalLeap:
            passed = sufficientLength && hasCausalOrMechanism && (semanticHits >= 1 || histogram.contentCharacters >= 24)
        case .boundaryFragility:
            passed = sufficientLength && (hasBoundarySignal || semanticHits >= 1) && (hasCausalOrMechanism || histogram.contentCharacters >= 22)
        }

        if passed {
            let nextTier = nextHigherTier(from: prompt.tier)
            let praise: String
            switch prompt.targetGap {
            case .jargonCopOut:
                praise = "見事な言い換えです！専門語に逃げず、聞き手の頭に映像が浮かぶ言葉へ翻訳できています。この表現を本文へ取り込みましょう。"
            case .causalLeap:
                praise = "バッチリ因果の歯車が噛み合いました！「なぜそう動くのか」の中間メカニズムがしっかり言葉になっています。下書きにそのまま反映して診断を再実行しましょう。"
            case .boundaryFragility:
                praise = "鋭い境界条件の見極めです！例外や限界がどこにあるかを捉えられており、どの聞き手にも揺るがない L3 視点が身についています。"
            }
            return SocraticEvaluationOutcome(
                passed: true,
                didTriggerInstantReveal: false,
                feedbackText: praise,
                nextRecommendedTier: nextTier,
                masteryBoost: 1
            )
        }

        // 不合格時：既に T3 帰謬段階であれば原地ループを絶ち、T3 帰謬の深掘り解説＋低ハードル変式確認質問を即時提示する
        if prompt.tier == .t3Reductio {
            let leadDiagnosis: String
            if !minimalJargonEscape {
                let term = jargons.first?.term ?? "専門用語"
                let alt = jargons.first?.plainReplacements.first ?? "身近な動き"
                leadDiagnosis = "「\(term)」を「\(alt)」などの平易な言葉に言い換えるあと一歩まで来ています！"
            } else if prompt.targetGap == .boundaryFragility && !hasBoundarySignal {
                leadDiagnosis = "前提が崩れる極端な境界条件の急所を、ここで一度整理しましょう。"
            } else if prompt.targetGap == .causalLeap && !hasCausalOrMechanism {
                leadDiagnosis = "極論の矛盾から本物の因果メカニズムへ繋ぐ橋をここで共有しますね。"
            } else {
                leadDiagnosis = "惜しいところです！ここで迷わせ続けず、T3 帰謬の核心を共有しますね。"
            }

            let t3FallbackFeedback = """
            \(leadDiagnosis)

            【T3 帰謬の種明かし・すっきり解説】
            \(prompt.instantRevealAnswer)

            【低ハードル確認ミニ質問】
            \(prompt.rampVerificationQuestion)
            """
            return SocraticEvaluationOutcome(
                passed: false,
                didTriggerInstantReveal: true,
                feedbackText: t3FallbackFeedback,
                nextRecommendedTier: .t2StructureChoice,
                masteryBoost: 0
            )
        }

        // T0〜T2 不合格時：行き詰まりを防ぐため段階的に脚手架（T0→T1→T2→T3）を1つ進める
        let nextTier = nextHigherTier(from: prompt.tier)
        let coachingHint: String
        if !minimalJargonEscape {
            let term = jargons.first?.term ?? "専門用語"
            let alt = jargons.first?.plainReplacements.first ?? "身近な動き"
            coachingHint = "「\(term)」がまだそのまま残っています。次のステップでは「\(alt)」という日常の言葉に置き換えて考えてみましょう。"
        } else if prompt.targetGap == .causalLeap && !hasCausalOrMechanism {
            coachingHint = "結論には触れられていますが、「なぜ／〜によって」の途中の仕組みがあと一歩です。より具体的なヒントで一緒に確認しましょう。"
        } else if prompt.targetGap == .boundaryFragility && !hasBoundarySignal {
            coachingHint = "通常の流れは掴めています。もう一歩踏み込んで「もし極端な条件だったら／例外が起きたらどう崩れるか」に焦点を絞ってみましょう。"
        } else {
            coachingHint = "方向性は悪くありません。もう一段わかりやすい\(nextTier.japaneseTitle)を使って一緒に整理しましょう。"
        }

        return SocraticEvaluationOutcome(
            passed: false,
            didTriggerInstantReveal: false,
            feedbackText: coachingHint,
            nextRecommendedTier: nextTier,
            masteryBoost: 0
        )
    }

    // MARK: - 内部プロンプト構築ヘルパー

    private func selectPrimaryGapCategory(from report: GapDiagnosticReport) -> GapCategory {
        // 既に深刻なギャップがあればその最優先カテゴリを選択（L2判定と同じ因果優先順）
        if let severeCausal = report.gaps.first(where: { $0.category == .causalLeap && $0.severity >= 3 }) {
            return severeCausal.category
        }
        if let severeJargon = report.gaps.first(where: { $0.category == .jargonCopOut && $0.severity >= 3 }) {
            return severeJargon.category
        }
        if let anyGap = report.gaps.first {
            return anyGap.category
        }
        return .boundaryFragility
    }

    private func resolveRelevantLexiconEntry(concept: ConceptUnit, report: GapDiagnosticReport) -> LexiconEntry? {
        if let jargon = report.jargonSuggestions.first,
           let entry = registry.lookup(termOrAlias: jargon.term, discipline: concept.discipline) {
            return entry
        }
        if let titleEntry = registry.lookup(termOrAlias: concept.title, discipline: concept.discipline) {
            return titleEntry
        }
        return registry.searchEntries(matching: concept.title, discipline: concept.discipline).first
    }

    private func resolveFirstMissedCheckpoint(concept: ConceptUnit, report: GapDiagnosticReport) -> CausalCheckpoint? {
        let satisfied = Set(report.satisfiedCheckpointIds)
        return concept.checkpoints.first { !satisfied.contains($0.id) }
    }

    private func buildT0Question(
        concept: ConceptUnit,
        targetGap: GapCategory,
        focusTerm: String,
        primaryGap: DetectedGap?,
        checkpoint: CausalCheckpoint?
    ) -> String {
        switch targetGap {
        case .jargonCopOut:
            return "あなたのメモにある「\(focusTerm)」という言葉を、相手が\(concept.targetAudience.audienceNoun)だと仮定して一切使わずに伝えるとしたら、日常の「どんな動き・約束」に言い換えられますか？"
        case .causalLeap:
            if let cp = checkpoint {
                return "「\(concept.title)」について、\(cp.causalQuestion) 途中の仕組みを「〜によって〜になるから」と1文で繋いでみてください。"
            }
            if let snippet = primaryGap?.highlightedSnippet, !snippet.isEmpty {
                return "「\(snippet)」の部分について、なぜ前の状態からこの結果が起きるのか、間の歯車を1つだけ言葉にしてみませんか？"
            }
            return "「\(concept.title)」は、結局どんな困りごとを「どういう仕組みで」解決しているのでしょうか？原因から結果まで1文で教えてください。"
        case .boundaryFragility:
            return "「\(concept.title)」が普段うまく働くことは書けています。逆に「この前提が崩れたら・極端な状況になったら成り立たなくなる」のはどんなときですか？"
        }
    }

    private func buildT1Question(
        concept: ConceptUnit,
        targetGap: GapCategory,
        focusTerm: String,
        analogyHint: String,
        checkpoint: CausalCheckpoint?
    ) -> String {
        switch targetGap {
        case .jargonCopOut:
            return "ヒントです。「\(focusTerm)」は日常で言えば【\(analogyHint)】に似ています。この身近なイメージを借りて、今なら自分の言葉でどう説明できますか？"
        case .causalLeap:
            let cpPart = checkpoint.map { "（特に「\($0.title)」のつながり）" } ?? ""
            return "思考の足場です。この仕組みを【\(analogyHint)】に重ねてみると\(cpPart)、なぜ結果が変わるのか見えてきませんか？「〜すると〜になるから」の形で答えてみましょう。"
        case .boundaryFragility:
            return "境界のヒントです。【\(analogyHint)】の例えで考えたとき、もし量が100倍に膨らんだり大事な部品が1つ壊れたりしたら何が起きますか？"
        }
    }

    private func buildT2BinaryChoice(
        concept: ConceptUnit,
        targetGap: GapCategory,
        focusTerm: String,
        entry: LexiconEntry?,
        checkpoint: CausalCheckpoint?,
        profile: DisciplineDiagnosticProfile
    ) -> (question: String, options: [String], revealOverride: String?, rampOverride: String?) {

        let soundBody: String
        let flawedBody: String
        let stem: String
        var revealOverride: String?
        var rampOverride: String?

        if let entry {
            switch targetGap {
            case .jargonCopOut:
                let plain = entry.plainReplacements.first ?? entry.coreCausalMechanism
                stem = "「\(entry.term)」を\(concept.targetAudience.audienceNoun)向けに言い換えるとしたら、核心を正しく残しているのはどちらですか？（AまたはBでお答えください）"
                soundBody = "\(plain)（日常の動作で役割を説明）"
                flawedBody = "\(entry.term)という高度な専門規定・処理そのものをそのまま適用する技術用語のこと"
                revealOverride = "「\(entry.term)」の本質は「\(plain)」です。身近に例えると、\(entry.everydayAnalogyHint)"
                rampOverride = "では、今の言い換えを自分の言葉で20文字くらいに縮めて書いてみてください。"

            case .causalLeap:
                stem = "「\(entry.term)」において目的の結果が生まれる一番の理由は、次のどちらの仕組みに近いですか？（AまたはBでお答えください）"
                soundBody = entry.coreCausalMechanism
                flawedBody = "\(entry.term)の名称や形式さえ設定しておけば、途中の制約やトレードオフなしに無条件で理想通りに解決するため。"
                revealOverride = "核心のメカニズムは次の通りです：\(entry.coreCausalMechanism)（たとえ：\(entry.everydayAnalogyHint)）"
                rampOverride = "もしこの真ん中の働きが1つ抜け落ちたら、結局どんな困ったことが起きてしまいますか？"

            case .boundaryFragility:
                stem = "「\(entry.term)」について、前提が崩れて限界や注意点が出るケースとして正しいのはどちらですか？（AまたはBでお答えください）"
                soundBody = entry.boundaryWarningHint
                flawedBody = "一度正しい手順で適用すれば、極端な負荷や例外状況でも問題や副作用は原則として一切生じない。"
                revealOverride = "ここが最大の境界線です：\(entry.boundaryWarningHint)"
                rampOverride = "この注意点を自分の素描へ「ただし〜」の1文で加えるとしたら、どう書きますか？"
            }
        } else if let template = profile.t2Templates.first(where: { $0.gapCategory == targetGap }) ?? profile.t2Templates.first {
            stem = "「\(concept.title)」について整理しましょう。\(template.questionStem)（AまたはBでお答えください）"
            soundBody = stripOptionPrefix(template.soundOption)
            flawedBody = stripOptionPrefix(template.flawedOption)
            revealOverride = template.revealExplanation
            rampOverride = template.rampQuestion
        } else {
            stem = "「\(focusTerm)」の働きについて、本質に近い説明はどちらですか？（AまたはBでお答えください）"
            soundBody = checkpoint?.causalQuestion ?? "原因から結果まで途中の仕組みや条件・限界を伴って連動する構造になっている"
            flawedBody = "例外条件や途中の働きは関係なく、言葉やルールを当てはめれば常に同じ結果になる"
        }

        // concept.id に基づいて A/B の正解配置を決定論的に変化させ、毎回 A が正解になる単調さを防ぐ
        let soundIsA = isSoundOptionPlacedAtA(conceptId: concept.id)
        let optionA = "A: \(soundIsA ? soundBody : flawedBody)"
        let optionB = "B: \(soundIsA ? flawedBody : soundBody)"

        return (stem, [optionA, optionB], revealOverride, rampOverride)
    }

    private func buildT3ReductioQuestion(
        concept: ConceptUnit,
        targetGap: GapCategory,
        focusTerm: String,
        entry: LexiconEntry?,
        profile: DisciplineDiagnosticProfile
    ) -> String {
        if let entry {
            return "あえて逆の極論をぶつけてみます。もし「\(entry.term)」に一切の限界も欠点もないとしたら、次の矛盾はどう説明しますか？【\(entry.boundaryWarningHint)】——どこに歯止めが必要でしょう？"
        }
        if let template = profile.t3ReductioTemplates.first {
            return "「\(concept.title)」について少し意地悪な問いを1つだけ。\(template)"
        }
        return "もし「\(focusTerm)」がどんな極端な条件（ゼロや無限大・最悪の故障）でも100%例外なく成り立つとしたら、現実のトラブルはなぜ起きるのでしょう？壊れる境界を1つ挙げてみてください。"
    }

    private func buildInstantRevealAnswer(
        concept: ConceptUnit,
        targetGap: GapCategory,
        focusTerm: String,
        entry: LexiconEntry?,
        checkpoint: CausalCheckpoint?,
        suggestion: JargonRewriteSuggestion?,
        profile: DisciplineDiagnosticProfile
    ) -> String {
        if let entry {
            switch targetGap {
            case .jargonCopOut:
                let plain = entry.plainReplacements.joined(separator: "・")
                return "「\(entry.term)」を平たく言い換えると「\(plain)」です。身近なイメージで言えば、\(entry.everydayAnalogyHint) \(entry.coreCausalMechanism)"
            case .causalLeap:
                return "「\(entry.term)」の因果の歯車はこう噛み合っています。\(entry.coreCausalMechanism) 身近な例：\(entry.everydayAnalogyHint)"
            case .boundaryFragility:
                return "「\(entry.term)」が見落とされがちな限界線はこちらです。\(entry.boundaryWarningHint)"
            }
        }

        if let suggestion {
            let plain = suggestion.plainReplacements.first ?? "日常の働き"
            return "「\(suggestion.term)」は日常語なら「\(plain)」と表せます。\(suggestion.everydayAnalogyHint)"
        }

        if !concept.modelPlainDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return concept.modelPlainDraft
        }

        if let cp = checkpoint {
            let kwSummary = cp.expectedKeywords.joined(separator: "・")
            return "「\(concept.title)」における「\(cp.title)」の要点は、「\(kwSummary)」が連動して働く点にあります。\(profile.fallbackEverydayAnalogies.first ?? "")"
        }

        return "「\(concept.title)」の核心は、\(concept.discipline.diagnosticFocusHint) 身近なたとえ：\(profile.fallbackEverydayAnalogies.first ?? "")"
    }

    private func buildRampVerificationQuestion(
        concept: ConceptUnit,
        targetGap: GapCategory,
        focusTerm: String,
        checkpoint: CausalCheckpoint?
    ) -> String {
        switch targetGap {
        case .jargonCopOut:
            return "いまの解説を踏まえて、「\(focusTerm)」という専門語を使わずに一言で言い直すと何と言えますか？"
        case .causalLeap:
            if let cp = checkpoint {
                return "では確認です。「\(cp.title)」で一番大切な「なぜそうなるか」を10〜20文字の自分の言葉で言ってみましょう。"
            }
            return "では確認として、「何が原因で、何が起きるのか」を1行だけ自分の言葉で言い直してみませんか？"
        case .boundaryFragility:
            return "最後に確認です。この「\(concept.title)」が成り立たなくなる条件をたった1つだけ挙げるとしたら何ですか？"
        }
    }

    // MARK: - 応答解析ヘルパー

    private func isRequestingInstantReveal(_ trimmed: String, tier: ScaffoldingTier) -> Bool {
        if trimmed.isEmpty {
            return true
        }
        // T2 二択における「A」「B」「1」「2」選択は救助信号にしない
        if tier == .t2StructureChoice {
            let upper = trimmed.uppercased()
            if ["A", "B", "1", "2", "Ａ", "Ｂ", "１", "２"].contains(upper) {
                return false
            }
        }
        if trimmed == "?" || trimmed == "？" || trimmed.count < 2 {
            return true
        }
        let lower = trimmed.lowercased()
        return Self.instantRevealTriggerPhrases.contains { lower.contains($0) }
    }

    private func evaluateT2ChoiceResponse(
        _ trimmed: String,
        prompt: SocraticPrompt,
        discipline: StudyDiscipline
    ) -> SocraticEvaluationOutcome {
        let normalized = JapaneseScriptClassifier.normalizeTextForAnalysis(trimmed)
        let upper = normalized.uppercased()

        let optA = prompt.binaryChoiceOptions[0]
        let optB = prompt.binaryChoiceOptions[1]

        let selectedIndex: Int?
        if upper == "A" || upper == "1" || upper.hasPrefix("A:") || upper.hasPrefix("A：") || upper.hasPrefix("Aが") || upper.hasPrefix("Aだ") || upper.hasPrefix("Aの") || normalized.contains("最初") {
            selectedIndex = 0
        } else if upper == "B" || upper == "2" || upper.hasPrefix("B:") || upper.hasPrefix("B：") || upper.hasPrefix("Bが") || upper.hasPrefix("Bだ") || upper.hasPrefix("Bの") || normalized.contains("2番") {
            selectedIndex = 1
        } else {
            // 選択肢テキストの語句を複写・要約して答えた場合の一致度比較
            let overlapA = semanticOverlapCount(response: normalized, reference: optA)
            let overlapB = semanticOverlapCount(response: normalized, reference: optB)
            if overlapA > overlapB && overlapA >= 1 {
                selectedIndex = 0
            } else if overlapB > overlapA && overlapB >= 1 {
                selectedIndex = 1
            } else {
                selectedIndex = nil
            }
        }

        guard let chosenIdx = selectedIndex else {
            return SocraticEvaluationOutcome(
                passed: false,
                didTriggerInstantReveal: false,
                feedbackText: "「A」か「B」のどちらに近いかをまず選んでみてください（迷うときは「わからない」と打てばすぐ解説します）。",
                nextRecommendedTier: .t2StructureChoice,
                masteryBoost: 0
            )
        }

        let soundIsA = isSoundOptionPlacedAtA(conceptId: prompt.conceptId)
        // 外部構築のカスタムプロンプトにも頑健に対応するため、中身の特徴も照合
        let heuristicSoundIndex = inferSoundOptionIndex(optA: optA, optB: optB, revealAnswer: prompt.instantRevealAnswer)
        let expectedSoundIndex = heuristicSoundIndex ?? (soundIsA ? 0 : 1)

        if chosenIdx == expectedSoundIndex {
            let label = chosenIdx == 0 ? "A" : "B"
            return SocraticEvaluationOutcome(
                passed: true,
                didTriggerInstantReveal: false,
                feedbackText: "大正解（\(label)）です！構造の急所を正確に射抜いています。このまま自分の言葉で下書きに1文足して、境界条件も試してみましょう。",
                nextRecommendedTier: .t3Reductio,
                masteryBoost: 1
            )
        } else {
            let wrongLabel = chosenIdx == 0 ? "A" : "B"
            let rightLabel = expectedSoundIndex == 0 ? "A" : "B"
            return SocraticEvaluationOutcome(
                passed: false,
                didTriggerInstantReveal: true,
                feedbackText: """
                惜しいです！\(wrongLabel) は一見もっともらしい定番の落とし穴で、本当は \(rightLabel) が核心です。

                【すっきり解説】
                \(prompt.instantRevealAnswer)

                【確認のミニ質問】
                \(prompt.rampVerificationQuestion)
                """,
                nextRecommendedTier: .t3Reductio,
                masteryBoost: 0
            )
        }
    }

    private func isSoundOptionPlacedAtA(conceptId: UUID) -> Bool {
        let sum = conceptId.uuidString.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return sum % 2 == 0
    }

    private func inferSoundOptionIndex(optA: String, optB: String, revealAnswer: String) -> Int? {
        let flawedMarkers = ["一切", "無条件", "自動的に", "感情的に", "誤差は一切", "例外は一切", "100%置き換わ", "関係しない"]
        let scoreA = semanticOverlapCount(response: optA, reference: revealAnswer) -
            flawedMarkers.filter { optA.contains($0) }.count * 3
        let scoreB = semanticOverlapCount(response: optB, reference: revealAnswer) -
            flawedMarkers.filter { optB.contains($0) }.count * 3
        if scoreA == scoreB { return nil }
        return scoreA > scoreB ? 0 : 1
    }

    private func nextHigherTier(from tier: ScaffoldingTier) -> ScaffoldingTier {
        switch tier {
        case .t0Initial: return .t1MicroClue
        case .t1MicroClue: return .t2StructureChoice
        case .t2StructureChoice: return .t3Reductio
        case .t3Reductio: return .t3Reductio
        }
    }

    private func stripOptionPrefix(_ text: String) -> String {
        if text.hasPrefix("A: ") || text.hasPrefix("B: ") {
            return String(text.dropFirst(3))
        }
        return text
    }

    private func extractSemanticAnchors(from text: String) -> [String] {
        let separators = CharacterSet(charactersIn: "、。「」『』（）・：: \n")
        return text
            .components(separatedBy: separators)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.count >= 3 && $0.count <= 14 }
    }

    private func semanticOverlapCount(response: String, reference: String) -> Int {
        let anchors = extractSemanticAnchors(from: reference)
        return anchors.filter { response.contains($0) }.count
    }
}
