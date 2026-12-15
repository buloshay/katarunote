import SwiftUI

/// 【职责说明】：日语振假名（Ruby）富文本切分后的单个渲染词元模型。
/// 【设计模式】：语法树节点值对象 (AST Token)。
/// 【设计原则】：遵循单一职责原则(SRP)与 `Sendable` 并发安全契约。
public enum RubyTextToken: Identifiable, Hashable, Sendable {
    case plain(id: Int, text: String, isBold: Bool, isCode: Bool)
    case ruby(id: Int, base: String, reading: String, isBold: Bool)

    public var id: Int {
        switch self {
        case .plain(let id, _, _, _): return id
        case .ruby(let id, _, _, _): return id
        }
    }
}

/// 【职责说明】：解析日语原文中的 `漢字《ふりがな》`、`｜ベース《ふりがな》` 及轻量 Markdown 行内强调（`**太字**` / `` `用語` ``）的纯函数解析器。
/// 【设计模式】：词法分析器 (Lexer / Parser)。
/// 【设计原则】：遵循单一职责原则(SRP)，无全局状态且对任意未闭合边界均安全降级。
public enum RubyTextParser {
    /// 将包含换行与振假名标注的日语文本按段落解析为二维词元数组。
    ///
    /// 【业务意图】：将原始 `漢字《ふりがな》` 文本转为可被自定义流式布局精确排版的词元序列。
    /// 【边界条件】：未闭合的 `《` 或 `**` 自动按纯文本降级输出，绝不发生索引越界崩溃。
    /// 【副作用说明】：纯函数无副作用。
    public static func parseParagraphs(_ input: String) -> [[RubyTextToken]] {
        guard !input.isEmpty else { return [] }
        let normalizedNewlines = input.replacingOccurrences(of: "\r\n", with: "\n")
        let lines = normalizedNewlines.components(separatedBy: "\n")
        var nextId = 0

        return lines.map { line in
            parseSingleLine(line, nextId: &nextId)
        }
    }

    /// 提取去除 `《ふりがな》` 与 `｜` 标记后的纯展示文本（供无障碍朗读或关闭注音模式使用）。
    ///
    /// 【业务意图】：用户关闭振假名显示或 VoiceOver 朗读时给出干净连续的日语文本。
    /// 【边界条件】：保留原本换行与基础 Markdown 文本结构。
    /// 【副作用说明】：纯函数无副作用。
    public static func stripRubyMarkup(_ input: String) -> String {
        let paragraphs = parseParagraphs(input)
        return paragraphs.map { tokens in
            tokens.map { token in
                switch token {
                case .plain(_, let text, _, _): return text
                case .ruby(_, let base, _, _): return base
                }
            }.joined()
        }.joined(separator: "\n")
    }

    // MARK: - 行内解析与日文禁则切分

    private static func parseSingleLine(_ line: String, nextId: inout Int) -> [RubyTextToken] {
        guard !line.isEmpty else { return [] }

        let styledSegments = splitInlineMarkdown(line)
        var result: [RubyTextToken] = []

        for segment in styledSegments {
            if segment.isCode {
                let clean = segment.text.replacingOccurrences(of: "｜", with: "")
                if !clean.isEmpty {
                    result.append(.plain(id: nextId, text: clean, isBold: false, isCode: true))
                    nextId += 1
                }
                continue
            }

            let rawTokens = parseRubySegments(in: segment.text, isBold: segment.isBold, nextId: &nextId)
            result.append(contentsOf: rawTokens)
        }
        return result
    }

    private struct StyledSegment {
        let text: String
        let isBold: Bool
        let isCode: Bool
    }

