import Foundation

/// 【职责说明】：描述 Markdown 源码中的行列位置（行号、列号与 UTF-16 偏移）。
/// 【设计模式】：值对象 (Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)，统一作为词法、AST 与高亮层的位置定位基元。
public struct MarkdownSourcePosition: Sendable, Hashable, Codable {
    /// 从 1 开始的源码行号。
    public let line: Int
    /// 从 1 开始的字符列号（按 UTF-16 码元对齐）。
    public let column: Int
    /// 相对于整篇文档起点的 UTF-16 偏移量。
    public let utf16Offset: Int

    public init(line: Int, column: Int, utf16Offset: Int) {
        self.line = max(1, line)
        self.column = max(1, column)
        self.utf16Offset = max(0, utf16Offset)
    }
}

/// 【职责说明】：描述源码片段在整篇文档中的 UTF-16 精确区间与起始行列坐标。
/// 【设计模式】：值对象 (Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)，可直接与 `NSString`、`UITextView` 及 `JargonRewriteSuggestion` 对齐。
public struct MarkdownSourceRange: Sendable, Hashable, Codable {
    /// 起始 UTF-16 偏移。
    public let utf16Start: Int
    /// UTF-16 长度。
    public let utf16Length: Int
    /// 起始行号（1-based）。
    public let startLine: Int
    /// 起始列号（1-based）。
    public let startColumn: Int

    /// 结束 UTF-16 偏移（开区间上界）。
    public var utf16End: Int {
        utf16Start + utf16Length
    }

    /// 零长度空区间哨兵。
    public static let zero = MarkdownSourceRange(utf16Start: 0, utf16Length: 0, startLine: 1, startColumn: 1)

    public init(utf16Start: Int, utf16Length: Int, startLine: Int = 1, startColumn: Int = 1) {
        self.utf16Start = max(0, utf16Start)
        self.utf16Length = max(0, utf16Length)
        self.startLine = max(1, startLine)
        self.startColumn = max(1, startColumn)
    }

    /// 判断给定 UTF-16 偏移是否落在该区间内。
    ///
    /// 【业务意图】：支持编辑器点击或光标悬浮时的命中检测。
    /// 【边界条件】：左闭右开区间 `[utf16Start, utf16End)`；空区间永不命中。
    /// 【副作用说明】：纯函数无副作用。
    public func contains(utf16Offset: Int) -> Bool {
        guard utf16Length > 0 else { return false }
        return utf16Offset >= utf16Start && utf16Offset < utf16End
    }

    /// 将当前 UTF-16 区间安全映射到目标 `String` 的 `Range<String.Index>`。
    ///
    /// 【业务意图】：安全衔接 Swift 字符串切片与 `AttributedString` 范围。
    /// 【边界条件】：当偏移越界或落在代理对中间时自动钳制并向下兼容返回 `nil`。
    /// 【副作用说明】：纯函数无副作用。
    public func stringRange(in text: String) -> Range<String.Index>? {
        let utf16View = text.utf16
        let totalCount = utf16View.count
        guard utf16Start >= 0, utf16Start <= totalCount else { return nil }
        let clampedEnd = min(totalCount, utf16Start + utf16Length)
        guard clampedEnd >= utf16Start else { return nil }
        let startUTF16 = utf16View.index(utf16View.startIndex, offsetBy: utf16Start)
        let endUTF16 = utf16View.index(utf16View.startIndex, offsetBy: clampedEnd)
        guard let lower = String.Index(startUTF16, within: text),
              let upper = String.Index(endUTF16, within: text) else {
            return nil
        }
        return lower..<upper
    }
}

/// 【职责说明】：学术提示块（Callout）语义类型枚举，涵盖 `> [!POINT]`、`> [!BOUNDARY]` 等标准与费曼专用块。
/// 【设计模式】：枚举值对象。
/// 【设计原则】：遵循开闭原则(OCP)，统一管理提示块的日语默认标题与语义分类。
public enum MarkdownCalloutKind: String, Codable, CaseIterable, Sendable, Hashable {
    case point = "POINT"
    case boundary = "BOUNDARY"
    case causal = "CAUSAL"
    case analogy = "ANALOGY"
    case warning = "WARNING"
    case note = "NOTE"

    /// 地道日语默认区块标题。
    public var japaneseDefaultTitle: String {
        switch self {
        case .point: return "要点・核"
        case .boundary: return "適用境界・例外"
        case .causal: return "因果の連鎖"
        case .analogy: return "日常比喩"
        case .warning: return "誤解しやすい点"
        case .note: return "補足メモ"
        }
    }

    /// 推荐 SF Symbols 图标名。
    public var symbolName: String {
        switch self {
        case .point: return "pin.fill"
        case .boundary: return "exclamationmark.triangle.fill"
        case .causal: return "arrow.triangle.branch"
        case .analogy: return "lightbulb.fill"
        case .warning: return "shield.lefthalf.filled"
        case .note: return "doc.text.fill"
        }
    }

    /// 根据原始标记文本解析提示块类型（大小写不敏感，兼容常见别名）。
    ///
    /// 【业务意图】：解析 `[!POINT]`、`[!TIP]`、`[!BOUNDARY]` 等学术标记。
    /// 【边界条件】：未命中已知类别时稳健回退为 `.note`。
    /// 【副作用说明】：纯函数无副作用。
    public static func resolve(from rawIdentifier: String) -> MarkdownCalloutKind {
        let normalized = rawIdentifier.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        switch normalized {
        case "POINT", "IMPORTANT", "KEY": return .point
        case "BOUNDARY", "LIMIT", "COUNTEREXAMPLE", "EXCEPTION": return .boundary
        case "CAUSAL", "CAUSE", "MECHANISM": return .causal
        case "ANALOGY", "TIP", "EXAMPLE": return .analogy
        case "WARNING", "CAUTION", "DANGER": return .warning
        default: return .note
        }
    }
}

/// 【职责说明】：GFM 表格列对齐方式枚举。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum MarkdownTableAlignment: String, Codable, Sendable, Hashable {
    case natural
    case left
    case center
    case right
}

/// 【职责说明】：词法诊断告警级别。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum MarkdownDiagnosticSeverity: String, Codable, Sendable, Hashable {
    case info
    case warning
    case error
}

/// 【职责说明】：词法扫描阶段检出的语法异常或建议（全量地道日语消息）。
/// 【设计模式】：诊断值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MarkdownLexerDiagnostic: Identifiable, Sendable, Hashable, Codable {
    public let id: UUID
    public let severity: MarkdownDiagnosticSeverity
    public let message: String
    public let range: MarkdownSourceRange

    public init(
        id: UUID = UUID(),
        severity: MarkdownDiagnosticSeverity,
        message: String,
        range: MarkdownSourceRange
    ) {
        self.id = id
        self.severity = severity
        self.message = message
        self.range = range
    }
}

/// 【职责说明】：词法扫描器输出的所有块级与行内 Token 类型定义。
/// 【设计模式】：代数数据类型 (Tagged Union Enum)。
/// 【设计原则】：遵循单一职责原则(SRP)与可穷举性。
public enum MarkdownTokenKind: Sendable, Hashable, Codable {
    // MARK: 块级标记
    case frontmatterFence
    case frontmatterEntry(key: String, value: String)
    case heading(level: Int, markerUTF16Length: Int)
    case thematicBreak
    case codeFenceOpen(language: String, fenceCharacter: String, fenceLength: Int)
    case codeBlockLine(text: String)
    case codeFenceClose
    case blockquotePrefix(depth: Int)
    case calloutHeader(kind: MarkdownCalloutKind, customTitle: String)
    case unorderedListMarker(indent: Int, bullet: String)
    case orderedListMarker(indent: Int, number: Int, delimiter: String)
    case taskListMarker(indent: Int, isChecked: Bool)
    case tableRow(cells: [String], isDelimiterRow: Bool, alignments: [MarkdownTableAlignment])
    case footnoteDefinitionPrefix(identifier: String)
    case blankLine

    // MARK: 行内标记
    case text(String)
    case whitespace(String)
    case strongDelimiter(marker: String)
    case emphasisDelimiter(marker: String)
    case strongEmphasisDelimiter(marker: String)
    case strikethroughDelimiter
    case highlightDelimiter
    case inlineCode(code: String, backtickCount: Int)
    case rubyAnnotation(
        baseText: String,
        readingText: String,
        hasExplicitBar: Bool,
        baseRange: MarkdownSourceRange,
        readingRange: MarkdownSourceRange
    )
    case conceptLink(
        targetTitle: String,
        sectionAnchor: String?,
        aliasText: String?,
        innerRange: MarkdownSourceRange
    )
    case excerptAnchor(
        rawContent: String,
        documentTitle: String?,
        chapterLabel: String,
        pageNumber: Int?,
        bodyRange: MarkdownSourceRange
    )
    case nestedTag(
        fullTag: String,
        segments: [String],
        hasClosingHash: Bool
    )
    case link(label: String, destination: String, isImage: Bool)
    case footnoteReference(identifier: String)
    case escapedCharacter(String)
    case softLineBreak
    case hardLineBreak
}

/// 【职责说明】：携带区间位置与语义负载的单个词法单元。
/// 【设计模式】：值对象 (Token)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MarkdownToken: Identifiable, Sendable, Hashable, Codable {
    public let id: UUID
    public let kind: MarkdownTokenKind
    public let range: MarkdownSourceRange
    public let rawLexeme: String

    public init(
        id: UUID = UUID(),
        kind: MarkdownTokenKind,
        range: MarkdownSourceRange,
        rawLexeme: String
    ) {
        self.id = id
        self.kind = kind
        self.range = range
        self.rawLexeme = rawLexeme
    }
}

