import SwiftUI

/// 【职责说明】：在书斋首屏顶部突出呈现当前最需强化的认知盲点聚焦横幅（引导直接修复因果断层或术语逃避）。
/// 【设计模式】：焦点提示横幅组件 (Priority Focus Callout)。
/// 【设计原则】：遵循单一职责原则(SRP)与教育防伪掌握原则。
public struct LibraryBlindSpotFocusBanner: View {
    @Environment(\.kataruPalette) private var palette
    private let concept: ConceptUnit
    private let assessment: ConceptBlindSpotAssessment
    private let showRuby: Bool
    private let onOpenStudio: () -> Void
    private let onOpenReader: () -> Void

    /// 初始化盲点优先强化焦点横幅。
    ///
    /// 【业务意图】：将优先级最高的 L0/L1 或逾期漏洞概念置于书斋首屏醒目位置，缩短进入费曼改写的路径。
    /// 【边界条件】：遵循用户全局振假名开关 `showRuby`；全部操作仅触发回调不直接改动数据源。
    /// 【副作用说明】：纯视图渲染。
    public init(
        concept: ConceptUnit,
        assessment: ConceptBlindSpotAssessment,
        showRuby: Bool,
        onOpenStudio: @escaping () -> Void,
        onOpenReader: @escaping () -> Void
    ) {
        self.concept = concept
        self.assessment = assessment
        self.showRuby = showRuby
        self.onOpenStudio = onOpenStudio
        self.onOpenReader = onOpenReader
    }

    public var body: some View {
        let tone = palette.color(for: concept.masteryLevel)

        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack(spacing: KataruSpacing.xs) {
                HankoSealCanvasView(
                    character: "要",
                    tintColor: palette.vermilion,
                    seed: 44,
                    isFilledSeal: true,
                    size: 24
                )

                Text("優先補強フォーカス")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.vermilion)

                Spacer()

                MasteryStampView(mastery: concept.masteryLevel, style: .compactPill)
            }

            RubyJapaneseTextView(
                concept.rubyTitle,
                showRuby: showRuby,
                fontSize: 17.5,
                fontDesign: .serif,
                baseWeight: .bold,
                textColor: palette.inkPrimary,
                lineSpacing: 5
            )

            HStack(spacing: KataruSpacing.xs) {
                Text(assessment.primaryReasonLabel)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(tone)

                Text("・")
                    .foregroundStyle(palette.inkTertiary)

                Text(assessment.actionHintLabel)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)
            }

            HStack(spacing: KataruSpacing.xs) {
                Button(action: onOpenStudio) {
                    HStack(spacing: 5) {
                        Image(systemName: "pencil.line")
                            .font(.system(size: 12, weight: .bold))
                        Text("執筆工房で言語化する")
                            .font(.system(size: 12, weight: .bold))
                    }
                    .foregroundStyle(palette.onAccentInk)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Capsule(style: .continuous).fill(palette.vermilion))
                }
                .buttonStyle(TactilePressButtonStyle())

                Button(action: onOpenReader) {
                    HStack(spacing: 4) {
                        Image(systemName: "book.pages")
                            .font(.system(size: 11.5, weight: .semibold))
                        Text("原典を再確認")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(palette.indigo)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
                    .background(
                        Capsule(style: .continuous)
                            .fill(palette.indigoSoft)
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(palette.indigo.opacity(0.32), lineWidth: 0.9)
                            )
                    )
                }
                .buttonStyle(TactilePressButtonStyle())

                Spacer()

                Text("保持率 \(assessment.formattedRetentionPercent)")
                    .font(KataruTypography.monoMetric(size: 11.5))
                    .foregroundStyle(palette.inkTertiary)
            }
            .padding(.top, 2)
        }
        .sumiCard(elevation: .accented(palette.vermilion), cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }
}

/// 【职责说明】：书斋核心概念卡片组件（展示振假名标题、掌握印章、当前阶段、盲点诊断、一句话命题与三路径工作台直达按钮）。
/// 【设计模式】：复合展示与动作卡片 (Concept Card View)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Bear × MarginNote 纸墨信息密度标准。
public struct LibraryConceptCardView: View {
    @Environment(\.kataruPalette) private var palette
    private let concept: ConceptUnit
    private let assessment: ConceptBlindSpotAssessment
    private let isActive: Bool
    private let showRuby: Bool
    private let onSelectCard: () -> Void
    private let onTogglePin: () -> Void
    private let onSelectTag: (String) -> Void
    private let onOpenStudio: () -> Void
    private let onOpenGraph: () -> Void
    private let onOpenSourceReader: () -> Void

