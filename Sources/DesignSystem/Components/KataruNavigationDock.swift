import SwiftUI

/// 【职责说明】：iPhone 紧凑终端专用的定制磨砂纸墨悬浮底栏（4 大主工作区页签 + 独立朱印「白紙講義」圆形快捷启动钮）。
/// 【设计模式】：自定义悬浮导航容器 (Custom Floating Dock)。
/// 【设计原则】：遵循单一职责原则(SRP)与反平庸系统 TabBar 红线，明暗双模式全语义色彩联动。
public struct KataruNavigationDock: View {
    @Environment(\.kataruPalette) private var palette
    @Namespace private var tabHighlightNamespace

    private let selectedDestination: AppDestination
    private let dueReviewCount: Int
    private let primaryTabs: [AppDestination]
    private let onSelectDestination: (AppDestination) -> Void
    private let onTapBlankSheetLecture: () -> Void

    /// 初始化悬浮磨砂纸墨 Dock 栏。
    ///
    /// 【业务意图】：替代系统扁平灰色 TabBar，将四大主工作区与「白紙講義」核心入口常驻置于单手拇指热区。
    /// 【边界条件】：默认展示 `[.library, .studio, .graph, .review]`；当 `dueReviewCount > 0` 时在「復習分析」上角展示精准朱印徽标。
    /// 【副作用说明】：点击按钮触发外部路由回调。
    public init(
        selectedDestination: AppDestination,
        dueReviewCount: Int = 0,
        primaryTabs: [AppDestination] = [.library, .studio, .graph, .review],
        onSelectDestination: @escaping (AppDestination) -> Void,
        onTapBlankSheetLecture: @escaping () -> Void
    ) {
        self.selectedDestination = selectedDestination
        self.dueReviewCount = max(0, dueReviewCount)
        self.primaryTabs = primaryTabs
        self.onSelectDestination = onSelectDestination
        self.onTapBlankSheetLecture = onTapBlankSheetLecture
    }

    public var body: some View {
        HStack(spacing: KataruSpacing.sm) {
            // 左侧主磨砂纸墨页签胶囊容器
            HStack(spacing: 4) {
                ForEach(primaryTabs) { tab in
                    dockTabButton(for: tab)
                }
            }
            .padding(5)
            .background(
                Capsule(style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        Capsule(style: .continuous)
                            .fill(palette.surfaceElevated.opacity(palette.isDark ? 0.72 : 0.80))
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(palette.hairline, lineWidth: 1.0)
                    )
            )
            .shadow(
                color: palette.shadowColor.opacity(palette.isDark ? 1.0 : 1.15),
                radius: 16,
                x: 0,
                y: 8
            )

            // 右侧独立朱印「白紙講義」圆形快捷钮
            blankLectureStampButton
        }
        .padding(.horizontal, KataruSpacing.md)
        .padding(.bottom, KataruSpacing.xs)
    }

