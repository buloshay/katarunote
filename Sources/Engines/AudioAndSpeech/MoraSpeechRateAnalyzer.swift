import CoreFoundation
import Foundation

/// 【职责说明】：日语费曼口述讲解的语速评价区间枚举（最佳基准：280〜360 モーラ/分）。
/// 【设计模式】：评价区间值对象。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)。
public enum SpeechRateBand: String, CaseIterable, Sendable, Hashable, Codable {
    /// 过慢（< 220 モーラ/分）：思路停顿偏多或过度迟疑。
    case tooSlow
    /// 偏慢慎重（220..<280 モーラ/分）：稳重但略显犹豫。
    case deliberateSlow
    /// 黄金讲解节奏（280...360 モーラ/分）：最适合听众吸收的日语清晰节奏。
    case optimal
    /// 略快（360<..430 モーラ/分）：精力充沛，但复杂因果处建议留白。
    case brisk
    /// 过快赶读（> 430 モーラ/分）：容易变成背诵流水账，听众难以消化。
    case rushed

    /// 最佳日语讲解语速下限（モーラ/分）。
    public static let optimalLowerBound: Double = 280.0
    /// 最佳日语讲解语速上限（モーラ/分）。
    public static let optimalUpperBound: Double = 360.0

    /// 地道日语语速标签。
    public var japaneseTitle: String {
        switch self {
        case .tooSlow: return "ゆっくり・間が多め"
        case .deliberateSlow: return "やや慎重なテンポ"
        case .optimal: return "理想的な解説ペース"
        case .brisk: return "やや早口・テンポ重視"
        case .rushed: return "早口・詰め込み気味"
        }
    }

    /// 针对当前语速区间的日语教练建议。
    public var coachingFeedback: String {
        switch self {
        case .tooSlow:
            return "言葉を探しながら話している状態です。まずは接続詞（「たとえば」「なぜなら」）を先に口に出すと流れが繋がります。"
        case .deliberateSlow:
            return "丁寧で聞き取りやすい速さです。結論の一文をもう少しテンポよく言い切ると説得力が増します。"
        case .optimal:
            return "日本語の講義として最も聴き取りやすい理想ペース（280〜360 モーラ/分）を保てています。"
        case .brisk:
            return "情報伝達のキレは良好です。重要な因果のつなぎ目で 0.5 秒ほど意識的に間を取るとさらに伝わります。"
        case .rushed:
            return "暗記した文を一気に読み上げるペースに近づいています。比喩の箇所で一呼吸置き、相手の理解を待ちましょう。"
        }
    }

    /// 根据每分钟摩尔数确定评价区间。
    ///
    /// 【业务意图】：对照日语黄金讲解速度（280〜360 モーラ/分）分类演讲快慢节奏。
    /// 【边界条件】：小于 220 判为过慢，大于 430 判为过快。
    /// 【副作用说明】：纯函数无副作用。
    public static func classify(moraePerMinute: Double) -> SpeechRateBand {
        switch moraePerMinute {
        case ..<220.0: return .tooSlow
        case 220.0..<280.0: return .deliberateSlow
        case 280.0...360.0: return .optimal
        case 360.0..<430.0: return .brisk
        default: return .rushed
        }
    }
}

/// 【职责说明】：在口述转写文本中检出的单个日语口癖（フィラー）实例。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct DetectedFillerOccurrence: Identifiable, Sendable, Hashable, Codable {
    public let id: UUID
    public let canonicalForm: String
    public let matchedSurface: String
    public let category: JapaneseFillerCategory
    public let utf16Start: Int
    public let utf16Length: Int
    public let replacementHint: String

    public init(
        id: UUID = UUID(),
        canonicalForm: String,
        matchedSurface: String,
        category: JapaneseFillerCategory,
        utf16Start: Int,
        utf16Length: Int,
        replacementHint: String
    ) {
        self.id = id
        self.canonicalForm = canonicalForm
        self.matchedSurface = matchedSurface
        self.category = category
        self.utf16Start = max(0, utf16Start)
        self.utf16Length = max(0, utf16Length)
        self.replacementHint = replacementHint
    }
}

/// 【职责说明】：日语文本精确摩尔分解结果。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MoraSegmentationResult: Sendable, Hashable, Codable {
    public let originalText: String
    public let normalizedKanaReading: String
    public let moraUnits: [String]
    public let moraCount: Int

    public init(
        originalText: String,
        normalizedKanaReading: String,
        moraUnits: [String]
    ) {
        self.originalText = originalText
        self.normalizedKanaReading = normalizedKanaReading
        self.moraUnits = moraUnits
        self.moraCount = moraUnits.count
    }
}

/// 【职责说明】：一次口述日语演讲的语速、摩尔计数、口癖与术语残留完整分析报告。
/// 【设计模式】：诊断聚合值对象 (Diagnostic Aggregate)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约。
public struct SpeechRateAnalysisReport: Sendable, Hashable, Codable {
    public let transcript: String
    public let durationSeconds: Double
    public let moraCount: Int
    public let moraePerMinute: Double
    public let rateBand: SpeechRateBand
    public let normalizedKanaReading: String
    public let fillerOccurrences: [DetectedFillerOccurrence]
    public let fillerCountByCanonical: [String: Int]
    public let fillerDensityPer100Morae: Double
    public let detectedCausalConnectors: [String]
    public let detectedJargonTerms: [String]
    public let detectedJargonCount: Int
    public let coachingSummary: String