/// 【职责说明】：词法扫描总输出结果（含 Token 流、诊断告警与行号索引）。
/// 【设计模式】：聚合值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MarkdownLexResult: Sendable, Hashable, Codable {
    public let tokens: [MarkdownToken]
    public let diagnostics: [MarkdownLexerDiagnostic]
    public let lineCount: Int
    public let totalUTF16Length: Int
    public let lineStartUTF16Offsets: [Int]

    public init(
        tokens: [MarkdownToken],
        diagnostics: [MarkdownLexerDiagnostic],
        lineCount: Int,
        totalUTF16Length: Int,
        lineStartUTF16Offsets: [Int]
    ) {
        self.tokens = tokens
        self.diagnostics = diagnostics
        self.lineCount = lineCount
        self.totalUTF16Length = totalUTF16Length
        self.lineStartUTF16Offsets = lineStartUTF16Offsets
    }
}

/// 【职责说明】：跨行词法扫描状态机状态（用于代码块、Frontmatter 与学术提示块多行上下文保持）。
/// 【设计模式】：状态模式值描述符 (Lexer Line State)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum LexerLineScanState: Sendable, Hashable, Codable {
    case normal
    case inFrontmatter
    case inFencedCodeBlock(fenceCharacter: CharacterCode, fenceLength: Int, language: String)
    case inAcademicCallout(kind: MarkdownCalloutKind)

    /// 【职责说明】：跨平台安全的可编码栅栏字符封装。
    /// 【设计模式】：枚举值对象。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public enum CharacterCode: String, Sendable, Hashable, Codable {
        case backtick = "`"
        case tilde = "~"
    }
}

/// 【职责说明】：日语知识笔记 Markdown 词法扫描器接口契约。
/// 【设计模式】：策略接口 (Strategy Interface)。
/// 【设计原则】：遵循接口隔离原则(ISP)与依赖倒置原则(DIP)。
public protocol IJapaneseMarkdownLexer: Sendable {
    /// 对完整日语 Markdown 笔记文本执行全量词法扫描。
    ///
    /// 【业务意图】：将原始文本转换为带精确 UTF-16 偏移的 Token 序列，供 AST 构建器与语法高亮器共用。
    /// 【边界条件】：空字符串返回空 Token 流及 `lineCount = 0`；自动归一化 `\r\n` 与 `\r` 换行。
    /// 【副作用说明】：纯函数无副作用。
    func tokenize(_ markdown: String) -> MarkdownLexResult

    /// 仅对单行行内文本执行扩展日语语法扫描（常用于标题、摘要或表格单元格二次解析）。
    ///
    /// 【业务意图】：使列表项、表格单元、提示块标题均原生支持ルビ注音、双链、标签与荧光高亮。
    /// 【边界条件】：`baseUTF16Offset` 须为该片段在原文中的准确偏移以保证高亮不偏移。
    /// 【副作用说明】：纯函数无副作用。
    func tokenizeInlineSegment(
        _ segment: String,
        lineNumber: Int,
        baseColumn: Int,
        baseUTF16Offset: Int,
        diagnostics: inout [MarkdownLexerDiagnostic]
    ) -> [MarkdownToken]
}

/// 【职责说明】：面向日本深度学习笔记的完整词法扫描器实现，原生支持ルビ注音、双向概念链接、原典摘录锚点、Bear 嵌套标签、荧光高亮与学术提示块。
/// 【设计模式】：有限状态机扫描器 (Deterministic Finite Automaton Scanner)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 并发安全契约（无状态值类型 `Sendable`）。
public struct JapaneseMarkdownLexer: IJapaneseMarkdownLexer {
    public init() {}

    /// 对完整日语 Markdown 文档进行词法扫描。
    ///
    /// 【业务意图】：一次扫描生成块级结构与行内扩展语法 Token，兼顾精确 UTF-16 定位。
    /// 【边界条件】：支持 `\r\n`、全角空格缩进、未闭合代码块/高亮告警，绝不越界崩溃。
    /// 【副作用说明】：纯函数无副作用。
    public func tokenize(_ markdown: String) -> MarkdownLexResult {
        guard !markdown.isEmpty else {
            return MarkdownLexResult(
                tokens: [],
                diagnostics: [],
                lineCount: 0,
                totalUTF16Length: 0,
                lineStartUTF16Offsets: []
            )
        }

        let lines = splitLinesPreservingOffsets(markdown)
        var tokens: [MarkdownToken] = []
        var diagnostics: [MarkdownLexerDiagnostic] = []
        var state: LexerLineScanState = .normal
        var frontmatterStartRange: MarkdownSourceRange?
        var codeFenceStartRange: MarkdownSourceRange?

        for (index, lineInfo) in lines.enumerated() {
            let lineNumber = index + 1
            let content = lineInfo.content
            let lineUTF16Start = lineInfo.utf16Start

            // 1. 仅在首行探测 YAML Frontmatter 起止栅栏
            if index == 0, content.trimmingCharacters(in: .whitespaces) == "---" {
                let range = MarkdownSourceRange(
                    utf16Start: lineUTF16Start,
                    utf16Length: lineInfo.utf16Length,
                    startLine: lineNumber,
                    startColumn: 1
                )
                tokens.append(MarkdownToken(kind: .frontmatterFence, range: range, rawLexeme: content))
                state = .inFrontmatter
                frontmatterStartRange = range
                continue
            }

            if case .inFrontmatter = state {
                let trimmed = content.trimmingCharacters(in: .whitespaces)
                if trimmed == "---" || trimmed == "..." {
                    let range = MarkdownSourceRange(
                        utf16Start: lineUTF16Start,
                        utf16Length: lineInfo.utf16Length,
                        startLine: lineNumber,
                        startColumn: 1
                    )
                    tokens.append(MarkdownToken(kind: .frontmatterFence, range: range, rawLexeme: content))
                    state = .normal
                    frontmatterStartRange = nil
                    continue
                }
                if let colonIdx = content.firstIndex(of: ":") {
                    let key = String(content[..<colonIdx]).trimmingCharacters(in: .whitespaces)
                    let valueStart = content.index(after: colonIdx)
                    let value = String(content[valueStart...]).trimmingCharacters(in: .whitespaces)
                    let range = MarkdownSourceRange(
                        utf16Start: lineUTF16Start,
                        utf16Length: lineInfo.utf16Length,
                        startLine: lineNumber,
                        startColumn: 1
                    )
                    tokens.append(MarkdownToken(
                        kind: .frontmatterEntry(key: key, value: value),
                        range: range,
                        rawLexeme: content
                    ))
                    continue
                }
            }

            // 2. 围栏代码块状态处理
            if case let .inFencedCodeBlock(fenceChar, fenceLength, _) = state {
                if let closing = matchCodeFenceClose(content, expectedChar: fenceChar, minLength: fenceLength) {
                    let range = MarkdownSourceRange(
                        utf16Start: lineUTF16Start,
                        utf16Length: lineInfo.utf16Length,
                        startLine: lineNumber,
                        startColumn: 1
                    )
                    tokens.append(MarkdownToken(kind: .codeFenceClose, range: range, rawLexeme: closing))
                    state = .normal
                    codeFenceStartRange = nil
                } else {
                    let range = MarkdownSourceRange(
                        utf16Start: lineUTF16Start,
                        utf16Length: lineInfo.utf16Length,
                        startLine: lineNumber,
                        startColumn: 1
                    )
                    tokens.append(MarkdownToken(
                        kind: .codeBlockLine(text: content),
                        range: range,
                        rawLexeme: content
                    ))
                }
                continue
            }

            // 3. 空行检测（兼容半角与日语全角空白）
            if isBlankLine(content) {
                if case .inAcademicCallout = state {
                    state = .normal
                }
                let range = MarkdownSourceRange(
                    utf16Start: lineUTF16Start,
                    utf16Length: lineInfo.utf16Length,
                    startLine: lineNumber,
                    startColumn: 1
                )
                tokens.append(MarkdownToken(kind: .blankLine, range: range, rawLexeme: content))
                continue
            }

            // 4. 代码块开启栅栏
            if let fenceOpen = matchCodeFenceOpen(content) {
                let range = MarkdownSourceRange(
                    utf16Start: lineUTF16Start,
                    utf16Length: lineInfo.utf16Length,
                    startLine: lineNumber,
                    startColumn: 1
                )
                tokens.append(MarkdownToken(
                    kind: .codeFenceOpen(
                        language: fenceOpen.language,
                        fenceCharacter: fenceOpen.fenceChar.rawValue,
                        fenceLength: fenceOpen.length
                    ),
                    range: range,
                    rawLexeme: content
                ))
                state = .inFencedCodeBlock(
                    fenceCharacter: fenceOpen.fenceChar,
                    fenceLength: fenceOpen.length,
                    language: fenceOpen.language
                )
                codeFenceStartRange = range
                continue
            }

            // 5. 学术提示块与引用块（> [!POINT] / > [!BOUNDARY] / > ...）
            if let quoteMatch = matchBlockquotePrefix(content) {
                let prefixRange = MarkdownSourceRange(
                    utf16Start: lineUTF16Start,
                    utf16Length: quoteMatch.prefixUTF16Length,
                    startLine: lineNumber,
                    startColumn: 1
                )
                tokens.append(MarkdownToken(
                    kind: .blockquotePrefix(depth: quoteMatch.depth),
                    range: prefixRange,
                    rawLexeme: quoteMatch.prefixText
                ))

                let restStartUTF16 = lineUTF16Start + quoteMatch.prefixUTF16Length
                let restColumn = 1 + quoteMatch.prefixUTF16Length

                if let calloutMatch = matchCalloutHeader(quoteMatch.remainder) {
                    let calloutRange = MarkdownSourceRange(
                        utf16Start: restStartUTF16,
                        utf16Length: quoteMatch.remainder.utf16.count,
                        startLine: lineNumber,
                        startColumn: restColumn
                    )
                    tokens.append(MarkdownToken(
                        kind: .calloutHeader(kind: calloutMatch.kind, customTitle: calloutMatch.customTitle),
                        range: calloutRange,
                        rawLexeme: quoteMatch.remainder
                    ))
                    state = .inAcademicCallout(kind: calloutMatch.kind)
                } else {
                    let inlineTokens = tokenizeInlineSegment(
                        quoteMatch.remainder,
                        lineNumber: lineNumber,
                        baseColumn: restColumn,
                        baseUTF16Offset: restStartUTF16,
                        diagnostics: &diagnostics
                    )
                    tokens.append(contentsOf: inlineTokens)
                }
                appendLineBreakTokenIfNeeded(
                    lineInfo: lineInfo,
                    lineNumber: lineNumber,
                    tokens: &tokens
                )
                continue
            } else if case .inAcademicCallout = state {
                state = .normal
            }

            // 6. ATX 标题（# 〜 ######）
            if let headingMatch = matchATXHeading(content) {
                let headingRange = MarkdownSourceRange(
                    utf16Start: lineUTF16Start,
                    utf16Length: headingMatch.markerUTF16Length,
                    startLine: lineNumber,
                    startColumn: 1
                )
                tokens.append(MarkdownToken(
                    kind: .heading(level: headingMatch.level, markerUTF16Length: headingMatch.markerUTF16Length),
                    range: headingRange,
                    rawLexeme: headingMatch.markerRaw
                ))
                let bodyUTF16Start = lineUTF16Start + headingMatch.markerUTF16Length
                let inlineTokens = tokenizeInlineSegment(
                    headingMatch.titleText,
                    lineNumber: lineNumber,
                    baseColumn: 1 + headingMatch.markerUTF16Length,
                    baseUTF16Offset: bodyUTF16Start,
                    diagnostics: &diagnostics
                )
                tokens.append(contentsOf: inlineTokens)
                appendLineBreakTokenIfNeeded(lineInfo: lineInfo, lineNumber: lineNumber, tokens: &tokens)
                continue
            }

            // 7. 水平分割线（--- / *** / ___）
            if isThematicBreak(content) {
                let range = MarkdownSourceRange(
                    utf16Start: lineUTF16Start,
                    utf16Length: lineInfo.utf16Length,
                    startLine: lineNumber,
                    startColumn: 1
                )
                tokens.append(MarkdownToken(kind: .thematicBreak, range: range, rawLexeme: content))
                continue
            }

            // 8. 脚注定义（[^id]: ...）
            if let footnoteDef = matchFootnoteDefinition(content) {
                let prefixRange = MarkdownSourceRange(
                    utf16Start: lineUTF16Start,
                    utf16Length: footnoteDef.prefixUTF16Length,
                    startLine: lineNumber,
                    startColumn: 1
                )
                tokens.append(MarkdownToken(
                    kind: .footnoteDefinitionPrefix(identifier: footnoteDef.identifier),
                    range: prefixRange,
                    rawLexeme: footnoteDef.prefixRaw
                ))
                let inlineTokens = tokenizeInlineSegment(
                    footnoteDef.remainder,
                    lineNumber: lineNumber,
                    baseColumn: 1 + footnoteDef.prefixUTF16Length,
                    baseUTF16Offset: lineUTF16Start + footnoteDef.prefixUTF16Length,
                    diagnostics: &diagnostics
                )
                tokens.append(contentsOf: inlineTokens)
                appendLineBreakTokenIfNeeded(lineInfo: lineInfo, lineNumber: lineNumber, tokens: &tokens)
                continue
            }

            // 9. 任务列表 / 无序列表 / 有序列表
            if let listMatch = matchListMarker(content) {
                let markerRange = MarkdownSourceRange(
                    utf16Start: lineUTF16Start,
                    utf16Length: listMatch.prefixUTF16Length,
                    startLine: lineNumber,
                    startColumn: 1
                )
                tokens.append(MarkdownToken(
                    kind: listMatch.tokenKind,
                    range: markerRange,
                    rawLexeme: listMatch.prefixRaw
                ))
                let inlineTokens = tokenizeInlineSegment(
                    listMatch.remainder,
                    lineNumber: lineNumber,
                    baseColumn: 1 + listMatch.prefixUTF16Length,
                    baseUTF16Offset: lineUTF16Start + listMatch.prefixUTF16Length,
                    diagnostics: &diagnostics
                )
                tokens.append(contentsOf: inlineTokens)
                appendLineBreakTokenIfNeeded(lineInfo: lineInfo, lineNumber: lineNumber, tokens: &tokens)
                continue
            }

            // 10. GFM 表格行
            if let tableMatch = matchTableRow(content) {
                let rowRange = MarkdownSourceRange(
                    utf16Start: lineUTF16Start,
                    utf16Length: lineInfo.utf16Length,
                    startLine: lineNumber,
                    startColumn: 1
                )
                tokens.append(MarkdownToken(
                    kind: .tableRow(
                        cells: tableMatch.cells,
                        isDelimiterRow: tableMatch.isDelimiter,
                        alignments: tableMatch.alignments
                    ),
                    range: rowRange,
                    rawLexeme: content
                ))
                continue
            }

            // 11. 普通段落行：完整扫描行内扩展语法
            let inlineTokens = tokenizeInlineSegment(
                content,
                lineNumber: lineNumber,
                baseColumn: 1,
                baseUTF16Offset: lineUTF16Start,
                diagnostics: &diagnostics
            )
            tokens.append(contentsOf: inlineTokens)
            appendLineBreakTokenIfNeeded(lineInfo: lineInfo, lineNumber: lineNumber, tokens: &tokens)
        }

        // 文件末尾未闭合状态检查
        if case .inFrontmatter = state, let startRange = frontmatterStartRange {
            diagnostics.append(MarkdownLexerDiagnostic(
                severity: .warning,
                message: "冒頭のメタデータ区切り（---）が閉じられていません。",
                range: startRange
            ))
        }
        if case .inFencedCodeBlock = state, let startRange = codeFenceStartRange {
            diagnostics.append(MarkdownLexerDiagnostic(
                severity: .warning,
                message: "コードブロックの終了記号が不足しています。",
                range: startRange
            ))
        }

        return MarkdownLexResult(
            tokens: tokens,
            diagnostics: diagnostics,
            lineCount: lines.count,
            totalUTF16Length: markdown.utf16.count,
            lineStartUTF16Offsets: lines.map(\.utf16Start)
        )
    }

