import Foundation

/// 【职责说明】：离线日语文本语言学分析核心实现，统一整合脚本密度、NLTagger 分词、因果边界扫描与六大学科词典对比，严格实现 `IJapaneseTextAnalyzer` 协议。
/// 【设计模式】：外观模式 (Facade) + 策略注入 (Strategy Composition)。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)与 Swift 6 并发安全规范（全部依赖均为不可变 `Sendable`）。
public final class JapaneseTextAnalyzer: IJapaneseTextAnalyzer {

    private let tokenizer: JapaneseTokenizerEngine
    private let scanner: CausalAndBoundaryScanner
    private let registry: DisciplineLexiconRegistry

    /// 使用默认或自定义的底层分析子引擎构建日语分析器。
    ///
    /// 【业务意图】：支持依赖注入以便在单测或定制场景下替换词典注册表与扫描规则。
    /// 【边界条件】：默认参数全部为无状态/只读 `Sendable` 实例，可安全跨并发边界共享。
    /// 【副作用说明】：无副作用。
    public init(
        tokenizer: JapaneseTokenizerEngine? = nil,
        scanner: CausalAndBoundaryScanner = CausalAndBoundaryScanner(),
        registry: DisciplineLexiconRegistry = .shared
    ) {
        self.tokenizer = tokenizer ?? JapaneseTokenizerEngine(registry: registry)
        self.scanner = scanner
        self.registry = registry
    }

    // MARK: - IJapaneseTextAnalyzer 实现

    /// 分析指定日语文本在目标听众下的语言学可读性定量指标。
    ///
    /// 【业务意图】：计算汉字密度、平均句长、复合汉语/片假名术语量、因果/比喻/边界标志覆盖度，以及 0~100 维度的平易日语总分。
    /// 【边界条件】：
    /// 1. 空字符串或纯空白/纯标点文本返回全零健康默认 `ReadabilityMetrics`，绝不出现除零异常；
    /// 2. 极短文本（< 25 内容字符）自动施加成熟度阻尼，防止片言只语虚高得分；
    /// 3. 剥离 Markdown 格式符与 Ruby 注音，避免排版记号扭曲指标。
    /// 【副作用说明】：纯函数无副作用。
    public func analyzeReadability(text: String, audience: AudienceLevel) -> ReadabilityMetrics {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return ReadabilityMetrics()
        }

        let rubyStripped = JapaneseScriptClassifier.stripRubyAnnotations(from: text).plainText
        let cleanText = JapaneseScriptClassifier.stripMarkdownDecorations(from: rubyStripped)
        let histogram = JapaneseScriptClassifier.analyzeHistogram(in: cleanText, stripMarkdownAndRuby: false)

        guard histogram.contentCharacters > 0 else {
            return ReadabilityMetrics()
        }

        let sentences = JapaneseScriptClassifier.segmentSentences(in: cleanText)
        let sentenceCount = max(1, sentences.count)
        let totalSentenceContentChars = sentences.reduce(0) { $0 + $1.contentCharacterCount }
        let avgSentenceLen = Double(max(histogram.contentCharacters, totalSentenceContentChars)) / Double(sentenceCount)

        let tokenReport = tokenizer.tokenize(cleanText, discipline: nil)
        let scanResult = scanner.scan(text: cleanText)

        let katakanaTermCount = tokenReport.specialistKatakanaTokens.count
        let compoundKangoCount = tokenReport.compoundKangoTokens.count
        let causalCount = scanResult.causalConnectorCount + scanResult.mechanismBridgeCount
        let analogyCount = scanResult.analogyMarkerCount
        let boundaryCount = scanResult.boundaryMarkerCount

        let plainScore = computePlainJapaneseScore(
            histogram: histogram,
            averageSentenceLength: avgSentenceLen,
            tokenReport: tokenReport,
            scanResult: scanResult,
            audience: audience
        )

