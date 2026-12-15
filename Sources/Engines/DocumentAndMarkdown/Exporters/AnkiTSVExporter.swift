import Foundation

/// 【职责说明】：Anki TSV 导出选项配置。
/// 【设计模式】：配置值对象。
/// 【设计原则】：遵循开闭原则(OCP)。
public struct AnkiTSVExportOptions: Sendable, Hashable {
    /// 是否输出 Anki 2.1+ 自动识别头指令（`#separator:tab`、`#html:true` 等）。
    public var includeAnkiHeaderDirectives: Bool
    /// 是否生成境界・反例专项问答卡。
    public var includeBoundaryCards: Bool
    /// 是否为每个因果检查点生成独立问题卡。
    public var includeCheckpointCards: Bool
    /// 是否为检出的专业术语生成“平易化翻译卡”。
    public var includeJargonCards: Bool
    /// Anki 牌组根名称前缀（日语）。
    public var rootDeckName: String

    public init(
        includeAnkiHeaderDirectives: Bool = true,
        includeBoundaryCards: Bool = true,
        includeCheckpointCards: Bool = true,
        includeJargonCards: Bool = true,
        rootDeckName: String = "語るノート"
    ) {
        self.includeAnkiHeaderDirectives = includeAnkiHeaderDirectives
        self.includeBoundaryCards = includeBoundaryCards
        self.includeCheckpointCards = includeCheckpointCards
        self.includeJargonCards = includeJargonCards
        self.rootDeckName = rootDeckName
    }
}

/// 【职责说明】：Anki 记忆卡片正反面 TSV 导出策略接口。
/// 【设计模式】：策略模式接口 (Strategy Interface)。
/// 【设计原则】：遵循接口隔离原则(ISP)与依赖倒置原则(DIP)。
public protocol IAnkiTSVExportStrategy: Sendable {
    /// 将一组概念单元转换为带 `<ruby>` 与因果提问的正反面 TSV 文本。
    ///
    /// 【业务意图】：产出兼容 Anki 2.1+ 直接导入的因果理解卡片与境界反例卡片。
    /// 【边界条件】：自动净化制表符与换行符以防止错列；空数组返回空指令头或空串。
    /// 【副作用说明】：纯函数无副作用。
    func export(concepts: [ConceptUnit], options: AnkiTSVExportOptions) -> String
}

/// 【职责说明】：带日语 `<ruby>` 注音与费曼因果提问卡片的 Anki TSV 导出器。
/// 【设计模式】：策略模式 + AST 行内HTML渲染器。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约。
public struct AnkiTSVExporter: IAnkiTSVExportStrategy {
    private let parser: IMarkdownAstParser

    public init(parser: IMarkdownAstParser = JapaneseMarkdownAstParser()) {
        self.parser = parser
    }

    /// 导出多张费曼因果提问正反面 Anki TSV 卡片。
    ///
    /// 【业务意图】：将死记硬背术语卡转化为“为什么/在什么边界下失效”的因果主动召回卡片，并完整保留 `<ruby>` 注音。
    /// 【边界条件】：对 `\t`、`\r`、`\n` 做严格 TSV 净化，绝不产生错列；空概念数组仅返回头部或空串。
    /// 【副作用说明】：纯函数无副作用。
    public func export(
        concepts: [ConceptUnit],
        options: AnkiTSVExportOptions = AnkiTSVExportOptions()
    ) -> String {
        var rows: [String] = []

        if options.includeAnkiHeaderDirectives {
            rows.append("#separator:tab")
            rows.append("#html:true")
            rows.append("#deck column:3")
            rows.append("#tags column:4")
        }

        for concept in concepts {
            let ast = parser.parse(concept.markdownDraft)
            let deckPath = "\(options.rootDeckName)::\(concept.discipline.japaneseTitle)"
            let ankiTags = convertToAnkiTagString(concept: concept, ast: ast)

            let titleHTML = renderTitleWithRuby(concept: concept, ast: ast)
            let plainDraftHTML = renderDraftToCardHTML(ast: ast, fallbackText: concept.modelPlainDraft)

            // 卡片类型 1：核心因果理解カード（表：なぜ？・核心の問い ／ 裏：平易な仕組み＋日常比喩）
            let coreFrontPrompt: String
            if !concept.coreThesis.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                coreFrontPrompt = "<div class=\"kn-front\"><div class=\"kn-badge\">因果理解 ・ \(escapeHTML(concept.discipline.shortJapaneseTitle))</div><h2>\(titleHTML)</h2><p>「\(escapeHTML(concept.coreThesis))」が成り立つ仕組みを、専門用語を使わずに説明すると？</p></div>"
            } else {
                coreFrontPrompt = "<div class=\"kn-front\"><div class=\"kn-badge\">因果理解 ・ \(escapeHTML(concept.discipline.shortJapaneseTitle))</div><h2>\(titleHTML)</h2><p>この概念が解決する問題と仕組みを平易な言葉で説明してください。</p></div>"
            }

            var backSegments: [String] = []
            if !concept.coreThesis.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                backSegments.append("<p><strong>核心：</strong>\(escapeHTML(concept.coreThesis))</p>")
            }
            if !plainDraftHTML.isEmpty {
                backSegments.append("<div class=\"kn-prose\">\(plainDraftHTML)</div>")
            }
            if let analogy = concept.analogies.first {
                backSegments.append("<p><strong>日常比喩（\(escapeHTML(analogy.sourceDomainThing))）：</strong>\(escapeHTML(analogy.mappingExplanation))</p>")
            }
            if let excerpt = concept.excerpts.first {
                backSegments.append("<p class=\"kn-ref\">出典：\(escapeHTML(excerpt.documentTitle))（\(escapeHTML(excerpt.chapterLabel))・p.\(excerpt.pageNumber)）</p>")
            }
            let coreBack = backSegments.isEmpty
                ? "<p>\(escapeHTML(concept.discipline.diagnosticFocusHint))</p>"
                : backSegments.joined(separator: "<br>")

