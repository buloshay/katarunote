import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// 【职责说明】：KataruNote（語るノート）复盘竞技场与记忆习得洞察双工作台唯一对外主入口视图。
/// 【设计模式】：双工作台协调器容器视图 (Dual-Workbench Container View) + 外观编排。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)、无默认灰白分组 `List`/`Form` 红线及全量 `KataruPalette` 语义着色契约。
public struct ReviewAndInsightsView: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let workspace: KataruWorkspaceViewModel
    private let router: AppRouter

    @State private var selectedTab: ReviewWorkspaceTab = .arena
    @State private var arenaViewModel: ReviewArenaViewModel
    @State private var insightsViewModel: MemoryInsightsViewModel
    @State private var didCopyWeeklyReport = false

    /// 初始化复盘竞技场与深度洞察双工作台主视图。
    ///
    /// 【业务意图】：对外暴露简洁清晰的单一构造契约，内部装配竞技场与统计洞察两个独立 `@MainActor` ViewModel。
    /// 【边界条件】：若 `router.isBlankRecallPresented == true`，冷启动瞬间自动切入「復習アリーナ」の「白紙ゼロ再現」模式。
    /// 【副作用说明】：在视图生命周期初始化隔离的局部状态模型。
    public init(workspace: KataruWorkspaceViewModel, router: AppRouter) {
        self.workspace = workspace
        self.router = router
        self._arenaViewModel = State(initialValue: ReviewArenaViewModel(workspace: workspace, router: router))
        self._insightsViewModel = State(initialValue: MemoryInsightsViewModel(workspace: workspace, router: router))
    }

    public var body: some View {
        GeometryReader { proxy in
            let availableWidth = proxy.size.width
            let useSideBySideArena = (horizontalSizeClass == .regular && availableWidth >= 900)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: KataruSpacing.md) {
                    editorialMasthead

                    workspaceSegmentedHeader

                    if selectedTab == .arena {
                        arenaWorkbenchContent(useSideBySide: useSideBySideArena)
                    } else {
                        insightsWorkbenchContent
                    }
                }
                .padding(.horizontal, horizontalSizeClass == .regular ? KataruSpacing.xl : KataruSpacing.md)
                .padding(.top, horizontalSizeClass == .regular ? KataruSpacing.sm : KataruSpacing.md)
                .padding(.bottom, horizontalSizeClass == .regular ? KataruSpacing.xxl : 48)
                .frame(maxWidth: 1240)
                .frame(maxWidth: .infinity)
            }
        }
        .washiCanvasBackground(showPaperGrain: true, grainSeed: 306, grainIntensity: 0.85)
        .onAppear {
            handleInitialRoutingAndSync()
        }
        .onChange(of: router.isBlankRecallPresented) { _, isPresented in
            if isPresented {
                selectedTab = .arena
                arenaViewModel.synchronizeWithWorkspace()
            }
        }
        .onChange(of: workspace.reviewLogs.count) { _, _ in
            arenaViewModel.synchronizeWithWorkspace()
            insightsViewModel.rebuildAllInsights()
        }
        .onChange(of: workspace.concepts) { _, _ in
            arenaViewModel.synchronizeWithWorkspace()
            insightsViewModel.rebuildAllInsights()
        }
        .onChange(of: selectedTab) { _, newTab in
            if newTab == .insights {
                insightsViewModel.rebuildAllInsights()
            } else {
                arenaViewModel.synchronizeWithWorkspace()
            }
            workspace.container.haptics.triggerSoftSelection()
        }
    }

    // MARK: - 顶部和纸书斋题头与双工作台切换器

    private var editorialMasthead: some View {
        HStack(alignment: .center, spacing: KataruSpacing.sm) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text("FSRS-5 理解度・記憶工学")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.vermilion)

                    Text("・")
                        .foregroundStyle(palette.inkTertiary)

                    Text("連続 \(insightsViewModel.effectiveStreakDays)日目")
                        .font(KataruTypography.monoMetric(size: 11.5))
                        .foregroundStyle(palette.ochre)
                }

                Text("復習＆習得インサイト")
                    .font(KataruTypography.editorialTitle(scale: horizontalSizeClass == .regular ? 1.12 : 1.04))
                    .foregroundStyle(palette.inkPrimary)

                Text("「自分の言葉と図解で語り直す」記憶定着ワークベンチ")
                    .font(.system(size: 12))
                    .foregroundStyle(palette.inkSecondary)
                    .lineSpacing(3)
            }

            Spacer(minLength: 8)

            KataruProgressRing(
                progress: insightsViewModel.l3MasteryRatio,
                centerLabel: "\(insightsViewModel.masteredL3Count)/\(max(1, insightsViewModel.totalConceptCount))",
                subtitleLabel: "L3達人",
                size: horizontalSizeClass == .regular ? 58 : 56,
                lineWidth: 5.5,
                tone: .vermilion
            )
        }
        .padding(.vertical, 2)
    }

    private var workspaceSegmentedHeader: some View {
        KataruSegmentedControl(
            options: ReviewWorkspaceTab.allCases,
            selection: $selectedTab,
            titleProvider: { tab in
                horizontalSizeClass == .regular ? tab.japaneseTitle : tab.compactJapaneseTitle
            },
            iconProvider: { $0.symbolName },
            accentTone: .vermilion
        )
    }

    // MARK: - 工作台模式 1：理解度テスト（復習アリーナ）

    private func arenaWorkbenchContent(useSideBySide: Bool) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.md) {
            if let breakdown = arenaViewModel.lastSubmissionBreakdown,
               let submittedTitle = arenaViewModel.lastSubmittedConceptTitle {
                ReviewSubmissionFeedbackBanner(
                    conceptTitle: submittedTitle,
                    breakdown: breakdown,
                    onDismiss: {
                        withAnimation(KataruMotion.gentleEase) {
                            arenaViewModel.lastSubmissionBreakdown = nil
                        }
                    }
                )
            }

            if useSideBySide {
                // iPad 足够宽的横屏/全屏分栏：左栏常驻复盘队列＋模式切换，右栏完整展开「欠損図解／白紙／境界」主舞台
                HStack(alignment: .top, spacing: KataruSpacing.lg) {
                    ReviewQueueHeaderStrip(viewModel: arenaViewModel, isVerticalColumnLayout: true)
                        .frame(width: 300)

                    activePracticeArenaView
                        .frame(maxWidth: .infinity)
                }
            } else {
                ReviewQueueHeaderStrip(viewModel: arenaViewModel, isVerticalColumnLayout: false)
                activePracticeArenaView
            }
        }
    }

    @ViewBuilder
    private var activePracticeArenaView: some View {
        switch arenaViewModel.selectedMode {
        case .blankSheetRecall:
            BlankSheetRecallArenaView(viewModel: arenaViewModel)
        case .brokenGraphFill:
            BrokenGraphFillArenaView(viewModel: arenaViewModel)
        case .boundaryCounterChallenge:
            BoundaryCounterChallengeArenaView(viewModel: arenaViewModel)
        }
    }

    // MARK: - 工作台模式 2：記憶・習得インサイト（統計）

    private var insightsWorkbenchContent: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.md) {
            // 1. 本周达人印章鉴定书 + 一键复制周报摘要
            VStack(alignment: .leading, spacing: KataruSpacing.xs) {
                WashiWeeklySealCertificateCard(
                    learnerName: insightsViewModel.learnerName,
                    streakDays: insightsViewModel.effectiveStreakDays,
                    totalReviewsCount: insightsViewModel.totalReviewLogsCount,
                    masteredL3Count: insightsViewModel.masteredL3Count,
                    totalConceptCount: max(1, insightsViewModel.totalConceptCount)
                )

                HStack {
                    Spacer()
                    Button {
                        copyWeeklyReportToPasteboard()
                    } label: {
                        Label(
                            didCopyWeeklyReport ? "週間レポートをコピーしました" : "今週の学習鑑定サマリーをコピー",
                            systemImage: didCopyWeeklyReport ? "checkmark.circle.fill" : "doc.on.doc"
                        )
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(didCopyWeeklyReport ? palette.evergreen : palette.indigo)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(
                            Capsule(style: .continuous)
                                .fill(didCopyWeeklyReport ? palette.evergreenSoft : palette.indigoSoft)
                        )
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }
            }

            // 2. 四格 Bento 核心指标磁贴
            insightsHeroBentoGrid

            // 3. Swift Charts 深度曲线与学科分布群组
            MemoryChartsSectionViews(viewModel: insightsViewModel)

            // 4. 28天/12周热力图、昼夜峰段 & 沼ハマり（Leech）救济列表
            RhythmHeatmapAndLeechViews(
                viewModel: insightsViewModel,
                onLaunchArenaRescue: { conceptId, mode in
                    withAnimation(KataruMotion.snappySpring) {
                        arenaViewModel.selectConceptForReview(conceptId: conceptId, applyPreferredMode: false)
                        arenaViewModel.selectedMode = mode
                        selectedTab = .arena
                    }
                }
            )
        }
    }

    private var insightsHeroBentoGrid: some View {
        let deckSummary = insightsViewModel.deckRetentionSummary
        let avgRetentionText = JapaneseFormatters.percentageString(deckSummary?.averageCurrentRetrievability ?? 0.0)
        let medianStabilityText = "\(String(format: "%.1f", deckSummary?.medianStabilityDays ?? 0.0))日"
        let goldenCountText = "\(deckSummary?.goldenWindowCount ?? 0)枚"

        return LazyVGrid(
            columns: [
                GridItem(.adaptive(minimum: horizontalSizeClass == .regular ? 210 : 152), spacing: KataruSpacing.sm)
            ],
            spacing: KataruSpacing.sm
        ) {
            KataruStatTileCard(
                title: "本日の復習待ち",
                primaryValue: "\(insightsViewModel.dueTodayCount)件",
                footnote: "期限到来・再定着優先カード",
                systemIcon: "tray.and.arrow.down.fill",
                tone: insightsViewModel.dueTodayCount > 0 ? .vermilion : .evergreen
            )

            KataruStatTileCard(
                title: "平均記憶保持率",
                primaryValue: avgRetentionText,
                footnote: "全概念の現在想起確率 R",
                systemIcon: "brain.head.profile",
                tone: .indigo
            )

            KataruStatTileCard(
                title: "記憶安定度 中央値",
                primaryValue: medianStabilityText,
                footnote: "90%維持の標準間隔日数 S",
                systemIcon: "chart.line.uptrend.xyaxis",
                tone: .evergreen
            )

            KataruStatTileCard(
                title: "黄金復習ウィンドウ",
                primaryValue: goldenCountText,
                footnote: "保持率 85〜92% の最適帯",
                systemIcon: "sparkles",
                tone: .ochre
            )
        }
    }

    // MARK: - 生命周期协同辅助

    private func handleInitialRoutingAndSync() {
        if router.isBlankRecallPresented {
            selectedTab = .arena
            arenaViewModel.selectedMode = .blankSheetRecall
        }
        arenaViewModel.synchronizeWithWorkspace()
        insightsViewModel.rebuildAllInsights()
    }

    private func copyWeeklyReportToPasteboard() {
        let text = insightsViewModel.buildJapaneseWeeklyReportCopy()
        #if canImport(UIKit)
        UIPasteboard.general.string = text
        #endif
        workspace.container.haptics.triggerNodeSnap()
        withAnimation(KataruMotion.snappySpring) {
            didCopyWeeklyReport = true
        }
        workspace.showToast("今週の因果習得レポートをクリップボードにコピーしました")
    }
}
