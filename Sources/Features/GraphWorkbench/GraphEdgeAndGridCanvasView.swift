import SwiftUI

/// 【职责说明】：渲染 2D 概念图谱底层建筑感网格（随视口缩放自适应步距的点阵与十字基准点）。
/// 【设计模式】：无状态画布层组件 (Stateless Canvas Layer)。
/// 【设计原则】：遵循单一职责原则(SRP)与双模式适配原则，所有墨点均取自 `KataruPalette`。
public struct GraphWorldGridCanvas: View {
    @Environment(\.kataruPalette) private var palette
    private let viewport: ViewportState

    /// 初始化世界坐标系点阵背景画布。
    ///
    /// 【业务意图】：提供细腻的建筑草图纸面定位感，让用户平移和缩放时具有明确空间参照。
    /// 【边界条件】：在低倍率全景俯瞰下自动倍增点阵步距（48pt → 96pt → 192pt），防止点阵密集糊屏。
    /// 【副作用说明】：纯 `Canvas` 绘制，无状态变更。
    public init(viewport: ViewportState) {
        self.viewport = viewport
    }

    public var body: some View {
        Canvas(rendersAsynchronously: false) { context, size in
            guard size.width > 8 && size.height > 8 else { return }
            let transform = viewport.worldToScreenTransform
            let inverse = viewport.screenToWorldTransform

            let topLeftWorld = inverse.apply(to: GraphPoint2D.zero)
            let bottomRightWorld = inverse.apply(to: GraphPoint2D(x: Double(size.width), y: Double(size.height)))

            // 根据缩放倍率自适应挑选格子间距，使屏幕上相邻点始终保持约 26pt ~ 64pt 呼吸间距
            let rawStep: Double
            if viewport.scale < 0.36 {
                rawStep = 144.0
            } else if viewport.scale < 0.72 {
                rawStep = 72.0
            } else {
                rawStep = 36.0
            }

            let startX = floor(topLeftWorld.x / rawStep) * rawStep
            let endX = ceil(bottomRightWorld.x / rawStep) * rawStep
            let startY = floor(topLeftWorld.y / rawStep) * rawStep
            let endY = ceil(bottomRightWorld.y / rawStep) * rawStep

            let dotColor = palette.inkTertiary.opacity(palette.isDark ? 0.24 : 0.28)
            let majorCrossColor = palette.hairline.opacity(palette.isDark ? 0.65 : 0.85)
            let majorMultiplier = 4
            let dotRadius: CGFloat = viewport.scale < 0.5 ? 0.9 : 1.15

            // 限制最大循环步数，防止极端状态卡顿
            let maxStepsX = 90
            let maxStepsY = 90
            var stepXCount = 0

            var wx = startX
            while wx <= endX && stepXCount < maxStepsX {
                let gridIndexX = Int((wx / rawStep).rounded())
                var wy = startY
                var stepYCount = 0

                while wy <= endY && stepYCount < maxStepsY {
                    let gridIndexY = Int((wy / rawStep).rounded())
                    let screenPt = transform.apply(to: GraphPoint2D(x: wx, y: wy))

                    if gridIndexX % majorMultiplier == 0 && gridIndexY % majorMultiplier == 0 {
                        let arm: CGFloat = 3.2
                        var cross = Path()
                        cross.move(to: CGPoint(x: screenPt.x - arm, y: screenPt.y))
                        cross.addLine(to: CGPoint(x: screenPt.x + arm, y: screenPt.y))
                        cross.move(to: CGPoint(x: screenPt.x, y: screenPt.y - arm))
                        cross.addLine(to: CGPoint(x: screenPt.x, y: screenPt.y + arm))
                        context.stroke(cross, with: .color(majorCrossColor), lineWidth: 0.9)
                    } else {
                        let dotRect = CGRect(
                            x: screenPt.x - dotRadius,
                            y: screenPt.y - dotRadius,
                            width: dotRadius * 2,
                            height: dotRadius * 2
                        )
                        context.fill(Path(ellipseIn: dotRect), with: .color(dotColor))
                    }

                    wy += rawStep
                    stepYCount += 1
                }
                wx += rawStep
                stepXCount += 1
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// 【职责说明】：渲染主题分组边框（Group Cluster Envelopes）与高斯核密度盲点热力场底层光晕。
/// 【设计模式】：多层语义叠加画布层 (Thermal & Envelope Canvas Layer)。
/// 【设计原则】：遵循单一职责原则(SRP)与 MarginNote 区域视觉分组原则。
public struct GraphThermalAndGroupLayerCanvas: View {
    @Environment(\.kataruPalette) private var palette
    private let viewport: ViewportState
    private let groupEnvelopes: [GroupClusterEnvelope]
    private let showGroupEnvelopes: Bool
    private let isHeatmapEnabled: Bool
    private let thermalGrid: ThermalContourGrid?
    private let heatmapReport: BlindSpotHeatmapReport?
    private let nodes: [GraphNode]

    /// 初始化分组包络与盲点热力场画布层。
    ///
    /// 【业务意图】：在卡片下方展示清爽的章节虚线包络框，并在开启盲点模式时绘制柔和的朱紅/黄土警戒热力雾。
    /// 【边界条件】：未开启对应图层或采样数据为空时安全跳过对应绘制分支。
    /// 【副作用说明】：纯声明式绘图，无副作用。
    public init(
        viewport: ViewportState,
        groupEnvelopes: [GroupClusterEnvelope],
        showGroupEnvelopes: Bool,
        isHeatmapEnabled: Bool,
        thermalGrid: ThermalContourGrid?,
        heatmapReport: BlindSpotHeatmapReport?,
        nodes: [GraphNode]
    ) {
        self.viewport = viewport
        self.groupEnvelopes = groupEnvelopes
        self.showGroupEnvelopes = showGroupEnvelopes
        self.isHeatmapEnabled = isHeatmapEnabled
        self.thermalGrid = thermalGrid
        self.heatmapReport = heatmapReport
        self.nodes = nodes
    }

    public var body: some View {
        Canvas(rendersAsynchronously: false) { context, size in
            guard size.width > 8 && size.height > 8 else { return }
            let transform = viewport.worldToScreenTransform

            // 1. 章节主题分组和纸边框
            if showGroupEnvelopes && !groupEnvelopes.isEmpty {
                drawGroupEnvelopes(in: &context, transform: transform)
            }

            // 2. 连续高斯热力场底晕 + 高危节点柔光环
            if isHeatmapEnabled {
                drawThermalContourField(in: &context, transform: transform)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func drawGroupEnvelopes(
        in context: inout GraphicsContext,
        transform: AffineTransform2D
    ) {
        for (index, envelope) in groupEnvelopes.enumerated() {
            let screenRect = transform.apply(to: envelope.boundingRect).cgRect
            guard screenRect.width > 20 && screenRect.height > 20 else { continue }

            let tone = envelopeTone(at: index, averageMastery: envelope.averageMasteryRaw)
            let cornerRadius = max(10, min(24, 18.0 * CGFloat(viewport.scale)))
            let rounded = Path(roundedRect: screenRect, cornerRadius: cornerRadius)

            context.fill(
                rounded,
                with: .color(tone.opacity(palette.isDark ? 0.065 : 0.048))
            )
            context.stroke(
                rounded,
                with: .color(tone.opacity(palette.isDark ? 0.34 : 0.28)),
                style: StrokeStyle(lineWidth: 1.1, dash: [6, 5])
            )

            // 在上边框线居中悬浮渲染章节小标题胶囊（不与内部子卡片遮挡）
            if screenRect.width >= 68 {
                let badgeText = context.resolve(
                    Text(envelope.groupLabel)
                        .font(.system(size: max(9.5, min(11.5, 11 * max(0.75, CGFloat(viewport.scale)))), weight: .bold))
                        .foregroundStyle(tone)
                )
                let measured = badgeText.measure(in: CGSize(width: 220, height: 24))
                let pillWidth = measured.width + 14
                let pillHeight = measured.height + 6
                let pillX = max(screenRect.minX + 10, screenRect.midX - pillWidth * 0.5)
                let pillRect = CGRect(
                    x: pillX,
                    y: screenRect.minY - pillHeight * 0.5,
                    width: pillWidth,
                    height: pillHeight
                )
                let pillPath = Path(roundedRect: pillRect, cornerRadius: 999)
                context.fill(pillPath, with: .color(palette.surfaceElevated.opacity(0.96)))
                context.stroke(pillPath, with: .color(tone.opacity(0.45)), lineWidth: 0.85)
                context.draw(
                    badgeText,
                    at: CGPoint(x: pillRect.midX, y: pillRect.midY),
                    anchor: .center
                )
            }
        }
    }

    private func drawThermalContourField(
        in context: inout GraphicsContext,
        transform: AffineTransform2D
    ) {
        if let grid = thermalGrid, !grid.samples.isEmpty {
            let cellW = (grid.worldBounds.width / Double(max(1, grid.columns))) * viewport.scale
            let cellH = (grid.worldBounds.height / Double(max(1, grid.rows))) * viewport.scale
            let blobRadius = max(16.0, hypot(cellW, cellH) * 0.78)

            for sample in grid.samples where sample.normalizedIntensity >= 0.34 {
                let center = transform.apply(to: sample.worldPoint).cgPoint
                let heatColor = sample.normalizedIntensity >= 0.56 ? palette.crimson : palette.ochre
                let alpha = min(0.11, sample.normalizedIntensity * (palette.isDark ? 0.13 : 0.10))
                let gradient = Gradient(colors: [
                    heatColor.opacity(alpha),
                    heatColor.opacity(alpha * 0.35),
                    heatColor.opacity(0.0)
                ])
                context.fill(
                    Path(ellipseIn: CGRect(
                        x: center.x - blobRadius,
                        y: center.y - blobRadius,
                        width: blobRadius * 2,
                        height: blobRadius * 2
                    )),
                    with: .radialGradient(
                        gradient,
                        center: center,
                        startRadius: 2,
                        endRadius: blobRadius
                    )
                )
            }
        }

        // 为直接受上下游波及的高危卡片描画柔和警戒辐射环
        if let report = heatmapReport {
            for node in nodes {
                guard let heat = report.nodeHeats[node.id], heat.shouldFlagBlindSpotWarning else { continue }
                let screenBox = transform.apply(to: node.boundingRect).cgRect
                let expanded = screenBox.insetBy(dx: -8 * CGFloat(viewport.scale), dy: -8 * CGFloat(viewport.scale))
                let ringColor = heat.severityTier == .criticalBlindSpot ? palette.crimson : palette.ochre
                let ringPath = Path(roundedRect: expanded, cornerRadius: max(8, 16 * CGFloat(viewport.scale)))
                context.stroke(
                    ringPath,
                    with: .color(ringColor.opacity(palette.isDark ? 0.38 : 0.28)),
                    style: StrokeStyle(lineWidth: 1.8, dash: [4, 4])
                )
            }
        }
    }

    private func envelopeTone(at index: Int, averageMastery: Double) -> Color {
        if averageMastery >= 2.1 {
            return palette.evergreenReadable
        }
        switch index % 3 {
        case 0: return palette.indigoReadable
        case 1: return palette.ochreReadable
        default: return palette.vermilionReadable
        }
    }
}

/// 【职责说明】：渲染 2D 概念图谱的全部专业贝塞尔有向边、尾端装饰符号、箭头、日文关系胶囊、拖拽磁吸线与框选框。
/// 【设计模式】：高性能矢量绘制引擎视图 (Vector Edge Canvas)。
/// 【设计原则】：遵循单一职责原则(SRP)与计算/渲染分离原则（全部曲线几何预解算自 `BezierEdgeRouter`）。
public struct GraphBezierEdgesCanvas: View {
    @Environment(\.kataruPalette) private var palette

    private let routedEdges: [RoutedGraphEdge]
    private let nodes: [GraphNode]
    private let edgeRouter: BezierEdgeRouter
    private let viewport: ViewportState
    private let selectedEdgeId: UUID?
    private let highlightedEdgeIds: Set<UUID>
    private let hasActiveHighlightContext: Bool
    private let cyclicEdgeIds: Set<UUID>
    private let isHeatmapEnabled: Bool
    private let heatmapReport: BlindSpotHeatmapReport?
    private let showEdgeLabels: Bool
    private let snapGuides: [MagneticSnapGuide]
    private let pendingEdgeSourcePointWorld: GraphPoint2D?
    private let liveEdgeTargetPointWorld: GraphPoint2D?
    private let marqueeScreenRect: CGRect?

    /// 初始化贝塞尔有向连线及辅助导引线渲染画布。
    ///
    /// 【业务意图】：以 120Hz 高精度渲染每条因果、前提、比喻、反例与构成连线及其日语语义徽标。
    /// 【边界条件】：所有参数均可为空集合，零图谱边时仅检查是否绘制磁吸线或框选框。
    /// 【副作用说明】：纯声明式绘图，无状态变异。
    public init(
        routedEdges: [RoutedGraphEdge],
        nodes: [GraphNode] = [],
        edgeRouter: BezierEdgeRouter,
        viewport: ViewportState,
        selectedEdgeId: UUID?,
        highlightedEdgeIds: Set<UUID>,
        hasActiveHighlightContext: Bool,
        cyclicEdgeIds: Set<UUID>,
        isHeatmapEnabled: Bool,
        heatmapReport: BlindSpotHeatmapReport?,
        showEdgeLabels: Bool,
        snapGuides: [MagneticSnapGuide],
        pendingEdgeSourcePointWorld: GraphPoint2D?,
        liveEdgeTargetPointWorld: GraphPoint2D?,
        marqueeScreenRect: CGRect?
    ) {
        self.routedEdges = routedEdges
        self.nodes = nodes
        self.edgeRouter = edgeRouter
        self.viewport = viewport
        self.selectedEdgeId = selectedEdgeId
        self.highlightedEdgeIds = highlightedEdgeIds
        self.hasActiveHighlightContext = hasActiveHighlightContext
        self.cyclicEdgeIds = cyclicEdgeIds
        self.isHeatmapEnabled = isHeatmapEnabled
        self.heatmapReport = heatmapReport
        self.showEdgeLabels = showEdgeLabels
        self.snapGuides = snapGuides
        self.pendingEdgeSourcePointWorld = pendingEdgeSourcePointWorld
        self.liveEdgeTargetPointWorld = liveEdgeTargetPointWorld
        self.marqueeScreenRect = marqueeScreenRect
    }

    public var body: some View {
        Canvas(rendersAsynchronously: false) { context, size in
            guard size.width > 8 && size.height > 8 else { return }
            let transform = viewport.worldToScreenTransform
            let lod = viewport.semanticLOD

            // 1. 磁吸对齐参考线（仅拖拽节点时呈现）
            if !snapGuides.isEmpty {
                drawMagneticSnapGuides(in: &context, transform: transform)
            }

            // 2. 先绘全部普通与焦点曲线（底部统一一轮绘制，避免后续线条压穿先前胶囊）
            let sortedEdges = routedEdges.sorted { lhs, rhs in
                let lPriority = renderPriority(for: lhs.edgeId)
                let rPriority = renderPriority(for: rhs.edgeId)
                return lPriority < rPriority
            }

            var pendingPills: [(RoutedGraphEdge, Color, Double, Bool, Bool, Bool)] = []
            for routed in sortedEdges {
                if let pillSpec = drawSingleRoutedEdgeStrokeOnly(routed, in: &context, transform: transform, lod: lod) {
                    pendingPills.append(pillSpec)
                }
            }

            // 2b. 第二轮统一在最顶层绘制关系标签胶囊（避开全部节点卡与已绘制胶囊，彻底消除重叠遮挡）
            let paddedNodeScreenRects = nodes.map { node in
                transform.apply(to: node.boundingRect).cgRect.insetBy(dx: -8, dy: -8)
            }
            var occupiedPillRects: [CGRect] = []
            for (routed, color, alpha, isSelected, isCyclic, isFragile) in pendingPills {
                if !isSelected && viewport.scale < 0.56 { continue }
                if let placedRect = drawEdgeLabelPillIfClear(
                    for: routed,
                    color: color,
                    alpha: alpha,
                    isSelected: isSelected,
                    isCyclic: isCyclic,
                    isFragile: isFragile,
                    avoidingNodeRects: paddedNodeScreenRects,
                    avoidingPillRects: occupiedPillRects,
                    in: &context,
                    transform: transform
                ) {
                    occupiedPillRects.append(placedRect.insetBy(dx: -4, dy: -4))
                }
            }

            // 3. 交互式“新建连线”实时橡皮筋预览曲线
            if let sourceWorld = pendingEdgeSourcePointWorld,
               let targetWorld = liveEdgeTargetPointWorld {
                drawPendingConnectionPreview(
                    from: sourceWorld,
                    to: targetWorld,
                    in: &context,
                    transform: transform
                )
            }

            // 4. 矩形多选框选虚线框
            if let marquee = marqueeScreenRect?.standardized,
               marquee.width >= 3, marquee.height >= 3 {
                let marqueePath = Path(roundedRect: marquee, cornerRadius: 6)
                context.fill(marqueePath, with: .color(palette.indigoSoft.opacity(0.6)))
                context.stroke(
                    marqueePath,
                    with: .color(palette.indigo),
                    style: StrokeStyle(lineWidth: 1.4, dash: [6, 4])
                )
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func renderPriority(for edgeId: UUID) -> Int {
        if selectedEdgeId == edgeId { return 3 }
        if highlightedEdgeIds.contains(edgeId) || cyclicEdgeIds.contains(edgeId) { return 2 }
        if isHeatmapEnabled && (heatmapReport?.edgeHeats[edgeId]?.isFragileConduit == true) { return 1 }
        return 0
    }

    private func drawSingleRoutedEdgeStrokeOnly(
        _ routed: RoutedGraphEdge,
        in context: inout GraphicsContext,
        transform: AffineTransform2D,
        lod: SemanticLODLevel
    ) -> (RoutedGraphEdge, Color, Double, Bool, Bool, Bool)? {
        let isSelected = (selectedEdgeId == routed.edgeId)
        let isHighlighted = highlightedEdgeIds.contains(routed.edgeId)
        let isCyclic = cyclicEdgeIds.contains(routed.edgeId)
        let edgeHeat = heatmapReport?.edgeHeats[routed.edgeId]
        let isFragile = isHeatmapEnabled && (edgeHeat?.isFragileConduit == true)

        let baseColor: Color = isCyclic
            ? palette.crimson
            : (isFragile ? palette.crimson : palette.color(for: routed.relationType))

        let alpha: Double
        if isSelected || isHighlighted || isCyclic {
            alpha = 1.0
        } else if hasActiveHighlightContext {
            alpha = 0.28
        } else if isFragile {
            alpha = 0.94
        } else {
            alpha = palette.isDark ? 0.88 : 0.84
        }

        let p0 = transform.apply(to: routed.bezier.p0).cgPoint
        let c1 = transform.apply(to: routed.bezier.c1).cgPoint
        let c2 = transform.apply(to: routed.bezier.c2).cgPoint
        let p3 = transform.apply(to: routed.bezier.p3).cgPoint

        var curvePath = Path()
        curvePath.move(to: p0)
        curvePath.addCurve(to: p3, control1: c1, control2: c2)

        let zoomScaledFactor = max(0.72, min(1.22, CGFloat(viewport.scale)))
        let baseStrokeWidth: CGFloat = (isSelected ? 2.8 : (isHighlighted || isFragile ? 2.3 : 1.75)) * zoomScaledFactor

        // 选中、循环或热力脆弱传导连线绘制柔和外发光底轨
        if isSelected || isCyclic || isFragile {
            let haloColor = isSelected ? palette.vermilion : palette.crimson
            context.stroke(
                curvePath,
                with: .color(haloColor.opacity(palette.isDark ? 0.30 : 0.20)),
                style: StrokeStyle(lineWidth: baseStrokeWidth + 4.5, lineCap: .round, lineJoin: .round)
            )
        }

        let scaledDash = routed.dashPattern.map { CGFloat($0) * zoomScaledFactor }
        context.stroke(
            curvePath,
            with: .color(baseColor.opacity(alpha)),
            style: StrokeStyle(
                lineWidth: baseStrokeWidth,
                lineCap: .round,
                lineJoin: .round,
                dash: scaledDash
            )
        )

        // 尾端语义装饰（原点 / 空心前提圆 / 构成菱形 / 对比短杠）
        drawTailDecorator(for: routed, color: baseColor.opacity(alpha), in: &context, transform: transform, scaleFactor: zoomScaledFactor)

        // 终点实心锐角箭头
        if routed.arrowheadPolygon.count >= 3 {
            var arrowPath = Path()
            let pts = routed.arrowheadPolygon.map { transform.apply(to: $0).cgPoint }
            arrowPath.move(to: pts[0])
            for pt in pts.dropFirst() {
                arrowPath.addLine(to: pt)
            }
            arrowPath.closeSubpath()
            context.fill(arrowPath, with: .color(baseColor.opacity(alpha)))
        }

        // 中点日文关系标签胶囊留待第二遍统一绘于顶层
        let shouldShowPill = showEdgeLabels && (lod == .fullDetail || isSelected || isHighlighted || isCyclic)
        return shouldShowPill ? (routed, baseColor, alpha, isSelected, isCyclic, isFragile) : nil
    }

    private func drawTailDecorator(
        for routed: RoutedGraphEdge,
        color: Color,
        in context: inout GraphicsContext,
        transform: AffineTransform2D,
        scaleFactor: CGFloat
    ) {
        let decorator = edgeRouter.computeTailDecorator(for: routed)
        let center = transform.apply(to: decorator.center).cgPoint

        switch decorator.kind {
        case .originDot:
            let r: CGFloat = 3.1 * scaleFactor
            context.fill(
                Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)),
                with: .color(color)
            )

        case .hollowCircle:
            let r: CGFloat = 3.8 * scaleFactor
            let circleRect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
            context.fill(Path(ellipseIn: circleRect), with: .color(palette.canvas))
            context.stroke(Path(ellipseIn: circleRect), with: .color(color), lineWidth: 1.5 * scaleFactor)

        case .diamond:
            guard decorator.polygonVertices.count >= 4 else { return }
            let pts = decorator.polygonVertices.map { transform.apply(to: $0).cgPoint }
            var diamond = Path()
            diamond.move(to: pts[0])
            for pt in pts.dropFirst() {
                diamond.addLine(to: pt)
            }
            diamond.closeSubpath()
            context.fill(diamond, with: .color(palette.surface))
            context.stroke(diamond, with: .color(color), lineWidth: 1.4 * scaleFactor)

        case .perpendicularTick:
            guard decorator.polygonVertices.count >= 2 else { return }
            let pA = transform.apply(to: decorator.polygonVertices[0]).cgPoint
            let pB = transform.apply(to: decorator.polygonVertices[1]).cgPoint
            var tick = Path()
            tick.move(to: pA)
            tick.addLine(to: pB)
            context.stroke(tick, with: .color(color), style: StrokeStyle(lineWidth: 2.0 * scaleFactor, lineCap: .round))
        }
    }

    @discardableResult
    private func drawEdgeLabelPillIfClear(
        for routed: RoutedGraphEdge,
        color: Color,
        alpha: Double,
        isSelected: Bool,
        isCyclic: Bool,
        isFragile: Bool,
        avoidingNodeRects: [CGRect],
        avoidingPillRects: [CGRect],
        in context: inout GraphicsContext,
        transform: AffineTransform2D
    ) -> CGRect? {
        let titleText: String
        if isCyclic {
            titleText = "循環注意・\(routed.relationType.japaneseLabel)"
        } else if !routed.annotation.isEmpty && (isSelected || routed.annotation.count <= 10) {
            titleText = "\(routed.relationType.japaneseLabel)｜\(routed.annotation)"
        } else {
            titleText = routed.relationType.japaneseLabel
        }

        let fontSize: CGFloat = isSelected ? 10.5 : 9.5
        let readableStrokeTextColor = (palette.isDark && !isSelected)
            ? brightenedEdgeTextColor(for: routed.relationType, isCyclic: isCyclic, isFragile: isFragile)
            : color
        let resolvedText = context.resolve(
            Text(titleText)
                .font(.system(size: fontSize, weight: isSelected ? .bold : .semibold, design: .rounded))
                .foregroundStyle(isSelected ? palette.onAccentInk : readableStrokeTextColor.opacity(max(alpha, 0.92)))
        )
        let measured = resolvedText.measure(in: CGSize(width: 190, height: 26))
        let pillWidth = measured.width + 12
        let pillHeight = measured.height + 5

        let candidateTs = isSelected ? [0.5, 0.36, 0.64] : [0.5, 0.38, 0.62]
        var chosenCenter: CGPoint?
        var chosenRect: CGRect?

        for t in candidateTs {
            let worldPt = (t == 0.5) ? routed.labelMidpoint : routed.bezier.point(at: t)
            let centerCG = transform.apply(to: worldPt).cgPoint
            let candidateRect = CGRect(
                x: centerCG.x - pillWidth * 0.5,
                y: centerCG.y - pillHeight * 0.5,
                width: pillWidth,
                height: pillHeight
            )
            let hitsNode = avoidingNodeRects.contains { $0.intersects(candidateRect) }
            let hitsPill = avoidingPillRects.contains { $0.intersects(candidateRect) }
            if !hitsNode && !hitsPill {
                chosenCenter = centerCG
                chosenRect = candidateRect
                break
            }
        }

        if chosenCenter == nil && isSelected {
            let midCG = transform.apply(to: routed.labelMidpoint).cgPoint
            chosenCenter = midCG
            chosenRect = CGRect(x: midCG.x - pillWidth * 0.5, y: midCG.y - pillHeight * 0.5, width: pillWidth, height: pillHeight)
        }

        guard let midCG = chosenCenter, let pillRect = chosenRect else {
            return nil
        }

        let pillPath = Path(roundedRect: pillRect, cornerRadius: 999)
        let bgColor: Color = isSelected
            ? color
            : (isFragile ? palette.crimsonSoft : palette.surfaceElevated.opacity(palette.isDark ? 0.95 : 0.96))
        context.fill(pillPath, with: .color(bgColor))
        context.stroke(
            pillPath,
            with: .color(readableStrokeTextColor.opacity(isSelected ? 1.0 : (alpha * 0.45))),
            lineWidth: isSelected ? 1.2 : 0.85
        )
        context.draw(resolvedText, at: midCG, anchor: .center)
        return pillRect
    }

    private func brightenedEdgeTextColor(for relation: EdgeRelationType, isCyclic: Bool, isFragile: Bool) -> Color {
        if isCyclic || isFragile { return palette.crimsonReadable }
        switch relation {
        case .causal: return palette.indigoReadable
        case .prerequisite: return palette.inkSecondary
        case .analogy: return palette.evergreenReadable
        case .counterexample: return palette.crimsonReadable
        case .contrast: return palette.ochreReadable
        case .component: return palette.vermilionReadable
        }
    }

    private func drawMagneticSnapGuides(
        in context: inout GraphicsContext,
        transform: AffineTransform2D
    ) {
        for guide in snapGuides {
            let pA = transform.apply(to: guide.lineStart).cgPoint
            let pB = transform.apply(to: guide.lineEnd).cgPoint
            var path = Path()
            path.move(to: pA)
            path.addLine(to: pB)
            context.stroke(
                path,
                with: .color(palette.vermilion.opacity(0.85)),
                style: StrokeStyle(lineWidth: 1.2, dash: [5, 4])
            )

            let mid = CGPoint(x: (pA.x + pB.x) * 0.5, y: (pA.y + pB.y) * 0.5)
            let label = context.resolve(
                Text(guide.japaneseLabel)
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(palette.onAccentInk)
            )
            let size = label.measure(in: CGSize(width: 120, height: 22))
            let rect = CGRect(x: mid.x - size.width * 0.5 - 5, y: mid.y - size.height * 0.5 - 2, width: size.width + 10, height: size.height + 4)
            context.fill(Path(roundedRect: rect, cornerRadius: 999), with: .color(palette.vermilion))
            context.draw(label, at: mid, anchor: .center)
        }
    }

    private func drawPendingConnectionPreview(
        from startWorld: GraphPoint2D,
        to endWorld: GraphPoint2D,
        in context: inout GraphicsContext,
        transform: AffineTransform2D
    ) {
        let p0 = transform.apply(to: startWorld).cgPoint
        let p3 = transform.apply(to: endWorld).cgPoint
        let midX = (p0.x + p3.x) * 0.5
        let c1 = CGPoint(x: midX, y: p0.y)
        let c2 = CGPoint(x: midX, y: p3.y)

        var path = Path()
        path.move(to: p0)
        path.addCurve(to: p3, control1: c1, control2: c2)

        context.stroke(
            path,
            with: .color(palette.vermilion.opacity(0.88)),
            style: StrokeStyle(lineWidth: 2.2, lineCap: .round, dash: [6, 4])
        )
        let dotRect = CGRect(x: p3.x - 4.5, y: p3.y - 4.5, width: 9, height: 9)
        context.fill(Path(ellipseIn: dotRect), with: .color(palette.vermilion))
    }
}
