import Foundation
import SwiftUI
import UIKit

/// 【职责说明】：Markdown 语法高亮渲染模式（源码编辑 1:1 偏移对齐模式 vs 洁净阅读模式）。
/// 【设计模式】：模式枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum MarkdownHighlightMode: String, Sendable, Hashable, Codable {
    /// 保留全部 Markdown 与扩展符号，确保 UTF-16 字符索引与编辑器光标完全一致。
    case liveSourceEditor
    /// 隐藏冗余控制符，仅展示格式化后的优雅和纸/墨黑日语排版。
    case cleanReaderPreview
}

/// 【职责说明】：语法高亮可配置排版选项。
/// 【设计模式】：配置值对象 (Configuration Object)。
/// 【设计原则】：遵循开闭原则(OCP)。
public struct MarkdownHighlightOptions: Sendable, Hashable {
    public var mode: MarkdownHighlightMode
    public var baseFontSize: Double
    public var lineSpacingMultiplier: Double
    public var showRubyReadings: Bool
    public var dimSyntaxPunctuation: Bool
    public var highlightJargonSuggestions: Bool

    public init(
        mode: MarkdownHighlightMode = .liveSourceEditor,
        baseFontSize: Double = 16.0,
        lineSpacingMultiplier: Double = 1.62,
        showRubyReadings: Bool = true,
        dimSyntaxPunctuation: Bool = true,
        highlightJargonSuggestions: Bool = true
    ) {
        self.mode = mode
        self.baseFontSize = max(12.0, min(28.0, baseFontSize))
        self.lineSpacingMultiplier = max(1.1, min(2.4, lineSpacingMultiplier))
        self.showRubyReadings = showRubyReadings
        self.dimSyntaxPunctuation = dimSyntaxPunctuation
        self.highlightJargonSuggestions = highlightJargonSuggestions
    }
}

/// 【职责说明】：在 `AttributedString` 中标记被三眼诊断检出的专业术语与平易化替换建议。
/// 【设计模式】：自定义属性键 (AttributedString Custom Key)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 要求。
public enum KataruJargonAnnotationKey: AttributedStringKey {
    public typealias Value = String
    public static let name = "jp.katarunote.attr.jargonSuggestion"
}

/// 【职责说明】：在 `AttributedString` 中标记语义片段类别（如双链、原典摘录、嵌套标签、ルビ注音）。
/// 【设计模式】：自定义属性键。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum KataruSemanticSpanKey: AttributedStringKey {
    public typealias Value = String
    public static let name = "jp.katarunote.attr.semanticSpan"
}

/// 【职责说明】：编辑器中可供点击或悬停交互的结构化范围元数据（跳转双链、打开原典页、弹出术语改写卡）。
/// 【设计模式】：交互元数据值对象。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)。
public struct MarkdownInteractiveSpan: Identifiable, Sendable, Hashable {
    /// 【职责说明】：交互式标注的语义分类载荷。
    /// 【设计模式】：关联值枚举。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public enum SpanKind: Sendable, Hashable {
        case conceptLink(targetTitle: String, sectionAnchor: String?)
        case excerptAnchor(documentTitle: String?, chapterLabel: String, pageNumber: Int?)
        case nestedTag(fullTag: String)
        case rubyAnnotation(baseText: String, readingText: String)
        case jargonWarning(suggestion: JargonRewriteSuggestion)
        case gapHighlight(category: GapCategory, title: String)
    }

    public let id: UUID
    public let kind: SpanKind
    public let utf16Start: Int
    public let utf16Length: Int
    public let displayText: String

    public init(
        id: UUID = UUID(),
        kind: SpanKind,
        utf16Start: Int,
        utf16Length: Int,
        displayText: String
    ) {
        self.id = id
        self.kind = kind
        self.utf16Start = max(0, utf16Start)
        self.utf16Length = max(0, utf16Length)
        self.displayText = displayText
    }
}

/// 【职责说明】：语法高亮引擎输出的结构化结果包（富文本 + AST + 可交互坐标索引）。
/// 【设计模式】：聚合输出模型。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MarkdownHighlightResult: Sendable {
    public let attributedString: AttributedString
    public let ast: MarkdownDocumentAST
    public let interactiveSpans: [MarkdownInteractiveSpan]
    public let appliedJargonCount: Int

    public init(
        attributedString: AttributedString,
        ast: MarkdownDocumentAST,
        interactiveSpans: [MarkdownInteractiveSpan],
        appliedJargonCount: Int
    ) {
        self.attributedString = attributedString
        self.ast = ast
        self.interactiveSpans = interactiveSpans
        self.appliedJargonCount = appliedJargonCount
    }
}

/// 【职责说明】：日语 Markdown 语法高亮器协议，支持按主题调色板与术语诊断结果渲染富文本。
/// 【设计模式】：策略模式接口 (Strategy Interface)。
/// 【设计原则】：遵循接口隔离原则(ISP)与依赖倒置原则(DIP)。
public protocol IMarkdownSyntaxHighlighter: Sendable {
    /// 根据传入 `KataruPalette`（适配 Light 和紙 与 Dark 墨黒）渲染结构化 `AttributedString` 并叠加术语警告。
    ///
    /// 【业务意图】：为 SwiftUI 阅读器与双栏编辑预览提供统一语义着色和术语提示标记。
    /// 【边界条件】：空字符串返回空富文本；越界术语位置不引起崩溃。
    /// 【副作用说明】：纯函数无副作用。
    func highlight(
        markdown: String,
        palette: KataruPalette,
        jargonSuggestions: [JargonRewriteSuggestion],
        options: MarkdownHighlightOptions
    ) -> MarkdownHighlightResult

    /// 叠加三眼诊断全部漏洞片段（用語逃げ・因果断層・境界脆弱）的高级高亮渲染入口。
    ///
    /// 【业务意图】：同步在正文中可视化所有认知漏洞区间及可交互锚点。
    /// 【边界条件】：支持源码 1:1 对齐与洁净阅读双模式。
    /// 【副作用说明】：纯函数无副作用。
    func highlight(
        markdown: String,
        palette: KataruPalette,
        jargonSuggestions: [JargonRewriteSuggestion],
        gaps: [DetectedGap],
        options: MarkdownHighlightOptions
    ) -> MarkdownHighlightResult

    /// 为 UIKit 编辑器（`UITextView` / `NSTextStorage`）生成精确匹配主题颜色与行距的 `NSAttributedString`。
    ///
    /// 【业务意图】：驱动原生高性能日语 Markdown 源码编辑器的实时着色、字体层级与下划线提示。
    /// 【边界条件】：传入失效区间或空文本时安全降级处理。
    /// 【副作用说明】：纯函数无副作用。
    func makeUIKitAttributedString(
        markdown: String,
        palette: KataruPalette,
        jargonSuggestions: [JargonRewriteSuggestion],
        gaps: [DetectedGap],
        options: MarkdownHighlightOptions
    ) -> NSAttributedString
}

/// 【职责说明】：基于词法 Token 流与 AST 语义树的多模式日语 Markdown 语法高亮渲染器。
/// 【设计模式】：模板状态机 + 双目标适配器 (Unified Token Pipeline + Target Adapter)。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP)与代码复用原则(DRY)，所有色值均源自 `KataruPalette` 语义令牌。
public struct MarkdownSyntaxHighlighter: IMarkdownSyntaxHighlighter {
    private let lexer: IJapaneseMarkdownLexer
    private let parser: IMarkdownAstParser

