import XCTest
@testable import KataruNote

/// 【职责说明】：费曼学习闭环核心教学引擎测试套件，覆盖三眼照妖镜、单维度规则、苏格拉底递进脚手架、五阶段状态机与日常比喻评估器。
/// 【设计模式】：测试夹具模式 (Test Fixture) + 状态转移矩阵校验。
/// 【设计原则】：遵循单一职责原则(SRP)与零注水实证原则，所有断言均使用地道日语样例检验教学闭环算法与防作弊拦截边界。
final class FeynmanPedagogyTests: XCTestCase {

    private var tripleFilter: FeynmanTripleFilterEngine!
    private var socraticCoach: SocraticCoachEngine!
    private var stateMachine: FeynmanStateMachine!
    private var analogyEvaluator: AnalogyQualityEvaluator!
    private var textAnalyzer: JapaneseTextAnalyzer!
    private var scanner: CausalAndBoundaryScanner!
    private var registry: DisciplineLexiconRegistry!

    override func setUp() {
        super.setUp()
        registry = DisciplineLexiconRegistry.shared
        scanner = CausalAndBoundaryScanner()
        textAnalyzer = JapaneseTextAnalyzer(scanner: scanner, registry: registry)
        tripleFilter = FeynmanTripleFilterEngine(
            textAnalyzer: textAnalyzer,
            scanner: scanner,
            registry: registry
        )
        socraticCoach = SocraticCoachEngine(
            textAnalyzer: textAnalyzer,
            scanner: scanner,
            registry: registry
        )
        stateMachine = FeynmanStateMachine()
        analogyEvaluator = AnalogyQualityEvaluator(
            textAnalyzer: textAnalyzer,
            scanner: scanner,
            registry: registry
        )
    }

    override func tearDown() {
        analogyEvaluator = nil
        stateMachine = nil
        socraticCoach = nil
        tripleFilter = nil
        textAnalyzer = nil
        scanner = nil
        registry = nil
        super.tearDown()
    }

    // MARK: - 1. 三眼照妖镜诊断与等级封顶校验

    /// 验证极端短文本或仅照抄标题的草稿被严格判为 `L0`（白紙未到達）且不除零异常。
    ///
    /// 【业务意图】：防止用户仅输入标题或寥寥数字即蒙混过关进入下阶段或获得虚高掌握度评分。
    /// 【边界条件】：空字符串、纯空白换行、不足 15 字、以及与概念标题完全同文的草稿。
    /// 【副作用说明】：纯函数诊断无副作用。
    func testTripleFilterRejectsEmptyAndTitleEchoDraftsAsL0() {
        let concept = makeAppliedITConcept()

        for tinyDraft in ["", "   \n  ", "排他制御", "ロックの仕組み。"] {
            let report = tripleFilter.evaluate(concept: concept, draftText: tinyDraft, audience: .elementaryChild)
            XCTAssertEqual(report.recommendedMastery, .l0Unstarted, "极短或照抄草稿「\(tinyDraft)」必须判为 L0")
            XCTAssertLessThanOrEqual(report.overallFeynmanScore, 24.0)
            XCTAssertFalse(report.gaps.isEmpty, "L0 草稿应生成引导填补漏洞")
            XCTAssertFalse(report.summaryFeedback.isEmpty)
        }
    }

    /// 验证“只堆专业黑话、缺乏因果连接与反例边界”的草稿被三眼照妖镜严格封顶在 `L1`（用語丸暗記）。
    ///
    /// 【业务意图】：落实费曼核心原则「専門用語を並べるだけでは理解したとは言えない」，即使字数较多也绝不能越级升至 L2/L3。
    /// 【边界条件】：高密度的応用IT / 民法用語串联，不含「なぜなら」「そのため」「ただし」等因果或境界标志词。
    /// 【副作用说明】：纯函数无副作用。
    func testTripleFilterCapsJargonStuffingWithoutCausalityAtL1() {
        let itConcept = makeAppliedITConcept()
        let jargonOnlyDraft = """
        排他制御はトランザクションの整合性を保証する手法であり、ACID特性と分離レベルおよびロック機構から構成される。
        またデッドロックとファントムリードやダーティリードやロールバックやインデックスやシリアライザビリティによってシステムを制御する。
        最後にスナップショット分離やオプティミスティックロックや非正規化も利用される。
        """

        let report = tripleFilter.evaluate(concept: itConcept, draftText: jargonOnlyDraft, audience: .highSchoolPeer)

        XCTAssertEqual(
            report.recommendedMastery,
            .l1JargonEcho,
            "只堆砌黑话且缺乏因果链与边界条件的草稿必须严格封顶在 L1"
        )
        XCTAssertLessThanOrEqual(report.overallFeynmanScore, 59.0)
        XCTAssertFalse(report.jargonSuggestions.isEmpty, "应检出大量未做白话解释的专业术语")
        XCTAssertTrue(
            report.gaps.contains { $0.category == .jargonCopOut },
            "应产出 jargonCopOut 用语逃避漏洞"
        )
        XCTAssertTrue(
            report.gaps.contains { $0.category == .causalLeap },
            "缺少因果推演链条时应产出 causalLeap 因果断层漏洞"
        )

        // 再以民法概念交叉验证「用語逃げ」封顶逻辑
        let lawConcept = ConceptUnit(
            deckId: UUID(),
            title: "債務不履行と解除権",
            rubyTitle: "さいむふりこうとかいじょけん",
            discipline: .civilAdminLaw,
            checkpoints: [
                CausalCheckpoint(
                    title: "催告と帰責事由の流れ",
                    causalQuestion: "なぜ相手が約束を破ったとき原則まず待ってから契約を白紙にできるのか？",
                    expectedKeywords: ["約束", "期限", "白紙"]
                )
            ]
        )
        let legalJargonDraft = """
        債務不履行は履行遅滞・履行不能・不完全履行に分類され、法定解除権の行使には原則として相当期間の催告を要する。
        なお同時履行の抗弁権と危険負担および損害賠償請求権は民法典の条文要件に基づき帰責事由の有無に応じて適用される。
        """
        let lawReport = tripleFilter.evaluate(concept: lawConcept, draftText: legalJargonDraft, audience: .domainNovice)
        XCTAssertLessThanOrEqual(lawReport.recommendedMastery, .l1JargonEcho)
        XCTAssertFalse(lawReport.jargonSuggestions.isEmpty)
    }