    public init(
        transcript: String,
        durationSeconds: Double,
        moraCount: Int,
        moraePerMinute: Double,
        rateBand: SpeechRateBand,
        normalizedKanaReading: String,
        fillerOccurrences: [DetectedFillerOccurrence],
        fillerCountByCanonical: [String: Int],
        fillerDensityPer100Morae: Double,
        detectedCausalConnectors: [String],
        detectedJargonTerms: [String],
        coachingSummary: String
    ) {
        self.transcript = transcript
        self.durationSeconds = durationSeconds
        self.moraCount = moraCount
        self.moraePerMinute = moraePerMinute
        self.rateBand = rateBand
        self.normalizedKanaReading = normalizedKanaReading
        self.fillerOccurrences = fillerOccurrences
        self.fillerCountByCanonical = fillerCountByCanonical
        self.fillerDensityPer100Morae = fillerDensityPer100Morae
        self.detectedCausalConnectors = detectedCausalConnectors
        self.detectedJargonTerms = detectedJargonTerms
        self.detectedJargonCount = detectedJargonTerms.count
        self.coachingSummary = coachingSummary
    }
}

/// 【职责说明】：日语摩尔计数、语速评测与口癖检测器接口。
/// 【设计模式】：策略模式接口 (Strategy Interface)。
/// 【设计原则】：遵循接口隔离原则(ISP)与依赖倒置原则(DIP)。
public protocol IMoraSpeechRateAnalyzer: Sendable {
    /// 将任意包含汉字、假名、数字与英文字母缩写的日语文本拆分为精确摩尔序列。
    ///
    /// 【业务意图】：根据日语拍（モーラ）音韵规律还原文本实际口述音拍数。
    /// 【边界条件】：空字符串返回 `moraCount = 0`。
    /// 【副作用说明】：纯函数无副作用。
    func countMorae(in text: String) -> MoraSegmentationResult

    /// 检测日语口述转写中的口癖停顿词（`えーと`、`あのー`、`えっと`、`まあ`、`なんか`、`そのー` 等）。
    ///
    /// 【业务意图】：识别口述中の停顿填充语，同时借助停顿上下文避免误判指示代词。
    /// 【边界条件】：空文本返回空数组；匹配位置与原始 UTF-16 坐标严格对齐。
    /// 【副作用说明】：纯函数无副作用。
    func detectFillers(in transcript: String) -> [DetectedFillerOccurrence]

    /// 计算完整的语速（Mora/min）、口癖密度、因果连接词与专业术语残留。
    ///
    /// 【业务意图】：定量评测讲演节奏是否落入 280〜360 モーラ/分黄金讲解区间。
    /// 【边界条件】：`durationSeconds` 极小时自动保底钳制防止除零。
    /// 【副作用说明】：纯函数无副作用。
    func analyze(transcript: String, durationSeconds: Double, discipline: StudyDiscipline?) -> SpeechRateAnalysisReport
}

/// 【职责说明】：结合离线音韵词典、日语数词变换与 CoreFoundation 音素分词器的精准日语摩尔语速分析引擎。
/// 【设计模式】：管道过滤器 + 策略模式 (Pipeline Filter + Strategy)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 并发安全契约（纯计算 `Sendable`）。
public struct MoraSpeechRateAnalyzer: IMoraSpeechRateAnalyzer {
    public init() {}

    /// 精确统计日语文本的摩尔（モーラ）数与音拍序列。
    ///
    /// 【业务意图】：处理真实音声识别输出中混杂的汉字复合词、阿拉伯数字助数词、片假名外来语与英文缩写，
    /// 严格按照日语拍（拗音1拍・促音1拍・撥音1拍・長音1拍）分解。
    /// 【边界条件】：空字符串返回 `moraCount = 0`；不依赖网络服务，完全离线执行。
    /// 【副作用说明】：纯函数无副作用。
    public func countMorae(in text: String) -> MoraSegmentationResult {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return MoraSegmentationResult(originalText: text, normalizedKanaReading: "", moraUnits: [])
        }

        // 1. 剥离显式或隐式ルビ格式，仅保留注音读音以便按实际发音计拍
        let resolvedRuby = replaceRubySyntaxWithReading(trimmed)

        // 2. 词典优先替换专业复合词与缩写，并用占位与假名拼装完整读音串
        let kanaReading = convertJapaneseTextToKana(resolvedRuby)

        // 3. 按日语音韵规则切分摩尔单元
        let units = splitKanaIntoMorae(kanaReading)

