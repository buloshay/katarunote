import Foundation

/// 【职责说明】：文档 Frontmatter 元数据块解析结果。
/// 【设计模式】：值对象 (Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MarkdownFrontmatter: Sendable, Hashable, Codable {
    /// 键值对字典。
    public let entries: [String: String]
    /// 保留源码声明顺序的键名列表。
    public let orderedKeys: [String]
    /// 源码区间。
    public let range: MarkdownSourceRange?

    public init(entries: [String: String], orderedKeys: [String], range: MarkdownSourceRange? = nil) {
        self.entries = entries
        self.orderedKeys = orderedKeys
        self.range = range
    }
}

/// 【职责说明】：标题大纲（TOC）节点模型，维护层级深度、锚点 Slug 与子标题结构。
/// 【设计模式】：组合模式节点 (Composite Tree Node)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MarkdownHeadingItem: Identifiable, Sendable, Hashable, Codable {
    public let id: UUID
    public let level: Int
    public let title: String
    public let slug: String
    public let inlines: [MarkdownInlineNode]
    public let range: MarkdownSourceRange
    public let parentId: UUID?
    public var childIds: [UUID]

    public init(
        id: UUID = UUID(),
        level: Int,
        title: String,
        slug: String,
        inlines: [MarkdownInlineNode],
        range: MarkdownSourceRange,
        parentId: UUID? = nil,
        childIds: [UUID] = []
    ) {
        self.id = id
        self.level = min(6, max(1, level))
        self.title = title
        self.slug = slug
        self.inlines = inlines
        self.range = range
        self.parentId = parentId
        self.childIds = childIds
    }
}

/// 【职责说明】：从笔记中提取的双向概念链接引用记录（`[[概念タイトル]]`）。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ConceptLinkReference: Identifiable, Sendable, Hashable, Codable {
    public let id: UUID
    public let targetTitle: String
    public let sectionAnchor: String?
    public let aliasText: String?
    public let contextSnippet: String
    public let range: MarkdownSourceRange

    /// 实际呈现在正文中的显示标题。
    public var displayTitle: String {
        if let alias = aliasText, !alias.isEmpty {
            return alias
        }
        if let section = sectionAnchor, !section.isEmpty {
            return "\(targetTitle)#\(section)"
        }
        return targetTitle
    }

    public init(
        id: UUID = UUID(),
        targetTitle: String,
        sectionAnchor: String?,
        aliasText: String?,
        contextSnippet: String,
        range: MarkdownSourceRange
    ) {
        self.id = id
        self.targetTitle = targetTitle
        self.sectionAnchor = sectionAnchor
        self.aliasText = aliasText
        self.contextSnippet = contextSnippet
        self.range = range
    }
}

/// 【职责说明】：从笔记中提取的原典摘录锚点记录（`@excerpt(章・ページ)`）。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ExcerptAnchorReference: Identifiable, Sendable, Hashable, Codable {
    public let id: UUID
    public let rawContent: String
    public let documentTitle: String?
    public let chapterLabel: String
    public let pageNumber: Int?
    public let contextSnippet: String
    public let range: MarkdownSourceRange

    public init(
        id: UUID = UUID(),
        rawContent: String,
        documentTitle: String?,
        chapterLabel: String,
        pageNumber: Int?,
        contextSnippet: String,
        range: MarkdownSourceRange
    ) {
        self.id = id
        self.rawContent = rawContent
        self.documentTitle = documentTitle
        self.chapterLabel = chapterLabel
        self.pageNumber = pageNumber
        self.contextSnippet = contextSnippet
        self.range = range
    }
}

/// 【职责说明】：Bear 风格嵌套标签树节点（例如 `#資格/応用情報` 拆解为树形层级）。
/// 【设计模式】：组合模式 (Composite Pattern)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct HierarchicalTagNode: Identifiable, Sendable, Hashable, Codable {
    public let id: UUID
    public let fullPath: String
    public let segmentName: String
    public let segments: [String]
    public let depth: Int
    public let occurrenceCount: Int
    public let ranges: [MarkdownSourceRange]
    public let children: [HierarchicalTagNode]

    public init(
        id: UUID = UUID(),
        fullPath: String,
        segmentName: String,
        segments: [String],
        depth: Int,
        occurrenceCount: Int,
        ranges: [MarkdownSourceRange],
        children: [HierarchicalTagNode] = []
    ) {
        self.id = id
        self.fullPath = fullPath
        self.segmentName = segmentName
        self.segments = segments
        self.depth = depth
        self.occurrenceCount = occurrenceCount
        self.ranges = ranges
        self.children = children
    }
}

/// 【职责说明】：学术提示块摘要条目（用于导出成绩单与知识要点面板）。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct AcademicCalloutSummary: Identifiable, Sendable, Hashable, Codable {
    public let id: UUID
    public let kind: MarkdownCalloutKind
    public let title: String
    public let bodyPlainText: String
    public let range: MarkdownSourceRange

    public init(
        id: UUID = UUID(),
        kind: MarkdownCalloutKind,
        title: String,
        bodyPlainText: String,
        range: MarkdownSourceRange
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.bodyPlainText = bodyPlainText
        self.range = range
    }
}

/// 【职责说明】：提取的高亮重点片段（`==重要箇所==`）。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct HighlightedPassage: Identifiable, Sendable, Hashable, Codable {
    public let id: UUID
    public let plainText: String
    public let range: MarkdownSourceRange

    public init(id: UUID = UUID(), plainText: String, range: MarkdownSourceRange) {
        self.id = id
        self.plainText = plainText
        self.range = range
    }
}

/// 【职责说明】：提取的日语ルビ注音条目（`漢字《ふりがな》`）。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RubyAnnotationEntry: Identifiable, Sendable, Hashable, Codable {
    public let id: UUID
    public let baseText: String
    public let readingText: String
    public let range: MarkdownSourceRange

    public init(id: UUID = UUID(), baseText: String, readingText: String, range: MarkdownSourceRange) {
        self.id = id
        self.baseText = baseText
        self.readingText = readingText
        self.range = range
    }
}