    /// 扫描单行或局部片段内的所有日语扩展与标准行内 Markdown 语法。
    ///
    /// 【业务意图】：同时支持标准行内强调、代码、链接及四大特色语法（ルビ注音、双链、原典锚点、Bear 嵌套标签与高亮）。
    /// 【边界条件】：遇到不合法或未闭合标记时自动降级为纯文本 Token 并追加日语诊断提示，不会死循环。
    /// 【副作用说明】：必要时向 `diagnostics` 写入警告条目。
    public func tokenizeInlineSegment(
        _ segment: String,
        lineNumber: Int,
        baseColumn: Int,
        baseUTF16Offset: Int,
        diagnostics: inout [MarkdownLexerDiagnostic]
    ) -> [MarkdownToken] {
        guard !segment.isEmpty else { return [] }

        var result: [MarkdownToken] = []
        var cursor = segment.startIndex
        var currentUTF16 = baseUTF16Offset
        var plainBuffer = ""
        var plainStartUTF16 = baseUTF16Offset

        func flushPlainBuffer() {
            guard !plainBuffer.isEmpty else { return }
            let range = MarkdownSourceRange(
                utf16Start: plainStartUTF16,
                utf16Length: plainBuffer.utf16.count,
                startLine: lineNumber,
                startColumn: baseColumn + (plainStartUTF16 - baseUTF16Offset)
            )
            result.append(MarkdownToken(
                kind: .text(plainBuffer),
                range: range,
                rawLexeme: plainBuffer
            ))
            plainBuffer = ""
        }

        func currentColumn() -> Int {
            baseColumn + (currentUTF16 - baseUTF16Offset)
        }

        while cursor < segment.endIndex {
            let ch = segment[cursor]

            // 1. 反斜杠转义字符
            if ch == "\\" {
                let nextIdx = segment.index(after: cursor)
                if nextIdx < segment.endIndex {
                    let escaped = String(segment[nextIdx])
                    if isEscapableASCIIPunctuation(escaped) {
                        flushPlainBuffer()
                        let raw = "\\" + escaped
                        let len = raw.utf16.count
                        let range = MarkdownSourceRange(
                            utf16Start: currentUTF16,
                            utf16Length: len,
                            startLine: lineNumber,
                            startColumn: currentColumn()
                        )
                        result.append(MarkdownToken(
                            kind: .escapedCharacter(escaped),
                            range: range,
                            rawLexeme: raw
                        ))
                        cursor = segment.index(after: nextIdx)
                        currentUTF16 += len
                        plainStartUTF16 = currentUTF16
                        continue
                    }
                }
            }

            // 2. 行内代码（支持多反引号定界）
            if ch == "`" {
                if let codeMatch = scanInlineCode(in: segment, from: cursor, startUTF16: currentUTF16, line: lineNumber, baseColumn: currentColumn()) {
                    flushPlainBuffer()
                    result.append(codeMatch.token)
                    cursor = codeMatch.nextIndex
                    currentUTF16 = codeMatch.nextUTF16
                    plainStartUTF16 = currentUTF16
                    continue
                }
            }

            // 3. 显式ルビ注音起始符 `｜` + 漢字《ふりがな》
            if ch == "｜" || ch == "|" {
                if let explicitRuby = scanExplicitRuby(
                    in: segment,
                    from: cursor,
                    startUTF16: currentUTF16,
                    lineNumber: lineNumber,
                    column: currentColumn()
                ) {
                    flushPlainBuffer()
                    result.append(explicitRuby.token)
                    cursor = explicitRuby.nextIndex
                    currentUTF16 = explicitRuby.nextUTF16
                    plainStartUTF16 = currentUTF16
                    continue
                }
            }

            // 4. 隐式ルビ注音 `漢字《ふりがな》`：遇到 `《` 时向前追溯 plainBuffer 末尾连续汉字
            if ch == "《" {
                if let implicitRuby = scanImplicitRuby(
                    in: segment,
                    openGuillemetIndex: cursor,
                    guillemetUTF16: currentUTF16,
                    lineNumber: lineNumber,
                    baseColumn: baseColumn,
                    baseUTF16Offset: baseUTF16Offset,
                    precedingPlainBuffer: &plainBuffer,
                    plainStartUTF16: &plainStartUTF16,
                    diagnostics: &diagnostics
                ) {
                    flushPlainBuffer()
                    result.append(implicitRuby.token)
                    cursor = implicitRuby.nextIndex
                    currentUTF16 = implicitRuby.nextUTF16
                    plainStartUTF16 = currentUTF16
                    continue
                }
            }

            // 5. 双向概念链接 `[[概念タイトル]]`
            if ch == "[" && peekNextCharacter(in: segment, after: cursor) == "[" {
                if let wikiMatch = scanWikiConceptLink(
                    in: segment,
                    from: cursor,
                    startUTF16: currentUTF16,
                    lineNumber: lineNumber,
                    column: currentColumn(),
                    diagnostics: &diagnostics
                ) {
                    flushPlainBuffer()
                    result.append(wikiMatch.token)
                    cursor = wikiMatch.nextIndex
                    currentUTF16 = wikiMatch.nextUTF16
                    plainStartUTF16 = currentUTF16
                    continue
                }
            }

            // 6. 原典摘录锚点 `@excerpt(章・ページ)`
            if ch == "@", segment[cursor...].hasPrefix("@excerpt(") {
                if let excerptMatch = scanExcerptAnchor(
                    in: segment,
                    from: cursor,
                    startUTF16: currentUTF16,
                    lineNumber: lineNumber,
                    column: currentColumn(),
                    diagnostics: &diagnostics
                ) {
                    flushPlainBuffer()
                    result.append(excerptMatch.token)
                    cursor = excerptMatch.nextIndex
                    currentUTF16 = excerptMatch.nextUTF16
                    plainStartUTF16 = currentUTF16
                    continue
                }
            }

            // 7. Bear 风格嵌套标签 `#資格/応用情報` 或 `#多語 タグ#`
            if ch == "#", isTagStartBoundary(in: segment, at: cursor, precedingPlain: plainBuffer) {
                if let tagMatch = scanBearNestedTag(
                    in: segment,
                    from: cursor,
                    startUTF16: currentUTF16,
                    lineNumber: lineNumber,
                    column: currentColumn()
                ) {
                    flushPlainBuffer()
                    result.append(tagMatch.token)
                    cursor = tagMatch.nextIndex
                    currentUTF16 = tagMatch.nextUTF16
                    plainStartUTF16 = currentUTF16
                    continue
                }
            }

            // 8. 荧光高亮分隔符 `==`
            if ch == "=" && peekNextCharacter(in: segment, after: cursor) == "=" {
                flushPlainBuffer()
                let nextIdx = segment.index(cursor, offsetBy: 2)
                let range = MarkdownSourceRange(
                    utf16Start: currentUTF16,
                    utf16Length: 2,
                    startLine: lineNumber,
                    startColumn: currentColumn()
                )
                result.append(MarkdownToken(kind: .highlightDelimiter, range: range, rawLexeme: "=="))
                cursor = nextIdx
                currentUTF16 += 2
                plainStartUTF16 = currentUTF16
                continue
            }

            // 9. 删除线分隔符 `~~`
            if ch == "~" && peekNextCharacter(in: segment, after: cursor) == "~" {
                flushPlainBuffer()
                let nextIdx = segment.index(cursor, offsetBy: 2)
                let range = MarkdownSourceRange(
                    utf16Start: currentUTF16,
                    utf16Length: 2,
                    startLine: lineNumber,
                    startColumn: currentColumn()
                )
                result.append(MarkdownToken(kind: .strikethroughDelimiter, range: range, rawLexeme: "~~"))
                cursor = nextIdx
                currentUTF16 += 2
                plainStartUTF16 = currentUTF16
                continue
            }

            // 10. 粗体 / 斜体定界符 `*` 与 `_`
            if ch == "*" || ch == "_" {
                let runCount = countConsecutive(ch, in: segment, from: cursor, limit: 3)
                let shouldEmitDelimiter: Bool
                if ch == "_" {
                    // 防止英文/蛇形标识符 `foo_bar` 中间的下划线误触发斜体
                    shouldEmitDelimiter = isValidUnderscoreDelimiter(in: segment, from: cursor, runCount: runCount)
                } else {
                    shouldEmitDelimiter = true
                }
                if shouldEmitDelimiter {
                    flushPlainBuffer()
                    let marker = String(repeating: ch, count: runCount)
                    let kind: MarkdownTokenKind
                    switch runCount {
                    case 3: kind = .strongEmphasisDelimiter(marker: marker)
                    case 2: kind = .strongDelimiter(marker: marker)
                    default: kind = .emphasisDelimiter(marker: marker)
                    }
                    let range = MarkdownSourceRange(
                        utf16Start: currentUTF16,
                        utf16Length: runCount,
                        startLine: lineNumber,
                        startColumn: currentColumn()
                    )
                    result.append(MarkdownToken(kind: kind, range: range, rawLexeme: marker))
                    cursor = segment.index(cursor, offsetBy: runCount)
                    currentUTF16 += runCount
                    plainStartUTF16 = currentUTF16
                    continue
                }
            }

            // 11. 图片 `![alt](url)` 与 链接 `[label](url)` 与 脚注引用 `[^id]`
            if ch == "!" && peekNextCharacter(in: segment, after: cursor) == "[" {
                if let imgMatch = scanStandardLinkOrImage(
                    in: segment,
                    from: cursor,
                    isImage: true,
                    startUTF16: currentUTF16,
                    lineNumber: lineNumber,
                    column: currentColumn()
                ) {
                    flushPlainBuffer()
                    result.append(imgMatch.token)
                    cursor = imgMatch.nextIndex
                    currentUTF16 = imgMatch.nextUTF16
                    plainStartUTF16 = currentUTF16
                    continue
                }
            }

            if ch == "[" {
                if peekNextCharacter(in: segment, after: cursor) == "^",
                   let fnMatch = scanFootnoteReference(
                    in: segment,
                    from: cursor,
                    startUTF16: currentUTF16,
                    lineNumber: lineNumber,
                    column: currentColumn()
                   ) {
                    flushPlainBuffer()
                    result.append(fnMatch.token)
                    cursor = fnMatch.nextIndex
                    currentUTF16 = fnMatch.nextUTF16
                    plainStartUTF16 = currentUTF16
                    continue
                }
                if let linkMatch = scanStandardLinkOrImage(
                    in: segment,
                    from: cursor,
                    isImage: false,
                    startUTF16: currentUTF16,
                    lineNumber: lineNumber,
                    column: currentColumn()
                ) {
                    flushPlainBuffer()
                    result.append(linkMatch.token)
                    cursor = linkMatch.nextIndex
                    currentUTF16 = linkMatch.nextUTF16
                    plainStartUTF16 = currentUTF16
                    continue
                }
            }

            // 12. 常规字符累积（合并连续空白或正文字符以降低 Token 碎片数）
            if plainBuffer.isEmpty {
                plainStartUTF16 = currentUTF16
            }
            plainBuffer.append(ch)
            currentUTF16 += String(ch).utf16.count
            cursor = segment.index(after: cursor)
        }

        flushPlainBuffer()
        return result
    }
}