        return MoraSegmentationResult(
            originalText: text,
            normalizedKanaReading: kanaReading,
            moraUnits: units
        )
    }

    /// 识别日语口述转写文本中的犹豫口癖（えーと、あのー、えっと、まあ、なんか、そのー 等）。
    ///
    /// 【业务意图】：识别打断讲解流畅度与削弱说服力的填充词，并利用上下文停顿规则防止误判正常指示代词。
    /// 【边界条件】：对短形式 `あの`/`その`/`まあ` 检查边界符号，避免把 `あの法律` 误判为口癖。
    /// 【副作用说明】：纯函数无副作用。
    public func detectFillers(in transcript: String) -> [DetectedFillerOccurrence] {
        guard !transcript.isEmpty else { return [] }

        var occurrences: [DetectedFillerOccurrence] = []
        var occupiedRanges: [Range<String.Index>] = []

        for rule in JapaneseMoraPhonologyLexicon.fillerRules {
            let sortedVariants = rule.surfaceVariants.sorted { $0.count > $1.count }
            for variant in sortedVariants {
                var searchStart = transcript.startIndex
                while searchStart < transcript.endIndex,
                      let found = transcript.range(of: variant, range: searchStart..<transcript.endIndex) {
                    searchStart = found.upperBound

                    // 避免长短变体重叠重复计数
                    if occupiedRanges.contains(where: { $0.overlaps(found) }) {
                        continue
                    }

                    let isValid = validateFillerBoundary(
                        in: transcript,
                        range: found,
                        variant: variant,
                        requiresBoundary: rule.requiresPauseBoundaryWhenShort
                    )
                    guard isValid else { continue }

                    occupiedRanges.append(found)
                    let utf16Start = transcript.utf16.distance(from: transcript.startIndex, to: found.lowerBound)
                    let utf16Len = transcript.utf16.distance(from: found.lowerBound, to: found.upperBound)

                    occurrences.append(DetectedFillerOccurrence(
                        canonicalForm: rule.canonicalForm,
                        matchedSurface: variant,
                        category: rule.category,
                        utf16Start: utf16Start,
                        utf16Length: utf16Len,
                        replacementHint: rule.replacementHint
                    ))
                }
            }
        }

        return occurrences.sorted { $0.utf16Start < $1.utf16Start }
    }

    /// 综合评测一次口述转写的摩尔语速、口癖密度、因果逻辑衔接词与术语残留数量。
    ///
    /// 【业务意图】：为 60 秒费曼口述教练、波形时间轴与 `OralSession` 提供权威客观定量数据。
    /// 【边界条件】：当 `durationSeconds < 0.5` 时按最小有效时长安全钳制，杜绝除零异常或天文数字语速。
    /// 【副作用说明】：纯函数无副作用。
    public func analyze(
        transcript: String,
        durationSeconds: Double,
        discipline: StudyDiscipline? = nil
    ) -> SpeechRateAnalysisReport {
        let segmentation = countMorae(in: transcript)
        let effectiveDuration = max(1.0, durationSeconds)
        let moraePerMin = segmentation.moraCount == 0
            ? 0.0
            : (Double(segmentation.moraCount) / effectiveDuration) * 60.0

        let band = SpeechRateBand.classify(moraePerMinute: moraePerMin)
        let fillers = detectFillers(in: transcript)

        var countsByCanonical: [String: Int] = [:]
        for filler in fillers {
            countsByCanonical[filler.canonicalForm, default: 0] += 1
        }

        let fillerDensity = segmentation.moraCount > 0
            ? (Double(fillers.count) / Double(segmentation.moraCount)) * 100.0
            : 0.0

        let causalConnectors = detectSpokenCausalConnectors(in: transcript)
        let spokenJargon = detectSpokenJargonTerms(in: transcript, discipline: discipline)

        let summary = buildJapaneseCoachingSummary(
            moraCount: segmentation.moraCount,
            moraePerMinute: moraePerMin,
            rateBand: band,
            fillers: fillers,
            causalConnectors: causalConnectors,
            jargonTerms: spokenJargon
        )

        return SpeechRateAnalysisReport(
            transcript: transcript,
            durationSeconds: durationSeconds,
            moraCount: segmentation.moraCount,
            moraePerMinute: moraePerMin,
            rateBand: band,
            normalizedKanaReading: segmentation.normalizedKanaReading,
            fillerOccurrences: fillers,
            fillerCountByCanonical: countsByCanonical,
            fillerDensityPer100Morae: fillerDensity,
            detectedCausalConnectors: causalConnectors,
            detectedJargonTerms: spokenJargon,
            coachingSummary: summary
        )
    }
}

// MARK: - 私有文本转假名与摩尔切分核心

private extension MoraSpeechRateAnalyzer {
    /// 将文本中的 `漢字《ふりがな》` 注音结构直接替换为读音假名。
    func replaceRubySyntaxWithReading(_ text: String) -> String {
        var result = text
        let pattern = #"(?:[｜|][^《\n]+|[\u4E00-\u9FFF々ヶ〆〇]+)《([^》\n]+)》"#
        if let regex = try? NSRegularExpression(pattern: pattern) {
            let fullNSRange = NSRange(result.startIndex..., in: result)
            let matches = regex.matches(in: result, range: fullNSRange).reversed()
            for match in matches where match.numberOfRanges >= 2 {
                if let wholeRange = Range(match.range(at: 0), in: result),
                   let readingRange = Range(match.range(at: 1), in: result) {
                    let reading = String(result[readingRange])
                    result.replaceSubrange(wholeRange, with: reading)
                }
            }
        }
        return result
    }