    private func dockTabButton(for destination: AppDestination) -> some View {
        let isSelected = (selectedDestination == destination)
        return Button {
            onSelectDestination(destination)
        } label: {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: 3) {
                    Image(systemName: destination.symbolName)
                        .font(.system(size: 16.5, weight: isSelected ? .bold : .medium))
                        .symbolEffect(.bounce, value: isSelected)
                    Text(destination.japaneseTitle)
                        .font(.system(size: 10, weight: isSelected ? .bold : .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
                .foregroundStyle(isSelected ? palette.vermilionReadable : palette.inkSecondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .padding(.horizontal, 4)
                .background {
                    if isSelected {
                        Capsule(style: .continuous)
                            .fill(palette.vermilionSoft)
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(palette.vermilionReadable.opacity(0.32), lineWidth: 0.9)
                            )
                            .matchedGeometryEffect(id: "ActiveDockTabPill", in: tabHighlightNamespace)
                    }
                }

                if destination == .review && dueReviewCount > 0 {
                    Text(dueReviewCount > 99 ? "99+" : "\(dueReviewCount)")
                        .font(KataruTypography.monoMetric(size: 9.5))
                        .foregroundStyle(palette.onAccentInk)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(
                            Capsule(style: .continuous)
                                .fill(palette.vermilion)
                        )
                        .offset(x: -4, y: 2)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(TactilePressButtonStyle(pressedScale: 0.94))
        .accessibilityLabel(destination.japaneseTitle)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var blankLectureStampButton: some View {
        Button(action: onTapBlankSheetLecture) {
            VStack(spacing: 1) {
                Image(systemName: "mic.fill")
                    .font(.system(size: 16, weight: .bold))
                Text("口述講義")
                    .font(.system(size: 9, weight: .bold))
                    .lineLimit(1)
            }
            .foregroundStyle(palette.onAccentInk)
            .frame(width: 60, height: 60)
            .background(
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                palette.vermilion,
                                palette.vermilion.opacity(0.84)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        Circle()
                            .strokeBorder(palette.onAccentInk.opacity(0.28), lineWidth: 1.2)
                    )
            )
            .shadow(
                color: palette.vermilion.opacity(palette.isDark ? 0.42 : 0.34),
                radius: 12,
                x: 0,
                y: 6
            )
        }
        .buttonStyle(TactilePressButtonStyle(pressedScale: 0.92))
        .accessibilityLabel("白紙講義を開始")
        .accessibilityHint("原稿を見ずに60秒で概念を口述するセッションを開きます")
    }
}

/// 【职责说明】：替代默认系统导航栏的定制「和紙書斎ヘッダー」（主题印章、当日待复盘计数胶囊、全局检索与设置开关）。
/// 【设计模式】：复合顶部工作栏组件。
/// 【设计原则】：遵循单一职责原则(SRP)与双模式可读性标准。
public struct WashiStudyHeaderBar: View {
    @Environment(\.kataruPalette) private var palette
    private let title: String
    private let subtitle: String?
    private let dueCount: Int
    private let streakDays: Int
    private let themeFlavor: ThemeFlavor
    private let onTapDueBadge: (() -> Void)?
    private let onTapSearch: (() -> Void)?
    private let onTapSettings: (() -> Void)?

    /// 【业务意图】：初始化和纸书斋定制顶栏，承载主标题、副标题统计与右侧扩展操作按钮。
    /// 【边界条件】：主标题默认为 `"語るノート"`；`subtitle` 或操作回调省略时不占多余空间。
    /// 【副作用说明】：纯视图值构造，无副作用。
    public init(
        title: String = "語るノート",
        subtitle: String? = nil,
        dueCount: Int = 0,
        streakDays: Int = 0,
        themeFlavor: ThemeFlavor = .wasiSumi,
        onTapDueBadge: (() -> Void)? = nil,
        onTapSearch: (() -> Void)? = nil,
        onTapSettings: (() -> Void)? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self.dueCount = max(0, dueCount)
        self.streakDays = max(0, streakDays)
        self.themeFlavor = themeFlavor
        self.onTapDueBadge = onTapDueBadge
        self.onTapSearch = onTapSearch
        self.onTapSettings = onTapSettings
    }

    public var body: some View {
        HStack(spacing: 6) {
            HankoSealCanvasView(character: "語", tintColor: palette.vermilion, seed: 101, isFilledSeal: true, size: 28)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(KataruTypography.editorialTitle(scale: 0.85))
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(palette.inkSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                } else {
                    Text(themeFlavor.japaneseTitle)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(palette.inkTertiary)
                        .lineLimit(1)
                }
            }
            .layoutPriority(1)

            Spacer(minLength: 2)

            if streakDays > 0 {
                HStack(spacing: 2.5) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 10.5))
                        .foregroundStyle(palette.ochre)
                    Text("\(streakDays)日")
                        .font(KataruTypography.monoMetric(size: 11))
                        .foregroundStyle(palette.inkPrimary)
                        .lineLimit(1)
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 4.5)
                .background(
                    Capsule(style: .continuous)
                        .fill(palette.ochreSoft)
                )
                .accessibilityLabel("連続学習 \(streakDays)日")
            }

            if let onTapDueBadge {
                Button(action: onTapDueBadge) {
                    HStack(spacing: 3.5) {
                        Circle()
                            .fill(dueCount > 0 ? palette.vermilion : palette.evergreen)
                            .frame(width: 6, height: 6)
                        Text(dueCount > 0 ? "復習 \(dueCount)" : "完了")
                            .font(KataruTypography.monoMetric(size: 11))
                            .foregroundStyle(dueCount > 0 ? palette.vermilion : palette.evergreen)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4.5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(dueCount > 0 ? palette.vermilionSoft : palette.evergreenSoft)
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder((dueCount > 0 ? palette.vermilion : palette.evergreen).opacity(0.35), lineWidth: 0.9)
                            )
                    )
                }
                .buttonStyle(TactilePressButtonStyle())
            }

            if let onTapSearch {
                headerIconButton(systemName: "magnifyingglass", accessibilityText: "検索を開く", action: onTapSearch)
            }

            if let onTapSettings {
                headerIconButton(systemName: "slider.horizontal.3", accessibilityText: "設定とテーマを開く", action: onTapSettings)
            }
        }
        .padding(.horizontal, KataruSpacing.md)
        .padding(.vertical, KataruSpacing.xs)
        .background(
            palette.surfaceElevated.opacity(palette.isDark ? 0.90 : 0.92)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(palette.hairline)
                        .frame(height: 0.8)
                }
        )
    }

    private func headerIconButton(systemName: String, accessibilityText: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(palette.inkPrimary)
                .frame(width: 31, height: 31)
                .background(
                    Circle()
                        .fill(palette.sunken)
                        .overlay(
                            Circle()
                                .strokeBorder(palette.hairline, lineWidth: 0.9)
                        )
                )
        }
        .buttonStyle(TactilePressButtonStyle())
        .accessibilityLabel(accessibilityText)
    }
}

