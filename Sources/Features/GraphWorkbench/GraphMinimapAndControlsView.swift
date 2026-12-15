import SwiftUI

/// 【职责说明】：2D 概念图解盘顶部极简浮条（专题卡组切换、拓扑健康诊断胶囊与三态自动排版算法切换器）。
/// 【设计模式】：复合悬浮控制栏 (Floating Header Strip)。
/// 【设计原则】：遵循单一职责原则(SRP)、自适应宽度响应式排版与全语义调色板约束。
public struct GraphTopFloatingBar: View {
    @Environment(\.kataruPalette) private var palette

    private let decks: [StudyDeck]
    private let activeDeck: StudyDeck?
    private let activeLayoutMode: GraphLayoutMode
    private let topologyReport: DetailedGraphTopologyReport?
    private let heatmapReport: BlindSpotHeatmapReport?
    private let isHeatmapEnabled: Bool
    private let availableWidth: CGFloat

    private let onSelectDeck: (StudyDeck) -> Void
    private let onSelectLayoutMode: (GraphLayoutMode) -> Void
    private let onTapTopologyHealth: () -> Void

    /// 初始化图谱顶部极简悬浮控制条。
    ///
    /// 【业务意图】：集约呈现专题切换、有向无环拓扑健康状态与力学/层次/放射三大布局模式切换。
    /// 【边界条件】：在窄屏 iPhone 上自动切换为紧凑横向滚动胶囊轨道，保证零截断与零重叠。
    /// 【副作用说明】：纯视图渲染，操作仅触发外部回调。
    public init(
        decks: [StudyDeck],
        activeDeck: StudyDeck?,
        activeLayoutMode: GraphLayoutMode,
        topologyReport: DetailedGraphTopologyReport?,
        heatmapReport: BlindSpotHeatmapReport?,
        isHeatmapEnabled: Bool,
        availableWidth: CGFloat,
        onSelectDeck: @escaping (StudyDeck) -> Void,
        onSelectLayoutMode: @escaping (GraphLayoutMode) -> Void,
        onTapTopologyHealth: @escaping () -> Void
    ) {
        self.decks = decks
        self.activeDeck = activeDeck
        self.activeLayoutMode = activeLayoutMode
        self.topologyReport = topologyReport
        self.heatmapReport = heatmapReport
        self.isHeatmapEnabled = isHeatmapEnabled
        self.availableWidth = availableWidth
        self.onSelectDeck = onSelectDeck
        self.onSelectLayoutMode = onSelectLayoutMode
        self.onTapTopologyHealth = onTapTopologyHealth
    }

