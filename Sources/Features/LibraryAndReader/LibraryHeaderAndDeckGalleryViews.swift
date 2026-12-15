import SwiftUI

/// 【职责说明】：书斋首屏顶部和纸刊头与当日学习概览条（结合主题印章、L3 达人计数、盲点警示及「新しい概念を彫る」入口）。
/// 【设计模式】：复合呈现视图 (Editorial Masthead View)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Bear 风格呼吸感排版规范。
public struct LibraryEditorialHeroBanner: View {
    @Environment(\.kataruPalette) private var palette
    private let totalConceptCount: Int
    private let masteredL3Count: Int
    private let blindSpotCount: Int
    private let dueCount: Int
    private let streakDays: Int
    private let activeDeckTitle: String?
    private let onCreateConcept: () -> Void
    private let onOpenTextbookShelf: () -> Void
    private let onStartDueReview: () -> Void

    /// 初始化书斋刊头与核心行动卡片。
    ///
    /// 【业务意图】：用克制的纸墨视觉呈现当前知识库掌握进度，并把新建概念、打开原典教材与开启今日复盘摆在直观路径上。
    /// 【边界条件】：所有数字均钳位为非负整数，避免除以零。
    /// 【副作用说明】：纯视图渲染，按钮点击触发外部路由回调。
    public init(
        totalConceptCount: Int,
        masteredL3Count: Int,
        blindSpotCount: Int,
        dueCount: Int,
        streakDays: Int,
        activeDeckTitle: String?,
        onCreateConcept: @escaping () -> Void,
        onOpenTextbookShelf: @escaping () -> Void,
        onStartDueReview: @escaping () -> Void
    ) {
        self.totalConceptCount = max(0, totalConceptCount)
        self.masteredL3Count = max(0, masteredL3Count)
        self.blindSpotCount = max(0, blindSpotCount)
        self.dueCount = max(0, dueCount)
        self.streakDays = max(0, streakDays)
        self.activeDeckTitle = activeDeckTitle
        self.onCreateConcept = onCreateConcept
        self.onOpenTextbookShelf = onOpenTextbookShelf
        self.onStartDueReview = onStartDueReview
    }

    public var body: some View {
        let ratio = totalConceptCount > 0 ? Double(masteredL3Count) / Double(totalConceptCount) : 0.0

        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: KataruSpacing.sm) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(activeDeckTitle.map { "書斎 ・ \($0)" } ?? "書斎と概念アーカイブ")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.vermilion)
                        .lineLimit(1)

                    Text("自分の言葉で、知識の因果を彫る")
                        .font(KataruTypography.editorialTitle(scale: 0.90))
                        .foregroundStyle(palette.inkPrimary)
                        .lineLimit(2)
                }

                Spacer(minLength: 4)

                KataruProgressRing(
                    progress: ratio,
                    centerLabel: "\(masteredL3Count)/\(totalConceptCount)",
                    subtitleLabel: "L3達人",
                    size: 54,
                    lineWidth: 5.0,
                    tone: .vermilion
                )
            }

            HStack(spacing: 8) {
                Button(action: onCreateConcept) {
                    HStack(spacing: 5) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 12, weight: .bold))
                        Text("新しい概念を彫る")
                            .font(.system(size: 12, weight: .bold))
                    }
                    .foregroundStyle(palette.onAccentInk)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6.5)
                    .background(Capsule(style: .continuous).fill(palette.vermilion))
                }
                .buttonStyle(TactilePressButtonStyle())

                Button(action: onOpenTextbookShelf) {
                    HStack(spacing: 4) {
                        Image(systemName: "book.pages.fill")
                            .font(.system(size: 11.5, weight: .semibold))
                        Text("原典書架")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(palette.indigo)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6.5)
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

                Spacer(minLength: 4)

                Button(action: onStartDueReview) {
                    Text(dueCount > 0 ? "復習 \(dueCount)件 ›" : "復習完了")
                        .font(KataruTypography.monoMetric(size: 11.5))
                        .foregroundStyle(dueCount > 0 ? palette.ochre : palette.evergreen)
                        .lineLimit(1)
                }
                .buttonStyle(.plain)
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: 12)
    }
}