            rows.append(formatTSVRow(
                front: coreFrontPrompt,
                back: coreBack,
                deck: deckPath,
                tags: ankiTags + " 種類::因果講義"
            ))

            // 卡片类型 2：境界・反例チャレンジカード
            let boundary = concept.boundaryCounterexample.trimmingCharacters(in: .whitespacesAndNewlines)
            if options.includeBoundaryCards, !boundary.isEmpty {
                let bFront = "<div class=\"kn-front\"><div class=\"kn-badge\">境界・反例テスト</div><h2>\(titleHTML)</h2><p>この仕組み・原則が<strong>成り立たなくなる極端条件や例外</strong>は何ですか？</p></div>"
                var bBack = "<p><strong>適用境界・反例：</strong>\(escapeHTML(boundary))</p>"
                if let analogy = concept.analogies.first, !analogy.breakingBoundary.isEmpty {
                    bBack += "<br><p><strong>比喩の限界：</strong>\(escapeHTML(analogy.breakingBoundary))</p>"
                }
                rows.append(formatTSVRow(
                    front: bFront,
                    back: bBack,
                    deck: deckPath,
                    tags: ankiTags + " 種類::境界反例"
                ))
            }

            // 卡片类型 3：因果チェックポイント個別質問カード
            if options.includeCheckpointCards {
                for cp in concept.checkpoints {
                    let cpFront = "<div class=\"kn-front\"><div class=\"kn-badge\">因果チェック ・ \(escapeHTML(cp.title))</div><h3>\(titleHTML)</h3><p>\(escapeHTML(cp.causalQuestion))</p></div>"
                    let keywordsHTML = cp.expectedKeywords.map { "<code>\(escapeHTML($0))</code>" }.joined(separator: " ")
                    let cpBack = "<p><strong>確認すべき鍵語：</strong>\(keywordsHTML)</p><br><p>\(escapeHTML(concept.coreThesis.isEmpty ? cp.title : concept.coreThesis))</p>"
                    rows.append(formatTSVRow(
                        front: cpFront,
                        back: cpBack,
                        deck: deckPath,
                        tags: ankiTags + " 種類::チェックポイント"
                    ))
                }
            }

            // 卡片类型 4：専門用語言い換えカード（直近の三眼診断結果より生成）
            if options.includeJargonCards, let suggestions = concept.lastReport?.jargonSuggestions {
                for sug in suggestions.prefix(6) {
                    let cleanKana = sug.readingKana.trimmingCharacters(in: .whitespacesAndNewlines)
                    let termRuby = cleanKana.isEmpty
                        ? escapeHTML(sug.term)
                        : "<ruby>\(escapeHTML(sug.term))<rt>\(escapeHTML(cleanKana))</rt></ruby>"
                    let jFront = "<div class=\"kn-front\"><div class=\"kn-badge\">用語翻訳チャレンジ</div><h3>\(termRuby)</h3><p>この専門用語をそのまま使わず、日常の言葉・例えで言い換えると？</p></div>"
                    let alts = sug.plainReplacements.joined(separator: " ／ ")
                    let jBack = "<p><strong>平易な言い換え：</strong>\(escapeHTML(alts))</p><br><p><strong>日常比喩ヒント：</strong>\(escapeHTML(sug.everydayAnalogyHint))</p>"
                    rows.append(formatTSVRow(
                        front: jFront,
                        back: jBack,
                        deck: deckPath,
                        tags: ankiTags + " 種類::用語翻訳"
                    ))
                }
            }
        }

        return rows.joined(separator: "\n") + "\n"
    }
}

// MARK: - 私有 TSV 转义与 HTML Ruby 转换