    public init(
        lexer: IJapaneseMarkdownLexer = JapaneseMarkdownLexer(),
        parser: IMarkdownAstParser = JapaneseMarkdownAstParser()
    ) {
        self.lexer = lexer
        self.parser = parser
    }

    /// 渲染带术语警告标注的 SwiftUI `AttributedString`。
    ///
    /// 【业务意图】：在和纸/墨黑纸面上清晰区分标题、ルビ、双向概念链接、原典锚点、嵌套标签与学术提示块，并高亮术语风险。
    /// 【边界条件】：当 `markdown` 为空时返回空 `AttributedString`；当术语偏移过期越界时安全钳制跳过。
    /// 【副作用说明】：纯函数无副作用。
    public func highlight(
        markdown: String,
        palette: KataruPalette,
        jargonSuggestions: [JargonRewriteSuggestion] = [],
        options: MarkdownHighlightOptions = MarkdownHighlightOptions()
    ) -> MarkdownHighlightResult {
        highlight(
            markdown: markdown,
            palette: palette,
            jargonSuggestions: jargonSuggestions,
            gaps: [],
            options: options
        )
    }

    /// 渲染同时叠加术语建议与三眼诊断漏洞的完整高亮结果。
    ///
    /// 【业务意图】：将实时编辑内容与三眼诊断结果直接融合到编辑器与阅读视图。
    /// 【边界条件】：在 `.liveSourceEditor` 模式下严格保持与原始文本 1:1 UTF-16 对齐；在 `.cleanReaderPreview` 下剥离控制符号并完整保留交互锚点。
    /// 【副作用说明】：纯函数无副作用。
    public func highlight(
        markdown: String,
        palette: KataruPalette,
        jargonSuggestions: [JargonRewriteSuggestion] = [],
        gaps: [DetectedGap] = [],
        options: MarkdownHighlightOptions = MarkdownHighlightOptions()
    ) -> MarkdownHighlightResult {
        let ast = parser.parse(markdown)
        guard !markdown.isEmpty else {
            return MarkdownHighlightResult(
                attributedString: AttributedString(""),
                ast: ast,
                interactiveSpans: [],
                appliedJargonCount: 0
            )
        }

        switch options.mode {
        case .liveSourceEditor:
            let lexResult = lexer.tokenize(markdown)
            let target = SwiftUIHighlightTarget(markdown: markdown, palette: palette, options: options)
            let outcome = runUnifiedTokenHighlighter(
                markdown: markdown,
                tokens: lexResult.tokens,
                palette: palette,
                jargonSuggestions: jargonSuggestions,
                gaps: gaps,
                options: options,
                target: target
            )
            return MarkdownHighlightResult(
                attributedString: target.attributed,
                ast: ast,
                interactiveSpans: outcome.interactiveSpans,
                appliedJargonCount: outcome.appliedJargonCount
            )

        case .cleanReaderPreview:
            return renderCleanReaderPreview(
                ast: ast,
                palette: palette,
                jargonSuggestions: jargonSuggestions,
                gaps: gaps,
                options: options
            )
        }
    }

    /// 为 UIKit `UITextView` 构建精确的 `NSAttributedString`（含段落行距、波浪下划线提示、等宽代码区）。
    ///
    /// 【业务意图】：支撑 iPhone/iPad 高性能日语 Markdown 源码编辑器的实时着色与波浪提醒。
    /// 【边界条件】：即使传入超大笔记或越界建议，也不会产生 `NSRange` 异常崩溃。
    /// 【副作用说明】：纯函数无副作用。
    public func makeUIKitAttributedString(
        markdown: String,
        palette: KataruPalette,
        jargonSuggestions: [JargonRewriteSuggestion] = [],
        gaps: [DetectedGap] = [],
        options: MarkdownHighlightOptions = MarkdownHighlightOptions()
    ) -> NSAttributedString {
        guard !markdown.isEmpty else {
            return NSAttributedString(string: "")
        }

        let lexResult = lexer.tokenize(markdown)
        let target = UIKitHighlightTarget(markdown: markdown, palette: palette, options: options)
        _ = runUnifiedTokenHighlighter(
            markdown: markdown,
            tokens: lexResult.tokens,
            palette: palette,
            jargonSuggestions: jargonSuggestions,
            gaps: gaps,
            options: options,
            target: target
        )
        return target.mutableAttributed
    }

    /// 解析整篇日语 Markdown 并返回不可变块级 AST 树（供富文本排版阅览视图复用）。
    ///
    /// 【业务意图】：让 Bear 风格所见即所得排版引擎与源码高亮引擎共享同一份 AST 解析契约。
    /// 【边界条件】：空字符串返回空 `blocks` 与零统计量。
    /// 【副作用说明】：纯函数无副作用。
    public func parseAST(_ markdown: String) -> MarkdownDocumentAST {
        parser.parse(markdown)
    }

    /// 将行内 AST 节点序列渲染为高对比度 SwiftUI `AttributedString`。
    ///
    /// 【业务意图】：供 `BearComposedMarkdownView` 对标题、段落、列表项与表格单元格直接输出平滑行内富文本，彻底隐藏源码符号。
    /// 【边界条件】：在暗色模式下自动选用 `*Readable` 高对比语义色并柔化概念链接底色。
    /// 【副作用说明】：纯函数无副作用。
    public func renderInlineAttributedString(
        _ inlines: [MarkdownInlineNode],
        palette: KataruPalette,
        fontSize: Double,
        showRubyReadings: Bool = false,
        baseColor: Color? = nil,
        baseWeight: Font.Weight = .regular
    ) -> AttributedString {
        var output = AttributedString()
        var spans: [MarkdownInteractiveSpan] = []
        var container = AttributeContainer()
        container.font = .system(size: fontSize, weight: baseWeight)
        container.foregroundColor = baseColor ?? palette.inkPrimary

        let options = MarkdownHighlightOptions(
            mode: .cleanReaderPreview,
            baseFontSize: fontSize,
            lineSpacingMultiplier: 1.62,
            showRubyReadings: showRubyReadings,
            dimSyntaxPunctuation: true,
            highlightJargonSuggestions: false
        )
        appendRenderedInlines(
            inlines,
            baseContainer: container,
            into: &output,
            spans: &spans,
            palette: palette,
            options: options
        )
        return output
    }

    /// 获取学术提示块在当前明暗调色板下的高对比度强调色。
    ///
    /// 【业务意图】：统一 Callout 竖条、标题与图标在浅色和紙与深色墨黒下的语义识别色。
    /// 【边界条件】：在暗黑模式下自动映射至 `*Readable` 提亮色阶以保障 WCAG 对比度。
    /// 【副作用说明】：纯函数无副作用。
    public func swiftUICalloutAccent(kind: MarkdownCalloutKind, palette: KataruPalette) -> Color {
        swiftUICalloutColor(kind: kind, palette: palette)
    }
}

// MARK: - 统一源码高亮目标协议与双渲染器适配

/// 【职责说明】：语法高亮字形与排印层级角色描述符。
/// 【设计模式】：值描述符。
/// 【设计原则】：遵循单一职责原则(SRP)。
private enum HighlightFontRole {
    case body(bold: Bool, italic: Bool)
    case heading(level: Int)
    case monospaced(scale: Double, weight: Font.Weight)
    case roundedMetric(scale: Double, weight: Font.Weight)
    case rubyReading(scale: Double)
}

/// 【职责说明】：语法高亮下划线与波浪点线样式角色描述符。
/// 【设计模式】：值描述符。
/// 【设计原则】：遵循单一职责原则(SRP)。
private enum HighlightUnderlineRole {
    case solid(opacity: Double)
    case dot(opacity: Double)
    case dash(opacity: Double)
}