/// 【职责说明】：6 大学科水平封面画廊与学科进度条组件，支持点击卡组切换过滤并直接打开该学科内置原典 PDF 教材。
/// 【设计模式】：画廊展示与分发组件 (Deck Gallery Component)。
/// 【设计原则】：遵循单一职责原则(SRP)与双模式视觉一致性原则。
public struct LibraryDeckGallerySection: View {
    @Environment(\.kataruPalette) private var palette
    private let decks: [StudyDeck]
    private let concepts: [ConceptUnit]
    private let summaries: [DisciplineProgressSummary]
    private let selectedDiscipline: StudyDiscipline?
    private let onSelectDeck: (StudyDeck) -> Void
    private let onClearDiscipline: () -> Void
    private let onOpenTextbookForDiscipline: (StudyDiscipline) -> Void

    /// 初始化六大学科水平画廊区块。
    ///
    /// 【业务意图】：利用程序化几何封面横幅展示各学科全貌，提供即时学科过滤与原典教材直达入口。
    /// 【边界条件】：卡组为空或缺少统计摘要时安全按 0 渲染，不发生除零或越界。
    /// 【副作用说明】：纯视图渲染，交互通过回调上抛。
    public init(
        decks: [StudyDeck],
        concepts: [ConceptUnit],
        summaries: [DisciplineProgressSummary],
        selectedDiscipline: StudyDiscipline?,
        onSelectDeck: @escaping (StudyDeck) -> Void,
        onClearDiscipline: @escaping () -> Void,
        onOpenTextbookForDiscipline: @escaping (StudyDiscipline) -> Void
    ) {
        self.decks = decks
        self.concepts = concepts
        self.summaries = summaries
        self.selectedDiscipline = selectedDiscipline
        self.onSelectDeck = onSelectDeck
        self.onClearDiscipline = onClearDiscipline
        self.onOpenTextbookForDiscipline = onOpenTextbookForDiscipline
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack(spacing: KataruSpacing.xs) {
                Label("6大専門領域テキスト・デッキ", systemImage: "square.stack.3d.up.fill")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)

                Spacer()

                if selectedDiscipline != nil {
                    Button(action: onClearDiscipline) {
                        HStack(spacing: 4) {
                            Image(systemName: "line.3.horizontal.decrease.circle.fill")
                                .font(.system(size: 11))
                            Text("全分野に戻す")
                                .font(.system(size: 11.5, weight: .semibold))
                        }
                        .foregroundStyle(palette.vermilion)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, KataruSpacing.md)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: KataruSpacing.sm) {
                    ForEach(decks) { deck in
                        deckCardItem(for: deck)
                    }
                }
                .padding(.horizontal, KataruSpacing.md)
                .padding(.vertical, 3)
            }