/// 【职责说明】：横向可滚动六大学科快速切换胶囊条，供书斋与图谱工作台统一使用。
/// 【设计模式】：横向选择轨组件。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct DisciplineQuickRail: View {
    @Environment(\.kataruPalette) private var palette
    private let selectedDiscipline: StudyDiscipline?
    private let countsByDiscipline: [StudyDiscipline: Int]
    private let onSelect: (StudyDiscipline?) -> Void

    /// 【业务意图】：初始化六大学科横向快速筛选轨，展示各学科概念数量并支持一键切换“全部分野”。
    /// 【边界条件】：`selectedDiscipline` 为 `nil` 时高亮“すべて”芯片；缺失某学科计数字典键时按 `0` 显示。
    /// 【副作用说明】：纯视图值构造，触发点击回调时通知外层筛选状态。
    public init(
        selectedDiscipline: StudyDiscipline?,
        countsByDiscipline: [StudyDiscipline: Int] = [:],
        onSelect: @escaping (StudyDiscipline?) -> Void
    ) {
        self.selectedDiscipline = selectedDiscipline
        self.countsByDiscipline = countsByDiscipline
        self.onSelect = onSelect
    }

    public var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: KataruSpacing.xs) {
                railPill(
                    title: "全分野",
                    symbol: "square.grid.2x2",
                    count: countsByDiscipline.values.reduce(0, +),
                    isSelected: selectedDiscipline == nil,
                    accent: palette.vermilion
                ) {
                    onSelect(nil)
                }

                ForEach(StudyDiscipline.allCases) { discipline in
                    railPill(
                        title: discipline.shortJapaneseTitle,
                        symbol: discipline.symbolName,
                        count: countsByDiscipline[discipline],
                        isSelected: selectedDiscipline == discipline,
                        accent: accentColor(for: discipline)
                    ) {
                        onSelect(selectedDiscipline == discipline ? nil : discipline)
                    }
                }
            }
            .padding(.horizontal, KataruSpacing.md)
            .padding(.vertical, 2)
        }
    }

    private func railPill(
        title: String,
        symbol: String,
        count: Int?,
        isSelected: Bool,
        accent: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: symbol)
                    .font(.system(size: 11.5, weight: .semibold))
                Text(title)
                    .font(KataruTypography.tagBadge())
                    .fontWeight(isSelected ? .bold : .medium)
                if let count, count > 0 {
                    Text("\(count)")
                        .font(KataruTypography.monoMetric(size: 10.5))
                        .opacity(0.85)
                }
            }
            .foregroundStyle(isSelected ? palette.onAccentInk : palette.inkSecondary)
            .padding(.horizontal, 11)
            .padding(.vertical, 6.5)
            .background(
                Capsule(style: .continuous)
                    .fill(isSelected ? accent : palette.surface)
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(isSelected ? accent : palette.hairline, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(TactilePressButtonStyle())
    }

    private func accentColor(for discipline: StudyDiscipline) -> Color {
        palette.color(for: discipline)
    }
}