/// 【职责说明】：统一 SwiftUI `AttributedString` 与 UIKit `NSMutableAttributedString` 着色写入目标抽象。
/// 【设计模式】：目标适配器协议 (Target Adapter Protocol)。
/// 【设计原则】：遵循依赖倒置原则(DIP)与代码复用原则(DRY)。
private protocol HighlightRenderTarget: AnyObject {
    func setForeground(_ color: Color, in range: MarkdownSourceRange)
    func setBackground(_ color: Color, in range: MarkdownSourceRange)
    func setFont(_ role: HighlightFontRole, in range: MarkdownSourceRange)
    func setUnderline(_ role: HighlightUnderlineRole, color: Color, in range: MarkdownSourceRange)
    func setStrikethrough(color: Color, in range: MarkdownSourceRange)
    func setLink(_ url: URL, in range: MarkdownSourceRange)
    func setSemanticTag(_ value: String, in range: MarkdownSourceRange)
    func setJargonAnnotation(_ value: String, in range: MarkdownSourceRange)
}

/// 【职责说明】：面向 SwiftUI `AttributedString` 的源码高亮写入适配器。
/// 【设计模式】：适配器模式 (Adapter)。
/// 【设计原则】：遵循单一职责原则(SRP)。
private final class SwiftUIHighlightTarget: HighlightRenderTarget {
    private let markdown: String
    private let palette: KataruPalette
    private let options: MarkdownHighlightOptions
    var attributed: AttributedString

    init(markdown: String, palette: KataruPalette, options: MarkdownHighlightOptions) {
        self.markdown = markdown
        self.palette = palette
        self.options = options
        var base = AttributedString(markdown)
        base.font = KataruTypography.bodyJapanese(baseSize: options.baseFontSize)
        base.foregroundColor = palette.inkPrimary
        self.attributed = base
    }

    func setForeground(_ color: Color, in range: MarkdownSourceRange) {
        guard let r = attributedRange(for: range) else { return }
        attributed[r].foregroundColor = color
    }

    func setBackground(_ color: Color, in range: MarkdownSourceRange) {
        guard let r = attributedRange(for: range) else { return }
        attributed[r].backgroundColor = color
    }

    func setFont(_ role: HighlightFontRole, in range: MarkdownSourceRange) {
        guard let r = attributedRange(for: range) else { return }
        attributed[r].font = resolveSwiftUIFont(role)
    }

    func setUnderline(_ role: HighlightUnderlineRole, color: Color, in range: MarkdownSourceRange) {
        guard let r = attributedRange(for: range) else { return }
        switch role {
        case .solid(let opacity):
            attributed[r].underlineStyle = Text.LineStyle(pattern: .solid, color: color.opacity(opacity))
        case .dot(let opacity):
            attributed[r].underlineStyle = Text.LineStyle(pattern: .dot, color: color.opacity(opacity))
        case .dash(let opacity):
            attributed[r].underlineStyle = Text.LineStyle(pattern: .dash, color: color.opacity(opacity))
        }
    }

    func setStrikethrough(color: Color, in range: MarkdownSourceRange) {
        guard let r = attributedRange(for: range) else { return }
        attributed[r].strikethroughStyle = Text.LineStyle(pattern: .solid, color: color)
    }

    func setLink(_ url: URL, in range: MarkdownSourceRange) {
        guard let r = attributedRange(for: range) else { return }
        attributed[r].link = url
    }

    func setSemanticTag(_ value: String, in range: MarkdownSourceRange) {
        guard let r = attributedRange(for: range) else { return }
        attributed[r][KataruSemanticSpanKey.self] = value
    }

    func setJargonAnnotation(_ value: String, in range: MarkdownSourceRange) {
        guard let r = attributedRange(for: range) else { return }
        attributed[r][KataruJargonAnnotationKey.self] = value
    }

    private func attributedRange(for sourceRange: MarkdownSourceRange) -> Range<AttributedString.Index>? {
        guard let strRange = sourceRange.stringRange(in: markdown),
              let lower = AttributedString.Index(strRange.lowerBound, within: attributed),
              let upper = AttributedString.Index(strRange.upperBound, within: attributed),
              lower < upper else {
            return nil
        }
        return lower..<upper
    }

    private func resolveSwiftUIFont(_ role: HighlightFontRole) -> Font {
        switch role {
        case .body(let bold, let italic):
            if bold && italic { return .system(size: options.baseFontSize, weight: .bold).italic() }
            if bold { return .system(size: options.baseFontSize, weight: .bold) }
            if italic { return .system(size: options.baseFontSize, weight: .regular).italic() }
            return KataruTypography.bodyJapanese(baseSize: options.baseFontSize)
        case .heading(let level):
            return headingSwiftUIFont(level: level, baseSize: options.baseFontSize)
        case .monospaced(let scale, let weight):
            return .system(size: options.baseFontSize * scale, weight: weight, design: .monospaced)
        case .roundedMetric(let scale, let weight):
            return .system(size: options.baseFontSize * scale, weight: weight, design: .rounded).monospacedDigit()
        case .rubyReading(let scale):
            return .system(size: max(10.5, options.baseFontSize * scale), weight: .medium)
        }
    }
}

/// 【职责说明】：面向 UIKit `NSMutableAttributedString` 的源码高亮写入适配器。
/// 【设计模式】：适配器模式 (Adapter)。
/// 【设计原则】：遵循单一职责原则(SRP)。
private final class UIKitHighlightTarget: HighlightRenderTarget {
    let mutableAttributed: NSMutableAttributedString
    private let options: MarkdownHighlightOptions

    init(markdown: String, palette: KataruPalette, options: MarkdownHighlightOptions) {
        self.options = options
        let mutable = NSMutableAttributedString(string: markdown)
        let totalRange = NSRange(location: 0, length: mutable.length)
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineHeightMultiple = CGFloat(options.lineSpacingMultiplier)
        paragraphStyle.lineBreakMode = .byWordWrapping

        mutable.addAttributes([
            .font: UIFont.systemFont(ofSize: CGFloat(options.baseFontSize), weight: .regular),
            .foregroundColor: UIColor(palette.inkPrimary),
            .paragraphStyle: paragraphStyle
        ], range: totalRange)
        self.mutableAttributed = mutable
    }

    func setForeground(_ color: Color, in range: MarkdownSourceRange) {
        let nsRange = clampedNSRange(range)
        guard nsRange.length > 0 else { return }
        mutableAttributed.addAttribute(.foregroundColor, value: UIColor(color), range: nsRange)
    }

    func setBackground(_ color: Color, in range: MarkdownSourceRange) {
        let nsRange = clampedNSRange(range)
        guard nsRange.length > 0 else { return }
        mutableAttributed.addAttribute(.backgroundColor, value: UIColor(color), range: nsRange)
    }

    func setFont(_ role: HighlightFontRole, in range: MarkdownSourceRange) {
        let nsRange = clampedNSRange(range)
        guard nsRange.length > 0 else { return }
        mutableAttributed.addAttribute(.font, value: resolveUIKitFont(role), range: nsRange)
    }

