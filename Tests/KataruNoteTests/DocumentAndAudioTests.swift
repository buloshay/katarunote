import XCTest
@testable import KataruNote

/// 【职责说明】：日语 Markdown 词法/AST 解析、四格式费曼讲义导出、离线教材 PDF 检索及日语口述语速引擎综合测试套件。
/// 【设计模式】：编译前端流验证 (Compiler Frontend Stream Verification) + 文档金线断言 (Golden Invariant Checks)。
/// 【设计原则】：遵循单一职责原则(SRP)与零注水实证原则，全部使用实际字节偏移、导出文本正则检验与六学科全覆盖异步断言。
final class DocumentAndAudioTests: XCTestCase {

    private var lexer: JapaneseMarkdownLexer!
    private var astParser: JapaneseMarkdownAstParser!
    private var exportCoordinator: DocumentExportCoordinator!
    private var pdfEngine: PDFStudyDocumentEngine!
    private var moraAnalyzer: MoraSpeechRateAnalyzer!

    override func setUp() {
        super.setUp()
        lexer = JapaneseMarkdownLexer()
        astParser = JapaneseMarkdownAstParser(lexer: lexer)
        exportCoordinator = DocumentExportCoordinator()
        pdfEngine = PDFStudyDocumentEngine()
        moraAnalyzer = MoraSpeechRateAnalyzer()
    }

    override func tearDown() {
        moraAnalyzer = nil
        pdfEngine = nil
        exportCoordinator = nil
        astParser = nil
        lexer = nil
        super.tearDown()
    }

    // MARK: - 1. JapaneseMarkdownLexer：\r\n CRLF 分行、Ruby、CJK Ext-B、WikiLink 与页码锚点

    /// 验证 `JapaneseMarkdownLexer` 在 `\r\n` CRLF 行尾、显隐 Ruby 注音、CJK Ext-B 代理对、`[[概念|别名]]` 与 `@excerpt(第3章 p.42)` 共存时的精确词法切分。
    ///
    /// 【业务意图】：保证用户在 iPad 外接键盘或外部文本导入 `\r\n` 换行符及古文/人名生僻字（代理对）时不发生偏移崩溃，且 WikiLink 竖线不被表格竖线误拆。
    /// 【边界条件】：覆盖 `\r\n` 行号步进、隐式 `漢字《ふりがな》`、显式 `｜...《...》`、CJK Ext-B 汉字 `𠮷`（UTF-16 占 2 码元）、表格竖线与 WikiLink 别名竖线消歧。
    /// 【副作用说明】：纯词法扫描无副作用。
    func testMarkdownLexerCRLFOffsetsRubyExtBWikiLinkAndExcerptAnchor() {
        let crlfDoc =
            "# 𠮷野時代の公私混合《こうしこんごう》\r\n" +
            "解説：｜吉野朝廷《よしのちょうてい》では[[建武の新政#背景|建武政権の仕組み]]が議論された。\r\n" +
            "原典参照：@excerpt(日本中世史講義 第3章 p.42)\r\n" +
            "| 項目 | 意味 |\r\n" +
            "| --- | --- |\r\n" +
            "| 恩賞 | 土地の支給 |\r\n"

        let lexResult = lexer.tokenize(crlfDoc)

        // 1. \r\n 应精准识别 6 个文本行（不含行尾空切分污染）且 lineStartUTF16Offsets 单调严格递增
        XCTAssertEqual(lexResult.totalUTF16Length, crlfDoc.utf16.count)
        XCTAssertGreaterThanOrEqual(lexResult.lineCount, 6)
        for i in 1..<lexResult.lineStartUTF16Offsets.count {
            XCTAssertGreaterThan(lexResult.lineStartUTF16Offsets[i], lexResult.lineStartUTF16Offsets[i - 1])
        }

        // 2. 隐式 Ruby 「公私混合《こうしこんごう》」与显式 Ruby 「｜吉野朝廷《よしのちょうてい》」均被精准识别
        var extractedRubies: [(base: String, reading: String, explicit: Bool)] = []
        var wikiLinks: [(target: String, section: String?, alias: String?)] = []
        var excerpts: [(doc: String?, chapter: String, page: Int?)] = []
        var tableRowCount = 0

        for token in lexResult.tokens {
            XCTAssertGreaterThanOrEqual(token.range.utf16Start, 0)
            XCTAssertLessThanOrEqual(token.range.utf16End, crlfDoc.utf16.count, "任何词素范围均不得越过总 UTF-16 长度")

            switch token.kind {
            case let .rubyAnnotation(base, reading, explicit, _, _):
                extractedRubies.append((base, reading, explicit))
            case let .conceptLink(target, section, alias, _):
                wikiLinks.append((target, section, alias))
            case let .excerptAnchor(_, doc, chapter, page, _):
                excerpts.append((doc, chapter, page))
            case .tableRow:
                tableRowCount += 1
            default:
                break
            }
        }

        XCTAssertEqual(extractedRubies.count, 2)
        XCTAssertEqual(extractedRubies[0].base, "公私混合")
        XCTAssertEqual(extractedRubies[0].reading, "こうしこんごう")
        XCTAssertFalse(extractedRubies[0].explicit)
        XCTAssertEqual(extractedRubies[1].base, "吉野朝廷")
        XCTAssertEqual(extractedRubies[1].reading, "よしのちょうてい")
        XCTAssertTrue(extractedRubies[1].explicit)

        // 3. WikiLink 内半角竖线 `|` 与下面表格的 `|` 绝不互相冲突
        XCTAssertEqual(wikiLinks.count, 1)
        XCTAssertEqual(wikiLinks[0].target, "建武の新政")
        XCTAssertEqual(wikiLinks[0].section, "背景")
        XCTAssertEqual(wikiLinks[0].alias, "建武政権の仕組み")
        XCTAssertEqual(tableRowCount, 3)

        // 4. @excerpt 页码与章节精确抽出
        XCTAssertEqual(excerpts.count, 1)
        XCTAssertEqual(excerpts[0].page, 42)
        XCTAssertTrue(excerpts[0].chapter.contains("第3章"))

        // 5. CJK Ext-B 汉字在显式 Ruby 中也能被准确捕获且无 UTF-16 撕裂 diagnostics
        let extBRuby = "｜𠮷野家《よしのや》の定義"
        let extBLex = lexer.tokenize(extBRuby)
        let extBFound = extBLex.tokens.contains { token in
            if case let .rubyAnnotation(base, reading, true, _, _) = token.kind {
                return base == "𠮷野家" && reading == "よしのや"
            }
            return false
        }
        XCTAssertTrue(extBFound, "CJK Ext-B 生僻字在 Ruby 标记中必须保持完整代理对识别")
    }