    /// 验证具备白话通俗表达、清晰因果机制桥梁、反例边界且打通核心检查点的讲解获得 `L2` 或 `L3`。
    ///
    /// 【业务意图】：验证正向激励闭环：当学习者真正脱掉术语拐杖并讲清“原因→机制→结果＋例外边界”时，系统精准给予高分与晋级认定。
    /// 【边界条件】：构造分别满足 L2 与全部 L3 门槛（>= 55字、>= 2句、无未释义术语、打通 80%+ 检查点、含因果与边界反例）的日语范文。
    /// 【副作用说明】：纯函数无副作用。
    func testTripleFilterRewardsClearCausalAndBoundaryProseWithL2OrL3() {
        let concept = makeAppliedITConcept()
        let masteryProse = """
        たとえばノートを1冊だけ置いた部屋で、2人が同じページに文字を書くと文章がごちゃごちゃに混ざってしまう。
        そのため、誰か1人が書いている間は扉に「いま使っています」と札を掛けて次の人を待たせる仕組みがある。
        つまりこの順番待ちのおかげで、途中の書き損じが消えて記録が壊れるのを防げるからだ。
        ただし、もし書く人ではなく「ノートを見るだけ」の人たちであれば互いに中身を書き換えないため、待たせなくても例外として安全にそのまま見られる。
        一方で、Aさんが赤いペンを握ったまま青いペンを待ち、Bさんが青いペンを握ったまま赤いペンを待つ場合は、2人とも動けなくなる限界が起きるため、決めた時間だけで一方をやり直す。
        """

        let report = tripleFilter.evaluate(concept: concept, draftText: masteryProse, audience: .highSchoolPeer)

        XCTAssertGreaterThanOrEqual(
            report.recommendedMastery,
            .l2CausalClosure,
            "无黑话且因果闭环与边界齐全的讲解至少应达到 L2"
        )
        XCTAssertEqual(report.recommendedMastery, .l3TransferMastery, "全维度达标应获 L3 迁移自在判定")
        XCTAssertGreaterThanOrEqual(report.overallFeynmanScore, 82.0)
        XCTAssertGreaterThanOrEqual(report.clarityScore, 0.72)
        XCTAssertGreaterThanOrEqual(report.causalClosureScore, 0.74)
        XCTAssertGreaterThanOrEqual(report.boundaryCompletenessScore, 0.62)
        XCTAssertTrue(
            report.jargonSuggestions.isEmpty,
            "全程使用通俗日语且已有解释，不应再报术语逃避，实际残留：\(report.jargonSuggestions.map(\.term))"
        )
        XCTAssertEqual(report.satisfiedCheckpointIds.count, concept.checkpoints.count)
    }

    /// 验证同一篇中等汉字浓度讲解面对不同受众（小学生 vs 面试官）时，`clarityScore` 与可读性呈现严格单调差异且遵守 OCP 规则注入。
    ///
    /// 【业务意图】：确认三眼照妖镜的受众降维约束（面向小学生要求最高白话度）以及 `ITripleFilterRule` 规则可插拔开闭原则。
    /// 【边界条件】：验证自定义 `ITripleFilterRule` 阻断开关可将本来 L3 的文本降级，证明管线完全依赖规则插件而非硬编码。
    /// 【副作用说明】：纯内存计算。
    func testTripleFilterAudienceSensitivityAndCustomRulePluginExtensibility() {
        let concept = makeAppliedITConcept()
        let moderateDraft = """
        たとえば一本の狭い橋を同時に両側から渡ろうとすると衝突するため、片側ずつ通行許可の札を渡して順番待ちをさせる。
        なぜなら互いに自分の順序を譲らず鍵を待ち続ける状態になると全員が動かなくなるからだ。
        ただし緊急の救急車両が来たときや待ち時間が長すぎる例外では強制的に通路を空けてやり直す。
        """

        let childReport = tripleFilter.evaluate(concept: concept, draftText: moderateDraft, audience: .elementaryChild)
        let panelReport = tripleFilter.evaluate(concept: concept, draftText: moderateDraft, audience: .interviewPanel)
        XCTAssertGreaterThanOrEqual(panelReport.readability.plainJapaneseScore, childReport.readability.plainJapaneseScore)

        /// 注入一个自定义阻断规则，检验 OCP 扩展能力
        final class StrictExampleBlockingRule: ITripleFilterRule {
            let category: GapCategory = .boundaryFragility
            func evaluate(context: TripleFilterContext) -> TripleFilterRuleOutput {
                TripleFilterRuleOutput(
                    category: .boundaryFragility,
                    normalizedScore: 0.25,
                    gaps: [
                        DetectedGap(
                            category: .boundaryFragility,
                            severity: 3,
                            title: "カスタム境界検証ルール未達",
                            explanation: "数値閾値に基づく失敗事例が不足しています。",
                            actionablePrompt: "具体的な件数・秒数の極端ケースを補ってください。"
                        )
                    ],
                    hasHardBlockingFailure: true
                )
            }
        }

        let customEngine = FeynmanTripleFilterEngine(
            textAnalyzer: textAnalyzer,
            scanner: scanner,
            registry: registry,
            rules: [
                JargonCopOutFilterRule(),
                CausalLeapFilterRule(),
                StrictExampleBlockingRule()
            ]
        )
        let customReport = customEngine.evaluate(concept: concept, draftText: moderateDraft, audience: .highSchoolPeer)
        XCTAssertLessThanOrEqual(customReport.boundaryCompletenessScore, 0.26)
        XCTAssertLessThan(customReport.recommendedMastery, .l3TransferMastery)
    }