    func setUnderline(_ role: HighlightUnderlineRole, color: Color, in range: MarkdownSourceRange) {
        let nsRange = clampedNSRange(range)
        guard nsRange.length > 0 else { return }
        let styleRaw: Int
        let alpha: Double
        switch role {
        case .solid(let opacity):
            styleRaw = NSUnderlineStyle.single.rawValue
            alpha = opacity
        case .dot(let opacity):
            styleRaw = NSUnderlineStyle.patternDot.rawValue | NSUnderlineStyle.single.rawValue
            alpha = opacity
        case .dash(let opacity):
            styleRaw = NSUnderlineStyle.patternDash.rawValue | NSUnderlineStyle.single.rawValue
            alpha = opacity
        }
        mutableAttributed.addAttributes([
            .underlineStyle: styleRaw,
            .underlineColor: UIColor(color.opacity(alpha))
        ], range: nsRange)
    }

    func setStrikethrough(color: Color, in range: MarkdownSourceRange) {
        let nsRange = clampedNSRange(range)
        guard nsRange.length > 0 else { return }
        mutableAttributed.addAttributes([
            .strikethroughStyle: NSUnderlineStyle.single.rawValue,
            .strikethroughColor: UIColor(color)
        ], range: nsRange)
    }

    func setLink(_ url: URL, in range: MarkdownSourceRange) {
        let nsRange = clampedNSRange(range)
        guard nsRange.length > 0 else { return }
        mutableAttributed.addAttribute(.link, value: url, range: nsRange)
    }

    func setSemanticTag(_ value: String, in range: MarkdownSourceRange) {
        // UIKit 文本存储无需注入 SwiftUI 自定义 AttributedStringKey
        _ = (value, range)
    }

    func setJargonAnnotation(_ value: String, in range: MarkdownSourceRange) {
        _ = (value, range)
    }

    private func clampedNSRange(_ range: MarkdownSourceRange) -> NSRange {
        let maxLen = mutableAttributed.length
        let loc = min(maxLen, max(0, range.utf16Start))
        let len = min(maxLen - loc, max(0, range.utf16Length))
        return NSRange(location: loc, length: len)
    }

    private func resolveUIKitFont(_ role: HighlightFontRole) -> UIFont {
        switch role {
        case .body(let bold, let italic):
            let size = CGFloat(options.baseFontSize)
            var traits: UIFontDescriptor.SymbolicTraits = []
            if bold { traits.insert(.traitBold) }
            if italic { traits.insert(.traitItalic) }
            let base = UIFont.systemFont(ofSize: size, weight: bold ? .bold : .regular)
            if !traits.isEmpty, let descriptor = base.fontDescriptor.withSymbolicTraits(traits) {
                return UIFont(descriptor: descriptor, size: size)
            }
            return base
        case .heading(let level):
            let multiplier = headingScale(for: level)
            let size = CGFloat(options.baseFontSize * multiplier)
            return PDFDrawingSupport.serifFont(size: size, weight: level <= 2 ? .bold : .semibold)
        case .monospaced(let scale, let weight):
            return UIFont.monospacedSystemFont(ofSize: CGFloat(options.baseFontSize * scale), weight: uiKitWeight(weight))
        case .roundedMetric(let scale, let weight):
            return UIFont.monospacedDigitSystemFont(ofSize: CGFloat(options.baseFontSize * scale), weight: uiKitWeight(weight))
        case .rubyReading(let scale):
            return UIFont.systemFont(ofSize: CGFloat(max(10.5, options.baseFontSize * scale)), weight: .medium)
        }
    }

    private func uiKitWeight(_ weight: Font.Weight) -> UIFont.Weight {
        switch weight {
        case .bold: return .bold
        case .semibold: return .semibold
        case .medium: return .medium
        default: return .regular
        }
    }
}

// MARK: - 单一令牌着色状态机与配对定界符匹配

private func headingScale(for level: Int) -> Double {
    switch level {
    case 1: return 1.65
    case 2: return 1.38
    case 3: return 1.18
    default: return 1.06
    }
}

private func headingSwiftUIFont(level: Int, baseSize: Double) -> Font {
    .system(size: baseSize * headingScale(for: level), weight: level <= 2 ? .bold : .semibold, design: .serif)
}

