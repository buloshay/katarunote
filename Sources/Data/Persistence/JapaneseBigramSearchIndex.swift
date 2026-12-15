import Foundation

/// 【职责说明】：检索匹配命中的具体字段来源标签（全量地道日语显示）。
/// 【设计模式】：值对象枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum SearchMatchField: String, Sendable, CaseIterable, Hashable {
    case title
    case rubyReading
    case tag
    case coreThesis
    case excerpt
    case draft
    case counterexample
    case analogy

    /// 用于搜索结果卡片展示的日语字段角标。
    public var japaneseLabel: String {
        switch self {
        case .title: return "概念名"
        case .rubyReading: return "読み・ふりがな"
        case .tag: return "タグ"
        case .coreThesis: return "核心命題"
        case .excerpt: return "原典抜粋"
        case .draft: return "ファインマン草稿"
        case .counterexample: return "限界・反例"
        case .analogy: return "比喩カード"
        }
    }

    /// 不同字段在相关性打分时的基础权重。
    public var fieldWeight: Double {
        switch self {
        case .title: return 4.8
        case .rubyReading: return 3.9
        case .tag: return 3.4
        case .coreThesis: return 2.9
        case .excerpt: return 2.2
        case .draft: return 1.8
        case .counterexample: return 1.7
        case .analogy: return 1.5
        }
    }
}

/// 【职责说明】：用于 UI 高亮渲染的文本切片单元。
/// 【设计模式】：不可变视图模型值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SearchSnippetSegment: Identifiable, Sendable, Hashable {
    public let id: Int
    public let text: String
    public let isHighlighted: Bool

    /// 初始化搜索高亮片段切片。
    ///
    /// 【业务意图】：供 UI 行内区分正常正文与朱印着色的搜索命中子串。
    /// 【边界条件】：下标 `id` 用于稳定 `ForEach` 渲染身份。
    /// 【副作用说明】：纯值构造，无副作用。
    public init(id: Int, text: String, isHighlighted: Bool) {
        self.id = id
        self.text = text
        self.isHighlighted = isHighlighted
    }
}

/// 【职责说明】：单个概念在全文检索中的命中结果、相关性分值与上下文高亮摘要。
/// 【设计模式】：检索读模型 (Search Read Model)。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)。
public struct SearchMatchResult: Identifiable, Sendable, Hashable {
    public var id: UUID { conceptId }
    public let conceptId: UUID
    public let relevanceScore: Double
    public let matchedField: SearchMatchField
    public let snippetSegments: [SearchSnippetSegment]
    public let matchedTokens: [String]

    /// 初始化单条概念全文检索命中结果。
    ///
    /// 【业务意图】：携带 BM25 相关性总分、最匹配字段、高亮上下文切片与命中的分词集合。
    /// 【边界条件】：`relevanceScore` 为正实数；多字段同时命中时保留主权重最高字段。
    /// 【副作用说明】：纯值构造，无副作用。
    public init(
        conceptId: UUID,
        relevanceScore: Double,
        matchedField: SearchMatchField,
        snippetSegments: [SearchSnippetSegment],
        matchedTokens: [String]
    ) {
        self.conceptId = conceptId
        self.relevanceScore = relevanceScore
        self.matchedField = matchedField
        self.snippetSegments = snippetSegments
        self.matchedTokens = matchedTokens
    }
}

/// 【职责说明】：针对日语文本特征（无空格分词、平片假名混排、全半角混用、`漢字《ふりがな》` 注音格式）的文本规范化与 Bi-gram 分词器。
/// 【设计模式】：无状态策略解析工具 (Tokenizer Strategy)。
/// 【设计原则】：遵循单一职责原则(SRP)与代码复用原则(DRY)。
public enum JapaneseSearchTokenizer {
    /// 提取 `漢字《ふりがな》` 格式中的纯展示文本与纯假名读音。
    ///
    /// 【业务意图】：用户既可以搜汉字原词，也可以只打平假名读音命中概念。
    /// 【边界条件】：对未闭合的 `《` 安全原样保留，不发生越界崩溃。
    /// 【副作用说明】：纯函数无副作用。
    public static func splitRubyMarkup(_ input: String) -> (surfaceText: String, readingText: String) {
        guard input.contains("《") else {
            return (input.replacingOccurrences(of: "｜", with: ""), "")
        }

        var surface = ""
        var readings: [String] = []
        var index = input.startIndex

        while index < input.endIndex {
            let ch = input[index]
            if ch == "｜" || ch == "|" {
                index = input.index(after: index)
                continue
            }
            if ch == "《", let close = input[index...].firstIndex(of: "》") {
                let readingStart = input.index(after: index)
                let reading = String(input[readingStart..<close])
                if !reading.isEmpty {
                    readings.append(reading)
                }
                index = input.index(after: close)
                continue
            }
            surface.append(ch)
            index = input.index(after: index)
        }

        return (surface, readings.joined(separator: " "))
    }