    /// 验证单条诊断规则（`CausalLeapFilterRule` 与 `BoundaryFragilityFilterRule`）各自独立的脆弱点拦截逻辑。
    ///
    /// 【业务意图】：直接对单一规则插件进行边界单元测试，校验绝对断定词「絶対に／必ず／常に」触发高危边界漏洞。
    /// 【边界条件】：绝对化表述无例外条件 vs 明确点出反例例外条件。
    /// 【副作用说明】：纯函数无副作用。
    func testIndividualTripleFilterRulesCaptureAbsoluteAssertionsAndCausalLinks() {
        let concept = makeAppliedITConcept()
        let extremeDraft = "この方法は絶対に安全であり、どんな状況でも必ず100%完璧に動作し、例外は常に一切起きない。"
        let readability = textAnalyzer.analyzeReadability(text: extremeDraft, audience: .highSchoolPeer)
        let histogram = JapaneseScriptClassifier.analyzeHistogram(in: extremeDraft)
        let sentences = JapaneseScriptClassifier.segmentSentences(in: extremeDraft)
        let scanResult = scanner.scan(text: extremeDraft)
        let context = TripleFilterContext(
            concept: concept,
            draftText: extremeDraft,
            audience: .highSchoolPeer,
            readability: readability,
            histogram: histogram,
            sentences: sentences,
            scanResult: scanResult,
            detectedJargons: [],
            lexiconMatches: [],
            disciplineProfile: DisciplineDiagnosticProfile.profile(for: .appliedIT)
        )

        let boundaryOutput = BoundaryFragilityFilterRule(scanner: scanner, registry: registry).evaluate(context: context)
        XCTAssertLessThan(boundaryOutput.normalizedScore, 0.50, "堆砌「絶対・必ず・常に・100%」且无反例应大幅扣减边界完整分")
        XCTAssertFalse(boundaryOutput.gaps.isEmpty)

        let causalOutput = CausalLeapFilterRule().evaluate(context: context)
        XCTAssertLessThan(causalOutput.normalizedScore, 0.50, "缺乏任何因果推理连词与检查点覆盖应判定因果分不足")
        XCTAssertTrue(causalOutput.gaps.contains { $0.category == .causalLeap })
    }

    // MARK: - 2. SocraticCoachEngine 4 阶脚手架、秒透与归谬防死循环

    /// 验证用户回复「わからない」「教えて」等求救词时，立即触发 `didTriggerInstantReveal == true`，零惩罚安全垫底。
    ///
    /// 【业务意图】：体现面向日本用户的「わからないと言われたら即座に噛み砕いて開示する」低羞耻感教学原则。
    /// 【边界条件】：测试「わからない」「わかりません」「教えて」「ギブアップ」「全然思いつかない」等全部常见求救表达及不同脚手架层级。
    /// 【副作用说明】：纯函数无副作用。
    func testSocraticCoachInstantRevealTriggersImmediatelyOnHelpRequests() {
        let concept = makeAppliedITConcept()
        let jargonDraft = "排他制御はトランザクションの整合性を保証し、デッドロックを制御する。"
        let report = tripleFilter.evaluate(concept: concept, draftText: jargonDraft, audience: .highSchoolPeer)

        let surrenderPhrases = [
            "わからない",
            "すみません、わかりません",
            "答えを教えてください",
            "ギブアップです",
            "思いつかないのでパス"
        ]

        for tier in [ScaffoldingTier.t0Initial, .t1MicroClue, .t2StructureChoice] {
            let prompt = socraticCoach.nextPrompt(for: concept, report: report, tier: tier)
            XCTAssertFalse(prompt.questionText.isEmpty)
            XCTAssertFalse(prompt.instantRevealAnswer.isEmpty)
            XCTAssertFalse(prompt.rampVerificationQuestion.isEmpty)

            for phrase in surrenderPhrases {
                let outcome = socraticCoach.evaluateDialogueResponse(phrase, prompt: prompt, discipline: concept.discipline)
                XCTAssertTrue(
                    outcome.didTriggerInstantReveal,
                    "在 \(tier.code) 收到求救词「\(phrase)」时必须立即触发 instantReveal"
                )
                XCTAssertFalse(outcome.passed)
                XCTAssertEqual(outcome.masteryBoost, 0)
                XCTAssertFalse(outcome.feedbackText.isEmpty)
                XCTAssertGreaterThanOrEqual(outcome.feedbackText.count, 10)
            }
        }
    }