    public var body: some View {
        let isCompact = availableWidth < 680

        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: KataruSpacing.xs) {
                deckSwitcherMenu
                topologyHealthCapsule
                layoutModeSwitcher(compact: isCompact)
            }
            .padding(.horizontal, isCompact ? 12 : 18)
            .padding(.vertical, 6)
        }
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
    }

    // MARK: - 1. 当前专题切换胶囊

    private var deckSwitcherMenu: some View {
        Menu {
            ForEach(decks) { deck in
                Button {
                    onSelectDeck(deck)
                } label: {
                    Label {
                        Text(deck.title)
                    } icon: {
                        Image(systemName: deck.id == activeDeck?.id ? "checkmark.circle.fill" : deck.discipline.symbolName)
                    }
                }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: activeDeck?.discipline.symbolName ?? "point.3.connected.trianglepath.dotted")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(activeDeck.map { palette.color(for: $0.discipline) } ?? palette.indigo)

                Text(activeDeck?.discipline.shortJapaneseTitle ?? "図解盤")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(1)

                Image(systemName: "chevron.down")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(palette.inkTertiary)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 7)
            .background(floatingPillBackground(borderColor: palette.hairline))
        }
        .accessibilityLabel("学習テーマを切り替え")
    }

    // MARK: - 2. 拓扑健康状态胶囊

    private var topologyHealthCapsule: some View {
        let hasCycle = topologyReport?.summary.hasCycle ?? false
        let isolatedCount = topologyReport?.summary.isolatedNodeIds.count ?? 0
        let cycleCount = topologyReport?.elementaryCycles.count ?? 0
        let flaggedCount = heatmapReport?.flaggedNodeCount ?? 0

        let statusText: String
        let iconName: String
        let tone: Color
        let softBg: Color

        if hasCycle {
            statusText = cycleCount > 0 ? "循環論証を検出 (\(cycleCount))" : "循環論証を検出"
            iconName = "exclamationmark.triangle.fill"
            tone = palette.crimsonReadable
            softBg = palette.crimsonSoft
        } else if isolatedCount > 0 {
            statusText = "無閉路・孤立\(isolatedCount)件"
            iconName = "circle.dashed"
            tone = palette.ochreReadable
            softBg = palette.ochreSoft
        } else {
            statusText = "有向無閉路・完全"
            iconName = "checkmark.seal.fill"
            tone = palette.evergreenReadable
            softBg = palette.evergreenSoft
        }

        return Button(action: onTapTopologyHealth) {
            HStack(spacing: 5) {
                Image(systemName: iconName)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(tone)

                HStack(spacing: 0) {
                    Text(statusText)
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(tone)
                        .lineLimit(1)

                    if isHeatmapEnabled && flaggedCount > 0 {
                        Text("・盲点\(flaggedCount)")
                            .font(KataruTypography.monoMetric(size: 10.5))
                            .foregroundStyle(palette.crimsonReadable)
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                Capsule(style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        Capsule(style: .continuous)
                            .fill(softBg.opacity(0.82))
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(tone.opacity(0.42), lineWidth: 1.0)
                    )
            )
            .shadow(color: palette.shadowColor, radius: 8, x: 0, y: 3)
        }
        .buttonStyle(TactilePressButtonStyle())
        .accessibilityLabel("トポロジー健全性と盲点診断を開く")
    }

    // MARK: - 3. 布局模式切换胶囊

    private func layoutModeSwitcher(compact: Bool) -> some View {
        Group {
            if compact {
                Menu {
                    ForEach(GraphLayoutMode.allCases) { mode in
                        Button {
                            onSelectLayoutMode(mode)
                        } label: {
                            Label(
                                mode.japaneseTitle,
                                systemImage: activeLayoutMode == mode ? "checkmark" : mode.symbolName
                            )
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: activeLayoutMode.symbolName)
                            .font(.system(size: 11, weight: .semibold))
                        Text(compactLayoutTitle(activeLayoutMode))
                            .font(.system(size: 11.5, weight: .bold))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundStyle(palette.onAccentInk)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Capsule(style: .continuous).fill(palette.indigo))
                }
            } else {
                HStack(spacing: 2) {
                    ForEach(GraphLayoutMode.allCases) { mode in
                        let isSelected = (activeLayoutMode == mode)
                        Button {
                            onSelectLayoutMode(mode)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: mode.symbolName)
                                    .font(.system(size: 10.5, weight: .semibold))
                                Text(mode.japaneseTitle)
                                    .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                                    .lineLimit(1)
                            }
                            .foregroundStyle(isSelected ? palette.onAccentInk : palette.inkSecondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5.5)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(isSelected ? palette.indigo : Color.clear)
                            )
                        }
                        .buttonStyle(TactilePressButtonStyle(pressedScale: 0.95))
                    }
                }
                .padding(3)
                .background(floatingPillBackground(borderColor: palette.hairline))
            }
        }
    }

    private func compactLayoutTitle(_ mode: GraphLayoutMode) -> String {
        switch mode {
        case .forceDirected: return "力学"
        case .hierarchicalCausal: return "階層"
        case .radialMindMap: return "放射"
        }
    }

    private func floatingPillBackground(borderColor: Color) -> some View {
        Capsule(style: .continuous)
            .fill(.ultraThinMaterial)
            .overlay(
                Capsule(style: .continuous)
                    .fill(palette.surfaceElevated.opacity(palette.isDark ? 0.78 : 0.86))
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(borderColor, lineWidth: 0.95)
            )
            .shadow(color: palette.shadowColor, radius: 10, x: 0, y: 4)
    }
}

/// 【职责说明】：右下角实时交互式图谱缩略小地图 HUD（反映全量卡片分布、盲点红点与当前视口取景框，支持点击/拖拽瞬移）。
/// 【设计模式】：观察投影导览组件 (Minimap Projection HUD)。
/// 【设计原则】：遵循单一职责原则(SRP)与数学解耦原则（投影全由 `ViewportTransformEngine` 计算）。
public struct GraphMinimapHUDView: View {
    @Environment(\.kataruPalette) private var palette