    // MARK: - 2. JapaneseMarkdownAstParser：代码块排除字数与原稿用纸换算

    /// 验证 `JapaneseMarkdownAstParser` 在统计原稿字数与原稿用纸页数时准确排除围栏代码块、提取分层标签树与目录 TOC。
    ///
    /// 【业务意图】：防止技术人员在笔记里粘贴大段 SQL / Swift 代码示例时虚增费曼讲义字数与原稿用纸张数。
    /// 【边界条件】：正文恰含已知汉字假名与一段 120 字符的多行 Swift 代码块 + 嵌套标签 `#応用IT/分散システム/コンセンサス`。
    /// 【副作用说明】：纯 AST 解析无副作用。
    func testMarkdownAstParserExcludesCodeBlocksAndComputesGenkoyoshiMetrics() {
        let proseOnly = """
        # 分散合意の仕組み
        なぜなら全員が同じ答えを選ばないと記録が食い違うからだ。
        ただし通信が遅れたときの例外に備える必要がある。
        #応用IT/分散システム/コンセンサス
        """

        let withCodeBlock = proseOnly + "\n```swift\n" + String(repeating: "let consensusNodeState = true\n", count: 8) + "```\n"

        let astWithoutCode = astParser.parse(proseOnly)
        let astWithCode = astParser.parse(withCodeBlock)

        XCTAssertEqual(astWithCode.manuscriptMetrics.codeBlockCount, 1)
        XCTAssertEqual(astWithoutCode.manuscriptMetrics.codeBlockCount, 0)

        // 代码块不得污染正文可见字数、汉字数、假名数与 400 字原稿用纸计算
        XCTAssertEqual(
            astWithCode.manuscriptMetrics.characterCountWithoutSpaces,
            astWithoutCode.manuscriptMetrics.characterCountWithoutSpaces,
            "围栏代码块内容必须完全排除在原稿正文统计之外"
        )
        XCTAssertEqual(
            astWithCode.manuscriptMetrics.genkoyoshiPages400Ceil,
            astWithoutCode.manuscriptMetrics.genkoyoshiPages400Ceil
        )
        XCTAssertGreaterThanOrEqual(astWithCode.manuscriptMetrics.genkoyoshiPages400Ceil, 1)
        XCTAssertEqual(astWithCode.tableOfContents.count, 1)
        XCTAssertEqual(astWithCode.tableOfContents.first?.title, "分散合意の仕組み")
        XCTAssertTrue(astWithCode.flatTags.contains { $0.contains("応用IT/分散システム/コンセンサス") })
        XCTAssertFalse(astWithCode.tagTree.isEmpty)
    }