    /// 验证 `.t3Reductio` 归谬反问未达标时**绝不死循环停留在 `.t3Reductio`**，而是降梯切至 `.t2StructureChoice` 并立即提供脚手架揭示。
    ///
    /// 【业务意图】：防止苏格拉底追问卡在最高难度档死循环折磨学习者，确保未答出漏洞时顺滑退回到二选一低门槛引导。
    /// 【边界条件】：对比「敷衍/答非所问/太短」与「真正点出例外边界与因果漏洞」两种回复在 `.t3Reductio` 的分支走向。
    /// 【副作用说明】：纯函数无副作用。
    func testSocraticCoachT3ReductioNeverDeadLoopsAndFallsBackToT2StructureChoice() {
        let concept = makeAppliedITConcept()
        let report = tripleFilter.evaluate(
            concept: concept,
            draftText: "誰かが記録を書き換えている間は順番待ちにして、同時に書いて壊れないようにする仕組みだ。",
            audience: .highSchoolPeer
        )

        let t3Prompt = socraticCoach.nextPrompt(for: concept, report: report, tier: .t3Reductio)
        XCTAssertEqual(t3Prompt.tier, .t3Reductio)

        // 1. 敷衍或未切中归谬漏洞的回答 -> 必须切至 .t2StructureChoice 且触发 instantReveal
        for weakReply in ["そのまま全員に書かせても大丈夫だと思います", "たしかに問題ないはずです", "うーん、特に例外は起きないと思う"] {
            let weakOutcome = socraticCoach.evaluateDialogueResponse(weakReply, prompt: t3Prompt, discipline: concept.discipline)
            XCTAssertFalse(weakOutcome.passed, "空洞或忽视反例的回答不应通过 T3 归谬考验")
            XCTAssertTrue(weakOutcome.didTriggerInstantReveal, "T3 未达标时应立刻揭示核心例外机制而非空耗")
            XCTAssertEqual(
                weakOutcome.nextRecommendedTier,
                .t2StructureChoice,
                "T3 未达标时绝不能返回 .t3Reductio 造成死循环，必须切换至 .t2StructureChoice"
            )
            XCTAssertNotEqual(weakOutcome.nextRecommendedTier, .t3Reductio)
        }

        // 2. 切中反例与后果机制的深刻白话回答 -> 应通过 T3 并给予 masteryBoost >= 1
        let strongT3Reply = """
        ただし、もし書き換えではなく読むだけの人まで一斉に止めてしまうと待ち時間が膨らむし、逆にAさんがBさんの鍵を待ちBさんがAさんの鍵を待つと互いに動きが止まって固まる例外が起きる。
        そのため、読むだけなら同時に許しつつ、一定時間を過ぎたら片方をやり直す制限が必要になるからだ。
        """
        let strongOutcome = socraticCoach.evaluateDialogueResponse(strongT3Reply, prompt: t3Prompt, discipline: concept.discipline)
        XCTAssertTrue(strongOutcome.passed)
        XCTAssertFalse(strongOutcome.didTriggerInstantReveal)
        XCTAssertGreaterThanOrEqual(strongOutcome.masteryBoost, 1)
    }

    /// 验证 `.t2StructureChoice` 二选一选项确定性排列（依赖 `concept.id` 而非随机乱跳）、`"A"`/`"B"` 精准判定且不被误判为字数太短。
    ///
    /// 【业务意图】：保障二选一选项 A/B 不因重绘抖动，同时让学习者只需输入单个字母 `"A"`/`"B"` 即可完成结构化思考。
    /// 【边界条件】：遍历两个不同 UUID 确保能命中 `A` 正确和 `B` 正确两种情况，区分正确选项与干扰选项结果。
    /// 【副作用说明】：纯函数无副作用。
    func testSocraticCoachT2BinaryChoiceHandlesSingleLetterSelectionDeterministically() {
        var foundACorrect = false
        var foundBCorrect = false

        for seedByte in UInt8(0)..<UInt8(16) {
            let deterministicID = UUID(uuid: (0x10, 0x20, 0x30, 0x40, 0x50, 0x60, 0x70, 0x80, 0x90, 0xA0, 0xB0, 0xC0, 0xD0, 0xE0, 0xF0, seedByte))
            let concept = makeAppliedITConcept(id: deterministicID)
            let report = tripleFilter.evaluate(
                concept: concept,
                draftText: "排他制御は整合性を保つ。",
                audience: .highSchoolPeer
            )
            let t2Prompt1 = socraticCoach.nextPrompt(for: concept, report: report, tier: .t2StructureChoice)
            let t2Prompt2 = socraticCoach.nextPrompt(for: concept, report: report, tier: .t2StructureChoice)

            XCTAssertEqual(t2Prompt1.binaryChoiceOptions.count, 2, "T2 必须严格生成 A/B 两个选项")
            XCTAssertEqual(t2Prompt1.binaryChoiceOptions, t2Prompt2.binaryChoiceOptions, "同一概念重复请求 T2 选项顺序必须保持确定性稳定")

            let outcomeA = socraticCoach.evaluateDialogueResponse("A", prompt: t2Prompt1, discipline: concept.discipline)
            let outcomeB = socraticCoach.evaluateDialogueResponse("B", prompt: t2Prompt1, discipline: concept.discipline)

            // 两个选项中有且仅有一个是正确机理
            XCTAssertNotEqual(outcomeA.passed, outcomeB.passed, "A 与 B 应当一真一假互为反面")
            if outcomeA.passed {
                foundACorrect = true
                XCTAssertFalse(outcomeA.didTriggerInstantReveal)
                XCTAssertGreaterThanOrEqual(outcomeA.masteryBoost, 1)
                XCTAssertFalse(outcomeB.passed)
            } else {
                foundBCorrect = true
                XCTAssertFalse(outcomeB.didTriggerInstantReveal)
                XCTAssertGreaterThanOrEqual(outcomeB.masteryBoost, 1)
            }
            if foundACorrect && foundBCorrect { break }
        }

        XCTAssertTrue(foundACorrect && foundBCorrect, "不同概念 ID 应分布于 A/B 两侧正确位置")
    }

    // MARK: - 3. FeynmanStateMachine 五阶段守卫与跃迁逻辑