    private let geometry: MinimapGeometry
    private let viewport: ViewportState
    private let isHeatmapEnabled: Bool
    private let isCollapsed: Bool
    private let onToggleCollapsed: () -> Void
    private let onNavigatePoint: (CGPoint, MinimapGeometry) -> Void
    private let onZoomStep: (Double) -> Void
    private let onFitAll: () -> Void

    /// 初始化右下角实时缩略小地图 HUD。
    ///
    /// 【业务意图】：帮助学习者在大图谱缩放查看细节时始终掌握全局方位，并可一键拖拽导航或微调缩放倍率。
    /// 【边界条件】：在紧凑屏上支持一键折叠为精简缩放倍率药丸，避免挤占构图空间。
    /// 【副作用说明】：在画布内点击/拖拽调用 `onNavigatePoint` 移动主视口中心。
    public init(
        geometry: MinimapGeometry,
        viewport: ViewportState,
        isHeatmapEnabled: Bool,
        isCollapsed: Bool,
        onToggleCollapsed: @escaping () -> Void,
        onNavigatePoint: @escaping (CGPoint, MinimapGeometry) -> Void,
        onZoomStep: @escaping (Double) -> Void,
        onFitAll: @escaping () -> Void
    ) {
        self.geometry = geometry
        self.viewport = viewport
        self.isHeatmapEnabled = isHeatmapEnabled
        self.isCollapsed = isCollapsed
        self.onToggleCollapsed = onToggleCollapsed
        self.onNavigatePoint = onNavigatePoint
        self.onZoomStep = onZoomStep
        self.onFitAll = onFitAll
    }

    public var body: some View {
        VStack(alignment: .trailing, spacing: 5) {
            if !isCollapsed {
                minimapCanvasBody
                    .transition(.scale(scale: 0.92, anchor: .bottomTrailing).combined(with: .opacity))
            }

            zoomAndCollapseFooterBar
        }
    }

    private var minimapCanvasBody: some View {
        let size = geometry.minimapSize.cgSize
        return ZStack(alignment: .topLeading) {
            Canvas { context, canvasSize in
                // 小地图背景细框线
                let bgRect = CGRect(origin: .zero, size: canvasSize)
                context.fill(Path(roundedRect: bgRect, cornerRadius: 10), with: .color(palette.sunken.opacity(0.65)))

                // 渲染微缩节点矩形
                for proj in geometry.nodeProjections {
                    let nodeRect = proj.rect.cgRect
                    let baseColor = palette.color(for: proj.masteryLevel)
                    let nodeColor: Color = (isHeatmapEnabled && proj.hasBlindSpotWarning) ? palette.crimson : baseColor

                    let nodePath = Path(roundedRect: nodeRect, cornerRadius: 2)
                    context.fill(nodePath, with: .color(nodeColor.opacity(proj.isSelected ? 1.0 : 0.78)))
                    if proj.isSelected {
                        context.stroke(nodePath, with: .color(palette.inkPrimary), lineWidth: 1.2)
                    }
                }

                // 渲染当前视口取景框
                let vpRect = geometry.viewportIndicatorRect.cgRect
                let vpPath = Path(roundedRect: vpRect, cornerRadius: 3)
                let vpTone = geometry.isViewportPartiallyOutsideBounds ? palette.vermilion : palette.indigo
                context.fill(vpPath, with: .color(vpTone.opacity(palette.isDark ? 0.22 : 0.14)))
                context.stroke(vpPath, with: .color(vpTone), lineWidth: 1.5)
            }
            .frame(width: size.width, height: size.height)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        onNavigatePoint(value.location, geometry)
                    }
            )

            // 右上角微缩折起开关
            HStack {
                Text(viewport.semanticLOD.japaneseLabel)
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundStyle(palette.inkSecondary)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Capsule(style: .continuous).fill(palette.surface.opacity(0.85)))

                Spacer()