/// 【职责说明】：日本原稿用纸（400字詰め原稿用紙）及日语组版定量度量数据。
/// 【设计模式】：统计值对象 (Metrics Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct JapaneseManuscriptMetrics: Sendable, Hashable, Codable {
    /// 原始 Markdown 文本字符总数。
    public let rawCharacterCount: Int
    /// 剥离语法标记与注音读音后的可见日语正文字符数。
    public let visibleCharacterCount: Int
    /// 去除空白符与换行后的净字符数。
    public let characterCountWithoutSpaces: Int
    /// ルビ注音假名字符总数。
    public let rubyCharacterCount: Int
    /// 汉字字符数量。
    public let kanjiCount: Int
    /// 平假名字符数量。
    public let hiraganaCount: Int
    /// 片假名字符数量。
    public let katakanaCount: Int
    /// 纯字数除以 400 的换算原稿纸小数页数（例：`1.35`）。
    public let genkoyoshiSheetsDecimal: Double
    /// 向上取整的 400 字原稿纸张数。
    public let genkoyoshiPages400Ceil: Int
    /// 考虑段落换行与禁则处理（20字×20行）的真实原稿纸张数。
    public let genkoyoshiExactGridSheets: Int
    /// 最后一张原稿纸的格子填充率（0.0 ~ 1.0）。
    public let genkoyoshiLastSheetOccupancy: Double
    /// 预计默读耗时（秒，按日语 550 字/分）。
    public let estimatedSilentReadingSeconds: Int
    /// 预计口述讲解耗时（秒，按 320 摩尔/分近似估算）。
    public let estimatedOralPitchSeconds: Int
    /// 段落数。
    public let paragraphCount: Int
    /// 句子数（按 `。！？` 切分）。
    public let sentenceCount: Int
    /// 标题数。
    public let headingCount: Int
    /// 代码块数。
    public let codeBlockCount: Int
    /// 列表项数。
    public let listItemCount: Int
    /// 学术提示块数。
    public let calloutCount: Int

    public static let empty = JapaneseManuscriptMetrics(
        rawCharacterCount: 0,
        visibleCharacterCount: 0,
        characterCountWithoutSpaces: 0,
        rubyCharacterCount: 0,
        kanjiCount: 0,
        hiraganaCount: 0,
        katakanaCount: 0,
        genkoyoshiSheetsDecimal: 0,
        genkoyoshiPages400Ceil: 0,
        genkoyoshiExactGridSheets: 0,
        genkoyoshiLastSheetOccupancy: 0,
        estimatedSilentReadingSeconds: 0,
        estimatedOralPitchSeconds: 0,
        paragraphCount: 0,
        sentenceCount: 0,
        headingCount: 0,
        codeBlockCount: 0,
        listItemCount: 0,
        calloutCount: 0
    )

    public init(
        rawCharacterCount: Int,
        visibleCharacterCount: Int,
        characterCountWithoutSpaces: Int,
        rubyCharacterCount: Int,
        kanjiCount: Int,
        hiraganaCount: Int,
        katakanaCount: Int,
        genkoyoshiSheetsDecimal: Double,
        genkoyoshiPages400Ceil: Int,
        genkoyoshiExactGridSheets: Int,
        genkoyoshiLastSheetOccupancy: Double,
        estimatedSilentReadingSeconds: Int,
        estimatedOralPitchSeconds: Int,
        paragraphCount: Int,
        sentenceCount: Int,
        headingCount: Int,
        codeBlockCount: Int,
        listItemCount: Int,
        calloutCount: Int
    ) {
        self.rawCharacterCount = rawCharacterCount
        self.visibleCharacterCount = visibleCharacterCount
        self.characterCountWithoutSpaces = characterCountWithoutSpaces
        self.rubyCharacterCount = rubyCharacterCount
        self.kanjiCount = kanjiCount
        self.hiraganaCount = hiraganaCount
        self.katakanaCount = katakanaCount
        self.genkoyoshiSheetsDecimal = genkoyoshiSheetsDecimal
        self.genkoyoshiPages400Ceil = genkoyoshiPages400Ceil
        self.genkoyoshiExactGridSheets = genkoyoshiExactGridSheets
        self.genkoyoshiLastSheetOccupancy = genkoyoshiLastSheetOccupancy
        self.estimatedSilentReadingSeconds = estimatedSilentReadingSeconds
        self.estimatedOralPitchSeconds = estimatedOralPitchSeconds
        self.paragraphCount = paragraphCount
        self.sentenceCount = sentenceCount
        self.headingCount = headingCount
        self.codeBlockCount = codeBlockCount
        self.listItemCount = listItemCount
        self.calloutCount = calloutCount
    }

    /// 格式化为地道日语原稿纸计数文案（例：`400字詰め原稿用紙 1.4枚（実組版 2枚・548字）`）。
    public var japaneseSummaryLabel: String {
        let formattedDecimal = String(format: "%.1f", genkoyoshiSheetsDecimal)
        return "400字詰め原稿用紙 \(formattedDecimal)枚（組版 \(genkoyoshiExactGridSheets)枚・\(characterCountWithoutSpaces)字）"
    }
}

/// 【职责说明】：列表样式枚举。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum MarkdownListStyle: Sendable, Hashable, Codable {
    case unordered
    case ordered(startNumber: Int)
    case task
}

/// 【职责说明】：列表条目抽象语法树节点。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MarkdownListItemNode: Identifiable, Sendable, Hashable, Codable {
    public let id: UUID
    public let indent: Int
    public let orderNumber: Int?
    public let isTask: Bool
    public let isChecked: Bool
    public let inlines: [MarkdownInlineNode]
    public let range: MarkdownSourceRange

    public init(
        id: UUID = UUID(),
        indent: Int,
        orderNumber: Int? = nil,
        isTask: Bool = false,
        isChecked: Bool = false,
        inlines: [MarkdownInlineNode],
        range: MarkdownSourceRange
    ) {
        self.id = id
        self.indent = indent
        self.orderNumber = orderNumber
        self.isTask = isTask
        self.isChecked = isChecked
        self.inlines = inlines
        self.range = range
    }
}

/// 【职责说明】：Markdown 表格单元格节点。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MarkdownTableCellNode: Identifiable, Sendable, Hashable, Codable {
    public let id: UUID
    public let rawText: String
    public let inlines: [MarkdownInlineNode]
    public let alignment: MarkdownTableAlignment

    public init(
        id: UUID = UUID(),
        rawText: String,
        inlines: [MarkdownInlineNode],
        alignment: MarkdownTableAlignment
    ) {
        self.id = id
        self.rawText = rawText
        self.inlines = inlines
        self.alignment = alignment
    }
}

/// 【职责说明】：不可变行内 AST 节点枚举。
/// 【设计模式】：组合模式叶子/分支节点 (AST Inline Node)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum MarkdownInlineNode: Sendable, Hashable, Codable {
    case text(String, range: MarkdownSourceRange)
    case strong([MarkdownInlineNode], range: MarkdownSourceRange)
    case emphasis([MarkdownInlineNode], range: MarkdownSourceRange)
    case strongEmphasis([MarkdownInlineNode], range: MarkdownSourceRange)
    case strikethrough([MarkdownInlineNode], range: MarkdownSourceRange)
    case highlight([MarkdownInlineNode], range: MarkdownSourceRange)
    case inlineCode(String, range: MarkdownSourceRange)
    case ruby(base: String, reading: String, hasExplicitBar: Bool, range: MarkdownSourceRange)
    case conceptLink(targetTitle: String, sectionAnchor: String?, aliasText: String?, range: MarkdownSourceRange)
    case excerptAnchor(documentTitle: String?, chapterLabel: String, pageNumber: Int?, rawContent: String, range: MarkdownSourceRange)
    case nestedTag(fullTag: String, segments: [String], range: MarkdownSourceRange)
    case link(label: String, destination: String, isImage: Bool, range: MarkdownSourceRange)
    case footnoteReference(identifier: String, range: MarkdownSourceRange)
    case softBreak(range: MarkdownSourceRange)
    case hardBreak(range: MarkdownSourceRange)

    /// 提取该行内节点及其子节点的纯可见日语文本（排除注音假名与语法定界符）。
    ///
    /// 【业务意图】：用于原稿纸字数统计、TOC 标题生成以及纯文本摘要提取。
    /// 【边界条件】：ルビ只保留基底汉字 `base` 以防止双倍字数统计；图片保留替代文本。
    /// 【副作用说明】：纯递归函数无副作用。
    public var plainVisibleText: String {
        switch self {
        case .text(let value, _):
            return value
        case .strong(let children, _),
             .emphasis(let children, _),
             .strongEmphasis(let children, _),
             .strikethrough(let children, _),
             .highlight(let children, _):
            return children.map(\.plainVisibleText).joined()
        case .inlineCode(let code, _):
            return code
        case .ruby(let base, _, _, _):
            return base
        case .conceptLink(let title, let anchor, let aliasText, _):
            if let aliasText, !aliasText.isEmpty { return aliasText }
            if let anchor, !anchor.isEmpty { return "\(title)#\(anchor)" }
            return title
        case .excerptAnchor(_, let chapter, let page, _, _):
            if let page { return "[\(chapter)・p.\(page)]" }
            return "[\(chapter)]"
        case .nestedTag(let fullTag, _, _):
            return fullTag
        case .link(let label, _, _, _):
            return label
        case .footnoteReference(let identifier, _):
            return "[\(identifier)]"
        case .softBreak:
            return ""
        case .hardBreak:
            return "\n"
        }
    }
}