private extension MarkdownSyntaxHighlighter {
    /// 【职责说明】：需要成对匹配才生效的行内定界符类别枚举。
    /// 【设计模式】：值描述符。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    enum PairedDelimiterCategory: Equatable {
        case strong(String)
        case emphasis(String)
        case strongEmphasis(String)
        case strikethrough
        case highlight
    }

    /// 预扫描并配对行内定界符，防止孤立算术 `*`（如 `2 * 3`）或未闭合 `==` 污染后续正文。
    func computePairedDelimiterTokenIDs(in tokens: [MarkdownToken], source: String) -> Set<UUID> {
        var paired: Set<UUID> = []
        var stack: [(id: UUID, kind: PairedDelimiterCategory)] = []

        func isIsolatedAroundSpace(_ range: MarkdownSourceRange) -> Bool {
            guard let strRange = range.stringRange(in: source) else { return false }
            let beforeSpace = strRange.lowerBound == source.startIndex
                ? true
                : source[source.index(before: strRange.lowerBound)].isWhitespace
            let afterSpace = strRange.upperBound == source.endIndex
                ? true
                : source[strRange.upperBound].isWhitespace
            return beforeSpace && afterSpace
        }

        func handleDelimiter(token: MarkdownToken, category: PairedDelimiterCategory, checkFlanking: Bool) {
            if checkFlanking && isIsolatedAroundSpace(token.range) {
                return
            }
            if let openerIdx = stack.lastIndex(where: { $0.kind == category }) {
                paired.insert(stack[openerIdx].id)
                paired.insert(token.id)
                stack.removeSubrange(openerIdx..<stack.count)
            } else {
                stack.append((token.id, category))
            }
        }

        for token in tokens {
            switch token.kind {
            case .strongDelimiter(let m):
                handleDelimiter(token: token, category: .strong(m), checkFlanking: true)
            case .emphasisDelimiter(let m):
                handleDelimiter(token: token, category: .emphasis(m), checkFlanking: true)
            case .strongEmphasisDelimiter(let m):
                handleDelimiter(token: token, category: .strongEmphasis(m), checkFlanking: true)
            case .strikethroughDelimiter:
                handleDelimiter(token: token, category: .strikethrough, checkFlanking: false)
            case .highlightDelimiter:
                handleDelimiter(token: token, category: .highlight, checkFlanking: false)
            case .hardLineBreak, .blankLine, .heading, .thematicBreak, .codeFenceOpen, .codeFenceClose:
                stack.removeAll()
            default:
                break
            }
        }
        return paired
    }

    /// 运行单一共享令牌着染管道，同时支撑 SwiftUI `AttributedString` 与 UIKit `NSAttributedString`。
    func runUnifiedTokenHighlighter(
        markdown: String,
        tokens: [MarkdownToken],
        palette: KataruPalette,
        jargonSuggestions: [JargonRewriteSuggestion],
        gaps: [DetectedGap],
        options: MarkdownHighlightOptions,
        target: HighlightRenderTarget
    ) -> (interactiveSpans: [MarkdownInteractiveSpan], appliedJargonCount: Int) {
        let pairedDelimiters = computePairedDelimiterTokenIDs(in: tokens, source: markdown)
        var spans: [MarkdownInteractiveSpan] = []

        var currentHeadingLevel: Int?
        var inStrong = false
        var inEmphasis = false
        var inHighlight = false
        var inStrikethrough = false
        var inCalloutKind: MarkdownCalloutKind?
        var atStartOfLineAfterBreak = false

        for (tokenIndex, token) in tokens.enumerated() {
            if atStartOfLineAfterBreak {
                switch token.kind {
                case .blockquotePrefix, .calloutHeader:
                    break
                default:
                    inCalloutKind = nil
                }
                atStartOfLineAfterBreak = false
            }

            switch token.kind {
            case .frontmatterFence:
                target.setForeground(palette.inkTertiary, in: token.range)
                target.setFont(.monospaced(scale: 0.85, weight: .regular), in: token.range)

            case .frontmatterEntry(let key, _):
                target.setForeground(palette.inkSecondary, in: token.range)
                if !key.isEmpty {
                    let keyRange = MarkdownSourceRange(
                        utf16Start: token.range.utf16Start,
                        utf16Length: min(token.range.utf16Length, key.utf16.count),
                        startLine: token.range.startLine,
                        startColumn: token.range.startColumn
                    )
                    target.setForeground(palette.indigo, in: keyRange)
                    target.setFont(.monospaced(scale: 0.9, weight: .semibold), in: keyRange)
                }

            case .heading(let level, _):
                currentHeadingLevel = level
                inCalloutKind = nil
                if options.dimSyntaxPunctuation {
                    target.setForeground(palette.inkTertiary, in: token.range)
                }
                target.setFont(.heading(level: level), in: token.range)

            case .thematicBreak:
                inCalloutKind = nil
                target.setForeground(palette.hairline, in: token.range)

            case .codeFenceOpen, .codeFenceClose:
                inCalloutKind = nil
                target.setForeground(palette.inkTertiary, in: token.range)
                target.setBackground(palette.sunken, in: token.range)
                target.setFont(.monospaced(scale: 0.88, weight: .medium), in: token.range)

            case .codeBlockLine:
                target.setForeground(palette.inkPrimary, in: token.range)
                target.setBackground(palette.sunken, in: token.range)
                target.setFont(.monospaced(scale: 0.88, weight: .regular), in: token.range)

            case .blockquotePrefix:
                let resolvedCalloutKind: MarkdownCalloutKind?
                if tokenIndex + 1 < tokens.count,
                   case .calloutHeader(let nextKind, _) = tokens[tokenIndex + 1].kind {
                    resolvedCalloutKind = nextKind
                } else {
                    resolvedCalloutKind = inCalloutKind
                }
                if let callout = resolvedCalloutKind {
                    target.setForeground(swiftUICalloutColor(kind: callout, palette: palette), in: token.range)
                    target.setBackground(swiftUICalloutSoftBackground(kind: callout, palette: palette), in: token.range)
                } else {
                    target.setForeground(palette.indigo, in: token.range)
                }
                target.setFont(.body(bold: true, italic: false), in: token.range)

            case .calloutHeader(let kind, _):
                inCalloutKind = kind
                let accent = swiftUICalloutColor(kind: kind, palette: palette)
                let soft = swiftUICalloutSoftBackground(kind: kind, palette: palette)
                target.setForeground(accent, in: token.range)
                target.setBackground(soft, in: token.range)
                target.setFont(.body(bold: true, italic: false), in: token.range)

            case .unorderedListMarker, .orderedListMarker, .taskListMarker:
                target.setForeground(palette.vermilion, in: token.range)
                target.setFont(.roundedMetric(scale: 1.0, weight: .semibold), in: token.range)

            case .tableRow(_, let isDelim, _):
                target.setFont(.monospaced(scale: 0.9, weight: isDelim ? .regular : .medium), in: token.range)
                if isDelim {
                    target.setForeground(palette.inkTertiary, in: token.range)
                }

            case .footnoteDefinitionPrefix:
                target.setForeground(palette.indigo, in: token.range)
                target.setFont(.monospaced(scale: 0.9, weight: .semibold), in: token.range)

            case .strongDelimiter:
                if pairedDelimiters.contains(token.id) {
                    inStrong.toggle()
                    if options.dimSyntaxPunctuation {
                        target.setForeground(palette.inkTertiary, in: token.range)
                    }
                }

            case .emphasisDelimiter:
                if pairedDelimiters.contains(token.id) {
                    inEmphasis.toggle()
                    if options.dimSyntaxPunctuation {
                        target.setForeground(palette.inkTertiary, in: token.range)
                    }
                }

            case .strongEmphasisDelimiter:
                if pairedDelimiters.contains(token.id) {
                    inStrong.toggle()
                    inEmphasis.toggle()
                    if options.dimSyntaxPunctuation {
                        target.setForeground(palette.inkTertiary, in: token.range)
                    }
                }

            case .strikethroughDelimiter:
                if pairedDelimiters.contains(token.id) {
                    inStrikethrough.toggle()
                    if options.dimSyntaxPunctuation {
                        target.setForeground(palette.inkTertiary, in: token.range)
                    }
                }

            case .highlightDelimiter:
                if pairedDelimiters.contains(token.id) {
                    inHighlight.toggle()
                    target.setForeground(palette.ochre, in: token.range)
                    target.setBackground(palette.ochreSoft, in: token.range)
                }

            case .inlineCode:
                target.setForeground(palette.vermilion, in: token.range)
                target.setBackground(palette.sunken, in: token.range)
                target.setFont(.monospaced(scale: 0.9, weight: .medium), in: token.range)

            case .rubyAnnotation(let baseText, let readingText, _, let baseRange, let readingRange):
                target.setForeground(palette.inkTertiary, in: token.range)
                target.setSemanticTag("ruby:\(baseText)|\(readingText)", in: token.range)
                target.setForeground(palette.inkPrimary, in: baseRange)
                target.setUnderline(.dot(opacity: 0.65), color: palette.indigo, in: baseRange)
                if options.showRubyReadings {
                    target.setForeground(palette.indigo, in: readingRange)
                    target.setFont(.rubyReading(scale: 0.72), in: readingRange)
                }
                spans.append(MarkdownInteractiveSpan(
                    kind: .rubyAnnotation(baseText: baseText, readingText: readingText),
                    utf16Start: token.range.utf16Start,
                    utf16Length: token.range.utf16Length,
                    displayText: "\(baseText)《\(readingText)》"
                ))

            case .conceptLink(let targetTitle, let sectionAnchor, _, let innerRange):
                target.setForeground(palette.inkTertiary, in: token.range)
                target.setBackground(palette.indigoSoft, in: token.range)
                target.setSemanticTag("link:\(targetTitle)", in: token.range)
                if let encoded = targetTitle.addingPercentEncoding(withAllowedCharacters: .urlHostAllowed),
                   let url = URL(string: "katarunote://concept/\(encoded)") {
                    target.setLink(url, in: token.range)
                }
                target.setForeground(palette.indigo, in: innerRange)
                target.setFont(.body(bold: true, italic: false), in: innerRange)
                target.setUnderline(.solid(opacity: 0.55), color: palette.indigo, in: innerRange)
                spans.append(MarkdownInteractiveSpan(
                    kind: .conceptLink(targetTitle: targetTitle, sectionAnchor: sectionAnchor),
                    utf16Start: token.range.utf16Start,
                    utf16Length: token.range.utf16Length,
                    displayText: targetTitle
                ))

            case .excerptAnchor(_, let docTitle, let chapterLabel, let pageNumber, let bodyRange):
                target.setForeground(palette.evergreen, in: token.range)
                target.setBackground(palette.evergreenSoft, in: token.range)
                target.setSemanticTag("excerpt:\(chapterLabel)", in: token.range)
                target.setFont(.body(bold: true, italic: false), in: bodyRange)
                spans.append(MarkdownInteractiveSpan(
                    kind: .excerptAnchor(documentTitle: docTitle, chapterLabel: chapterLabel, pageNumber: pageNumber),
                    utf16Start: token.range.utf16Start,
                    utf16Length: token.range.utf16Length,
                    displayText: token.rawLexeme
                ))

            case .nestedTag(let fullTag, _, _):
                target.setForeground(palette.vermilion, in: token.range)
                target.setBackground(palette.vermilionSoft, in: token.range)
                target.setFont(.roundedMetric(scale: 0.94, weight: .semibold), in: token.range)
                target.setSemanticTag("tag:\(fullTag)", in: token.range)
                spans.append(MarkdownInteractiveSpan(
                    kind: .nestedTag(fullTag: fullTag),
                    utf16Start: token.range.utf16Start,
                    utf16Length: token.range.utf16Length,
                    displayText: fullTag
                ))

            case .link(_, let destination, _):
                target.setForeground(palette.indigo, in: token.range)
                target.setUnderline(.solid(opacity: 0.6), color: palette.indigo, in: token.range)
                if let url = URL(string: destination) {
                    target.setLink(url, in: token.range)
                }

            case .footnoteReference:
                target.setForeground(palette.indigo, in: token.range)
                target.setFont(.body(bold: true, italic: false), in: token.range)

            case .text, .whitespace, .escapedCharacter:
                if let level = currentHeadingLevel {
                    target.setFont(.heading(level: level), in: token.range)
                    target.setForeground(level <= 2 ? palette.inkPrimary : palette.indigo, in: token.range)
                } else {
                    if let callout = inCalloutKind {
                        target.setBackground(swiftUICalloutSoftBackground(kind: callout, palette: palette), in: token.range)
                    }
                    if inStrong || inEmphasis {
                        target.setFont(.body(bold: inStrong, italic: inEmphasis), in: token.range)
                    }
                    if inHighlight {
                        target.setBackground(palette.ochreSoft, in: token.range)
                    }
                    if inStrikethrough {
                        target.setStrikethrough(color: palette.inkSecondary, in: token.range)
                        target.setForeground(palette.inkSecondary, in: token.range)
                    }
                }

            case .softLineBreak, .hardLineBreak:
                currentHeadingLevel = nil
                atStartOfLineAfterBreak = true
                // 行内跨行修饰（除标题）安全复位，多行 Callout 通过 `atStartOfLineAfterBreak` 延续至连续 `>` 行
                if case .hardLineBreak = token.kind {
                    inStrong = false
                    inEmphasis = false
                    inHighlight = false
                    inStrikethrough = false
                }

            case .blankLine:
                currentHeadingLevel = nil
                inStrong = false
                inEmphasis = false
                inHighlight = false
                inStrikethrough = false
                inCalloutKind = nil
                atStartOfLineAfterBreak = false
            }
        }

        // 叠加三眼诊断术语改写波浪线与黄土底色警告
        var appliedJargonCount = 0
        if options.highlightJargonSuggestions {
            for suggestion in jargonSuggestions {
                let directRange = MarkdownSourceRange(
                    utf16Start: suggestion.occurrenceRangeStart,
                    utf16Length: suggestion.occurrenceRangeLength
                )
                let resolvedRange: MarkdownSourceRange?
                if directRange.utf16Length > 0, directRange.stringRange(in: markdown) != nil {
                    resolvedRange = directRange
                } else if !suggestion.term.isEmpty, let fallbackStrRange = markdown.range(of: suggestion.term) {
                    let utf16Start = markdown.utf16.distance(from: markdown.startIndex, to: fallbackStrRange.lowerBound)
                    let utf16Len = suggestion.term.utf16.count
                    resolvedRange = MarkdownSourceRange(utf16Start: utf16Start, utf16Length: utf16Len)
                } else {
                    resolvedRange = nil
                }

                if let finalRange = resolvedRange {
                    // 实时素描模式保持 Bear 般洁净纸墨观感：仅保留克制细点下划线，避免大面积底色涂抹压迫正文阅读；精评/预览模式才叠加柔彩衬底。
                    if options.mode != .liveSourceEditor {
                        target.setBackground(palette.ochreSoft, in: finalRange)
                    }
                    target.setUnderline(.dot(opacity: options.mode == .liveSourceEditor ? 0.62 : 1.0), color: palette.ochre, in: finalRange)
                    let replacements = suggestion.plainReplacements.joined(separator: " / ")
                    target.setJargonAnnotation("\(suggestion.term)→\(replacements)", in: finalRange)
                    spans.append(MarkdownInteractiveSpan(
                        kind: .jargonWarning(suggestion: suggestion),
                        utf16Start: finalRange.utf16Start,
                        utf16Length: finalRange.utf16Length,
                        displayText: suggestion.term
                    ))
                    appliedJargonCount += 1
                }
            }
        }

        // 叠加三眼诊断（因果断层・境界脆弱）片段提醒
        for gap in gaps where !gap.highlightedSnippet.isEmpty {
            if let strRange = markdown.range(of: gap.highlightedSnippet) {
                let utf16Start = markdown.utf16.distance(from: markdown.startIndex, to: strRange.lowerBound)
                let utf16Len = gap.highlightedSnippet.utf16.count
                let gapRange = MarkdownSourceRange(utf16Start: utf16Start, utf16Length: utf16Len)
                let gapColor = palette.color(for: gap.category)
                target.setBackground(gapColor.opacity(palette.isDark ? 0.18 : 0.11), in: gapRange)
                target.setUnderline(.dash(opacity: 1.0), color: gapColor, in: gapRange)
                spans.append(MarkdownInteractiveSpan(
                    kind: .gapHighlight(category: gap.category, title: gap.title),
                    utf16Start: utf16Start,
                    utf16Length: utf16Len,
                    displayText: gap.highlightedSnippet
                ))
            }
        }

        return (spans, appliedJargonCount)
    }
}