// MARK: - 私有行切分与块级扫描辅助

private extension JapaneseMarkdownLexer {
    /// 【职责说明】：封装单行切片及其相对于原文起点的精确 UTF-16 偏移。
    /// 【设计模式】：内部值对象。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    struct LineSlice {
        let content: String
        let utf16Start: Int
        let utf16Length: Int
        let endsWithNewline: Bool
        let newlineUTF16Length: Int
        let newlineRaw: String
    }

    /// 【职责说明】：封装单次行内扩展语法匹配后产生的 Token 与游标推进状态。
    /// 【设计模式】：内部值对象。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    struct InlineScanMatch {
        let token: MarkdownToken
        let nextIndex: String.Index
        let nextUTF16: Int
    }

    /// 按保留真实 UTF-16 起始偏移的方式拆分多行文本（兼容 LF、CR 与单 Character 簇 CRLF）。
    func splitLinesPreservingOffsets(_ text: String) -> [LineSlice] {
        var slices: [LineSlice] = []
        var lineStart = text.startIndex
        var lineStartUTF16 = 0
        var idx = text.startIndex
        var currentUTF16 = 0

        while idx < text.endIndex {
            let ch = text[idx]
            if ch == "\n" || ch == "\r" || ch == "\r\n" {
                let lineContent = String(text[lineStart..<idx])
                let contentUTF16Count = currentUTF16 - lineStartUTF16
                let nlRaw = String(ch)
                let nlUTF16Len = nlRaw.utf16.count
                slices.append(LineSlice(
                    content: lineContent,
                    utf16Start: lineStartUTF16,
                    utf16Length: contentUTF16Count,
                    endsWithNewline: true,
                    newlineUTF16Length: nlUTF16Len,
                    newlineRaw: nlRaw
                ))
                idx = text.index(after: idx)
                currentUTF16 += nlUTF16Len
                lineStart = idx
                lineStartUTF16 = currentUTF16
                continue
            }
            currentUTF16 += String(ch).utf16.count
            idx = text.index(after: idx)
        }

        let endsWithNewlineChar = text.last.map { $0 == "\n" || $0 == "\r" || $0 == "\r\n" } ?? false
        if lineStart < text.endIndex || !endsWithNewlineChar {
            let content = String(text[lineStart..<text.endIndex])
            let len = currentUTF16 - lineStartUTF16
            if !content.isEmpty || slices.isEmpty {
                slices.append(LineSlice(
                    content: content,
                    utf16Start: lineStartUTF16,
                    utf16Length: len,
                    endsWithNewline: false,
                    newlineUTF16Length: 0,
                    newlineRaw: ""
                ))
            }
        }
        return slices
    }

    func appendLineBreakTokenIfNeeded(
        lineInfo: LineSlice,
        lineNumber: Int,
        tokens: inout [MarkdownToken]
    ) {
        guard lineInfo.endsWithNewline else { return }
        let isHardBreak = lineInfo.content.hasSuffix("  ") || lineInfo.content.hasSuffix("\\")
        let breakRange = MarkdownSourceRange(
            utf16Start: lineInfo.utf16Start + lineInfo.utf16Length,
            utf16Length: lineInfo.newlineUTF16Length,
            startLine: lineNumber,
            startColumn: lineInfo.utf16Length + 1
        )
        tokens.append(MarkdownToken(
            kind: isHardBreak ? .hardLineBreak : .softLineBreak,
            range: breakRange,
            rawLexeme: lineInfo.newlineRaw
        ))
    }

    func isBlankLine(_ line: String) -> Bool {
        line.allSatisfy { $0 == " " || $0 == "\t" || $0 == "\u{3000}" }
    }

    func matchCodeFenceOpen(_ line: String) -> (fenceChar: LexerLineScanState.CharacterCode, length: Int, language: String)? {
        let trimmedStart = line.drop(while: { $0 == " " })
        guard line.count - trimmedStart.count <= 3 else { return nil }
        guard let first = trimmedStart.first, first == "`" || first == "~" else { return nil }
        let fenceRun = trimmedStart.prefix(while: { $0 == first })
        guard fenceRun.count >= 3 else { return nil }
        let afterFence = trimmedStart.dropFirst(fenceRun.count)
        let info = String(afterFence).trimmingCharacters(in: .whitespaces)
        if first == "`" && info.contains("`") {
            return nil
        }
        let code: LexerLineScanState.CharacterCode = (first == "`") ? .backtick : .tilde
        return (code, fenceRun.count, info)
    }

    func matchCodeFenceClose(_ line: String, expectedChar: LexerLineScanState.CharacterCode, minLength: Int) -> String? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        let char: Character = (expectedChar == .backtick) ? "`" : "~"
        guard !trimmed.isEmpty, trimmed.allSatisfy({ $0 == char }), trimmed.count >= minLength else {
            return nil
        }
        return line
    }

    func matchBlockquotePrefix(_ line: String) -> (depth: Int, prefixText: String, prefixUTF16Length: Int, remainder: String)? {
        var idx = line.startIndex
        var depth = 0
        var leadingSpaces = 0
        while idx < line.endIndex && line[idx] == " " && leadingSpaces < 3 {
            leadingSpaces += 1
            idx = line.index(after: idx)
        }
        while idx < line.endIndex && line[idx] == ">" {
            depth += 1
            idx = line.index(after: idx)
            if idx < line.endIndex && (line[idx] == " " || line[idx] == "\t") {
                idx = line.index(after: idx)
            }
            var innerSpaces = 0
            while idx < line.endIndex && line[idx] == " " && innerSpaces < 3 {
                innerSpaces += 1
                idx = line.index(after: idx)
            }
        }
        guard depth > 0 else { return nil }
        let prefix = String(line[..<idx])
        let remainder = String(line[idx...])
        return (depth, prefix, prefix.utf16.count, remainder)
    }

    func matchCalloutHeader(_ remainder: String) -> (kind: MarkdownCalloutKind, customTitle: String)? {
        let trimmed = remainder.trimmingCharacters(in: .whitespaces)
        guard trimmed.hasPrefix("[!"), let closeIdx = trimmed.firstIndex(of: "]") else {
            return nil
        }
        let markerStart = trimmed.index(trimmed.startIndex, offsetBy: 2)
        guard markerStart < closeIdx else { return nil }
        let rawMarker = String(trimmed[markerStart..<closeIdx])
        guard rawMarker.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "_" || $0 == "-" }) else {
            return nil
        }
        let afterClose = trimmed.index(after: closeIdx)
        let customTitle = String(trimmed[afterClose...]).trimmingCharacters(in: .whitespaces)
        return (MarkdownCalloutKind.resolve(from: rawMarker), customTitle)
    }

    func matchATXHeading(_ line: String) -> (level: Int, markerRaw: String, markerUTF16Length: Int, titleText: String)? {
        var idx = line.startIndex
        var leadingSpaces = 0
        while idx < line.endIndex && line[idx] == " " && leadingSpaces < 3 {
            leadingSpaces += 1
            idx = line.index(after: idx)
        }
        var hashes = 0
        while idx < line.endIndex && line[idx] == "#" {
            hashes += 1
            idx = line.index(after: idx)
        }
        guard (1...6).contains(hashes) else { return nil }
        guard idx == line.endIndex || line[idx] == " " || line[idx] == "\t" || line[idx] == "\u{3000}" else {
            return nil
        }
        while idx < line.endIndex && (line[idx] == " " || line[idx] == "\t" || line[idx] == "\u{3000}") {
            idx = line.index(after: idx)
        }
        let markerRaw = String(line[..<idx])
        var title = String(line[idx...])
        // 剥离尾随闭合 `#`（符合 CommonMark ATX 规则）
        let trimmedRight = title.replacingOccurrences(of: "\\s+#+$", with: "", options: .regularExpression)
        if trimmedRight != title {
            title = trimmedRight
        }
        return (hashes, markerRaw, markerRaw.utf16.count, title)
    }

    func isThematicBreak(_ line: String) -> Bool {
        let compact = line.filter { $0 != " " && $0 != "\t" }
        guard compact.count >= 3, let first = compact.first else { return false }
        guard first == "-" || first == "*" || first == "_" else { return false }
        return compact.allSatisfy { $0 == first }
    }

    func matchFootnoteDefinition(_ line: String) -> (identifier: String, prefixRaw: String, prefixUTF16Length: Int, remainder: String)? {
        guard line.hasPrefix("[^") else { return nil }
        let start = line.index(line.startIndex, offsetBy: 2)
        guard let closeBracket = line[start...].firstIndex(of: "]") else { return nil }
        let identifier = String(line[start..<closeBracket])
        guard !identifier.isEmpty, !identifier.contains(" ") else { return nil }
        let afterClose = line.index(after: closeBracket)
        guard afterClose < line.endIndex, line[afterClose] == ":" else { return nil }
        var bodyIdx = line.index(after: afterClose)
        while bodyIdx < line.endIndex && (line[bodyIdx] == " " || line[bodyIdx] == "\t") {
            bodyIdx = line.index(after: bodyIdx)
        }
        let prefixRaw = String(line[..<bodyIdx])
        return (identifier, prefixRaw, prefixRaw.utf16.count, String(line[bodyIdx...]))
    }

    func matchListMarker(_ line: String) -> (tokenKind: MarkdownTokenKind, prefixRaw: String, prefixUTF16Length: Int, remainder: String)? {
        var idx = line.startIndex
        var indent = 0
        while idx < line.endIndex && (line[idx] == " " || line[idx] == "\t" || line[idx] == "\u{3000}") {
            indent += (line[idx] == "\t" ? 4 : (line[idx] == "\u{3000}" ? 2 : 1))
            idx = line.index(after: idx)
        }
        guard idx < line.endIndex else { return nil }

        let ch = line[idx]
        // 无序列表与任务列表（支持 `- `, `* `, `+ `, `・ `）
        if ch == "-" || ch == "*" || ch == "+" || ch == "・" {
            let afterBullet = line.index(after: idx)
            if afterBullet < line.endIndex && (line[afterBullet] == " " || line[afterBullet] == "\t" || line[afterBullet] == "\u{3000}") {
                var bodyStart = line.index(after: afterBullet)
                while bodyStart < line.endIndex && (line[bodyStart] == " " || line[bodyStart] == "\t") {
                    bodyStart = line.index(after: bodyStart)
                }
                let rest = String(line[bodyStart...])
                if rest.hasPrefix("[ ] ") || rest.hasPrefix("[x] ") || rest.hasPrefix("[X] ") {
                    let isChecked = !rest.hasPrefix("[ ] ")
                    let taskContentStart = line.index(bodyStart, offsetBy: 4)
                    let prefixRaw = String(line[..<taskContentStart])
                    return (
                        .taskListMarker(indent: indent, isChecked: isChecked),
                        prefixRaw,
                        prefixRaw.utf16.count,
                        String(line[taskContentStart...])
                    )
                }
                let prefixRaw = String(line[..<bodyStart])
                return (
                    .unorderedListMarker(indent: indent, bullet: String(ch)),
                    prefixRaw,
                    prefixRaw.utf16.count,
                    rest
                )
            }
        }

        // 有序列表（支持半角 `1. ` / `1) ` 与全角数字 `１．`）
        var numIdx = idx
        var digits = ""
        while numIdx < line.endIndex, let asciiDigit = normalizedASCIIDigit(line[numIdx]), digits.count < 9 {
            digits.append(asciiDigit)
            numIdx = line.index(after: numIdx)
        }
        if !digits.isEmpty, numIdx < line.endIndex {
            let delim = line[numIdx]
            if delim == "." || delim == ")" || delim == "．" {
                let afterDelim = line.index(after: numIdx)
                if afterDelim < line.endIndex && (line[afterDelim] == " " || line[afterDelim] == "\t" || line[afterDelim] == "\u{3000}") {
                    var bodyStart = line.index(after: afterDelim)
                    while bodyStart < line.endIndex && (line[bodyStart] == " " || line[bodyStart] == "\t") {
                        bodyStart = line.index(after: bodyStart)
                    }
                    let number = Int(digits) ?? 1
                    let prefixRaw = String(line[..<bodyStart])
                    return (
                        .orderedListMarker(indent: indent, number: number, delimiter: String(delim)),
                        prefixRaw,
                        prefixRaw.utf16.count,
                        String(line[bodyStart...])
                    )
                }
            }
        }

        return nil
    }

    func matchTableRow(_ line: String) -> (cells: [String], isDelimiter: Bool, alignments: [MarkdownTableAlignment])? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard trimmed.contains("|") else { return nil }
        // 至少要有外侧或分隔管道符，且非纯文本孤立符号
        let startsWithPipe = trimmed.hasPrefix("|")
        let pipeCount = trimmed.filter { $0 == "|" }.count
        guard startsWithPipe || pipeCount >= 2 else { return nil }

        var rawCells = splitUnescapedPipes(trimmed)
        if trimmed.hasPrefix("|") && !rawCells.isEmpty {
            rawCells.removeFirst()
        }
        if trimmed.hasSuffix("|") && !rawCells.isEmpty {
            rawCells.removeLast()
        }
        guard !rawCells.isEmpty else { return nil }

        let cleanedCells = rawCells.map { $0.trimmingCharacters(in: .whitespaces) }
        var alignments: [MarkdownTableAlignment] = []
        var allDelimiter = true

        for cell in cleanedCells {
            if let align = parseTableAlignmentCell(cell) {
                alignments.append(align)
            } else {
                allDelimiter = false
                alignments.append(.natural)
            }
        }
        return (cleanedCells, allDelimiter, alignments)
    }

    func splitUnescapedPipes(_ text: String) -> [String] {
        var parts: [String] = []
        var current = ""
        var escaped = false
        for ch in text {
            if escaped {
                current.append(ch)
                escaped = false
            } else if ch == "\\" {
                current.append(ch)
                escaped = true
            } else if ch == "|" {
                parts.append(current)
                current = ""
            } else {
                current.append(ch)
            }
        }
        parts.append(current)
        return parts
    }

    func parseTableAlignmentCell(_ cell: String) -> MarkdownTableAlignment? {
        guard !cell.isEmpty else { return nil }
        let leftColon = cell.hasPrefix(":")
        let rightColon = cell.hasSuffix(":")
        var core = cell
        if leftColon { core.removeFirst() }
        if rightColon && !core.isEmpty { core.removeLast() }
        guard !core.isEmpty, core.allSatisfy({ $0 == "-" }) else { return nil }
        switch (leftColon, rightColon) {
        case (true, true): return .center
        case (true, false): return .left
        case (false, true): return .right
        case (false, false): return .natural
        }
    }
}