    private static func splitInlineMarkdown(_ line: String) -> [StyledSegment] {
        var output: [StyledSegment] = []
        var buffer = ""
        var idx = line.startIndex

        while idx < line.endIndex {
            if line[idx] == "`" {
                let searchStart = line.index(after: idx)
                if let close = line[searchStart...].firstIndex(of: "`") {
                    if !buffer.isEmpty {
                        output.append(StyledSegment(text: buffer, isBold: false, isCode: false))
                        buffer.removeAll(keepingCapacity: true)
                    }
                    let codeText = String(line[searchStart..<close])
                    output.append(StyledSegment(text: codeText, isBold: false, isCode: true))
                    idx = line.index(after: close)
                    continue
                }
            }

            if line[idx...].hasPrefix("**") {
                let searchStart = line.index(idx, offsetBy: 2)
                if let closeRange = line.range(of: "**", range: searchStart..<line.endIndex) {
                    if !buffer.isEmpty {
                        output.append(StyledSegment(text: buffer, isBold: false, isCode: false))
                        buffer.removeAll(keepingCapacity: true)
                    }
                    let boldText = String(line[searchStart..<closeRange.lowerBound])
                    output.append(StyledSegment(text: boldText, isBold: true, isCode: false))
                    idx = closeRange.upperBound
                    continue
                }
            }

            buffer.append(line[idx])
            idx = line.index(after: idx)
        }

        if !buffer.isEmpty {
            output.append(StyledSegment(text: buffer, isBold: false, isCode: false))
        }
        return output
    }

    private static func parseRubySegments(
        in text: String,
        isBold: Bool,
        nextId: inout Int
    ) -> [RubyTextToken] {
        var tokens: [RubyTextToken] = []
        var cursor = text.startIndex

        while cursor < text.endIndex {
            guard let openRuby = text[cursor...].firstIndex(of: "《"),
                  let closeRuby = text[openRuby...].firstIndex(of: "》") else {
                let remainder = String(text[cursor...]).replacingOccurrences(of: "｜", with: "")
                appendWrapSafePlainTokens(remainder, isBold: isBold, into: &tokens, nextId: &nextId)
                break
            }

            let readingStart = text.index(after: openRuby)
            let reading = String(text[readingStart..<closeRuby])
            let prefixBeforeOpen = text[cursor..<openRuby]

            let baseStart: String.Index
            var explicitDelimiterFound = false
            if let explicitBar = prefixBeforeOpen.lastIndex(where: { $0 == "｜" || $0 == "|" }) {
                baseStart = text.index(after: explicitBar)
                explicitDelimiterFound = true
            } else {
                baseStart = inferBaseStartIndex(in: text, lowerLimit: cursor, before: openRuby)
            }

            let leadingRangeEnd = explicitDelimiterFound ? text.index(before: baseStart) : baseStart
            if leadingRangeEnd > cursor {
                let plainLeading = String(text[cursor..<leadingRangeEnd]).replacingOccurrences(of: "｜", with: "")
                appendWrapSafePlainTokens(plainLeading, isBold: isBold, into: &tokens, nextId: &nextId)
            }

            let baseText = String(text[baseStart..<openRuby])
            if !baseText.isEmpty && !reading.isEmpty {
                tokens.append(.ruby(id: nextId, base: baseText, reading: reading, isBold: isBold))
                nextId += 1
            } else {
                let fallback = baseText + (reading.isEmpty ? "" : "《\(reading)》")
                appendWrapSafePlainTokens(fallback, isBold: isBold, into: &tokens, nextId: &nextId)
            }

            cursor = text.index(after: closeRuby)
        }

        return tokens
    }

    private static func inferBaseStartIndex(
        in text: String,
        lowerLimit: String.Index,
        before openRuby: String.Index
    ) -> String.Index {
        guard openRuby > lowerLimit else { return openRuby }
        var scan = text.index(before: openRuby)

        let lastChar = text[scan]
        if isKanjiOrIterationMark(lastChar) {
            while scan > lowerLimit {
                let prev = text.index(before: scan)
                if isKanjiOrIterationMark(text[prev]) {
                    scan = prev
                } else {
                    break
                }
            }
            return scan
        }

        if lastChar.isASCII && (lastChar.isLetter || lastChar.isNumber) {
            while scan > lowerLimit {
                let prev = text.index(before: scan)
                let c = text[prev]
                if c.isASCII && (c.isLetter || c.isNumber || c == "-") {
                    scan = prev
                } else {
                    break
                }
            }
            return scan
        }

        return scan
    }