private extension AnkiTSVExporter {
    func renderTitleWithRuby(concept: ConceptUnit, ast: MarkdownDocumentAST) -> String {
        // 若正文中存在与标题完全一致的ルビ注音条目，优先自动渲染 `<ruby>`；否则附上 `rubyTitle`
        if let matched = ast.rubyAnnotations.first(where: { $0.baseText == concept.title }) {
            return "<ruby>\(escapeHTML(matched.baseText))<rp>(</rp><rt>\(escapeHTML(matched.readingText))</rt><rp>)</rp></ruby>"
        }
        if !concept.rubyTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "<ruby>\(escapeHTML(concept.title))<rp>(</rp><rt>\(escapeHTML(concept.rubyTitle))</rt><rp>)</rp></ruby>"
        }
        return escapeHTML(concept.title)
    }

    func renderDraftToCardHTML(ast: MarkdownDocumentAST, fallbackText: String) -> String {
        if ast.blocks.isEmpty {
            return escapeHTML(fallbackText)
        }
        let htmlBlocks = ast.blocks.compactMap { block -> String? in
            switch block {
            case .heading(_, _, _, _, let inlines, _):
                return "<strong>\(renderInlinesToHTML(inlines))</strong>"
            case .paragraph(_, let inlines, _):
                return "<p>\(renderInlinesToHTML(inlines))</p>"
            case .callout(_, let kind, let title, let children, _):
                let inner = children.map(\.plainVisibleText).joined(separator: "<br>")
                return "<blockquote><strong>[\(escapeHTML(kind.japaneseDefaultTitle))] \(escapeHTML(title))</strong><br>\(escapeHTML(inner))</blockquote>"
            case .blockquote(_, _, let children, _):
                return "<blockquote>\(escapeHTML(children.map(\.plainVisibleText).joined(separator: "<br>")))</blockquote>"
            case .list(_, _, let items, _):
                let lis = items.map { "<li>\(renderInlinesToHTML($0.inlines))</li>" }.joined()
                return "<ul>\(lis)</ul>"
            case .codeBlock(_, _, let code, _):
                return "<pre><code>\(escapeHTML(code))</code></pre>"
            default:
                let plain = block.plainVisibleText
                return plain.isEmpty ? nil : "<p>\(escapeHTML(plain))</p>"
            }
        }
        return htmlBlocks.joined()
    }

    func renderInlinesToHTML(_ inlines: [MarkdownInlineNode]) -> String {
        inlines.map { node -> String in
            switch node {
            case .text(let s, _):
                return escapeHTML(s)
            case .strong(let c, _):
                return "<strong>\(renderInlinesToHTML(c))</strong>"
            case .emphasis(let c, _):
                return "<em>\(renderInlinesToHTML(c))</em>"
            case .strongEmphasis(let c, _):
                return "<strong><em>\(renderInlinesToHTML(c))</em></strong>"
            case .strikethrough(let c, _):
                return "<del>\(renderInlinesToHTML(c))</del>"
            case .highlight(let c, _):
                return "<mark>\(renderInlinesToHTML(c))</mark>"
            case .inlineCode(let code, _):
                return "<code>\(escapeHTML(code))</code>"
            case .ruby(let base, let reading, _, _):
                return "<ruby>\(escapeHTML(base))<rp>(</rp><rt>\(escapeHTML(reading))</rt><rp>)</rp></ruby>"
            case .conceptLink(let title, let anchor, let aliasText, _):
                let display = aliasText ?? anchor.map { "\(title)#\($0)" } ?? title
                return "<b>[[\(escapeHTML(display))]]</b>"
            case .excerptAnchor(_, let chapter, let page, _, _):
                return page.map { "<small>（\(escapeHTML(chapter))・p.\($0)）</small>" } ?? "<small>（\(escapeHTML(chapter))）</small>"
            case .nestedTag(let tag, _, _):
                return "<code>\(escapeHTML(tag))</code>"
            case .link(let label, _, _, _):
                return escapeHTML(label)
            case .footnoteReference(let id, _):
                return "<sup>[\(escapeHTML(id))]</sup>"
            case .softBreak:
                return " "
            case .hardBreak:
                return "<br>"
            }
        }.joined()
    }

    func convertToAnkiTagString(concept: ConceptUnit, ast: MarkdownDocumentAST) -> String {
        let merged = DocumentFormattingSupport.mergedTags(
            conceptTags: concept.tags,
            astTags: ast.flatTags,
            disciplineTag: concept.discipline.rootTagPath
        )
        return merged.map { raw in
            let body = raw.hasPrefix("#") ? String(raw.dropFirst()) : raw
            return body
                .replacingOccurrences(of: "/", with: "::")
                .replacingOccurrences(of: " ", with: "_")
                .replacingOccurrences(of: "\t", with: "_")
        }.joined(separator: " ")
    }

    func formatTSVRow(front: String, back: String, deck: String, tags: String) -> String {
        [
            sanitizeTSVField(front),
            sanitizeTSVField(back),
            sanitizeTSVField(deck),
            sanitizeTSVField(tags)
        ].joined(separator: "\t")
    }

    func sanitizeTSVField(_ value: String) -> String {
        value
            .replacingOccurrences(of: "\t", with: "    ")
            .replacingOccurrences(of: "\r\n", with: "<br>")
            .replacingOccurrences(of: "\n", with: "<br>")
            .replacingOccurrences(of: "\r", with: "<br>")
    }

    func escapeHTML(_ text: String) -> String {
        DocumentFormattingSupport.escapeHTML(text)
    }
}