    /// 混合离线复合词词典、数词/助数词规则、缩略语展开与 `CFStringTokenizer` 音素转换生成全假名读音。
    func convertJapaneseTextToKana(_ input: String) -> String {
        // 1. 归一化全角英数到半角（保持全角假名与汉字）
        let asciiNormalized = normalizeAlphanumericWidth(input)

        var output = ""
        var index = asciiNormalized.startIndex

        while index < asciiNormalized.endIndex {
            let remaining = asciiNormalized[index...]

            // 跳过标点与空白
            let currentChar = asciiNormalized[index]
            if isIgnorablePunctuationOrSpace(currentChar) {
                index = asciiNormalized.index(after: index)
                continue
            }

            // A. 纯假名或长音符直接追加
            if isKanaOrProlongation(currentChar) {
                output.append(convertKatakanaToHiragana(currentChar))
                index = asciiNormalized.index(after: index)
                continue
            }

            // B. 优先匹配离线专业词典复合词（最精准）
            if let matchedCompound = matchLongestLexiconCompound(in: remaining) {
                output.append(convertKatakanaStringToHiragana(matchedCompound.reading))
                index = asciiNormalized.index(index, offsetBy: matchedCompound.term.count)
                continue
            }

            // C. 匹配阿拉伯数字（+ 可选助数词）
            if currentChar.isASCII && currentChar.isNumber {
                let numResult = consumeArabicNumberAndCounter(in: asciiNormalized, from: index)
                output.append(numResult.kanaReading)
                index = numResult.nextIndex
                continue
            }

            // D. 匹配连续 ASCII 字母 / 专业缩略语
            if currentChar.isASCII && currentChar.isLetter {
                let latinEnd = scanWhile(in: asciiNormalized, from: index) { $0.isASCII && ($0.isLetter || $0.isNumber) }
                let token = String(asciiNormalized[index..<latinEnd])
                output.append(expandLatinTokenToKana(token))
                index = latinEnd
                continue
            }

            // E. 连续汉字/未命中词典片段交由 CFStringTokenizer 日语音素解析
            if isKanjiOrSymbol(currentChar) {
                let kanjiEnd = scanWhile(in: asciiNormalized, from: index) { isKanjiOrSymbol($0) }
                let kanjiSpan = String(asciiNormalized[index..<kanjiEnd])
                output.append(transcribeKanjiSpanWithTokenizer(kanjiSpan))
                index = kanjiEnd
                continue
            }

            index = asciiNormalized.index(after: index)
        }

        return output
    }

    func matchLongestLexiconCompound(in slice: Substring) -> (term: String, reading: String)? {
        guard let first = slice.first else { return nil }
        for entry in JapaneseMoraPhonologyLexicon.domainCompoundReadings {
            if entry.term.first == first && slice.hasPrefix(entry.term) {
                return entry
            }
        }
        return nil
    }

    func consumeArabicNumberAndCounter(in text: String, from start: String.Index) -> (kanaReading: String, nextIndex: String.Index) {
        var idx = start
        var intPart = ""
        var fracPart = ""
        var seenDot = false

        while idx < text.endIndex {
            let ch = text[idx]
            if ch.isASCII && ch.isNumber {
                if seenDot { fracPart.append(ch) } else { intPart.append(ch) }
                idx = text.index(after: idx)
            } else if ch == "." && !seenDot {
                let next = text.index(after: idx)
                if next < text.endIndex && text[next].isASCII && text[next].isNumber {
                    seenDot = true
                    idx = next
                } else {
                    break
                }
            } else if ch == "," {
                // 跳过千分位逗号（如 10,000）
                let next = text.index(after: idx)
                if next < text.endIndex && text[next].isASCII && text[next].isNumber {
                    idx = next
                } else {
                    break
                }
            } else {
                break
            }
        }

        let numberValue = Int(intPart) ?? 0
        var numberKana = convertIntegerToJapaneseKana(numberValue)
        if !fracPart.isEmpty {
            numberKana += "てん" + fracPart.map { singleDigitKana($0) }.joined()
        }

        // 检查紧随其后的助数词并处理基础促音音变
        let tail = text[idx...]
        for counter in JapaneseMoraPhonologyLexicon.counterReadings {
            if tail.hasPrefix(counter.suffix) {
                let adjusted = applyJapaneseCounterEuphony(
                    numberValue: numberValue,
                    baseNumberKana: numberKana,
                    counterSuffix: counter.suffix,
                    counterReading: counter.reading
                )
                let nextIdx = text.index(idx, offsetBy: counter.suffix.count)
                return (adjusted, nextIdx)
            }
        }

        return (numberKana, idx)
    }