    private static func appendWrapSafePlainTokens(
        _ plain: String,
        isBold: Bool,
        into tokens: inout [RubyTextToken],
        nextId: inout Int
    ) {
        guard !plain.isEmpty else { return }
        var chunks: [String] = []
        var asciiRun = ""

        for ch in plain {
            if ch.isASCII && (ch.isLetter || ch.isNumber || ch == "-" || ch == "." || ch == "/") {
                asciiRun.append(ch)
                continue
            }
            if !asciiRun.isEmpty {
                chunks.append(asciiRun)
                asciiRun.removeAll(keepingCapacity: true)
            }

            if isLineStartForbiddenPunctuation(ch), !chunks.isEmpty {
                chunks[chunks.count - 1].append(ch)
            } else if ch == " " && !chunks.isEmpty {
                chunks[chunks.count - 1].append(ch)
            } else {
                chunks.append(String(ch))
            }
        }
        if !asciiRun.isEmpty {
            chunks.append(asciiRun)
        }

        for chunk in chunks {
            tokens.append(.plain(id: nextId, text: chunk, isBold: isBold, isCode: false))
            nextId += 1
        }
    }

    private static func isKanjiOrIterationMark(_ ch: Character) -> Bool {
        guard let scalar = ch.unicodeScalars.first else { return false }
        return (0x4E00...0x9FFF).contains(scalar.value)
            || (0x3400...0x4DBF).contains(scalar.value)
            || scalar.value == 0x3005
            || scalar.value == 0x30F6
            || scalar.value == 0x30F5
    }

    private static func isLineStartForbiddenPunctuation(_ ch: Character) -> Bool {
        let forbidden: Set<Character> = [
            "、", "。", "，", "．", "」", "』", "）", "】", "》",
            "・", "：", "；", "！", "？", "ー", "っ", "ゃ", "ゅ", "ょ",
            "ッ", "ャ", "ュ", "ョ", ",", ".", ")", "]", "!", "?"
        ]
        return forbidden.contains(ch)
    }
}

/// 【职责说明】：专为混排日语正文字体与顶部振假名（Ruby）设计的基线对齐流式换行 `SwiftUI.Layout` 容器。
/// 【设计模式】：自定义流式排版策略 (Custom Layout Engine)。
/// 【设计原则】：遵循单一职责原则(SRP)，使用 `.lastTextBaseline` 动态对齐带假名汉字与纯文本行，确保 iPhone/iPad 多宽度零截断。
public struct RubyFlowLayout: Layout {
    private let lineSpacing: CGFloat
    private let itemSpacing: CGFloat

    /// 初始化流式排版引擎。
    ///
    /// 【业务意图】：配置日语正文段落中汉字与顶部分离式振假名的行距与词元间距。
    /// 【边界条件】：行距与字距低于 0 时安全钳位至 `0`。
    /// 【副作用说明】：纯布局值初始化，无副作用。
    public init(lineSpacing: CGFloat = 8, itemSpacing: CGFloat = 0) {
        self.lineSpacing = max(0, lineSpacing)
        self.itemSpacing = max(0, itemSpacing)
    }

    private struct PlacedRow {
        var indices: [Int] = []
        var maxAscent: CGFloat = 0
        var maxDescent: CGFloat = 0
        var width: CGFloat = 0
    }

    /// 测算所有基线对齐分词行折叠后的最适包围尺寸。
    ///
    /// 【业务意图】：根据当前容器宽度计算多行振假名文本的总高度，消除 iPhone/iPad 动态换行截断。
    /// 【边界条件】：子视图为空时返回 `.zero`；未给定宽度时回退安全默认宽 `340pt`。
    /// 【副作用说明】：只读几何计算，无副作用。
    public func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let availableWidth = resolveMaxWidth(from: proposal)
        let rows = computeRows(availableWidth: availableWidth, subviews: subviews)

        var totalHeight: CGFloat = 0
        var maxRowWidth: CGFloat = 0
        for (rowIdx, row) in rows.enumerated() {
            totalHeight += row.maxAscent + row.maxDescent
            if rowIdx < rows.count - 1 {
                totalHeight += lineSpacing
            }
            maxRowWidth = max(maxRowWidth, row.width)
        }