// MARK: - 私有行内扫描器（四大扩展语法核心）

private extension JapaneseMarkdownLexer {
    func isEscapableASCIIPunctuation(_ s: String) -> Bool {
        guard let scalar = s.unicodeScalars.first, s.unicodeScalars.count == 1 else { return false }
        return "!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~".unicodeScalars.contains(scalar)
    }

    func peekNextCharacter(in text: String, after idx: String.Index) -> Character? {
        let next = text.index(after: idx)
        guard next < text.endIndex else { return nil }
        return text[next]
    }

    func countConsecutive(_ target: Character, in text: String, from start: String.Index, limit: Int) -> Int {
        var count = 0
        var idx = start
        while idx < text.endIndex && text[idx] == target && count < limit {
            count += 1
            idx = text.index(after: idx)
        }
        return count
    }

    func isValidUnderscoreDelimiter(in text: String, from start: String.Index, runCount: Int) -> Bool {
        let beforeChar: Character? = (start > text.startIndex) ? text[text.index(before: start)] : nil
        let afterIdx = text.index(start, offsetBy: runCount)
        let afterChar: Character? = (afterIdx < text.endIndex) ? text[afterIdx] : nil
        let isBeforeASCIIWord = beforeChar.map { $0.isASCII && ($0.isLetter || $0.isNumber) } ?? false
        let isAfterASCIIWord = afterChar.map { $0.isASCII && ($0.isLetter || $0.isNumber) } ?? false
        return !(isBeforeASCIIWord && isAfterASCIIWord)
    }

