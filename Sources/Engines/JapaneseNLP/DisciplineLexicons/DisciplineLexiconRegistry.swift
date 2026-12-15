import Foundation

/// 【职责说明】：描述单条日语专业术语的词汇学与费曼教学元数据条目。
/// 【设计模式】：只读领域词典值对象 (Lexicon Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)与并发安全原则(`Sendable`)，统一服务于用語逃げ检测、平易替换建议、即时释惑与边界提示。
public struct LexiconEntry: Identifiable, Hashable, Sendable {
    public let id: String
    public let term: String
    public let aliases: [String]
    public let readingKana: String
    public let subDomain: String
    public let weight: Double
    public let plainReplacements: [String]
    public let everydayAnalogyHint: String
    public let coreCausalMechanism: String
    public let boundaryWarningHint: String

    /// 构建单条日语专业术语词典记录。
    ///
    /// 【业务意图】：封装专业词汇、别名、假名读音、通俗替换建议、生活类比、核心因果机制及失效边界提示。
    /// 【边界条件】：`weight` 自动钳制在 `[0.3, 1.0]` 区间，避免极端权重扭曲打分。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        id: String,
        term: String,
        aliases: [String] = [],
        readingKana: String,
        subDomain: String,
        weight: Double = 0.85,
        plainReplacements: [String],
        everydayAnalogyHint: String,
        coreCausalMechanism: String,
        boundaryWarningHint: String
    ) {
        self.id = id
        self.term = term
        self.aliases = aliases
        self.readingKana = readingKana
        self.subDomain = subDomain
        self.weight = min(1.0, max(0.3, weight))
        self.plainReplacements = plainReplacements
        self.everydayAnalogyHint = everydayAnalogyHint
        self.coreCausalMechanism = coreCausalMechanism
        self.boundaryWarningHint = boundaryWarningHint
    }
}

/// 【职责说明】：学科专业术语词典提供者策略接口。
/// 【设计模式】：策略模式 (Strategy Interface)。
/// 【设计原则】：遵循开闭原则(OCP)与依赖倒置原则(DIP)，新增学科词包无需修改检索主引擎。
public protocol IDisciplineLexiconProvider: Sendable {
    /// 词典策略所属的目标学科领域。
    var discipline: StudyDiscipline { get }
    /// 该学科注册的全部专业术语词条清单。
    var entries: [LexiconEntry] { get }
}

/// 【职责说明】：文本中命中专业词典条目的具体出现位置与匹配上下文。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct LexiconMatchResult: Hashable, Sendable {
    public let entry: LexiconEntry
    public let matchedSurface: String
    public let utf16Start: Int
    public let utf16Length: Int
    public let isExactTermMatch: Bool

    /// 构建词典扫描命中位置结果对象。
    ///
    /// 【业务意图】：记录命中的词典条目及原文中的精确 UTF-16 字符范围，供上层高亮波浪线与去重使用。
    /// 【边界条件】：调用方应保证 `utf16Start >= 0` 且 `utf16Length > 0`。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        entry: LexiconEntry,
        matchedSurface: String,
        utf16Start: Int,
        utf16Length: Int,
        isExactTermMatch: Bool
    ) {
        self.entry = entry
        self.matchedSurface = matchedSurface
        self.utf16Start = utf16Start
        self.utf16Length = utf16Length
        self.isExactTermMatch = isExactTermMatch
    }
}

/// 【职责说明】：统一管理六大学科日语术语词典的策略注册表，提供最长一致匹配、别名映射与平易同义扩展检索。
/// 【设计模式】：策略注册表 (Strategy Registry) + 索引外观 (Index Facade)。
/// 【设计原则】：遵循开闭原则(OCP)与并发安全契约（全不可变预编译索引，零共享可变状态）。
public final class DisciplineLexiconRegistry: Sendable {

    /// 默认共享只读实例，聚合六大内置学科词典。
    public static let shared = DisciplineLexiconRegistry()

    private struct IndexedSurface: Sendable {
        let surface: String
        let normalizedLowerSurface: String
        let isPureASCII: Bool
        let isExactTerm: Bool
        let entry: LexiconEntry
    }