/// 【职责说明】：不可变块级 AST 节点枚举。
/// 【设计模式】：组合模式块节点 (AST Block Node)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum MarkdownBlockNode: Identifiable, Sendable, Hashable, Codable {
    case heading(id: UUID, level: Int, title: String, slug: String, inlines: [MarkdownInlineNode], range: MarkdownSourceRange)
    case paragraph(id: UUID, inlines: [MarkdownInlineNode], range: MarkdownSourceRange)
    case callout(id: UUID, kind: MarkdownCalloutKind, title: String, children: [MarkdownBlockNode], range: MarkdownSourceRange)
    case blockquote(id: UUID, depth: Int, children: [MarkdownBlockNode], range: MarkdownSourceRange)
    case list(id: UUID, style: MarkdownListStyle, items: [MarkdownListItemNode], range: MarkdownSourceRange)
    case codeBlock(id: UUID, language: String, code: String, range: MarkdownSourceRange)
    case table(id: UUID, headers: [MarkdownTableCellNode], alignments: [MarkdownTableAlignment], rows: [[MarkdownTableCellNode]], range: MarkdownSourceRange)
    case thematicBreak(id: UUID, range: MarkdownSourceRange)
    case footnoteDefinition(id: UUID, identifier: String, inlines: [MarkdownInlineNode], range: MarkdownSourceRange)

    public var id: UUID {
        switch self {
        case .heading(let id, _, _, _, _, _),
             .paragraph(let id, _, _),
             .callout(let id, _, _, _, _),
             .blockquote(let id, _, _, _),
             .list(let id, _, _, _),
             .codeBlock(let id, _, _, _),
             .table(let id, _, _, _, _),
             .thematicBreak(let id, _),
             .footnoteDefinition(let id, _, _, _):
            return id
        }
    }

    /// 块级节点在原文中的区间范围。
    public var sourceRange: MarkdownSourceRange {
        switch self {
        case .heading(_, _, _, _, _, let range),
             .paragraph(_, _, let range),
             .callout(_, _, _, _, let range),
             .blockquote(_, _, _, let range),
             .list(_, _, _, let range),
             .codeBlock(_, _, _, let range),
             .table(_, _, _, _, let range),
             .thematicBreak(_, let range),
             .footnoteDefinition(_, _, _, let range):
            return range
        }
    }

    /// 递归提取该块级节点的所有可见文本。
    public var plainVisibleText: String {
        switch self {
        case .heading(_, _, let title, _, _, _):
            return title
        case .paragraph(_, let inlines, _):
            return inlines.map(\.plainVisibleText).joined()
        case .callout(_, _, let title, let children, _):
            let childText = children.map(\.plainVisibleText).joined(separator: "\n")
            return childText.isEmpty ? title : "\(title)\n\(childText)"
        case .blockquote(_, _, let children, _):
            return children.map(\.plainVisibleText).joined(separator: "\n")
        case .list(_, _, let items, _):
            return items.map { $0.inlines.map(\.plainVisibleText).joined() }.joined(separator: "\n")
        case .codeBlock(_, _, let code, _):
            return code
        case .table(_, let headers, _, let rows, _):
            let headerLine = headers.map { $0.inlines.map(\.plainVisibleText).joined() }.joined(separator: " | ")
            let rowLines = rows.map { row in
                row.map { $0.inlines.map(\.plainVisibleText).joined() }.joined(separator: " | ")
            }
            return ([headerLine] + rowLines).joined(separator: "\n")
        case .thematicBreak:
            return ""
        case .footnoteDefinition(_, let identifier, let inlines, _):
            return "[\(identifier)]: " + inlines.map(\.plainVisibleText).joined()
        }
    }
}

/// 【职责说明】：整篇日语笔记解析后生成的不可变 AST 根聚合与知识索引摘要。
/// 【设计模式】：不可变聚合树 (Immutable AST Root)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约。
public struct MarkdownDocumentAST: Sendable, Hashable, Codable {
    public let sourceMarkdown: String
    public let frontmatter: MarkdownFrontmatter?
    public let blocks: [MarkdownBlockNode]
    public let tableOfContents: [MarkdownHeadingItem]
    public let outgoingConceptLinks: [ConceptLinkReference]
    public let uniqueLinkedConceptTitles: [String]
    public let excerptAnchors: [ExcerptAnchorReference]
    public let flatTags: [String]
    public let tagTree: [HierarchicalTagNode]
    public let calloutBlocks: [AcademicCalloutSummary]
    public let highlights: [HighlightedPassage]
    public let rubyAnnotations: [RubyAnnotationEntry]
    public let manuscriptMetrics: JapaneseManuscriptMetrics
    public let plainTextSummary: String
    public let diagnostics: [MarkdownLexerDiagnostic]

    public init(
        sourceMarkdown: String,
        frontmatter: MarkdownFrontmatter?,
        blocks: [MarkdownBlockNode],
        tableOfContents: [MarkdownHeadingItem],
        outgoingConceptLinks: [ConceptLinkReference],
        uniqueLinkedConceptTitles: [String],
        excerptAnchors: [ExcerptAnchorReference],
        flatTags: [String],
        tagTree: [HierarchicalTagNode],
        calloutBlocks: [AcademicCalloutSummary],
        highlights: [HighlightedPassage],
        rubyAnnotations: [RubyAnnotationEntry],
        manuscriptMetrics: JapaneseManuscriptMetrics,
        plainTextSummary: String,
        diagnostics: [MarkdownLexerDiagnostic]
    ) {
        self.sourceMarkdown = sourceMarkdown
        self.frontmatter = frontmatter
        self.blocks = blocks
        self.tableOfContents = tableOfContents
        self.outgoingConceptLinks = outgoingConceptLinks
        self.uniqueLinkedConceptTitles = uniqueLinkedConceptTitles
        self.excerptAnchors = excerptAnchors
        self.flatTags = flatTags
        self.tagTree = tagTree
        self.calloutBlocks = calloutBlocks
        self.highlights = highlights
        self.rubyAnnotations = rubyAnnotations
        self.manuscriptMetrics = manuscriptMetrics
        self.plainTextSummary = plainTextSummary
        self.diagnostics = diagnostics
    }
}

/// 【职责说明】：Markdown AST 解析器接口（对应架构宪章 `IMarkdownAstParser`）。
/// 【设计模式】：策略模式接口 (Strategy Interface)。
/// 【设计原则】：遵循接口隔离原则(ISP)与依赖倒置原则(DIP)。
public protocol IMarkdownAstParser: Sendable {
    /// 将原始日语 Markdown 文本解析为不可变 AST 语法树，并同步计算大纲、双链、摘录、标签树与原稿用纸页数。
    ///
    /// 【业务意图】：一次解析供高亮渲染、图谱自动建链、HTML/PDF/Anki 导出和写作指标卡片共用。
    /// 【边界条件】：空字符串返回合法空 AST 与全零度量；嵌套不规范的格式符号回退为文本而不抛出异常。
    /// 【副作用说明】：纯函数无副作用。
    func parse(_ markdown: String) -> MarkdownDocumentAST
}

/// 【职责说明】：日语知识笔记不可变 AST 解析器实现，内建 20×20 原稿用纸模拟器与嵌套标签树构造器。
/// 【设计模式】：递归下降解析器 + 算符栈行内归约 (Recursive Descent + Delimiter Stack)。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)，通过注入 `IJapaneseMarkdownLexer` 完成词法扫描。
public struct JapaneseMarkdownAstParser: IMarkdownAstParser {
    private let lexer: IJapaneseMarkdownLexer

    public init(lexer: IJapaneseMarkdownLexer = JapaneseMarkdownLexer()) {
        self.lexer = lexer
    }

    /// 解析完整日语 Markdown 笔记为结构化 AST。
    ///
    /// 【业务意图】：构建完整语义树并提取 TOC、双链、原典摘录、Bear 嵌套标签树、高亮片段与 400 字原稿纸张数。
    /// 【边界条件】：能安全处理混合 CRLF、连续空行、未闭合強調符与空代码块。
    /// 【副作用说明】：纯函数无副作用。
    public func parse(_ markdown: String) -> MarkdownDocumentAST {
        guard !markdown.isEmpty else {
            return MarkdownDocumentAST(
                sourceMarkdown: markdown,
                frontmatter: nil,
                blocks: [],
                tableOfContents: [],
                outgoingConceptLinks: [],
                uniqueLinkedConceptTitles: [],
                excerptAnchors: [],
                flatTags: [],
                tagTree: [],
                calloutBlocks: [],
                highlights: [],
                rubyAnnotations: [],
                manuscriptMetrics: .empty,
                plainTextSummary: "",
                diagnostics: []
            )
        }

        let lexResult = lexer.tokenize(markdown)
        var diagnostics = lexResult.diagnostics
        let tokens = lexResult.tokens
        var cursor = 0

        // 1. 提取 Frontmatter
        let frontmatter = parseFrontmatterIfPresent(tokens: tokens, cursor: &cursor)

        // 2. 块级递归下降解析
        var blocks: [MarkdownBlockNode] = []
        while cursor < tokens.count {
            if case .blankLine = tokens[cursor].kind {
                cursor += 1
                continue
            }
            if let block = parseNextBlock(tokens: tokens, cursor: &cursor, diagnostics: &diagnostics) {
                blocks.append(block)
            } else {
                cursor += 1
            }
        }

        // 3. AST 后置语义索引提取（TOC、双链、摘录、标签树、提示块、高亮、ルビ、原稿纸统计）
        let extraction = extractSemanticIndexes(from: blocks, rawMarkdown: markdown)

        return MarkdownDocumentAST(
            sourceMarkdown: markdown,
            frontmatter: frontmatter,
            blocks: blocks,
            tableOfContents: extraction.toc,
            outgoingConceptLinks: extraction.conceptLinks,
            uniqueLinkedConceptTitles: extraction.uniqueConceptTitles,
            excerptAnchors: extraction.excerpts,
            flatTags: extraction.flatTags,
            tagTree: extraction.tagTree,
            calloutBlocks: extraction.callouts,
            highlights: extraction.highlights,
            rubyAnnotations: extraction.rubies,
            manuscriptMetrics: extraction.metrics,
            plainTextSummary: extraction.plainSummary,
            diagnostics: diagnostics
        )
    }
}