                Button(action: onToggleCollapsed) {
                    Image(systemName: "chevron.down.circle.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(palette.inkSecondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("ミニマップを折りたたむ")
            }
            .padding(5)
            .frame(width: size.width)
        }
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(palette.surfaceElevated.opacity(palette.isDark ? 0.76 : 0.86))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 1.0)
                )
        )
        .shadow(color: palette.shadowColor, radius: 10, x: 0, y: 4)
    }

    private var zoomAndCollapseFooterBar: some View {
        HStack(spacing: 4) {
            Button {
                onZoomStep(0.82)
            } label: {
                Image(systemName: "minus")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(palette.inkSecondary)
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("縮小")

            Button(action: onFitAll) {
                Text(viewport.formattedZoomPercentage)
                    .font(KataruTypography.monoMetric(size: 11))
                    .foregroundStyle(palette.inkPrimary)
                    .padding(.horizontal, 5)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("倍率 \(viewport.formattedZoomPercentage)、タップで全体表示")

            Button {
                onZoomStep(1.22)
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(palette.inkSecondary)
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("拡大")

            if isCollapsed {
                Divider()
                    .frame(height: 14)

                Button(action: onToggleCollapsed) {
                    Image(systemName: "map.fill")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(palette.indigo)
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("ミニマップを開く")
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(
            Capsule(style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    Capsule(style: .continuous)
                        .fill(palette.surfaceElevated.opacity(palette.isDark ? 0.80 : 0.88))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 0.95)
                )
        )
        .shadow(color: palette.shadowColor, radius: 8, x: 0, y: 3)
    }
}

/// 【职责说明】：图解盘底部居中悬浮胶囊操作工具条（Undo / Redo、全体表示、新建关系线、盲点热力图、手绘墨迹、新建概念）。
/// 【设计模式】：复合悬浮动作胶囊条 (Floating Action Capsule)。
/// 【设计原则】：遵循单一职责原则(SRP)、触控热区可达性规范及反系统默认灰白红线。
public struct GraphBottomFloatingToolbar: View {
    @Environment(\.kataruPalette) private var palette

    private let canUndo: Bool
    private let canRedo: Bool
    private let isHeatmapEnabled: Bool
    private let isInkEnabled: Bool
    private let isConnectMode: Bool
    private let availableWidth: CGFloat

    private let onUndo: () -> Void
    private let onRedo: () -> Void
    private let onFitAll: () -> Void
    private let onCreateEdge: () -> Void
    private let onToggleHeatmap: () -> Void
    private let onToggleInk: () -> Void
    private let onCreateNode: () -> Void

    /// 初始化图解盘底部居中悬浮工具胶囊。
    ///
    /// 【业务意图】：将图谱最高频操作集中置于单手/触控笔最易触达的底部浮动胶囊中。
    /// 【边界条件】：窄屏（`< 560pt`）时自动精简文字保持等宽紧凑按钮不折行溢出。
    /// 【副作用说明】：纯视图渲染，操作转发给工作台协调器与命令栈。
    public init(
        canUndo: Bool,
        canRedo: Bool,
        isHeatmapEnabled: Bool,
        isInkEnabled: Bool,
        isConnectMode: Bool,
        availableWidth: CGFloat,
        onUndo: @escaping () -> Void,
        onRedo: @escaping () -> Void,
        onFitAll: @escaping () -> Void,
        onCreateEdge: @escaping () -> Void,
        onToggleHeatmap: @escaping () -> Void,
        onToggleInk: @escaping () -> Void,
        onCreateNode: @escaping () -> Void
    ) {
        self.canUndo = canUndo
        self.canRedo = canRedo
        self.isHeatmapEnabled = isHeatmapEnabled
        self.isInkEnabled = isInkEnabled
        self.isConnectMode = isConnectMode
        self.availableWidth = availableWidth
        self.onUndo = onUndo
        self.onRedo = onRedo
        self.onFitAll = onFitAll
        self.onCreateEdge = onCreateEdge
        self.onToggleHeatmap = onToggleHeatmap
        self.onToggleInk = onToggleInk
        self.onCreateNode = onCreateNode
    }

    public var body: some View {
        let isCompact = availableWidth < 580

        HStack(spacing: isCompact ? 3 : 5) {
            // Undo / Redo 组
            HStack(spacing: 2) {
                toolbarIconButton(
                    systemName: "arrow.uturn.backward",
                    accessibilityText: "元に戻す",
                    isEnabled: canUndo,
                    action: onUndo
                )
                toolbarIconButton(
                    systemName: "arrow.uturn.forward",
                    accessibilityText: "やり直す",
                    isEnabled: canRedo,
                    action: onRedo
                )
            }

            Divider()
                .frame(height: 18)

            // 缩放还原「全体表示」
            toolbarPillButton(
                title: "全体表示",
                systemName: "viewfinder",
                isActive: false,
                activeColor: palette.indigo,
                compact: isCompact,
                action: onFitAll
            )

            // 新建连线「関係線」
            toolbarPillButton(
                title: "関係線",
                systemName: "point.topleft.down.curvedto.point.bottomright.up",
                isActive: isConnectMode,
                activeColor: palette.vermilion,
                compact: isCompact,
                action: onCreateEdge
            )

            // 盲点ヒートマップ开关
            toolbarPillButton(
                title: "盲点ヒート",
                systemName: isHeatmapEnabled ? "flame.fill" : "flame",
                isActive: isHeatmapEnabled,
                activeColor: palette.crimsonReadable,
                compact: isCompact,
                action: onToggleHeatmap
            )

            // PencilKit 手绘墨迹开关
            toolbarPillButton(
                title: "手書き墨",
                systemName: isInkEnabled ? "pencil.tip.crop.circle.fill" : "pencil.tip.crop.circle",
                isActive: isInkEnabled,
                activeColor: palette.indigo,
                compact: isCompact,
                action: onToggleInk
            )

            // 追加概念卡片
            if !isCompact {
                Divider()
                    .frame(height: 18)
            }

            toolbarIconButton(
                systemName: "plus.rectangle.on.rectangle",
                accessibilityText: "新しい概念カードを図解に追加",
                isEnabled: true,
                tint: palette.vermilion,
                action: onCreateNode
            )
        }
        .padding(.horizontal, isCompact ? 8 : 12)
        .padding(.vertical, 6)
        .background(
            Capsule(style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    Capsule(style: .continuous)
                        .fill(palette.surfaceElevated.opacity(palette.isDark ? 0.80 : 0.88))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 1.0)
                )
        )
        .shadow(color: palette.shadowColor.opacity(1.2), radius: 14, x: 0, y: 6)
    }

    private func toolbarIconButton(
        systemName: String,
        accessibilityText: String,
        isEnabled: Bool,
        tint: Color? = nil,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(isEnabled ? (tint ?? palette.inkPrimary) : palette.inkTertiary.opacity(0.6))
                .frame(width: 32, height: 32)
                .background(
                    Circle()
                        .fill(isEnabled ? palette.sunken.opacity(0.7) : Color.clear)
                )
        }
        .buttonStyle(TactilePressButtonStyle())
        .disabled(!isEnabled)
        .accessibilityLabel(accessibilityText)
    }

    private func toolbarPillButton(
        title: String,
        systemName: String,
        isActive: Bool,
        activeColor: Color,
        compact: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: compact ? 3 : 5) {
                Image(systemName: systemName)
                    .font(.system(size: compact ? 12 : 12.5, weight: .semibold))
                if !compact || isActive {
                    Text(compact ? shortTitle(title) : title)
                        .font(.system(size: compact ? 10.5 : 11.5, weight: isActive ? .bold : .semibold))
                        .lineLimit(1)
                }
            }
            .foregroundStyle(isActive ? activeColor : palette.inkPrimary)
            .padding(.horizontal, compact ? 8 : 10)
            .padding(.vertical, 6.5)
            .background(
                Capsule(style: .continuous)
                    .fill(isActive ? activeColor.opacity(palette.isDark ? 0.22 : 0.13) : palette.sunken.opacity(0.65))
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(isActive ? activeColor.opacity(0.5) : palette.hairline, lineWidth: 0.9)
                    )
            )
        }
        .buttonStyle(TactilePressButtonStyle())
        .accessibilityLabel(title)
    }

    private func shortTitle(_ full: String) -> String {
        switch full {
        case "全体表示": return "全体"
        case "関係線": return "接続"
        case "盲点ヒート": return "盲点"
        case "手書き墨": return "手書き"
        default: return full
        }
    }
}