    private let providersByDiscipline: [StudyDiscipline: [LexiconEntry]]
    private let sortedSurfacesByDiscipline: [StudyDiscipline: [IndexedSurface]]
    private let exactLookupByDiscipline: [StudyDiscipline: [String: LexiconEntry]]

    /// 使用注入的词典策略列表构建不可变检索引擎。
    ///
    /// 【业务意图】：在初始化阶段完成表面形排序与映射索引预构建，保证后续扫描与推理保持毫秒级零锁开销。
    /// 【边界条件】：若传入多个同学科提供者，按顺序合并并去重；空表面形自动忽略。
    /// 【副作用说明】：无外部副作用，构建完成后对象全程只读。
    public init(providers: [any IDisciplineLexiconProvider] = DisciplineLexiconRegistry.defaultProviders()) {
        var entryMap: [StudyDiscipline: [LexiconEntry]] = [:]
        var surfaceMap: [StudyDiscipline: [IndexedSurface]] = [:]
        var lookupMap: [StudyDiscipline: [String: LexiconEntry]] = [:]

        for provider in providers {
            var existing = entryMap[provider.discipline] ?? []
            var seenTerms = Set(existing.map { $0.term })
            for entry in provider.entries where !entry.term.isEmpty && !seenTerms.contains(entry.term) {
                seenTerms.insert(entry.term)
                existing.append(entry)
            }
            entryMap[provider.discipline] = existing
        }

        for (discipline, entries) in entryMap {
            var surfaces: [IndexedSurface] = []
            var exactLookup: [String: LexiconEntry] = [:]

            for entry in entries {
                let canonicalLower = entry.term.lowercased()
                exactLookup[entry.term] = entry
                exactLookup[canonicalLower] = entry

                let isTermASCII = entry.term.allSatisfy { $0.isASCII }
                surfaces.append(
                    IndexedSurface(
                        surface: entry.term,
                        normalizedLowerSurface: canonicalLower,
                        isPureASCII: isTermASCII,
                        isExactTerm: true,
                        entry: entry
                    )
                )

                for alias in entry.aliases where !alias.isEmpty {
                    let aliasLower = alias.lowercased()
                    if exactLookup[alias] == nil {
                        exactLookup[alias] = entry
                    }
                    if exactLookup[aliasLower] == nil {
                        exactLookup[aliasLower] = entry
                    }
                    let isAliasASCII = alias.allSatisfy { $0.isASCII }
                    surfaces.append(
                        IndexedSurface(
                            surface: alias,
                            normalizedLowerSurface: aliasLower,
                            isPureASCII: isAliasASCII,
                            isExactTerm: false,
                            entry: entry
                        )
                    )
                }
            }

            // 長い表層形を優先することで「共同不法行為」内の「不法行為」重複誤爆を防ぐ
            surfaces.sort { lhs, rhs in
                if lhs.surface.count != rhs.surface.count {
                    return lhs.surface.count > rhs.surface.count
                }
                if lhs.isExactTerm != rhs.isExactTerm {
                    return lhs.isExactTerm && !rhs.isExactTerm
                }
                return lhs.surface < rhs.surface
            }

            surfaceMap[discipline] = surfaces
            lookupMap[discipline] = exactLookup
        }

        self.providersByDiscipline = entryMap
        self.sortedSurfacesByDiscipline = surfaceMap
        self.exactLookupByDiscipline = lookupMap
    }

    /// 返回内置六大学科词典策略实例集合。
    ///
    /// 【业务意图】：作为默认词典策略装配来源，一次性聚合 IT、法律、会计、医学、物理统计与古文日本史词包。
    /// 【边界条件】：返回顺序固定，涵盖 `StudyDiscipline.allCases` 全部六大学科。
    /// 【副作用说明】：纯函数无副作用。
    public static func defaultProviders() -> [any IDisciplineLexiconProvider] {
        [
            AppliedITLexicon(),
            CivilAdminLawLexicon(),
            AccountingFinanceLexicon(),
            NursingPathologyLexicon(),
            PhysicsStatisticsLexicon(),
            ClassicalHistoryLexicon()
        ]
    }