        let finalWidth = proposal.width ?? maxRowWidth
        return CGSize(width: min(finalWidth, max(maxRowWidth, proposal.width ?? maxRowWidth)), height: totalHeight)
    }

    /// 在指定包围盒内按末行基线（`.lastTextBaseline`）放置全部平文本与振假名子视图。
    ///
    /// 【业务意图】：让带顶部假名注音的汉字与普通平假名/句读在基线处严丝合缝对齐。
    /// 【边界条件】：边界宽度不足 `1pt` 时自动使用提案宽度；不可用基线回退为视图底边高度。
    /// 【副作用说明】：在 SwiftUI 布局阶段定位各子视图坐标。
    public func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        guard !subviews.isEmpty else { return }
        let availableWidth = bounds.width > 1 ? bounds.width : resolveMaxWidth(from: proposal)
        let rows = computeRows(availableWidth: availableWidth, subviews: subviews)

        var currentY = bounds.minY
        for (rowIdx, row) in rows.enumerated() {
            var currentX = bounds.minX

            for subviewIdx in row.indices {
                let subview = subviews[subviewIdx]
                let dims = subview.dimensions(in: .unspecified)
                let baseline = dims[.lastTextBaseline]
                let safeBaseline = (baseline.isFinite && baseline > 0) ? baseline : dims.height
                let yOffset = row.maxAscent - safeBaseline

                subview.place(
                    at: CGPoint(x: currentX, y: currentY + yOffset),
                    anchor: .topLeading,
                    proposal: ProposedViewSize(width: dims.width, height: dims.height)
                )
                currentX += dims.width + itemSpacing
            }

            currentY += row.maxAscent + row.maxDescent
            if rowIdx < rows.count - 1 {
                currentY += lineSpacing
            }
        }
    }

    private func resolveMaxWidth(from proposal: ProposedViewSize) -> CGFloat {
        if let w = proposal.width, w.isFinite, w > 20 {
            return w
        }
        return 340
    }

    private func computeRows(availableWidth: CGFloat, subviews: Subviews) -> [PlacedRow] {
        var rows: [PlacedRow] = [PlacedRow()]

        for idx in subviews.indices {
            let dims = subviews[idx].dimensions(in: .unspecified)
            let w = dims.width
            let h = dims.height
            let rawBaseline = dims[.lastTextBaseline]
            let ascent = (rawBaseline.isFinite && rawBaseline > 0) ? rawBaseline : h
            let descent = max(0, h - ascent)

            var current = rows[rows.count - 1]
            let addedWidth = current.indices.isEmpty ? w : (itemSpacing + w)

            if !current.indices.isEmpty && (current.width + addedWidth > availableWidth + 0.5) {
                rows.append(PlacedRow(indices: [idx], maxAscent: ascent, maxDescent: descent, width: w))
            } else {
                current.indices.append(idx)
                current.width += addedWidth
                current.maxAscent = max(current.maxAscent, ascent)
                current.maxDescent = max(current.maxDescent, descent)
                rows[rows.count - 1] = current
            }
        }

        return rows
    }
}

/// 【职责说明】：支持原生日语 `漢字《ふりがな》` 振假名、行内重点词汇强调与检索词高亮的复合排版组件。
/// 【设计模式】：复合呈现组件 (Composite View)。
/// 【设计原则】：遵循单一职责原则(SRP)与日语组版规范（支持显隐切换与字号缩放）。
public struct RubyJapaneseTextView: View {
    @Environment(\.kataruPalette) private var palette
    private let text: String
    private let showRuby: Bool
    private let fontSize: CGFloat
    private let fontDesign: Font.Design
    private let baseWeight: Font.Weight
    private let textColor: Color?
    private let lineSpacing: CGFloat
    private let paragraphSpacing: CGFloat
    private let highlightedKeyword: String?

    /// 初始化支持振假名注音的日语文本组件。
    ///
    /// 【业务意图】：既可展示优雅的「漢字の上に小さく振られるふりがな」，也可在用户设置关闭时自动回退为纯净排版。
    /// 【边界条件】：空字符串安全渲染为空白占位；含换行段落自动保留段落呼吸间距。
    /// 【副作用说明】：纯视图渲染。
    public init(
        _ text: String,
        showRuby: Bool = true,
        fontSize: CGFloat = 16.0,
        fontDesign: Font.Design = .default,
        baseWeight: Font.Weight = .regular,
        textColor: Color? = nil,
        lineSpacing: CGFloat = 8.0,
        paragraphSpacing: CGFloat = 10.0,
        highlightedKeyword: String? = nil
    ) {
        self.text = text
        self.showRuby = showRuby
        self.fontSize = max(11, fontSize)
        self.fontDesign = fontDesign
        self.baseWeight = baseWeight
        self.textColor = textColor
        self.lineSpacing = lineSpacing
        self.paragraphSpacing = paragraphSpacing
        self.highlightedKeyword = highlightedKeyword
    }