    /// 验证 `FeynmanStateMachine` 五阶段（`S1 -> S2 -> S3 -> S4 -> S5`）严格守卫、未达标拦截、快进直达 S5 与 L3 口述印章门槛。
    ///
    /// 【业务意图】：确认费曼工作台五步法状态机不存在“空白即推进”漏洞，也不误拦已通过三眼达标的快进路径。
    /// 【边界条件】：覆盖 S1 无摘录也无核心断言拦截、S2 少于 25 字拦截、S3 缺报告拦截、S3 L2+ 快进 S5、S5 缺口述记录达标检查。
    /// 【副作用说明】：纯值状态演算，无持久化副作用。
    func testFeynmanStateMachineFiveStageGuardsAndTransitions() {
        // S1：空摘录 + 过短核心断言 -> 拦截
        var concept = ConceptUnit(
            deckId: UUID(),
            title: "CAP定理",
            rubyTitle: "きゃっぷていり",
            discipline: .appliedIT,
            currentStage: .s1SourceExcerpt,
            coreThesis: "短い",
            excerpts: []
        )
        let blockedS1 = stateMachine.transition(concept: concept, to: .s2NaiveDraft)
        XCTAssertFalse(blockedS1.didTransition, "无有效摘录且核心断言过短时，S1 不得推进至 S2")
        XCTAssertEqual(blockedS1.newStage, .s1SourceExcerpt)
        XCTAssertFalse(blockedS1.feedbackMessage.isEmpty)

        // 补充有效原典摘录后 -> S1 成功推进至 S2
        concept.excerpts = [
            SourceExcerpt(
                documentTitle: "分散システム入門",
                chapterLabel: "第4章",
                pageNumber: 88,
                highlightedText: "ネットワーク分断が起きたとき、システムは一貫性か可用性のどちらか一方を優先せざるを得ない。"
            )
        ]
        let passedS1 = stateMachine.transition(concept: concept, to: .s2NaiveDraft)
        XCTAssertTrue(passedS1.didTransition)
        XCTAssertEqual(passedS1.newStage, .s2NaiveDraft)
        concept = passedS1.updatedConcept

        // S2：白纸草稿少于 25 字 -> 拦截
        concept.markdownDraft = "一貫性と可用性。"
        let blockedS2 = stateMachine.transition(concept: concept, to: .s3TripleAudit)
        XCTAssertFalse(blockedS2.didTransition, "白话草稿不足 25 字不得进入 S3 三眼诊断")

        // 填充足够字数的草稿后 -> S2 推进至 S3
        concept.markdownDraft = "遠く離れた2台のパソコンの間の通信線が切れたとき、両方の画面を完全に同じ数字に揃えるか、片方だけでも返事を返し続けるか選ばなければならない。"
        let passedS2 = stateMachine.transition(concept: concept, to: .s3TripleAudit)
        XCTAssertTrue(passedS2.didTransition)
        XCTAssertEqual(passedS2.newStage, .s3TripleAudit)
        concept = passedS2.updatedConcept

        // S3：无任何报告 -> 拦截；有 L1 漏洞报告 -> 推荐并跃迁至 S4 苏格拉底修补
        let blockedS3 = stateMachine.transition(concept: concept, to: .s4SocraticRepair, latestReport: nil)
        XCTAssertFalse(blockedS3.didTransition)

        let l1Report = tripleFilter.evaluate(
            concept: concept,
            draftText: "一貫性と可用性と分断耐性のトレードオフである。",
            audience: .highSchoolPeer
        )
        let s3ToS4 = stateMachine.advanceToRecommendedNext(concept: concept, latestReport: l1Report)
        XCTAssertTrue(s3ToS4.didTransition)
        XCTAssertEqual(s3ToS4.newStage, .s4SocraticRepair)
        concept = s3ToS4.updatedConcept

        // S4：空对话且无高分比喻、且报告仍为 L1 -> 不得进入 S5 口述检验
        let blockedS4 = stateMachine.transition(concept: concept, to: .s5OralRetention, latestReport: l1Report, dialogueTurns: [])
        XCTAssertFalse(blockedS4.didTransition)

        // 加入一轮有效非秒透苏格拉底修补对话 -> S4 放行至 S5
        let t1Prompt = socraticCoach.nextPrompt(for: concept, report: l1Report, tier: .t1MicroClue)
        let goodTurn = SocraticDialogueTurn(
            prompt: t1Prompt,
            userResponse: "通信線が切れた瞬間にお店同士の連絡が取れないため、古い在庫数を許して注文を受け続けるか、確認が終わるまでレジを一時停止するかの選択になるからだ。",
            didRequestInstantReveal: false,
            coachEvaluation: "因果が繋がりました",
            resolvedMasteryDelta: 1
        )
        let passedS4 = stateMachine.transition(concept: concept, to: .s5OralRetention, latestReport: l1Report, dialogueTurns: [goodTurn])
        XCTAssertTrue(passedS4.didTransition)
        XCTAssertEqual(passedS4.newStage, .s5OralRetention)
        concept = passedS4.updatedConcept

        // S5：检验 L3 口述印章资格 (需 L2+ 报告/掌握度与口述 >= 20秒、流畅度 >= 65 且术语 <= 2)
        concept.masteryLevel = .l2CausalClosure
        let l2Report = GapDiagnosticReport(
            conceptId: concept.id,
            audience: .highSchoolPeer,
            readability: ReadabilityMetrics(totalCharacters: 110, sentenceCount: 4, averageSentenceLength: 27.5, kanjiRatio: 0.22, plainJapaneseScore: 84),
            jargonSuggestions: [],
            gaps: [],
            satisfiedCheckpointIds: concept.checkpoints.map(\.id),
            recommendedMastery: .l2CausalClosure,
            clarityScore: 0.80,
            causalClosureScore: 0.78,
            boundaryCompletenessScore: 0.70,
            overallFeynmanScore: 76.0,
            summaryFeedback: "因果の仕組みを自分の言葉で整理できています。"
        )
        let beforeOralSnapshot = stateMachine.snapshot(for: concept, latestReport: l2Report, dialogueTurns: [goodTurn])
        XCTAssertFalse(beforeOralSnapshot.isEligibleForL3OralSeal, "未完成合格 20 秒口述前不得颁发 L3 口述印章")

        concept.oralSessions = [
            OralSession(
                conceptId: concept.id,
                durationSeconds: 32.0,
                transcript: "通信が途絶えたときは古い情報を許して受付を続けるか、揃うまで待つかを決める仕組みです。",
                moraePerMinute: 295.0,
                normalizedWaveformSamples: [0.4, 0.7, 0.5],
                hesitationMarkers: [],
                detectedJargonCount: 0,
                fluencyScore: 84.0
            )
        ]
        let afterOralSnapshot = stateMachine.snapshot(for: concept, latestReport: l2Report, dialogueTurns: [goodTurn])
        XCTAssertTrue(afterOralSnapshot.isEligibleForL3OralSeal, "L2 概念配 32 秒高流畅度 0 术语口述应具备 L3 口述印章资格")

        // 验证禁止跨步（如从 S1 严禁直接跳到 S5），但允许从 S5 回退 S2 润色
        let skipJump = stateMachine.transition(concept: makeAppliedITConcept(), to: .s5OralRetention)
        XCTAssertFalse(skipJump.didTransition)

        let rewindToS2 = stateMachine.transition(concept: concept, to: .s2NaiveDraft)
        XCTAssertTrue(rewindToS2.didTransition, "后期阶段应始终允许回退到早期白纸草稿重新推敲")
        XCTAssertEqual(rewindToS2.newStage, .s2NaiveDraft)
    }