// MARK: - 私有块级解析逻辑

private extension JapaneseMarkdownAstParser {
    func parseFrontmatterIfPresent(tokens: [MarkdownToken], cursor: inout Int) -> MarkdownFrontmatter? {
        guard cursor < tokens.count, case .frontmatterFence = tokens[cursor].kind else {
            return nil
        }
        let startRange = tokens[cursor].range
        cursor += 1
        var entries: [String: String] = [:]
        var orderedKeys: [String] = []
        var endRange = startRange

        while cursor < tokens.count {
            let token = tokens[cursor]
            switch token.kind {
            case .frontmatterFence:
                endRange = token.range
                cursor += 1
                let mergedRange = mergeRanges(startRange, endRange)
                return MarkdownFrontmatter(entries: entries, orderedKeys: orderedKeys, range: mergedRange)
            case .frontmatterEntry(let key, let value):
                if !key.isEmpty {
                    if entries[key] == nil {
                        orderedKeys.append(key)
                    }
                    entries[key] = value
                }
                endRange = token.range
                cursor += 1
            default:
                cursor += 1
            }
        }
        let mergedRange = mergeRanges(startRange, endRange)
        return MarkdownFrontmatter(entries: entries, orderedKeys: orderedKeys, range: mergedRange)
    }

    func parseNextBlock(
        tokens: [MarkdownToken],
        cursor: inout Int,
        diagnostics: inout [MarkdownLexerDiagnostic]
    ) -> MarkdownBlockNode? {
        guard cursor < tokens.count else { return nil }
        let current = tokens[cursor]

        switch current.kind {
        case .heading(let level, _):
            return parseHeadingBlock(tokens: tokens, cursor: &cursor, level: level, diagnostics: &diagnostics)

        case .thematicBreak:
            cursor += 1
            return .thematicBreak(id: UUID(), range: current.range)

        case .codeFenceOpen(let language, _, _):
            return parseFencedCodeBlock(tokens: tokens, cursor: &cursor, language: language)

        case .blockquotePrefix:
            return parseQuoteOrCalloutBlock(tokens: tokens, cursor: &cursor, diagnostics: &diagnostics)

        case .unorderedListMarker, .orderedListMarker, .taskListMarker:
            return parseListBlock(tokens: tokens, cursor: &cursor, diagnostics: &diagnostics)

        case .tableRow:
            return parseTableBlock(tokens: tokens, cursor: &cursor, diagnostics: &diagnostics)

        case .footnoteDefinitionPrefix(let identifier):
            return parseFootnoteDefinitionBlock(tokens: tokens, cursor: &cursor, identifier: identifier, diagnostics: &diagnostics)

        case .blankLine:
            cursor += 1
            return nil

        default:
            return parseParagraphBlock(tokens: tokens, cursor: &cursor, diagnostics: &diagnostics)
        }
    }

    func parseHeadingBlock(
        tokens: [MarkdownToken],
        cursor: inout Int,
        level: Int,
        diagnostics: inout [MarkdownLexerDiagnostic]
    ) -> MarkdownBlockNode {
        let startToken = tokens[cursor]
        cursor += 1
        var lineTokens: [MarkdownToken] = []
        var endRange = startToken.range

        while cursor < tokens.count {
            let tok = tokens[cursor]
            if case .softLineBreak = tok.kind {
                cursor += 1
                break
            }
            if case .hardLineBreak = tok.kind {
                cursor += 1
                break
            }
            if case .blankLine = tok.kind {
                break
            }
            if isBlockBoundaryToken(tok.kind) {
                break
            }
            lineTokens.append(tok)
            endRange = tok.range
            cursor += 1
        }

        let inlines = resolveInlineTokens(lineTokens, diagnostics: &diagnostics)
        let title = inlines.map(\.plainVisibleText).joined().trimmingCharacters(in: .whitespaces)
        let slug = makeSlug(from: title)
        return .heading(
            id: UUID(),
            level: level,
            title: title,
            slug: slug,
            inlines: inlines,
            range: mergeRanges(startToken.range, endRange)
        )
    }

    func parseFencedCodeBlock(
        tokens: [MarkdownToken],
        cursor: inout Int,
        language: String
    ) -> MarkdownBlockNode {
        let startRange = tokens[cursor].range
        var endRange = startRange
        cursor += 1
        var lines: [String] = []

        while cursor < tokens.count {
            let tok = tokens[cursor]
            switch tok.kind {
            case .codeBlockLine(let text):
                lines.append(text)
                endRange = tok.range
                cursor += 1
            case .codeFenceClose:
                endRange = tok.range
                cursor += 1
                return .codeBlock(
                    id: UUID(),
                    language: language,
                    code: lines.joined(separator: "\n"),
                    range: mergeRanges(startRange, endRange)
                )
            default:
                return .codeBlock(
                    id: UUID(),
                    language: language,
                    code: lines.joined(separator: "\n"),
                    range: mergeRanges(startRange, endRange)
                )
            }
        }
        return .codeBlock(
            id: UUID(),
            language: language,
            code: lines.joined(separator: "\n"),
            range: mergeRanges(startRange, endRange)
        )
    }

    func parseQuoteOrCalloutBlock(
        tokens: [MarkdownToken],
        cursor: inout Int,
        diagnostics: inout [MarkdownLexerDiagnostic]
    ) -> MarkdownBlockNode {
        let startRange = tokens[cursor].range
        var endRange = startRange
        var firstDepth = 1
        if case let .blockquotePrefix(depth) = tokens[cursor].kind {
            firstDepth = depth
        }

        var calloutKind: MarkdownCalloutKind?
        var calloutTitle = ""
        var innerSegments: [[MarkdownToken]] = []
        var firstLine = true

        while cursor < tokens.count {
            guard case .blockquotePrefix = tokens[cursor].kind else { break }
            endRange = tokens[cursor].range
            cursor += 1

            if firstLine, cursor < tokens.count, case let .calloutHeader(kind, customTitle) = tokens[cursor].kind {
                calloutKind = kind
                calloutTitle = customTitle.isEmpty ? kind.japaneseDefaultTitle : customTitle
                endRange = tokens[cursor].range
                cursor += 1
                if cursor < tokens.count, isLineBreakToken(tokens[cursor].kind) {
                    cursor += 1
                }
                firstLine = false
                continue
            }
            firstLine = false

            var lineInlines: [MarkdownToken] = []
            while cursor < tokens.count {
                let tok = tokens[cursor]
                if isLineBreakToken(tok.kind) {
                    cursor += 1
                    break
                }
                if case .blankLine = tok.kind {
                    break
                }
                lineInlines.append(tok)
                endRange = tok.range
                cursor += 1
            }
            innerSegments.append(lineInlines)
        }

        // 将引用内部连续非空行群组转为段落/列表子节点
        var childBlocks: [MarkdownBlockNode] = []
        var currentParaTokens: [MarkdownToken] = []

        func flushChildParagraph() {
            guard !currentParaTokens.isEmpty else { return }
            let firstRange = currentParaTokens.first?.range ?? startRange
            let lastRange = currentParaTokens.last?.range ?? endRange
            let inlines = resolveInlineTokens(currentParaTokens, diagnostics: &diagnostics)
            childBlocks.append(.paragraph(id: UUID(), inlines: inlines, range: mergeRanges(firstRange, lastRange)))
            currentParaTokens.removeAll()
        }

        for lineToks in innerSegments {
            if lineToks.isEmpty {
                flushChildParagraph()
            } else {
                if !currentParaTokens.isEmpty, let lastRange = currentParaTokens.last?.range {
                    currentParaTokens.append(MarkdownToken(kind: .softLineBreak, range: lastRange, rawLexeme: "\n"))
                }
                currentParaTokens.append(contentsOf: lineToks)
            }
        }
        flushChildParagraph()

        let fullRange = mergeRanges(startRange, endRange)
        if let kind = calloutKind {
            return .callout(id: UUID(), kind: kind, title: calloutTitle, children: childBlocks, range: fullRange)
        } else {
            return .blockquote(id: UUID(), depth: firstDepth, children: childBlocks, range: fullRange)
        }
    }

