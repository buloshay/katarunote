import SwiftUI

/// 【职责说明】：iPad 专属「MarginNote 左原文＋中図解 × Bear 右執筆」三栏实时同步工作台主视图。
/// 【设计模式】：三栏协调器容器 (Three-Pane Split Workbench) + 环境依赖下发。
/// 【设计原则】：遵循单一职责原则(SRP)、迪米特法则(LoD)与双模式明暗自适应原则（全色值读自 `KataruPalette`）。
public struct IPadThreePaneWorkbenchView: View {
    @Environment(\.kataruPalette) private var palette

    private let workspace: KataruWorkspaceViewModel
    private let router: AppRouter
    private let themeManager: ThemeManager
    private let onOpenReader: (() -> Void)?

    @State private var coordinator = GraphWorkbenchCoordinator()
    @State private var showLeftLibraryPane: Bool = true
    @State private var showRightInspectorPane: Bool = true
    @State private var isQuickSwitcherPresented: Bool = false
    @State private var isFallbackReaderSheetPresented: Bool = false
    @State private var toastDismissTask: Task<Void, Never>?

    /// 初始化 iPad 三栏实时同步工作台视图。
    ///
    /// 【业务意图】：在 iPad 宽屏与分屏环境下同屏打通「原典抜粋＆階層タグ ⇄ 2D 概念図解盤 ⇄ ファインマン執筆＆三眼診断」。
    /// 【边界条件】：严格保持 `(workspace: KataruWorkspaceViewModel, router: AppRouter, themeManager: ThemeManager)` 默认可省略回调公开签名；当视口过窄（例如 iPad 1/3 分屏 `< 860pt`）时自动智能收拢左侧栏，防止中央画布挤压变形。
    /// 【副作用说明】：视图内共享同一 `GraphWorkbenchCoordinator` 实例驱动三栏联动定位与即时同步。
    public init(
        workspace: KataruWorkspaceViewModel,
        router: AppRouter,
        themeManager: ThemeManager,
        onOpenReader: (() -> Void)? = nil
    ) {
        self.workspace = workspace
        self.router = router
        self.themeManager = themeManager
        self.onOpenReader = onOpenReader
    }