/// 【职责说明】：iPad 三栏协同工作台（MarginNote × Bear 级統合盤）专用顶部控制栏，支持各栏显隐切换、内联工作区导航插槽、撤销重做与当前掌握状态展示。
/// 【设计模式】：工作台协调工具栏 (Workbench Toolbar) + 可选插槽组合 (Slot Composition)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)，通过泛型 `@ViewBuilder` 插槽保持向后兼容并杜绝悬浮遮挡。
public struct KataruThreePaneToolbarStrip<WorkspaceSwitcherSlot: View>: View {
    @Environment(\.kataruPalette) private var palette

    private let conceptTitle: String
    private let mastery: MasteryLevel
    private let showLibraryPane: Bool
    private let showInspectorPane: Bool
    private let canUndo: Bool
    private let canRedo: Bool
    private let onToggleLibraryPane: () -> Void
    private let onToggleInspectorPane: () -> Void
    private let onUndo: () -> Void
    private let onRedo: () -> Void
    private let onStartBlankLecture: () -> Void
    private let hasWorkspaceSwitcherSlot: Bool
    private let workspaceSwitcherSlot: WorkspaceSwitcherSlot

    /// 【业务意图】：初始化带工作区快速导航插槽的 iPad 三栏工作台顶部定制工具条，将「書斎ナビ」等内联入口与 Undo/Redo、朱印掌握徽章及演练按钮有序排布。
    /// 【边界条件】：兼容 Compact 与 Regular 宽度；`workspaceSwitcherSlot` 位于 `文献・タグ` 与撤销/重做按钮之间，按钮保持固定尺寸防止标题挤占。
    /// 【副作用说明】：纯视图值构造，无副作用。
    public init(
        conceptTitle: String,
        mastery: MasteryLevel,
        showLibraryPane: Bool,
        showInspectorPane: Bool,
        canUndo: Bool,
        canRedo: Bool,
        onToggleLibraryPane: @escaping () -> Void,
        onToggleInspectorPane: @escaping () -> Void,
        onUndo: @escaping () -> Void,
        onRedo: @escaping () -> Void,
        onStartBlankLecture: @escaping () -> Void,
        @ViewBuilder workspaceSwitcherSlot: () -> WorkspaceSwitcherSlot
    ) {
        self.conceptTitle = conceptTitle
        self.mastery = mastery
        self.showLibraryPane = showLibraryPane
        self.showInspectorPane = showInspectorPane
        self.canUndo = canUndo
        self.canRedo = canRedo
        self.onToggleLibraryPane = onToggleLibraryPane
        self.onToggleInspectorPane = onToggleInspectorPane
        self.onUndo = onUndo
        self.onRedo = onRedo
        self.onStartBlankLecture = onStartBlankLecture
        self.hasWorkspaceSwitcherSlot = true
        self.workspaceSwitcherSlot = workspaceSwitcherSlot()
    }

    fileprivate init(
        conceptTitle: String,
        mastery: MasteryLevel,
        showLibraryPane: Bool,
        showInspectorPane: Bool,
        canUndo: Bool,
        canRedo: Bool,
        onToggleLibraryPane: @escaping () -> Void,
        onToggleInspectorPane: @escaping () -> Void,
        onUndo: @escaping () -> Void,
        onRedo: @escaping () -> Void,
        onStartBlankLecture: @escaping () -> Void,
        emptySlot: WorkspaceSwitcherSlot
    ) {
        self.conceptTitle = conceptTitle
        self.mastery = mastery
        self.showLibraryPane = showLibraryPane
        self.showInspectorPane = showInspectorPane
        self.canUndo = canUndo
        self.canRedo = canRedo
        self.onToggleLibraryPane = onToggleLibraryPane
        self.onToggleInspectorPane = onToggleInspectorPane
        self.onUndo = onUndo
        self.onRedo = onRedo
        self.onStartBlankLecture = onStartBlankLecture
        self.hasWorkspaceSwitcherSlot = false
        self.workspaceSwitcherSlot = emptySlot
    }