    func applyJapaneseCounterEuphony(
        numberValue: Int,
        baseNumberKana: String,
        counterSuffix: String,
        counterReading: String
    ) -> String {
        let lastDigit = numberValue % 10
        if counterSuffix == "回" || counterSuffix == "個" || counterSuffix == "件" {
            if lastDigit == 1 && baseNumberKana.hasSuffix("いち") {
                return String(baseNumberKana.dropLast(2)) + "いっ" + counterReading
            }
            if lastDigit == 6 && baseNumberKana.hasSuffix("ろく") {
                return String(baseNumberKana.dropLast(2)) + "ろっ" + counterReading
            }
            if lastDigit == 8 && baseNumberKana.hasSuffix("はち") {
                return String(baseNumberKana.dropLast(2)) + "はっ" + counterReading
            }
            if numberValue % 10 == 0 && numberValue > 0 && baseNumberKana.hasSuffix("じゅう") {
                return String(baseNumberKana.dropLast(3)) + "じゅっ" + counterReading
            }
        }
        if counterSuffix == "分" || counterSuffix == "分間" {
            if lastDigit == 1 && baseNumberKana.hasSuffix("いち") {
                return String(baseNumberKana.dropLast(2)) + "いっぷん" + (counterSuffix == "分間" ? "かん" : "")
            }
            if lastDigit == 3 && baseNumberKana.hasSuffix("さん") {
                return baseNumberKana + "ぷん" + (counterSuffix == "分間" ? "かん" : "")
            }
            if lastDigit == 6 && baseNumberKana.hasSuffix("ろく") {
                return String(baseNumberKana.dropLast(2)) + "ろっぷん" + (counterSuffix == "分間" ? "かん" : "")
            }
            if numberValue % 10 == 0 && numberValue > 0 && baseNumberKana.hasSuffix("じゅう") {
                return String(baseNumberKana.dropLast(3)) + "じゅっぷん" + (counterSuffix == "分間" ? "かん" : "")
            }
        }
        return baseNumberKana + counterReading
    }

    func convertIntegerToJapaneseKana(_ n: Int) -> String {
        if n == 0 { return "ぜろ" }
        if n < 0 { return "まいなす" + convertIntegerToJapaneseKana(-n) }

        var remaining = n
        var parts: [String] = []

        if remaining >= 100_000_000 {
            let oku = remaining / 100_000_000
            parts.append(convertUnder10000(oku) + "おく")
            remaining %= 100_000_000
        }
        if remaining >= 10_000 {
            let man = remaining / 10_000
            parts.append(convertUnder10000(man) + "まん")
            remaining %= 10_000
        }
        if remaining > 0 {
            parts.append(convertUnder10000(remaining))
        }
        return parts.joined()
    }

    func convertUnder10000(_ n: Int) -> String {
        var result = ""
        let thousands = n / 1000
        let hundreds = (n % 1000) / 100
        let tens = (n % 100) / 10
        let ones = n % 10

        if thousands > 0 {
            switch thousands {
            case 1: result += "せん"
            case 3: result += "さんぜん"
            case 8: result += "はっせん"
            default: result += singleDigitIntKana(thousands) + "せん"
            }
        }
        if hundreds > 0 {
            switch hundreds {
            case 1: result += "ひゃく"
            case 3: result += "さんびゃく"
            case 6: result += "ろっぴゃく"
            case 8: result += "はっぴゃく"
            default: result += singleDigitIntKana(hundreds) + "ひゃく"
            }
        }
        if tens > 0 {
            if tens == 1 {
                result += "じゅう"
            } else {
                result += singleDigitIntKana(tens) + "じゅう"
            }
        }
        if ones > 0 {
            result += singleDigitIntKana(ones)
        }
        return result
    }

    func singleDigitIntKana(_ d: Int) -> String {
        switch d {
        case 0: return "ぜろ"
        case 1: return "いち"
        case 2: return "に"
        case 3: return "さん"
        case 4: return "よん"
        case 5: return "ご"
        case 6: return "ろく"
        case 7: return "なな"
        case 8: return "はち"
        case 9: return "きゅう"
        default: return ""
        }
    }

    func singleDigitKana(_ ch: Character) -> String {
        singleDigitIntKana(Int(String(ch)) ?? 0)
    }

    func expandLatinTokenToKana(_ token: String) -> String {
        let upper = token.uppercased()
        if let hit = JapaneseMoraPhonologyLexicon.acronymReadings[upper] {
            return convertKatakanaStringToHiragana(hit)
        }
        // 全大写缩略语（<= 6 字母）按字母逐个展开
        if token.count <= 6 && token == upper {
            var kana = ""
            for ch in upper {
                if let letterKana = JapaneseMoraPhonologyLexicon.latinAlphabetKana[ch] {
                    kana += convertKatakanaStringToHiragana(letterKana)
                } else if ch.isNumber {
                    kana += singleDigitKana(ch)
                }
            }
            if !kana.isEmpty { return kana }
        }
        // 常规英语词汇粗略转写为日语拍（按元音簇与辅音结尾近似估算）
        return romajiToHiragana(token.lowercased())
    }

    /// 借助系统 CoreFoundation 日语分词器将未知汉字词转为拉丁注音再折算为平假名摩尔。
    func transcribeKanjiSpanWithTokenizer(_ span: String) -> String {
        let cfStr = span as CFString
        let range = CFRangeMake(0, CFStringGetLength(cfStr))
        let locale = Locale(identifier: "ja_JP") as CFLocale
        guard let tokenizer = CFStringTokenizerCreate(
            kCFAllocatorDefault,
            cfStr,
            range,
            kCFStringTokenizerUnitWord,
            locale
        ) else {
            return fallbackKanaForUnknownKanji(span)
        }

        var assembled = ""
        var tokenType = CFStringTokenizerAdvanceToNextToken(tokenizer)
        while tokenType != [] {
            let tokenRange = CFStringTokenizerGetCurrentTokenRange(tokenizer)
            if let attrRef = CFStringTokenizerCopyCurrentTokenAttribute(tokenizer, kCFStringTokenizerAttributeLatinTranscription),
               let latin = attrRef as? String,
               !latin.isEmpty {
                assembled += romajiToHiragana(latin)
            } else if let sub = CFStringCreateWithSubstring(kCFAllocatorDefault, cfStr, tokenRange) as String? {
                assembled += fallbackKanaForUnknownKanji(sub)
            }
            tokenType = CFStringTokenizerAdvanceToNextToken(tokenizer)
        }

        return assembled.isEmpty ? fallbackKanaForUnknownKanji(span) : assembled
    }