            if let selectedDiscipline,
               let activeSummary = summaries.first(where: { $0.discipline == selectedDiscipline }) {
                activeDisciplineSummaryPanel(summary: activeSummary)
                    .padding(.horizontal, KataruSpacing.md)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private func deckCardItem(for deck: StudyDeck) -> some View {
        let summary = summaries.first(where: { $0.discipline == deck.discipline })
        let deckConcepts = concepts.filter { $0.deckId == deck.id }
        let totalCount = summary?.totalConcepts ?? deckConcepts.count
        let masteredCount = summary?.l3Count ?? deckConcepts.filter { $0.masteryLevel == .l3TransferMastery }.count
        let dueCount = summary?.dueReviewCount ?? 0
        let isSelected = (selectedDiscipline == deck.discipline)
        let accent = palette.color(for: deck.discipline)

        return Button {
            if isSelected {
                onClearDiscipline()
            } else {
                onSelectDeck(deck)
            }
        } label: {
            WashiDeckCoverBannerView(
                deck: deck,
                conceptCount: totalCount,
                masteredCount: masteredCount,
                dueCount: dueCount
            )
            .frame(width: 218)
            .focusHalo(
                isActive: isSelected,
                accentColor: accent,
                cornerRadius: KataruRadius.card,
                pulse: false
            )
        }
        .buttonStyle(TactilePressButtonStyle())
    }

    private func activeDisciplineSummaryPanel(summary: DisciplineProgressSummary) -> some View {
        let accent = palette.color(for: summary.discipline)
        return VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack(spacing: 8) {
                Image(systemName: summary.discipline.symbolName)
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(accent)

                Text("\(summary.discipline.japaneseTitle) の習熟分布")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(palette.inkPrimary)

                Spacer()

                Button {
                    onOpenTextbookForDiscipline(summary.discipline)
                } label: {
                    Label("PDF教材を開く", systemImage: "doc.text.magnifyingglass")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(palette.onAccentInk)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule(style: .continuous).fill(accent))
                }
                .buttonStyle(TactilePressButtonStyle())
            }

            MasteryDistributionRibbon(
                l0Count: summary.l0Count,
                l1Count: summary.l1Count,
                l2Count: summary.l2Count,
                l3Count: summary.l3Count
            )

            Text(summary.discipline.diagnosticFocusHint)
                .font(.system(size: 12))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(3)
        }
        .sumiCard(elevation: .accented(accent), cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
    }
}

/// 【职责说明】：Bear 风格书斋筛选工具条（集成学科快捷轨、嵌套 `#タグ` 面包屑/快速切换与排序策略选择）。
/// 【设计模式】：组合工具栏组件 (Composite Filter Toolbar)。
/// 【设计原则】：遵循单一职责原则(SRP)与单手触控人体工学规范。
public struct LibraryFilterAndSortToolbar: View {
    @Environment(\.kataruPalette) private var palette
    private let countsByDiscipline: [StudyDiscipline: Int]
    private let selectedDiscipline: StudyDiscipline?
    private let selectedTagPath: String?
    private let topLevelTagNodes: [TagTreeNode]
    @Binding private var smartScope: LibrarySmartScope
    @Binding private var sortMode: LibrarySortMode
    private let showTagDrawerButton: Bool
    private let onSelectDiscipline: (StudyDiscipline?) -> Void
    private let onSelectTagPath: (String?) -> Void
    private let onOpenTagDrawer: () -> Void