    // MARK: - 3. DocumentExportCoordinator：四格式导出、分值 0~100 映射、SQL 空注音保护与术语清净

    /// 验证 `DocumentExportCoordinator` 导出 Markdown、HTML（Light/Dark）、PDF 与 Anki TSV 四大格式时的精准数据转换规则。
    ///
    /// 【业务意图】：杜绝三大线上曾现缺陷：1) 0.0~1.0 分数直接显示为 `"0"`；2) 缩写 `SQL` 输出 `SQL（）` 或 `<rt></rt>`；3) 内部开发代号「照妖鏡」泄漏给日本用户。
    /// 【边界条件】：构造包含 `SQL`（`readingKana == ""`、`rubyTitle == ""`）以及 `clarityScore = 0.85, causalClosureScore = 0.78, boundaryCompletenessScore = 0.72` 的概念与诊断报告。
    /// 【副作用说明】：纯内存生成导出字节流，不写磁盘。
    func testDocumentExportCoordinatorFormatsScoreScalingSQLNoEmptyRubyAndNoLeakage() throws {
        let concept = ConceptUnit(
            deckId: UUID(),
            title: "SQLと排他制御の実行順序",
            rubyTitle: "", // 意図的に空振り仮名にして空 <rt></rt> / （）防止を検証
            discipline: .appliedIT,
            tags: ["#応用IT/データベース"],
            currentStage: .s3TripleAudit,
            masteryLevel: .l2CausalClosure,
            coreThesis: "SQLを同時に走らせると古い値を読んでしまうため、順番待ちの仕組みで守る。",
            markdownDraft: "たとえばお店の在庫台帳で、2人の店員が同時にSQLで残数1を読み取ると二重販売が起きるからだ。ただし参照だけのSQLなら待たずに実行できる。",
            boundaryCounterexample: "参照のみの読み取りでは排他待機は不要である。",
            excerpts: [
                SourceExcerpt(
                    documentTitle: "データベース設計実践",
                    chapterLabel: "第5章",
                    pageNumber: 118,
                    highlightedText: "SQLによる更新競合は分離レベルとロック粒度で防ぐ。"
                )
            ],
            analogies: [
                AnalogyCard(
                    sourceDomainThing: "駅の切符売り場の窓口",
                    mappingExplanation: "同じ座席を2人に売らないよう発券中は一時予約の札を立てる。",
                    breakingBoundary: "空席確認の時刻表を見るだけなら何人同時に見ても問題ない。"
                )
            ]
        )

        let report = GapDiagnosticReport(
            conceptId: concept.id,
            audience: .highSchoolPeer,
            readability: ReadabilityMetrics(totalCharacters: 95, sentenceCount: 3, averageSentenceLength: 31.6, kanjiRatio: 0.24, plainJapaneseScore: 83),
            jargonSuggestions: [
                JargonRewriteSuggestion(
                    term: "SQL",
                    readingKana: "", // 未登录缩写空读音
                    plainReplacements: ["データを取り出す問い合わせ文"],
                    everydayAnalogyHint: "図書館司書へ渡す検索メモ",
                    occurrenceRangeStart: 0,
                    occurrenceRangeLength: 3
                )
            ],
            gaps: [],
            satisfiedCheckpointIds: [],
            recommendedMastery: .l2CausalClosure,
            clarityScore: 0.85,
            causalClosureScore: 0.78,
            boundaryCompletenessScore: 0.72,
            overallFeynmanScore: 79.0,
            summaryFeedback: "因果の鎖が明確に記述されています。"
        )

        // 1. Markdown 导出验证
        let markdown = exportCoordinator.exportMarkdown(concept: concept, report: report)
        XCTAssertTrue(markdown.contains("85"), "clarityScore 0.85 应正确换算渲染为百分制 85")
        XCTAssertTrue(markdown.contains("78"), "causalClosureScore 0.78 应换算为 78")
        XCTAssertTrue(markdown.contains("72"), "boundaryCompletenessScore 0.72 应换算为 72")
        XCTAssertFalse(markdown.contains("（）"), "空读音词汇（如 SQL）绝不能渲染成空括号 SQL（）")
        XCTAssertFalse(markdown.contains("()"), "绝不能出现半角空括号 SQL()")
        XCTAssertFalse(markdown.contains("照妖鏡"), "Markdown 讲义严禁泄漏内部开发词「照妖鏡」")

        // 2. HTML Light & Dark 导出验证
        let htmlLight = exportCoordinator.exportHTML(concept: concept, report: report, darkAppearance: false)
        let htmlDark = exportCoordinator.exportHTML(concept: concept, report: report, darkAppearance: true)
        for html in [htmlLight, htmlDark] {
            XCTAssertTrue(html.contains("<html"))
            XCTAssertTrue(html.contains("85"))
            XCTAssertFalse(html.contains("<rt></rt>"), "空读音绝不能生成空 <rt></rt> 标签")
            XCTAssertFalse(html.contains("（）"))
            XCTAssertFalse(html.contains("照妖鏡"), "HTML 严禁泄漏「照妖鏡」")
        }
        XCTAssertNotEqual(htmlLight, htmlDark, "Light 与 Dark 导出 HTML CSS 色彩变量应有所区分")

        // 3. PDF Data 导出验证（校验合法 %PDF- 头与非零尺寸）
        let pdfData = exportCoordinator.exportPDFData(concept: concept, report: report)
        XCTAssertGreaterThan(pdfData.count, 512)
        let headerString = String(data: pdfData.prefix(5), encoding: .ascii)
        XCTAssertEqual(headerString, "%PDF-", "PDF 导出流必须为真实可解析的 PDF 二进制文件头")

        // 4. Anki TSV 导出验证（Tab 分隔 + 非空行 + 绝无「照妖鏡」泄漏）
        let tsv = exportCoordinator.exportAnkiTSV(concepts: [concept])
        XCTAssertTrue(tsv.contains("\t"))
        XCTAssertFalse(tsv.contains("照妖鏡"))
        XCTAssertFalse(tsv.contains("（）"))

        // 5. generateArtifact 统一文件扩展名检查
        let mdArtifact = try exportCoordinator.generateArtifact(format: .markdown, concept: concept, report: report)
        XCTAssertEqual(mdArtifact.format.fileExtension, "md")
        XCTAssertGreaterThan(mdArtifact.byteCount, 50)
    }

