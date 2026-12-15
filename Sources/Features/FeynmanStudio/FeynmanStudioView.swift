import SwiftUI

/// 【职责说明】：KataruNote「ファインマン執筆工房」主视图，统一协调原典锚定、Bear 纸墨实时素描、三眼照妖镜诊断、推敲 Diff 与闭环教练面板。
/// 【设计模式】：复合工作室工作台容器 (Responsive Studio Shell)。
/// 【设计原则】：遵循单一职责原则(SRP)、迪米特法则(LoD，经由 `KataruWorkspaceViewModel` 与 `AppRouter` 协同)与双模式和纸排版规范。
public struct FeynmanStudioView: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let workspace: KataruWorkspaceViewModel
    private let router: AppRouter

    @State private var controller = FeynmanStudioSessionController()
    @State private var toastDismissTask: Task<Void, Never>?
    @State private var isCompactInspectorSheetPresented: Bool = false

    /// 初始化ファインマン執筆工房视图。
    ///
    /// 【业务意图】：接收共享工作区门面与导航路由器，渲染适配 iPhone 单手触控及 iPad 宽屏双栏联动的高定写作工作室。
    /// 【边界条件】：即使在 `workspace.activeConcept == nil` 时也能安全展示水墨空态与引导入口，不发生闪退。
    /// 【副作用说明】：在概念切换时同步编辑器缓冲、触发三眼评测与刷新 Diff。
    public init(workspace: KataruWorkspaceViewModel, router: AppRouter) {
        self.workspace = workspace
        self.router = router
    }

    public var body: some View {
        GeometryReader { proxy in
            let isWideSplitLayout = (horizontalSizeClass == .regular && proxy.size.width >= 900)

            ZStack(alignment: .top) {
                if workspace.activeConcept != nil {
                    if isWideSplitLayout {
                        iPadWideStudioBody(totalWidth: proxy.size.width)
                    } else {
                        iPhoneCompactStudioBody()
                    }
                } else {
                    emptyStudioView
                }

                if let toast = workspace.toastMessage, !toast.isEmpty {
                    floatingToastBanner(message: toast)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .zIndex(20)
                }
            }
            .washiCanvasBackground(showPaperGrain: true, grainSeed: 108, grainIntensity: 0.85)
        }
        .onAppear {
            controller.syncWithActiveConcept(workspace.activeConcept, workspace: workspace, force: true)
        }
        .onChange(of: workspace.activeConcept?.id) { _, _ in
            controller.syncWithActiveConcept(workspace.activeConcept, workspace: workspace, force: true)
        }
        .onChange(of: workspace.toastMessage) { _, newValue in
            scheduleToastAutoDismiss(newValue)
        }
    }

    // MARK: - iPad 横向双栏专业工作台布局

    private func iPadWideStudioBody(totalWidth: CGFloat) -> some View {
        let inspectorWidth = min(448, max(384, totalWidth * 0.37))

        return HStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: KataruSpacing.sm) {
                    FeynmanStudioHeaderBar(
                        workspace: workspace,
                        router: router,
                        controller: controller,
                        isWideSplitLayout: true
                    )

                    modeSegmentBar(compact: false)

                    activeWorkspaceContentPane
                }
                .frame(maxWidth: controller.isInspectorExpanded ? .infinity : 680, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.horizontal, KataruSpacing.lg)
                .padding(.top, KataruSpacing.sm)
                .padding(.bottom, 32)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if controller.isInspectorExpanded {
                Rectangle()
                    .fill(palette.hairline)
                    .frame(width: 1)
                    .ignoresSafeArea(.container, edges: .vertical)

                ScrollView {
                    VStack(alignment: .leading, spacing: KataruSpacing.sm) {
                        HStack {
                            Label("三眼・対話・比喩インスペクタ", systemImage: "sidebar.right")
                                .font(KataruTypography.sectionLabel())
                                .foregroundStyle(palette.inkSecondary)
                            Spacer()
                        }

                        if let concept = workspace.activeConcept {
                            FeynmanSourceExcerptsCard(
                                workspace: workspace,
                                controller: controller,
                                concept: concept
                            )
                        }

                        FeynmanInspectorPanel(
                            workspace: workspace,
                            controller: controller,
                            showSectionFilterBar: true,
                            onRequestOpenOralStudio: {
                                if let id = workspace.activeConcept?.id {
                                    router.navigate(to: .oral, conceptId: id)
                                }
                            }
                        )
                    }
                    .padding(KataruSpacing.md)
                    .padding(.bottom, 32)
                }
                .frame(width: inspectorWidth)
                .background(palette.surfaceElevated.opacity(0.45))
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
    }

    // MARK: - iPhone / 窄分屏单栏流式布局

    private func iPhoneCompactStudioBody() -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KataruSpacing.md) {
                FeynmanStudioHeaderBar(
                    workspace: workspace,
                    router: router,
                    controller: controller,
                    isWideSplitLayout: false,
                    onTapInspector: {
                        workspace.container.haptics.triggerSoftSelection()
                        isCompactInspectorSheetPresented = true
                    }
                )

                modeSegmentBar(compact: true)

                activeWorkspaceContentPane
            }
            .padding(.horizontal, KataruSpacing.md)
            .padding(.top, KataruSpacing.sm)
            .padding(.bottom, 28)
        }
        .sheet(isPresented: $isCompactInspectorSheetPresented) {
            compactInspectorSheetBody
                .presentationDetents([.medium, .large])
        }
    }

    private var compactInspectorSheetBody: some View {
        VStack(spacing: 0) {
            compactInspectorModalHeader

            Rectangle()
                .fill(palette.hairline)
                .frame(height: 1.0)

            ScrollView {
                VStack(alignment: .leading, spacing: KataruSpacing.md) {
                    if let concept = workspace.activeConcept {
                        FeynmanSourceExcerptsCard(
                            workspace: workspace,
                            controller: controller,
                            concept: concept
                        )
                    }

                    FeynmanInspectorPanel(
                        workspace: workspace,
                        controller: controller,
                        showSectionFilterBar: true,
                        onRequestOpenOralStudio: {
                            isCompactInspectorSheetPresented = false
                            if let id = workspace.activeConcept?.id {
                                router.navigate(to: .oral, conceptId: id)
                            }
                        }
                    )
                }
                .padding(KataruSpacing.md)
                .padding(.bottom, 32)
            }
        }
        .washiCanvasBackground(showPaperGrain: true, grainSeed: 109, grainIntensity: 0.7)
    }

    private var compactInspectorModalHeader: some View {
        HStack(spacing: KataruSpacing.sm) {
            HankoSealCanvasView(
                character: "診",
                tintColor: palette.vermilion,
                seed: 109,
                isFilledSeal: true,
                size: 24
            )

            VStack(alignment: .leading, spacing: 1) {
                Text("思考深化・診断")
                    .font(KataruTypography.cardHeadline(scale: 0.96))
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(1)

                if let title = workspace.activeConcept?.title, !title.isEmpty {
                    Text(title)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(palette.inkSecondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 8)

            Button {
                workspace.container.haptics.triggerSoftSelection()
                isCompactInspectorSheetPresented = false
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10.5, weight: .bold))
                    Text("閉じる")
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundStyle(palette.vermilionReadable)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(
                    Capsule(style: .continuous)
                        .fill(palette.vermilionSoft)
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(palette.vermilionReadable.opacity(0.32), lineWidth: 0.9)
                        )
                )
            }
            .buttonStyle(TactilePressButtonStyle())
            .accessibilityLabel("思考深化・診断を閉じる")
        }
        .padding(.horizontal, KataruSpacing.md)
        .padding(.vertical, KataruSpacing.sm)
        .background(palette.surfaceElevated.opacity(palette.isDark ? 0.92 : 0.95))
    }

    // MARK: - 共享子区块

    private func modeSegmentBar(compact: Bool) -> some View {
        HStack(spacing: compact ? 16 : 22) {
            ForEach(StudioEditorTab.allCases) { tab in
                let isSelected = (controller.activeEditorTab == tab)
                Button {
                    withAnimation(KataruMotion.snappySpring) {
                        controller.activeEditorTab = tab
                    }
                    workspace.container.haptics.triggerSoftSelection()
                    if let concept = workspace.activeConcept {
                        if tab == .tripleAudit {
                            workspace.updateActiveDraft(
                                markdownText: controller.draftBuffer,
                                audience: nil,
                                boundaryText: controller.boundaryBuffer,
                                recordRevision: false
                            )
                        } else if tab == .revisionDiff {
                            controller.recomputeRevisionDiff(for: concept, workspace: workspace)
                        }
                    }
                } label: {
                    VStack(spacing: 4) {
                        HStack(spacing: 5) {
                            Image(systemName: tab.symbolName)
                                .font(.system(size: 11.5, weight: isSelected ? .bold : .medium))
                            Text(tab.compactTitle)
                                .font(.system(size: compact ? 12.5 : 13, weight: isSelected ? .bold : .medium))
                        }
                        .foregroundStyle(isSelected ? palette.inkPrimary : palette.inkSecondary)

                        Rectangle()
                            .fill(isSelected ? palette.vermilionReadable : Color.clear)
                            .frame(height: 2)
                            .clipShape(Capsule())
                    }
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 4)
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(palette.hairline.opacity(0.65))
                .frame(height: 0.7)
        }
    }

    @ViewBuilder
    private var activeWorkspaceContentPane: some View {
        switch controller.activeEditorTab {
        case .writing:
            FeynmanWritingWorkspacePane(
                workspace: workspace,
                controller: controller,
                onRequestOralNavigate: {
                    if let id = workspace.activeConcept?.id {
                        router.navigate(to: .oral, conceptId: id)
                    }
                }
            )

        case .tripleAudit:
            FeynmanTripleAuditWorkspacePane(
                workspace: workspace,
                controller: controller,
                onRequestOralNavigate: {
                    if let id = workspace.activeConcept?.id {
                        router.navigate(to: .oral, conceptId: id)
                    }
                }
            )

        case .revisionDiff:
            FeynmanRevisionDiffWorkspacePane(
                workspace: workspace,
                controller: controller
            )
        }
    }

    private var emptyStudioView: some View {
        VStack(spacing: KataruSpacing.lg) {
            Spacer()
            SumiEmptyStateIllustration(
                kind: .emptyLibrary,
                title: "執筆工房で概念を言葉にしましょう",
                subtitle: "書斎タブから学びたい概念カードを選択すると、ここからファインマン素描・三眼診断・対話コーチングを始められます。"
            )
            Button {
                router.navigate(to: .library)
            } label: {
                Label("書斎へ戻って概念を選ぶ", systemImage: "books.vertical.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(palette.onAccentInk)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(Capsule(style: .continuous).fill(palette.vermilion))
            }
            .buttonStyle(TactilePressButtonStyle())
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func floatingToastBanner(message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(palette.vermilion)
            Text(message)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(2)
            Spacer(minLength: 4)
            Button {
                withAnimation(KataruMotion.gentleEase) {
                    workspace.toastMessage = nil
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(palette.inkTertiary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            Capsule(style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    Capsule(style: .continuous)
                        .fill(palette.surfaceElevated.opacity(palette.isDark ? 0.85 : 0.90))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(palette.vermilion.opacity(0.35), lineWidth: 1)
                )
        )
        .shadow(color: palette.shadowColor, radius: 12, x: 0, y: 4)
        .padding(.horizontal, KataruSpacing.lg)
        .padding(.top, KataruSpacing.xs)
    }

    private func scheduleToastAutoDismiss(_ message: String?) {
        toastDismissTask?.cancel()
        guard let message, !message.isEmpty else { return }
        toastDismissTask = Task {
            try? await Task.sleep(nanoseconds: 2_800_000_000)
            guard !Task.isCancelled else { return }
            if workspace.toastMessage == message {
                withAnimation(KataruMotion.gentleEase) {
                    workspace.toastMessage = nil
                }
            }
        }
    }
}