// MARK: - 洁净阅读模式渲染（同步记录交互 Span）

private extension MarkdownSyntaxHighlighter {
    func renderCleanReaderPreview(
        ast: MarkdownDocumentAST,
        palette: KataruPalette,
        jargonSuggestions: [JargonRewriteSuggestion],
        gaps: [DetectedGap],
        options: MarkdownHighlightOptions
    ) -> MarkdownHighlightResult {
        var result = AttributedString()
        var spans: [MarkdownInteractiveSpan] = []

        for (index, block) in ast.blocks.enumerated() {
            if index > 0 {
                result.append(AttributedString("\n\n"))
            }
            appendRenderedBlock(
                block,
                into: &result,
                spans: &spans,
                palette: palette,
                options: options
            )
        }

        let renderedPlain = String(result.characters)
        var appliedJargon = 0
        if options.highlightJargonSuggestions {
            for suggestion in jargonSuggestions where !suggestion.term.isEmpty {
                var searchStart = renderedPlain.startIndex
                while searchStart < renderedPlain.endIndex,
                      let found = renderedPlain.range(of: suggestion.term, range: searchStart..<renderedPlain.endIndex) {
                    if let lower = AttributedString.Index(found.lowerBound, within: result),
                       let upper = AttributedString.Index(found.upperBound, within: result) {
                        result[lower..<upper].backgroundColor = palette.ochreSoft
                        result[lower..<upper].underlineStyle = Text.LineStyle(pattern: .dot, color: palette.ochre)
                        let replacements = suggestion.plainReplacements.joined(separator: " / ")
                        result[lower..<upper][KataruJargonAnnotationKey.self] = "\(suggestion.term)→\(replacements)"
                        spans.append(MarkdownInteractiveSpan(
                            kind: .jargonWarning(suggestion: suggestion),
                            utf16Start: renderedPlain.utf16.distance(from: renderedPlain.startIndex, to: found.lowerBound),
                            utf16Length: suggestion.term.utf16.count,
                            displayText: suggestion.term
                        ))
                        appliedJargon += 1
                    }
                    searchStart = found.upperBound
                }
            }
        }

        for gap in gaps where !gap.highlightedSnippet.isEmpty {
            if let found = renderedPlain.range(of: gap.highlightedSnippet),
               let lower = AttributedString.Index(found.lowerBound, within: result),
               let upper = AttributedString.Index(found.upperBound, within: result) {
                let gapColor = palette.color(for: gap.category)
                result[lower..<upper].backgroundColor = gapColor.opacity(palette.isDark ? 0.18 : 0.11)
                result[lower..<upper].underlineStyle = Text.LineStyle(pattern: .dash, color: gapColor)
                spans.append(MarkdownInteractiveSpan(
                    kind: .gapHighlight(category: gap.category, title: gap.title),
                    utf16Start: renderedPlain.utf16.distance(from: renderedPlain.startIndex, to: found.lowerBound),
                    utf16Length: gap.highlightedSnippet.utf16.count,
                    displayText: gap.highlightedSnippet
                ))
            }
        }

        return MarkdownHighlightResult(
            attributedString: result,
            ast: ast,
            interactiveSpans: spans,
            appliedJargonCount: appliedJargon
        )
    }