    /// 初始化书斋多维筛选与排序工具条。
    ///
    /// 【业务意图】：将学科筛选、嵌套 `#タグ` 筛选、智能范围与排序策略收敛在紧凑有序的纸墨控制带中。
    /// 【边界条件】：在 iPad 已展示左侧标签树栏时可隐藏重复的 `#タグ階層` 按钮。
    /// 【副作用说明】：修改 `smartScope` 与 `sortMode` 双向绑定值并触发筛选回调。
    public init(
        countsByDiscipline: [StudyDiscipline: Int],
        selectedDiscipline: StudyDiscipline?,
        selectedTagPath: String?,
        topLevelTagNodes: [TagTreeNode],
        smartScope: Binding<LibrarySmartScope>,
        sortMode: Binding<LibrarySortMode>,
        showTagDrawerButton: Bool,
        onSelectDiscipline: @escaping (StudyDiscipline?) -> Void,
        onSelectTagPath: @escaping (String?) -> Void,
        onOpenTagDrawer: @escaping () -> Void
    ) {
        self.countsByDiscipline = countsByDiscipline
        self.selectedDiscipline = selectedDiscipline
        self.selectedTagPath = selectedTagPath
        self.topLevelTagNodes = topLevelTagNodes
        self._smartScope = smartScope
        self._sortMode = sortMode
        self.showTagDrawerButton = showTagDrawerButton
        self.onSelectDiscipline = onSelectDiscipline
        self.onSelectTagPath = onSelectTagPath
        self.onOpenTagDrawer = onOpenTagDrawer
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            if let activeTag = selectedTagPath, !activeTag.isEmpty {
                TagBreadcrumbStrip(activeTagPath: activeTag, onSelectTagPath: onSelectTagPath)
                    .padding(.horizontal, KataruSpacing.md)
            }

            // 1行統合フィルター＆並替コントロール（過剰なピル段積みとクリップを解消）
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    if showTagDrawerButton {
                        tagTreeLauncherPill
                    }

                    Menu {
                        Button {
                            onSelectDiscipline(nil)
                        } label: {
                            Label("全分野を表示", systemImage: selectedDiscipline == nil ? "checkmark" : "square.grid.2x2")
                        }
                        ForEach(StudyDiscipline.allCases) { discipline in
                            Button {
                                onSelectDiscipline(discipline)
                            } label: {
                                Label(
                                    "\(discipline.shortJapaneseTitle) (\(countsByDiscipline[discipline, default: 0]))",
                                    systemImage: selectedDiscipline == discipline ? "checkmark" : discipline.symbolName
                                )
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: selectedDiscipline?.symbolName ?? "square.grid.2x2")
                                .font(.system(size: 11, weight: .semibold))
                            Text(selectedDiscipline?.shortJapaneseTitle ?? "全分野")
                                .font(.system(size: 11.5, weight: .bold))
                            Image(systemName: "chevron.down")
                                .font(.system(size: 9, weight: .bold))
                        }
                        .foregroundStyle(selectedDiscipline == nil ? palette.inkPrimary : palette.onAccentInk)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            Capsule(style: .continuous)
                                .fill(selectedDiscipline.map { palette.color(for: $0) } ?? palette.sunken)
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(palette.hairline, lineWidth: selectedDiscipline == nil ? 0.9 : 0)
                                )
                        )
                    }

                    ForEach(LibrarySmartScope.allCases) { scope in
                        let isSelected = (smartScope == scope)
                        Button {
                            withAnimation(KataruMotion.snappySpring) {
                                smartScope = scope
                            }
                        } label: {
                            Text(scope.japaneseTitle)
                                .font(.system(size: 11.5, weight: isSelected ? .bold : .medium))
                                .foregroundStyle(isSelected ? palette.vermilion : palette.inkSecondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(isSelected ? palette.vermilionSoft : palette.sunken)
                                        .overlay(
                                            Capsule(style: .continuous)
                                                .strokeBorder(isSelected ? palette.vermilion.opacity(0.45) : palette.hairline, lineWidth: 0.9)
                                        )
                                )
                        }
                        .buttonStyle(TactilePressButtonStyle())
                    }

                    Menu {
                        ForEach(LibrarySortMode.allCases) { mode in
                            Button {
                                withAnimation(KataruMotion.snappySpring) {
                                    sortMode = mode
                                }
                            } label: {
                                Label(mode.japaneseTitle, systemImage: sortMode == mode ? "checkmark" : mode.symbolName)
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.up.arrow.down")
                                .font(.system(size: 11, weight: .semibold))
                            Text(sortMode.japaneseTitle)
                                .font(.system(size: 11.5, weight: .semibold))
                        }
                        .foregroundStyle(palette.inkPrimary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            Capsule(style: .continuous)
                                .fill(palette.surface)
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(palette.hairline, lineWidth: 1.0)
                                )
                        )
                    }
                }
                .padding(.horizontal, KataruSpacing.md)
                .padding(.trailing, KataruSpacing.md)
            }
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .black, location: 0.0),
                        .init(color: .black, location: 0.87),
                        .init(color: .clear, location: 0.99)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
        }
    }

    private var tagTreeLauncherPill: some View {
        Button(action: onOpenTagDrawer) {
            HStack(spacing: 4) {
                Image(systemName: "tag.fill")
                    .font(.system(size: 11))
                Text("階層タグ")
                    .font(.system(size: 11.5, weight: .bold))
            }
            .foregroundStyle(palette.inkPrimary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule(style: .continuous)
                    .fill(palette.surfaceElevated)
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(palette.hairline, lineWidth: 1.0)
                    )
            )
        }
        .buttonStyle(TactilePressButtonStyle())
    }
}