    /// 验证 S3 三眼报告若直接达标 `L2` 且无严重度 3 阻塞缺口，状态机支持快进直达 `.s5OralRetention`。
    ///
    /// 【业务意图】：防止已经一口气写出高水准讲解的学习者被迫再经历冗长苏格拉底修补步骤。
    /// 【边界条件】：构造包含 0 严重缺口且推荐 L2 的报告，测试 `canFastTrackToOral` 与直达 S5 跃迁。
    /// 【副作用说明】：纯函数无副作用。
    func testFeynmanStateMachineFastTracksHighQualityS3ReportDirectlyToS5() {
        var concept = makeAppliedITConcept()
        concept.currentStage = .s3TripleAudit
        let cleanReport = GapDiagnosticReport(
            conceptId: concept.id,
            audience: .highSchoolPeer,
            readability: ReadabilityMetrics(totalCharacters: 120, sentenceCount: 4, averageSentenceLength: 30, kanjiRatio: 0.22, plainJapaneseScore: 86),
            jargonSuggestions: [],
            gaps: [],
            satisfiedCheckpointIds: concept.checkpoints.map(\.id),
            recommendedMastery: .l2CausalClosure,
            clarityScore: 0.85,
            causalClosureScore: 0.82,
            boundaryCompletenessScore: 0.75,
            overallFeynmanScore: 81.0,
            summaryFeedback: "因果の鎖と境界が明快です。"
        )

        let snapshot = stateMachine.snapshot(for: concept, latestReport: cleanReport)
        XCTAssertTrue(snapshot.guardResult.canFastTrackToOral)
        XCTAssertEqual(snapshot.guardResult.recommendedNextStage, .s5OralRetention)
        XCTAssertTrue(snapshot.allowedDestinations.contains(.s5OralRetention))

        let advanceOutcome = stateMachine.advanceToRecommendedNext(concept: concept, latestReport: cleanReport)
        XCTAssertTrue(advanceOutcome.didTransition)
        XCTAssertEqual(advanceOutcome.newStage, .s5OralRetention)
    }

    // MARK: - 4. AnalogyQualityEvaluator 比喻共鸣评估

    /// 验证 `AnalogyQualityEvaluator` 对空白比喻、自指照抄、无边界反例及高质量生活比喻的评分区分度。
    ///
    /// 【业务意图】：防止比喻卡片沦为“把概念换个同义词复读”，强制评估日常意象熟悉度、因果对应与比喻失效边界。
    /// 【边界条件】：空字段封顶 `<= 0.28`、自指标题打低分、缺失破绽边界封顶 `<= 0.72`、六大学科 starter 比喻合法性。
    /// 【副作用说明】：纯函数无副作用。
    func testAnalogyQualityEvaluatorScoringRubricAndStarterSuggestions() {
        let concept = makeAppliedITConcept()

        // 1. 空素材比喻 -> 严格封顶 <= 0.28
        let emptyCard = AnalogyCard(sourceDomainThing: "", mappingExplanation: "", breakingBoundary: "")
        let emptyResult = analogyEvaluator.evaluate(card: emptyCard, for: concept)
        XCTAssertLessThanOrEqual(emptyResult.resonanceScore, 0.28)
        XCTAssertFalse(emptyResult.coachingFeedback.isEmpty)

        // 2. 同词自指（把原概念照抄成比喻源头）-> sourceEverydaynessScore 极低
        let circularCard = AnalogyCard(
            sourceDomainThing: concept.title,
            mappingExplanation: "同じように排他制御によってデータを処理する。",
            breakingBoundary: "システムが止まるときは使えない。"
        )
        let circularResult = analogyEvaluator.evaluate(card: circularCard, for: concept)
        XCTAssertLessThanOrEqual(circularResult.sourceEverydaynessScore, 0.20, "比喻源头照抄原概念标题必须被惩罚")

        // 3. 有生活意象和映射但缺失破绽边界 -> 总分封顶 <= 0.72
        let noBoundaryCard = AnalogyCard(
            sourceDomainThing: "電車の単線トンネルと通行手形",
            mappingExplanation: "一本の狭いトンネルに左右から同時に列車が入ると衝突するため、手形を持った1台だけが通り抜け、次に待つ仕組みが同じだからだ。",
            breakingBoundary: ""
        )
        let noBoundaryResult = analogyEvaluator.evaluate(card: noBoundaryCard, for: concept)
        XCTAssertLessThanOrEqual(noBoundaryResult.resonanceScore, 0.72)

        // 4. 日常意象 + 因果映射 + 失效边界俱全 -> 高共鸣分
        let richCard = AnalogyCard(
            sourceDomainThing: "カフェの1つしかない鍵付きトイレ",
            mappingExplanation: "鍵を借りて扉を閉めた1人だけが中を使えるため、次の人は鍵が戻るまで待たなければならず、その結果として同時に2人が入って混乱するのを防げるからだ。",
            breakingBoundary: "ただしカフェのトイレと違い、コンピュータでは「見るだけ」の複数の人が同時に中を覗き見ることまでは禁止しない（共有ロックとの違い）点に注意が必要だ。"
        )
        let richResult = analogyEvaluator.evaluate(card: richCard, for: concept)
        XCTAssertGreaterThan(richResult.resonanceScore, 0.65)
        XCTAssertGreaterThan(richResult.sourceEverydaynessScore, circularResult.sourceEverydaynessScore)
        XCTAssertGreaterThan(richResult.breakingBoundaryScore, noBoundaryResult.breakingBoundaryScore)

        // 5. 全 6 大学科均能生成地道非空起手比喻
        for discipline in StudyDiscipline.allCases {
            let sampleConcept = ConceptUnit(
                deckId: UUID(),
                title: "\(discipline.japaneseTitle)の核概念",
                rubyTitle: "かくがいねん",
                discipline: discipline
            )
            let starter = analogyEvaluator.suggestStarterAnalogy(for: sampleConcept)
            XCTAssertFalse(starter.sourceDomainThing.isEmpty)
            XCTAssertFalse(starter.mappingExplanation.isEmpty)
            XCTAssertFalse(starter.breakingBoundary.isEmpty)
        }
    }