    public var body: some View {
        HStack(spacing: KataruSpacing.sm) {
            paneToggleButton(
                title: "文献・タグ",
                systemName: "sidebar.left",
                isActive: showLibraryPane,
                action: onToggleLibraryPane
            )
            .fixedSize(horizontal: true, vertical: false)

            if hasWorkspaceSwitcherSlot {
                Divider()
                    .frame(height: 18)

                workspaceSwitcherSlot
                    .fixedSize(horizontal: true, vertical: false)
            }

            Divider()
                .frame(height: 18)

            HStack(spacing: 4) {
                Button(action: onUndo) {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(canUndo ? palette.inkPrimary : palette.inkTertiary)
                        .frame(width: 30, height: 30)
                        .background(RoundedRectangle(cornerRadius: 7).fill(palette.sunken))
                }
                .buttonStyle(.plain)
                .disabled(!canUndo)
                .accessibilityLabel("元に戻す")

                Button(action: onRedo) {
                    Image(systemName: "arrow.uturn.forward")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(canRedo ? palette.inkPrimary : palette.inkTertiary)
                        .frame(width: 30, height: 30)
                        .background(RoundedRectangle(cornerRadius: 7).fill(palette.sunken))
                }
                .buttonStyle(.plain)
                .disabled(!canRedo)
                .accessibilityLabel("やり直す")
            }
            .fixedSize(horizontal: true, vertical: false)

            Spacer(minLength: 6)

            Text(conceptTitle)
                .font(KataruTypography.cardHeadline(scale: 0.95))
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)
                .truncationMode(.tail)
                .layoutPriority(-1)

            MasteryStampView(mastery: mastery, style: .compactPill)
                .fixedSize(horizontal: true, vertical: false)

            Spacer(minLength: 6)

            Button(action: onStartBlankLecture) {
                HStack(spacing: 5) {
                    Image(systemName: "mic.fill")
                        .font(.system(size: 11.5, weight: .bold))
                    Text("60秒口述")
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundStyle(palette.onAccentInk)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(Capsule(style: .continuous).fill(palette.vermilion))
            }
            .buttonStyle(TactilePressButtonStyle())
            .fixedSize(horizontal: true, vertical: false)

            paneToggleButton(
                title: "三眼インスペクタ",
                systemName: "sidebar.right",
                isActive: showInspectorPane,
                action: onToggleInspectorPane
            )
            .fixedSize(horizontal: true, vertical: false)
        }
        .padding(.horizontal, KataruSpacing.md)
        .padding(.vertical, KataruSpacing.xs)
        .background(
            palette.surfaceElevated
                .overlay(alignment: .bottom) {
                    Rectangle().fill(palette.hairline).frame(height: 0.9)
                }
        )
    }

    private func paneToggleButton(
        title: String,
        systemName: String,
        isActive: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: systemName)
                    .font(.system(size: 13, weight: .semibold))
                Text(title)
                    .font(.system(size: 11.5, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(isActive ? palette.indigo : palette.inkSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                    .fill(isActive ? palette.indigoSoft : palette.sunken)
                    .overlay(
                        RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                            .strokeBorder(isActive ? palette.indigo.opacity(0.45) : palette.hairline, lineWidth: 0.9)
                    )
            )
        }
        .buttonStyle(TactilePressButtonStyle())
    }
}

public extension KataruThreePaneToolbarStrip where WorkspaceSwitcherSlot == EmptyView {
    /// 【业务意图】：向后兼容无工作区切换插槽的标准 iPad 三栏工作台顶部定制工具条初始化器。
    /// 【边界条件】：默认不渲染额外切换按钮与冗余分隔线，保持原有 11 参数公开契约不变。
    /// 【副作用说明】：纯视图值构造，无副作用。
    init(
        conceptTitle: String,
        mastery: MasteryLevel,
        showLibraryPane: Bool,
        showInspectorPane: Bool,
        canUndo: Bool,
        canRedo: Bool,
        onToggleLibraryPane: @escaping () -> Void,
        onToggleInspectorPane: @escaping () -> Void,
        onUndo: @escaping () -> Void,
        onRedo: @escaping () -> Void,
        onStartBlankLecture: @escaping () -> Void
    ) {
        self.init(
            conceptTitle: conceptTitle,
            mastery: mastery,
            showLibraryPane: showLibraryPane,
            showInspectorPane: showInspectorPane,
            canUndo: canUndo,
            canRedo: canRedo,
            onToggleLibraryPane: onToggleLibraryPane,
            onToggleInspectorPane: onToggleInspectorPane,
            onUndo: onUndo,
            onRedo: onRedo,
            onStartBlankLecture: onStartBlankLecture,
            emptySlot: EmptyView()
        )
    }
}
