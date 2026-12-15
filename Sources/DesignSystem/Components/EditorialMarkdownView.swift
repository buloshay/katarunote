import SwiftUI

/// 【职责说明】：自带和本边注竖线的原典抜粋引用卡片（结合 Ruby 振假名标注与出处页码）。
/// 【设计模式】：展示子组件 (Editorial Callout Card)。
/// 【设计原则】：遵循单一职责原则(SRP)与双模式语义配色原则。
public struct RubyExcerptQuoteCard: View {
    @Environment(\.kataruPalette) private var palette
    private let excerpt: SourceExcerpt
    private let showRuby: Bool
    private let onTapQuote: (() -> Void)?

    /// 初始化原典抜粋引用卡片。
    ///
    /// 【业务意图】：将一次文献摘录、用户页边批注与因果/反例标签以古典书斋竖线样式呈现。
    /// 【边界条件】：`onTapQuote == nil` 时安全禁用按钮交互；`userMarginNote` 为空时自动折叠批注区。
    /// 【副作用说明】：纯视图渲染，仅在点击且提供回调时触发外部响应。
    public init(
        excerpt: SourceExcerpt,
        showRuby: Bool = true,
        onTapQuote: (() -> Void)? = nil
    ) {
        self.excerpt = excerpt
        self.showRuby = showRuby
        self.onTapQuote = onTapQuote
    }

    public var body: some View {
        let accent = palette.color(for: excerpt.accentCategory)
        Button {
            onTapQuote?()
        } label: {
            VStack(alignment: .leading, spacing: KataruSpacing.xs) {
                HStack(spacing: KataruSpacing.xs) {
                    Text(excerpt.accentCategory.japaneseLabel)
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(accent)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2.5)
                        .background(
                            Capsule(style: .continuous)
                                .fill(accent.opacity(palette.isDark ? 0.22 : 0.12))
                        )

                    RubyJapaneseTextView(
                        excerpt.documentTitle,
                        showRuby: showRuby,
                        fontSize: 11.5,
                        baseWeight: .semibold,
                        textColor: palette.inkSecondary,
                        lineSpacing: 2
                    )

                    Spacer(minLength: 4)

                    Text("P.\(excerpt.pageNumber)")
                        .font(KataruTypography.monoMetric(size: 11))
                        .foregroundStyle(palette.inkTertiary)
                }

                if !excerpt.chapterLabel.isEmpty {
                    RubyJapaneseTextView(
                        excerpt.chapterLabel,
                        showRuby: showRuby,
                        fontSize: 11,
                        baseWeight: .regular,
                        textColor: palette.inkTertiary,
                        lineSpacing: 2
                    )
                }

                RubyJapaneseTextView(
                    excerpt.highlightedText,
                    showRuby: showRuby,
                    fontSize: 14.5,
                    fontDesign: .serif,
                    textColor: palette.inkPrimary,
                    lineSpacing: 6
                )

                if !excerpt.userMarginNote.isEmpty {
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "note.text")
                            .font(.system(size: 11))
                            .foregroundStyle(accent)
                            .padding(.top, 2)
                        Text(excerpt.userMarginNote)
                            .font(.system(size: 12.5, weight: .regular))
                            .foregroundStyle(palette.inkSecondary)
                            .lineSpacing(3)
                    }
                    .padding(.top, 2)
                }
            }
            .editorialCallout(accentColor: accent)
        }
        .buttonStyle(TactilePressButtonStyle())
        .disabled(onTapQuote == nil)
    }
}

/// 【职责说明】：日语费曼讲义结构化 Markdown 块级语法元素（支持标题、子标题、编号列表、项目符号、引用与正文段落）。
/// 【设计模式】：块级语法树值对象 (Block AST)。
/// 【设计原则】：遵循单一职责原则(SRP)与 `Sendable` 值语义规范。
public enum KataruMarkdownBlock: Identifiable, Hashable, Sendable {
    case heading3(id: Int, text: String)
    case heading4(id: Int, text: String)
    case bulletItem(id: Int, text: String)
    case numberedItem(id: Int, marker: String, text: String)
    case quote(id: Int, text: String)
    case paragraph(id: Int, text: String)

    public var id: Int {
        switch self {
        case .heading3(let id, _),
             .heading4(let id, _),
             .bulletItem(let id, _),
             .numberedItem(let id, _, _),
             .quote(let id, _),
             .paragraph(let id, _):
            return id
        }
    }
}

/// 【职责说明】：专门排版日语费曼模范稿与草稿修订版的多段落 Markdown 渲染组件（内部无缝支持 `漢字《ふりがな》` 注音与术语高亮）。
/// 【设计模式】：复合解析渲染组件 (Composite Markdown View)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Bear 风格克制排版规范。
public struct KataruMarkdownArticleView: View {
    @Environment(\.kataruPalette) private var palette
    private let markdown: String
    private let showRuby: Bool
    private let baseFontSize: CGFloat
    private let highlightedKeyword: String?

    /// 初始化日语 Markdown 文章视图。
    ///
    /// 【业务意图】：将 `###` / `####` / `- ` / `1.` / `> ` 结构转化为具有呼吸感与主次层次的和纸排版。
    /// 【边界条件】：空字符串自动安全渲染空视图；字号下限钳位至 `12pt` 保障可读性。
    /// 【副作用说明】：纯视图渲染，无状态副作用。
    public init(
        markdown: String,
        showRuby: Bool = true,
        baseFontSize: CGFloat = 15.5,
        highlightedKeyword: String? = nil
    ) {
        self.markdown = markdown
        self.showRuby = showRuby
        self.baseFontSize = max(12, baseFontSize)
        self.highlightedKeyword = highlightedKeyword
    }