    func fallbackKanaForUnknownKanji(_ span: String) -> String {
        // 日语汉字平均音读约为 2 摩尔（例：学=がく、法=ほう、権=けん）
        let kanjiCount = span.filter { isKanjiOrSymbol($0) }.count
        return String(repeating: "かか", count: max(1, kanjiCount))
    }

    /// 确定性罗马字（CFStringTokenizer Hepburn/Kunrei 输出）转平假名，精确还原 っ/ん/長音/拗音。
    func romajiToHiragana(_ romaji: String) -> String {
        let cleaned = romaji
            .lowercased()
            .replacingOccurrences(of: "ā", with: "aa")
            .replacingOccurrences(of: "ī", with: "ii")
            .replacingOccurrences(of: "ū", with: "uu")
            .replacingOccurrences(of: "ē", with: "ee")
            .replacingOccurrences(of: "ō", with: "oo")
            .replacingOccurrences(of: "â", with: "aa")
            .replacingOccurrences(of: "î", with: "ii")
            .replacingOccurrences(of: "û", with: "uu")
            .replacingOccurrences(of: "ê", with: "ee")
            .replacingOccurrences(of: "ô", with: "oo")

        let mapping: [(String, String)] = [
            ("kya", "きゃ"), ("kyu", "きゅ"), ("kyo", "きょ"),
            ("sha", "しゃ"), ("shu", "しゅ"), ("sho", "しょ"),
            ("sya", "しゃ"), ("syu", "しゅ"), ("syo", "しょ"),
            ("cha", "ちゃ"), ("chu", "ちゅ"), ("cho", "ちょ"),
            ("tya", "ちゃ"), ("tyu", "ちゅ"), ("tyo", "ちょ"),
            ("nya", "にゃ"), ("nyu", "にゅ"), ("nyo", "にょ"),
            ("hya", "ひゃ"), ("hyu", "ひゅ"), ("hyo", "ひょ"),
            ("mya", "みゃ"), ("myu", "みゅ"), ("myo", "みょ"),
            ("rya", "りゃ"), ("ryu", "りゅ"), ("ryo", "りょ"),
            ("gya", "ぎゃ"), ("gyu", "ぎゅ"), ("gyo", "ぎょ"),
            ("ja", "じゃ"), ("ju", "じゅ"), ("jo", "じょ"),
            ("jya", "じゃ"), ("jyu", "じゅ"), ("jyo", "じょ"),
            ("zya", "じゃ"), ("zyu", "じゅ"), ("zyo", "じょ"),
            ("bya", "びゃ"), ("byu", "びゅ"), ("byo", "びょ"),
            ("pya", "ぴゃ"), ("pyu", "ぴゅ"), ("pyo", "ぴょ"),
            ("tsu", "つ"), ("chi", "ち"), ("shi", "し"), ("fu", "ふ"),
            ("fa", "ふぁ"), ("fi", "ふぃ"), ("fe", "ふぇ"), ("fo", "ふぉ"),
            ("ti", "てぃ"), ("di", "でぃ"), ("wi", "うぃ"), ("we", "うぇ"),
            ("ka", "か"), ("ki", "き"), ("ku", "く"), ("ke", "け"), ("ko", "こ"),
            ("sa", "さ"), ("si", "し"), ("su", "す"), ("se", "せ"), ("so", "そ"),
            ("ta", "た"), ("tu", "つ"), ("te", "て"), ("to", "と"),
            ("na", "な"), ("ni", "に"), ("nu", "ぬ"), ("ne", "ね"), ("no", "の"),
            ("ha", "は"), ("hi", "ひ"), ("hu", "ふ"), ("he", "へ"), ("ho", "ほ"),
            ("ma", "ま"), ("mi", "み"), ("mu", "む"), ("me", "め"), ("mo", "も"),
            ("ya", "や"), ("yu", "ゆ"), ("yo", "よ"),
            ("ra", "ら"), ("ri", "り"), ("ru", "る"), ("re", "れ"), ("ro", "ろ"),
            ("wa", "わ"), ("wo", "を"),
            ("ga", "が"), ("gi", "ぎ"), ("gu", "ぐ"), ("ge", "げ"), ("go", "ご"),
            ("za", "ざ"), ("zi", "じ"), ("ji", "じ"), ("zu", "ず"), ("ze", "ぜ"), ("zo", "ぞ"),
            ("da", "だ"), ("du", "づ"), ("de", "で"), ("do", "ど"),
            ("ba", "ば"), ("bi", "び"), ("bu", "ぶ"), ("be", "べ"), ("bo", "ぼ"),
            ("pa", "ぱ"), ("pi", "ぴ"), ("pu", "ぷ"), ("pe", "ぺ"), ("po", "ぽ"),
            ("a", "あ"), ("i", "い"), ("u", "う"), ("e", "え"), ("o", "お")
        ]

        var result = ""
        var idx = cleaned.startIndex
        while idx < cleaned.endIndex {
            let ch = cleaned[idx]
            if ch == "'" || ch == "-" || ch == " " {
                idx = cleaned.index(after: idx)
                continue
            }

            // 促音检测：连续相同非 n 辅音（如 kk -> っk、tt -> っt、tch -> っch）
            let nextIdx = cleaned.index(after: idx)
            if nextIdx < cleaned.endIndex {
                let nextCh = cleaned[nextIdx]
                if isConsonant(ch) && ch != "n" && (ch == nextCh || (ch == "t" && cleaned[nextIdx...].hasPrefix("ch"))) {
                    result.append("っ")
                    idx = nextIdx
                    continue
                }
            }

            // 拨音 `n` 检测（后接辅音、词尾或 `n'`）
            if ch == "n" {
                if nextIdx == cleaned.endIndex {
                    result.append("ん")
                    idx = nextIdx
                    continue
                }
                let nextCh = cleaned[nextIdx]
                if nextCh == "'" {
                    result.append("ん")
                    idx = cleaned.index(after: nextIdx)
                    continue
                }
                if !isVowel(nextCh) && nextCh != "y" {
                    result.append("ん")
                    idx = nextIdx
                    continue
                }
            }

            var matched = false
            let sub = cleaned[idx...]
            for (lat, kana) in mapping {
                if sub.hasPrefix(lat) {
                    result.append(kana)
                    idx = cleaned.index(idx, offsetBy: lat.count)
                    matched = true
                    break
                }
            }
            if !matched {
                if isConsonant(ch) {
                    result.append("う")
                }
                idx = nextIdx
            }
        }
        return result
    }