        return ReadabilityMetrics(
            totalCharacters: histogram.contentCharacters,
            sentenceCount: sentences.count,
            averageSentenceLength: avgSentenceLen,
            kanjiRatio: histogram.kanjiRatio,
            katakanaTermCount: katakanaTermCount,
            compoundKangoCount: compoundKangoCount,
            causalConnectorCount: causalCount,
            analogyMarkerCount: analogyCount,
            boundaryMarkerCount: boundaryCount,
            plainJapaneseScore: plainScore
        )
    }

    /// 检测文本中尚未转换为通俗日语的専門用語与复合汉语并给出平易替换建议。
    ///
    /// 【业务意图】：将学科词典精确匹配与未登录复合汉词/片假名/缩写词法启发式合并，过滤掉已在近旁用平易日语解释过的术语，并严格保证 UTF-16 字符范围不越界。
    /// 【边界条件】：
    /// 1. 文本为空或不含专业术语时返回空数组；
    /// 2. 所有输出的 `occurrenceRangeStart` 和 `occurrenceRangeLength` 严格满足 `0 <= start && start + length <= text.utf16.count`；
    /// 3. 重叠区间优先保留学科词典命中的更长更精确词条。
    /// 【副作用说明】：纯函数无副作用。
    public func detectJargonTerms(in text: String, discipline: StudyDiscipline) -> [JargonRewriteSuggestion] {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return []
        }

        let totalUTF16 = text.utf16.count
        guard totalUTF16 > 0 else { return [] }

        let (normalized, normToOrigUTF16) = JapaneseScriptClassifier.normalizeTextWithUTF16Map(text)
        let canUseDirectNormalizedOffsets = (normalized.utf16.count == totalUTF16)

        // 1. 学科词典精确+别名最长一致匹配
        let lexiconMatches = registry.scanMatches(in: normalized, discipline: discipline)
        // 2. 分词器复合词/片假名/缩写提取
        let tokenReport = tokenizer.tokenize(normalized, discipline: discipline)

        var occupied = Array(repeating: false, count: totalUTF16)
        var searchCursorBySurface: [String: Int] = [:]
        var suggestions: [JargonRewriteSuggestion] = []

        func isRangeFree(start: Int, length: Int) -> Bool {
            guard start >= 0, length > 0, start + length <= totalUTF16 else { return false }
            for i in start..<(start + length) where occupied[i] {
                return false
            }
            return true
        }

        func resolveOriginalRange(utf16Start: Int, utf16Length: Int, matchedSurface: String) -> (start: Int, length: Int)? {
            if canUseDirectNormalizedOffsets {
                guard utf16Start >= 0, utf16Length > 0, utf16Start + utf16Length <= totalUTF16 else {
                    return nil
                }
                return (utf16Start, utf16Length)
            }

            let surfaceKey = matchedSurface.lowercased()

            // 半角片假名（含浊音ﾃﾞ等）归一化后 UTF-16 长度改变时，优先通过单调映射表精准还原第 N 次出现区间
            if utf16Start >= 0, utf16Length > 0, utf16Start + utf16Length < normToOrigUTF16.count {
                let origStart = normToOrigUTF16[utf16Start]
                let origEnd = normToOrigUTF16[utf16Start + utf16Length]
                let origLen = origEnd - origStart
                if origLen > 0, origStart >= 0, origEnd <= totalUTF16 {
                    searchCursorBySurface[surfaceKey] = max(searchCursorBySurface[surfaceKey] ?? 0, origEnd)
                    return (origStart, origLen)
                }
            }

            // 兜底检索：使用大小写与全半角不敏感选项并维护递增起点，避免同一术语第 2 次及之后出现时从偏移 0 重复命中而静默丢弃
            let nsOriginal = text as NSString
            var cursor = min(totalUTF16, max(0, searchCursorBySurface[surfaceKey] ?? 0))
            while cursor < totalUTF16 {
                let searchRange = NSRange(location: cursor, length: totalUTF16 - cursor)
                let found = nsOriginal.range(of: matchedSurface, options: [.caseInsensitive, .widthInsensitive], range: searchRange)
                guard found.location != NSNotFound, found.length > 0, found.location + found.length <= totalUTF16 else {
                    break
                }
                cursor = found.location + found.length
                searchCursorBySurface[surfaceKey] = cursor
                if isRangeFree(start: found.location, length: found.length) {
                    return (found.location, found.length)
                }
            }
            return nil
        }

        func claimRange(start: Int, length: Int) {
            guard start >= 0, length > 0, start + length <= totalUTF16 else { return }
            for i in start..<(start + length) {
                occupied[i] = true
            }
        }

        func stringRange(forUTF16Start start: Int, length: Int, in target: String) -> Range<String.Index>? {
            let utf16 = target.utf16
            guard start >= 0, length > 0, start + length <= utf16.count else { return nil }
            let lowerUTF16 = utf16.index(utf16.startIndex, offsetBy: start)
            let upperUTF16 = utf16.index(lowerUTF16, offsetBy: length)
            guard let lower = String.Index(lowerUTF16, within: target),
                  let upper = String.Index(upperUTF16, within: target) else {
                return nil
            }
            return lower..<upper
        }

        // Pass 1: 学科専門辞書マッチを優先登録（ただし直近文脈で平易に自己釈義済みの語は除外）
        for match in lexiconMatches {
            if let strRange = stringRange(forUTF16Start: match.utf16Start, length: match.utf16Length, in: normalized),
               tokenizer.isRangeAlreadyGlossed(strRange, in: normalized) {
                // 自己釈義済みであっても領域は占有扱いにして Pass 2 の重複検出を防ぐ
                if let resolved = resolveOriginalRange(
                    utf16Start: match.utf16Start,
                    utf16Length: match.utf16Length,
                    matchedSurface: match.matchedSurface
                ) {
                    claimRange(start: resolved.start, length: resolved.length)
                }
                continue
            }

            guard let resolved = resolveOriginalRange(
                utf16Start: match.utf16Start,
                utf16Length: match.utf16Length,
                matchedSurface: match.matchedSurface
            ), isRangeFree(start: resolved.start, length: resolved.length) else {
                continue
            }

            claimRange(start: resolved.start, length: resolved.length)
            let resolvedReading = match.isExactTermMatch ? match.entry.readingKana : ""
            suggestions.append(
                JargonRewriteSuggestion(
                    term: match.matchedSurface,
                    readingKana: resolvedReading,
                    plainReplacements: match.entry.plainReplacements,
                    everydayAnalogyHint: match.entry.everydayAnalogyHint,
                    occurrenceRangeStart: resolved.start,
                    occurrenceRangeLength: resolved.length
                )
            )
        }

        // Pass 2: 辞書外だが形態素上未釈義の複合漢語・片仮名専門語・英字略語を補完
        for token in tokenReport.unglossedTechnicalTokens {
            // 既に他学科辞書に完全一致する場合はそのメタデータを優先流用可能
            guard let resolved = resolveOriginalRange(
                utf16Start: token.utf16Start,
                utf16Length: token.utf16Length,
                matchedSurface: token.surface
            ), isRangeFree(start: resolved.start, length: resolved.length) else {
                continue
            }

            // 1〜2文字かつ日常平易漢字のみの語は過剰警告を避ける
            if token.domainTag == .compoundKango && token.surface.count < 3 {
                continue
            }

            if let synthesized = makeSuggestionForOutOfDictToken(
                token: token,
                discipline: discipline,
                utf16Start: resolved.start,
                utf16Length: resolved.length
            ) {
                claimRange(start: resolved.start, length: resolved.length)
                suggestions.append(synthesized)
            }
        }

        return suggestions.sorted { lhs, rhs in
            if lhs.occurrenceRangeStart != rhs.occurrenceRangeStart {
                return lhs.occurrenceRangeStart < rhs.occurrenceRangeStart
            }
            return lhs.occurrenceRangeLength > rhs.occurrenceRangeLength
        }
    }

    /// 计算两个修订版本之间的核心术语减少量、新增逻辑连接词与平易化演进摘要。
    ///
    /// 【业务意图】：定量呈现“初稿 → 推敲稿”在去黑话（用語逃げ解消）与增加因果/比喻/边界连接方面的改进幅值。
    /// 【边界条件】：任意一方为空字符串时安全运算（旧稿为空则 resolvedTerms 为空；新稿为空则全部旧术语视作未完成或清晰度下降）。
    /// 【副作用说明】：纯函数无副作用。
    public func compareRevisions(
        older: String,
        newer: String,
        discipline: StudyDiscipline
    ) -> RevisionComparisonResult {
        let olderTrimmed = older.trimmingCharacters(in: .whitespacesAndNewlines)
        let newerTrimmed = newer.trimmingCharacters(in: .whitespacesAndNewlines)

        let olderJargons = olderTrimmed.isEmpty ? [] : detectJargonTerms(in: older, discipline: discipline)
        let newerJargons = newerTrimmed.isEmpty ? [] : detectJargonTerms(in: newer, discipline: discipline)

        let olderMetrics = analyzeReadability(text: older, audience: .highSchoolPeer)
        let newerMetrics = analyzeReadability(text: newer, audience: .highSchoolPeer)

        let olderScan = scanner.scan(text: older)
        let newerScan = scanner.scan(text: newer)

        // 旧版の専門語を初出順に重複除去し、新版から消滅（または自己釈義によって解消）された語を抽出
        let newerTermSet = Set(newerJargons.map { canonicalTermKey($0.term) })
        var seenOlderKeys: Set<String> = []
        var resolvedTerms: [String] = []

        if !newerTrimmed.isEmpty {
            for suggestion in olderJargons {
                let key = canonicalTermKey(suggestion.term)
                if !seenOlderKeys.contains(key) {
                    seenOlderKeys.insert(key)
                    if !newerTermSet.contains(key) {
                        resolvedTerms.append(suggestion.term)
                    }
                }
            }
        }

        // 新版で新しく導入された因果・メカニズム・境界・比喩接続詞の差分集合を抽出
        let olderConnectorSet = Set(olderScan.distinctConnectorsUsed)
        let introducedConnectors = newerScan.distinctConnectorsUsed.filter { !olderConnectorSet.contains($0) }

        let clarityDelta = newerMetrics.plainJapaneseScore - olderMetrics.plainJapaneseScore

        return RevisionComparisonResult(
            olderJargonCount: olderJargons.count,
            newerJargonCount: newerJargons.count,
            resolvedTerms: resolvedTerms,
            introducedConnectors: introducedConnectors,
            clarityDelta: clarityDelta
        )
    }

    // MARK: - 補助演算ロジック

    private func computePlainJapaneseScore(
        histogram: ScriptHistogram,
        averageSentenceLength: Double,
        tokenReport: TokenizationReport,
        scanResult: CausalAndBoundaryScanResult,
        audience: AudienceLevel
    ) -> Double {
        var score = 78.0

        // 1. 漢字密度と対象読者の推奨上限比較
        let maxKanji = audience.maxRecommendedKanjiRatio
        if histogram.kanjiRatio <= maxKanji {
            // 適度な平仮名交じりボーナス（ただしひらがな95%以上で極端に幼稚になりすぎない最適帯を優遇）
            let headroom = maxKanji - histogram.kanjiRatio
            score += min(8.0, headroom * 32.0)
        } else {
            let excess = histogram.kanjiRatio - maxKanji
            score -= min(38.0, excess * 145.0)
        }

        // 小学生・高校生向けでは教育漢字外漢字が多すぎると追加減点
        if audience == .elementaryChild {
            score -= min(14.0, histogram.advancedKanjiShare * 28.0)
        } else if audience == .highSchoolPeer {
            score -= min(8.0, histogram.advancedKanjiShare * 14.0)
        }

        // 2. 平均文長チェック（長大で主述がねじれやすい悪文を減点）
        let maxSentLen = Double(audience.maxRecommendedSentenceLength)
        if averageSentenceLength > maxSentLen {
            let lenExcess = averageSentenceLength - maxSentLen
            score -= min(18.0, lenExcess * 0.55)
        } else if averageSentenceLength >= 16.0 {
            score += 3.0
        }

        // 3. 未釈義の専門用語密度チェック
        let unglossedCount = tokenReport.unglossedTechnicalTokens.count
        let jargonUnitPenalty: Double
        switch audience {
        case .elementaryChild: jargonUnitPenalty = 7.2
        case .highSchoolPeer: jargonUnitPenalty = 5.4
        case .domainNovice: jargonUnitPenalty = 4.5
        case .interviewPanel: jargonUnitPenalty = 3.2
        }
        score -= min(34.0, Double(unglossedCount) * jargonUnitPenalty)

        // 4. 因果・比喩・境界による論理的噛み砕きボーナス
        let causalTotal = scanResult.causalConnectorCount + scanResult.mechanismBridgeCount
        score += min(10.0, Double(causalTotal) * 3.0)
        score += min(8.0, Double(scanResult.analogyMarkerCount) * 4.5)
        score += min(5.0, Double(scanResult.boundaryMarkerCount) * 2.5)

        // 5. 極端な短文での過大評価防止ダンピング
        if histogram.contentCharacters < 25 {
            let scale = 0.45 + 0.55 * (Double(histogram.contentCharacters) / 25.0)
            score *= scale
        }

        return min(100.0, max(0.0, (score * 10.0).rounded() / 10.0))
    }

    private func makeSuggestionForOutOfDictToken(
        token: JapaneseToken,
        discipline: StudyDiscipline,
        utf16Start: Int,
        utf16Length: Int
    ) -> JargonRewriteSuggestion? {
        // 他学科の専門辞書に登録済みならその正確な読み・平易置換を拝借できる
        for other in StudyDiscipline.allCases where other != discipline {
            if let hit = registry.lookup(termOrAlias: token.surface, discipline: other) {
                let exactCrossReading = hit.term.compare(token.surface, options: [.caseInsensitive, .widthInsensitive]) == .orderedSame
                    ? hit.readingKana
                    : ""
                return JargonRewriteSuggestion(
                    term: token.surface,
                    readingKana: exactCrossReading,
                    plainReplacements: hit.plainReplacements,
                    everydayAnalogyHint: hit.everydayAnalogyHint,
                    occurrenceRangeStart: utf16Start,
                    occurrenceRangeLength: utf16Length
                )
            }
        }

        if token.domainTag == .technicalAcronym {
            return JargonRewriteSuggestion(
                term: token.surface,
                readingKana: "",
                plainReplacements: [
                    "「\(token.surface)」が何の頭文字で何をする仕組みかの日本語説明",
                    "略語を使わない日常的な働き表現"
                ],
                everydayAnalogyHint: "アルファベット略語「\(token.surface)」をそのまま使わず、知らない人に1文で「何をしてくれる仕組みか」を説明してみましょう。",
                occurrenceRangeStart: utf16Start,
                occurrenceRangeLength: utf16Length
            )
        }

        if token.domainTag == .katakanaSpecialist {
            return JargonRewriteSuggestion(
                term: token.surface,
                readingKana: "",
                plainReplacements: [
                    "和語や動詞（「〜すること」「〜の仕組み」）への置き換え",
                    "身近な物の動きに例えた言い換え"
                ],
                everydayAnalogyHint: "カタカナ専門語「\(token.surface)」は聞いた人の頭の中で映像が浮かびにくいため、「どう動くか・何を防ぐか」の動作に変えてみましょう。",
                occurrenceRangeStart: utf16Start,
                occurrenceRangeLength: utf16Length
            )
        }

        return registry.synthesizeFallbackSuggestion(
            for: token.surface,
            discipline: discipline,
            utf16Start: utf16Start,
            utf16Length: utf16Length
        )
    }

    private func canonicalTermKey(_ term: String) -> String {
        JapaneseScriptClassifier.normalizeTextForAnalysis(term)
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
    }
}
