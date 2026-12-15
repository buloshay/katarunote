import PDFKit
import SwiftUI
import UniformTypeIdentifiers

/// 【职责说明】：原典文献＆PDF 教材阅读器主工作台视图（内置 6 大学科可翻页检索日语教材 + 本文抜粋/PDF原典双视图 + 一键保存 `SourceExcerpt`）。
/// 【设计模式】：外观工作台视图 (Reader Workspace Facade)。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)及双模式纸墨高对比可读性原则。
public struct SourceReaderWorkspaceView: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let workspace: KataruWorkspaceViewModel
    @State private var coordinator = SourceReaderCoordinator()
    @State private var isPDFFileImporterPresented: Bool = false
    @State private var isExcerptsSheetPresented: Bool = false
    @State private var isSidebarOpenOnPad: Bool = true

    /// 初始化原典与 PDF 文献阅读工作台。
    ///
    /// 【业务意图】：接收共享工作区状态容器，为当前或任意学科的概念学习提供离线原典精读与划词抜粋能力。
    /// 【边界条件】：冷启动或未选中概念时自动回退显示首个概念与 `.appliedIT` 教材。
    /// 【副作用说明】：视图首次出现时通过 `PDFStudyDocumentEngine` 按需生成并索引当前学科 PDF。
    public init(workspace: KataruWorkspaceViewModel) {
        self.workspace = workspace
    }

    private var isCompactWidth: Bool {
        horizontalSizeClass == .compact
    }

    private var activeConcept: ConceptUnit? {
        workspace.activeConcept
    }

    public var body: some View {
        ZStack {
            Color.clear
                .washiCanvasBackground(showPaperGrain: true, grainSeed: 216, grainIntensity: 0.78)

            VStack(spacing: 0) {
                readerTopChrome

                if !isCompactWidth {
                    padMultiPaneBody
                } else {
                    compactSinglePaneBody
                }
            }
        }
        .onAppear {
            coordinator.ensureLoaded(
                engine: workspace.container.pdfDocumentEngine,
                preferredDiscipline: workspace.activeConcept?.discipline ?? workspace.selectedDisciplineFilter
            )
        }
        .onChange(of: workspace.activeConceptId) { _, _ in
            if let disc = workspace.activeConcept?.discipline, !coordinator.isUsingImportedDocument {
                coordinator.selectDiscipline(disc, engine: workspace.container.pdfDocumentEngine)
            }
        }
        .fileImporter(
            isPresented: $isPDFFileImporterPresented,
            allowedContentTypes: [.pdf],
            allowsMultipleSelection: false
        ) { result in
            handleImportedPDFResult(result)
        }
        .sheet(isPresented: $coordinator.isComposerExpanded) {
            SourceExcerptComposerSheet(coordinator: coordinator, workspace: workspace)
        }
        .sheet(isPresented: $isExcerptsSheetPresented) {
            excerptsModalSheet
        }
    }

    // MARK: - 顶部控制带（书架切换、模式切换、关键词检索与章节定位）

    private var readerTopChrome: some View {
        VStack(spacing: KataruSpacing.xs) {
            // 第一行：标题 + 保存目标概念选择器 + 外部 PDF 导入
            HStack(spacing: KataruSpacing.sm) {
                HankoSealCanvasView(character: "典", tintColor: palette.indigo, seed: 72, isFilledSeal: true, size: 28)

                VStack(alignment: .leading, spacing: 1) {
                    Text("原典＆PDF教材リーダー")
                        .font(KataruTypography.cardHeadline(scale: 0.96))
                        .foregroundStyle(palette.inkPrimary)
                        .lineLimit(1)

                    Text(coordinator.activeDocumentTitle)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(palette.inkSecondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                targetConceptSelectorMenu

                Button {
                    workspace.container.haptics.triggerSoftSelection()
                    isPDFFileImporterPresented = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "doc.badge.plus")
                            .font(.system(size: 12, weight: .semibold))
                        if !isCompactWidth {
                            Text("PDF取込")
                                .font(.system(size: 11.5, weight: .bold))
                        }
                    }
                    .foregroundStyle(palette.indigo)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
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
                .accessibilityLabel("外部PDFファイルを取り込む")
            }
            .padding(.horizontal, KataruSpacing.md)
            .padding(.top, KataruSpacing.xs)

            // 第二行：双模式切换 + 検索欄
            VStack(spacing: KataruSpacing.xs) {
                HStack(spacing: KataruSpacing.xs) {
                    if !isCompactWidth {
                        Button {
                            withAnimation(KataruMotion.snappySpring) {
                                isSidebarOpenOnPad.toggle()
                            }
                            workspace.container.haptics.triggerSoftSelection()
                        } label: {
                            Image(systemName: "sidebar.left")
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(isSidebarOpenOnPad ? palette.indigo : palette.inkSecondary)
                                .frame(width: 34, height: 34)
                                .background(
                                    RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                                        .fill(isSidebarOpenOnPad ? palette.indigoSoft : palette.sunken)
                                )
                        }
                        .buttonStyle(TactilePressButtonStyle())
                    }

                    KataruSegmentedControl(
                        options: ReaderDisplayMode.allCases,
                        selection: $coordinator.displayMode,
                        titleProvider: { $0.japaneseTitle },
                        iconProvider: { $0.symbolName },
                        accentTone: .indigo
                    ) { _ in
                        workspace.container.haptics.triggerSoftSelection()
                    }

                    if isCompactWidth {
                        Button {
                            workspace.container.haptics.triggerSoftSelection()
                            isExcerptsSheetPresented = true
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "bookmark.fill")
                                    .font(.system(size: 11.5))
                                Text("\(activeConcept?.excerpts.count ?? 0)")
                                    .font(KataruTypography.monoMetric(size: 12))
                            }
                            .foregroundStyle(palette.evergreen)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                    .fill(palette.evergreenSoft)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                            .strokeBorder(palette.evergreen.opacity(0.35), lineWidth: 0.9)
                                    )
                            )
                        }
                        .buttonStyle(TactilePressButtonStyle())
                        .accessibilityLabel("保存済みの原典抜粋を見る")
                    }
                }
                .padding(.horizontal, KataruSpacing.md)

                SunkenSearchField(
                    query: Binding(
                        get: { coordinator.searchQuery },
                        set: { newValue in
                            coordinator.performSearch(newValue, engine: workspace.container.pdfDocumentEngine)
                        }
                    ),
                    placeholder: "原典内のキーワード・条文番号・用語を検索…",
                    resultCount: coordinator.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : coordinator.searchHits.count,
                    activeScopeLabel: coordinator.selectedChapterFilter,
                    onClearScope: {
                        coordinator.selectedChapterFilter = nil
                        coordinator.performSearch(coordinator.searchQuery, engine: workspace.container.pdfDocumentEngine)
                    }
                )
                .padding(.horizontal, KataruSpacing.md)
            }

            // 第三行：6 大学科内置原典教材快速切换轨
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(StudyDiscipline.allCases) { discipline in
                        let isSelected = (!coordinator.isUsingImportedDocument && coordinator.selectedDiscipline == discipline)
                        let tone = palette.color(for: discipline)
                        Button {
                            withAnimation(KataruMotion.snappySpring) {
                                coordinator.selectDiscipline(discipline, engine: workspace.container.pdfDocumentEngine)
                            }
                            workspace.container.haptics.triggerSoftSelection()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: discipline.symbolName)
                                    .font(.system(size: 11, weight: .semibold))
                                Text(discipline.shortJapaneseTitle)
                                    .font(.system(size: 11.5, weight: isSelected ? .bold : .medium))
                            }
                            .foregroundStyle(isSelected ? palette.onAccentInk : tone)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5.5)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(isSelected ? tone : tone.opacity(palette.isDark ? 0.16 : 0.09))
                                    .overlay(
                                        Capsule(style: .continuous)
                                            .strokeBorder(tone.opacity(0.32), lineWidth: 0.8)
                                    )
                            )
                        }
                        .buttonStyle(TactilePressButtonStyle())
                    }
                }
                .padding(.horizontal, KataruSpacing.md)
            }

            // 第四行：章节定位锚点胶囊条
            if let chapters = coordinator.activeIndexedDocument?.chapters, !chapters.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(chapters) { chapter in
                            let isFiltered = (coordinator.selectedChapterFilter == chapter.chapterLabel)
                            Button {
                                coordinator.toggleChapterAnchor(chapter, engine: workspace.container.pdfDocumentEngine)
                                workspace.container.haptics.triggerSoftSelection()
                            } label: {
                                HStack(spacing: 4) {
                                    Text(chapter.chapterLabel)
                                        .font(.system(size: 11, weight: .bold))
                                    Text("p.\(chapter.startPage)")
                                        .font(KataruTypography.monoMetric(size: 10))
                                        .opacity(0.8)
                                }
                                .foregroundStyle(isFiltered ? palette.vermilion : palette.inkSecondary)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(isFiltered ? palette.vermilionSoft : palette.sunken)
                                        .overlay(
                                            Capsule(style: .continuous)
                                                .strokeBorder(isFiltered ? palette.vermilion.opacity(0.45) : palette.hairline, lineWidth: 0.8)
                                        )
                                )
                            }
                            .buttonStyle(TactilePressButtonStyle())
                        }
                    }
                    .padding(.horizontal, KataruSpacing.md)
                }
            }
        }
        .padding(.bottom, KataruSpacing.xs)
        .background(
            palette.surfaceElevated
                .overlay(alignment: .bottom) {
                    Rectangle().fill(palette.hairline).frame(height: 0.9)
                }
        )
    }

    private var targetConceptSelectorMenu: some View {
        Menu {
            ForEach(workspace.concepts) { item in
                Button {
                    workspace.selectConcept(item)
                    workspace.container.haptics.triggerSoftSelection()
                } label: {
                    Label(
                        "\(item.title)（\(item.discipline.shortJapaneseTitle)）",
                        systemImage: activeConcept?.id == item.id ? "checkmark.circle.fill" : "circle"
                    )
                }
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "arrow.triangle.turn.up.right.circle.fill")
                    .font(.system(size: 11.5))
                Text(activeConcept?.title ?? "保存先を選択")
                    .font(.system(size: 11.5, weight: .semibold))
                    .lineLimit(1)
                    .frame(maxWidth: isCompactWidth ? 105 : 170, alignment: .leading)
                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .bold))
            }
            .foregroundStyle(palette.inkPrimary)
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(
                Capsule(style: .continuous)
                    .fill(palette.sunken)
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(palette.hairline, lineWidth: 0.9)
                    )
            )
        }
    }

    // MARK: - iPad 多栏工作台 vs iPhone 紧凑模式

    private var padMultiPaneBody: some View {
        HStack(spacing: 0) {
            if isSidebarOpenOnPad {
                ScrollView {
                    VStack(alignment: .leading, spacing: KataruSpacing.md) {
                        if !coordinator.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            SourceReaderSearchHitsPanel(
                                query: coordinator.searchQuery,
                                hits: coordinator.searchHits,
                                onJumpToHit: { hit in
                                    coordinator.displayMode = .pdfOriginal
                                    coordinator.jumpToSearchHit(hit)
                                },
                                onQuickSaveHit: { hit in
                                    coordinator.quickSaveSearchHit(hit, to: workspace)
                                }
                            )
                        }

                        if let indexed = coordinator.activeIndexedDocument {
                            chapterDirectorySection(indexed: indexed)
                        }
                    }
                    .padding(KataruSpacing.sm)
                }
                .frame(width: 270)
                .background(palette.surface)

                Rectangle()
                    .fill(palette.hairline)
                    .frame(width: 1)
            }

            activeReadingPane
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            Rectangle()
                .fill(palette.hairline)
                .frame(width: 1)

            ScrollView {
                ConceptSavedExcerptsTrayView(
                    concept: activeConcept,
                    showRuby: workspace.profile.showRubyAnnotations
                ) { excerpt in
                    coordinator.displayMode = .pdfOriginal
                    coordinator.requestScrollToPage(excerpt.pageNumber)
                }
                .padding(KataruSpacing.sm)
            }
            .frame(width: 295)
            .background(palette.surface)
        }
    }

    private var compactSinglePaneBody: some View {
        VStack(spacing: 0) {
            if !coordinator.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: KataruSpacing.xs) {
                        ForEach(coordinator.searchHits.prefix(10)) { hit in
                            Button {
                                coordinator.jumpToSearchHit(hit)
                            } label: {
                                HStack(spacing: 6) {
                                    Text("P.\(hit.pageNumber)")
                                        .font(KataruTypography.monoMetric(size: 11))
                                        .foregroundStyle(palette.vermilion)
                                    Text(hit.matchedSnippet)
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(palette.inkPrimary)
                                        .lineLimit(1)
                                        .frame(maxWidth: 180, alignment: .leading)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                        .fill(palette.surfaceElevated)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                                .strokeBorder(palette.vermilion.opacity(0.35), lineWidth: 0.9)
                                        )
                                )
                            }
                            .buttonStyle(TactilePressButtonStyle())
                        }
                    }
                    .padding(.horizontal, KataruSpacing.md)
                    .padding(.vertical, KataruSpacing.xs)
                }
                .background(palette.sunken.opacity(0.65))
            }

            activeReadingPane
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder
    private var activeReadingPane: some View {
        switch coordinator.displayMode {
        case .proseExcerpt:
            TextbookProseReaderPane(
                blueprint: coordinator.activeBlueprint,
                indexedDocument: coordinator.activeIndexedDocument,
                chapterFilter: coordinator.selectedChapterFilter,
                searchQuery: coordinator.searchQuery,
                fontSize: workspace.profile.bodyFontSize,
                lineSpacingMultiplier: workspace.profile.lineSpacingMultiplier
            ) { sentence, chapterLabel, relation in
                workspace.container.haptics.triggerSoftSelection()
                coordinator.prepareExcerptFromProse(
                    text: sentence,
                    chapterLabel: chapterLabel,
                    defaultCategory: relation
                )
            }

        case .pdfOriginal:
            ZStack(alignment: .bottom) {
                PDFKitDocumentCanvasRepresentable(
                    pdfDocument: coordinator.activePDFDocument,
                    highlightedSelections: coordinator.highlightedPDFSelections,
                    scrollTriggerPage: coordinator.scrollTriggerPage,
                    scrollTriggerToken: coordinator.scrollTriggerToken,
                    zoomActionDelta: coordinator.zoomActionDelta,
                    zoomActionToken: coordinator.zoomActionToken,
                    onPageChanged: { newPage in
                        coordinator.currentPageNumber = newPage
                    },
                    onSelectionChanged: { selection in
                        coordinator.handlePDFSelectionChanged(
                            selection,
                            engine: workspace.container.pdfDocumentEngine
                        )
                    }
                )
                .modifier(PDFDarkReadingFilterModifier(isEnabled: palette.isDark && coordinator.isDarkPaperFilterEnabled))

                pdfBottomFloatingControls
            }
        }
    }

    private var pdfBottomFloatingControls: some View {
        VStack(spacing: KataruSpacing.xs) {
            // 若用户在 PDF 内划词选中了句子，优先弹出即时摘录保存胶囊条
            if !coordinator.activeSelectionSnippet.isEmpty {
                HStack(spacing: KataruSpacing.sm) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("P.\(coordinator.activeSelectionPage) 選択中")
                            .font(KataruTypography.monoMetric(size: 10.5))
                            .foregroundStyle(palette.vermilion)
                        Text(coordinator.activeSelectionSnippet)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(palette.inkPrimary)
                            .lineLimit(1)
                    }

                    Spacer()

                    Button {
                        workspace.container.haptics.triggerNodeSnap()
                        coordinator.prepareExcerptFromPDFSelection(engine: workspace.container.pdfDocumentEngine)
                    } label: {
                        Label("選択を抜粋保存", systemImage: "bookmark.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(palette.onAccentInk)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Capsule(style: .continuous).fill(palette.vermilion))
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }
                .padding(.horizontal, KataruSpacing.sm)
                .padding(.vertical, 8)
                .sumiCard(elevation: .elevated, cornerRadius: KataruRadius.card, padding: nil)
                .padding(.horizontal, KataruSpacing.md)
            }

            // 翻页、缩放、夜读与当前页要点摘录栏
            HStack(spacing: KataruSpacing.xs) {
                Button {
                    coordinator.requestScrollToPage(coordinator.currentPageNumber - 1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(coordinator.currentPageNumber > 1 ? palette.inkPrimary : palette.inkTertiary)
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .disabled(coordinator.currentPageNumber <= 1)

                Text("\(coordinator.currentPageNumber) / \(coordinator.totalPageCount) 頁")
                    .font(KataruTypography.monoMetric(size: 12.5))
                    .foregroundStyle(palette.inkPrimary)

                Button {
                    coordinator.requestScrollToPage(coordinator.currentPageNumber + 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(coordinator.currentPageNumber < coordinator.totalPageCount ? palette.inkPrimary : palette.inkTertiary)
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .disabled(coordinator.currentPageNumber >= coordinator.totalPageCount)

                Divider()
                    .frame(height: 16)

                Button {
                    coordinator.triggerZoom(delta: -1)
                } label: {
                    Image(systemName: "minus.magnifyingglass")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.inkSecondary)
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.plain)

                Button {
                    coordinator.triggerZoom(delta: 1)
                } label: {
                    Image(systemName: "plus.magnifyingglass")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.inkSecondary)
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.plain)

                if palette.isDark {
                    Button {
                        withAnimation(KataruMotion.gentleEase) {
                            coordinator.isDarkPaperFilterEnabled.toggle()
                        }
                    } label: {
                        Image(systemName: coordinator.isDarkPaperFilterEnabled ? "moon.fill" : "moon")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(coordinator.isDarkPaperFilterEnabled ? palette.vermilion : palette.inkSecondary)
                            .frame(width: 30, height: 30)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("深夜書斎反転フィルタを切り替え")
                }

                Spacer(minLength: 4)

                Button {
                    workspace.container.haptics.triggerSoftSelection()
                    coordinator.prepareCurrentPageQuickExcerpt(engine: workspace.container.pdfDocumentEngine)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "highlighter")
                            .font(.system(size: 11.5, weight: .bold))
                        Text("この頁を抜粋")
                            .font(.system(size: 11.5, weight: .bold))
                    }
                    .foregroundStyle(palette.onAccentInk)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6.5)
                    .background(Capsule(style: .continuous).fill(palette.evergreen))
                }
                .buttonStyle(TactilePressButtonStyle())
            }
            .padding(.horizontal, KataruSpacing.sm)
            .padding(.vertical, 6)
            .background(
                Capsule(style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        Capsule(style: .continuous)
                            .fill(palette.surfaceElevated.opacity(palette.isDark ? 0.78 : 0.85))
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(palette.hairline, lineWidth: 1)
                    )
            )
            .shadow(color: palette.shadowColor, radius: 12, x: 0, y: 5)
            .padding(.horizontal, KataruSpacing.md)
        }
        .padding(.bottom, KataruSpacing.md)
    }

    private func chapterDirectorySection(indexed: PDFIndexedDocument) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            Text("目次とページ索引")
                .font(KataruTypography.sectionLabel())
                .foregroundStyle(palette.inkSecondary)

            ForEach(indexed.chapters) { chapter in
                let isSelected = (coordinator.selectedChapterFilter == chapter.chapterLabel)
                Button {
                    coordinator.toggleChapterAnchor(chapter, engine: workspace.container.pdfDocumentEngine)
                    workspace.container.haptics.triggerSoftSelection()
                } label: {
                    HStack(alignment: .top, spacing: 8) {
                        Text(chapter.chapterLabel)
                            .font(KataruTypography.monoMetric(size: 11))
                            .foregroundStyle(isSelected ? palette.vermilion : palette.indigo)
                            .frame(width: 46, alignment: .leading)

                        Text(chapter.title)
                            .font(.system(size: 12, weight: isSelected ? .bold : .medium))
                            .foregroundStyle(palette.inkPrimary)
                            .multilineTextAlignment(.leading)

                        Spacer()

                        Text("P.\(chapter.startPage)")
                            .font(KataruTypography.monoMetric(size: 10.5))
                            .foregroundStyle(palette.inkTertiary)
                    }
                    .padding(KataruSpacing.xs)
                    .background(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .fill(isSelected ? palette.vermilionSoft : palette.sunken.opacity(0.65))
                    )
                }
                .buttonStyle(TactilePressButtonStyle())
            }
        }
    }

    private var excerptsModalSheet: some View {
        ZStack {
            Color.clear
                .washiCanvasBackground(showPaperGrain: true, grainSeed: 192, grainIntensity: 0.78)

            VStack(spacing: 0) {
                HStack {
                    Text("保存済みの原典抜粋")
                        .font(KataruTypography.cardHeadline())
                        .foregroundStyle(palette.inkPrimary)
                    Spacer()
                    Button("閉じる") {
                        isExcerptsSheetPresented = false
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(palette.inkSecondary)
                }
                .padding(.horizontal, KataruSpacing.md)
                .padding(.vertical, KataruSpacing.sm)
                .background(
                    palette.surfaceElevated
                        .overlay(alignment: .bottom) {
                            Rectangle().fill(palette.hairline).frame(height: 0.9)
                        }
                )

                ScrollView {
                    ConceptSavedExcerptsTrayView(
                        concept: activeConcept,
                        showRuby: workspace.profile.showRubyAnnotations
                    ) { excerpt in
                        isExcerptsSheetPresented = false
                        coordinator.displayMode = .pdfOriginal
                        coordinator.requestScrollToPage(excerpt.pageNumber)
                    }
                    .padding(KataruSpacing.md)
                }
            }
        }
    }

    private func handleImportedPDFResult(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let firstURL = urls.first else { return }
            do {
                try coordinator.importExternalPDF(url: firstURL, engine: workspace.container.pdfDocumentEngine)
                workspace.container.haptics.triggerStageAdvance()
                workspace.showToast("PDF「\(coordinator.activeDocumentTitle)」を取り込みました")
            } catch {
                workspace.container.haptics.triggerGapAlert()
                workspace.showToast(error.localizedDescription)
            }
        case .failure(let error):
            workspace.showToast(error.localizedDescription)
        }
    }
}

/// 【职责说明】：深夜书斋阅读模式下针对 PDF 白底页面提供的可选反色护眼滤镜修饰器。
/// 【设计模式】：装饰器模式 (ViewModifier)。
/// 【设计原则】：遵循单一职责原则(SRP)。
private struct PDFDarkReadingFilterModifier: ViewModifier {
    let isEnabled: Bool

    func body(content: Content) -> some View {
        if isEnabled {
            content
                .colorInvert()
                .brightness(-0.04)
        } else {
            content
        }
    }
}