    /// 对日语查询或索引源文本执行标点切分、全半角统一、大小写折叠与片假名向平假名折叠。
    ///
    /// 【业务意图】：先切分全/半角标点再做字符折叠，避免「『・、。在全半角转换后变为 ｢｣･､｡ 产生脏 Bi-gram，并确保單字如「き」被正确孤立切出。
    /// 【边界条件】：同步过滤 `0xFF61...0xFF65` 半角假名标点与 `CharacterSet.punctuationCharacters`，仅归并连续空格。
    /// 【副作用说明】：纯函数无副作用。
    public static func normalizeForSearch(_ text: String) -> String {
        guard !text.isEmpty else { return "" }

        // 第一步：在任何全半角变换之前，先把中日英标点与全角空格替换为安全空格分隔符，确保「き・けり」直接拆成独立子句。
        var preSeparated = String()
        preSeparated.reserveCapacity(text.count)
        for scalar in text.unicodeScalars {
            if CharacterSet.whitespacesAndNewlines.contains(scalar) || isIgnoredPunctuation(scalar) {
                preSeparated.append(" ")
            } else {
                preSeparated.unicodeScalars.append(scalar)
            }
        }

        // 第二步：将全角英数字/片假名规范化为半角后再全部折叠为平假名与小写 ASCII。
        let mutable = NSMutableString(string: preSeparated)
        CFStringTransform(mutable, nil, kCFStringTransformFullwidthHalfwidth, false)
        CFStringTransform(mutable, nil, kCFStringTransformHiraganaKatakana, true)

        // 第三步：再次过滤变换后残留的任意半角日文标点（0xFF61...0xFF65）与连续空白。
        let folded = (mutable as String).lowercased()
        var output = String()
        output.reserveCapacity(folded.count)
        var lastWasSpace = false

        for scalar in folded.unicodeScalars {
            if CharacterSet.whitespacesAndNewlines.contains(scalar) || isIgnoredPunctuation(scalar) {
                if !lastWasSpace {
                    output.append(" ")
                    lastWasSpace = true
                }
            } else {
                output.unicodeScalars.append(scalar)
                lastWasSpace = false
            }
        }
        return output.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 从任意日语/英数混合文本生成 Bi-gram（双字切分）及英数单词索引词元。
    ///
    /// 【业务意图】：在无词典依赖下精准召回任意连续日语子串，并兼顾单汉字和英文缩写检索。
    /// 【边界条件】：单个汉字或单字符查询会自动回退生成 1-gram 词元以避免零命中。
    /// 【副作用说明】：纯函数无副作用。
    public static func extractTokens(from normalizedText: String, includeUnigramsForSingleCJK: Bool = true) -> [String] {
        guard !normalizedText.isEmpty else { return [] }
        var tokens: [String] = []
        let segments = normalizedText.split(separator: " ")

        for segment in segments {
            let chars = Array(segment)
            if chars.isEmpty { continue }

            // 提取连续 ASCII 字母或数字子词，例如 tcp / aimd / 94 / l3。
            var asciiBuffer = ""
            for ch in chars {
                if ch.isASCII && (ch.isLetter || ch.isNumber) {
                    asciiBuffer.append(ch)
                } else {
                    if !asciiBuffer.isEmpty {
                        appendASCIITokens(asciiBuffer, into: &tokens)
                        asciiBuffer.removeAll(keepingCapacity: true)
                    }
                }
            }
            if !asciiBuffer.isEmpty {
                appendASCIITokens(asciiBuffer, into: &tokens)
            }

            // 生成连续字符 Bi-gram 滑动窗口。
            if chars.count == 1 {
                if includeUnigramsForSingleCJK {
                    tokens.append(String(chars[0]))
                }
            } else {
                for i in 0..<(chars.count - 1) {
                    let bigram = String([chars[i], chars[i + 1]])
                    tokens.append(bigram)
                }
                if includeUnigramsForSingleCJK {
                    for ch in chars where isKanjiScalar(ch) {
                        tokens.append(String(ch))
                    }
                }
            }
        }
        return tokens
    }

    /// 生成单条查询串的空白切分子句列表，用于实现多词 AND 加权检索。
    ///
    /// 【业务意图】：将全角/半角空格分隔的多关键字拆为独立评估子句，支持“概念名 + 属性词”组合精确搜索。
    /// 【边界条件】：纯空白字符串返回空数组；自动合并连续多个空格。
    /// 【副作用说明】：纯函数无副作用。
    public static func splitQueryClauses(_ rawQuery: String) -> [String] {
        let stripped = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !stripped.isEmpty else { return [] }
        return stripped
            .replacingOccurrences(of: "　", with: " ")
            .split(separator: " ")
            .map { String($0) }
            .filter { !$0.isEmpty }
    }

    private static func appendASCIITokens(_ word: String, into tokens: inout [String]) {
        tokens.append(word)
        // 支持较长英文技术词前缀匹配（如 crypto -> cry / cryp / crypt）。
        if word.count >= 3 {
            let chars = Array(word)
            for prefixLength in 2..<min(chars.count, 6) {
                tokens.append(String(chars.prefix(prefixLength)))
            }
        }
    }

    private static func isIgnoredPunctuation(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x3000, // 全角空格
             0x3001, // 、
             0x3002, // 。
             0x300A, 0x300B, // 《》
             0x300C, 0x300D, // 「」
             0x300E, 0x300F, // 『』
             0x3010, 0x3011, // 【】
             0x301C, // 〜
             0x30FB, // ・
             0xFF61...0xFF65, // 半角句号/直角括号/顿号/中点（｡｢｣､･）
             0xFF01, // ！
             0xFF08, 0xFF09, // （）
             0xFF0C, 0xFF0E, 0xFF0F, // ，．／
             0xFF1A, 0xFF1B, // ：；
             0xFF1F, // ？
             0x2018...0x201F, 0x2026, // 西文弯引号与省略号
             0x0021, 0x0023, 0x0028, 0x0029, 0x002C, 0x002E, 0x002F, 0x003A, 0x003B, 0x003F: // ! # ( ) , . / : ; ?
            return true
        default:
            return CharacterSet.punctuationCharacters.contains(scalar)
        }
    }