    /// 严格按日语拍规则将规范假名串切分为摩尔数组。
    func splitKanaIntoMorae(_ kana: String) -> [String] {
        var units: [String] = []
        for ch in kana {
            guard isKanaOrProlongation(ch) else { continue }
            if JapaneseMoraPhonologyLexicon.combiningSmallKana.contains(ch), !units.isEmpty {
                // 小假名与前一假名共同构成一个拗音/外来音拍（不单独增加摩尔数）
                units[units.count - 1].append(ch)
            } else {
                units.append(String(ch))
            }
        }
        return units
    }

    func validateFillerBoundary(
        in text: String,
        range: Range<String.Index>,
        variant: String,
        requiresBoundary: Bool
    ) -> Bool {
        let beforeChar: Character? = range.lowerBound > text.startIndex
            ? text[text.index(before: range.lowerBound)]
            : nil
        let afterChar: Character? = range.upperBound < text.endIndex
            ? text[range.upperBound]
            : nil

        // 前边界：不得粘在别的词汇末尾（如 `まあの` 中的 `まあ`？不过允许句首或标点/空白/句末助词后）
        let beforeOK: Bool
        if let b = beforeChar {
            beforeOK = isPauseOrBoundaryPunctuation(b) || b.isWhitespace
        } else {
            beforeOK = true
        }

        if !requiresBoundary {
            return beforeOK || variant.contains("ー") || variant.contains("っ")
        }

        // 短指示词（`あの`、`その`、`まあ`、`なんか`）需后接停顿标点/空白或相同词反复，才认定为犹豫口癖
        let afterOK: Bool
        if let a = afterChar {
            afterOK = isPauseOrBoundaryPunctuation(a) || a.isWhitespace
        } else {
            afterOK = true
        }
        return beforeOK && afterOK
    }

    func detectSpokenCausalConnectors(in transcript: String) -> [String] {
        let connectors = [
            "なぜなら", "だから", "そのため", "つまり", "したがって",
            "というのも", "結果として", "たとえば", "一方で", "ただし",
            "ところが", "しかし", "要するに"
        ]
        return connectors.filter { transcript.contains($0) }
    }

    func detectSpokenJargonTerms(in transcript: String, discipline: StudyDiscipline?) -> [String] {
        // 识别在口述中直接说出但未做通俗改写的硬核汉字复合词或缩写
        let genericHighJargon = [
            "公開鍵暗号", "計算量的困難性", "素因数分解", "中間者攻撃", "排他制御",
            "直列化可能性", "結果整合性", "債務不履行", "背信的悪意者", "復帰的物権変動",
            "契約不適合責任", "公定力", "発生主義", "減価償却費", "割引現在価値",
            "有効循環血液量", "組織低灌流", "代謝性アシドーシス", "中心極限定理",
            "基準率錯誤", "非弾性衝突", "荘園公領制", "墾田永年私財法", "兵農分離"
        ]
        var hits: [String] = []
        for term in genericHighJargon where transcript.contains(term) {
            // 若在口述紧邻上下文内伴随 `というのは` / `つまり` / `たとえば` 则视为已作平易翻译而不计为生硬黑话
            if !hasSpokenParaphraseAround(term: term, in: transcript) {
                hits.append(term)
            }
        }
        if let discipline, discipline == .appliedIT {
            for acronym in ["TCP", "TLS", "PKI", "TLB", "ACID", "CAP"] where transcript.contains(acronym) {
                if !hasSpokenParaphraseAround(term: acronym, in: transcript) && !hits.contains(acronym) {
                    hits.append(acronym)
                }
            }
        }
        return hits
    }

