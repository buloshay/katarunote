import SwiftUI

/// 【职责说明】：在费曼素描原稿内标记三眼诊断片段（専門用語・因果断層・境界欠落）的结构化标注模型。
/// 【设计模式】：不可变值模型 (Annotation Span DTO)。
/// 【设计原则】：遵循单一职责原则(SRP)与值语义不可变性。
public struct TripleFilterInlineSpan: Identifiable, Sendable, Hashable {
    public let id: String
    public let text: String
    public let category: GapCategory?
    public let titleHint: String
    public let suggestionId: UUID?
    public let gapId: UUID?

    /// 初始化单段行内高亮标注词元。
    ///
    /// 【业务意图】：将原始草稿切分为普通片段与带语义诊断属性的交互片段。
    /// 【边界条件】：`category == nil` 表示未命中漏洞的普通文本；可选关联术语改写或诊断漏洞 ID。
    /// 【副作用说明】：纯值构造，无副作用。
    public init(
        id: String,
        text: String,
        category: GapCategory?,
        titleHint: String = "",
        suggestionId: UUID? = nil,
        gapId: UUID? = nil
    ) {
        self.id = id
        self.text = text
        self.category = category
        self.titleHint = titleHint
        self.suggestionId = suggestionId
        self.gapId = gapId
    }
}

/// 【职责说明】：将原始草稿文本、`JargonRewriteSuggestion` 与 `DetectedGap` 对齐切分为带语义着色的文本段流。
/// 【设计模式】：无状态领域解析器 (Stateless Highlighter Engine)。
/// 【设计原则】：遵循单一职责原则(SRP)与防御性边界处理。
public enum TripleFilterSpanSegmenter {
    /// 基于原稿、术语改写建议列表与诊断漏洞高亮摘录，生成互不重叠的顺序片段列表。
    ///
    /// 【业务意图】：同时支持按字符偏移精准命中与按子串模糊定位，保证用户编辑中途也不会因偏移过期导致空白或崩溃。
    /// 【边界条件】：若多个标记发生区间重叠，优先保留更早出现且较短的具体术语改写标记；空文本返回空数组。
    /// 【副作用说明】：纯函数无副作用。
    public static func segment(
        draft: String,
        jargonSuggestions: [JargonRewriteSuggestion],
        gaps: [DetectedGap],
        activeFilter: GapCategory? = nil
    ) -> [TripleFilterInlineSpan] {
        guard !draft.isEmpty else { return [] }
        let totalCount = draft.count

        struct RawMarker {
            let startOffset: Int
            let endOffset: Int
            let category: GapCategory
            let titleHint: String
            let suggestionId: UUID?
            let gapId: UUID?
        }

        var markers: [RawMarker] = []

        if activeFilter == nil || activeFilter == .jargonCopOut {
            for suggestion in jargonSuggestions where !suggestion.term.isEmpty {
                if suggestion.occurrenceRangeStart >= 0,
                   suggestion.occurrenceRangeLength > 0,
                   suggestion.occurrenceRangeStart + suggestion.occurrenceRangeLength <= totalCount {
                    let sIdx = draft.index(draft.startIndex, offsetBy: suggestion.occurrenceRangeStart)
                    let eIdx = draft.index(sIdx, offsetBy: suggestion.occurrenceRangeLength)
                    if String(draft[sIdx..<eIdx]) == suggestion.term {
                        markers.append(RawMarker(
                            startOffset: suggestion.occurrenceRangeStart,
                            endOffset: suggestion.occurrenceRangeStart + suggestion.occurrenceRangeLength,
                            category: .jargonCopOut,
                            titleHint: suggestion.term,
                            suggestionId: suggestion.id,
                            gapId: nil
                        ))
                        continue
                    }
                }
                if let range = draft.range(of: suggestion.term) {
                    let start = draft.distance(from: draft.startIndex, to: range.lowerBound)
                    let end = draft.distance(from: draft.startIndex, to: range.upperBound)
                    markers.append(RawMarker(
                        startOffset: start,
                        endOffset: end,
                        category: .jargonCopOut,
                        titleHint: suggestion.term,
                        suggestionId: suggestion.id,
                        gapId: nil
                    ))
                }
            }
        }

        for gap in gaps where !gap.highlightedSnippet.isEmpty {
            if let filter = activeFilter, filter != gap.category { continue }
            if let range = draft.range(of: gap.highlightedSnippet) {
                let start = draft.distance(from: draft.startIndex, to: range.lowerBound)
                let end = draft.distance(from: draft.startIndex, to: range.upperBound)
                markers.append(RawMarker(
                    startOffset: start,
                    endOffset: end,
                    category: gap.category,
                    titleHint: gap.title,
                    suggestionId: nil,
                    gapId: gap.id
                ))
            }
        }

        let sorted = markers.sorted { lhs, rhs in
            if lhs.startOffset != rhs.startOffset { return lhs.startOffset < rhs.startOffset }
            return (lhs.endOffset - lhs.startOffset) < (rhs.endOffset - rhs.startOffset)
        }

        var accepted: [RawMarker] = []
        var cursor = 0
        for item in sorted {
            if item.startOffset >= cursor && item.endOffset > item.startOffset && item.endOffset <= totalCount {
                accepted.append(item)
                cursor = item.endOffset
            }
        }

        var output: [TripleFilterInlineSpan] = []
        var pos = 0
        var idxCounter = 0

        for marker in accepted {
            if marker.startOffset > pos {
                let sIdx = draft.index(draft.startIndex, offsetBy: pos)
                let eIdx = draft.index(draft.startIndex, offsetBy: marker.startOffset)
                output.append(TripleFilterInlineSpan(
                    id: "plain_\(idxCounter)",
                    text: String(draft[sIdx..<eIdx]),
                    category: nil
                ))
                idxCounter += 1
            }
            let ms = draft.index(draft.startIndex, offsetBy: marker.startOffset)
            let me = draft.index(draft.startIndex, offsetBy: marker.endOffset)
            output.append(TripleFilterInlineSpan(
                id: "mark_\(idxCounter)_\(marker.startOffset)",
                text: String(draft[ms..<me]),
                category: marker.category,
                titleHint: marker.titleHint,
                suggestionId: marker.suggestionId,
                gapId: marker.gapId
            ))
            idxCounter += 1
            pos = marker.endOffset
        }

        if pos < totalCount {
            let sIdx = draft.index(draft.startIndex, offsetBy: pos)
            output.append(TripleFilterInlineSpan(
                id: "plain_tail_\(idxCounter)",
                text: String(draft[sIdx...]),
                category: nil
            ))
        }
        return output
    }
}