    private static func isKanjiScalar(_ char: Character) -> Bool {
        guard let scalar = char.unicodeScalars.first else { return false }
        return (0x4E00...0x9FFF).contains(scalar.value)
            || (0x3400...0x4DBF).contains(scalar.value)
            || scalar.value == 0x3005 // 々
    }
}

/// 【职责说明】：面向日语无空格文本的 Bi-gram 内存倒排全文检索引擎（支持字段加权 BM25 排序与高亮摘要提取）。
/// 【设计模式】：倒排索引 + 增量维护策略 (Inverted Index)。
/// 【设计原则】：遵循单一职责原则(SRP)与高内聚低耦合原则，纯计算与缓存结构与 SwiftData 完全解耦。
@MainActor
public final class JapaneseBigramSearchIndex {
    private struct IndexedFieldEntry {
        let field: SearchMatchField
        let rawText: String
        let normalizedText: String
        let tokenCounts: [String: Int]
        let length: Int
    }

    private struct IndexedConceptDocument {
        let conceptId: UUID
        let discipline: StudyDiscipline
        let tags: [String]
        let masteryLevel: MasteryLevel
        let isPinned: Bool
        let fields: [IndexedFieldEntry]
    }

    private var documents: [UUID: IndexedConceptDocument] = [:]
    /// 倒排表：Token -> 出现该 Token 的概念 ID 集合。
    private var invertedPostingList: [String: Set<UUID>] = [:]
    private var averageFieldLength: Double = 60.0

    /// 初始化空的日语 Bi-gram 内存倒排索引实例。
    ///
    /// 【业务意图】：为持久化仓库提供独立的检索数据结构，支持按需懒加载预热。
    /// 【边界条件】：初始文档数与词表大小均为 0。
    /// 【副作用说明】：无副作用。
    public init() {}