    public var body: some View {
        let resolvedInk = textColor ?? palette.inkPrimary
        let paragraphs = RubyTextParser.parseParagraphs(text)
        let containsAnyRuby = text.contains("《") && showRuby

        VStack(alignment: .leading, spacing: paragraphSpacing) {
            ForEach(Array(paragraphs.enumerated()), id: \.offset) { _, tokens in
                if tokens.isEmpty {
                    Spacer().frame(height: 2)
                } else if containsAnyRuby && tokens.contains(where: { if case .ruby = $0 { return true }; return false }) {
                    RubyFlowLayout(lineSpacing: lineSpacing, itemSpacing: 0) {
                        ForEach(tokens) { token in
                            tokenView(token, resolvedInk: resolvedInk)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    plainFallbackText(tokens: tokens, resolvedInk: resolvedInk)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(RubyTextParser.stripRubyMarkup(text))
    }

    @ViewBuilder
    private func tokenView(_ token: RubyTextToken, resolvedInk: Color) -> some View {
        switch token {
        case .plain(_, let chunk, let isBold, let isCode):
            if isCode {
                Text(chunk)
                    .font(.system(size: fontSize * 0.90, weight: .semibold, design: .monospaced))
                    .foregroundStyle(palette.indigo)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(palette.indigoSoft)
                    )
            } else {
                let isHit = isKeywordMatch(chunk)
                Text(chunk)
                    .font(.system(size: fontSize, weight: isBold ? .bold : baseWeight, design: fontDesign))
                    .foregroundStyle(isHit ? palette.vermilion : resolvedInk)
                    .background(isHit ? palette.vermilionSoft : Color.clear)
            }

        case .ruby(_, let base, let reading, let isBold):
            let rubyFontSize = max(7.5, fontSize * 0.40)
            let isHit = isKeywordMatch(base) || isKeywordMatch(reading)
            VStack(spacing: 0) {
                if showRuby {
                    Text(reading)
                        .font(.system(size: rubyFontSize, weight: .medium, design: .default))
                        .tracking(-0.3)
                        .foregroundStyle(isHit ? palette.vermilionReadable : palette.inkSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .fixedSize(horizontal: true, vertical: true)
                }
                Text(base)
                    .font(.system(size: fontSize, weight: isBold ? .bold : baseWeight, design: fontDesign))
                    .foregroundStyle(isHit ? palette.vermilionReadable : resolvedInk)
                    .fixedSize(horizontal: true, vertical: true)
            }
            .padding(.horizontal, isHit ? 2 : 0)
            .background(
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(isHit ? palette.vermilionSoft : Color.clear)
            )
        }
    }

    private func plainFallbackText(tokens: [RubyTextToken], resolvedInk: Color) -> some View {
        var composed = AttributedString()
        for token in tokens {
            switch token {
            case .plain(_, let chunk, let isBold, let isCode):
                var part = AttributedString(chunk)
                if isCode {
                    part.font = .system(size: fontSize * 0.92, weight: .semibold, design: .monospaced)
                    part.foregroundColor = palette.indigo
                } else {
                    part.font = .system(size: fontSize, weight: isBold ? .bold : baseWeight, design: fontDesign)
                    let isHit = isKeywordMatch(chunk)
                    part.foregroundColor = isHit ? palette.vermilion : resolvedInk
                    if isHit {
                        part.backgroundColor = palette.vermilionSoft
                    }
                }
                composed.append(part)

            case .ruby(_, let base, _, let isBold):
                var part = AttributedString(base)
                part.font = .system(size: fontSize, weight: isBold ? .bold : baseWeight, design: fontDesign)
                part.foregroundColor = isKeywordMatch(base) ? palette.vermilion : resolvedInk
                composed.append(part)
            }
        }
        return Text(composed)
            .lineSpacing(lineSpacing * 0.65)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func isKeywordMatch(_ segment: String) -> Bool {
        guard let keyword = highlightedKeyword?.trimmingCharacters(in: .whitespacesAndNewlines),
              !keyword.isEmpty else {
            return false
        }
        return segment.localizedCaseInsensitiveContains(keyword)
    }
}