    /// 初始化书斋概念展示卡。
    ///
    /// 【业务意图】：在一张高对比纸墨卡片中完整呈现概念掌握状态、认知漏洞与直达「執筆」「図解盤」「原典抜粋」的清晰路径。
    /// 【边界条件】：所有数值、标签与摘录计数安全兼容空数组；自适应紧凑与宽屏卡片网格宽度。
    /// 【副作用说明】：纯视图渲染，用户交互全部通过回调委派外部协调器。
    public init(
        concept: ConceptUnit,
        assessment: ConceptBlindSpotAssessment,
        isActive: Bool,
        showRuby: Bool,
        onSelectCard: @escaping () -> Void,
        onTogglePin: @escaping () -> Void,
        onSelectTag: @escaping (String) -> Void,
        onOpenStudio: @escaping () -> Void,
        onOpenGraph: @escaping () -> Void,
        onOpenSourceReader: @escaping () -> Void
    ) {
        self.concept = concept
        self.assessment = assessment
        self.isActive = isActive
        self.showRuby = showRuby
        self.onSelectCard = onSelectCard
        self.onTogglePin = onTogglePin
        self.onSelectTag = onSelectTag
        self.onOpenStudio = onOpenStudio
        self.onOpenGraph = onOpenGraph
        self.onOpenSourceReader = onOpenSourceReader
    }