    func hasSpokenParaphraseAround(term: String, in transcript: String) -> Bool {
        guard let range = transcript.range(of: term) else { return false }
        let lookaheadEnd = transcript.index(range.upperBound, offsetBy: 24, limitedBy: transcript.endIndex) ?? transcript.endIndex
        let lookahead = String(transcript[range.upperBound..<lookaheadEnd])
        let cues = ["とは", "というのは", "つまり", "いわば", "のこと", "みたいに", "のよう"]
        return cues.contains { lookahead.contains($0) }
    }

    func buildJapaneseCoachingSummary(
        moraCount: Int,
        moraePerMinute: Double,
        rateBand: SpeechRateBand,
        fillers: [DetectedFillerOccurrence],
        causalConnectors: [String],
        jargonTerms: [String]
    ) -> String {
        guard moraCount > 0 else {
            return "音声または書き起こしテキストがまだ十分に記録されていません。60秒の講義を始めてみましょう。"
        }
        var parts: [String] = [
            "発話量は \(moraCount) モーラ（\(Int(moraePerMinute.rounded())) モーラ/分・\(rateBand.japaneseTitle)）です。",
            rateBand.coachingFeedback
        ]
        if fillers.isEmpty {
            parts.append("口癖（フィラー）は検出されず、非常にすっきりとした話しぶりです。")
        } else {
            let topFiller = fillers.first?.canonicalForm ?? "えーと"
            parts.append("「\(topFiller)」などの口癖が \(fillers.count) 回入りました。言い淀み箇所は一呼吸置く意識でさらに洗練されます。")
        }
        if !causalConnectors.isEmpty {
            parts.append("因果・転換のつなぎ言葉（\(causalConnectors.prefix(3).joined(separator: "・"))）が効果的に機能しています。")
        } else {
            parts.append("「なぜなら」「つまり」「ただし」を声に出して添えると因果の流れが一段と明快になります。")
        }
        if !jargonTerms.isEmpty {
            parts.append("未翻訳の専門語（\(jargonTerms.prefix(3).joined(separator: "・"))）が含まれています。日常の例えを添えて言い換えてみましょう。")
        }
        return parts.joined(separator: " ")
    }

    /// 仅将全角英数字（`０〜９`、`Ａ〜Ｚ`、`ａ〜ｚ`）及半角片假名归一化，保留全部全角假名与长音符。
    func normalizeAlphanumericWidth(_ text: String) -> String {
        var source = text
        if source.unicodeScalars.contains(where: { (0xFF65...0xFF9F).contains($0.value) }) {
            let mutable = NSMutableString(string: source)
            CFStringTransform(mutable, nil, kCFStringTransformFullwidthHalfwidth, true)
            source = mutable as String
        }
        var result = ""
        result.reserveCapacity(source.count)
        for ch in source {
            if ch.unicodeScalars.count == 1, let v = ch.unicodeScalars.first?.value {
                if ((0xFF10...0xFF19).contains(v) || (0xFF21...0xFF3A).contains(v) || (0xFF41...0xFF5A).contains(v)),
                   let ascii = UnicodeScalar(v - 0xFEE0) {
                    result.append(Character(ascii))
                    continue
                }
                if v == 0x3000 {
                    result.append(" ")
                    continue
                }
            }
            result.append(ch)
        }
        return result
    }

    func scanWhile(in text: String, from start: String.Index, predicate: (Character) -> Bool) -> String.Index {
        var idx = start
        while idx < text.endIndex && predicate(text[idx]) {
            idx = text.index(after: idx)
        }
        return idx
    }

    func isKanaOrProlongation(_ ch: Character) -> Bool {
        guard let v = ch.unicodeScalars.first?.value else { return false }
        return (0x3040...0x309F).contains(v) || (0x30A0...0x30FF).contains(v)
    }

    func convertKatakanaToHiragana(_ ch: Character) -> Character {
        guard let scalar = ch.unicodeScalars.first else { return ch }
        let v = scalar.value
        if (0x30A1...0x30F6).contains(v), let hira = UnicodeScalar(v - 0x60) {
            return Character(hira)
        }
        return ch
    }

    func convertKatakanaStringToHiragana(_ s: String) -> String {
        String(s.map { convertKatakanaToHiragana($0) })
    }

    func isKanjiOrSymbol(_ ch: Character) -> Bool {
        DocumentFormattingSupport.isKanjiOrJapaneseIterationMark(ch)
    }

    func isIgnorablePunctuationOrSpace(_ ch: Character) -> Bool {
        ch.isWhitespace || ch.isNewline || isPauseOrBoundaryPunctuation(ch)
    }

    func isPauseOrBoundaryPunctuation(_ ch: Character) -> Bool {
        switch ch {
        case "、", "。", "，", "．", "！", "？", "・", "「", "」", "『", "』",
             "（", "）", "(", ")", "[", "]", "【", "】", "…", "‥", "—",
             ",", ".", "!", "?", ":", ";", "：", "；", "\"", "'", "〜":
            return true
        default:
            return false
        }
    }

    func isVowel(_ ch: Character) -> Bool {
        ch == "a" || ch == "i" || ch == "u" || ch == "e" || ch == "o"
    }

    func isConsonant(_ ch: Character) -> Bool {
        ch.isASCII && ch.isLetter && !isVowel(ch)
    }
}