    func parseListBlock(
        tokens: [MarkdownToken],
        cursor: inout Int,
        diagnostics: inout [MarkdownLexerDiagnostic]
    ) -> MarkdownBlockNode {
        let startRange = tokens[cursor].range
        var endRange = startRange
        var style: MarkdownListStyle = .unordered
        var items: [MarkdownListItemNode] = []

        switch tokens[cursor].kind {
        case .orderedListMarker(_, let num, _):
            style = .ordered(startNumber: num)
        case .taskListMarker:
            style = .task
        default:
            style = .unordered
        }

        while cursor < tokens.count {
            let marker = tokens[cursor]
            let indent: Int
            var orderNumber: Int?
            var isTask = false
            var isChecked = false

            switch marker.kind {
            case .unorderedListMarker(let ind, _):
                indent = ind
            case .orderedListMarker(let ind, let num, _):
                indent = ind
                orderNumber = num
            case .taskListMarker(let ind, let checked):
                indent = ind
                isTask = true
                isChecked = checked
            default:
                return .list(id: UUID(), style: style, items: items, range: mergeRanges(startRange, endRange))
            }

            let itemStart = marker.range
            var itemEnd = itemStart
            cursor += 1

            var itemTokens: [MarkdownToken] = []
            while cursor < tokens.count {
                let tok = tokens[cursor]
                if isLineBreakToken(tok.kind) {
                    cursor += 1
                    break
                }
                if case .blankLine = tok.kind {
                    break
                }
                if isBlockBoundaryToken(tok.kind) {
                    break
                }
                itemTokens.append(tok)
                itemEnd = tok.range
                cursor += 1
            }

            let inlines = resolveInlineTokens(itemTokens, diagnostics: &diagnostics)
            items.append(MarkdownListItemNode(
                indent: indent,
                orderNumber: orderNumber,
                isTask: isTask,
                isChecked: isChecked,
                inlines: inlines,
                range: mergeRanges(itemStart, itemEnd)
            ))
            endRange = itemEnd
        }

        return .list(id: UUID(), style: style, items: items, range: mergeRanges(startRange, endRange))
    }

    func parseTableBlock(
        tokens: [MarkdownToken],
        cursor: inout Int,
        diagnostics: inout [MarkdownLexerDiagnostic]
    ) -> MarkdownBlockNode? {
        guard case let .tableRow(headerCells, isFirstDelim, _) = tokens[cursor].kind else { return nil }
        let startRange = tokens[cursor].range
        var endRange = startRange
        cursor += 1

        // 下一行若为分隔符行，则确认为标准 GFM 表格；否则回退为段落文本
        var alignments: [MarkdownTableAlignment] = Array(repeating: .natural, count: headerCells.count)
        var hasDelimiterRow = false

        if !isFirstDelim, cursor < tokens.count,
           case let .tableRow(_, isDelim, parsedAlignments) = tokens[cursor].kind, isDelim {
            hasDelimiterRow = true
            alignments = parsedAlignments
            endRange = tokens[cursor].range
            cursor += 1
        }

        guard hasDelimiterRow else {
            // 仅有一行含管道符且无表头分隔线，按普通文本行内解析输出为段落
            let inlineTokens = lexer.tokenizeInlineSegment(
                tokens[cursor - 1].rawLexeme,
                lineNumber: startRange.startLine,
                baseColumn: startRange.startColumn,
                baseUTF16Offset: startRange.utf16Start,
                diagnostics: &diagnostics
            )
            let inlines = resolveInlineTokens(inlineTokens, diagnostics: &diagnostics)
            return .paragraph(id: UUID(), inlines: inlines, range: startRange)
        }

        let headerNodes: [MarkdownTableCellNode] = headerCells.enumerated().map { idx, rawCell in
            let align = idx < alignments.count ? alignments[idx] : .natural
            let cellInlines = parseStandaloneInline(rawCell, lineNumber: startRange.startLine, diagnostics: &diagnostics)
            return MarkdownTableCellNode(rawText: rawCell, inlines: cellInlines, alignment: align)
        }

        var bodyRows: [[MarkdownTableCellNode]] = []
        while cursor < tokens.count {
            guard case let .tableRow(rowCells, isDelim, _) = tokens[cursor].kind, !isDelim else {
                break
            }
            let rowRange = tokens[cursor].range
            endRange = rowRange
            cursor += 1
            let rowNodes: [MarkdownTableCellNode] = (0..<headerCells.count).map { colIdx in
                let rawCell = colIdx < rowCells.count ? rowCells[colIdx] : ""
                let align = colIdx < alignments.count ? alignments[colIdx] : .natural
                let cellInlines = parseStandaloneInline(rawCell, lineNumber: rowRange.startLine, diagnostics: &diagnostics)
                return MarkdownTableCellNode(rawText: rawCell, inlines: cellInlines, alignment: align)
            }
            bodyRows.append(rowNodes)
        }

        return .table(
            id: UUID(),
            headers: headerNodes,
            alignments: alignments,
            rows: bodyRows,
            range: mergeRanges(startRange, endRange)
        )
    }

    func parseFootnoteDefinitionBlock(
        tokens: [MarkdownToken],
        cursor: inout Int,
        identifier: String,
        diagnostics: inout [MarkdownLexerDiagnostic]
    ) -> MarkdownBlockNode {
        let startRange = tokens[cursor].range
        var endRange = startRange
        cursor += 1
        var lineTokens: [MarkdownToken] = []

        while cursor < tokens.count {
            let tok = tokens[cursor]
            if isLineBreakToken(tok.kind) {
                cursor += 1
                break
            }
            if case .blankLine = tok.kind {
                break
            }
            lineTokens.append(tok)
            endRange = tok.range
            cursor += 1
        }
        let inlines = resolveInlineTokens(lineTokens, diagnostics: &diagnostics)
        return .footnoteDefinition(
            id: UUID(),
            identifier: identifier,
            inlines: inlines,
            range: mergeRanges(startRange, endRange)
        )
    }

    func parseParagraphBlock(
        tokens: [MarkdownToken],
        cursor: inout Int,
        diagnostics: inout [MarkdownLexerDiagnostic]
    ) -> MarkdownBlockNode {
        let startRange = tokens[cursor].range
        var endRange = startRange
        var gathered: [MarkdownToken] = []

        while cursor < tokens.count {
            let tok = tokens[cursor]
            if case .blankLine = tok.kind {
                break
            }
            if isBlockBoundaryToken(tok.kind) {
                break
            }
            gathered.append(tok)
            endRange = tok.range
            cursor += 1
        }

        // 移除段落末尾多余的软换行
        if let last = gathered.last, case .softLineBreak = last.kind {
            gathered.removeLast()
        }

        let inlines = resolveInlineTokens(gathered, diagnostics: &diagnostics)
        return .paragraph(id: UUID(), inlines: inlines, range: mergeRanges(startRange, endRange))
    }

    func parseStandaloneInline(
        _ rawText: String,
        lineNumber: Int,
        diagnostics: inout [MarkdownLexerDiagnostic]
    ) -> [MarkdownInlineNode] {
        let toks = lexer.tokenizeInlineSegment(
            rawText,
            lineNumber: lineNumber,
            baseColumn: 1,
            baseUTF16Offset: 0,
            diagnostics: &diagnostics
        )
        return resolveInlineTokens(toks, diagnostics: &diagnostics)
    }

    func isBlockBoundaryToken(_ kind: MarkdownTokenKind) -> Bool {
        switch kind {
        case .frontmatterFence,
             .frontmatterEntry,
             .heading,
             .thematicBreak,
             .codeFenceOpen,
             .codeBlockLine,
             .codeFenceClose,
             .blockquotePrefix,
             .calloutHeader,
             .unorderedListMarker,
             .orderedListMarker,
             .taskListMarker,
             .tableRow,
             .footnoteDefinitionPrefix:
            return true
        default:
            return false
        }
    }

    func isLineBreakToken(_ kind: MarkdownTokenKind) -> Bool {
        switch kind {
        case .softLineBreak, .hardLineBreak:
            return true
        default:
            return false
        }
    }
}