    /// 获取当前已建立索引的概念文档总数。
    public var indexedCount: Int {
        documents.count
    }

    /// 获取当前倒排表收录的唯一词元总数（可用于性能诊断面板）。
    public var vocabularySize: Int {
        invertedPostingList.count
    }

    /// 当精确检索结果为空或过少时，基于 Bi-gram Jaccard 相似度推荐最接近的概念标题（「もしかして」候補）。
    ///
    /// 【业务意图】：容忍轻微假名浊音输入误差或英文缩写拼写偏差，避免用户面对空白检索页。
    /// 【边界条件】：查询长度小于 2 或索引为空时返回空数组；相似度低于 0.22 的候选予以过滤。
    /// 【副作用说明】：只读计算，无副作用。
    public func suggestClosestTitles(for query: String, limit: Int = 3) -> [(conceptId: UUID, title: String, similarity: Double)] {
        let normalizedQuery = JapaneseSearchTokenizer.normalizeForSearch(query)
        guard normalizedQuery.count >= 2, !documents.isEmpty, limit > 0 else { return [] }

        let queryTokens = Set(
            JapaneseSearchTokenizer.extractTokens(from: normalizedQuery, includeUnigramsForSingleCJK: false)
        )
        guard !queryTokens.isEmpty else { return [] }

        var candidates: [(conceptId: UUID, title: String, similarity: Double)] = []
        for (conceptId, doc) in documents {
            guard let titleEntry = doc.fields.first(where: { $0.field == .title }) else { continue }
            var unionSet = Set(titleEntry.tokenCounts.keys)
            if let rubyEntry = doc.fields.first(where: { $0.field == .rubyReading }) {
                unionSet.formUnion(rubyEntry.tokenCounts.keys)
            }
            let intersectionCount = queryTokens.intersection(unionSet).count
            guard intersectionCount > 0 else { continue }

            let denominator = queryTokens.count + unionSet.count - intersectionCount
            let jaccard = denominator > 0 ? Double(intersectionCount) / Double(denominator) : 0.0
            let lengthBonus = titleEntry.normalizedText.contains(normalizedQuery.prefix(2)) ? 0.12 : 0.0
            let score = min(1.0, jaccard + lengthBonus)

            if score >= 0.18 {
                candidates.append((conceptId, titleEntry.rawText, score))
            }
        }

        candidates.sort { lhs, rhs in
            if abs(lhs.similarity - rhs.similarity) > 0.001 {
                return lhs.similarity > rhs.similarity
            }
            return lhs.title < rhs.title
        }
        return Array(candidates.prefix(limit))
    }

    /// 使用全量概念列表重建倒排索引。
    ///
    /// 【业务意图】：应用启动加载种子包或恢复 JSON 备份后，一次性构建完整检索结构。
    /// 【边界条件】：允许空列表，此时清空所有旧倒排条目。
    /// 【副作用说明】：重置内部倒排表与文档统计字典。
    public func rebuild(from concepts: [ConceptUnit]) {
        documents.removeAll(keepingCapacity: true)
        invertedPostingList.removeAll(keepingCapacity: true)

        for concept in concepts {
            insertDocument(for: concept)
        }
        recomputeAverageLength()
    }

    /// 增量写入或更新单个概念的索引条目。
    ///
    /// 【业务意图】：用户在编辑器修改草稿或打标签后即时反映在搜索结果中，无需全库重扫。
    /// 【边界条件】：若存在旧条目则先清理旧倒排引用，避免幽灵命中。
    /// 【副作用说明】：更新倒排表与文档记录。
    public func upsert(_ concept: ConceptUnit) {
        remove(conceptId: concept.id)
        insertDocument(for: concept)
        recomputeAverageLength()
    }

    /// 从索引中移除指定概念。
    ///
    /// 【业务意图】：概念删除后立即从倒排索引摘除。
    /// 【边界条件】：目标不存在时安全空操作。
    /// 【副作用说明】：移除文档及清理空的倒排链表。
    public func remove(conceptId: UUID) {
        guard let existing = documents.removeValue(forKey: conceptId) else { return }
        for fieldEntry in existing.fields {
            for token in fieldEntry.tokenCounts.keys {
                if var posting = invertedPostingList[token] {
                    posting.remove(conceptId)
                    if posting.isEmpty {
                        invertedPostingList.removeValue(forKey: token)
                    } else {
                        invertedPostingList[token] = posting
                    }
                }
            }
        }
        recomputeAverageLength()
    }