    func appendRenderedBlock(
        _ block: MarkdownBlockNode,
        into output: inout AttributedString,
        spans: inout [MarkdownInteractiveSpan],
        palette: KataruPalette,
        options: MarkdownHighlightOptions
    ) {
        switch block {
        case .heading(_, let level, _, _, let inlines, _):
            var container = AttributeContainer()
            container.font = headingSwiftUIFont(level: level, baseSize: options.baseFontSize)
            container.foregroundColor = level <= 2 ? palette.inkPrimary : palette.indigo
            appendRenderedInlines(inlines, baseContainer: container, into: &output, spans: &spans, palette: palette, options: options)

        case .paragraph(_, let inlines, _):
            var container = AttributeContainer()
            container.font = KataruTypography.bodyJapanese(baseSize: options.baseFontSize)
            container.foregroundColor = palette.inkPrimary
            appendRenderedInlines(inlines, baseContainer: container, into: &output, spans: &spans, palette: palette, options: options)

        case .callout(_, let kind, let title, let children, _):
            let accent = swiftUICalloutColor(kind: kind, palette: palette)
            let soft = swiftUICalloutSoftBackground(kind: kind, palette: palette)
            var headerAttr = AttributedString("┃ [\(kind.japaneseDefaultTitle)] \(title)\n")
            headerAttr.font = .system(size: options.baseFontSize, weight: .bold)
            headerAttr.foregroundColor = accent
            headerAttr.backgroundColor = soft
            output.append(headerAttr)

            for (idx, child) in children.enumerated() {
                if idx > 0 { output.append(AttributedString("\n")) }
                var prefix = AttributedString("┃ ")
                prefix.foregroundColor = accent
                prefix.backgroundColor = soft
                output.append(prefix)
                appendRenderedBlock(child, into: &output, spans: &spans, palette: palette, options: options)
            }

        case .blockquote(_, _, let children, _):
            for (idx, child) in children.enumerated() {
                if idx > 0 { output.append(AttributedString("\n")) }
                var bar = AttributedString("｜ ")
                bar.foregroundColor = palette.indigo
                output.append(bar)
                appendRenderedBlock(child, into: &output, spans: &spans, palette: palette, options: options)
            }

        case .list(_, _, let items, _):
            for (idx, item) in items.enumerated() {
                if idx > 0 { output.append(AttributedString("\n")) }
                let indentSpaces = String(repeating: "  ", count: item.indent / 2)
                let markerStr: String
                if item.isTask {
                    markerStr = item.isChecked ? "\(indentSpaces)☑ " : "\(indentSpaces)☐ "
                } else if let order = item.orderNumber {
                    markerStr = "\(indentSpaces)\(order). "
                } else {
                    markerStr = "\(indentSpaces)・ "
                }
                var markerAttr = AttributedString(markerStr)
                markerAttr.foregroundColor = item.isChecked ? palette.evergreen : palette.vermilion
                markerAttr.font = .system(size: options.baseFontSize, weight: .semibold, design: .rounded)
                output.append(markerAttr)

                var container = AttributeContainer()
                container.font = KataruTypography.bodyJapanese(baseSize: options.baseFontSize)
                container.foregroundColor = item.isChecked ? palette.inkSecondary : palette.inkPrimary
                appendRenderedInlines(item.inlines, baseContainer: container, into: &output, spans: &spans, palette: palette, options: options)
            }

        case .codeBlock(_, let language, let code, _):
            if !language.isEmpty {
                var langAttr = AttributedString("[\(language)]\n")
                langAttr.font = .system(size: options.baseFontSize * 0.78, weight: .semibold, design: .monospaced)
                langAttr.foregroundColor = palette.inkSecondary
                output.append(langAttr)
            }
            var codeAttr = AttributedString(code)
            codeAttr.font = .system(size: options.baseFontSize * 0.88, design: .monospaced)
            codeAttr.foregroundColor = palette.inkPrimary
            codeAttr.backgroundColor = palette.sunken
            output.append(codeAttr)

        case .table(_, let headers, _, let rows, _):
            let headerLine = headers.map { $0.inlines.map(\.plainVisibleText).joined() }.joined(separator: " ｜ ")
            var headerAttr = AttributedString(headerLine)
            headerAttr.font = .system(size: options.baseFontSize * 0.92, weight: .semibold)
            headerAttr.foregroundColor = palette.indigo
            output.append(headerAttr)

            for row in rows {
                output.append(AttributedString("\n"))
                let rowText = row.map { $0.inlines.map(\.plainVisibleText).joined() }.joined(separator: " ｜ ")
                var rowAttr = AttributedString(rowText)
                rowAttr.font = .system(size: options.baseFontSize * 0.9)
                rowAttr.foregroundColor = palette.inkPrimary
                output.append(rowAttr)
            }

        case .thematicBreak:
            var lineAttr = AttributedString("────────────")
            lineAttr.foregroundColor = palette.hairline
            output.append(lineAttr)

        case .footnoteDefinition(_, let identifier, let inlines, _):
            var prefix = AttributedString("[\(identifier)] ")
            prefix.foregroundColor = palette.indigo
            prefix.font = .system(size: options.baseFontSize * 0.86, weight: .semibold)
            output.append(prefix)

            var container = AttributeContainer()
            container.font = .system(size: options.baseFontSize * 0.9)
            container.foregroundColor = palette.inkSecondary
            appendRenderedInlines(inlines, baseContainer: container, into: &output, spans: &spans, palette: palette, options: options)
        }
    }