    func scanInlineCode(
        in text: String,
        from start: String.Index,
        startUTF16: Int,
        line: Int,
        baseColumn: Int
    ) -> InlineScanMatch? {
        var tickCount = 0
        var idx = start
        while idx < text.endIndex && text[idx] == "`" {
            tickCount += 1
            idx = text.index(after: idx)
        }
        guard tickCount > 0 else { return nil }

        var search = idx
        while search < text.endIndex {
            if text[search] == "`" {
                var closeCount = 0
                var closeEnd = search
                while closeEnd < text.endIndex && text[closeEnd] == "`" {
                    closeCount += 1
                    closeEnd = text.index(after: closeEnd)
                }
                if closeCount == tickCount {
                    var codeBody = String(text[idx..<search])
                    if codeBody.count >= 2 && codeBody.hasPrefix(" ") && codeBody.hasSuffix(" ") && !codeBody.allSatisfy({ $0 == " " }) {
                        codeBody.removeFirst()
                        codeBody.removeLast()
                    }
                    let fullRaw = String(text[start..<closeEnd])
                    let utf16Len = fullRaw.utf16.count
                    let range = MarkdownSourceRange(
                        utf16Start: startUTF16,
                        utf16Length: utf16Len,
                        startLine: line,
                        startColumn: baseColumn
                    )
                    let token = MarkdownToken(
                        kind: .inlineCode(code: codeBody, backtickCount: tickCount),
                        range: range,
                        rawLexeme: fullRaw
                    )
                    return InlineScanMatch(token: token, nextIndex: closeEnd, nextUTF16: startUTF16 + utf16Len)
                }
                search = closeEnd
            } else {
                search = text.index(after: search)
            }
        }
        return nil
    }

    /// 解析带显式起点符 `｜漢字《ふりがな》` 的日语注音（半角 `|` 严格限制基底不能含 `[`、`]`、`*` 与空白，绝不吞并双链）。
    func scanExplicitRuby(
        in text: String,
        from start: String.Index,
        startUTF16: Int,
        lineNumber: Int,
        column: Int
    ) -> InlineScanMatch? {
        let openBar = text[start]
        let isHalfWidthPipe = (openBar == "|")
        let maxBaseLength = isHalfWidthPipe ? 16 : 32

        let afterBar = text.index(after: start)
        guard afterBar < text.endIndex else { return nil }

        // 在安全窗口内寻找 `《` 与 `》`
        var scan = afterBar
        var scannedCount = 0
        var openGuillemet: String.Index?
        while scan < text.endIndex && scannedCount < maxBaseLength {
            let ch = text[scan]
            if ch == "《" {
                openGuillemet = scan
                break
            }
            if ch == "｜" || ch == "|" || ch == "\n" || ch == "\r" || ch == "\r\n" || ch == "》" || ch == "[" || ch == "]" {
                return nil
            }
            if isHalfWidthPipe && (ch == "*" || ch.isWhitespace) {
                return nil
            }
            scan = text.index(after: scan)
            scannedCount += 1
        }
        guard let openIdx = openGuillemet else { return nil }
        let baseText = String(text[afterBar..<openIdx])
        guard !baseText.isEmpty else { return nil }

        let readingStart = text.index(after: openIdx)
        guard let closeIdx = text[readingStart...].firstIndex(of: "》") else { return nil }
        let readingText = String(text[readingStart..<closeIdx])
        guard !readingText.isEmpty, readingText.count <= 48, !readingText.contains("《") else {
            return nil
        }

        let nextIdx = text.index(after: closeIdx)
        let raw = String(text[start..<nextIdx])
        let baseUTF16Start = startUTF16 + 1
        let baseUTF16Len = baseText.utf16.count
        let readingUTF16Start = baseUTF16Start + baseUTF16Len + 1
        let readingUTF16Len = readingText.utf16.count

        let fullRange = MarkdownSourceRange(
            utf16Start: startUTF16,
            utf16Length: raw.utf16.count,
            startLine: lineNumber,
            startColumn: column
        )
        let baseRange = MarkdownSourceRange(
            utf16Start: baseUTF16Start,
            utf16Length: baseUTF16Len,
            startLine: lineNumber,
            startColumn: column + 1
        )
        let readingRange = MarkdownSourceRange(
            utf16Start: readingUTF16Start,
            utf16Length: readingUTF16Len,
            startLine: lineNumber,
            startColumn: column + 1 + baseUTF16Len + 1
        )
        let token = MarkdownToken(
            kind: .rubyAnnotation(
                baseText: baseText,
                readingText: readingText,
                hasExplicitBar: true,
                baseRange: baseRange,
                readingRange: readingRange
            ),
            range: fullRange,
            rawLexeme: raw
        )
        return InlineScanMatch(token: token, nextIndex: nextIdx, nextUTF16: startUTF16 + raw.utf16.count)
    }