    /// 执行日语全文检索，支持学科过滤、标签路径过滤及高亮摘要抽取。
    ///
    /// 【业务意图】：快速检索概念名、假名注音、标签、原典抜粋、费曼草稿、反例与比喻卡。
    /// 【边界条件】：空查询返回空数组；多关键词用空格隔开时，全部命中的条目获得显著加分。
    /// 【副作用说明】：只读检索，无副作用。
    public func search(
        query: String,
        filterDiscipline: StudyDiscipline? = nil,
        filterTagPrefix: String? = nil,
        limit: Int = 40
    ) -> [SearchMatchResult] {
        let clauses = JapaneseSearchTokenizer.splitQueryClauses(query)
        guard !clauses.isEmpty else { return [] }

        var clauseNormalized: [String] = []
        var clauseTokensList: [[String]] = []
        var candidateIds = Set<UUID>()

        for clause in clauses {
            let norm = JapaneseSearchTokenizer.normalizeForSearch(clause)
            guard !norm.isEmpty else { continue }
            clauseNormalized.append(norm)
            let tokens = JapaneseSearchTokenizer.extractTokens(from: norm, includeUnigramsForSingleCJK: norm.count == 1)
            clauseTokensList.append(tokens)

            for token in tokens {
                if let ids = invertedPostingList[token] {
                    candidateIds.formUnion(ids)
                }
            }
        }

        // 若单字片假名/汉字未通过词元召回，保底扫描过滤集以防漏查。
        if candidateIds.isEmpty {
            candidateIds = Set(documents.keys)
        }

        let totalDocs = max(1.0, Double(documents.count))
        var results: [SearchMatchResult] = []

        for conceptId in candidateIds {
            guard let doc = documents[conceptId] else { continue }
            if let filterDiscipline, doc.discipline != filterDiscipline {
                continue
            }
            if let filterTagPrefix, !filterTagPrefix.isEmpty {
                let hasTag = doc.tags.contains { $0.hasPrefix(filterTagPrefix) }
                if !hasTag { continue }
            }

            if let match = scoreDocument(
                doc,
                clauseNormalized: clauseNormalized,
                clauseTokensList: clauseTokensList,
                totalDocs: totalDocs
            ) {
                results.append(match)
            }
        }

        results.sort { lhs, rhs in
            if abs(lhs.relevanceScore - rhs.relevanceScore) > 0.001 {
                return lhs.relevanceScore > rhs.relevanceScore
            }
            return lhs.conceptId.uuidString < rhs.conceptId.uuidString
        }

        if results.count > limit {
            return Array(results.prefix(limit))
        }
        return results
    }

    // MARK: - 内部构建与打分核心算法

    private func insertDocument(for concept: ConceptUnit) {
        let rubySplit = JapaneseSearchTokenizer.splitRubyMarkup(concept.rubyTitle)
        let combinedExcerptText = concept.excerpts
            .map { "\($0.documentTitle) \($0.chapterLabel) \($0.highlightedText) \($0.userMarginNote)" }
            .joined(separator: "\n")
        let combinedDraftText = [
            concept.markdownDraft,
            concept.modelPlainDraft
        ].filter { !$0.isEmpty }.joined(separator: "\n")
        let combinedAnalogyText = concept.analogies
            .map { "\($0.sourceDomainThing) \($0.mappingExplanation) \($0.breakingBoundary)" }
            .joined(separator: "\n")
        let combinedCheckpointText = concept.checkpoints
            .map { "\($0.title) \($0.causalQuestion) \($0.expectedKeywords.joined(separator: " "))" }
            .joined(separator: "\n")

        let rawFields: [(SearchMatchField, String)] = [
            (.title, concept.title),
            (.rubyReading, "\(rubySplit.surfaceText) \(rubySplit.readingText)"),
            (.tag, concept.tags.joined(separator: " ")),
            (.coreThesis, concept.coreThesis),
            (.excerpt, combinedExcerptText),
            (.draft, "\(combinedDraftText)\n\(combinedCheckpointText)"),
            (.counterexample, concept.boundaryCounterexample),
            (.analogy, combinedAnalogyText)
        ]

        var fieldEntries: [IndexedFieldEntry] = []
        for (field, rawText) in rawFields where !rawText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let cleaned = rawText.replacingOccurrences(of: "｜", with: "")
            let normalized = JapaneseSearchTokenizer.normalizeForSearch(cleaned)
            let tokens = JapaneseSearchTokenizer.extractTokens(from: normalized, includeUnigramsForSingleCJK: true)

            var freq: [String: Int] = [:]
            for token in tokens {
                freq[token, default: 0] += 1
                invertedPostingList[token, default: []].insert(concept.id)
            }

            fieldEntries.append(
                IndexedFieldEntry(
                    field: field,
                    rawText: cleaned,
                    normalizedText: normalized,
                    tokenCounts: freq,
                    length: max(1, normalized.count)
                )
            )
        }