// MARK: - 私有行内算符匹配与 AST 构建

private extension JapaneseMarkdownAstParser {
    /// 【职责说明】：行内定界符算符栈匹配标记。
    /// 【设计模式】：值描述符。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    enum DelimiterTag: Equatable {
        case strong(marker: String)
        case emphasis(marker: String)
        case strongEmphasis(marker: String)
        case strikethrough
        case highlight

        var rawDelimiter: String {
            switch self {
            case .strong(let m), .emphasis(let m), .strongEmphasis(let m): return m
            case .strikethrough: return "~~"
            case .highlight: return "=="
            }
        }
    }

    /// 【职责说明】：记录待归约闭合的起始定界符栈帧。
    /// 【设计模式】：栈帧值对象。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    struct OpenDelimiterEntry {
        let tag: DelimiterTag
        let outputIndex: Int
        let range: MarkdownSourceRange
    }

    /// 使用定界符匹配栈将线性行内 Token 归约为嵌套行内 AST 节点。
    func resolveInlineTokens(
        _ tokens: [MarkdownToken],
        diagnostics: inout [MarkdownLexerDiagnostic]
    ) -> [MarkdownInlineNode] {
        /// 【职责说明】：表达行内定界符消解栈中的中间项（已归约节点或待配对定界符）。
        /// 【设计模式】：和类型 / 栈状态元素 (Algebraic Sum Type)。
        /// 【设计原则】：遵循单一职责原则(SRP)，将未闭合标记平滑退化为普通文本而不回溯重扫。
        enum StackItem {
            case node(MarkdownInlineNode)
            case pendingDelimiter(DelimiterTag, MarkdownSourceRange)
        }

        var items: [StackItem] = []
        var openStack: [OpenDelimiterEntry] = []

        func flushDelimiter(tag: DelimiterTag, range: MarkdownSourceRange) {
            if let matchPos = openStack.lastIndex(where: { $0.tag == tag }) {
                let opener = openStack[matchPos]
                openStack.removeSubrange(matchPos..<openStack.count)

                let innerStartIdx = opener.outputIndex + 1
                var innerNodes: [MarkdownInlineNode] = []
                if innerStartIdx < items.count {
                    for i in innerStartIdx..<items.count {
                        switch items[i] {
                        case .node(let n):
                            innerNodes.append(n)
                        case .pendingDelimiter(let dTag, let dRange):
                            innerNodes.append(.text(dTag.rawDelimiter, range: dRange))
                        }
                    }
                    items.removeSubrange(opener.outputIndex..<items.count)
                } else {
                    items.removeSubrange(opener.outputIndex..<items.count)
                }

                // 若内层完全为空，则退回纯文本字面量（如 `====`）
                if innerNodes.isEmpty {
                    items.append(.node(.text(tag.rawDelimiter + tag.rawDelimiter, range: mergeRanges(opener.range, range))))
                    return
                }

                let fullRange = mergeRanges(opener.range, range)
                let wrapped: MarkdownInlineNode
                switch tag {
                case .strong: wrapped = .strong(innerNodes, range: fullRange)
                case .emphasis: wrapped = .emphasis(innerNodes, range: fullRange)
                case .strongEmphasis: wrapped = .strongEmphasis(innerNodes, range: fullRange)
                case .strikethrough: wrapped = .strikethrough(innerNodes, range: fullRange)
                case .highlight: wrapped = .highlight(innerNodes, range: fullRange)
                }
                items.append(.node(wrapped))
            } else {
                let entryIdx = items.count
                items.append(.pendingDelimiter(tag, range))
                openStack.append(OpenDelimiterEntry(tag: tag, outputIndex: entryIdx, range: range))
            }
        }

        for token in tokens {
            switch token.kind {
            case .text(let s), .whitespace(let s):
                items.append(.node(.text(s, range: token.range)))
            case .escapedCharacter(let ch):
                items.append(.node(.text(ch, range: token.range)))
            case .inlineCode(let code, _):
                items.append(.node(.inlineCode(code, range: token.range)))
            case .rubyAnnotation(let base, let reading, let hasBar, _, _):
                items.append(.node(.ruby(base: base, reading: reading, hasExplicitBar: hasBar, range: token.range)))
            case .conceptLink(let targetTitle, let sectionAnchor, let aliasText, _):
                items.append(.node(.conceptLink(targetTitle: targetTitle, sectionAnchor: sectionAnchor, aliasText: aliasText, range: token.range)))
            case .excerptAnchor(let rawContent, let docTitle, let chapter, let page, _):
                items.append(.node(.excerptAnchor(documentTitle: docTitle, chapterLabel: chapter, pageNumber: page, rawContent: rawContent, range: token.range)))
            case .nestedTag(let fullTag, let segments, _):
                items.append(.node(.nestedTag(fullTag: fullTag, segments: segments, range: token.range)))
            case .link(let label, let destination, let isImage):
                items.append(.node(.link(label: label, destination: destination, isImage: isImage, range: token.range)))
            case .footnoteReference(let identifier):
                items.append(.node(.footnoteReference(identifier: identifier, range: token.range)))
            case .softLineBreak:
                items.append(.node(.softBreak(range: token.range)))
            case .hardLineBreak:
                items.append(.node(.hardBreak(range: token.range)))
            case .strongDelimiter(let m):
                flushDelimiter(tag: .strong(marker: m), range: token.range)
            case .emphasisDelimiter(let m):
                flushDelimiter(tag: .emphasis(marker: m), range: token.range)
            case .strongEmphasisDelimiter(let m):
                flushDelimiter(tag: .strongEmphasis(marker: m), range: token.range)
            case .strikethroughDelimiter:
                flushDelimiter(tag: .strikethrough, range: token.range)
            case .highlightDelimiter:
                flushDelimiter(tag: .highlight, range: token.range)
            default:
                break
            }
        }

        // 未闭合荧光高亮标记给出友好日语提醒
        for unclosed in openStack where unclosed.tag == .highlight {
            diagnostics.append(MarkdownLexerDiagnostic(
                severity: .info,
                message: "ハイライト記法「==」が閉じられていません。",
                range: unclosed.range
            ))
        }

        // 将剩余未闭合定界符展平为文本并合并相邻 `.text`
        var finalNodes: [MarkdownInlineNode] = []
        for item in items {
            let resolved: MarkdownInlineNode
            switch item {
            case .node(let node):
                resolved = node
            case .pendingDelimiter(let dTag, let dRange):
                resolved = .text(dTag.rawDelimiter, range: dRange)
            }
            if case let .text(newText, newRange) = resolved,
               let last = finalNodes.last,
               case let .text(prevText, prevRange) = last,
               prevRange.utf16End == newRange.utf16Start {
                finalNodes[finalNodes.count - 1] = .text(prevText + newText, range: mergeRanges(prevRange, newRange))
            } else {
                finalNodes.append(resolved)
            }
        }
        return finalNodes
    }
}

// MARK: - 私有语义索引、TOC 树、标签树与原稿用纸模拟计算