/// 【职责说明】：三眼照妖镜（用語逃げ・因果断層・境界脆弱）顶部图例筛选条，支持点击切换按漏洞类型聚焦。
/// 【设计模式】：筛选开关胶囊组件。
/// 【设计原则】：遵循单一职责原则(SRP)与和纸语义色彩约束。
public struct TripleFilterLegendStrip: View {
    @Environment(\.kataruPalette) private var palette
    private let jargonCount: Int
    private let causalCount: Int
    private let boundaryCount: Int
    @Binding private var selectedFilter: GapCategory?

    /// 初始化三眼筛选图例条。
    ///
    /// 【业务意图】：汇总三类诊断漏洞计数并提供点击切换聚焦维度。
    /// 【边界条件】：再次点击已激活维度的胶囊时自动还原为「すべて」。
    /// 【副作用说明】：通过 `Binding` 同步更新筛选状态并触发弹簧动画。
    public init(
        jargonCount: Int,
        causalCount: Int,
        boundaryCount: Int,
        selectedFilter: Binding<GapCategory?>
    ) {
        self.jargonCount = jargonCount
        self.causalCount = causalCount
        self.boundaryCount = boundaryCount
        self._selectedFilter = selectedFilter
    }

    public var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: KataruSpacing.xs) {
                filterPill(title: "すべて", count: jargonCount + causalCount + boundaryCount, category: nil, tone: palette.inkPrimary)
                filterPill(title: "用語逃げ", count: jargonCount, category: .jargonCopOut, tone: palette.color(for: .jargonCopOut))
                filterPill(title: "因果断層", count: causalCount, category: .causalLeap, tone: palette.color(for: .causalLeap))
                filterPill(title: "境界脆弱", count: boundaryCount, category: .boundaryFragility, tone: palette.color(for: .boundaryFragility))
            }
            .padding(.vertical, 2)
        }
    }

    private func filterPill(title: String, count: Int, category: GapCategory?, tone: Color) -> some View {
        let isActive = selectedFilter == category
        return Button {
            withAnimation(KataruMotion.snappySpring) {
                selectedFilter = (selectedFilter == category && category != nil) ? nil : category
            }
        } label: {
            HStack(spacing: 5) {
                Circle()
                    .fill(tone)
                    .frame(width: 7, height: 7)
                Text(title)
                    .font(.system(size: 11.5, weight: isActive ? .bold : .medium))
                Text("\(count)")
                    .font(KataruTypography.monoMetric(size: 11))
                    .foregroundStyle(isActive ? tone : palette.inkTertiary)
            }
            .foregroundStyle(isActive ? palette.inkPrimary : palette.inkSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule(style: .continuous)
                    .fill(isActive ? tone.opacity(palette.isDark ? 0.22 : 0.12) : palette.sunken)
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(isActive ? tone.opacity(0.55) : palette.hairline, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(TactilePressButtonStyle())
    }
}

/// 【职责说明】：渲染带有三眼照妖镜语义波浪/虚线高亮的日语草稿阅读面板，并支持就地展示平易替换方案与漏洞修复引导。
/// 【设计模式】：复合交互诊断视图 (Interactive Diagnostic Text View)。
/// 【设计原则】：遵循单一职责原则(SRP)与和纸/墨黑双模式高对比可读性，遵守学习者振假名偏好设置。
public struct TripleFilterAnnotatedDraftView: View {
    @Environment(\.kataruPalette) private var palette
    private let draft: String
    private let report: GapDiagnosticReport?
    private let showRuby: Bool
    private let onApplyReplacement: ((JargonRewriteSuggestion, String) -> Void)?
    private let onEscalateSocratic: ((DetectedGap) -> Void)?

    @State private var selectedFilter: GapCategory?
    @State private var selectedSuggestion: JargonRewriteSuggestion?

    /// 初始化三眼照妖镜原稿高亮与诊断反馈面板。
    ///
    /// 【业务意图】：将原始手写草稿中的术语逃避、因果断层与边界缺失可视化标出，并联动一键替换或苏格拉底追问。
    /// 【边界条件】：`report == nil` 或草稿为空时安全降级展示引导提示；`showRuby` 透传控制术语读音显隐。
    /// 【副作用说明】：纯视图渲染，仅在用户主动点选时回调改写或苏格拉底追问闭包。
    public init(
        draft: String,
        report: GapDiagnosticReport?,
        showRuby: Bool = true,
        onApplyReplacement: ((JargonRewriteSuggestion, String) -> Void)? = nil,
        onEscalateSocratic: ((DetectedGap) -> Void)? = nil
    ) {
        self.draft = draft
        self.report = report
        self.showRuby = showRuby
        self.onApplyReplacement = onApplyReplacement
        self.onEscalateSocratic = onEscalateSocratic
    }

    public var body: some View {
        let suggestions = report?.jargonSuggestions ?? []
        let gaps = report?.gaps ?? []
        let jargonCount = suggestions.count
        let causalCount = gaps.filter { $0.category == .causalLeap }.count
        let boundaryCount = gaps.filter { $0.category == .boundaryFragility }.count
        let spans = TripleFilterSpanSegmenter.segment(
            draft: draft,
            jargonSuggestions: suggestions,
            gaps: gaps,
            activeFilter: selectedFilter
        )

        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            if report != nil {
                TripleFilterLegendStrip(
                    jargonCount: jargonCount,
                    causalCount: causalCount,
                    boundaryCount: boundaryCount,
                    selectedFilter: $selectedFilter
                )
            }

            if draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text("まだ素描の下書きがありません。まずは原典を見ずに自分の言葉で3行書いてみましょう。")
                    .font(KataruTypography.bodyJapanese(baseSize: 14.5))
                    .foregroundStyle(palette.inkTertiary)
                    .padding(KataruSpacing.md)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.xs)
            } else {
                Text(composedAttributedDraft(spans: spans))
                    .font(KataruTypography.bodyJapanese(baseSize: 15.5))
                    .lineSpacing(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(KataruSpacing.md)
                    .background(
                        RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                            .fill(palette.surface)
                            .overlay(
                                RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                                    .strokeBorder(palette.hairline, lineWidth: 1)
                            )
                    )
            }

            if !suggestions.isEmpty {
                VStack(alignment: .leading, spacing: KataruSpacing.xs) {
                    Text("専門語の平易な言い換え提案（タップして置換）")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.ochre)

                    ForEach(suggestions) { suggestion in
                        JargonRewriteComparisonCard(
                            suggestion: suggestion,
                            isExpanded: selectedSuggestion?.id == suggestion.id,
                            showRuby: showRuby,
                            onToggleExpand: {
                                withAnimation(KataruMotion.gentleEase) {
                                    selectedSuggestion = (selectedSuggestion?.id == suggestion.id) ? nil : suggestion
                                }
                            },
                            onSelectReplacement: { replacement in
                                onApplyReplacement?(suggestion, replacement)
                            }
                        )
                    }
                }
            }

            if !gaps.isEmpty {
                VStack(alignment: .leading, spacing: KataruSpacing.xs) {
                    Text("検出された思考の穴・境界チェック")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.crimson)

                    ForEach(gaps) { gap in
                        gapDetailCard(gap)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func gapDetailCard(_ gap: DetectedGap) -> some View {
        let gapTone = palette.color(for: gap.category)
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                GapCategoryChipView(category: gap.category, severity: gap.severity)
                Text(gap.title)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(palette.inkPrimary)
                Spacer()
            }
            Text(gap.explanation)
                .font(.system(size: 12.5))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(4)

            if !gap.actionablePrompt.isEmpty {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "lightbulb.max.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(gapTone)
                        .padding(.top, 2)
                    Text(gap.actionablePrompt)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(palette.inkPrimary)
                }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                        .fill(gapTone.opacity(palette.isDark ? 0.14 : 0.08))
                )
            }

            if let onEscalateSocratic {
                HStack {
                    Spacer()
                    Button {
                        onEscalateSocratic(gap)
                    } label: {
                        Label("この穴をソクラテス問答で埋める", systemImage: "bubble.left.and.exclamationmark.bubble.right")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(palette.vermilion)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(KataruSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                .fill(palette.surfaceElevated)
                .overlay(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .strokeBorder(gapTone.opacity(0.32), lineWidth: 1)
                )
        )
    }

    private func composedAttributedDraft(spans: [TripleFilterInlineSpan]) -> AttributedString {
        var result = AttributedString()
        for span in spans {
            var segment = AttributedString(span.text)
            if let category = span.category {
                let tone = palette.color(for: category)
                segment.foregroundColor = palette.inkPrimary
                segment.backgroundColor = tone.opacity(palette.isDark ? 0.25 : 0.15)
                segment.underlineStyle = Text.LineStyle(
                    pattern: category == .causalLeap ? .dash : .solid,
                    color: tone
                )
            } else {
                segment.foregroundColor = palette.inkPrimary
            }
            result.append(segment)
        }
        return result
    }
}

/// 【职责说明】：单个专业术语「用語逃げ」的平易化改写对比卡片，展示ふりがな、日常替换词按钮与比喻灵感。
/// 【设计模式】：卡片对比交互组件。
/// 【设计原则】：遵循单一职责原则(SRP)与零阻尼即时操作反馈，遵循用户振假名显隐设置。
public struct JargonRewriteComparisonCard: View {
    @Environment(\.kataruPalette) private var palette
    private let suggestion: JargonRewriteSuggestion
    private let isExpanded: Bool
    private let showRuby: Bool
    private let onToggleExpand: () -> Void
    private let onSelectReplacement: ((String) -> Void)?

    /// 初始化专业术语平易替换对比卡片。
    ///
    /// 【业务意图】：把深奥汉语音读或片假名缩略语并排转化为可点击替换的平易日语表达与比喻线索。
    /// 【边界条件】：当 `showRuby == false` 时隐藏顶部假名注音；`plainReplacements` 为空时安全隐藏候选按钮条。
    /// 【副作用说明】：纯视图渲染，仅在点击折叠或候选胶囊时触发回调。
    public init(
        suggestion: JargonRewriteSuggestion,
        isExpanded: Bool = true,
        showRuby: Bool = true,
        onToggleExpand: @escaping () -> Void = {},
        onSelectReplacement: ((String) -> Void)? = nil
    ) {
        self.suggestion = suggestion
        self.isExpanded = isExpanded
        self.showRuby = showRuby
        self.onToggleExpand = onToggleExpand
        self.onSelectReplacement = onSelectReplacement
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            Button(action: onToggleExpand) {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 1) {
                        if showRuby && !suggestion.readingKana.isEmpty {
                            Text(suggestion.readingKana)
                                .font(KataruTypography.rubyAnnotation())
                                .foregroundStyle(palette.ochre)
                        }
                        Text(suggestion.term)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(palette.inkPrimary)
                    }
                    Image(systemName: "arrow.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.ochre)
                    Text(suggestion.plainReplacements.first ?? "平易な言い換えへ")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.evergreen)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.inkTertiary)
                }
            }
            .buttonStyle(.plain)

            if isExpanded {
                if !suggestion.plainReplacements.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(suggestion.plainReplacements, id: \.self) { candidate in
                                Button {
                                    onSelectReplacement?(candidate)
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "wand.and.stars")
                                            .font(.system(size: 10))
                                        Text(candidate)
                                            .font(.system(size: 12, weight: .semibold))
                                    }
                                    .foregroundStyle(palette.evergreen)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(
                                        Capsule(style: .continuous)
                                            .fill(palette.evergreenSoft)
                                            .overlay(
                                                Capsule(style: .continuous)
                                                    .strokeBorder(palette.evergreen.opacity(0.35), lineWidth: 0.9)
                                            )
                                    )
                                }
                                .buttonStyle(TactilePressButtonStyle())
                            }
                        }
                    }
                }

                if !suggestion.everydayAnalogyHint.isEmpty {
                    Text(suggestion.everydayAnalogyHint)
                        .font(.system(size: 12))
                        .foregroundStyle(palette.inkSecondary)
                        .padding(.top, 2)
                }
            }
        }
        .padding(KataruSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                .fill(palette.surfaceElevated)
                .overlay(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .strokeBorder(palette.ochre.opacity(0.35), lineWidth: 1)
                )
        )
    }
}