    /// 解析无 `｜` 的隐式日语ルビ注音 `漢字《ふりがな》`（向前回溯 `precedingPlainBuffer` 中的连续汉字串）。
    func scanImplicitRuby(
        in text: String,
        openGuillemetIndex: String.Index,
        guillemetUTF16: Int,
        lineNumber: Int,
        baseColumn: Int,
        baseUTF16Offset: Int,
        precedingPlainBuffer: inout String,
        plainStartUTF16: inout Int,
        diagnostics: inout [MarkdownLexerDiagnostic]
    ) -> InlineScanMatch? {
        let readingStart = text.index(after: openGuillemetIndex)
        guard let closeIdx = text[readingStart...].firstIndex(of: "》") else {
            let errRange = MarkdownSourceRange(
                utf16Start: guillemetUTF16,
                utf16Length: 1,
                startLine: lineNumber,
                startColumn: baseColumn + (guillemetUTF16 - baseUTF16Offset)
            )
            diagnostics.append(MarkdownLexerDiagnostic(
                severity: .warning,
                message: "ルビの閉じ記号「》」が見つかりません。",
                range: errRange
            ))
            return nil
        }

        let readingText = String(text[readingStart..<closeIdx])
        guard !readingText.isEmpty, readingText.count <= 48, !readingText.contains("《") else {
            return nil
        }

        // 从前文缓冲末尾向前提取连续汉字/踊り字（如「公開鍵暗号」「取り消し」中的连续汉字）
        var splitIndex = precedingPlainBuffer.endIndex
        while splitIndex > precedingPlainBuffer.startIndex {
            let prev = precedingPlainBuffer.index(before: splitIndex)
            if isKanjiOrIterationMark(precedingPlainBuffer[prev]) {
                splitIndex = prev
            } else {
                break
            }
        }

        let baseText = String(precedingPlainBuffer[splitIndex...])
        guard !baseText.isEmpty else {
            return nil
        }

        // 从 plainBuffer 中剥离被ルビ吞并的基底汉字部分
        precedingPlainBuffer.removeSubrange(splitIndex..<precedingPlainBuffer.endIndex)
        let baseUTF16Len = baseText.utf16.count
        let baseUTF16Start = guillemetUTF16 - baseUTF16Len
        let readingUTF16Start = guillemetUTF16 + 1
        let readingUTF16Len = readingText.utf16.count
        let nextIdx = text.index(after: closeIdx)
        let guillemetAndReadingRaw = String(text[openGuillemetIndex..<nextIdx])
        let fullRaw = baseText + guillemetAndReadingRaw
        let fullLen = fullRaw.utf16.count
        let startCol = baseColumn + (baseUTF16Start - baseUTF16Offset)

        let fullRange = MarkdownSourceRange(
            utf16Start: baseUTF16Start,
            utf16Length: fullLen,
            startLine: lineNumber,
            startColumn: startCol
        )
        let baseRange = MarkdownSourceRange(
            utf16Start: baseUTF16Start,
            utf16Length: baseUTF16Len,
            startLine: lineNumber,
            startColumn: startCol
        )
        let readingRange = MarkdownSourceRange(
            utf16Start: readingUTF16Start,
            utf16Length: readingUTF16Len,
            startLine: lineNumber,
            startColumn: startCol + baseUTF16Len + 1
        )
        let token = MarkdownToken(
            kind: .rubyAnnotation(
                baseText: baseText,
                readingText: readingText,
                hasExplicitBar: false,
                baseRange: baseRange,
                readingRange: readingRange
            ),
            range: fullRange,
            rawLexeme: fullRaw
        )
        return InlineScanMatch(token: token, nextIndex: nextIdx, nextUTF16: guillemetUTF16 + guillemetAndReadingRaw.utf16.count)
    }

    /// 解析双向概念链接 `[[概念タイトル]]`、`[[概念タイトル#節]]` 或 `[[概念タイトル|表示名]]`。
    func scanWikiConceptLink(
        in text: String,
        from start: String.Index,
        startUTF16: Int,
        lineNumber: Int,
        column: Int,
        diagnostics: inout [MarkdownLexerDiagnostic]
    ) -> InlineScanMatch? {
        let innerStart = text.index(start, offsetBy: 2)
        guard let closeRange = text[innerStart...].range(of: "]]") else {
            let errRange = MarkdownSourceRange(
                utf16Start: startUTF16,
                utf16Length: 2,
                startLine: lineNumber,
                startColumn: column
            )
            diagnostics.append(MarkdownLexerDiagnostic(
                severity: .warning,
                message: "双方向リンク「[[」に対応する閉じ記号「]]」がありません。",
                range: errRange
            ))
            return nil
        }

        let innerRaw = String(text[innerStart..<closeRange.lowerBound])
        let trimmedInner = innerRaw.trimmingCharacters(in: .whitespaces)
        guard !trimmedInner.isEmpty else {
            let errRange = MarkdownSourceRange(
                utf16Start: startUTF16,
                utf16Length: innerRaw.utf16.count + 4,
                startLine: lineNumber,
                startColumn: column
            )
            diagnostics.append(MarkdownLexerDiagnostic(
                severity: .warning,
                message: "空の概念リンク「[[]]」は遷移先を解決できません。",
                range: errRange
            ))
            return nil
        }

        // 解析 `target#section|alias` 结构
        var targetPart = trimmedInner
        var aliasText: String?
        if let pipeIdx = trimmedInner.firstIndex(of: "|") {
            targetPart = String(trimmedInner[..<pipeIdx]).trimmingCharacters(in: .whitespaces)
            let alias = String(trimmedInner[trimmedInner.index(after: pipeIdx)...]).trimmingCharacters(in: .whitespaces)
            aliasText = alias.isEmpty ? nil : alias
        }

        var title = targetPart
        var sectionAnchor: String?
        if let hashIdx = targetPart.firstIndex(of: "#") {
            title = String(targetPart[..<hashIdx]).trimmingCharacters(in: .whitespaces)
            let sec = String(targetPart[targetPart.index(after: hashIdx)...]).trimmingCharacters(in: .whitespaces)
            sectionAnchor = sec.isEmpty ? nil : sec
        }

        let nextIdx = closeRange.upperBound
        let fullRaw = String(text[start..<nextIdx])
        let fullLen = fullRaw.utf16.count
        let fullRange = MarkdownSourceRange(
            utf16Start: startUTF16,
            utf16Length: fullLen,
            startLine: lineNumber,
            startColumn: column
        )
        let innerRange = MarkdownSourceRange(
            utf16Start: startUTF16 + 2,
            utf16Length: innerRaw.utf16.count,
            startLine: lineNumber,
            startColumn: column + 2
        )
        let token = MarkdownToken(
            kind: .conceptLink(
                targetTitle: title,
                sectionAnchor: sectionAnchor,
                aliasText: aliasText,
                innerRange: innerRange
            ),
            range: fullRange,
            rawLexeme: fullRaw
        )
        return InlineScanMatch(token: token, nextIndex: nextIdx, nextUTF16: startUTF16 + fullLen)
    }

    /// 解析原典摘录锚点 `@excerpt(章・ページ)`（也支持 `@excerpt(書名｜章・p.42)`）。
    func scanExcerptAnchor(
        in text: String,
        from start: String.Index,
        startUTF16: Int,
        lineNumber: Int,
        column: Int,
        diagnostics: inout [MarkdownLexerDiagnostic]
    ) -> InlineScanMatch? {
        let prefix = "@excerpt("
        let bodyStart = text.index(start, offsetBy: prefix.count)
        guard let closeParen = text[bodyStart...].firstIndex(of: ")") else {
            let errRange = MarkdownSourceRange(
                utf16Start: startUTF16,
                utf16Length: prefix.utf16.count,
                startLine: lineNumber,
                startColumn: column
            )
            diagnostics.append(MarkdownLexerDiagnostic(
                severity: .warning,
                message: "@excerpt(...) の閉じ括弧「)」が不足しています。",
                range: errRange
            ))
            return nil
        }

        let bodyRaw = String(text[bodyStart..<closeParen]).trimmingCharacters(in: .whitespaces)
        guard !bodyRaw.isEmpty else {
            let errRange = MarkdownSourceRange(
                utf16Start: startUTF16,
                utf16Length: prefix.utf16.count + 1,
                startLine: lineNumber,
                startColumn: column
            )
            diagnostics.append(MarkdownLexerDiagnostic(
                severity: .warning,
                message: "@excerpt() の章・ページ指定が空です。",
                range: errRange
            ))
            return nil
        }

        let parsed = parseExcerptBody(bodyRaw)
        let nextIdx = text.index(after: closeParen)
        let fullRaw = String(text[start..<nextIdx])
        let fullLen = fullRaw.utf16.count
        let fullRange = MarkdownSourceRange(
            utf16Start: startUTF16,
            utf16Length: fullLen,
            startLine: lineNumber,
            startColumn: column
        )
        let bodyRange = MarkdownSourceRange(
            utf16Start: startUTF16 + prefix.utf16.count,
            utf16Length: String(text[bodyStart..<closeParen]).utf16.count,
            startLine: lineNumber,
            startColumn: column + prefix.utf16.count
        )
        let token = MarkdownToken(
            kind: .excerptAnchor(
                rawContent: bodyRaw,
                documentTitle: parsed.documentTitle,
                chapterLabel: parsed.chapterLabel,
                pageNumber: parsed.pageNumber,
                bodyRange: bodyRange
            ),
            range: fullRange,
            rawLexeme: fullRaw
        )
        return InlineScanMatch(token: token, nextIndex: nextIdx, nextUTF16: startUTF16 + fullLen)
    }