    public var body: some View {
        let disciplineColor = palette.readableColor(for: concept.discipline)
        let cleanExcerpt = RubyTextParser.stripRubyMarkup(concept.coreThesis)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let primaryLeafTag = concept.tags.first.map { tag -> String in
            let stripped = tag.hasPrefix("#") ? String(tag.dropFirst()) : tag
            let leaf = stripped.split(separator: "/").last.map(String.init) ?? stripped
            return "#\(leaf)"
        }

        VStack(alignment: .leading, spacing: 7) {
            // 1. 静謐な眉見出し（分野ドット ＋ ステージ ＋ 習熟印文字のみ ＋ ピン）
            HStack(spacing: 6) {
                Circle()
                    .fill(disciplineColor)
                    .frame(width: 6, height: 6)

                Text(concept.discipline.shortJapaneseTitle)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(disciplineColor)

                Text("・\(concept.currentStage.code)")
                    .font(KataruTypography.monoMetric(size: 11))
                    .foregroundStyle(palette.inkTertiary)

                Spacer(minLength: 4)

                Text(concept.masteryLevel.code)
                    .font(KataruTypography.monoMetric(size: 10.5))
                    .foregroundStyle(masteryToneColor)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        Capsule(style: .continuous)
                            .fill(palette.softBackground(for: concept.masteryLevel))
                    )

                Button(action: onTogglePin) {
                    Image(systemName: concept.isPinned ? "pin.fill" : "pin")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(
                            concept.isPinned
                                ? (isActive ? palette.vermilionReadable : palette.inkSecondary.opacity(0.75))
                                : palette.inkTertiary.opacity(0.45)
                        )
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(concept.isPinned ? "ピン留めを外す" : "ピン留めする")
            }

            // 2. 主題タイトル（振り仮名付き明朝見出し）＋ 2行要約
            Button(action: onSelectCard) {
                VStack(alignment: .leading, spacing: 5) {
                    RubyJapaneseTextView(
                        concept.rubyTitle.isEmpty ? concept.title : concept.rubyTitle,
                        showRuby: showRuby,
                        fontSize: 17.5,
                        fontDesign: .serif,
                        baseWeight: .bold,
                        textColor: palette.inkPrimary,
                        lineSpacing: 4
                    )

                    if !cleanExcerpt.isEmpty {
                        Text(cleanExcerpt)
                            .font(.system(size: 13.5, weight: .regular))
                            .foregroundStyle(palette.inkSecondary)
                            .lineSpacing(3.5)
                            .lineLimit(2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // 3. 静かな下段フッター（代表葉タグ・記憶保持率・執筆/図解の簡潔アイコン導線）
            HStack(spacing: 8) {
                if let leafTag = primaryLeafTag {
                    Button {
                        if let rawTag = concept.tags.first {
                            onSelectTag(rawTag)
                        }
                    } label: {
                        Text(leafTag)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(palette.inkTertiary)
                            .lineLimit(1)
                    }
                    .buttonStyle(.plain)
                }

                if assessment.totalCheckpoints > 0 {
                    Text("・因果 \(assessment.satisfiedCheckpoints)/\(assessment.totalCheckpoints)")
                        .font(KataruTypography.monoMetric(size: 10.5))
                        .foregroundStyle(assessment.needsReinforcement ? palette.ochreReadable : palette.inkTertiary)
                }

                Text("・保持 \(assessment.formattedRetentionPercent)")
                    .font(KataruTypography.monoMetric(size: 10.5))
                    .foregroundStyle(palette.inkTertiary)

                Spacer(minLength: 4)

                Button(action: onOpenSourceReader) {
                    Image(systemName: "book.pages")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(palette.evergreenReadable)
                        .frame(width: 26, height: 24)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("原典抜粋")

                Button(action: onOpenGraph) {
                    Image(systemName: "point.3.connected.trianglepath.dotted")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(palette.indigoReadable)
                        .frame(width: 26, height: 24)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("図解盤")

                Button(action: onOpenStudio) {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(palette.vermilionReadable)
                        .frame(width: 26, height: 24)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("執筆")
            }
            .padding(.top, 2)
        }
        .sumiCard(
            elevation: isActive ? .elevated : .standard,
            cornerRadius: KataruRadius.card,
            padding: 14,
            isSelected: isActive
        )
    }

    private var masteryToneColor: Color {
        switch concept.masteryLevel {
        case .l0Unstarted: return palette.inkTertiary
        case .l1JargonEcho: return palette.ochreReadable
        case .l2CausalClosure: return palette.evergreenReadable
        case .l3TransferMastery: return palette.vermilionReadable
        }
    }
}

/// 【职责说明】：渲染书斋全文检索命中的高亮切片结果列表及「もしかして」假名纠偏建议栏。
/// 【设计模式】：检索结果呈示组件 (Search Results Section)。
/// 【设计原则】：遵循单一职责原则(SRP)与日语检索无缝反馈规范。
public struct LibrarySearchResultsSection: View {
    @Environment(\.kataruPalette) private var palette
    private let query: String
    private let items: [LibrarySearchPresentationItem]
    private let didYouMeanSuggestions: [String]
    private let showRuby: Bool
    private let onSelectSuggestion: (String) -> Void
    private let onSelectItem: (ConceptUnit) -> Void
    private let onOpenStudio: (ConceptUnit) -> Void
    private let onOpenReader: (ConceptUnit) -> Void

    /// 初始化书斋检索结果呈示区。
    ///
    /// 【业务意图】：在搜索关键词激活时渲染带匹配字段标签和高亮切片的 `SearchResultHighlightRow` 列表；零命中时优雅引导近似词。
    /// 【边界条件】：结果集为空时展示水墨空态插画与拼写建议胶囊。
    /// 【副作用说明】：纯视图渲染，点击结果行或推荐词回调外层路由。
    public init(
        query: String,
        items: [LibrarySearchPresentationItem],
        didYouMeanSuggestions: [String],
        showRuby: Bool,
        onSelectSuggestion: @escaping (String) -> Void,
        onSelectItem: @escaping (ConceptUnit) -> Void,
        onOpenStudio: @escaping (ConceptUnit) -> Void,
        onOpenReader: @escaping (ConceptUnit) -> Void
    ) {
        self.query = query
        self.items = items
        self.didYouMeanSuggestions = didYouMeanSuggestions
        self.showRuby = showRuby
        self.onSelectSuggestion = onSelectSuggestion
        self.onSelectItem = onSelectItem
        self.onOpenStudio = onOpenStudio
        self.onOpenReader = onOpenReader
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("検索結果（日本語Bi-gram索引）", systemImage: "text.magnifyingglass")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.indigo)

                Spacer()

                Text("\(items.count)件一致")
                    .font(KataruTypography.monoMetric(size: 12))
                    .foregroundStyle(items.isEmpty ? palette.crimson : palette.evergreen)
            }

            if items.isEmpty {
                VStack(spacing: KataruSpacing.sm) {
                    SumiEmptyStateIllustration(
                        kind: .emptySearch,
                        title: "「\(query)」に一致する概念が見つかりません",
                        subtitle: "ひらがな読み・カタカナ用語・#タグ名や、絞り込み条件を緩めて再検索できます。"
                    )

                    if !didYouMeanSuggestions.isEmpty {
                        SearchSuggestionChipBar(
                            titlePrefix: "もしかして：",
                            suggestions: didYouMeanSuggestions,
                            onSelectSuggestion: onSelectSuggestion
                        )
                    }
                }
                .frame(maxWidth: .infinity)
                .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
            } else {
                LazyVStack(spacing: KataruSpacing.sm) {
                    ForEach(items) { item in
                        VStack(alignment: .leading, spacing: 6) {
                            SearchResultHighlightRow(
                                title: RubyTextParser.stripRubyMarkup(item.concept.rubyTitle),
                                disciplineTitle: item.concept.discipline.japaneseTitle,
                                mastery: item.concept.masteryLevel,
                                matchedFieldLabel: item.matchedFieldLabel,
                                chunks: item.chunks
                            ) {
                                onSelectItem(item.concept)
                            }

                            HStack(spacing: KataruSpacing.xs) {
                                Text(item.assessment.primaryReasonLabel)
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(palette.inkTertiary)

                                Spacer()

                                Button {
                                    onOpenStudio(item.concept)
                                } label: {
                                    Label("執筆へ", systemImage: "pencil.line")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(palette.vermilion)
                                }
                                .buttonStyle(.plain)

                                Button {
                                    onOpenReader(item.concept)
                                } label: {
                                    Label("原典抜粋", systemImage: "book.pages")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(palette.indigo)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, KataruSpacing.xs)
                        }
                    }
                }
            }
        }
    }
}