    func appendRenderedInlines(
        _ inlines: [MarkdownInlineNode],
        baseContainer: AttributeContainer,
        into output: inout AttributedString,
        spans: inout [MarkdownInteractiveSpan],
        palette: KataruPalette,
        options: MarkdownHighlightOptions
    ) {
        func currentUTF16Offset() -> Int {
            String(output.characters).utf16.count
        }

        for inline in inlines {
            switch inline {
            case .text(let s, _):
                output.append(AttributedString(s, attributes: baseContainer))

            case .strong(let children, _):
                var next = baseContainer
                next.font = .system(size: options.baseFontSize, weight: .bold)
                appendRenderedInlines(children, baseContainer: next, into: &output, spans: &spans, palette: palette, options: options)

            case .emphasis(let children, _):
                var next = baseContainer
                next.font = .system(size: options.baseFontSize, weight: .regular).italic()
                appendRenderedInlines(children, baseContainer: next, into: &output, spans: &spans, palette: palette, options: options)

            case .strongEmphasis(let children, _):
                var next = baseContainer
                next.font = .system(size: options.baseFontSize, weight: .bold).italic()
                appendRenderedInlines(children, baseContainer: next, into: &output, spans: &spans, palette: palette, options: options)

            case .strikethrough(let children, _):
                var next = baseContainer
                next.strikethroughStyle = Text.LineStyle(pattern: .solid, color: palette.inkSecondary)
                next.foregroundColor = palette.inkSecondary
                appendRenderedInlines(children, baseContainer: next, into: &output, spans: &spans, palette: palette, options: options)

            case .highlight(let children, _):
                var next = baseContainer
                next.backgroundColor = palette.ochreSoft
                appendRenderedInlines(children, baseContainer: next, into: &output, spans: &spans, palette: palette, options: options)

            case .inlineCode(let code, _):
                var attr = AttributedString("\u{00A0}\(code)\u{00A0}")
                attr.font = .system(size: options.baseFontSize * 0.9, weight: .medium, design: .monospaced)
                attr.foregroundColor = palette.vermilionReadable
                attr.backgroundColor = palette.sunken
                output.append(attr)

            case .ruby(let base, let reading, _, _):
                let startOffset = currentUTF16Offset()
                var baseAttr = AttributedString(base, attributes: baseContainer)
                baseAttr.underlineStyle = Text.LineStyle(pattern: .dot, color: palette.indigoReadable.opacity(0.6))
                baseAttr[KataruSemanticSpanKey.self] = "ruby:\(base)|\(reading)"
                output.append(baseAttr)
                if options.showRubyReadings {
                    var readingAttr = AttributedString("(\(reading))")
                    readingAttr.font = .system(size: max(10.5, options.baseFontSize * 0.72), weight: .medium)
                    readingAttr.foregroundColor = palette.indigoReadable
                    output.append(readingAttr)
                }
                let endOffset = currentUTF16Offset()
                spans.append(MarkdownInteractiveSpan(
                    kind: .rubyAnnotation(baseText: base, readingText: reading),
                    utf16Start: startOffset,
                    utf16Length: max(0, endOffset - startOffset),
                    displayText: "\(base)（\(reading)）"
                ))

            case .conceptLink(let targetTitle, let sectionAnchor, let aliasText, _):
                let startOffset = currentUTF16Offset()
                let label = (aliasText?.isEmpty == false) ? aliasText! : (sectionAnchor.map { "\(targetTitle)#\($0)" } ?? targetTitle)
                var linkAttr = AttributedString(label)
                linkAttr.foregroundColor = palette.indigoReadable
                linkAttr.backgroundColor = palette.indigoReadable.opacity(palette.isDark ? 0.14 : 0.09)
                linkAttr.font = .system(size: options.baseFontSize, weight: .semibold)
                linkAttr.underlineStyle = Text.LineStyle(pattern: .solid, color: palette.indigoReadable.opacity(0.45))
                linkAttr[KataruSemanticSpanKey.self] = "link:\(targetTitle)"
                if let encoded = targetTitle.addingPercentEncoding(withAllowedCharacters: .urlHostAllowed),
                   let url = URL(string: "katarunote://concept/\(encoded)") {
                    linkAttr.link = url
                }
                output.append(linkAttr)
                spans.append(MarkdownInteractiveSpan(
                    kind: .conceptLink(targetTitle: targetTitle, sectionAnchor: sectionAnchor),
                    utf16Start: startOffset,
                    utf16Length: label.utf16.count,
                    displayText: targetTitle
                ))

            case .excerptAnchor(let docTitle, let chapter, let page, _, _):
                let startOffset = currentUTF16Offset()
                let badge = page.map { "\u{00A0}📖\u{00A0}\(chapter)・p.\($0)\u{00A0}" } ?? "\u{00A0}📖\u{00A0}\(chapter)\u{00A0}"
                var attr = AttributedString(badge)
                attr.foregroundColor = palette.evergreenReadable
                attr.backgroundColor = palette.evergreenReadable.opacity(palette.isDark ? 0.14 : 0.10)
                attr.font = .system(size: options.baseFontSize * 0.85, weight: .semibold)
                attr[KataruSemanticSpanKey.self] = "excerpt:\(chapter)"
                output.append(attr)
                spans.append(MarkdownInteractiveSpan(
                    kind: .excerptAnchor(documentTitle: docTitle, chapterLabel: chapter, pageNumber: page),
                    utf16Start: startOffset,
                    utf16Length: badge.utf16.count,
                    displayText: badge.trimmingCharacters(in: .whitespaces)
                ))

            case .nestedTag(let fullTag, _, _):
                let startOffset = currentUTF16Offset()
                let pill = "\u{00A0}\(fullTag)\u{00A0}"
                var attr = AttributedString(pill)
                attr.foregroundColor = palette.vermilionReadable
                attr.backgroundColor = palette.vermilionReadable.opacity(palette.isDark ? 0.14 : 0.10)
                attr.font = .system(size: options.baseFontSize * 0.86, weight: .semibold, design: .rounded)
                attr[KataruSemanticSpanKey.self] = "tag:\(fullTag)"
                output.append(attr)
                spans.append(MarkdownInteractiveSpan(
                    kind: .nestedTag(fullTag: fullTag),
                    utf16Start: startOffset,
                    utf16Length: pill.utf16.count,
                    displayText: fullTag
                ))

            case .link(let label, let destination, let isImage, _):
                let displayLabel = isImage ? "🖼 \(label)" : label
                var attr = AttributedString(displayLabel)
                attr.foregroundColor = palette.indigoReadable
                attr.underlineStyle = Text.LineStyle(pattern: .solid, color: palette.indigoReadable.opacity(0.6))
                if let url = URL(string: destination) {
                    attr.link = url
                }
                output.append(attr)

            case .footnoteReference(let identifier, _):
                var attr = AttributedString("[\(identifier)]")
                attr.foregroundColor = palette.indigoReadable
                attr.font = .system(size: options.baseFontSize * 0.8, weight: .semibold)
                output.append(attr)

            case .softBreak:
                output.append(AttributedString(" ", attributes: baseContainer))

            case .hardBreak:
                output.append(AttributedString("\n", attributes: baseContainer))
            }
        }
    }

    func swiftUICalloutColor(kind: MarkdownCalloutKind, palette: KataruPalette) -> Color {
        switch kind {
        case .point: return palette.indigoReadable
        case .boundary: return palette.vermilionReadable
        case .causal: return palette.evergreenReadable
        case .analogy: return palette.ochreReadable
        case .warning: return palette.crimsonReadable
        case .note: return palette.inkSecondary
        }
    }

    func swiftUICalloutSoftBackground(kind: MarkdownCalloutKind, palette: KataruPalette) -> Color {
        if palette.isDark {
            return swiftUICalloutColor(kind: kind, palette: palette).opacity(0.11)
        }
        switch kind {
        case .point: return palette.indigoSoft
        case .boundary: return palette.vermilionSoft
        case .causal: return palette.evergreenSoft
        case .analogy: return palette.ochreSoft
        case .warning: return palette.crimsonSoft
        case .note: return palette.sunken
        }
    }
}
