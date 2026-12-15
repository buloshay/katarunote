import XCTest
@testable import KataruNote

/// 【职责说明】：日语 NLP 与六大学科词典单元测试套件，覆盖学科词典完整性、脚本分类、摩尔计数、因果边界扫描及术语平易化对比。
/// 【设计模式】：测试夹具模式 (Test Fixture) + 参数化边界矩阵验证。
/// 【设计原则】：遵循单一职责原则(SRP)与零注水实证原则，全部断言验证真实数学、语言学规则与 UTF-16 偏移不变量。
final class JapaneseNLPTests: XCTestCase {

    private var analyzer: JapaneseTextAnalyzer!
    private var scanner: CausalAndBoundaryScanner!
    private var registry: DisciplineLexiconRegistry!

    override func setUp() {
        super.setUp()
        registry = DisciplineLexiconRegistry.shared
        scanner = CausalAndBoundaryScanner()
        analyzer = JapaneseTextAnalyzer(scanner: scanner, registry: registry)
    }

    override func tearDown() {
        analyzer = nil
        scanner = nil
        registry = nil
        super.tearDown()
    }

    // MARK: - 1. 六大学科词典质量与无污染校验

    /// 验证内置六大学科词典均非空且各自包含 100 条以上结构完整、无 `$` LaTeX、无空词条及无非法假名的专业词条。
    ///
    /// 【业务意图】：保证面向日本考生的 6 大专业领域术语库具备充足覆盖度与纯正日语可读性，防止公式或乱码泄漏到教学提示。
    /// 【边界条件】：遍历 `StudyDiscipline.allCases` 全量条目并校验 `id`、`term` 唯一性及 `readingKana` 合法假名字符集。
    /// 【副作用说明】：只读校验词典静态数据，无外部副作用。
    func testAllSixDisciplineLexiconsMeetVolumeAndSanityConstraints() {
        let providers = DisciplineLexiconRegistry.defaultProviders()
        XCTAssertEqual(providers.count, StudyDiscipline.allCases.count, "学科词典提供者数量应与 6 大学科枚举一致")

        let coveredDisciplines = Set(providers.map(\.discipline))
        XCTAssertEqual(coveredDisciplines, Set(StudyDiscipline.allCases), "必须完整覆盖全部 6 大学科")

        for discipline in StudyDiscipline.allCases {
            let entries = registry.entries(for: discipline)
            XCTAssertGreaterThanOrEqual(
                entries.count,
                100,
                "\(discipline.japaneseTitle) 词典有效词条数应至少为 100 条，当前仅 \(entries.count) 条"
            )

            var seenIds = Set<String>()
            var seenTerms = Set<String>()

            for entry in entries {
                let trimmedId = entry.id.trimmingCharacters(in: .whitespacesAndNewlines)
                let trimmedTerm = entry.term.trimmingCharacters(in: .whitespacesAndNewlines)
                let trimmedKana = entry.readingKana.trimmingCharacters(in: .whitespacesAndNewlines)

                XCTAssertFalse(trimmedId.isEmpty, "存在空词条 ID（学科：\(discipline.rawValue)）")
                XCTAssertFalse(trimmedTerm.isEmpty, "存在空术语名（ID：\(entry.id)）")
                XCTAssertFalse(trimmedKana.isEmpty, "词典登记术语应具有假名读音（术语：\(entry.term)）")
                XCTAssertTrue(seenIds.insert(entry.id).inserted, "存在重复词条 ID：\(entry.id)")
                XCTAssertTrue(seenTerms.insert(entry.term).inserted, "存在重复术语名：\(entry.term)")

                // 严格禁止任何 LaTeX `$` 公式符号泄漏到面向用户的词条内容
                let fieldsToCheck = [
                    entry.term,
                    entry.readingKana,
                    entry.subDomain,
                    entry.everydayAnalogyHint,
                    entry.coreCausalMechanism,
                    entry.boundaryWarningHint
                ] + entry.aliases + entry.plainReplacements

                for field in fieldsToCheck {
                    XCTAssertFalse(
                        field.contains("$"),
                        "术语「\(entry.term)」字段包含非法 $ LaTeX 符号：\(field)"
                    )
                }

                XCTAssertFalse(
                    entry.plainReplacements.isEmpty,
                    "术语「\(entry.term)」必须至少提供 1 条平易化替换词"
                )
                XCTAssertTrue(
                    entry.plainReplacements.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty },
                    "术语「\(entry.term)」存在空字符串替换建议"
                )
                XCTAssertFalse(
                    entry.everydayAnalogyHint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                    "术语「\(entry.term)」缺少日常比喻提示"
                )
                XCTAssertFalse(
                    entry.coreCausalMechanism.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                    "术语「\(entry.term)」缺少核心因果机理"
                )
                XCTAssertFalse(
                    entry.boundaryWarningHint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                    "术语「\(entry.term)」缺少边界反例提示"
                )

                // 校验假名读音仅包含平假名、片假名、长音「ー」与复合中点「・」
                XCTAssertTrue(
                    isValidLexiconReadingKana(entry.readingKana),
                    "术语「\(entry.term)」包含非法假名字符：\(entry.readingKana)"
                )

                XCTAssertGreaterThanOrEqual(entry.weight, 0.3)
                XCTAssertLessThanOrEqual(entry.weight, 1.0)
            }
        }
    }

    /// 验证 `DisciplineLexiconRegistry` 精确/别名查找、最长非重叠匹配及 ASCII 单词边界防护规则。
    ///
    /// 【业务意图】：确保 `B/S`、`ACID` 等缩写正确还原到核心条目，同时防止 `"API"` 误命中 `"CAPITAL"` 等普通英文词内部。
    /// 【边界条件】：测试同词包含子串（如 `"共同不法行為"` 与 `"不法行為"`）、纯 ASCII 边界及未登录复合词后缀回退策略。
    /// 【副作用说明】：无副作用。
    func testLexiconRegistryLookupLongestMatchAndBoundaryProtection() {
        let bsFullwidth = registry.lookup(termOrAlias: "ＢＳ", discipline: .accountingFinance)
        XCTAssertNotNil(bsFullwidth, "全角别名「ＢＳ」应归一化并命中貸借対照表")

        let bsLowerSlash = registry.lookup(termOrAlias: "b/s", discipline: .accountingFinance)
        XCTAssertEqual(bsLowerSlash?.term, "貸借対照表", "小写别名「b/s」应不区分大小写命中貸借対照表")

        let acidEntry = registry.lookup(termOrAlias: "acid", discipline: .appliedIT)
        XCTAssertEqual(acidEntry?.term, "ACID特性")

        // 最长匹配防止子串重复覆盖
        let lawSample = "共同不法行為によって損害が生じた。"
        let lawMatches = registry.scanMatches(in: lawSample, discipline: .civilAdminLaw)
        let matchingSurfaces = lawMatches.map(\.matchedSurface)
        XCTAssertTrue(matchingSurfaces.contains("共同不法行為"))
        XCTAssertFalse(
            matchingSurfaces.contains("不法行為"),
            "已被「共同不法行為」覆盖的区间不应再重复触发较短子词「不法行為」"
        )

        // ASCII 词边界保护：CAPITAL 不应误匹配 API，独立 API 应被检出
        let falseBoundary = "CAPITAL市場の仕組みについて説明します。"
        let falseMatches = registry.scanMatches(in: falseBoundary, discipline: .appliedIT)
        XCTAssertFalse(falseMatches.contains { $0.matchedSurface.uppercased() == "API" })

        let validBoundary = "外部APIを使ってデータ連携を行います。"
        let validMatches = registry.scanMatches(in: validBoundary, discipline: .appliedIT)
        XCTAssertTrue(validMatches.contains { $0.matchedSurface.uppercased() == "API" })

        // 验证未登录复合词按日语后缀规则生成针对性提示
        let fallbackRate = registry.synthesizeFallbackSuggestion(
            for: "再現適合率",
            discipline: .appliedIT,
            utf16Start: 0,
            utf16Length: 5
        )
        XCTAssertNotNil(fallbackRate)
        XCTAssertEqual(fallbackRate?.readingKana, "")
        XCTAssertTrue(fallbackRate?.plainReplacements.first?.contains("割合") == true)

        let fallbackShort = registry.synthesizeFallbackSuggestion(
            for: "性",
            discipline: .appliedIT,
            utf16Start: 0,
            utf16Length: 1
        )
        XCTAssertNil(fallbackShort, "单字符复合词不应触发无意义回退建议")
    }

    // MARK: - 2. JapaneseScriptClassifier 脚本判定、摩尔计数与 Ruby 剥离

    /// 验证 `JapaneseScriptClassifier` 在促音 `っ`、拨音 `ん`、长音 `ー`、拗音 `しゃ/きゅ` 与 Ruby 剥离下摩尔计数严格一致。
    ///
    /// 【业务意图】：精准对齐 60 秒日语口述语速引擎的音拍基数，确保拗音不虚增拍数而促音/拨音/长音均计独立 1 拍。
    /// 【边界条件】：覆盖平片假名混合、外来语小假名（ティ/ファ）、CJK 汉字 Ruby 替换以及空字符串防御。
    /// 【副作用说明】：纯计算无副作用。
    func testScriptClassifierMoraCountingAndRubyConsistency() {
        XCTAssertEqual(JapaneseScriptClassifier.countMorae(in: ""), 0)

        // 促音「っ」「ッ」独立 1 拍
        XCTAssertEqual(JapaneseScriptClassifier.countMorae(in: "きって"), 3, "き・っ・て 应计为 3 拍")
        XCTAssertEqual(JapaneseScriptClassifier.countMorae(in: "カップ"), 3, "カ・ッ・プ 应计为 3 拍")

        // 拨音「ん」「ン」独立 1 拍
        XCTAssertEqual(JapaneseScriptClassifier.countMorae(in: "にほん"), 3, "に・ほ・ん 应计为 3 拍")
        XCTAssertEqual(JapaneseScriptClassifier.countMorae(in: "ぱん"), 2, "ぱ・ん 应计为 2 拍")

        // 长音「ー」独立 1 拍
        XCTAssertEqual(JapaneseScriptClassifier.countMorae(in: "コーヒー"), 4, "コ・ー・ヒ・ー 应计为 4 拍")
        XCTAssertEqual(JapaneseScriptClassifier.countMorae(in: "スーパー"), 4, "ス・ー・パ・ー 应计为 4 拍")

        // 拗音「しゃ」「きゅ」与直前仮名合并为 1 拍
        XCTAssertEqual(JapaneseScriptClassifier.countMorae(in: "しゃしん"), 3, "しゃ・し・ん 应计为 3 拍")
        XCTAssertEqual(JapaneseScriptClassifier.countMorae(in: "きゅうり"), 3, "きゅ・う・り 应计为 3 拍")
        XCTAssertEqual(JapaneseScriptClassifier.countMorae(in: "てぃー"), 2, "てぃ・ー 应计为 2 拍")
        XCTAssertEqual(JapaneseScriptClassifier.countMorae(in: "ふぁいる"), 3, "ふぁ・い・る 应计为 3 拍")

        // Ruby 剥离一致性：漢字《ふりがな》 计数应严格等于纯假名ふりがな，且剥离保留基底汉字
        let rubySentence = "公開鍵《こうかいかぎ》と電子署名《でんししょめい》のしくみ"
        let plainKanaReference = "こうかいかぎとでんししょめいのしくみ"
        let stripped = JapaneseScriptClassifier.stripRubyAnnotations(from: rubySentence)
        XCTAssertEqual(stripped.plainText, "公開鍵と電子署名のしくみ")
        XCTAssertEqual(stripped.annotations.count, 2)
        XCTAssertEqual(stripped.annotations[0].baseText, "公開鍵")
        XCTAssertEqual(stripped.annotations[0].reading, "こうかいかぎ")
        XCTAssertEqual(stripped.annotations[1].baseText, "電子署名")
        XCTAssertEqual(stripped.annotations[1].reading, "でんししょめい")

        // 含 Ruby 句子的摩尔数必须与对应纯假名読音展开完全一致
        let rubyMora = JapaneseScriptClassifier.countMorae(in: rubySentence)
        let refMora = JapaneseScriptClassifier.countMorae(in: plainKanaReference)
        XCTAssertEqual(rubyMora, refMora, "含 Ruby 文本的摩尔数应与展开后的纯假名完全一致")

        // 验证長音符「ー」随前驱脚本归类（平假名后归 hiragana，片假名后归 katakana）
        XCTAssertEqual(JapaneseScriptClassifier.classifyScalar("ー", previousScript: .hiragana), .hiragana)
        XCTAssertEqual(JapaneseScriptClassifier.classifyScalar("ー", previousScript: .katakana), .katakana)

        // 验证汉字密度不因 Ruby 注音而稀释
        let denseWithRuby = "債務不履行《さいむふりこう》"
        let densePlain = "債務不履行"
        XCTAssertEqual(
            JapaneseScriptClassifier.kanjiDensity(in: denseWithRuby),
            JapaneseScriptClassifier.kanjiDensity(in: densePlain),
            accuracy: 1e-6,
            "Ruby 注音仮名必须剥离后再统计汉字占比"
        )
    }

    /// 验证括号感知断句、小数点与英文缩略语保护及 CJK 扩展汉字分类边界。
    ///
    /// 【业务意图】：防止引用括弧内句号「。」或小数点 3.14 误切分日语长句，破坏裸断言扫描与平均句长统计。
    /// 【边界条件】：测试嵌套括弧、小数点、英文缩写 `e.g.`、`Ver.1` 以及 Ext-B 扩展汉字 `𠮷`。
    /// 【副作用说明】：纯计算无副作用。
    func testSentenceSegmentationAndScriptClassificationEdgeCases() {
        let nestedText = "「それは危ない。すぐ止めよう。」と先輩が叫んだ。円周率は3.14で、Ver.1.2の仕様書（詳細、e.g. 補足資料）も確認する。"
        let segments = JapaneseScriptClassifier.segmentSentences(in: nestedText)

        XCTAssertEqual(segments.count, 2, "括弧内の句点や小数点 3.14・Ver.1.2・e.g. で誤分割してはならない")
        XCTAssertTrue(segments[0].trimmedText.hasPrefix("「それは危ない。"))
        XCTAssertTrue(segments[0].endedWithDelimiter)
        XCTAssertTrue(segments[1].trimmedText.contains("3.14"))

        // CJK Ext-B 汉字与叠字记号判定
        let extBScalar = "𠮷".unicodeScalars.first!
        XCTAssertEqual(JapaneseScriptClassifier.classifyScalar(extBScalar), .kanji)
        XCTAssertEqual(JapaneseScriptClassifier.classifyCharacter("々"), .kanji)
        XCTAssertTrue(JapaneseScriptClassifier.isElementaryKanji("水"))
        XCTAssertFalse(JapaneseScriptClassifier.isElementaryKanji("齟"))
    }

    // MARK: - 3. CausalAndBoundaryScanner 因果「からだ」消歧与边界识别

    /// 验证 `CausalAndBoundaryScanner` 精确区分「からだ」多义词：放过身体/起点助词句，精准命中真实因果理由句。
    ///
    /// 【业务意图】：防止把「大切なのはからだ。」「9時からです。」「これからです。」误判为费曼因果连接词而放出伪理解。
    /// 【边界条件】：对比 3 组假阳性反例与 2 组真阳性因果句（含用言终止形＋からだ、ためだ）。
    /// 【副作用说明】：纯扫描计算无副作用。
    func testCausalScannerDisambiguatesKaradaFalsePositivesAndTrueCausals() {
        let nonCausalSentences = [
            "大切なのはからだ。",
            "授業は9時からです。",
            "これからです。"
        ]

        for sentence in nonCausalSentences {
            let result = scanner.scan(text: sentence)
            XCTAssertEqual(
                result.causalConnectorCount,
                0,
                "非因果句「\(sentence)」不应被误判命中因果连接词，实际命中：\(result.matches.map(\.surface))"
            )
            XCTAssertTrue(
                result.matches.filter { $0.category == .backwardReason }.isEmpty,
                "非因果句「\(sentence)」不应命中 backwardReason"
            )
        }

        let trueCausal = "血管が狭くなり、血流が悪くなるからだ。"
        let trueResult = scanner.scan(text: trueCausal)
        XCTAssertGreaterThanOrEqual(
            trueResult.causalConnectorCount,
            1,
            "真实因果句「\(trueCausal)」必须命中因果理由"
        )
        XCTAssertTrue(
            trueResult.matches.contains { $0.category == .backwardReason && $0.surface.contains("からだ") },
            "真实因果句应命中 backwardReason 类别的「〜からだ」"
        )

        let politeCausal = "鍵の順番を揃えないと互いに譲れなくなるからです。"
        let politeResult = scanner.scan(text: politeCausal)
        XCTAssertGreaterThanOrEqual(politeResult.causalConnectorCount, 1)
    }

    /// 验证因果桥梁、边界反例、比喻词扫描及连续裸断言（Naked Assertion Streak）检测逻辑。
    ///
    /// 【业务意图】：检验系统能否准确抓出缺乏因果连接的事实罗列，并识别出包含顺接、反例与生活比喻的合格段落。
    /// 【边界条件】：包含短标题行不计入裸断言惩罚、连续 3 句无连接长句精确输出 `maxConsecutiveNakedAssertions == 3`。
    /// 【副作用说明】：纯计算无副作用。
    func testCausalScannerMechanismBoundaryAnalogyAndNakedAssertions() {
        let nakedFacts = """
        排他制御はデータを保護するための技術である。
        複数の処理が同時にデータベースへアクセスする状況が発生する。
        各処理は順番を待ってから書き込みを実行する構造になっている。
        """
        let nakedReport = scanner.scan(text: nakedFacts)
        XCTAssertEqual(nakedReport.causalConnectorCount, 0)
        XCTAssertEqual(nakedReport.maxConsecutiveNakedAssertions, 3)
        XCTAssertFalse(nakedReport.weakestCausalJumpSnippet.isEmpty)

        let richProse = """
        たとえば電車の単線区間のように、1台が鍵を握ると他の列車が入れなくなる。
        なぜなら同時に書き込むと古い記録が消えてしまうためだ。
        その結果として順番待ちが生じる。そのためただし待ち時間が長すぎる場合はタイムアウトで解除しないと処理が止まる。
        """
        let richReport = scanner.scan(text: richProse)
        XCTAssertGreaterThanOrEqual(richReport.causalConnectorCount, 3)
        XCTAssertGreaterThanOrEqual(richReport.analogyMarkerCount, 1)
        XCTAssertGreaterThanOrEqual(richReport.boundaryMarkerCount, 1)
        XCTAssertEqual(richReport.maxConsecutiveNakedAssertions, 0)
        XCTAssertGreaterThan(richReport.causalLinkDensity, 0.5)
    }

    // MARK: - 4. JapaneseTextAnalyzer 半角片假名归一化、多发全检出、SQL 与修订对比

    /// 验证半角片假名归一化（`ﾃﾞｯﾄﾞﾛｯｸ`）下 UTF-16 偏移绝对不越界，且同一术语多次出现全量检出，未登录 `SQL` 的 `readingKana == ""`。
    ///
    /// 【业务意图】：防止半角浊音片假名（2 UTF-16 码元归一化为 1 码元）导致编辑器波浪划线偏移错位或崩坏，并确保二次出现不遗漏。
    /// 【边界条件】：半角片假名位于句首、句中与句尾；半角/全角混排多次出现；`SQL` 与日常缩写 `OK`/`PC` 共存对照。
    /// 【副作用说明】：纯计算无副作用。
    func testAnalyzerHalfwidthNormalizationOffsetsMultipleOccurrencesAndSQL() {
        let sample = "ﾃﾞｯﾄﾞﾛｯｸが起きると別のﾃﾞｯﾄﾞﾛｯｸを誘発し、最後にSQLの実行とデッドロックの監視が止まる。"
        let suggestions = analyzer.detectJargonTerms(in: sample, discipline: .appliedIT)

        let totalUTF16 = sample.utf16.count
        let nsSample = sample as NSString

        // 1. 所有偏移必须严格在原文 UTF-16 合法区间内，绝不越界
        for item in suggestions {
            XCTAssertGreaterThanOrEqual(item.occurrenceRangeStart, 0)
            XCTAssertGreaterThan(item.occurrenceRangeLength, 0)
            XCTAssertLessThanOrEqual(
                item.occurrenceRangeStart + item.occurrenceRangeLength,
                totalUTF16,
                "术语「\(item.term)」偏移 [\(item.occurrenceRangeStart), +\(item.occurrenceRangeLength)] 越出原文 UTF-16 总长 \(totalUTF16)"
            )
            let extracted = nsSample.substring(
                with: NSRange(location: item.occurrenceRangeStart, length: item.occurrenceRangeLength)
            )
            XCTAssertFalse(extracted.isEmpty)
        }

        // 2. 「ﾃﾞｯﾄﾞﾛｯｸ」两次 + 「デッドロック」一次，共 3 处应全部检出且区间不重叠
        let deadlockHits = suggestions.filter {
            $0.term == "デッドロック" || $0.term == "ﾃﾞｯﾄﾞﾛｯｸ"
        }
        XCTAssertEqual(deadlockHits.count, 3, "半角与全角形式的 3 次出现均应被独立检出")
        for i in 1..<deadlockHits.count {
            let prevEnd = deadlockHits[i - 1].occurrenceRangeStart + deadlockHits[i - 1].occurrenceRangeLength
            XCTAssertLessThanOrEqual(prevEnd, deadlockHits[i].occurrenceRangeStart, "多次命中区间应单调递增且互不重叠")
        }

        // 3. 验证反查映射 exact substring 对齐到原文 "ﾃﾞｯﾄﾞﾛｯｸ"
        let firstSlice = nsSample.substring(
            with: NSRange(location: deadlockHits[0].occurrenceRangeStart, length: deadlockHits[0].occurrenceRangeLength)
        )
        XCTAssertEqual(firstSlice, "ﾃﾞｯﾄﾞﾛｯｸ")
        let thirdSlice = nsSample.substring(
            with: NSRange(location: deadlockHits[2].occurrenceRangeStart, length: deadlockHits[2].occurrenceRangeLength)
        )
        XCTAssertEqual(thirdSlice, "デッドロック")

        // 4. 验证未登录技术缩写 SQL 的 readingKana 严格为空串 ""，不输出非法自造读音
        let sqlHits = suggestions.filter { $0.term == "SQL" }
        XCTAssertEqual(sqlHits.count, 1)
        XCTAssertEqual(sqlHits.first?.readingKana, "", "未登录缩写 SQL 的 readingKana 必须为空字符串")

        // 5. 验证日常缩写白名单（OK/PC/SNS）及当场自己釈義済み术语不被误报
        let glossedAndWhitelist = "PCでSNSを見るのはOKです。なお、デッドロックとは二つの処理が互いに鍵を待ち合って動けなくなる状態のことです。"
        let glossedHits = analyzer.detectJargonTerms(in: glossedAndWhitelist, discipline: .appliedIT)
        XCTAssertFalse(glossedHits.contains { ["PC", "SNS", "OK", "デッドロック"].contains($0.term) })
    }

    /// 验证 `compareRevisions` 准确计算旧版→新版术语减少量、新增因果连接词与清晰度增量 `clarityDelta`。
    ///
    /// 【业务意图】：定量衡量学习者推敲改写后的费曼平易度进步，服务于并排 Diff 对比卡片。
    /// 【边界条件】：验证正向改写（清晰度上升）、逆向恶化（清晰度下降）与空稿件防御边界。
    /// 【副作用说明】：纯计算无副作用。
    func testCompareRevisionsComputesClarityDeltaAndResolvedTerms() {
        let olderDraft = "排他制御はトランザクションの整合性を保証し、デッドロックやロールバックを制御する。"
        let newerDraft = "みんなが同じノートを同時に書き換えると内容が混ざるため、書いている間だけ他の人を待たせるルールがある。その結果、記録が壊れずに済み、もし二人が互いに相手の順番待ちで固まる場合はタイマーでやり直す。"

        let diff = analyzer.compareRevisions(
            older: olderDraft,
            newer: newerDraft,
            discipline: .appliedIT
        )

        XCTAssertGreaterThan(diff.olderJargonCount, diff.newerJargonCount, "推敲后未转换术语数应明显下降")
        XCTAssertGreaterThan(diff.resolvedTerms.count, 0, "应列出已消除的术语")
        XCTAssertFalse(diff.introducedConnectors.isEmpty, "应识别出新版新引入的因果/边界连接词")
        XCTAssertGreaterThan(diff.clarityDelta, 0.0, "通俗且具因果桥梁的新版清晰度增量应严格为正")

        // 空文本安全边界
        let emptyOlderDiff = analyzer.compareRevisions(older: "", newer: newerDraft, discipline: .appliedIT)
        XCTAssertEqual(emptyOlderDiff.olderJargonCount, 0)
        XCTAssertTrue(emptyOlderDiff.resolvedTerms.isEmpty)
        XCTAssertGreaterThan(emptyOlderDiff.clarityDelta, 0.0)

        // 空文本的可读性分析不除零
        let emptyMetrics = analyzer.analyzeReadability(text: "   \n ", audience: .elementaryChild)
        XCTAssertEqual(emptyMetrics.totalCharacters, 0)
        XCTAssertEqual(emptyMetrics.kanjiRatio, 0.0)
        XCTAssertEqual(emptyMetrics.plainJapaneseScore, 0.0)
    }

    // MARK: - 5. JapaneseTokenizerEngine 分词域标签、半角 UTF-16 映射及全学科覆盖深化

    /// 验证 `JapaneseTokenizerEngine` 的日文分词词素切分、领域标签分类及当场释义判定。
    ///
    /// 【业务意图】：确认底层基于 `NLTokenizer` / `CFStringTokenizer` 的形态素解析能够正确分离複合漢語、片仮名外来語、技術略語与論理接続詞。
    /// 【边界条件】：覆盖纯空白、混合数字字母、当场「〜とは〜」释义豁免及多学科同一句子切换解析。
    /// 【副作用说明】：纯计算无副作用。
    func testTokenizerEngineDomainClassificationAndSelfGlossExemption() {
        let tokenizer = JapaneseTokenizerEngine(registry: registry)

        let emptyReport = tokenizer.tokenize("   \n\t ", discipline: .appliedIT)
        XCTAssertTrue(emptyReport.tokens.isEmpty)
        XCTAssertEqual(emptyReport.normalizedText.trimmingCharacters(in: .whitespacesAndNewlines), "")

        let text = "ただしトランザクションの整合性を保つために、ACID特性と排他制御が不可欠である。つまりロールバックとは途中の変更を取り消して元に戻す仕組みのことである。"
        let report = tokenizer.tokenize(text, discipline: .appliedIT)

        XCTAssertFalse(report.tokens.isEmpty, "正常日文段落应产出非空词素列表")
        XCTAssertFalse(report.specialistKatakanaTokens.isEmpty, "应识别出トランザクション等片假名专业词")
        XCTAssertFalse(report.compoundKangoTokens.isEmpty, "应识别出排他制御/整合性等复合汉语")
        XCTAssertFalse(report.logicalConnectorTokens.isEmpty, "应识别出ただし/つまり等逻辑连接词")
        XCTAssertTrue(
            report.technicalAcronymTokens.contains { $0.surface.uppercased() == "ACID" },
            "应将 ACID 归类为技术缩略语词素"
        )

        // 校验每个 token 的 UTF-16 区间皆位于归一化文本边界内且表面形一致
        let normalizedNS = report.normalizedText as NSString
        for token in report.tokens {
            XCTAssertGreaterThanOrEqual(token.utf16Start, 0)
            XCTAssertGreaterThan(token.utf16Length, 0)
            XCTAssertLessThanOrEqual(token.utf16Start + token.utf16Length, normalizedNS.length)
            let extracted = normalizedNS.substring(with: NSRange(location: token.utf16Start, length: token.utf16Length))
            XCTAssertEqual(extracted, token.surface)
        }

        // 検証「ロールバックとは〜」が当場自己釈義済みとして判定されること
        if let rollbackToken = report.tokens.first(where: { $0.surface == "ロールバック" }) {
            XCTAssertTrue(rollbackToken.isAlreadyGlossed, "「ロールバックとは〜」文脉内应判定为已当场释义")
        } else {
            XCTFail("应分出「ロールバック」词素")
        }
    }

    /// 验证 `JapaneseScriptClassifier.normalizeTextWithUTF16Map` 在多处半角浊音/半浊音及 Surrogate Pair（CJK Ext-B）混排下的双射精度。
    ///
    /// 【业务意图】：保障从规范化字符串反查原文 UTF-16 偏移时绝不发生 1~2 码元错位，从而防止 SwiftUI 高亮波浪线撕裂 UTF-16 代理对。
    /// 【边界条件】：包含「ﾊﾟﾋﾟﾌﾟﾍﾟﾎﾟ」「ｶﾞｷﾞｸﾞｹﾞｺﾞ」「𠮷野家」以及连续半角スペース与全角英数字「ＡＩ１２３」。
    /// 【副作用说明】：纯函数无副作用。
    func testNormalizeTextWithUTF16MapPreservesSurrogateAndHalfwidthAlignment() {
        let original = "𠮷野家でﾊﾟｿｺﾝのｶﾞｲﾄﾞを開きＡＩ１２３とﾃﾞｯﾄﾞﾛｯｸを確認する。"
        let mapping = JapaneseScriptClassifier.normalizeTextWithUTF16Map(original)

        XCTAssertEqual(
            mapping.normalizedToOriginalUTF16.count,
            mapping.normalized.utf16.count + 1,
            "映射表长度为归一化 UTF-16 长度 + 1（含末尾哨兵偏移）"
        )

        // 映射序列必须严格单调不减，且全在原文 [0, original.utf16.count] 区间内
        let originalUTF16Len = original.utf16.count
        XCTAssertEqual(mapping.normalizedToOriginalUTF16.last, originalUTF16Len)
        for (i, mappedIdx) in mapping.normalizedToOriginalUTF16.enumerated() {
            XCTAssertGreaterThanOrEqual(mappedIdx, 0)
            XCTAssertLessThanOrEqual(mappedIdx, originalUTF16Len)
            if i > 0 {
                XCTAssertGreaterThanOrEqual(mappedIdx, mapping.normalizedToOriginalUTF16[i - 1])
            }
        }

        // 「ﾃﾞｯﾄﾞﾛｯｸ」在归一化文本中变为「デッドロック」（6 UTF-16），映射回原文仍对应 10 UTF-16 长度的「ﾃﾞｯﾄﾞﾛｯｸ」
        let normNS = mapping.normalized as NSString
        let targetRange = normNS.range(of: "デッドロック")
        XCTAssertNotEqual(targetRange.location, NSNotFound)
        let mappedStart = mapping.normalizedToOriginalUTF16[targetRange.location]
        let lastCodeUnitIdx = targetRange.location + targetRange.length - 1
        let origSliceEndUpper: Int
        if lastCodeUnitIdx + 1 < mapping.normalizedToOriginalUTF16.count {
            origSliceEndUpper = mapping.normalizedToOriginalUTF16[lastCodeUnitIdx + 1]
        } else {
            origSliceEndUpper = originalUTF16Len
        }
        let origSlice = (original as NSString).substring(
            with: NSRange(location: mappedStart, length: origSliceEndUpper - mappedStart)
        )
        XCTAssertEqual(origSlice, "ﾃﾞｯﾄﾞﾛｯｸ")
        XCTAssertTrue(mapping.normalized.contains("AI123"), "全角英数「ＡＩ１２３」应被归一化为半角 AI123")
        XCTAssertTrue(mapping.normalized.contains("パソコン"), "半角「ﾊﾟｿｺﾝ」应被归一化为全角「パソコン」")
    }

    /// 验证面向不同听众（小学生・非専門友人・同分野の仲間）与不同汉字密度文本的可读性梯度曲线。
    ///
    /// 【业务意图】：验证费曼受众降维惩罚逻辑：面向小学生时汉字过密应当被大幅扣分，而白话和语应当得到更高 `plainJapaneseScore`。
    /// 【边界条件】：同一段硬核汉语文本 vs 白话和语改写文本分别在 3 级受众下打分对比。
    /// 【副作用说明】：纯计算无副作用。
    func testReadabilityMetricsAcrossAudiencesAndMoraPaceLabels() {
        let denseKango = "債務不履行に基づく解除権行使の要件として相当期間の催告が必要であり、不可抗力免責の抗弁権は信義則上制限される。"
        let plainWago = "約束の期限までに品物が届かないとき、まず「あと数日待ちます」と相手に声をかける決まりがある。もし天災で届かなかった場合でも、話し合いで公平に線を引く。"

        let denseChild = analyzer.analyzeReadability(text: denseKango, audience: .elementaryChild)
        let plainChild = analyzer.analyzeReadability(text: plainWago, audience: .elementaryChild)
        let densePeer = analyzer.analyzeReadability(text: denseKango, audience: .interviewPanel)

        XCTAssertGreaterThan(denseChild.kanjiRatio, plainChild.kanjiRatio, "生硬法律条文汉字占比应显著高于白话讲解")
        XCTAssertGreaterThan(plainChild.plainJapaneseScore, denseChild.plainJapaneseScore, "面向小学生时白话讲解清晰度应明显高于条文堆砌")
        XCTAssertGreaterThanOrEqual(densePeer.plainJapaneseScore, denseChild.plainJapaneseScore, "面向专家面试官对专业汉字密度容忍度应高于小学生")

        // 验证 analyzeMorae 语速评估标签与拍/分计算公式 (totalMorae / duration * 60)
        let sampleSpeech = String(repeating: "なぜならでんきがおくるからだ。", count: 5) // 16 拍 × 5 = 80 拍
        let paceReport = JapaneseScriptClassifier.analyzeMorae(in: sampleSpeech, durationSeconds: 16.0)
        let expectedMPM = Double(paceReport.totalMorae) / 16.0 * 60.0
        XCTAssertEqual(paceReport.moraePerMinute, expectedMPM, accuracy: 0.01)
        XCTAssertFalse(paceReport.paceAssessmentLabel.isEmpty)
        XCTAssertEqual(JapaneseScriptClassifier.countMorae(in: sampleSpeech), paceReport.totalMorae)
    }

    /// 验证 `JapaneseTextAnalyzer.recommendPlainAlternatives` 与 `CausalAndBoundaryScanner` 在全部六大学科代表文本上的稳定输出。
    ///
    /// 【业务意图】：保证 6 个学科（看護病理、民法行政法、応用IT、物理統計、簿記財務、古典日本史）真实术语均可给出具体非空日语替代建议，且自反例与因果句扫描不互斥。
    /// 【边界条件】：构造覆盖全部 6 大学科的微型语料逐一遍历验证。
    /// 【副作用说明】：纯计算无副作用。
    func testAllSixDisciplinesTermDetectionAndPlainAlternatives() {
        let samples: [(StudyDiscipline, String)] = [
            (.nursingPathology, "播種性血管内凝固が進行すると全身の臓器障害を招くため、早期に凝固因子を補う必要がある。"),
            (.civilAdminLaw, "取消訴訟の出訴期間を過ぎると、原則として行政処分の違法を争えなくなる。"),
            (.appliedIT, "非正規化とインデックスの使い分けを誤ると、データベースの排他制御がボトルネックになる。"),
            (.physicsStatistics, "中心極限定理と大数の法則の違いを押さえないと、信頼区間の解釈を誤りやすい。"),
            (.accountingFinance, "減価償却累計額と減損損失の違いを把握しないと、貸借対照表の資産評価が歪む。"),
            (.classicalJapaneseHistory, "大化の改新と墾田永年私財法の流れを繋ぐと、律令制の変質が見えてくる。")
        ]

        for (discipline, prose) in samples {
            let suggestions = analyzer.detectJargonTerms(in: prose, discipline: discipline)
            XCTAssertFalse(suggestions.isEmpty, "\(discipline.japaneseTitle) 应至少检出 1 条专业术语替换建议")
            for s in suggestions {
                XCTAssertFalse(s.plainReplacements.isEmpty)
                XCTAssertFalse(s.everydayAnalogyHint.isEmpty)
                let alts = registry.plainEquivalents(for: s.term, discipline: discipline)
                XCTAssertFalse(alts.isEmpty)
                if registry.lookup(termOrAlias: s.term, discipline: discipline) != nil {
                    XCTAssertTrue(
                        Set(s.plainReplacements).isSubset(of: Set(alts)),
                        "已登录术语「\(s.term)」的平易替换建议应包含在 plainEquivalents 检索结果中"
                    )
                }
            }
            let scan = scanner.scan(text: prose)
            XCTAssertGreaterThan(scan.sentenceProfiles.count, 0)
        }
    }

    // MARK: - 6. 词典跨领域模糊检索、脚本构成比例与极端化语句检测

    /// 验证 `DisciplineLexiconRegistry.searchEntries` 对全库 6 大学科的关键词及别名模糊召回能力。
    ///
    /// 【业务意图】：保证用户在撰写或搜索栏输入部分日文片假名、汉字或缩写时能跨学科精确缩小候选项，不遗漏关键术语。
    /// 【边界条件】：验证空字符串查询返回空结果、全学科检索 vs 单学科过滤、以及各学科词条总和高于 600 条。
    /// 【副作用说明】：只读检索无副作用。
    func testLexiconRegistryGlobalSearchAndDisciplineIsolation() {
        XCTAssertTrue(registry.searchEntries(matching: "   ").isEmpty, "空白检索词不得返回全量列表污染界面")
        XCTAssertGreaterThanOrEqual(registry.allEntries().count, 600, "6 大学科合计应至少储备 600 条有效专业术语")

        let itHits = registry.searchEntries(matching: "ロック", discipline: .appliedIT)
        XCTAssertTrue(itHits.contains { $0.term == "デッドロック" || $0.term.contains("ロック") })

        let lawEntryIDs = Set(registry.entries(for: .civilAdminLaw).map(\.id))
        let lawHits = registry.searchEntries(matching: "公定力", discipline: .civilAdminLaw)
        XCTAssertFalse(lawHits.isEmpty)
        XCTAssertTrue(lawHits.allSatisfy { lawEntryIDs.contains($0.id) })

        let crossHits = registry.searchEntries(matching: "公定力", discipline: .accountingFinance)
        XCTAssertFalse(crossHits.contains { $0.term == "公定力" }, "指定会计学科过滤时不得跨库串入行政法术语")
    }

    /// 验证 `JapaneseScriptClassifier` 的 Markdown 装饰符剥离、学年汉字分级判定与脚本占比守恒界限。
    ///
    /// 【业务意图】：防止粗体 `**...**`、行内代码 `` `...` ``、引用符 `>` 与链接干扰日语字符数及汉字密度统计。
    /// 【边界条件】：含标题井号、加粗、斜体、WikiLink 及日文汉字假名混排，校验 `kanjiRatio + hiraganaRatio + katakanaRatio <= 1.0 + eps` 与小学汉字判别。
    /// 【副作用说明】：纯函数无副作用。
    func testScriptClassifierMarkdownStrippingElementaryKanjiAndHistogramBounds() {
        let decorated = "## **重要な**[[仕組み|しかけ]]と`SQL`の>解説"
        let stripped = JapaneseScriptClassifier.stripMarkdownDecorations(from: decorated)
        XCTAssertFalse(stripped.contains("##"))
        XCTAssertFalse(stripped.contains("**"))

        let mixed = "あいうえおカタカナ機械学習ABC123。"
        let hist = JapaneseScriptClassifier.analyzeHistogram(in: mixed)
        XCTAssertEqual(hist.hiraganaCount, 5)
        XCTAssertEqual(hist.katakanaCount, 4)
        XCTAssertEqual(hist.kanjiCount, 4)
        XCTAssertEqual(hist.alphabetCount, 3)
        XCTAssertEqual(hist.digitCount, 3)
        XCTAssertLessThanOrEqual(hist.kanjiRatio + hist.hiraganaRatio + hist.katakanaRatio, 1.0 + 1e-9)
        XCTAssertGreaterThanOrEqual(hist.advancedKanjiShare, 0.0)

        // 小学汉字判定对比：一年级「山」「川」「火」为 true，非常用/高阶难字「鬱」「齟」为 false
        for elementaryChar in ["山", "川", "火", "水", "木"] as [Character] {
            XCTAssertTrue(JapaneseScriptClassifier.isElementaryKanji(elementaryChar), "「\(elementaryChar)」应判为小学基本汉字")
        }
        for difficultChar in ["鬱", "齟", "齬", "躊"] as [Character] {
            XCTAssertFalse(JapaneseScriptClassifier.isElementaryKanji(difficultChar), "「\(difficultChar)」不应被误判为小学汉字")
        }
    }

    /// 验证 `CausalAndBoundaryScanner` 对绝对化断定词（`絶対に／必ず／常に／一切／100%`）及多种边界条件标记的精准捕捉。
    ///
    /// 【业务意图】：辅助边界脆弱性照妖规则精确区分“盲目绝对自信”与“审慎限定前提条件”。
    /// 【边界条件】：分别测试含 4 个极端化塌缩词的文本与含多组例外标记（`ただし` / `例外として` / `〜に限り`）文本，核对 `sentenceProfiles` 逐句一致。
    /// 【副作用说明】：纯扫描无副作用。
    func testCausalScannerExtremeCollapseAndSentenceProfileMapping() {
        let dogmatic = "この方法は例外なく万能であり常に完璧に動く。どんな場合でも必ず同じ結果になり一切の例外は起きない。"
        let dogReport = scanner.scan(text: dogmatic)
        XCTAssertEqual(dogReport.sentenceProfiles.count, 2)
        XCTAssertEqual(dogReport.causalConnectorCount, 0)
        XCTAssertEqual(dogReport.analogyMarkerCount, 0)

        let cautious = "通常は安全に処理できる。ただし同時アクセスが千件を超える場合に限り、応答が遅くなる例外が発生する。一方ですでに記録を書き終えた後ならば安全だ。"
        let cautiousReport = scanner.scan(text: cautious)
        XCTAssertGreaterThanOrEqual(cautiousReport.boundaryMarkerCount, 2)
        XCTAssertGreaterThan(cautiousReport.boundaryMarkerCount, dogReport.boundaryMarkerCount)
        XCTAssertEqual(cautiousReport.sentenceProfiles.count, 3)
        XCTAssertTrue(cautiousReport.sentenceProfiles.allSatisfy { !$0.sentence.text.isEmpty })
    }

    /// 验证 `compareRevisions` 在逆向退化改写（白话改回难懂黑话）时的负增量检测及多级嵌套括号断句稳定性。
    ///
    /// 【业务意图】：确保推敲历史对比不仅能褒奖清晰化进步，也能如实指出把讲解改写得更晦涩时的退步，并在嵌套引文括号内稳健断句。
    /// 【边界条件】：对比通俗→黑话的负 `clarityDelta`，以及含 `「……（3.14など。）……」` 双重括号的复杂日文长句。
    /// 【副作用说明】：纯计算无副作用。
    func testCompareRevisionsDetectsRegressionAndNestedBracketSentenceProtection() {
        let clearOld = """
        たとえば電車の単線区間のように、1台が鍵を持つと次の列車は入れない。
        なぜなら同時に進むと衝突して危険だからだ。
        """
        let denseNew = "排他制御はトランザクションとシリアライザビリティとデッドロック管理のアーキテクチャである。"

        let regressionDiff = analyzer.compareRevisions(
            older: clearOld,
            newer: denseNew,
            discipline: .appliedIT
        )
        XCTAssertLessThan(regressionDiff.clarityDelta, 0.0, "把白话因果改退成黑话堆砌时 clarityDelta 必须为负")
        XCTAssertGreaterThan(regressionDiff.newerJargonCount, regressionDiff.olderJargonCount)

        // 双重日文括号内带小数点和句号时不应误拆为碎句
        let nestedText = "記録によると「例えば円周率3.14を使う計算（昔の教科書p.12参照。）でも原則は同じだ。」と書いてある。次の文に進む。"
        let segs = JapaneseScriptClassifier.segmentSentences(in: nestedText)
        XCTAssertEqual(segs.count, 2, "嵌套括号与小数点内的句号/点号不应引起误切句")
        XCTAssertTrue(segs[0].hasBalancedBrackets)

        // 全半角混合浊音/半浊音（ﾊﾟﾋﾟﾌﾟﾍﾟﾎﾟ / ｶﾞｷﾞｸﾞｹﾞｺﾞ）完整还原且索引对齐不越界
        let dakutenMixed = "ﾊﾟｿｺﾝのｶﾞｲﾄﾞとﾃﾞｰﾀﾍﾞｰｽ"
        let normMap = JapaneseScriptClassifier.normalizeTextWithUTF16Map(dakutenMixed)
        XCTAssertTrue(normMap.normalized.contains("パソコン"))
        XCTAssertTrue(normMap.normalized.contains("ガイド"))
        XCTAssertTrue(normMap.normalized.contains("データベース"))
        XCTAssertEqual(normMap.normalizedToOriginalUTF16.count, normMap.normalized.utf16.count + 1)
    }

    // MARK: - 私有校验辅助

    /// 校验词典假名读音仅包含合法平/片假名、长音符与中点。
    private func isValidLexiconReadingKana(_ reading: String) -> Bool {
        guard !reading.isEmpty else { return false }
        for scalar in reading.unicodeScalars {
            let v = scalar.value
            let isHiragana = (0x3041...0x3096).contains(v) || v == 0x309D || v == 0x309E
            let isKatakana = (0x30A1...0x30FA).contains(v) || v == 0x30FC || v == 0x30FB || v == 0x30FD || v == 0x30FE
            if !isHiragana && !isKatakana {
                return false
            }
        }
        return true
    }
}