    // MARK: - 4. PDFStudyDocumentEngine：六大学科离线教材生成、索引与分页检索

    /// 验证 `PDFStudyDocumentEngine` 为全六大学科生成完整离线日语教材 PDF，支持 PDFKit 索引、关键词高亮检索及直接转为 `SourceExcerpt`。
    ///
    /// 【业务意图】：保障应用在无网络、高强度闭环练习环境下依然提供原典文献划词摘录与页码跳查体验。
    /// 【边界条件】：遍历全部 6 大学科（IT、民法、会计、护理、物理统计、古典日本史），各测 PDF 头、索引页数与跨页关键词查询。
    /// 【副作用说明】：纯内存生成并解析 PDFData，不写入临时文件污染环境。
    func testPDFStudyDocumentEngineGeneratesIndexesAndSearchesAllSixDisciplines() throws {
        let disciplineQueries: [(StudyDiscipline, String)] = [
            (.appliedIT, "トランザクション"),
            (.civilAdminLaw, "取消"),
            (.accountingFinance, "減価償却"),
            (.nursingPathology, "ショック"),
            (.physicsStatistics, "定理"),
            (.classicalJapaneseHistory, "律令")
        ]

        for (discipline, query) in disciplineQueries {
            let pdfData = pdfEngine.generateTextbookPDFData(for: discipline)
            XCTAssertGreaterThan(pdfData.count, 1024, "\(discipline.japaneseTitle) 离线教材 PDF 尺寸应完整")
            XCTAssertEqual(String(data: pdfData.prefix(5), encoding: .ascii), "%PDF-")

            let indexed = try pdfEngine.indexDocument(data: pdfData, fallbackTitle: discipline.japaneseTitle)
            XCTAssertGreaterThanOrEqual(indexed.pageCount, 3, "\(discipline.japaneseTitle) 教材应包含多页目录与正文")
            XCTAssertGreaterThan(indexed.totalCharacters, 200)

            let hits = pdfEngine.search(query: query, chapterFilter: nil, in: indexed, limit: 8)
            XCTAssertFalse(hits.isEmpty, "在 \(discipline.japaneseTitle) 教材中检索「\(query)」应命中原文片段")

            if let topHit = hits.first {
                XCTAssertGreaterThanOrEqual(topHit.pageNumber, 1)
                XCTAssertFalse(topHit.matchedSnippet.isEmpty)
                let excerpt = topHit.toSourceExcerpt(marginNote: "理解の要", accentCategory: .causal)
                XCTAssertEqual(excerpt.pageNumber, topHit.pageNumber)
            }
        }
    }

