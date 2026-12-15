import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// 【职责说明】：KataruNote（語るノート）根工作台外壳视图，统筹 iPhone 悬浮 Dock 单手交互与 iPad Bear×MarginNote 多栏自适应导航。
/// 【设计模式】：自适应协调壳视图 (Adaptive Shell Coordinator)。
/// 【设计原则】：遵循单一职责原则(SRP)、迪米特法则(LoD)与双模式语义着色红线（全色值取自 `KataruPalette`）。
public struct RootShellView: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @Bindable private var workspace: KataruWorkspaceViewModel
    @Bindable private var router: AppRouter
    @Bindable private var themeManager: ThemeManager
    private let directive: LaunchDirective

    @State private var isPadSidebarExpanded: Bool = true
    @State private var isReaderSheetPresented: Bool = false
    @State private var previousPrimaryTab: AppDestination = .library
    @State private var activeTextResponderIds: Set<ObjectIdentifier> = []
    @State private var isOnboardingOverlayVisible: Bool = false
    @State private var hasEvaluatedInitialOnboarding: Bool = false
    @State private var lastObservedOnboardingFlag: Bool?

    /// 初始化根工作台外壳视图。
    ///
    /// 【业务意图】：绑定共享工作区门面、全局导航器、主题管理器与冷启动指令，呈现一致的昼夜双模式体验。
    /// 【边界条件】：支持无初始路由冷启动及 `-gauntletRoute` 精确直达，保障自动化验证和常规用户路径一致。
    /// 【副作用说明】：首次显示时同步加载种子数据与工作区缓存。
    public init(
        workspace: KataruWorkspaceViewModel,
        router: AppRouter,
        themeManager: ThemeManager,
        directive: LaunchDirective
    ) {
        self.workspace = workspace
        self.router = router
        self.themeManager = themeManager
        self.directive = directive
    }

    public var body: some View {
        ZStack {
            Group {
                if horizontalSizeClass == .regular {
                    iPadShellBody
                } else {
                    iPhoneShellBody
                }
            }
            .allowsHitTesting(!isOnboardingOverlayVisible)
            .accessibilityHidden(isOnboardingOverlayVisible)

            if isOnboardingOverlayVisible {
                KataruOnboardingFlowView(
                    themeManager: themeManager,
                    initialDiscipline: workspace.selectedDisciplineFilter,
                    onSelectionFeedback: {
                        workspace.container.haptics.triggerSoftSelection()
                    },
                    onComplete: { selectedDiscipline, selectedFlavor, selectedAppearance in
                        completeOnboarding(
                            selectedDiscipline: selectedDiscipline,
                            selectedFlavor: selectedFlavor,
                            selectedAppearance: selectedAppearance,
                            didSkip: false
                        )
                    },
                    onSkip: { selectedFlavor, selectedAppearance in
                        completeOnboarding(
                            selectedDiscipline: workspace.selectedDisciplineFilter,
                            selectedFlavor: selectedFlavor,
                            selectedAppearance: selectedAppearance,
                            didSkip: true
                        )
                    }
                )
                .transition(.opacity)
                .zIndex(80)
            }
        }
        .background(palette.canvas.ignoresSafeArea())
        .overlay(alignment: .top) {
            if let message = workspace.toastMessage, !message.isEmpty {
                toastPillBanner(message: message)
                    .padding(.top, 52)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(90)
            }
        }
        .sheet(isPresented: $isReaderSheetPresented) {
            SourceReaderWorkspaceView(workspace: workspace)
                .environment(\.kataruPalette, palette)
        }
        .onAppear {
            if !workspace.isLoaded {
                workspace.loadInitialWorkspace(directive: directive, themeManager: themeManager)
            }
            if directive.initialDestination == nil && horizontalSizeClass == .regular {
                router.navigate(to: .workbench, conceptId: workspace.activeConceptId)
            }
            evaluateInitialOnboardingIfNeeded()
        }
        .onChange(of: workspace.isLoaded) { _, isLoaded in
            if isLoaded {
                evaluateInitialOnboardingIfNeeded()
            }
        }
        .onChange(of: workspace.profile.hasCompletedOnboarding) { oldValue, newValue in
            handleOnboardingFlagChange(oldValue: oldValue, newValue: newValue)
        }
        .onChange(of: workspace.toastMessage) { _, newValue in
            guard newValue != nil else { return }
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(2.6))
                if workspace.toastMessage == newValue {
                    withAnimation(KataruMotion.gentleEase) {
                        workspace.toastMessage = nil
                    }
                }
            }
        }
    }

    // MARK: - iPhone 紧凑单手工作流

    private var iPhoneShellBody: some View {
        ZStack(alignment: .top) {
            destinationContent(for: resolvedCompactDestination)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if [.library, .studio, .graph, .review].contains(resolvedCompactDestination) {
                        KataruNavigationDock(
                            selectedDestination: resolvedCompactDestination,
                            dueReviewCount: workspace.dueReviewPairs.count,
                            primaryTabs: [.library, .studio, .graph, .review],
                            onSelectDestination: { next in
                                withAnimation(KataruMotion.snappySpring) {
                                    previousPrimaryTab = next
                                    router.navigate(to: next, conceptId: workspace.activeConceptId)
                                }
                                workspace.container.haptics.triggerSoftSelection()
                            },
                            onTapBlankSheetLecture: {
                                withAnimation(KataruMotion.snappySpring) {
                                    router.isBlankRecallPresented = true
                                    router.navigate(to: .oral, conceptId: workspace.activeConceptId)
                                }
                                workspace.container.haptics.triggerStageAdvance()
                            }
                        )
                        .padding(.top, 14)
                        .background(
                            LinearGradient(
                                stops: [
                                    .init(color: palette.canvas.opacity(0.0), location: 0.0),
                                    .init(color: palette.canvas.opacity(0.95), location: 0.22),
                                    .init(color: palette.canvas, location: 0.42)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            .ignoresSafeArea(edges: .bottom)
                        )
                    }
                }

            if resolvedCompactDestination == .oral || resolvedCompactDestination == .settings {
                compactSubPageReturnBar(for: resolvedCompactDestination)
            }
        }
        .ignoresSafeArea(.keyboard)
    }

    private var resolvedCompactDestination: AppDestination {
        router.selectedDestination == .workbench ? .graph : router.selectedDestination
    }

    private func compactSubPageReturnBar(for destination: AppDestination) -> some View {
        HStack(spacing: KataruSpacing.sm) {
            Button {
                withAnimation(KataruMotion.snappySpring) {
                    router.navigate(to: previousPrimaryTab, conceptId: workspace.activeConceptId)
                }
                workspace.container.haptics.triggerSoftSelection()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 12, weight: .bold))
                    Text("戻る")
                        .font(KataruTypography.tagBadge())
                }
                .foregroundStyle(palette.inkPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule(style: .continuous)
                        .fill(palette.surfaceElevated)
                        .overlay(Capsule(style: .continuous).strokeBorder(palette.hairline, lineWidth: 1))
                )
            }
            .buttonStyle(TactilePressButtonStyle())

            Text(destination.japaneseTitle)
                .font(KataruTypography.bodyStrong(baseSize: 14))
                .foregroundStyle(palette.inkSecondary)

            Spacer()

            if destination == .oral {
                Button {
                    withAnimation(KataruMotion.snappySpring) {
                        router.navigate(to: .studio, conceptId: workspace.activeConceptId)
                    }
                } label: {
                    Label("執筆工房", systemImage: "pencil.line")
                        .font(KataruTypography.tagBadge())
                        .foregroundStyle(palette.indigo)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule(style: .continuous).fill(palette.indigoSoft))
                }
                .buttonStyle(TactilePressButtonStyle())
            }
        }
        .padding(.horizontal, KataruSpacing.md)
        .padding(.vertical, 8)
        .background(palette.canvas.opacity(0.94))
    }

    // MARK: - iPad 宽屏工作台与 Bear 侧栏

    private var isTextInputActive: Bool {
        !activeTextResponderIds.isEmpty
    }

    private var iPadShellBody: some View {
        Group {
            if router.selectedDestination == .workbench {
                IPadThreePaneWorkbenchView(
                    workspace: workspace,
                    router: router,
                    themeManager: themeManager,
                    onOpenReader: {
                        isReaderSheetPresented = true
                    }
                )
            } else {
                HStack(spacing: 0) {
                    if isPadSidebarExpanded {
                        iPadBearSidebarRail
                            .frame(width: 232)
                            .transition(.move(edge: .leading).combined(with: .opacity))

                        Rectangle()
                            .fill(palette.hairline)
                            .frame(width: 1)
                    }

                    ZStack(alignment: .topLeading) {
                        destinationContent(for: router.selectedDestination)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                        if !isPadSidebarExpanded {
                            Button {
                                withAnimation(KataruMotion.snappySpring) {
                                    isPadSidebarExpanded = true
                                }
                            } label: {
                                Label("書斎メニュー", systemImage: "sidebar.leading")
                                    .font(KataruTypography.tagBadge())
                                    .foregroundStyle(palette.inkPrimary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(
                                        Capsule(style: .continuous)
                                            .fill(palette.surfaceElevated)
                                            .overlay(Capsule(style: .continuous).strokeBorder(palette.hairline, lineWidth: 1))
                                    )
                            }
                            .buttonStyle(TactilePressButtonStyle())
                            .padding(14)
                        }
                    }
                }
            }
        }
        .background {
            iPadHardwareKeyboardShortcutsLayer
        }
        #if canImport(UIKit)
        .onReceive(NotificationCenter.default.publisher(for: UITextView.textDidBeginEditingNotification)) { notification in
            trackTextResponder(notification, isBegin: true)
        }
        .onReceive(NotificationCenter.default.publisher(for: UITextView.textDidEndEditingNotification)) { notification in
            trackTextResponder(notification, isBegin: false)
        }
        .onReceive(NotificationCenter.default.publisher(for: UITextField.textDidBeginEditingNotification)) { notification in
            trackTextResponder(notification, isBegin: true)
        }
        .onReceive(NotificationCenter.default.publisher(for: UITextField.textDidEndEditingNotification)) { notification in
            trackTextResponder(notification, isBegin: false)
        }
        #endif
        .onChange(of: router.selectedDestination) { _, _ in
            activeTextResponderIds.removeAll()
        }
    }

    @ViewBuilder
    private var iPadHardwareKeyboardShortcutsLayer: some View {
        if !isReaderSheetPresented && !isOnboardingOverlayVisible {
            Group {
                Button("書斎") { navigateWithKeyboard(to: .library) }
                    .keyboardShortcut("1", modifiers: .command)
                Button("執筆工房") { navigateWithKeyboard(to: .studio) }
                    .keyboardShortcut("2", modifiers: .command)
                Button("図解盤") { navigateWithKeyboard(to: .graph) }
                    .keyboardShortcut("3", modifiers: .command)
                Button("復習分析") { navigateWithKeyboard(to: .review) }
                    .keyboardShortcut("4", modifiers: .command)
                Button("統合盤") { navigateWithKeyboard(to: .workbench) }
                    .keyboardShortcut("5", modifiers: .command)

                Button("白紙講義") {
                    router.isBlankRecallPresented = true
                    navigateWithKeyboard(to: .oral)
                }
                .keyboardShortcut("l", modifiers: .command)

                Button("設定") { navigateWithKeyboard(to: .settings) }
                    .keyboardShortcut(",", modifiers: .command)

                if !isTextInputActive && (router.selectedDestination == .workbench || router.selectedDestination == .graph) {
                    Button("元に戻す") {
                        workspace.undoGraphOrEdit()
                    }
                    .keyboardShortcut("z", modifiers: .command)
                    .disabled(!workspace.container.commandStack.canUndo)

                    Button("やり直す") {
                        workspace.redoGraphOrEdit()
                    }
                    .keyboardShortcut("z", modifiers: [.command, .shift])
                    .disabled(!workspace.container.commandStack.canRedo)
                }
            }
            .frame(width: 1, height: 1)
            .opacity(0.005)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    private func navigateWithKeyboard(to destination: AppDestination) {
        withAnimation(KataruMotion.snappySpring) {
            router.navigate(to: destination, conceptId: workspace.activeConceptId)
        }
        workspace.container.haptics.triggerSoftSelection()
    }

    private func trackTextResponder(_ notification: Notification, isBegin: Bool) {
        guard let responder = notification.object.map({ $0 as AnyObject }) else { return }
        let id = ObjectIdentifier(responder)
        if isBegin {
            activeTextResponderIds.insert(id)
        } else {
            activeTextResponderIds.remove(id)
        }
    }

    private var iPadBearSidebarRail: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.md) {
            HStack(spacing: 10) {
                HankoSealCanvasView(character: "語", tintColor: palette.vermilion, isFilledSeal: true, size: 30)
                VStack(alignment: .leading, spacing: 2) {
                    Text("語るノート")
                        .font(KataruTypography.cardHeadline(scale: 1.0))
                        .foregroundStyle(palette.sidebarInk)
                    Text("ファインマン工房")
                        .font(.system(size: 10.5))
                        .foregroundStyle(palette.sidebarInkMuted)
                }
                Spacer()
                Button {
                    withAnimation(KataruMotion.snappySpring) {
                        isPadSidebarExpanded = false
                    }
                } label: {
                    Image(systemName: "sidebar.left")
                        .font(.system(size: 13))
                        .foregroundStyle(palette.sidebarInkMuted)
                }
                .buttonStyle(.plain)
            }

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(AppDestination.allCases) { destination in
                            let isSelected = router.selectedDestination == destination
                            Button {
                                withAnimation(KataruMotion.snappySpring) {
                                    router.navigate(to: destination, conceptId: workspace.activeConceptId)
                                }
                                workspace.container.haptics.triggerSoftSelection()
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: destination.symbolName)
                                        .font(.system(size: 13.5, weight: isSelected ? .bold : .medium))
                                        .frame(width: 20)
                                    Text(destination.japaneseTitle)
                                        .font(.system(size: 13.5, weight: isSelected ? .semibold : .regular))
                                    Spacer()
                                    if destination == .review && !workspace.dueReviewPairs.isEmpty {
                                        Text("\(workspace.dueReviewPairs.count)")
                                            .font(KataruTypography.monoMetric(size: 10.5))
                                            .foregroundStyle(palette.onAccentInk)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Capsule().fill(palette.vermilion))
                                    }
                                }
                                .foregroundStyle(isSelected ? palette.sidebarInk : palette.sidebarInkMuted)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .fill(isSelected ? palette.vermilion.opacity(0.24) : Color.clear)
                                )
                            }
                            .buttonStyle(.plain)
                        }

                        Button {
                            isReaderSheetPresented = true
                            workspace.container.haptics.triggerSoftSelection()
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "book.pages")
                                    .font(.system(size: 13.5))
                                    .frame(width: 20)
                                Text("原典・PDFリーダー")
                                    .font(.system(size: 13.5))
                                Spacer()
                            }
                            .foregroundStyle(palette.sidebarInkMuted)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                        }
                        .buttonStyle(.plain)
                    }

                    Rectangle()
                        .fill(palette.sidebarInkMuted.opacity(0.18))
                        .frame(height: 0.8)
                        .padding(.horizontal, 6)

                    TagHierarchyTreeView(
                        nodes: workspace.tagTreeNodes,
                        totalConceptCount: workspace.concepts.count,
                        selectedTagPath: workspace.selectedTagPath,
                        useSidebarSurface: true
                    ) { tagPath in
                        withAnimation(KataruMotion.snappySpring) {
                            workspace.selectedTagPath = tagPath
                            if router.selectedDestination != .library {
                                router.navigate(to: .library, conceptId: workspace.activeConceptId)
                            }
                        }
                        workspace.container.haptics.triggerSoftSelection()
                    }
                }
            }

            if let concept = workspace.activeConcept {
                VStack(alignment: .leading, spacing: 6) {
                    Text("現在の探究テーマ")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(palette.sidebarInkMuted)
                    Text(concept.title)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(palette.sidebarInk)
                        .lineLimit(2)
                    HStack {
                        Text(concept.masteryLevel.japaneseTitle)
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(palette.sidebarInk.opacity(0.88))
                        Spacer()
                        Text("L3 \(workspace.masteredL3Count)/\(max(1, workspace.concepts.count))")
                            .font(KataruTypography.monoMetric(size: 10.5))
                            .foregroundStyle(palette.sidebarInkMuted)
                    }
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(palette.sidebarInk.opacity(0.06))
                )
            }
        }
        .padding(14)
        .frame(maxHeight: .infinity)
        .background(palette.sidebarSurface.ignoresSafeArea())
    }

    // MARK: - 页面路由分发

    @ViewBuilder
    private func destinationContent(for destination: AppDestination) -> some View {
        switch destination {
        case .library:
            LibraryHomeView(workspace: workspace, router: router, themeManager: themeManager)
        case .studio:
            FeynmanStudioView(workspace: workspace, router: router)
        case .graph:
            ConceptGraphWorkbenchView(workspace: workspace, router: router)
        case .oral:
            OralTeachBackStudioView(workspace: workspace)
                .padding(.top, horizontalSizeClass == .compact ? 46 : 0)
        case .review:
            ReviewAndInsightsView(workspace: workspace, router: router)
        case .settings:
            SettingsAndThemeView(workspace: workspace, themeManager: themeManager)
                .padding(.top, horizontalSizeClass == .compact ? 46 : 0)
        case .workbench:
            IPadThreePaneWorkbenchView(
                workspace: workspace,
                router: router,
                themeManager: themeManager,
                onOpenReader: {
                    isReaderSheetPresented = true
                }
            )
        }
    }

    /// 根据冷启动指令与已载入的学习者配置状态，判定是否应在首帧自动呈现首次引导浮层。
    ///
    /// 【业务意图】：保证新用户首次进入时看到和纸三步引导；同时在 `-gauntletRoute` 直达截图模式下保持主页面不被遮挡（除非显式指定 `-gauntletShowOnboarding YES`）。
    /// 【边界条件】：仅在 `workspace.isLoaded` 为 `true` 时执行一次基线判定，重复触发时幂等返回。
    /// 【副作用说明】：初始化 `hasEvaluatedInitialOnboarding`、`lastObservedOnboardingFlag` 与 `isOnboardingOverlayVisible`。
    private func evaluateInitialOnboardingIfNeeded() {
        guard workspace.isLoaded, !hasEvaluatedInitialOnboarding else { return }
        hasEvaluatedInitialOnboarding = true
        lastObservedOnboardingFlag = workspace.profile.hasCompletedOnboarding

        if directive.forceShowOnboarding {
            isOnboardingOverlayVisible = true
        } else if !workspace.profile.hasCompletedOnboarding && !directive.skipOnboarding {
            isOnboardingOverlayVisible = true
        } else {
            isOnboardingOverlayVisible = false
        }
    }

    /// 响应設定页面「はじめてのガイドをもう一度見る」等将 `hasCompletedOnboarding` 从 `true` 重置为 `false` 的重播请求。
    ///
    /// 【业务意图】：与冷启动初期加载区分开，确保即便在 `-gauntletRoute settings` 模式下用户主动要求重看引导也能立即弹出。
    /// 【边界条件】：忽略初始化加载前占位 `LearnerProfile()` 的 `true -> false` 跳变；仅在确认之前状态为 `true` 且新值为 `false` 时呼出引导。
    /// 【副作用说明】：更新 `lastObservedOnboardingFlag`、平滑展开引导浮层并触发轻量触觉。
    private func handleOnboardingFlagChange(oldValue: Bool, newValue: Bool) {
        guard hasEvaluatedInitialOnboarding else { return }
        let previousConfirmed = lastObservedOnboardingFlag ?? oldValue
        lastObservedOnboardingFlag = newValue

        if previousConfirmed && !newValue {
            withAnimation(KataruMotion.gentleEase) {
                isOnboardingOverlayVisible = true
            }
            workspace.container.haptics.triggerSoftSelection()
        }
    }

    /// 完成或跳过首次引导后，将专注学科筛选、纸墨主题偏好与 `hasCompletedOnboarding = true` 持久化落库并平滑收起引导浮层。
    ///
    /// 【业务意图】：让引导页的学科聚焦与实时主题切换直接生效于书斋工作台，并给予清晰触觉确认。
    /// 【边界条件】：跳过（`didSkip == true`）时保留既有学科筛选，仅保存当前主题与已引导标记；完成时若指定单一学科且无测试概念索引覆盖则同步锚定对应专题卡组。
    /// 【副作用说明】：写入 SwiftData 学习者配置、刷新主题管理器并触发朱印落印或轻触觉反馈。
    private func completeOnboarding(
        selectedDiscipline: StudyDiscipline?,
        selectedFlavor: ThemeFlavor,
        selectedAppearance: AppearancePreference,
        didSkip: Bool
    ) {
        if !didSkip {
            workspace.selectedDisciplineFilter = selectedDiscipline
            if let selectedDiscipline,
               directive.targetConceptIndex == nil,
               let matchingDeck = workspace.decks.first(where: { $0.discipline == selectedDiscipline }) {
                workspace.selectDeck(matchingDeck)
            }
        }

        var updatedProfile = workspace.profile
        updatedProfile.hasCompletedOnboarding = true
        updatedProfile.themeFlavor = selectedFlavor
        updatedProfile.appearancePreference = selectedAppearance

        lastObservedOnboardingFlag = true
        workspace.updateProfile(updatedProfile, themeManager: themeManager)

        if didSkip {
            workspace.container.haptics.triggerSoftSelection()
        } else {
            workspace.container.haptics.triggerMasterySeal()
            workspace.showToast("書斎の準備が整いました")
        }

        withAnimation(KataruMotion.gentleEase) {
            isOnboardingOverlayVisible = false
        }
    }

    private func toastPillBanner(message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 13))
                .foregroundStyle(palette.evergreen)
            Text(message)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(2)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(
            Capsule(style: .continuous)
                .fill(palette.surfaceElevated)
                .overlay(Capsule(style: .continuous).strokeBorder(palette.hairline, lineWidth: 1))
                .shadow(color: palette.shadowColor, radius: 10, x: 0, y: 4)
        )
        .padding(.horizontal, KataruSpacing.lg)
    }
}