    // MARK: - 5. 全六大学科诊断画像与苏格拉底多维阶梯提问覆盖

    /// 验证 `FeynmanTripleFilterEngine` 对六大学科各自典型“只堆专业词汇无机制阐释”错误讲解均可稳定截流并给出精准的日语改进方向。
    ///
    /// 【业务意图】：验证看護病理、民法行政法、応用IT、物理統計、簿記財務、古典日本史六条诊断赛道均可协同三眼规则产出可落地的漏洞指引。
    /// 【边界条件】：遍历全部 6 大学科，各自传入 2 句无因果且密布黑话的高压段落，验证封顶 `<= L1` 且漏洞类别精准匹配。
    /// 【副作用说明】：纯计算无副作用。
    func testTripleFilterDiagnosesJargonStuffingAcrossAllSixDisciplines() {
        let badDrafts: [(StudyDiscipline, String, String)] = [
            (.appliedIT, "ACID特性", "トランザクションにおける原子性と一貫性と分離性と永続性とロック制御の総称である。"),
            (.civilAdminLaw, "取消訴訟と公定力", "行政処分の公定力と不可争力と執行停止要件に基づき出訴期間内に行政事件訴訟法で争う制度だ。"),
            (.accountingFinance, "減価償却とキャッシュフロー", "減価償却累計額と繰延税金資産と減損損失と営業キャッシュフローの会計処理である。"),
            (.nursingPathology, "敗血症性ショック", "サイトカインストームと血管透過性亢進と播種性血管内凝固と循環不全を伴うショックである。"),
            (.physicsStatistics, "中心極限定理", "母集団の確率変数と標本平均の標準誤差と正規分布と信頼区間の極限定理である。"),
            (.classicalJapaneseHistory, "律令制と荘園制", "大化の改新と公地公民制と班田収授法と墾田永年私財法と不輸不入の権の関係である。")
        ]

        for (discipline, title, jargonDraft) in badDrafts {
            let concept = ConceptUnit(deckId: UUID(), title: title, rubyTitle: title, discipline: discipline)
            let report = tripleFilter.evaluate(concept: concept, draftText: jargonDraft, audience: .elementaryChild)
            XCTAssertLessThanOrEqual(
                report.recommendedMastery,
                .l1JargonEcho,
                "\(discipline.japaneseTitle) 黑话堆砌应封顶 L1，不得放水至 L2"
            )
            XCTAssertFalse(report.gaps.isEmpty)
            XCTAssertFalse(report.jargonSuggestions.isEmpty, "\(discipline.japaneseTitle) 应揪出至少 1 个未平易化术语")
        }
    }