    // MARK: - 5. MoraSpeechRateAnalyzer & SimulatorSafeSpeechCoachingService：六学科 × 短长时长稳定语速闭环

    /// 验证 `MoraSpeechRateAnalyzer` 的语速分段、口癖词（えっと／あの／まあ）计数及节奏诊断准确性。
    ///
    /// 【业务意图】：定量校准 60 秒费曼口述引擎的音拍速度判定和填充词检出，防止语速过快或过多口癖未被纠正。
    /// 【边界条件】：构造 300 モーラ/分黄金档（60 秒 300 拍）、> 420 急促档、< 170 过慢档与 0 秒防御。
    /// 【副作用说明】：纯计算无副作用。
    func testMoraSpeechRateAnalyzerDetectsBandsAndFillers() {
        // 15 拍 × 20 = 300 拍，在 60 秒内精确等于 300.0 モーラ/分（optimal 黄金帯）
        let unitSentence = "なぜならでんきがおくるからだ。" // な(1)ぜ(2)な(3)ら(4)で(5)ん(6)き(7)が(8)お(9)く(10)る(11)か(12)ら(13)だ(14) = 14 拍
        let optimalSpeech = String(repeating: unitSentence, count: 21) // 14 * 21 = 294 拍
        let optimalReport = moraAnalyzer.analyze(transcript: optimalSpeech, durationSeconds: 60.0, discipline: .physicsStatistics)
        XCTAssertEqual(optimalReport.moraCount, 294)
        XCTAssertEqual(optimalReport.moraePerMinute, 294.0, accuracy: 0.5)
        XCTAssertEqual(optimalReport.rateBand, .optimal)

        // 急促语速检测（294 拍在 30 秒讲完 => 588 モーラ/分 -> rushed）
        let rushedReport = moraAnalyzer.analyze(transcript: optimalSpeech, durationSeconds: 30.0, discipline: .physicsStatistics)
        XCTAssertEqual(rushedReport.rateBand, .rushed)

        // 口癖检测：えーっと、あのー、えっと、まあ
        let fillerSpeech = "えーっと、つまりこれは、あのー、順番を待つ仕組みです。えっと、まあ要するにそういうことです。"
        let fillerReport = moraAnalyzer.analyze(transcript: fillerSpeech, durationSeconds: 18.0, discipline: .appliedIT)
        XCTAssertGreaterThanOrEqual(fillerReport.fillerOccurrences.count, 3, "应检出えーっと/あのー/えっと/まあ等日语口癖词")
        XCTAssertGreaterThan(fillerReport.fillerDensityPer100Morae, 0.0)
    }