private extension JapaneseMarkdownAstParser {
    /// 【职责说明】：聚合 AST 遍历提取的大纲、双链、摘录、标签树与原稿纸统计指标。
    /// 【设计模式】：内部聚合结果。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    struct SemanticExtractionResult {
        let toc: [MarkdownHeadingItem]
        let conceptLinks: [ConceptLinkReference]
        let uniqueConceptTitles: [String]
        let excerpts: [ExcerptAnchorReference]
        let flatTags: [String]
        let tagTree: [HierarchicalTagNode]
        let callouts: [AcademicCalloutSummary]
        let highlights: [HighlightedPassage]
        let rubies: [RubyAnnotationEntry]
        let metrics: JapaneseManuscriptMetrics
        let plainSummary: String
    }

    func extractSemanticIndexes(from blocks: [MarkdownBlockNode], rawMarkdown: String) -> SemanticExtractionResult {
        var toc: [MarkdownHeadingItem] = []
        var tocStack: [(level: Int, index: Int)] = []
        var conceptLinks: [ConceptLinkReference] = []
        var excerpts: [ExcerptAnchorReference] = []
        var tagOccurrences: [String: (segments: [String], ranges: [MarkdownSourceRange])] = [:]
        var orderedTagKeys: [String] = []
        var callouts: [AcademicCalloutSummary] = []
        var highlights: [HighlightedPassage] = []
        var rubies: [RubyAnnotationEntry] = []

        var paragraphCount = 0
        var headingCount = 0
        var codeBlockCount = 0
        var listItemCount = 0
        var calloutCount = 0
        var plainParagraphs: [String] = []

        func walkInlines(_ inlines: [MarkdownInlineNode], blockContext: String) {
            for node in inlines {
                switch node {
                case .strong(let children, _),
                     .emphasis(let children, _),
                     .strongEmphasis(let children, _),
                     .strikethrough(let children, _):
                    walkInlines(children, blockContext: blockContext)

                case .highlight(let children, let range):
                    let text = children.map(\.plainVisibleText).joined()
                    if !text.isEmpty {
                        highlights.append(HighlightedPassage(plainText: text, range: range))
                    }
                    walkInlines(children, blockContext: blockContext)

                case .ruby(let base, let reading, _, let range):
                    rubies.append(RubyAnnotationEntry(baseText: base, readingText: reading, range: range))

                case .conceptLink(let targetTitle, let sectionAnchor, let aliasText, let range):
                    conceptLinks.append(ConceptLinkReference(
                        targetTitle: targetTitle,
                        sectionAnchor: sectionAnchor,
                        aliasText: aliasText,
                        contextSnippet: makeContextSnippet(from: blockContext, maxChars: 68),
                        range: range
                    ))

                case .excerptAnchor(let docTitle, let chapter, let page, let rawContent, let range):
                    excerpts.append(ExcerptAnchorReference(
                        rawContent: rawContent,
                        documentTitle: docTitle,
                        chapterLabel: chapter,
                        pageNumber: page,
                        contextSnippet: makeContextSnippet(from: blockContext, maxChars: 68),
                        range: range
                    ))

                case .nestedTag(let fullTag, let segments, let range):
                    if var existing = tagOccurrences[fullTag] {
                        existing.ranges.append(range)
                        tagOccurrences[fullTag] = existing
                    } else {
                        tagOccurrences[fullTag] = (segments: segments, ranges: [range])
                        orderedTagKeys.append(fullTag)
                    }

                default:
                    break
                }
            }
        }

        func walkBlock(_ block: MarkdownBlockNode) {
            let blockPlain = block.plainVisibleText
            switch block {
            case .heading(let id, let level, let title, let slug, let inlines, let range):
                headingCount += 1
                while let top = tocStack.last, top.level >= level {
                    tocStack.removeLast()
                }
                let parentId = tocStack.last.map { toc[$0.index].id }
                let item = MarkdownHeadingItem(
                    id: id,
                    level: level,
                    title: title,
                    slug: slug,
                    inlines: inlines,
                    range: range,
                    parentId: parentId
                )
                let newIndex = toc.count
                toc.append(item)
                if let parentIdx = tocStack.last?.index {
                    toc[parentIdx].childIds.append(id)
                }
                tocStack.append((level: level, index: newIndex))
                walkInlines(inlines, blockContext: blockPlain)
                if !title.isEmpty { plainParagraphs.append(title) }

            case .paragraph(_, let inlines, _):
                paragraphCount += 1
                walkInlines(inlines, blockContext: blockPlain)
                if !blockPlain.isEmpty { plainParagraphs.append(blockPlain) }

            case .callout(_, let kind, let title, let children, let range):
                calloutCount += 1
                let bodyPlain = children.map(\.plainVisibleText).joined(separator: "\n")
                callouts.append(AcademicCalloutSummary(
                    kind: kind,
                    title: title,
                    bodyPlainText: bodyPlain,
                    range: range
                ))
                for child in children { walkBlock(child) }

            case .blockquote(_, _, let children, _):
                for child in children { walkBlock(child) }

            case .list(_, _, let items, _):
                listItemCount += items.count
                for item in items {
                    let itemText = item.inlines.map(\.plainVisibleText).joined()
                    walkInlines(item.inlines, blockContext: itemText)
                    if !itemText.isEmpty { plainParagraphs.append(itemText) }
                }

            case .codeBlock:
                codeBlockCount += 1
                // 代码块不计入日语原稿纸正文与纯文本摘要統計

            case .table(_, let headers, _, let rows, _):
                for cell in headers {
                    walkInlines(cell.inlines, blockContext: blockPlain)
                }
                for row in rows {
                    for cell in row {
                        walkInlines(cell.inlines, blockContext: blockPlain)
                    }
                }
                if !blockPlain.isEmpty { plainParagraphs.append(blockPlain) }

            case .footnoteDefinition(_, _, let inlines, _):
                walkInlines(inlines, blockContext: blockPlain)
                if !blockPlain.isEmpty { plainParagraphs.append(blockPlain) }

            case .thematicBreak:
                break
            }
        }

        for block in blocks {
            walkBlock(block)
        }

        // 去重概念出链标题（保持出现顺序）
        var seenTitles: Set<String> = []
        var uniqueTitles: [String] = []
        for link in conceptLinks where !seenTitles.contains(link.targetTitle) {
            seenTitles.insert(link.targetTitle)
            uniqueTitles.append(link.targetTitle)
        }

        // 构建 Bear 嵌套标签树
        let tagTree = buildTagHierarchy(from: orderedTagKeys, occurrences: tagOccurrences)

        // 纯文本与原稿用纸模拟计算
        let plainSummary = plainParagraphs.joined(separator: "\n")
        let metrics = computeManuscriptMetrics(
            rawMarkdown: rawMarkdown,
            plainText: plainSummary,
            blocks: blocks,
            rubies: rubies,
            paragraphCount: paragraphCount,
            headingCount: headingCount,
            codeBlockCount: codeBlockCount,
            listItemCount: listItemCount,
            calloutCount: calloutCount
        )

        return SemanticExtractionResult(
            toc: toc,
            conceptLinks: conceptLinks,
            uniqueConceptTitles: uniqueTitles,
            excerpts: excerpts,
            flatTags: orderedTagKeys,
            tagTree: tagTree,
            callouts: callouts,
            highlights: highlights,
            rubies: rubies,
            metrics: metrics,
            plainSummary: plainSummary
        )
    }

    func buildTagHierarchy(
        from orderedKeys: [String],
        occurrences: [String: (segments: [String], ranges: [MarkdownSourceRange])]
    ) -> [HierarchicalTagNode] {
        /// 【职责说明】：构建多级嵌套标签树期间使用的临时可变前缀树节点。
        /// 【设计模式】：构建器内部节点 (Builder Trie Node)。
        /// 【设计原则】：遵循单一职责原则(SRP)，仅在解析局部作用域内构造并在返回前冻结为 `Sendable` 树。
        final class MutableTagTrie {
            let segment: String
            let fullPath: String
            let depth: Int
            var ranges: [MarkdownSourceRange] = []
            var children: [String: MutableTagTrie] = [:]
            var childOrder: [String] = []

            init(segment: String, fullPath: String, depth: Int) {
                self.segment = segment
                self.fullPath = fullPath
                self.depth = depth
            }

            func freeze() -> HierarchicalTagNode {
                let frozenChildren = childOrder.compactMap { children[$0]?.freeze() }
                let subtreeCount = ranges.count + frozenChildren.reduce(0) { $0 + $1.occurrenceCount }
                return HierarchicalTagNode(
                    fullPath: fullPath,
                    segmentName: segment,
                    segments: fullPath.dropFirst().split(separator: "/").map(String.init),
                    depth: depth,
                    occurrenceCount: subtreeCount,
                    ranges: ranges,
                    children: frozenChildren
                )
            }
        }

        var roots: [String: MutableTagTrie] = [:]
        var rootOrder: [String] = []

        for key in orderedKeys {
            guard let info = occurrences[key], !info.segments.isEmpty else { continue }
            let rootName = info.segments[0]
            let rootNode: MutableTagTrie
            if let existing = roots[rootName] {
                rootNode = existing
            } else {
                let created = MutableTagTrie(segment: rootName, fullPath: "#" + rootName, depth: 1)
                roots[rootName] = created
                rootOrder.append(rootName)
                rootNode = created
            }

            var current = rootNode
            var runningPath = "#" + rootName
            for idx in 1..<info.segments.count {
                let seg = info.segments[idx]
                runningPath += "/" + seg
                if let child = current.children[seg] {
                    current = child
                } else {
                    let created = MutableTagTrie(segment: seg, fullPath: runningPath, depth: idx + 1)
                    current.children[seg] = created
                    current.childOrder.append(seg)
                    current = created
                }
            }
            current.ranges.append(contentsOf: info.ranges)
        }

        return rootOrder.compactMap { roots[$0]?.freeze() }
    }

    /// 精确计算日语 400 字詰め原稿用紙页数与汉字/假名字符分布。
    func computeManuscriptMetrics(
        rawMarkdown: String,
        plainText: String,
        blocks: [MarkdownBlockNode],
        rubies: [RubyAnnotationEntry],
        paragraphCount: Int,
        headingCount: Int,
        codeBlockCount: Int,
        listItemCount: Int,
        calloutCount: Int
    ) -> JapaneseManuscriptMetrics {
        let visibleCount = plainText.count
        let nonWhitespaceChars = plainText.filter { !$0.isWhitespace && !$0.isNewline }
        let charCountNoSpaces = nonWhitespaceChars.count
        let rubyCharCount = rubies.reduce(0) { $0 + $1.readingText.count }

        var kanjiCount = 0
        var hiraganaCount = 0
        var katakanaCount = 0
        var sentenceCount = 0

        for ch in nonWhitespaceChars {
            if ch == "。" || ch == "！" || ch == "？" || ch == "." || ch == "!" || ch == "?" {
                sentenceCount += 1
            }
            guard let scalar = ch.unicodeScalars.first else { continue }
            let v = scalar.value
            if DocumentFormattingSupport.isKanjiOrJapaneseIterationMark(ch) {
                kanjiCount += 1
            } else if (0x3040...0x309F).contains(v) {
                hiraganaCount += 1
            } else if (0x30A0...0x30FF).contains(v) || (0xFF66...0xFF9F).contains(v) {
                katakanaCount += 1
            }
        }
        if sentenceCount == 0 && charCountNoSpaces > 0 {
            sentenceCount = 1
        }

        let genkoyoshiDecimal = Double(charCountNoSpaces) / 400.0
        let genkoyoshiCeil = charCountNoSpaces == 0 ? 0 : Int(ceil(genkoyoshiDecimal))

        // 真实 20字×20行 原稿用纸格子模拟器（含段落首格空一字与行首禁则ぶら下げ）
        let gridResult = simulateGenkoyoshiGrid(blocks: blocks)
        let silentSeconds = charCountNoSpaces == 0 ? 0 : max(5, Int((Double(charCountNoSpaces) / 550.0 * 60.0).rounded()))
        let oralSeconds = charCountNoSpaces == 0 ? 0 : max(8, Int((Double(charCountNoSpaces) * 1.45 / 320.0 * 60.0).rounded()))

        return JapaneseManuscriptMetrics(
            rawCharacterCount: rawMarkdown.count,
            visibleCharacterCount: visibleCount,
            characterCountWithoutSpaces: charCountNoSpaces,
            rubyCharacterCount: rubyCharCount,
            kanjiCount: kanjiCount,
            hiraganaCount: hiraganaCount,
            katakanaCount: katakanaCount,
            genkoyoshiSheetsDecimal: genkoyoshiDecimal,
            genkoyoshiPages400Ceil: genkoyoshiCeil,
            genkoyoshiExactGridSheets: gridResult.sheets,
            genkoyoshiLastSheetOccupancy: gridResult.lastSheetOccupancy,
            estimatedSilentReadingSeconds: silentSeconds,
            estimatedOralPitchSeconds: oralSeconds,
            paragraphCount: paragraphCount,
            sentenceCount: sentenceCount,
            headingCount: headingCount,
            codeBlockCount: codeBlockCount,
            listItemCount: listItemCount,
            calloutCount: calloutCount
        )
    }

    /// 模拟日本 400 字詰め原稿用紙（每行 20 格、每张 20 行）的真实组版占页数，含行头禁则（句读点不排在行首）。
    func simulateGenkoyoshiGrid(blocks: [MarkdownBlockNode]) -> (sheets: Int, lastSheetOccupancy: Double) {
        let columnsPerLine = 20
        let linesPerSheet = 20
        let cellsPerSheet = columnsPerLine * linesPerSheet

        // 行头禁则字符集（仅句读点与闭括号）：在满 20 格处执行单字ぶら下げ，小假名与长音符正常占格
        let lineStartProhibited: Set<Character> = [
            "。", "、", "，", "．", ".", ",", "！", "？", "!", "?",
            "」", "』", "）", ")", "】", "》"
        ]

        var currentLineIndex = 0
        var hasAnyContent = false

        func advanceLines(for lineText: String, leadingIndentCells: Int) {
            let trimmed = lineText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return }
            hasAnyContent = true
            var col = leadingIndentCells

            for ch in trimmed {
                if ch == "\n" {
                    currentLineIndex += 1
                    col = leadingIndentCells
                    continue
                }
                if col >= columnsPerLine {
                    if col == columnsPerLine && lineStartProhibited.contains(ch) {
                        // ぶら下げ処理：句读点/闭括号挂在当前行第 20 格栏外，不占用新行第一格
                        col += 1
                        continue
                    }
                    currentLineIndex += 1
                    col = 0
                }
                col += 1
            }
            currentLineIndex += 1
        }

        for block in blocks {
            switch block {
            case .heading(_, _, let title, _, _, _):
                // 标题空出 2 格起写，占一行（或折行）后再留一行呼吸空行
                advanceLines(for: title, leadingIndentCells: 2)
                currentLineIndex += 1
            case .paragraph(_, let inlines, _):
                let prose = inlines.map(\.plainVisibleText).joined()
                // 日语原稿规范：段落首行空 1 格
                advanceLines(for: prose, leadingIndentCells: 1)
            case .callout(_, _, let title, let children, _):
                advanceLines(for: title, leadingIndentCells: 2)
                for child in children {
                    advanceLines(for: child.plainVisibleText, leadingIndentCells: 2)
                }
            case .blockquote(_, _, let children, _):
                for child in children {
                    advanceLines(for: child.plainVisibleText, leadingIndentCells: 2)
                }
            case .list(_, _, let items, _):
                for item in items {
                    let prose = item.inlines.map(\.plainVisibleText).joined()
                    advanceLines(for: prose, leadingIndentCells: 2)
                }
            case .codeBlock:
                // 原稿纸统计仅计日语叙述文字，代码块不计入 400 字原稿纸行数
                break
            case .table(_, let headers, _, let rows, _):
                let headerText = headers.map { $0.inlines.map(\.plainVisibleText).joined() }.joined(separator: " ")
                advanceLines(for: headerText, leadingIndentCells: 1)
                for row in rows {
                    let rowText = row.map { $0.inlines.map(\.plainVisibleText).joined() }.joined(separator: " ")
                    advanceLines(for: rowText, leadingIndentCells: 1)
                }
            case .footnoteDefinition(_, let id, let inlines, _):
                let prose = "[\(id)] " + inlines.map(\.plainVisibleText).joined()
                advanceLines(for: prose, leadingIndentCells: 1)
            case .thematicBreak:
                currentLineIndex += 1
            }
        }

        guard hasAnyContent else { return (0, 0.0) }
        let sheets = max(1, Int(ceil(Double(currentLineIndex) / Double(linesPerSheet))))
        let usedLinesOnLastSheet = currentLineIndex - (sheets - 1) * linesPerSheet
        let occupancy = min(1.0, max(0.0, Double(usedLinesOnLastSheet * columnsPerLine) / Double(cellsPerSheet)))
        return (sheets, occupancy)
    }

    func makeSlug(from title: String) -> String {
        DocumentFormattingSupport.slugify(title)
    }

    func makeContextSnippet(from text: String, maxChars: Int) -> String {
        let singleLine = text.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        guard singleLine.count > maxChars else { return singleLine }
        let endIdx = singleLine.index(singleLine.startIndex, offsetBy: maxChars)
        return String(singleLine[..<endIdx]) + "…"
    }

    func mergeRanges(_ lhs: MarkdownSourceRange, _ rhs: MarkdownSourceRange) -> MarkdownSourceRange {
        let start = min(lhs.utf16Start, rhs.utf16Start)
        let end = max(lhs.utf16End, rhs.utf16End)
        let line = lhs.utf16Start <= rhs.utf16Start ? lhs.startLine : rhs.startLine
        let col = lhs.utf16Start <= rhs.utf16Start ? lhs.startColumn : rhs.startColumn
        return MarkdownSourceRange(
            utf16Start: start,
            utf16Length: max(0, end - start),
            startLine: line,
            startColumn: col
        )
    }
}