    /// 获取指定学科的全部术语条目。
    ///
    /// 【业务意图】：为课程生成、模糊检索及未登录词后缀归纳提供指定学科词条全集。
    /// 【边界条件】：若该学科尚未注册任何词典提供者，安全返回空数组 `[]`。
    /// 【副作用说明】：纯只读查询无副作用。
    public func entries(for discipline: StudyDiscipline) -> [LexiconEntry] {
        providersByDiscipline[discipline] ?? []
    }

    /// 获取跨六大学科的所有词典条目。
    ///
    /// 【业务意图】：支持全库跨学科关键词联想、通俗比喻借用与全局索引构建。
    /// 【边界条件】：按 `StudyDiscipline.allCases` 固定顺序扁平拼接，无数据时返回空数组。
    /// 【副作用说明】：纯只读查询无副作用。
    public func allEntries() -> [LexiconEntry] {
        StudyDiscipline.allCases.flatMap { providersByDiscipline[$0] ?? [] }
    }

    /// 根据术语或别名在指定学科内精确检索词条。
    ///
    /// 【业务意图】：支持通过正式术语或常见缩写（如 `B/S` → `貸借対照表`、`CAP` → `CAP定理`）精准取回教学释义。
    /// 【边界条件】：先归一化半全角并按大小写不敏感匹配；未命中返回 `nil`。
    /// 【副作用说明】：纯查找无副作用。
    public func lookup(termOrAlias: String, discipline: StudyDiscipline) -> LexiconEntry? {
        let normalized = JapaneseScriptClassifier.normalizeTextForAnalysis(termOrAlias)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return nil }
        let table = exactLookupByDiscipline[discipline]
        return table?[normalized] ?? table?[normalized.lowercased()]
    }

    /// 在指定或全部学科中模糊搜索包含关键字的词条（用于诊断兜底与比喻推荐）。
    ///
    /// 【业务意图】：当概念标题未能精确命中词条时，通过子串或子领域名检索最接近的教学参考条目。
    /// 【边界条件】：先归一化半全角并去首尾空白；空查询返回空数组 `[]`。
    /// 【副作用说明】：纯只读查询无副作用。
    public func searchEntries(matching query: String, discipline: StudyDiscipline? = nil) -> [LexiconEntry] {
        let clean = JapaneseScriptClassifier.normalizeTextForAnalysis(query)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return [] }
        let pool: [LexiconEntry] = if let discipline {
            entries(for: discipline)
        } else {
            allEntries()
        }
        return pool.filter { entry in
            entry.term.localizedCaseInsensitiveContains(clean) ||
                clean.localizedCaseInsensitiveContains(entry.term) ||
                entry.aliases.contains(where: { $0.localizedCaseInsensitiveContains(clean) }) ||
                entry.subDomain.localizedCaseInsensitiveContains(clean)
        }
    }

    /// 对输入日语文本执行最长一致非重叠的专业术语扫描。
    ///
    /// 【业务意图】：准确标注正文中所有学科专业词及其别名的精确 UTF-16 字符范围，避免子串重复命中的虚假告警。
    /// 【边界条件】：
    /// 1. 对纯 ASCII 缩写（如 `ACID`、`TTL`、`PDF`）强制检查前后非英数字边界，防止误切英文单词内部字母；
    /// 2. 已覆盖的字符区间不再被较短子词重复命中；
    /// 3. 空串直接返回空数组。
    /// 【副作用说明】：纯计算无副作用。
    public func scanMatches(in text: String, discipline: StudyDiscipline) -> [LexiconMatchResult] {
        guard !text.isEmpty, let surfaces = sortedSurfacesByDiscipline[discipline] else {
            return []
        }

        let normalized = JapaneseScriptClassifier.normalizeTextForAnalysis(text)
        let lowerText = normalized.lowercased()
        let totalUTF16 = normalized.utf16.count
        guard totalUTF16 > 0 else { return [] }

        var occupied = Array(repeating: false, count: totalUTF16)
        var results: [LexiconMatchResult] = []

        for item in surfaces {
            let needle = item.isPureASCII ? item.normalizedLowerSurface : item.surface
            let haystack = item.isPureASCII ? lowerText : normalized
            guard !needle.isEmpty else { continue }

            var searchStart = haystack.startIndex
            while searchStart < haystack.endIndex,
                  let foundRange = haystack.range(of: needle, options: [], range: searchStart..<haystack.endIndex) {

                // ASCII 略語は英数字単語境界チェックを必須化（例: "API" が "CAPITAL" に誤爆しない）
                if item.isPureASCII && !hasASCIIWordBoundary(range: foundRange, in: haystack) {
                    searchStart = foundRange.upperBound
                    continue
                }

                let utf16Start = haystack.utf16.distance(from: haystack.startIndex, to: foundRange.lowerBound)
                let utf16Len = haystack.utf16.distance(from: foundRange.lowerBound, to: foundRange.upperBound)

                if utf16Start >= 0 && utf16Len > 0 && utf16Start + utf16Len <= totalUTF16 {
                    var overlaps = false
                    for pos in utf16Start..<(utf16Start + utf16Len) {
                        if occupied[pos] {
                            overlaps = true
                            break
                        }
                    }

                    if !overlaps {
                        for pos in utf16Start..<(utf16Start + utf16Len) {
                            occupied[pos] = true
                        }
                        let surfaceMatched = String(normalized[foundRange])
                        results.append(
                            LexiconMatchResult(
                                entry: item.entry,
                                matchedSurface: surfaceMatched,
                                utf16Start: utf16Start,
                                utf16Length: utf16Len,
                                isExactTermMatch: item.isExactTerm
                            )
                        )
                    }
                }
                searchStart = foundRange.upperBound
            }
        }

        return results.sorted { lhs, rhs in
            if lhs.utf16Start != rhs.utf16Start {
                return lhs.utf16Start < rhs.utf16Start
            }
            return lhs.utf16Length > rhs.utf16Length
        }
    }

    /// 获取检查点关键词在学科词典中对应的平易日语同义表述集合。
    ///
    /// 【业务意图】：当学习者成功把「債務不履行」改写成「約束を守れなくなること」时，因果检查点依然能够识别其已实质打通，不因去黑话而误判漏点。
    /// 【边界条件】：若关键词未在词典登记，返回包含原词本身的单元素集合。
    /// 【副作用说明】：纯查找无副作用。
    public func plainEquivalents(for keyword: String, discipline: StudyDiscipline) -> [String] {
        let trimmed = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        var equivalents: [String] = [trimmed]

        if let entry = lookup(termOrAlias: trimmed, discipline: discipline) {
            equivalents.append(contentsOf: entry.aliases)
            equivalents.append(contentsOf: entry.plainReplacements)
        } else {
            // 部分一致で関連する辞書エントリがある場合は置換候補を補助的に拡張
            let related = entries(for: discipline).filter {
                $0.term.contains(trimmed) || trimmed.contains($0.term)
            }
            for item in related.prefix(2) {
                equivalents.append(contentsOf: item.plainReplacements)
            }
        }
        return Array(Set(equivalents))
    }

    /// 针对未命中完整词条的复合词，尝试通过后缀与词根规则生成有语义价值的日语平易改写建议。
    ///
    /// 【业务意图】：确保未收录在词典中的长复合词也能获得有针对性的日语分解提示，而非笼统模板。
    /// 【边界条件】：短于 2 个字符返回 `nil`。
    /// 【副作用说明】：纯函数无副作用。
    public func synthesizeFallbackSuggestion(
        for term: String,
        discipline: StudyDiscipline,
        utf16Start: Int,
        utf16Length: Int
    ) -> JargonRewriteSuggestion? {
        guard term.count >= 2 else { return nil }

        // 先に部分一致する辞書エントリを探す
        if let rootMatch = entries(for: discipline)
            .filter({ term.contains($0.term) || $0.term.contains(term) })
            .sorted(by: { $0.term.count > $1.term.count })
            .first {
            let exactRootReading = rootMatch.term.compare(term, options: [.caseInsensitive, .widthInsensitive]) == .orderedSame
                ? rootMatch.readingKana
                : ""
            return JargonRewriteSuggestion(
                term: term,
                readingKana: exactRootReading,
                plainReplacements: rootMatch.plainReplacements,
                everydayAnalogyHint: rootMatch.everydayAnalogyHint,
                occurrenceRangeStart: utf16Start,
                occurrenceRangeLength: utf16Length
            )
        }

        // 接尾辞パターンに基づく日本語形態素言い換え生成
        let replacements: [String]
        let analogy: String
        if term.hasSuffix("性") {
            let stem = String(term.dropLast())
            replacements = ["\(stem)の度合い", "\(stem)しやすい性質"]
            analogy = "「\(term)」という硬い名詞をやめ、「どれくらい〜しやすいか／どうなりやすいか」の動詞で説明してみましょう。"
        } else if term.hasSuffix("率") {
            let stem = String(term.dropLast())
            replacements = ["\(stem)の割合", "全体のうち\(stem)が占める比率"]
            analogy = "テストの正答率や打率のように「全体100のうちいくつ当たるか」に言い換えてみましょう。"
        } else if term.hasSuffix("責任") || term.hasSuffix("義務") {
            let stem = String(term.dropLast(2))
            replacements = ["\(stem)をめぐる尻拭いのルール", "\(stem)で相手を傷つけたときの埋め合わせ"]
            analogy = "「誰がどこまで責任を負うか」を、約束を破ったときの弁償ルールに置き換えて語ってみましょう。"
        } else if term.hasSuffix("処理") || term.hasSuffix("機構") || term.hasSuffix("制御") {
            let stem = String(term.dropLast(2))
            replacements = ["\(stem)をさばく仕組み", "\(stem)の段取りと調整"]
            analogy = "工場のベルトコンベアや交通整理のように「何が入力されてどう処理されるか」を動きで書いてみましょう。"
        } else if term.hasSuffix("症") || term.hasSuffix("疾患") || term.hasSuffix("障害") {
            replacements = ["体の働きがうまくいかなくなる状態", "体内のバランスが崩れたサイン"]
            analogy = "「病名」を並べる代わりに、患者さんの体の中で「何が詰まり、どこが悲鳴を上げているか」を順番に伝えましょう。"
        } else if term.hasSuffix("分布") || term.hasSuffix("係数") || term.hasSuffix("定理") {
            replacements = ["データの散らばり方のルール", "数字どうしの結びつきの強さ"]
            analogy = "クラス全員の身長やテスト点数のばらつき図を頭に浮かべて、形の特徴を日常語で描写しましょう。"
        } else if term.hasSuffix("制") || term.hasSuffix("制度") || term.hasSuffix("政治") {
            replacements = ["当時の権力やお金を動かす仕組み", "人々の暮らしを縛った社会ルール"]
            analogy = "「誰が得をして、誰が負担を押し付けられたか」という当時の人間の利害関係に翻訳してみましょう。"
        } else {
            replacements = ["日常の動作で表した仕組み", "専門外の人にも伝わる平易な言い換え"]
            analogy = "「\(term)」という言葉を知らない高校生に、身近なモノや動作を使って20字以内で言い換えてみましょう。"
        }

        return JargonRewriteSuggestion(
            term: term,
            readingKana: "",
            plainReplacements: replacements,
            everydayAnalogyHint: analogy,
            occurrenceRangeStart: utf16Start,
            occurrenceRangeLength: utf16Length
        )
    }

    private func hasASCIIWordBoundary(range: Range<String.Index>, in text: String) -> Bool {
        if range.lowerBound > text.startIndex {
            let before = text[text.index(before: range.lowerBound)]
            if before.isASCII && (before.isLetter || before.isNumber || before == "_") {
                return false
            }
        }
        if range.upperBound < text.endIndex {
            let after = text[range.upperBound]
            if after.isASCII && (after.isLetter || after.isNumber || after == "_") {
                return false
            }
        }
        return true
    }
}