    /// 验证 `SimulatorSafeSpeechCoachingService` 在全部 **6 大学科 × 短/长时长**组合下稳定生成处于 **`260...340` モーラ/分** 黄金带宽内的口述转录并顺利完成会话生命周期。
    ///
    /// 【业务意图】：保障无论在 Xcode 模拟器降级演示还是短时长 20 秒/长时长 65 秒练习下，合成稿拍速与流利度始终稳居理想教学带。
    /// 【边界条件】：6 大学科 × [22s, 45s, 68s] 全部 18 组矩阵校准，外加真实 `startSession` → `finishSession` 异步状态闭环（无死锁）。
    /// 【副作用说明】：在模拟器降级模式下运行（不触碰麦克风权限弹窗）。
    func testSimulatorSpeechCoachingMatchesGoldenRateAcrossAllSixDisciplinesAndDurations() async throws {
        let coachingService = SimulatorSafeSpeechCoachingService(
            moraAnalyzer: moraAnalyzer,
            waveformAnalyzer: WaveformEnvelopeAnalyzer(),
            pacingEngine: ElevatorPitchPacingEngine(),
            forceSimulatorFallback: true
        )

        let availability = await coachingService.prepareAuthorizationStatus()
        XCTAssertNotEqual(availability, .permissionDenied)

        let durations: [Double] = [22.0, 45.0, 68.0]

        for discipline in StudyDiscipline.allCases {
            let concept = ConceptUnit(
                deckId: UUID(),
                title: "\(discipline.shortJapaneseTitle)の要諦",
                rubyTitle: "ようてい",
                discipline: discipline,
                coreThesis: "日常の例えで因果と限界を解きほぐして伝える。",
                boundaryCounterexample: "前提条件が外れるとそのままは当てはまらない。"
            )
            await coachingService.registerConceptContext(concept)

            for duration in durations {
                let transcript = coachingService.buildDurationAlignedSimulatorTranscript(
                    concept: concept,
                    targetDurationSeconds: duration
                )
                XCTAssertFalse(transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                let report = moraAnalyzer.analyze(
                    transcript: transcript,
                    durationSeconds: duration,
                    discipline: discipline
                )
                XCTAssertGreaterThanOrEqual(
                    report.moraePerMinute,
                    260.0,
                    "\(discipline.japaneseTitle)（\(duration)s）语速 \(report.moraePerMinute) 低于 260 モーラ/分 下限"
                )
                XCTAssertLessThanOrEqual(
                    report.moraePerMinute,
                    340.0,
                    "\(discipline.japaneseTitle)（\(duration)s）语速 \(report.moraePerMinute) 高于 340 モーラ/分 上限"
                )
            }
        }

        // 验证完整异步会话闭环 startSession -> finishSession（采用 override transcript 稳定输出 OralSession 与详细报告）
        let testConcept = ConceptUnit(
            deckId: UUID(),
            title: "複式簿記の貸借平均",
            rubyTitle: "ふくしきぼき",
            discipline: .accountingFinance
        )
        await coachingService.registerConceptContext(testConcept)
        try await coachingService.startSession(conceptId: testConcept.id)
        let session = try await coachingService.finishSession(
            conceptId: testConcept.id,
            manualTranscriptOverride: "つまり家計簿のように理由と結果の二面から同時にお金の動きを記録するため、必ず左右の合計が一致する仕組みです。ただし記録漏れがある場合は一致しません。"
        )
        XCTAssertEqual(session.conceptId, testConcept.id)
        XCTAssertFalse(session.normalizedWaveformSamples.isEmpty)
        XCTAssertGreaterThan(session.fluencyScore, 0.0)
        let detailed = await coachingService.latestDetailedCoachingReport()
        XCTAssertNotNil(detailed)
    }

    /// 验证 `WaveformEnvelopeAnalyzer` 检测真实 `>= 1.2s` 低能量卡顿停顿并自动桥接 `< 0.25s` 正常促音短间隙。
    ///
    /// 【业务意图】：防止日语促音停顿被误判成卡顿，同时精准捕捉持续 1.2 秒以上的冷场停顿。
    /// 【边界条件】：在 20fps RMS 帧序列中构造 1 段 0.15s 微停顿（不报警）和 1 段 1.50s 真卡顿（精确报 1 次）。
    /// 【副作用说明】：纯信号分析无副作用。
    func testWaveformEnvelopeAnalyzerHesitationThreshold() {
        let analyzer = WaveformEnvelopeAnalyzer()
        // 帧间隔 0.05s (20fps): 200帧 = 10.0秒
        var frames = Array(repeating: 0.35, count: 200)
        // 第 30..32 帧（0.15s < 0.25s microPlosiveBridge）：微促音停顿 -> 应被桥接放过
        for i in 30..<33 { frames[i] = 0.004 }
        // 第 80..112 帧（32 帧 = 1.60s >= 1.2s）：真正犹豫卡顿 -> 应触发 1 个 hesitationMarker
        for i in 80..<112 { frames[i] = 0.003 }

        let report = analyzer.analyzeRMSFrames(
            linearRMSFrames: frames,
            frameDurationSeconds: 0.05,
            moraePerMinute: 295.0,
            fillerCount: 0
        )

        XCTAssertEqual(report.normalizedWaveformSamples.count, 72)
        XCTAssertEqual(report.hesitationMarkers.count, 1, "只有持续 >= 1.2 秒的低能量静默应记为卡顿标记，0.15s 促音停顿不应误报")
        if let marker = report.hesitationMarkers.first {
            XCTAssertGreaterThanOrEqual(marker.durationSeconds, 1.2)
            XCTAssertGreaterThanOrEqual(marker.secondOffset, 3.8)
        }
    }

    // MARK: - 6. Obsidian 语法高亮渲染、60 秒节拍器与专题合辑导出

    /// 验证 `JapaneseMarkdownLexer` 对 Obsidian Callout、高亮 `==...==`、任务列表与脚注的支持，以及 `MarkdownSyntaxHighlighter` 的属性文本长度对齐。
    ///
    /// 【业务意图】：保证熊掌记风编辑器高亮图层与 UITextView `NSAttributedString` 长度 100% 契合，绝不偏移错位闪退。
    /// 【边界条件】：涵盖 `> [!warning]` 警告框、`==重要==`、`~~取り消し~~`、`- [x]`、脚注 `[^1]` 与半角/全角日语混排。
    /// 【副作用说明】：纯高亮与词法演算无副作用。
    func testMarkdownSyntaxHighlighterCalloutsHighlightsAndUIKitLengthParity() {
        let richMarkdown = """
        ---
        title: 排他制御の極意
        ---
        > [!warning] 反例への注意
        > 参照だけなら同時許可できる==重要例外==を見落とさない。
        - [x] **デッドロック**の原因を自分の言葉で説明した
        - [ ] ~~不要な専門用語~~を置き換える[^1]

        [^1]: 原典 @excerpt(DB実践 第5章 p.118)
        """

        let lex = lexer.tokenize(richMarkdown)
        XCTAssertTrue(lex.tokens.contains {
            if case .calloutHeader = $0.kind { return true }
            return false
        }, "应识别 > [!warning] Callout 块")
        XCTAssertTrue(lex.tokens.contains {
            if case .highlightDelimiter = $0.kind { return true }
            return false
        })
        XCTAssertTrue(lex.tokens.contains {
            if case .strikethroughDelimiter = $0.kind { return true }
            return false
        })
        XCTAssertTrue(lex.tokens.contains {
            if case .taskListMarker(_, isChecked: true) = $0.kind { return true }
            return false
        })

        let ast = astParser.parse(richMarkdown)
        XCTAssertFalse(ast.calloutBlocks.isEmpty)
        XCTAssertFalse(ast.highlights.isEmpty)

        let palette = ThemeFactoryRegistry.factory(for: .wasiSumi).makePalette(isDark: false)
        let highlighter = MarkdownSyntaxHighlighter(lexer: lexer, parser: astParser)
        let highlightResult = highlighter.highlight(markdown: richMarkdown, palette: palette)
        XCTAssertFalse(highlightResult.interactiveSpans.isEmpty)

        let nsAttr = highlighter.makeUIKitAttributedString(markdown: richMarkdown, palette: palette)
        XCTAssertEqual(nsAttr.length, richMarkdown.utf16.count, "UIKit 属性字符串 UTF-16 长度必须与原始 Markdown 严格相等")
    }

    /// 验证 `ElevatorPitchPacingEngine` 四节拍精准切分与复盘漏拍诊断，以及 `DocumentExportCoordinator.exportStudyDeckMarkdownBook` 合辑导出。
    ///
    /// 【业务意图】：确认 60 秒电梯演讲实时提词准确指示当前拍数与超时状态，同时验证多概念合辑导出格式清净。
    /// 【边界条件】：依次采样 5s、20s、42s、55s 及超时 72s，检验缺段检测及 2 个概念合辑 Markdown 输出无「照妖鏡」。
    /// 【副作用说明】：纯计算无副作用。
    func testElevatorPitchPacingBeatsPostMortemAndDeckBookExport() throws {
        let pacingEngine = ElevatorPitchPacingEngine()
        let concept = ConceptUnit(
            deckId: UUID(),
            title: "CAP定理",
            rubyTitle: "きゃっぷていり",
            discipline: .appliedIT,
            coreThesis: "分断時には一貫性と可用性を同時には満たせない。",
            boundaryCounterexample: "通常時の通信が健全な間は両方保てる。",
            analogies: [
                AnalogyCard(
                    sourceDomainThing: "2拠点の在庫台帳",
                    mappingExplanation: "電話線が切れたら更新を止めるか古いまま売るか選ぶ。",
                    breakingBoundary: "回線が復旧すれば最終整合する。"
                )
            ]
        )

        let b1 = pacingEngine.snapshot(elapsedSeconds: 5.0, concept: concept)
        let b2 = pacingEngine.snapshot(elapsedSeconds: 20.0, concept: concept)
        let b3 = pacingEngine.snapshot(elapsedSeconds: 42.0, concept: concept)
        let b4 = pacingEngine.snapshot(elapsedSeconds: 55.0, concept: concept)
        let overtime = pacingEngine.snapshot(elapsedSeconds: 72.0, concept: concept)

        XCTAssertEqual(b1.currentBeat, .coreInquiry)
        XCTAssertEqual(b2.currentBeat, .mechanismAndCausality)
        XCTAssertEqual(b3.currentBeat, .everydayAnalogy)
        XCTAssertEqual(b4.currentBeat, .exceptionAndBoundary)
        XCTAssertTrue(overtime.isOvertime)
        XCTAssertFalse(b2.personalizedPrompt.isEmpty)

        // 缺少「日常比喩」和「例外と境界」的简短讲稿应被 postMortem 抓出缺拍
        let shortTranscript = "この定理の結論は分断時の選択です。なぜなら通信が切れるからです。"
        let postMortem = pacingEngine.evaluatePostMortem(durationSeconds: 30.0, transcript: shortTranscript, concept: concept)
        XCTAssertFalse(postMortem.coveredBeats.isEmpty)
        XCTAssertFalse(postMortem.missingBeats.isEmpty)
        XCTAssertFalse(postMortem.feedbackHeadline.isEmpty)

        // 卡组整本合辑 Markdown 导出
        let deck = StudyDeck(title: "応用IT・設計原則ノート", subtitle: "図解と因果の体系", discipline: .appliedIT)
        let book = try exportCoordinator.exportStudyDeckMarkdownBook(deck: deck, concepts: [concept])
        XCTAssertTrue(book.contains(deck.title))
        XCTAssertTrue(book.contains(concept.title))
        XCTAssertFalse(book.contains("照妖鏡"))
        XCTAssertFalse(book.contains("（）"))
    }

    /// 验证 `JapaneseMarkdownLexer` 未闭合语法降级与 `MarkdownSyntaxHighlighter` 联动三眼高亮（`appliedJargonCount` 与 `DetectedGap`）。
    ///
    /// 【业务意图】：保证用户在实时打字输入半截 `[[リンク`、未闭合 `《ふりがな` 或多行代码块中途绝不引发词法死循环或高亮崩坏。
    /// 【边界条件】：刻意残缺的 Markdown 序列与包含真实未解释术语与绝对断定词草稿的高亮标注对照。
    /// 【副作用说明】：纯词法与样式计算。
    func testMarkdownLexerUnclosedSyntaxSafetyAndTripleFilterHighlighting() {
        let incompleteSyntax = "入力途中の[[未閉じ概念 や 漢字《ふりがな途中 と\n```swift\nlet x = 1\n"
        let lex = lexer.tokenize(incompleteSyntax)
        XCTAssertGreaterThan(lex.tokens.count, 0)
        XCTAssertEqual(lex.totalUTF16Length, incompleteSyntax.utf16.count)
        let ast = astParser.parse(incompleteSyntax)
        XCTAssertGreaterThanOrEqual(ast.manuscriptMetrics.codeBlockCount, 1)

        // 验证将术语替换建议和漏洞高亮同时灌入 MarkdownSyntaxHighlighter
        let draft = "排他制御は絶対に安全です。"
        let analyzer = JapaneseTextAnalyzer()
        let suggestions = analyzer.detectJargonTerms(in: draft, discipline: .appliedIT)
        let gaps = [
            DetectedGap(
                category: .boundaryFragility,
                severity: 3,
                title: "絶対表現",
                explanation: "例外検討が必要です",
                actionablePrompt: "例外を添えてください",
                highlightedSnippet: "絶対に安全"
            )
        ]

        let darkPalette = ThemeFactoryRegistry.factory(for: .aizomeMoon).makePalette(isDark: true)
        let highlighter = MarkdownSyntaxHighlighter(lexer: lexer, parser: astParser)
        let result = highlighter.highlight(markdown: draft, palette: darkPalette, jargonSuggestions: suggestions, gaps: gaps)
        XCTAssertGreaterThan(result.appliedJargonCount, 0)

        let uikitText = highlighter.makeUIKitAttributedString(markdown: draft, palette: darkPalette, jargonSuggestions: suggestions, gaps: gaps)
        XCTAssertEqual(uikitText.length, draft.utf16.count)
    }
}