    public var body: some View {
        let blocks = Self.parseBlocks(markdown)

        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            ForEach(blocks) { block in
                switch block {
                case .heading3(_, let text):
                    VStack(alignment: .leading, spacing: 4) {
                        RubyJapaneseTextView(
                            text,
                            showRuby: showRuby,
                            fontSize: baseFontSize * 1.18,
                            fontDesign: .serif,
                            baseWeight: .bold,
                            textColor: palette.inkPrimary,
                            lineSpacing: 6,
                            highlightedKeyword: highlightedKeyword
                        )
                        WashiKeisenDivider(accentDot: false)
                    }
                    .padding(.top, 4)

                case .heading4(_, let text):
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(palette.vermilion)
                            .frame(width: 4, height: baseFontSize * 1.05)

                        RubyJapaneseTextView(
                            text,
                            showRuby: showRuby,
                            fontSize: baseFontSize * 1.04,
                            fontDesign: .default,
                            baseWeight: .bold,
                            textColor: palette.inkPrimary,
                            lineSpacing: 5,
                            highlightedKeyword: highlightedKeyword
                        )
                    }
                    .padding(.top, 2)

                case .bulletItem(_, let text):
                    HStack(alignment: .top, spacing: 8) {
                        Circle()
                            .fill(palette.indigo)
                            .frame(width: 5.5, height: 5.5)
                            .padding(.top, baseFontSize * 0.45)

                        RubyJapaneseTextView(
                            text,
                            showRuby: showRuby,
                            fontSize: baseFontSize,
                            baseWeight: .regular,
                            textColor: palette.inkPrimary,
                            lineSpacing: 7,
                            highlightedKeyword: highlightedKeyword
                        )
                    }
                    .padding(.leading, 4)

                case .numberedItem(_, let marker, let text):
                    HStack(alignment: .top, spacing: 8) {
                        Text(marker)
                            .font(KataruTypography.monoMetric(size: baseFontSize * 0.86))
                            .foregroundStyle(palette.vermilion)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .fill(palette.vermilionSoft)
                            )

                        RubyJapaneseTextView(
                            text,
                            showRuby: showRuby,
                            fontSize: baseFontSize,
                            baseWeight: .regular,
                            textColor: palette.inkPrimary,
                            lineSpacing: 7,
                            highlightedKeyword: highlightedKeyword
                        )
                    }

                case .quote(_, let text):
                    RubyJapaneseTextView(
                        text,
                        showRuby: showRuby,
                        fontSize: baseFontSize * 0.96,
                        fontDesign: .serif,
                        baseWeight: .regular,
                        textColor: palette.inkSecondary,
                        lineSpacing: 6,
                        highlightedKeyword: highlightedKeyword
                    )
                    .editorialCallout(accentColor: palette.indigo)

                case .paragraph(_, let text):
                    RubyJapaneseTextView(
                        text,
                        showRuby: showRuby,
                        fontSize: baseFontSize,
                        baseWeight: .regular,
                        textColor: palette.inkPrimary,
                        lineSpacing: 8,
                        highlightedKeyword: highlightedKeyword
                    )
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// 将原始 Markdown 字符串逐行归并为块级语法节点序列。
    ///
    /// 【业务意图】：过滤连续空行并准确提取缩进列表、标题与引用块。
    /// 【边界条件】：兼容 `# `、`## `、`### `、`#### `、`• `、`- `、`1. ` 等多格式列表与标题；纯空白串返回空数组。
    /// 【副作用说明】：纯函数无副作用。
    public static func parseBlocks(_ markdown: String) -> [KataruMarkdownBlock] {
        guard !markdown.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }
        let lines = markdown.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        var blocks: [KataruMarkdownBlock] = []
        var nextId = 0

        for rawLine in lines {
            let trimmed = rawLine.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty { continue }

            if trimmed.hasPrefix("#### ") {
                blocks.append(.heading4(id: nextId, text: String(trimmed.dropFirst(5))))
            } else if trimmed.hasPrefix("### ") {
                blocks.append(.heading3(id: nextId, text: String(trimmed.dropFirst(4))))
            } else if trimmed.hasPrefix("## ") {
                blocks.append(.heading3(id: nextId, text: String(trimmed.dropFirst(3))))
            } else if trimmed.hasPrefix("# ") {
                blocks.append(.heading3(id: nextId, text: String(trimmed.dropFirst(2))))
            } else if trimmed.hasPrefix("> ") {
                blocks.append(.quote(id: nextId, text: String(trimmed.dropFirst(2))))
            } else if trimmed.hasPrefix("- ") || trimmed.hasPrefix("• ") || trimmed.hasPrefix("* ") {
                blocks.append(.bulletItem(id: nextId, text: String(trimmed.dropFirst(2))))
            } else if let (marker, rest) = splitNumberedPrefix(trimmed) {
                blocks.append(.numberedItem(id: nextId, marker: marker, text: rest))
            } else {
                blocks.append(.paragraph(id: nextId, text: trimmed))
            }
            nextId += 1
        }
        return blocks
    }

    private static func splitNumberedPrefix(_ line: String) -> (marker: String, body: String)? {
        guard let dotIndex = line.firstIndex(of: ".") else { return nil }
        let prefix = line[..<dotIndex]
        guard !prefix.isEmpty, prefix.count <= 3, prefix.allSatisfy(\.isNumber) else {
            return nil
        }
        let afterDot = line.index(after: dotIndex)
        guard afterDot < line.endIndex, line[afterDot] == " " else { return nil }
        let bodyStart = line.index(after: afterDot)
        let body = String(line[bodyStart...]).trimmingCharacters(in: .whitespaces)
        return ("\(prefix).", body)
    }
}