        documents[concept.id] = IndexedConceptDocument(
            conceptId: concept.id,
            discipline: concept.discipline,
            tags: concept.tags,
            masteryLevel: concept.masteryLevel,
            isPinned: concept.isPinned,
            fields: fieldEntries
        )
    }

    private func recomputeAverageLength() {
        guard !documents.isEmpty else {
            averageFieldLength = 60.0
            return
        }
        var total = 0
        var count = 0
        for doc in documents.values {
            for entry in doc.fields {
                total += entry.length
                count += 1
            }
        }
        averageFieldLength = count > 0 ? Double(total) / Double(count) : 60.0
    }

    private func scoreDocument(
        _ doc: IndexedConceptDocument,
        clauseNormalized: [String],
        clauseTokensList: [[String]],
        totalDocs: Double
    ) -> SearchMatchResult? {
        var totalScore: Double = 0.0
        var bestField: SearchMatchField = .title
        var bestFieldScore: Double = -1.0
        var bestMatchedClause = clauseNormalized.first ?? ""
        var matchedClauseCount = 0
        var matchedTokenSet = Set<String>()

        let k1 = 1.35
        let b = 0.65

        for (idx, clauseNorm) in clauseNormalized.enumerated() {
            let clauseTokens = clauseTokensList[idx]
            var clauseScore: Double = 0.0

            for entry in doc.fields {
                var fieldHitScore: Double = 0.0

                // 1) 完整子串精确命中大幅加权（对日语长复合词尤为准确）。
                if entry.normalizedText.contains(clauseNorm) {
                    let exactBonus = 3.2 * entry.field.fieldWeight
                    fieldHitScore += exactBonus
                    matchedTokenSet.insert(clauseNorm)
                }

                // 2) BM25 Bi-gram 累加打分。
                var tokenMatchesInField = 0
                for token in clauseTokens {
                    guard let tf = entry.tokenCounts[token], tf > 0 else { continue }
                    tokenMatchesInField += 1
                    matchedTokenSet.insert(token)
                    let df = Double(invertedPostingList[token]?.count ?? 1)
                    let idf = log(1.0 + (totalDocs - df + 0.5) / (df + 0.5))
                    let tfNorm = (Double(tf) * (k1 + 1.0)) / (Double(tf) + k1 * (1.0 - b + b * (Double(entry.length) / averageFieldLength)))
                    fieldHitScore += idf * tfNorm * entry.field.fieldWeight * 0.45
                }

                // 覆盖度加分：某个子句的所有 bi-gram 大比例命中同一字段。
                if !clauseTokens.isEmpty && tokenMatchesInField > 0 {
                    let coverage = Double(tokenMatchesInField) / Double(clauseTokens.count)
                    if coverage >= 0.7 {
                        fieldHitScore *= (1.0 + coverage * 0.45)
                    }
                }

                if fieldHitScore > 0 {
                    clauseScore += fieldHitScore
                    if fieldHitScore > bestFieldScore {
                        bestFieldScore = fieldHitScore
                        bestField = entry.field
                        bestMatchedClause = clauseNorm
                    }
                }
            }

            if clauseScore > 0 {
                matchedClauseCount += 1
                totalScore += clauseScore
            }
        }

        guard totalScore > 0.01 else { return nil }

        // 多关键词 AND 协同奖励：同时命中全部检索词时置顶。
        if clauseNormalized.count > 1 && matchedClauseCount == clauseNormalized.count {
            totalScore *= 1.65
        } else if clauseNormalized.count > 1 {
            totalScore *= (0.5 + 0.4 * Double(matchedClauseCount) / Double(clauseNormalized.count))
        }

        if doc.isPinned {
            totalScore += 0.35
        }

        let targetEntry = doc.fields.first(where: { $0.field == bestField }) ?? doc.fields.first
        let segments = buildHighlightSnippet(
            rawText: targetEntry?.rawText ?? "",
            clauseNorm: bestMatchedClause
        )

        return SearchMatchResult(
            conceptId: doc.conceptId,
            relevanceScore: totalScore,
            matchedField: bestField,
            snippetSegments: segments,
            matchedTokens: Array(matchedTokenSet).sorted()
        )
    }

    private func buildHighlightSnippet(rawText: String, clauseNorm: String) -> [SearchSnippetSegment] {
        let trimmed = rawText
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        let (plainText, _) = JapaneseSearchTokenizer.splitRubyMarkup(trimmed)
        let searchBase = plainText.isEmpty ? trimmed : plainText

        // 在原始日语文本中通过宽容大小写/假名比对定位最佳匹配范围。
        let highlightRange = locateApproximateRange(in: searchBase, normalizedNeedle: clauseNorm)
        guard let range = highlightRange else {
            let preview = String(searchBase.prefix(64))
            let suffix = searchBase.count > 64 ? "…" : ""
            return [SearchSnippetSegment(id: 0, text: preview + suffix, isHighlighted: false)]
        }

        let startOffset = searchBase.distance(from: searchBase.startIndex, to: range.lowerBound)
        let matchLen = searchBase.distance(from: range.lowerBound, to: range.upperBound)
        let windowStartOffset = max(0, startOffset - 20)
        let windowEndOffset = min(searchBase.count, startOffset + matchLen + 34)

        let windowStart = searchBase.index(searchBase.startIndex, offsetBy: windowStartOffset)
        let windowEnd = searchBase.index(searchBase.startIndex, offsetBy: windowEndOffset)

        var segments: [SearchSnippetSegment] = []
        var nextId = 0

        let prefixLead = windowStartOffset > 0 ? "…" : ""
        let beforeMatch = String(searchBase[windowStart..<range.lowerBound])
        if !prefixLead.isEmpty || !beforeMatch.isEmpty {
            segments.append(SearchSnippetSegment(id: nextId, text: prefixLead + beforeMatch, isHighlighted: false))
            nextId += 1
        }

        let hitText = String(searchBase[range])
        segments.append(SearchSnippetSegment(id: nextId, text: hitText, isHighlighted: true))
        nextId += 1

        let afterMatch = String(searchBase[range.upperBound..<windowEnd])
        let trailingEllipsis = windowEndOffset < searchBase.count ? "…" : ""
        if !afterMatch.isEmpty || !trailingEllipsis.isEmpty {
            segments.append(SearchSnippetSegment(id: nextId, text: afterMatch + trailingEllipsis, isHighlighted: false))
        }

        return segments
    }

    private func locateApproximateRange(in haystack: String, normalizedNeedle: String) -> Range<String.Index>? {
        guard !normalizedNeedle.isEmpty else { return nil }
        let compareOptions: String.CompareOptions = [.caseInsensitive, .widthInsensitive, .diacriticInsensitive]
        if let direct = haystack.range(of: normalizedNeedle, options: compareOptions) {
            return direct
        }

        // 将检索串转为片假名尝试直接定位（常见于用户用平假名搜片假名术语）。
        let mutable = NSMutableString(string: normalizedNeedle)
        CFStringTransform(mutable, nil, kCFStringTransformHiraganaKatakana, false)
        let katakanaNeedle = mutable as String
        if let kataRange = haystack.range(of: katakanaNeedle, options: compareOptions) {
            return kataRange
        }

        // 若长度大于 2，尝试匹配前 2 字符锚点。
        if normalizedNeedle.count >= 2 {
            let prefix2 = String(normalizedNeedle.prefix(2))
            if let anchor = haystack.range(of: prefix2, options: compareOptions) {
                return anchor
            }
        }
        return nil
    }
}