    func parseExcerptBody(_ body: String) -> (documentTitle: String?, chapterLabel: String, pageNumber: Int?) {
        var docTitle: String?
        var locationPart = body

        if let barIdx = body.firstIndex(where: { $0 == "｜" || $0 == "|" }) {
            let titleCandidate = String(body[..<barIdx]).trimmingCharacters(in: .whitespaces)
            if !titleCandidate.isEmpty {
                docTitle = titleCandidate
            }
            locationPart = String(body[body.index(after: barIdx)...]).trimmingCharacters(in: .whitespaces)
        }

        // 支持 `・`、`／`、`,`、`、`、半角与全角空白切分章名与页码
        let separators: [Character] = ["・", "／", ",", "、", " ", "\t", "\u{3000}"]
        let parts = locationPart.split(whereSeparator: { separators.contains($0) })
            .map { String($0).trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        if parts.count >= 2 {
            let lastPart = parts.last ?? ""
            if let page = extractPageNumber(from: lastPart) {
                let chapter = parts.dropLast().joined(separator: "・")
                return (docTitle, chapter.isEmpty ? lastPart : chapter, page)
            }
            return (docTitle, locationPart, extractPageNumber(from: locationPart))
        }

        if let singlePage = extractPageNumber(from: locationPart) {
            return (docTitle, locationPart, singlePage)
        }
        return (docTitle, locationPart, nil)
    }

    func extractPageNumber(from text: String) -> Int? {
        let normalized = normalizeFullWidthDigits(text).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return nil }

        // 优先匹配显式页码前缀/后缀（`p.42` / `P42` / `42頁` / `42ページ`），避免误抓「第3章」中的 3
        let explicitPatterns = [
            #"[pP]\.?\s*(\d{1,5})\b"#,
            #"(\d{1,5})\s*(?:ページ|頁|[pP]\b)"#
        ]
        for pattern in explicitPatterns {
            if let regex = try? NSRegularExpression(pattern: pattern),
               let match = regex.firstMatch(in: normalized, range: NSRange(normalized.startIndex..., in: normalized)),
               match.numberOfRanges >= 2,
               let range = Range(match.range(at: 1), in: normalized),
               let page = Int(normalized[range]) {
                return page
            }
        }

        // 次优兜底：当切片本身仅为纯数字（如 `@excerpt(第3章・42)` 的末段 `"42"`）时直接解析
        if normalized.allSatisfy(\.isNumber), let barePage = Int(normalized) {
            return barePage
        }
        return nil
    }

    func normalizeFullWidthDigits(_ s: String) -> String {
        var result = ""
        for ch in s {
            result.append(normalizedASCIIDigit(ch) ?? ch)
        }
        return result
    }

    /// 判断 `#` 是否位于合法 Bear 嵌套标签起始边界（前接空白或日语标点，且后续非空/非纯十六进制色号）。
    func isTagStartBoundary(in text: String, at hashIndex: String.Index, precedingPlain: String) -> Bool {
        if hashIndex > text.startIndex {
            let prev = text[text.index(before: hashIndex)]
            if prev.isLetter || prev.isNumber || prev == "/" || prev == "\\" || prev == "&" {
                return false
            }
        } else if let lastPreceding = precedingPlain.last {
            if lastPreceding.isLetter || lastPreceding.isNumber {
                return false
            }
        }
        let after = text.index(after: hashIndex)
        guard after < text.endIndex else { return false }
        let nextChar = text[after]
        return !nextChar.isWhitespace && nextChar != "#"
    }

    /// 扫描 Bear 风格嵌套标签（如 `#資格/応用情報`、`#専門/病態生理/循環器`、`#応用 情報#`）。
    func scanBearNestedTag(
        in text: String,
        from start: String.Index,
        startUTF16: Int,
        lineNumber: Int,
        column: Int
    ) -> InlineScanMatch? {
        let bodyStart = text.index(after: start)
        var scan = bodyStart
        var hasClosingHash = false
        var encounteredSpace = false

        // 扫描单次标签或带有闭合 `#` 的含空格 Bear 标签
        while scan < text.endIndex {
            let ch = text[scan]
            if ch == "#" && scan > bodyStart {
                hasClosingHash = true
                scan = text.index(after: scan)
                break
            }
            if isTagTerminator(ch) {
                break
            }
            if ch == " " || ch == "\t" {
                // 若后续存在同行闭合 `#` 且中间不含句读与控制符号，则为 Bear 多词标签；否则在此截断
                if !encounteredSpace, hasClosingBearHashAhead(in: text, from: scan) {
                    encounteredSpace = true
                    scan = text.index(after: scan)
                    continue
                } else {
                    break
                }
            }
            scan = text.index(after: scan)
        }

        let endOfBody = hasClosingHash ? text.index(before: scan) : scan
        var tagBody = String(text[bodyStart..<endOfBody]).trimmingCharacters(in: .whitespaces)
        // 移除末尾可能粘连的斜杠
        while tagBody.hasSuffix("/") {
            tagBody.removeLast()
        }
        guard !tagBody.isEmpty else { return nil }

        // 排除 CSS/HEX 颜色字面量（如 `#F7F5F0`、`#121210`）
        if !hasClosingHash && !tagBody.contains("/") && isLikelyHexColorCode(tagBody) {
            return nil
        }

        // 不含 `/` 的纯数字标签（如 `#12`）也允许作为序号标记还是排除？Bear 不允许纯数字单段标签
        let segments = tagBody.split(separator: "/").map { String($0).trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard !segments.isEmpty else { return nil }
        if segments.count == 1 && segments[0].allSatisfy(\.isNumber) {
            return nil
        }

        let actualEnd = hasClosingHash
            ? scan
            : text.index(bodyStart, offsetBy: tagBody.count)
        let fullRaw = String(text[start..<actualEnd])
        let fullLen = fullRaw.utf16.count
        let range = MarkdownSourceRange(
            utf16Start: startUTF16,
            utf16Length: fullLen,
            startLine: lineNumber,
            startColumn: column
        )
        let token = MarkdownToken(
            kind: .nestedTag(
                fullTag: "#" + segments.joined(separator: "/"),
                segments: segments,
                hasClosingHash: hasClosingHash
            ),
            range: range,
            rawLexeme: fullRaw
        )
        return InlineScanMatch(token: token, nextIndex: actualEnd, nextUTF16: startUTF16 + fullLen)
    }

    func hasClosingBearHashAhead(in text: String, from spaceIdx: String.Index) -> Bool {
        var idx = spaceIdx
        var steps = 0
        while idx < text.endIndex && steps < 40 {
            let ch = text[idx]
            if ch == "#" {
                return true
            }
            if isTagTerminator(ch) || ch == "\n" {
                return false
            }
            idx = text.index(after: idx)
            steps += 1
        }
        return false
    }

    func isTagTerminator(_ ch: Character) -> Bool {
        switch ch {
        case "。", "、", "，", "．", ".", ",", "!", "?", "！", "？",
             "「", "」", "『", "』", "（", "）", "(", ")", "[", "]",
             "{", "}", "<", ">", "《", "》", ":", ";", "：", "；",
             "\"", "'", "`", "~", "=", "*", "@", "\\", "|":
            return true
        default:
            return false
        }
    }

    func isLikelyHexColorCode(_ s: String) -> Bool {
        guard s.count == 3 || s.count == 6 || s.count == 8 else { return false }
        return s.unicodeScalars.allSatisfy { scalar in
            (0x30...0x39).contains(scalar.value)
                || (0x41...0x46).contains(scalar.value)
                || (0x61...0x66).contains(scalar.value)
        }
    }

    func scanStandardLinkOrImage(
        in text: String,
        from start: String.Index,
        isImage: Bool,
        startUTF16: Int,
        lineNumber: Int,
        column: Int
    ) -> InlineScanMatch? {
        let labelStart = text.index(start, offsetBy: isImage ? 2 : 1)
        guard let closeBracket = text[labelStart...].firstIndex(of: "]") else { return nil }
        let afterBracket = text.index(after: closeBracket)
        guard afterBracket < text.endIndex, text[afterBracket] == "(" else { return nil }
        let urlStart = text.index(after: afterBracket)
        guard let closeParen = text[urlStart...].firstIndex(of: ")") else { return nil }

        let label = String(text[labelStart..<closeBracket])
        let destination = String(text[urlStart..<closeParen]).trimmingCharacters(in: .whitespaces)
        let nextIdx = text.index(after: closeParen)
        let fullRaw = String(text[start..<nextIdx])
        let fullLen = fullRaw.utf16.count
        let range = MarkdownSourceRange(
            utf16Start: startUTF16,
            utf16Length: fullLen,
            startLine: lineNumber,
            startColumn: column
        )
        let token = MarkdownToken(
            kind: .link(label: label, destination: destination, isImage: isImage),
            range: range,
            rawLexeme: fullRaw
        )
        return InlineScanMatch(token: token, nextIndex: nextIdx, nextUTF16: startUTF16 + fullLen)
    }

    func scanFootnoteReference(
        in text: String,
        from start: String.Index,
        startUTF16: Int,
        lineNumber: Int,
        column: Int
    ) -> InlineScanMatch? {
        let idStart = text.index(start, offsetBy: 2)
        guard let closeBracket = text[idStart...].firstIndex(of: "]") else { return nil }
        let identifier = String(text[idStart..<closeBracket])
        guard !identifier.isEmpty, !identifier.contains(" "), identifier.count <= 24 else { return nil }
        let nextIdx = text.index(after: closeBracket)
        let fullRaw = String(text[start..<nextIdx])
        let fullLen = fullRaw.utf16.count
        let range = MarkdownSourceRange(
            utf16Start: startUTF16,
            utf16Length: fullLen,
            startLine: lineNumber,
            startColumn: column
        )
        let token = MarkdownToken(
            kind: .footnoteReference(identifier: identifier),
            range: range,
            rawLexeme: fullRaw
        )
        return InlineScanMatch(token: token, nextIndex: nextIdx, nextUTF16: startUTF16 + fullLen)
    }

    /// 判断字符是否为中日韩汉字（含 Ext A–H 与兼容表意文字）或日语汉字重复/计数符号（々、ヶ、ヵ、〆、〇）。
    func isKanjiOrIterationMark(_ ch: Character) -> Bool {
        DocumentFormattingSupport.isKanjiOrJapaneseIterationMark(ch)
    }

    func normalizedASCIIDigit(_ ch: Character) -> Character? {
        guard let scalar = ch.unicodeScalars.first, ch.unicodeScalars.count == 1 else { return nil }
        let v = scalar.value
        if (0x30...0x39).contains(v) {
            return ch
        }
        if (0xFF10...0xFF19).contains(v) {
            if let ascii = UnicodeScalar(v - 0xFF10 + 0x30) {
                return Character(ascii)
            }
        }
        return nil
    }
}