    /// 验证 `SocraticCoachEngine` 针对三种不同漏洞维度（术语逃避・因果断层・边界脆弱）及全 4 阶脚手架（T0–T3）均生成有针对性的日语追问。
    ///
    /// 【业务意图】：确保苏格拉底追问不会对所有维度复读同一句话术，且每一级脚手架都有降维过渡例句与 `rampVerificationQuestion`。
    /// 【边界条件】：覆盖 `.jargonCopOut`、`.causalLeap`、`.boundaryFragility` × `ScaffoldingTier.allCases`，并检验在全 6 大学科下的稳定性。
    /// 【副作用说明】：纯计算无副作用。
    func testSocraticCoachEscalationCoversAllGapCategoriesAndTiers() {
        for discipline in StudyDiscipline.allCases {
            let concept = ConceptUnit(
                deckId: UUID(),
                title: "\(discipline.shortJapaneseTitle)の本質",
                rubyTitle: "ほんしつ",
                discipline: discipline
            )

            for gapCategory in GapCategory.allCases {
                let syntheticGap = DetectedGap(
                    category: gapCategory,
                    severity: 3,
                    title: "\(gapCategory.japaneseTitle)テスト項目",
                    explanation: "説明の流れに飛躍または難解語があります。",
                    actionablePrompt: "日常の具体例でつないでみてください。",
                    highlightedSnippet: "専門表現"
                )
                let syntheticReport = GapDiagnosticReport(
                    conceptId: concept.id,
                    audience: .highSchoolPeer,
                    readability: ReadabilityMetrics(totalCharacters: 50, sentenceCount: 2, averageSentenceLength: 25, kanjiRatio: 0.4, plainJapaneseScore: 52),
                    jargonSuggestions: gapCategory == .jargonCopOut ? [
                        JargonRewriteSuggestion(
                            term: "排他制御",
                            readingKana: "はいたせいぎょ",
                            plainReplacements: ["順番待ちの札"],
                            everydayAnalogyHint: "図書館の鍵",
                            occurrenceRangeStart: 0,
                            occurrenceRangeLength: 4
                        )
                    ] : [],
                    gaps: [syntheticGap],
                    satisfiedCheckpointIds: [],
                    recommendedMastery: .l1JargonEcho,
                    clarityScore: gapCategory == .jargonCopOut ? 0.3 : 0.7,
                    causalClosureScore: gapCategory == .causalLeap ? 0.3 : 0.7,
                    boundaryCompletenessScore: gapCategory == .boundaryFragility ? 0.25 : 0.7,
                    overallFeynmanScore: 48.0,
                    summaryFeedback: "因果または境界を深めましょう。"
                )

                var generatedQuestions = Set<String>()
                for tier in ScaffoldingTier.allCases {
                    let prompt = socraticCoach.nextPrompt(for: concept, report: syntheticReport, tier: tier)
                    XCTAssertEqual(prompt.tier, tier)
                    XCTAssertFalse(prompt.questionText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    XCTAssertFalse(prompt.instantRevealAnswer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    XCTAssertFalse(prompt.rampVerificationQuestion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    XCTAssertFalse(prompt.questionText.contains("照妖鏡"))
                    generatedQuestions.insert(prompt.questionText)
                }
                XCTAssertGreaterThanOrEqual(
                    generatedQuestions.count,
                    3,
                    "\(discipline.japaneseTitle) / \(gapCategory.japaneseTitle) 在 T0–T3 不同阶级之间应产生明显差异化的提问引导"
                )
            }
        }
    }

    /// 验证 `FeynmanStateMachine` 五阶段进度分数 `progressFraction` 随阶段严格递增、清单状态一致且无预设检查点时回退学科基线轮廓。
    ///
    /// 【业务意图】：保障 UI 顶部 S1–S5 进度条从 0.2 到 1.0 平滑前进，且用户新建的自定义白纸概念在没有手动配检查点时依然受学科标准机制步骤约束。
    /// 【边界条件】：遍历 `FeynmanStage.allCases` 验证单调性；建造 `checkpoints: []` 自定义护理学概念测试 L1 封顶与 L2 达标区分。
    /// 【副作用说明】：纯计算无副作用。
    func testStateMachineProgressMonotonicityAndZeroCheckpointFallbackProfile() {
        var concept = makeAppliedITConcept()
        var previousFraction = -1.0
        for stage in FeynmanStage.allCases {
            concept.currentStage = stage
            let snapshot = stateMachine.snapshot(for: concept)
            XCTAssertGreaterThanOrEqual(snapshot.progressFraction, previousFraction, "阶段 \(stage.code) 进度百分比应单调不减")
            XCTAssertLessThanOrEqual(snapshot.progressFraction, 1.0)
            XCTAssertFalse(snapshot.stageChecklist.isEmpty)
            previousFraction = snapshot.progressFraction
        }
        XCTAssertGreaterThan(previousFraction, 0.2, "随着推进至 S5 总体进度应当明显大于初期 S1")

        // 无预设检查点（用户新建空白概念）+ 护理学学科基线兜底检查
        let customNursingConcept = ConceptUnit(
            deckId: UUID(),
            title: "ショックの初期対応",
            rubyTitle: "しょっく",
            discipline: .nursingPathology,
            checkpoints: []
        )
        let jargonOnly = "血圧低下と頻脈と末梢循環不全およびアシドーシスによりショックが進行する。"
        let l1Report = tripleFilter.evaluate(concept: customNursingConcept, draftText: jargonOnly, audience: .highSchoolPeer)
        XCTAssertLessThanOrEqual(l1Report.recommendedMastery, .l1JargonEcho)

        let clearExplained = """
        たとえば庭のホースから水が漏れて先まで水が届かなくなると、体の大事なところへ流れや力が足りなくなる。
        そのため体が急いで拍動を速めたり、通り道を縮めて必死に補うからだ。
        ただしその無理が限界を超えると急に冷汗や意識が薄れるサインが出て急変するため、水そのものが減る場合と通り道が広がりすぎる例外では直し方を変える必要がある。
        """
        let passedReport = tripleFilter.evaluate(concept: customNursingConcept, draftText: clearExplained, audience: .highSchoolPeer)
        XCTAssertGreaterThanOrEqual(passedReport.recommendedMastery, .l2CausalClosure)
    }

    // MARK: - 测试夹具工厂

    private func makeAppliedITConcept(id: UUID = UUID()) -> ConceptUnit {
        ConceptUnit(
            id: id,
            deckId: UUID(),
            title: "排他制御とデッドロック回避",
            rubyTitle: "はいたせいぎょとでっどろっくかいひ",
            discipline: .appliedIT,
            tags: ["#応用IT/データベース"],
            currentStage: .s2NaiveDraft,
            masteryLevel: .l1JargonEcho,
            targetAudience: .highSchoolPeer,
            coreThesis: "複数の処理が同じ場所を同時に書き換えて壊さないよう順番を譲り合う仕組み。",
            excerpts: [
                SourceExcerpt(
                    documentTitle: "データベース基礎講義",
                    chapterLabel: "第6章",
                    pageNumber: 142,
                    highlightedText: "同時実行制御を行わないと更新の消失や不整合が生じるため、ロックやタイムアウト制御が不可欠である。"
                )
            ],
            checkpoints: [
                CausalCheckpoint(
                    title: "同時更新の競合回避",
                    causalQuestion: "なぜ同時に書き込みを許すとデータが壊れてしまい、順番待ちが必要になるのか？",
                    expectedKeywords: ["同時", "書き", "壊"]
                ),
                CausalCheckpoint(
                    title: "膠着デッドロックの限界条件",
                    causalQuestion: "互いに順番を待ち合って動けなくなる例外はどうすれば防げるのか？",
                    expectedKeywords: ["互い", "待", "やり直"]
                )
            ]
        )
    }
}
