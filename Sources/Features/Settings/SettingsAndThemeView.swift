import SwiftUI

/// 【职责说明】：主题风格、昼夜外观、日语组版排版与完整数据备份设置主视图。
/// 【设计模式】：外观工作台视图 (Settings Facade View)。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)与严格反系统灰白分组 `List`/`Form` 红线。
public struct SettingsAndThemeView: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let workspace: KataruWorkspaceViewModel
    private let themeManager: ThemeManager

    @State private var draftFlavor: ThemeFlavor = .wasiSumi
    @State private var draftAppearance: AppearancePreference = .system
    @State private var draftFontSize: Double = 16.0
    @State private var draftLineSpacing: Double = 1.62
    @State private var draftShowRuby: Bool = true
    @State private var draftDisplayName: String = "知の探究者"
    @State private var draftDailyMinutes: Int = 25
    @State private var draftAudience: AudienceLevel = .highSchoolPeer
    @State private var isHydrated: Bool = false

    /// 初始化主题与组版设定工作台视图。
    ///
    /// 【业务意图】：统一承载 4 套双模式纸墨主题画廊、昼夜模式切换、实时组版预览、学习目标设定与 JSON 备份恢复。
    /// 【边界条件】：自动从 `workspace.profile` 与 `themeManager` 装载当前值并在操作时双向同步持久化。
    /// 【副作用说明】：调整任意设定后实时刷新全应用 `ThemeManager` 并落库至 `SwiftData`。
    public init(workspace: KataruWorkspaceViewModel, themeManager: ThemeManager) {
        self.workspace = workspace
        self.themeManager = themeManager
    }

    private var isCompactWidth: Bool {
        horizontalSizeClass == .compact
    }

    public var body: some View {
        ZStack {
            Color.clear
                .washiCanvasBackground(showPaperGrain: true, grainSeed: 420, grainIntensity: 0.85)

            VStack(spacing: 0) {
                settingsHeaderBar

                ScrollView {
                    if isCompactWidth {
                        compactColumnLayout
                            .padding(.horizontal, KataruSpacing.md)
                            .padding(.top, KataruSpacing.md)
                            .padding(.bottom, 112)
                    } else {
                        padTwoColumnLayout
                            .padding(.horizontal, KataruSpacing.lg)
                            .padding(.top, KataruSpacing.md)
                            .padding(.bottom, KataruSpacing.xxl)
                    }
                }
            }
        }
        .onAppear {
            hydrateFromWorkspace()
        }
        .onChange(of: workspace.profile) { _, _ in
            hydrateFromWorkspace()
        }
    }

    private var settingsHeaderBar: some View {
        HStack(spacing: KataruSpacing.sm) {
            HankoSealCanvasView(character: "調", tintColor: palette.vermilion, seed: 202, isFilledSeal: true, size: 32)

            VStack(alignment: .leading, spacing: 1) {
                Text("書斎の設定と組版")
                    .font(KataruTypography.editorialTitle(scale: 0.92))
                    .foregroundStyle(palette.inkPrimary)

                Text("\(draftFlavor.japaneseTitle) ／ \(draftAppearance.japaneseTitle)")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)
            }

            Spacer()

            KataruMetricPill(
                label: "文字",
                valueText: "\(String(format: "%.1f", draftFontSize))pt",
                systemIcon: "textformat.size",
                tone: .indigo,
                compact: true
            )
        }
        .padding(.horizontal, KataruSpacing.md)
        .padding(.vertical, KataruSpacing.xs)
        .background(
            palette.surfaceElevated.opacity(palette.isDark ? 0.92 : 0.94)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(palette.hairline)
                        .frame(height: 0.9)
                }
        )
    }

    private var compactColumnLayout: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.md) {
            ThemePreviewGallerySection(
                selectedFlavor: draftFlavor,
                onSelectFlavor: { newFlavor in
                    withAnimation(KataruMotion.snappySpring) {
                        draftFlavor = newFlavor
                    }
                    workspace.container.haptics.triggerNodeSnap()
                    commitProfileChanges(toastMessage: "テーマを「\(newFlavor.japaneseTitle)」に切り替えました")
                }
            )

            AppearancePreferenceSection(
                appearancePreference: $draftAppearance,
                activeFlavor: draftFlavor
            ) { newAppearance in
                workspace.container.haptics.triggerSoftSelection()
                commitProfileChanges(toastMessage: "外観を「\(newAppearance.japaneseTitle)」に設定しました")
            }

            TypographyAndSpecimenSection(
                bodyFontSize: $draftFontSize,
                lineSpacingMultiplier: $draftLineSpacing,
                showRubyAnnotations: $draftShowRuby,
                textAnalyzer: workspace.container.textAnalyzer,
                preferredAudience: draftAudience,
                onCommitChange: {
                    syncAndPersistTypography()
                }
            )

            LearnerProfileAndGoalSection(
                displayName: $draftDisplayName,
                dailyTargetMinutes: $draftDailyMinutes,
                preferredAudience: $draftAudience,
                streakDays: workspace.profile.streakDays,
                totalReviewsCount: workspace.reviewLogs.count,
                masteredL3Count: workspace.masteredL3Count,
                totalConceptCount: max(1, workspace.concepts.count),
                onCommitProfile: {
                    syncAndPersistTypography()
                }
            )

            BackupAndArchiveSection(
                workspace: workspace,
                themeManager: themeManager
            )

            aboutSectionView
        }
    }

    private var padTwoColumnLayout: some View {
        HStack(alignment: .top, spacing: KataruSpacing.lg) {
            VStack(alignment: .leading, spacing: KataruSpacing.md) {
                ThemePreviewGallerySection(
                    selectedFlavor: draftFlavor,
                    onSelectFlavor: { newFlavor in
                        withAnimation(KataruMotion.snappySpring) {
                            draftFlavor = newFlavor
                        }
                        workspace.container.haptics.triggerNodeSnap()
                        commitProfileChanges(toastMessage: "テーマを「\(newFlavor.japaneseTitle)」に切り替えました")
                    }
                )

                AppearancePreferenceSection(
                    appearancePreference: $draftAppearance,
                    activeFlavor: draftFlavor
                ) { newAppearance in
                    workspace.container.haptics.triggerSoftSelection()
                    commitProfileChanges(toastMessage: "外観を「\(newAppearance.japaneseTitle)」に設定しました")
                }

                LearnerProfileAndGoalSection(
                    displayName: $draftDisplayName,
                    dailyTargetMinutes: $draftDailyMinutes,
                    preferredAudience: $draftAudience,
                    streakDays: workspace.profile.streakDays,
                    totalReviewsCount: workspace.reviewLogs.count,
                    masteredL3Count: workspace.masteredL3Count,
                    totalConceptCount: max(1, workspace.concepts.count),
                    onCommitProfile: {
                        syncAndPersistTypography()
                    }
                )
            }
            .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: KataruSpacing.md) {
                TypographyAndSpecimenSection(
                    bodyFontSize: $draftFontSize,
                    lineSpacingMultiplier: $draftLineSpacing,
                    showRubyAnnotations: $draftShowRuby,
                    textAnalyzer: workspace.container.textAnalyzer,
                    preferredAudience: draftAudience,
                    onCommitChange: {
                        syncAndPersistTypography()
                    }
                )

                BackupAndArchiveSection(
                    workspace: workspace,
                    themeManager: themeManager
                )

                aboutSectionView
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var aboutSectionView: some View {
        AboutKataruNoteSection(
            deckCount: workspace.decks.count,
            conceptCount: workspace.concepts.count,
            vocabularyCount: workspace.concepts.reduce(0) { $0 + $1.tags.count + $1.checkpoints.count },
            onReplayOnboarding: {
                workspace.requestOnboardingReplay(themeManager: themeManager)
            },
            onResetToInitialSeed: {
                workspace.resetWorkspaceToInitialSeed(themeManager: themeManager)
            },
            onFeedbackToast: { message in
                workspace.showToast(message)
            },
            haptics: workspace.container.haptics
        )
    }

    private func hydrateFromWorkspace() {
        let current = workspace.profile
        draftFlavor = themeManager.flavor
        draftAppearance = themeManager.appearancePreference
        draftFontSize = min(22.0, max(13.0, current.bodyFontSize))
        draftLineSpacing = min(1.9, max(1.3, current.lineSpacingMultiplier))
        draftShowRuby = current.showRubyAnnotations
        draftDisplayName = current.displayName
        draftDailyMinutes = current.dailyTargetMinutes
        draftAudience = current.preferredAudience
        isHydrated = true
    }

    private func syncAndPersistTypography() {
        guard isHydrated else { return }
        commitProfileChanges(toastMessage: nil)
    }

    private func commitProfileChanges(toastMessage: String?) {
        var updated = workspace.profile
        updated.themeFlavor = draftFlavor
        updated.appearancePreference = draftAppearance
        updated.bodyFontSize = min(22.0, max(13.0, draftFontSize))
        updated.lineSpacingMultiplier = min(1.9, max(1.3, draftLineSpacing))
        updated.showRubyAnnotations = draftShowRuby
        let cleanName = draftDisplayName.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.displayName = cleanName.isEmpty ? "知の探究者" : cleanName
        updated.dailyTargetMinutes = min(180, max(5, draftDailyMinutes))
        updated.preferredAudience = draftAudience

        workspace.updateProfile(updated, themeManager: themeManager)
        if let toastMessage {
            workspace.showToast(toastMessage)
        }
    }
}
