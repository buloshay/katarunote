import SwiftUI

/// 【职责说明】：KataruNote 书斋主工作台入口视图（Bear 克制纸墨排版 × MarginNote 盲点优先概念档案库）。
/// 【设计模式】：外观组合视图 (Facade Screen View) + 响应式双栏布局协调。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)与严格反默认系统灰白 `List` 红线。
public struct LibraryHomeView: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let workspace: KataruWorkspaceViewModel
    private let router: AppRouter
    private let themeManager: ThemeManager

    @State private var searchInput: String = ""
    @State private var smartScope: LibrarySmartScope = .all
    @State private var sortMode: LibrarySortMode = .blindSpotPriority
    @State private var isSidebarVisibleOnPad: Bool = false
    @State private var showDeckOverviewDrawer: Bool = false
    @State private var isCreateConceptPresented: Bool = false
    @State private var isTagDrawerPresented: Bool = false
    @State private var isSourceReaderPresented: Bool = false
    @State private var inspectedConceptId: UUID?
    @FocusState private var isSearchBarFocused: Bool

    private let prioritizer = LibraryBlindSpotPrioritizer()

    /// 初始化书斋首页工作台视图。
    ///
    /// 【业务意图】：接收共享工作区门面、全局路由器与响应式主题管理器，呈现高信息密度与呼吸感兼具的书斋首屏。
    /// 【边界条件】：兼容 iPhone 紧凑单栏与 iPad Regular 宽屏侧栏模式；首次出现自动同步搜索框历史输入。
    /// 【副作用说明】：纯视图构造；交互通过 `workspace`、`router` 与局部展示状态响应。
    public init(
        workspace: KataruWorkspaceViewModel,
        router: AppRouter,
        themeManager: ThemeManager
    ) {
        self.workspace = workspace
        self.router = router
        self.themeManager = themeManager
    }

    private var isCompactWidth: Bool {
        horizontalSizeClass == .compact
    }

    private var trimmedSearch: String {
        searchInput.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var prioritizedItems: [(concept: ConceptUnit, assessment: ConceptBlindSpotAssessment)] {
        prioritizer.prioritize(
            concepts: workspace.concepts,
            reviewCards: workspace.reviewCards,
            disciplineFilter: workspace.selectedDisciplineFilter,
            tagPathFilter: workspace.selectedTagPath,
            smartScope: smartScope,
            sortMode: sortMode
        )
    }

    private var countsByDiscipline: [StudyDiscipline: Int] {
        var counts: [StudyDiscipline: Int] = [:]
        for discipline in StudyDiscipline.allCases {
            counts[discipline] = 0
        }
        for concept in workspace.concepts {
            counts[concept.discipline, default: 0] += 1
        }
        return counts
    }

    private var totalBlindSpotCount: Int {
        let cardLookup = Dictionary(uniqueKeysWithValues: workspace.reviewCards.map { ($0.conceptId, $0) })
        return workspace.concepts.filter { concept in
            prioritizer.assess(concept: concept, card: cardLookup[concept.id]).needsReinforcement
        }.count
    }

    private var activeScopeChipLabel: String? {
        if let tag = workspace.selectedTagPath, !tag.isEmpty {
            return tag
        }
        if let disc = workspace.selectedDisciplineFilter {
            return disc.shortJapaneseTitle
        }
        if smartScope != .all {
            return smartScope.japaneseTitle
        }
        return nil
    }

    private var searchPresentationItems: [LibrarySearchPresentationItem] {
        guard !trimmedSearch.isEmpty else { return [] }
        let conceptLookup = Dictionary(uniqueKeysWithValues: workspace.concepts.map { ($0.id, $0) })
        let cardLookup = Dictionary(uniqueKeysWithValues: workspace.reviewCards.map { ($0.conceptId, $0) })

        return workspace.searchResults.compactMap { match in
            guard let concept = conceptLookup[match.conceptId] else { return nil }
            if let disciplineFilter = workspace.selectedDisciplineFilter, concept.discipline != disciplineFilter {
                return nil
            }
            if let tagFilter = workspace.selectedTagPath, !tagFilter.isEmpty {
                let hasTag = concept.tags.contains { $0 == tagFilter || $0.hasPrefix(tagFilter + "/") }
                if !hasTag { return nil }
            }
            let assessment = prioritizer.assess(concept: concept, card: cardLookup[concept.id])
            return LibrarySearchPresentationItem(
                concept: concept,
                match: match,
                assessment: assessment
            )
        }
    }

    private var didYouMeanTitles: [String] {
        guard !trimmedSearch.isEmpty, searchPresentationItems.isEmpty else { return [] }
        let suggestions = (try? workspace.container.concreteRepository.suggestClosestConceptTitles(for: trimmedSearch, limit: 3)) ?? []
        return suggestions.map(\.title)
    }

    public var body: some View {
        ZStack {
            Color.clear
                .washiCanvasBackground(showPaperGrain: true, grainSeed: 108, grainIntensity: 0.85)

            VStack(spacing: 0) {
                topHeaderBar

                if !isCompactWidth && isSidebarVisibleOnPad {
                    HStack(spacing: 0) {
                        bearStyleSidebarPane
                            .frame(width: 268)

                        Rectangle()
                            .fill(palette.hairline)
                            .frame(width: 1)

                        mainScrollWorkspace
                    }
                } else {
                    mainScrollWorkspace
                }
            }
        }
        .onAppear {
            if searchInput != workspace.searchQuery {
                searchInput = workspace.searchQuery
            }
        }
        .onChange(of: searchInput) { _, newValue in
            workspace.performSearch(newValue)
            router.searchQuery = newValue
        }
        .sheet(isPresented: $isCreateConceptPresented) {
            CreateConceptSheetView(
                workspace: workspace,
                themeManager: themeManager,
                initialDiscipline: workspace.selectedDisciplineFilter
            ) {
                if let activeId = workspace.activeConcept?.id {
                    router.navigate(to: .studio, conceptId: activeId)
                }
            }
        }
        .sheet(isPresented: $isTagDrawerPresented) {
            TagHierarchyDrawerSheet(
                nodes: workspace.tagTreeNodes,
                totalConceptCount: workspace.concepts.count,
                selectedTagPath: workspace.selectedTagPath
            ) { path in
                withAnimation(KataruMotion.snappySpring) {
                    workspace.selectedTagPath = path
                }
                workspace.container.haptics.triggerSoftSelection()
            }
        }
        .sheet(isPresented: $isSourceReaderPresented) {
            SourceReaderSheetHost(workspace: workspace)
        }
        .sheet(item: Binding(
            get: { inspectedConceptId.map(IdentifiableUUID.init(id:)) },
            set: { inspectedConceptId = $0?.id }
        )) { wrapper in
            LibraryConceptInspectorSheet(
                workspace: workspace,
                conceptId: wrapper.id,
                showRuby: themeManager.showRubyAnnotations,
                onNavigateStudio: {
                    router.navigate(to: .studio, conceptId: wrapper.id)
                },
                onNavigateGraph: {
                    router.navigate(to: .graph, conceptId: wrapper.id)
                },
                onOpenReader: {
                    if let target = workspace.concepts.first(where: { $0.id == wrapper.id }) {
                        workspace.selectConcept(target)
                    }
                    isSourceReaderPresented = true
                },
                onStartBlankOral: {
                    if let target = workspace.concepts.first(where: { $0.id == wrapper.id }) {
                        workspace.selectConcept(target)
                    }
                    router.isBlankRecallPresented = true
                    router.navigate(to: .oral, conceptId: wrapper.id)
                }
            )
        }
    }

    // MARK: - 顶部定制书斋 Header

    private var topHeaderBar: some View {
        VStack(spacing: 0) {
            if isCompactWidth {
                WashiStudyHeaderBar(
                    title: "語るノート",
                    subtitle: headerSubtitleText,
                    dueCount: workspace.dueReviewPairs.count,
                    streakDays: workspace.profile.streakDays,
                    themeFlavor: themeManager.flavor,
                    onTapDueBadge: {
                        workspace.container.haptics.triggerSoftSelection()
                        router.navigate(to: .review)
                    },
                    onTapSearch: nil,
                    onTapSettings: {
                        workspace.container.haptics.triggerSoftSelection()
                        router.navigate(to: .settings)
                    }
                )
            } else {
                padUtilityStrip
            }
        }
    }

    private var headerSubtitleText: String {
        let flavorTitle = (palette.isDark && themeManager.flavor == .wasiSumi)
            ? "墨黒・深夜書斎"
            : themeManager.flavor.japaneseTitle
        if let disc = workspace.selectedDisciplineFilter {
            return "\(disc.japaneseTitle) ／ \(flavorTitle)"
        }
        return "\(flavorTitle) ／ 概念 \(workspace.concepts.count)件"
    }

    private var padUtilityStrip: some View {
        HStack(spacing: KataruSpacing.sm) {
            Label("スマート書棚", systemImage: "books.vertical")
                .font(KataruTypography.editorialTitle(scale: 0.88))
                .foregroundStyle(palette.inkPrimary)

            Text("L3 \(workspace.masteredL3Count)/\(workspace.concepts.count)")
                .font(KataruTypography.monoMetric(size: 11.5))
                .foregroundStyle(palette.evergreenReadable)
                .padding(.horizontal, 8)
                .padding(.vertical, 3.5)
                .background(Capsule(style: .continuous).fill(palette.evergreenSoft))

            Spacer(minLength: 8)

            Button {
                workspace.container.haptics.triggerSoftSelection()
                isSourceReaderPresented = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "book.pages.fill")
                        .font(.system(size: 11.5, weight: .semibold))
                    Text("原典")
                        .font(.system(size: 12, weight: .semibold))
                }
                .foregroundStyle(palette.indigoReadable)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule(style: .continuous).fill(palette.indigoSoft))
            }
            .buttonStyle(TactilePressButtonStyle())

            Button {
                workspace.container.haptics.triggerSoftSelection()
                isCreateConceptPresented = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "plus")
                        .font(.system(size: 11.5, weight: .bold))
                    Text("新しい概念")
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundStyle(palette.onAccentInk)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(Capsule(style: .continuous).fill(palette.vermilion))
            }
            .buttonStyle(TactilePressButtonStyle())
        }
        .padding(.horizontal, KataruSpacing.md)
        .padding(.vertical, 8)
        .background(
            palette.surface
                .overlay(alignment: .bottom) {
                    Rectangle().fill(palette.hairline).frame(height: 0.8)
                }
        )
    }

    // MARK: - iPad Bear 风格深色/和纸左侧边栏

    private var bearStyleSidebarPane: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KataruSpacing.md) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("スマート書棚")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.sidebarInkMuted)
                        .padding(.horizontal, KataruSpacing.sm)

                    ForEach(LibrarySmartScope.allCases) { scope in
                        let isSelected = (smartScope == scope)
                        Button {
                            withAnimation(KataruMotion.snappySpring) {
                                smartScope = scope
                            }
                            workspace.container.haptics.triggerSoftSelection()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: scope.symbolName)
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(isSelected ? palette.vermilion : palette.sidebarInkMuted)
                                    .frame(width: 20)

                                Text(scope.japaneseTitle)
                                    .font(.system(size: 13.5, weight: isSelected ? .bold : .medium))
                                    .foregroundStyle(palette.sidebarInk)

                                Spacer()

                                if scope == .blindSpotsOnly && totalBlindSpotCount > 0 {
                                    Text("\(totalBlindSpotCount)")
                                        .font(KataruTypography.monoMetric(size: 11))
                                        .foregroundStyle(palette.vermilion)
                                } else if scope == .dueToday && !workspace.dueReviewPairs.isEmpty {
                                    Text("\(workspace.dueReviewPairs.count)")
                                        .font(KataruTypography.monoMetric(size: 11))
                                        .foregroundStyle(palette.ochre)
                                }
                            }
                            .padding(.horizontal, KataruSpacing.sm)
                            .padding(.vertical, 7)
                            .background(
                                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                    .fill(isSelected ? palette.sidebarInk.opacity(0.14) : Color.clear)
                            )
                        }
                        .buttonStyle(TactilePressButtonStyle())
                    }
                }

                Rectangle()
                    .fill(palette.sidebarInkMuted.opacity(0.22))
                    .frame(height: 1)
                    .padding(.horizontal, KataruSpacing.xs)

                TagHierarchyTreeView(
                    nodes: workspace.tagTreeNodes,
                    totalConceptCount: workspace.concepts.count,
                    selectedTagPath: workspace.selectedTagPath,
                    useSidebarSurface: true
                ) { tagPath in
                    withAnimation(KataruMotion.snappySpring) {
                        workspace.selectedTagPath = tagPath
                    }
                    workspace.container.haptics.triggerSoftSelection()
                }

                Rectangle()
                    .fill(palette.sidebarInkMuted.opacity(0.22))
                    .frame(height: 1)
                    .padding(.horizontal, KataruSpacing.xs)

                VStack(alignment: .leading, spacing: 6) {
                    Text("内蔵原典テキスト")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.sidebarInkMuted)
                        .padding(.horizontal, KataruSpacing.sm)

                    Button {
                        workspace.container.haptics.triggerSoftSelection()
                        isSourceReaderPresented = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "book.pages.fill")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(palette.indigo)
                            Text("6分野PDFリーダーを開く")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(palette.sidebarInk)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(palette.sidebarInkMuted)
                        }
                        .padding(.horizontal, KataruSpacing.sm)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .fill(palette.sidebarInk.opacity(0.08))
                        )
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }
            }
            .padding(KataruSpacing.sm)
        }
        .background(palette.sidebarSurface)
    }

    // MARK: - 主和纸内容区

    private var mainScrollWorkspace: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KataruSpacing.md) {
                SunkenSearchField(
                    query: $searchInput,
                    placeholder: "概念・ひらがな読み・原典抜粋・#タグを検索…",
                    resultCount: trimmedSearch.isEmpty ? nil : searchPresentationItems.count,
                    activeScopeLabel: activeScopeChipLabel,
                    onClearScope: {
                        withAnimation(KataruMotion.snappySpring) {
                            workspace.selectedTagPath = nil
                            workspace.selectedDisciplineFilter = nil
                            smartScope = .all
                        }
                    }
                )
                .focused($isSearchBarFocused)
                .padding(.horizontal, KataruSpacing.md)

                if !trimmedSearch.isEmpty {
                    LibrarySearchResultsSection(
                        query: trimmedSearch,
                        items: searchPresentationItems,
                        didYouMeanSuggestions: didYouMeanTitles,
                        showRuby: themeManager.showRubyAnnotations,
                        onSelectSuggestion: { suggestion in
                            searchInput = suggestion
                        },
                        onSelectItem: { concept in
                            workspace.selectConcept(concept)
                            workspace.container.haptics.triggerNodeSnap()
                            inspectedConceptId = concept.id
                        },
                        onOpenStudio: { concept in
                            workspace.selectConcept(concept)
                            workspace.container.haptics.triggerNodeSnap()
                            router.navigate(to: .studio, conceptId: concept.id)
                        },
                        onOpenReader: { concept in
                            workspace.selectConcept(concept)
                            workspace.container.haptics.triggerSoftSelection()
                            isSourceReaderPresented = true
                        }
                    )
                    .padding(.horizontal, KataruSpacing.md)
                } else {
                    if isCompactWidth {
                        HStack(spacing: 8) {
                            Label("スマート書棚", systemImage: "books.vertical")
                                .font(KataruTypography.sectionLabel())
                                .foregroundStyle(palette.inkSecondary)

                            Text("L3 \(workspace.masteredL3Count)/\(workspace.concepts.count)")
                                .font(KataruTypography.monoMetric(size: 11))
                                .foregroundStyle(palette.evergreenReadable)

                            Spacer(minLength: 4)

                            Button {
                                workspace.container.haptics.triggerSoftSelection()
                                isSourceReaderPresented = true
                            } label: {
                                HStack(spacing: 3) {
                                    Image(systemName: "book.pages.fill")
                                        .font(.system(size: 10.5, weight: .semibold))
                                    Text("原典")
                                        .font(.system(size: 11.5, weight: .bold))
                                }
                                .foregroundStyle(palette.indigoReadable)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(Capsule(style: .continuous).fill(palette.indigoSoft))
                            }
                            .buttonStyle(TactilePressButtonStyle())

                            Button {
                                workspace.container.haptics.triggerSoftSelection()
                                isCreateConceptPresented = true
                            } label: {
                                HStack(spacing: 3) {
                                    Image(systemName: "plus")
                                        .font(.system(size: 10.5, weight: .bold))
                                    Text("新規")
                                        .font(.system(size: 11.5, weight: .bold))
                                }
                                .foregroundStyle(palette.onAccentInk)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(Capsule(style: .continuous).fill(palette.vermilion))
                            }
                            .buttonStyle(TactilePressButtonStyle())
                        }
                        .padding(.horizontal, KataruSpacing.md)
                    }

                    if showDeckOverviewDrawer {
                        LibraryEditorialHeroBanner(
                            totalConceptCount: workspace.concepts.count,
                            masteredL3Count: workspace.masteredL3Count,
                            blindSpotCount: totalBlindSpotCount,
                            dueCount: workspace.dueReviewPairs.count,
                            streakDays: workspace.profile.streakDays,
                            activeDeckTitle: workspace.activeDeck?.title,
                            onCreateConcept: {
                                workspace.container.haptics.triggerSoftSelection()
                                isCreateConceptPresented = true
                            },
                            onOpenTextbookShelf: {
                                workspace.container.haptics.triggerSoftSelection()
                                isSourceReaderPresented = true
                            },
                            onStartDueReview: {
                                workspace.container.haptics.triggerSoftSelection()
                                router.navigate(to: .review)
                            }
                        )
                        .padding(.horizontal, KataruSpacing.md)

                        LibraryDeckGallerySection(
                            decks: workspace.decks,
                            concepts: workspace.concepts,
                            summaries: workspace.disciplineSummaries,
                            selectedDiscipline: workspace.selectedDisciplineFilter,
                            onSelectDeck: { deck in
                                withAnimation(KataruMotion.snappySpring) {
                                    workspace.selectDeck(deck)
                                }
                                workspace.container.haptics.triggerSoftSelection()
                            },
                            onClearDiscipline: {
                                withAnimation(KataruMotion.snappySpring) {
                                    workspace.selectedDisciplineFilter = nil
                                }
                                workspace.container.haptics.triggerSoftSelection()
                            },
                            onOpenTextbookForDiscipline: { discipline in
                                if let matchingConcept = workspace.concepts.first(where: { $0.discipline == discipline }) {
                                    workspace.selectConcept(matchingConcept)
                                } else {
                                    workspace.selectedDisciplineFilter = discipline
                                }
                                workspace.container.haptics.triggerSoftSelection()
                                isSourceReaderPresented = true
                            }
                        )
                    }

                    if isCompactWidth || !isSidebarVisibleOnPad {
                        LibraryFilterAndSortToolbar(
                            countsByDiscipline: countsByDiscipline,
                            selectedDiscipline: workspace.selectedDisciplineFilter,
                            selectedTagPath: workspace.selectedTagPath,
                            topLevelTagNodes: workspace.tagTreeNodes,
                            smartScope: $smartScope,
                            sortMode: $sortMode,
                            showTagDrawerButton: isCompactWidth,
                            onSelectDiscipline: { discipline in
                                withAnimation(KataruMotion.snappySpring) {
                                    workspace.selectedDisciplineFilter = discipline
                                }
                                workspace.container.haptics.triggerSoftSelection()
                            },
                            onSelectTagPath: { path in
                                withAnimation(KataruMotion.snappySpring) {
                                    workspace.selectedTagPath = path
                                }
                                workspace.container.haptics.triggerSoftSelection()
                            },
                            onOpenTagDrawer: {
                                workspace.container.haptics.triggerSoftSelection()
                                isTagDrawerPresented = true
                            }
                        )
                    }

                    conceptCardsSection
                }
            }
            .padding(.top, KataruSpacing.sm)
            .padding(.bottom, isCompactWidth ? 24 : KataruSpacing.xxl)
        }
    }

    @ViewBuilder
    private var conceptCardsSection: some View {
        let items = prioritizedItems

        VStack(alignment: .leading, spacing: KataruSpacing.sm) {

            if items.isEmpty {
                VStack(spacing: KataruSpacing.sm) {
                    SumiEmptyStateIllustration(
                        kind: .emptyLibrary,
                        title: "条件に合う概念カードがありません",
                        subtitle: "絞り込み条件を「すべて」に戻すか、「新しい概念を彫る」から新規追加できます。"
                    )

                    HStack(spacing: KataruSpacing.sm) {
                        Button("条件をリセット") {
                            withAnimation(KataruMotion.snappySpring) {
                                workspace.selectedDisciplineFilter = nil
                                workspace.selectedTagPath = nil
                                smartScope = .all
                            }
                        }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(palette.indigo)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(palette.indigoSoft))
                        .buttonStyle(TactilePressButtonStyle())

                        Button("新しい概念を彫る") {
                            isCreateConceptPresented = true
                        }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(palette.onAccentInk)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(palette.vermilion))
                        .buttonStyle(TactilePressButtonStyle())
                    }
                }
                .frame(maxWidth: .infinity)
                .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
                .padding(.horizontal, KataruSpacing.md)
            } else {
                // 僅在展開領域統計抽屜且非首位重複時顯示焦點橫幅，避開列表重複感
                if showDeckOverviewDrawer,
                   let topPriority = items.first(where: { $0.assessment.needsReinforcement }),
                   topPriority.concept.id != items.first?.concept.id,
                   smartScope == .all || smartScope == .blindSpotsOnly {
                    LibraryBlindSpotFocusBanner(
                        concept: topPriority.concept,
                        assessment: topPriority.assessment,
                        showRuby: themeManager.showRubyAnnotations,
                        onOpenStudio: {
                            workspace.selectConcept(topPriority.concept)
                            workspace.container.haptics.triggerNodeSnap()
                            router.navigate(to: .studio, conceptId: topPriority.concept.id)
                        },
                        onOpenReader: {
                            workspace.selectConcept(topPriority.concept)
                            workspace.container.haptics.triggerSoftSelection()
                            isSourceReaderPresented = true
                        }
                    )
                    .padding(.horizontal, KataruSpacing.md)
                }

                // 自适应卡片网格：iPhone 单列，iPad 双列并排
                let columns: [GridItem] = isCompactWidth
                    ? [GridItem(.flexible())]
                    : [GridItem(.flexible(), spacing: KataruSpacing.md), GridItem(.flexible(), spacing: KataruSpacing.md)]

                LazyVGrid(columns: columns, spacing: KataruSpacing.md) {
                    ForEach(items, id: \.concept.id) { item in
                        LibraryConceptCardView(
                            concept: item.concept,
                            assessment: item.assessment,
                            isActive: workspace.activeConcept?.id == item.concept.id,
                            showRuby: themeManager.showRubyAnnotations,
                            onSelectCard: {
                                workspace.selectConcept(item.concept)
                                workspace.container.haptics.triggerSoftSelection()
                                inspectedConceptId = item.concept.id
                            },
                            onTogglePin: {
                                togglePinState(for: item.concept)
                            },
                            onSelectTag: { tag in
                                withAnimation(KataruMotion.snappySpring) {
                                    workspace.selectedTagPath = (workspace.selectedTagPath == tag) ? nil : tag
                                }
                                workspace.container.haptics.triggerSoftSelection()
                            },
                            onOpenStudio: {
                                workspace.selectConcept(item.concept)
                                workspace.container.haptics.triggerNodeSnap()
                                router.navigate(to: .studio, conceptId: item.concept.id)
                            },
                            onOpenGraph: {
                                workspace.selectConcept(item.concept)
                                workspace.container.haptics.triggerNodeSnap()
                                router.navigate(to: .graph, conceptId: item.concept.id)
                            },
                            onOpenSourceReader: {
                                workspace.selectConcept(item.concept)
                                workspace.container.haptics.triggerSoftSelection()
                                isSourceReaderPresented = true
                            }
                        )
                    }
                }
                .padding(.horizontal, KataruSpacing.md)
            }
        }
    }

    private func togglePinState(for concept: ConceptUnit) {
        var updated = concept
        updated.isPinned.toggle()
        updated.updatedAt = Date()
        do {
            try workspace.container.repository.saveConcept(updated)
            if let idx = workspace.concepts.firstIndex(where: { $0.id == updated.id }) {
                workspace.concepts[idx] = updated
            }
            workspace.container.haptics.triggerSoftSelection()
            workspace.showToast(updated.isPinned ? "「\(updated.title)」をピン留めしました" : "ピン留めを解除しました")
        } catch {
            workspace.showToast(error.localizedDescription)
        }
    }
}