    public var body: some View {
        let activeConcept = workspace.activeConcept
        let conceptTitle = activeConcept?.title ?? workspace.activeDeck?.title ?? "統合ワークベンチ"
        let mastery = workspace.activeReport?.recommendedMastery ?? activeConcept?.masteryLevel ?? .l0Unstarted

        GeometryReader { proxy in
            let totalW = proxy.size.width
            let leftPaneWidth = resolvedLeftPaneWidth(for: totalW)
            let rightPaneWidth = resolvedRightPaneWidth(for: totalW)

            VStack(spacing: 0) {
                KataruThreePaneToolbarStrip(
                    conceptTitle: conceptTitle,
                    mastery: mastery,
                    showLibraryPane: showLeftLibraryPane,
                    showInspectorPane: showRightInspectorPane,
                    canUndo: workspace.container.commandStack.canUndo,
                    canRedo: workspace.container.commandStack.canRedo,
                    onToggleLibraryPane: {
                        withAnimation(KataruMotion.snappySpring) {
                            showLeftLibraryPane.toggle()
                        }
                        workspace.container.haptics.triggerSoftSelection()
                    },
                    onToggleInspectorPane: {
                        withAnimation(KataruMotion.snappySpring) {
                            showRightInspectorPane.toggle()
                        }
                        workspace.container.haptics.triggerSoftSelection()
                    },
                    onUndo: {
                        workspace.undoGraphOrEdit()
                    },
                    onRedo: {
                        workspace.redoGraphOrEdit()
                    },
                    onStartBlankLecture: {
                        router.isBlankRecallPresented = true
                        router.navigate(to: .oral, conceptId: workspace.activeConceptId)
                        workspace.container.haptics.triggerStageAdvance()
                    },
                    workspaceSwitcherSlot: {
                        workspaceSwitcherButton
                    }
                )

                HStack(spacing: 0) {
                    if showLeftLibraryPane {
                        IPadLeftSourceAndTagPane(workspace: workspace) { concept, excerpt in
                            handleLeftPaneConceptOrExcerptSelection(concept: concept, excerpt: excerpt)
                        }
                        .frame(width: leftPaneWidth)
                        .transition(.move(edge: .leading).combined(with: .opacity))

                        Rectangle()
                            .fill(palette.hairline)
                            .frame(width: 1.0)
                    }

                    // 中栏弹性主画布（嵌入完整 2D 概念图解盘并共享协调器）
                    ConceptGraphWorkbenchView(workspace: workspace, router: router)
                        .environment(\.graphWorkbenchCoordinator, coordinator)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .layoutPriority(1)

                    if showRightInspectorPane {
                        Rectangle()
                            .fill(palette.hairline)
                            .frame(width: 1.0)

                        IPadRightFeynmanInspectorPane(
                            workspace: workspace,
                            router: router,
                            onFocusActiveConceptNode: {
                                focusCenterGraphOnActiveConcept()
                            }
                        )
                        .frame(width: rightPaneWidth)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                    }
                }
            }
            .background(palette.canvas.ignoresSafeArea())
            .overlay(alignment: .top) {
                if let toast = workspace.toastMessage, !toast.isEmpty {
                    toastNotificationPill(toast)
                        .padding(.top, 58)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .onAppear {
                adaptPaneVisibility(for: totalW)
                if workspace.activeGraph == nil, let deck = workspace.activeDeck {
                    workspace.loadGraph(for: deck.id)
                }
                if themeManager.flavor != workspace.profile.themeFlavor {
                    workspace.syncThemeManager(themeManager)
                }
            }
            .onChange(of: proxy.size.width) { oldWidth, newWidth in
                if abs(newWidth - oldWidth) > 120 {
                    adaptPaneVisibility(for: newWidth)
                }
            }
            .onChange(of: workspace.toastMessage) { _, newValue in
                scheduleToastAutoDismiss(newValue)
            }
            .sheet(isPresented: $isFallbackReaderSheetPresented) {
                SourceReaderWorkspaceView(workspace: workspace)
                    .environment(\.kataruPalette, palette)
            }
        }
    }

    // MARK: - 顶部内联工作区切换菜单（書斎ナビ）

    private var workspaceSwitcherButton: some View {
        Button {
            isQuickSwitcherPresented = true
            workspace.container.haptics.triggerSoftSelection()
        } label: {
            HStack(spacing: 6) {
                HankoSealCanvasView(character: "語", tintColor: palette.vermilion, isFilledSeal: true, size: 18)
                Text("書斎ナビ")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(palette.inkSecondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5.5)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                    .fill(palette.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                            .strokeBorder(palette.hairline, lineWidth: 0.9)
                    )
            )
        }
        .buttonStyle(TactilePressButtonStyle())
        .accessibilityLabel("書斎ナビ・ワークスペース切替")
        .popover(isPresented: $isQuickSwitcherPresented) {
            workspaceSwitcherPopover
        }
    }

    private var workspaceSwitcherPopover: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("ワークスペース切替")
                .font(KataruTypography.sectionLabel())
                .foregroundStyle(palette.inkSecondary)
                .padding(.bottom, 4)

            ForEach(AppDestination.allCases) { dest in
                let isSelected = (router.selectedDestination == dest)
                Button {
                    isQuickSwitcherPresented = false
                    withAnimation(KataruMotion.snappySpring) {
                        router.navigate(to: dest, conceptId: workspace.activeConceptId)
                    }
                    workspace.container.haptics.triggerSoftSelection()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: dest.symbolName)
                            .frame(width: 18)
                        Text(dest.japaneseTitle)
                            .font(KataruTypography.bodyStrong(baseSize: 14))
                        Spacer()
                        if isSelected {
                            Image(systemName: "checkmark")
                                .font(.system(size: 11, weight: .bold))
                        }
                    }
                    .foregroundStyle(isSelected ? palette.vermilion : palette.inkPrimary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(isSelected ? palette.vermilionSoft : Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }

            Divider().overlay(palette.hairline)

            Button {
                isQuickSwitcherPresented = false
                workspace.container.haptics.triggerSoftSelection()
                if let onOpenReader {
                    onOpenReader()
                } else {
                    isFallbackReaderSheetPresented = true
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "book.pages.fill")
                        .frame(width: 18)
                    Text("原典・PDFリーダー")
                        .font(KataruTypography.bodyStrong(baseSize: 14))
                    Spacer()
                }
                .foregroundStyle(palette.indigoReadable)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .frame(width: 244)
        .background(palette.surfaceElevated)
        .presentationBackground(palette.surfaceElevated)
    }

    // MARK: - 响应式栏宽计算与三栏联动

    private func resolvedLeftPaneWidth(for totalWidth: CGFloat) -> CGFloat {
        if totalWidth >= 1240 { return 268 }
        if totalWidth >= 1020 { return 228 }
        return 224
    }

    private func resolvedRightPaneWidth(for totalWidth: CGFloat) -> CGFloat {
        if totalWidth >= 1240 { return 364 }
        if totalWidth >= 1020 { return 318 }
        return 312
    }

    private func adaptPaneVisibility(for totalWidth: CGFloat) {
        if totalWidth < 860 {
            showLeftLibraryPane = false
            showRightInspectorPane = totalWidth >= 680
        } else if totalWidth < 1000 {
            showLeftLibraryPane = true
            showRightInspectorPane = false
        } else {
            showLeftLibraryPane = true
            showRightInspectorPane = true
        }
    }

    /// 响应左栏点击概念或原典抜粋：同步右栏概念数据、定位中央图谱对应节点并高亮其因果邻域。
    private func handleLeftPaneConceptOrExcerptSelection(concept: ConceptUnit, excerpt: SourceExcerpt?) {
        let sameDeck = (workspace.activeGraph?.deckId == concept.deckId)
        workspace.selectConcept(concept)
        router.selectedConceptId = concept.id

        if excerpt != nil {
            coordinator.rightInspectorTab = .tripleAudit
        }

        let performFocus = {
            if let graph = workspace.activeGraph,
               let node = GraphWorkbenchGeometryAdvisor.resolveGraphNode(
                   for: concept.id,
                   conceptTitle: concept.title,
                   in: graph
               ) {
                coordinator.focusOnNode(nodeId: node.id, in: graph, highlightNeighborhood: true)
            }
        }

        if sameDeck {
            performFocus()
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                performFocus()
            }
        }

        if let excerpt {
            workspace.showToast("抜粋「\(excerpt.chapterLabel)」から図解ノードへ移動しました")
        }
        workspace.container.haptics.triggerNodeSnap()
    }

    private func focusCenterGraphOnActiveConcept() {
        guard let concept = workspace.activeConcept,
              let graph = workspace.activeGraph,
              let node = GraphWorkbenchGeometryAdvisor.resolveGraphNode(
                  for: concept.id,
                  conceptTitle: concept.title,
                  in: graph
              ) else {
            coordinator.performFitAll(graph: workspace.activeGraph, animated: true)
            return
        }
        coordinator.focusOnNode(nodeId: node.id, in: graph, highlightNeighborhood: true)
        workspace.container.haptics.triggerSoftSelection()
    }

    private func toastNotificationPill(_ message: String) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(palette.vermilion)
                .frame(width: 7, height: 7)
            Text(message)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(
            Capsule(style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    Capsule(style: .continuous)
                        .fill(palette.surfaceElevated.opacity(palette.isDark ? 0.86 : 0.94))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(palette.vermilion.opacity(0.45), lineWidth: 1.0)
                )
        )
        .shadow(color: palette.shadowColor, radius: 12, x: 0, y: 4)
        .onTapGesture {
            withAnimation(KataruMotion.gentleEase) {
                workspace.toastMessage = nil
            }
        }
    }

    private func scheduleToastAutoDismiss(_ message: String?) {
        toastDismissTask?.cancel()
        guard let message, !message.isEmpty else { return }
        toastDismissTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.8))
            guard !Task.isCancelled else { return }
            if workspace.toastMessage == message {
                withAnimation(KataruMotion.gentleEase) {
                    workspace.toastMessage = nil
                }
            }
        }
    }
}