/// 【职责说明】：在书斋弹窗中宿主呈现 `SourceReaderWorkspaceView` 并提供顶部和纸关闭栏。
/// 【设计模式】：弹窗包装器视图 (Modal Host Wrapper)。
/// 【设计原则】：遵循单一职责原则(SRP)。
private struct SourceReaderSheetHost: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    private let workspace: KataruWorkspaceViewModel

    init(workspace: KataruWorkspaceViewModel) {
        self.workspace = workspace
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            SourceReaderWorkspaceView(workspace: workspace)

            Button {
                workspace.container.haptics.triggerSoftSelection()
                dismiss()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold))
                    Text("書斎へ戻る")
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundStyle(palette.inkPrimary)
                .padding(.horizontal, 11)
                .padding(.vertical, 6.5)
                .background(
                    Capsule(style: .continuous)
                        .fill(palette.surfaceElevated)
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(palette.hairline, lineWidth: 1)
                        )
                )
            }
            .buttonStyle(TactilePressButtonStyle())
            .padding(.top, 10)
            .padding(.trailing, KataruSpacing.md)
        }
    }
}

/// 【职责说明】：将 `UUID` 包装为 `Identifiable` 以驱动 SwiftUI `.sheet(item:)` 安全展示。
/// 【设计模式】：值适配器 (Identifiable Adapter)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约。
private struct IdentifiableUUID: Identifiable, Sendable, Hashable {
    let id: UUID
}
