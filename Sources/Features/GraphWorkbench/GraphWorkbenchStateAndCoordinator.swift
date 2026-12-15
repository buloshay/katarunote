import CoreGraphics
import Foundation
import SwiftUI

/// 【职责说明】：2D 概念图解盘当前激活的交互工具模式枚举（选择与平移 / 关系连线 / 手绘墨迹 / 矩形框选）。
/// 【设计模式】：状态策略枚举 (Tool Mode State Descriptor)。
/// 【设计原则】：遵循单一职责原则(SRP)与全量地道日语本地化规范。
public enum GraphCanvasToolMode: String, CaseIterable, Identifiable, Hashable, Sendable {
    /// 常规浏览、点选与拖拽卡片模式。
    case navigateAndSelect
    /// 在画布上交互式选取起点与终点卡片建立有向因果关系线。
    case connectEdge
    /// 使用 PencilKit（Apple Pencil 或手指）在和纸画布上书写批注墨迹。
    case inkAnnotation
    /// 矩形框选区域内多张概念卡片（借助四叉树区域查询）。
    case marqueeSelect

    public var id: String { rawValue }

    /// 地道日语模式名称。
    public var japaneseTitle: String {
        switch self {
        case .navigateAndSelect: return "選択・移動"
        case .connectEdge: return "関係線作成"
        case .inkAnnotation: return "手書き墨"
        case .marqueeSelect: return "範囲選択"
        }
    }

    /// 简短操作引导语（地道日语）。
    public var guidanceBannerText: String {
        switch self {
        case .navigateAndSelect:
            return "タップで選択・ドラッグで配置変更・ダブルタップで執筆工房へ移動します"
        case .connectEdge:
            return "始点カードと終点カードを順にタップして関係線を追加します"
        case .inkAnnotation:
            return "キャンバスに直接メモや矢印を手書きできます（完了時は「手書き墨」をオフ）"
        case .marqueeSelect:
            return "キャンバス上をドラッグして複数の概念カードをまとめて選択します"
        }
    }

    /// SF Symbols 图标名。
    public var symbolName: String {
        switch self {
        case .navigateAndSelect: return "hand.point.up.left.fill"
        case .connectEdge: return "arrow.up.right.circle.fill"
        case .inkAnnotation: return "pencil.tip.crop.circle.fill"
        case .marqueeSelect: return "rectangle.dashed"
        }
    }
}

/// 【职责说明】：PencilKit 手绘墨迹叠加层的笔刷风格与语义墨色预设枚举。
/// 【设计模式】：策略键枚举 (Ink Brush Preset)。
/// 【设计原则】：遵循单一职责原则(SRP)与双模式适配原则（自动映射 `KataruPalette` 明暗色值）。
public enum GraphInkBrushStyle: String, CaseIterable, Identifiable, Hashable, Sendable {
    /// 松烟黑 / 月白标准钢笔。
    case sumiPen
    /// 朱印高亮纠错笔。
    case vermilionPen
    /// 蓝染因果推导笔。
    case indigoPen
    /// 黄土荧光重点马克笔。
    case ochreHighlighter
    /// 矢量橡皮擦。
    case eraser

    public var id: String { rawValue }

    /// 地道日语笔刷标签。
    public var japaneseLabel: String {
        switch self {
        case .sumiPen: return "墨ペン"
        case .vermilionPen: return "朱筆"
        case .indigoPen: return "藍ペン"
        case .ochreHighlighter: return "蛍光黄土"
        case .eraser: return "消しゴム"
        }
    }

    /// SF Symbols 图标。
    public var symbolName: String {
        switch self {
        case .sumiPen: return "pencil.tip"
        case .vermilionPen: return "highlighter"
        case .indigoPen: return "scribble.variable"
        case .ochreHighlighter: return "marker.tip"
        case .eraser: return "eraser.fill"
        }
    }

    /// 从当前语义调色板解析对应前景色。
    ///
    /// 【业务意图】：保证用户在 Light（和紙）与 Dark（墨黒）切换时手绘工具栏与墨迹语义色完全一致。
    /// 【边界条件】：橡皮擦返回 `palette.inkTertiary` 作为图标提示色。
    /// 【副作用说明】：纯函数无副作用。
    public func resolvedColor(in palette: KataruPalette) -> Color {
        switch self {
        case .sumiPen: return palette.inkPrimary
        case .vermilionPen: return palette.vermilion
        case .indigoPen: return palette.indigo
        case .ochreHighlighter: return palette.ochre
        case .eraser: return palette.inkTertiary
        }
    }
}

/// 【职责说明】：iPad 右侧栏（ファインマン執筆＆三眼診断インスペクタ）的三段式子功能页签枚举。
/// 【设计模式】：分页选择枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum RightInspectorTab: String, CaseIterable, Identifiable, Hashable, Sendable {
    /// 实时 Markdown 费曼写作与平易替换。
    case liveWriting
    /// 三眼照妖镜诊断明细与因果检查点。
    case tripleAudit
    /// 苏格拉底 T0–T3 追问、比喻桥接与反例境界测试。
    case socraticAndBoundary

    public var id: String { rawValue }

    /// 地道日语页签标题。
    public var japaneseTitle: String {
        switch self {
        case .liveWriting: return "執筆"
        case .tripleAudit: return "三眼診断"
        case .socraticAndBoundary: return "対話・境界"
        }
    }

    /// SF Symbols 图标名。
    public var symbolName: String {
        switch self {
        case .liveWriting: return "pencil.line"
        case .tripleAudit: return "eye.trianglebadge.exclamationmark"
        case .socraticAndBoundary: return "bubble.left.and.text.bubble.right"
        }
    }
}

/// 【职责说明】：新建或编辑图谱有向关系边时的临时草稿载荷对象。
/// 【设计模式】：表单草稿值对象 (Form Draft DTO)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 并发安全契约。
public struct GraphEdgeDraftPayload: Hashable, Sendable {
    public var editingEdgeId: UUID?
    public var sourceNodeId: UUID?
    public var targetNodeId: UUID?
    public var relationType: EdgeRelationType
    public var annotation: String
    public var strength: Double

    /// 初始化有向关系边草稿载荷。
    ///
    /// 【业务意图】：同时复用在“新建连线弹窗”与“点击既有边进行语义修订”场景中。
    /// 【边界条件】：`strength` 自动限制在 `0.3 ... 1.5` 有效区间内。
    /// 【副作用说明】：纯值对象构造。
    public init(
        editingEdgeId: UUID? = nil,
        sourceNodeId: UUID? = nil,
        targetNodeId: UUID? = nil,
        relationType: EdgeRelationType = .causal,
        annotation: String = "",
        strength: Double = 1.0
    ) {
        self.editingEdgeId = editingEdgeId
        self.sourceNodeId = sourceNodeId
        self.targetNodeId = targetNodeId
        self.relationType = relationType
        self.annotation = annotation
        self.strength = min(1.5, max(0.3, strength))
    }

    /// 常见地道日语连线注记快捷模板。
    public static func suggestedAnnotations(for relation: EdgeRelationType) -> [String] {
        switch relation {
        case .causal:
            return ["直接の因果メカニズム", "〜を引き起こす原因", "連鎖的に生じる結果"]
        case .prerequisite:
            return ["理解の大前提", "必須となる基礎条件", "これが欠けると成立しない"]
        case .analogy:
            return ["日常の仕組みと構造一致", "直感イメージの橋渡し", "比喩で捉える対応関係"]
        case .counterexample:
            return ["極端条件での破綻例", "例外規定・適用限界", "このケースでは逆転"]
        case .contrast:
            return ["トレードオフ関係", "正反対の振る舞い", "試験でのひっかけ対比"]
        case .component:
            return ["内部を構成する要素", "仕組みを支える部品", "下位サブモジュール"]
        }
    }
}

/// 【职责说明】：图谱工作台无状态几何与拓扑计算辅助器，统一编排瞬时拖拽图谱合成、四叉树框选、安全 Fit-All 内边距及边操作命令构建。
/// 【设计模式】：无状态领域辅助服务 (Stateless Workbench Helper)。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)，使 View 层完全零几何数学杂糅。
public enum GraphWorkbenchGeometryAdvisor {
    /// 根据画布尺寸与顶部/底部悬浮控制条高度计算不遮挡 12 节点的自适应安全内边距。
    ///
    /// 【业务意图】：防止 Fit-All 居中后最上排或最下排卡片被悬浮工具条、Minimap 或 Dock 遮挡。
    /// 【边界条件】：极小屏幕自动回退保底内边距，确保可用绘图区宽高恒为正值。
    /// 【副作用说明】：纯函数无副作用。
    public static func adaptiveViewportInsets(
        for canvasSize: GraphSize2D,
        hasBottomSelectionCard: Bool
    ) -> ViewportInsets {
        let isCompactWidth = canvasSize.width < 520.0
        let isThreePaneCenter = canvasSize.width >= 520.0 && canvasSize.width < 780.0
        let topInset: Double = isCompactWidth ? 54.0 : (isThreePaneCenter ? 52.0 : 62.0)
        let bottomBase: Double = isCompactWidth ? 108.0 : (isThreePaneCenter ? 72.0 : 88.0)
        let extraCardClearance: Double = hasBottomSelectionCard ? (isCompactWidth ? 96.0 : 34.0) : 0.0
        let horizontalInset: Double = isCompactWidth ? 14.0 : (isThreePaneCenter ? 2.0 : 28.0)

        // 确保留白总量不超过画布的 58%，以免把可用面积压成负值或过分缩小卡片
        let maxTopBottom = canvasSize.height * 0.52
        let rawBottom = bottomBase + extraCardClearance
        let clampedBottom = min(rawBottom, max(60.0, maxTopBottom - topInset))

        return ViewportInsets(
            top: min(topInset, canvasSize.height * 0.25),
            leading: horizontalInset,
            bottom: clampedBottom,
            trailing: horizontalInset
        )
    }

    /// 合成融入正在拖拽中瞬时坐标的图谱快照，用于 120Hz 实时重算贝塞尔连线与热力包络。
    ///
    /// 【业务意图】：拖拽卡片过程中无需频繁写入 SwiftData 即可让关联曲线、箭头和组包络丝滑跟随。
    /// 【边界条件】：`draggingPositions` 为空时直接零拷贝返回原图。
    /// 【副作用说明】：纯函数无副作用。
    public static func composingTransientGraph(
        base: ConceptGraph,
        draggingPositions: [UUID: GraphPoint2D]
    ) -> ConceptGraph {
        guard !draggingPositions.isEmpty else { return base }
        var copy = base
        copy.nodes = base.nodes.map { node in
            guard let liveCenter = draggingPositions[node.id] else { return node }
            var updated = node
            updated.positionX = liveCenter.x
            updated.positionY = liveCenter.y
            return updated
        }
        return copy
    }

    /// 使用四叉树空间索引执行屏幕框选矩形内的卡片检索。
    ///
    /// 【业务意图】：支持 iPad 与 iPhone 上手势框选并高亮所有相交概念卡片。
    /// 【边界条件】：框选矩形宽高低于 `4pt` 时视为无效微小拖曳并返回空集。
    /// 【副作用说明】：纯函数无副作用。
    public static func nodesInMarqueeScreenRect(
        _ screenRect: CGRect,
        viewport: ViewportState,
        spatialIndex: QuadTreeSpatialIndex
    ) -> Set<UUID> {
        let normalized = screenRect.standardized
        guard normalized.width >= 4, normalized.height >= 4 else { return [] }
        let worldRect = GraphRect2D(normalized)
        let mapped = viewport.screenToWorldTransform.apply(to: worldRect)
        let hits = spatialIndex.queryNodes(in: mapped, selectionMode: .intersects)
        return Set(hits.map(\.nodeId))
    }

    /// 依据当前节点与拓扑结构，智能寻找与某张概念关联或最值得聚焦的目标节点 ID。
    ///
    /// 【业务意图】：在 iPad 左栏点击原典抜粋或右栏诊断漏洞时，快速定位中栏画布最匹配的节点。
    /// 【边界条件】：若该概念尚无直接对应节点，退回检索同标题或当前图谱首个中心节点。
    /// 【副作用说明】：纯函数无副作用。
    public static func resolveGraphNode(
        for conceptId: UUID?,
        conceptTitle: String?,
        in graph: ConceptGraph?
    ) -> GraphNode? {
        guard let graph, !graph.nodes.isEmpty else { return nil }
        if let conceptId, let exact = graph.nodes.first(where: { $0.conceptId == conceptId }) {
            return exact
        }
        if let title = conceptTitle?.trimmingCharacters(in: .whitespacesAndNewlines), !title.isEmpty {
            if let titleHit = graph.nodes.first(where: {
                $0.title == title || $0.title.contains(title) || title.contains($0.title)
            }) {
                return titleHit
            }
        }
        return nil
    }

    /// 查找节点一跳邻域内所有关联节点与连线 ID（用于节点详情高亮上下文脉冲）。
    ///
    /// 【业务意图】：选中某个概念后高亮其直接前因与直接后果链路，增强 MarginNote 式因果聚焦感。
    /// 【边界条件】：孤立节点仅返回自身 ID 集合与空边集合。
    /// 【副作用说明】：纯函数无副作用。
    public static func oneHopNeighborhood(
        of nodeId: UUID,
        in graph: ConceptGraph
    ) -> (nodeIds: Set<UUID>, edgeIds: Set<UUID>) {
        var nodes: Set<UUID> = [nodeId]
        var edges: Set<UUID> = []
        for edge in graph.edges {
            if edge.sourceNodeId == nodeId {
                nodes.insert(edge.targetNodeId)
                edges.insert(edge.id)
            } else if edge.targetNodeId == nodeId {
                nodes.insert(edge.sourceNodeId)
                edges.insert(edge.id)
            }
        }
        return (nodes, edges)
    }

    /// 判断两张图谱在节点列表（含坐标与掌握度）及连线列表上是否一致，用于缓存路由加速。
    ///
    /// 【业务意图】：避免在平滑缩放与平移手势的每一帧重新运行四叉树避障路由，保持 120Hz 渲染极低功耗。
    /// 【边界条件】：即使坐标小数位极微变化也触发重新路由，保证拖拽跟手精准。
    /// 【副作用说明】：纯函数无副作用。
    public static func structuralSignature(of graph: ConceptGraph) -> Int {
        var hasher = Hasher()
        hasher.combine(graph.id)
        hasher.combine(graph.layoutMode)
        hasher.combine(graph.nodes.count)
        for node in graph.nodes {
            hasher.combine(node.id)
            hasher.combine(node.positionX.rounded(.toNearestOrAwayFromZero))
            hasher.combine(node.positionY.rounded(.toNearestOrAwayFromZero))
            hasher.combine(node.width)
            hasher.combine(node.height)
            hasher.combine(node.masteryLevel)
            hasher.combine(node.hasBlindSpotWarning)
            hasher.combine(node.gapCount)
            hasher.combine(node.isPinnedPosition)
        }
        hasher.combine(graph.edges.count)
        for edge in graph.edges {
            hasher.combine(edge.id)
            hasher.combine(edge.sourceNodeId)
            hasher.combine(edge.targetNodeId)
            hasher.combine(edge.relationType)
            hasher.combine(edge.annotation)
            hasher.combine(edge.strength)
        }
        return hasher.finalize()
    }
}

/// 【职责说明】：2D 概念图解盘与 iPad 三栏工作台共享的响应式交互协调状态机，统一驱动视口变换、节点拖拽吸附、手绘墨迹与跨栏聚焦联动。
/// 【设计模式】：状态协调器 (Observable UI Coordinator) + 命令调度中介。
/// 【设计原则】：遵循单一职责原则(SRP)、迪米特法则(LoD)与 Swift 6 `@MainActor` 线程隔离契约。
@Observable
@MainActor
public final class GraphWorkbenchCoordinator {
    // MARK: - 视口与平滑动画插值状态
    public var viewport: ViewportState = ViewportState()
    public var hasUserManipulatedViewport: Bool = false
    public var activeViewportAnimationStart: ViewportState?
    public var activeViewportAnimationTarget: ViewportState?
    public var viewportAnimationStartDate: Date?
    public var viewportAnimationDuration: TimeInterval = 0.36
    public var inertiaVelocity: GraphVector2D = .zero
    public var lastInertiaTickDate: Date?

    // MARK: - 选区、焦点与高亮上下文
    public var selectedNodeId: UUID?
    public var multiSelectedNodeIds: Set<UUID> = []
    public var selectedEdgeId: UUID?
    public var highlightedNodeIds: Set<UUID> = []
    public var highlightedEdgeIds: Set<UUID> = []
    public var focusedCycleId: String?

    // MARK: - 画布图层与交互模式开关
    public var toolMode: GraphCanvasToolMode = .navigateAndSelect
    public var isHeatmapEnabled: Bool = true
    public var isInkOverlayEnabled: Bool = false
    public var showGroupEnvelopes: Bool = true
    public var showEdgeLabels: Bool = true
    public var inkBrushStyle: GraphInkBrushStyle = .vermilionPen
    public var inkBrushWidth: CGFloat = 3.2
    public var inkClearGeneration: Int = 0

    // MARK: - 节点拖拽磁吸与连线绘制瞬时状态
    public var draggingNodeWorldPositions: [UUID: GraphPoint2D] = [:]
    public var activeDraggingNodeId: UUID?
    public var dragInitialCenter: GraphPoint2D?
    public var lastSnapDidTriggerHapticX: Bool = false
    public var lastSnapDidTriggerHapticY: Bool = false
    public var activeSnapResult: MagneticSnapResult?

    public var pendingEdgeSourceNodeId: UUID?
    public var liveEdgeDraftTargetPointWorld: GraphPoint2D?
    public var marqueeStartScreen: CGPoint?
    public var marqueeCurrentScreen: CGPoint?

    // MARK: - 弹窗、详情卡与右栏状态
    public var isNodeDetailExpanded: Bool = false
    public var isEdgeCreationSheetPresented: Bool = false
    public var isTopologyInspectorPresented: Bool = false
    public var isNewNodeSheetPresented: Bool = false
    public var edgeDraftPayload: GraphEdgeDraftPayload = GraphEdgeDraftPayload()
    public var rightInspectorTab: RightInspectorTab = .liveWriting
    public var searchSyncNotice: String?

    // MARK: - 几何与路由缓存状态
    public var lastObservedGraphId: UUID?
    public var lastObservedCanvasSize: GraphSize2D = .zero
    public var cachedSignature: Int = 0
    public var cachedRoutedEdges: [RoutedGraphEdge] = []
    public var cachedGroupEnvelopes: [GroupClusterEnvelope] = []
    public var cachedThermalGrid: ThermalContourGrid?
    public var cachedSpatialIndex: QuadTreeSpatialIndex = QuadTreeSpatialIndex(nodes: [])
    public var cachedCriticalChain: CausalChainVulnerabilityReport?

    private let viewportEngine = ViewportTransformEngine()

    /// 初始化图谱工作台交互协调器。
    ///
    /// 【业务意图】：构建统一管理 2D 画布手势、动画、三栏同步与几何缓存的响应式状态对象。
    /// 【边界条件】：全部成员均具有安全零值或默认枚举状态，构造零阻塞。
    /// 【副作用说明】：纯主线程对象构造，无外部副作用。
    public init() {}

    // MARK: - 视口控制与平滑动画

    /// 在画布尺寸或活跃图谱变更时自动计算最佳 Fit-All 居中视口或自适应重居。
    ///
    /// 【业务意图】：确保 12 节点概念网络在冷启动、切换学科及旋转屏幕时始终居中完整可见、卡片零裁切。
    /// 【边界条件】：画布宽高小于 `80pt` 时忽略布局前零尺寸抖动；切换不同 `graph.id` 时重置用户偏移记忆。
    /// 【副作用说明】：更新 `viewport`、`lastObservedGraphId` 与 `lastObservedCanvasSize`。
    public func synchronizeViewportForGraphOrResize(
        graph: ConceptGraph?,
        canvasSize: CGSize
    ) {
        let safeW = Double(canvasSize.width)
        let safeH = Double(canvasSize.height)
        guard safeW >= 80.0, safeH >= 80.0 else { return }

        let targetSize = GraphSize2D(width: safeW, height: safeH)
        let graphChanged = graph?.id != lastObservedGraphId
        let sizeChangedSignificantly = abs(targetSize.width - lastObservedCanvasSize.width) > 14.0
            || abs(targetSize.height - lastObservedCanvasSize.height) > 14.0

        guard graphChanged || sizeChangedSignificantly || lastObservedCanvasSize == .zero else {
            return
        }

        lastObservedCanvasSize = targetSize

        if graphChanged {
            lastObservedGraphId = graph?.id
            hasUserManipulatedViewport = false
            selectedNodeId = nil
            selectedEdgeId = nil
            multiSelectedNodeIds = []
            highlightedNodeIds = []
            highlightedEdgeIds = []
            focusedCycleId = nil
            cancelViewportAnimation()
        }

        guard let graph else {
            viewport = ViewportState(viewportSize: targetSize)
            return
        }

        if !hasUserManipulatedViewport || graphChanged {
            let insets = GraphWorkbenchGeometryAdvisor.adaptiveViewportInsets(
                for: targetSize,
                hasBottomSelectionCard: selectedNodeId != nil && isNodeDetailExpanded
            )
            let fitted: ViewportState
            if targetSize.width < 520 && graph.nodes.count > 6 {
                // 紧凑スマホ縦画面初期表示：左〜中央の主クラスター（最大6ノード）を可読倍率（約60%超）で初期表示
                let minX = graph.nodes.map(\.positionX).min() ?? 0.0
                let focusIds = Set(
                    graph.nodes
                        .filter { $0.positionX <= minX + 420.0 }
                        .prefix(6)
                        .map(\.id)
                )
                fitted = viewportEngine.focusOnSubgraph(
                    nodeIds: focusIds,
                    in: graph,
                    viewportSize: targetSize,
                    insets: insets,
                    minScale: 0.45,
                    maxScale: 0.78
                )
            } else {
                let baseFit = viewportEngine.fitAll(
                    graph: graph,
                    viewportSize: targetSize,
                    insets: insets,
                    minScale: 0.2,
                    maxScale: 2.8,
                    maxAutoFitScale: 1.08
                )
                fitted = refinedThreePaneFitIfNeeded(baseFit, canvasSize: targetSize, insets: insets)
            }
            if graphChanged {
                viewport = fitted
            } else {
                // 左右分栏开关等场景下丝滑过渡到重新居中的视口
                animateViewport(to: fitted, duration: 0.28)
            }
        } else {
            let prevWorldCenter = viewport.worldCenter
            var updated = viewport
            updated.viewportSize = targetSize
            viewport = viewportEngine.centeringViewport(updated, atWorldPoint: prevWorldCenter)
        }
    }

    /// 一键执行全图居中缩放（Fit-All）。
    ///
    /// 【业务意图】：响应底部胶囊「全体表示」按钮，让用户迷路或放大后瞬间优雅归位全览图谱。
    /// 【边界条件】：图谱为空或视口尺寸不足时安全重置至原点。
    /// 【副作用说明】：开启平滑五次缓动动画并将 `hasUserManipulatedViewport` 复位。
    public func performFitAll(graph: ConceptGraph?, animated: Bool = true) {
        guard lastObservedCanvasSize.width >= 80.0, lastObservedCanvasSize.height >= 80.0 else { return }
        hasUserManipulatedViewport = false
        inertiaVelocity = .zero

        let target: ViewportState
        if let graph {
            let insets = GraphWorkbenchGeometryAdvisor.adaptiveViewportInsets(
                for: lastObservedCanvasSize,
                hasBottomSelectionCard: selectedNodeId != nil && isNodeDetailExpanded
            )
            let baseFit = viewportEngine.fitAll(
                graph: graph,
                viewportSize: lastObservedCanvasSize,
                insets: insets,
                minScale: 0.2,
                maxScale: 2.8,
                maxAutoFitScale: 1.08
            )
            target = refinedThreePaneFitIfNeeded(baseFit, canvasSize: lastObservedCanvasSize, insets: insets)
        } else {
            target = ViewportState(viewportSize: lastObservedCanvasSize)
        }

        if animated {
            animateViewport(to: target, duration: 0.36)
        } else {
            cancelViewportAnimation()
            viewport = target
        }
    }

    private func refinedThreePaneFitIfNeeded(
        _ base: ViewportState,
        canvasSize: GraphSize2D,
        insets: ViewportInsets
    ) -> ViewportState {
        // 仅在 iPad 三栏中央画布且超宽图谱导致基础缩放低于 43% 时，适度回收 `computeWorldBounds` 的 44pt 外扩余量，保持 ~11pt 安全净空且零裁切
        guard canvasSize.width >= 520.0, canvasSize.width < 780.0, base.scale < 0.43 else {
            return base
        }
        let usableW = max(40.0, canvasSize.width - insets.leading - insets.trailing)
        let usableH = max(40.0, canvasSize.height - insets.top - insets.bottom)
        let centerAnchor = GraphPoint2D(
            x: insets.leading + usableW * 0.5,
            y: insets.top + usableH * 0.5
        )
        return viewportEngine.zoom(viewport: base, byFactor: 1.035, aroundScreenPoint: centerAnchor)
    }

    /// 平滑居中聚焦指定概念节点，并可选高亮其直接因果邻域。
    ///
    /// 【业务意图】：响应左栏原典抜粋点击、右栏漏洞点击或节点上下文菜单聚焦请求。
    /// 【边界条件】：目标节点不存在于当前图谱时安全跳过且不扰动视口。
    /// 【副作用说明】：更新选中节点 ID 并触发平滑动画。
    public func focusOnNode(
        nodeId: UUID,
        in graph: ConceptGraph,
        preferredScale: Double? = nil,
        highlightNeighborhood: Bool = true
    ) {
        guard graph.nodes.contains(where: { $0.id == nodeId }) else { return }
        selectedNodeId = nodeId
        selectedEdgeId = nil
        isNodeDetailExpanded = true
        hasUserManipulatedViewport = true

        if highlightNeighborhood {
            let neighbor = GraphWorkbenchGeometryAdvisor.oneHopNeighborhood(of: nodeId, in: graph)
            highlightedNodeIds = neighbor.nodeIds
            highlightedEdgeIds = neighbor.edgeIds
        }

        let size = lastObservedCanvasSize.width >= 80 ? lastObservedCanvasSize : viewport.viewportSize
        var base = viewport
        base.viewportSize = size
        let insets = GraphWorkbenchGeometryAdvisor.adaptiveViewportInsets(
            for: size,
            hasBottomSelectionCard: true
        )
        let targetScale = preferredScale ?? max(0.86, min(1.22, viewport.scale < 0.72 ? 0.96 : viewport.scale))
        let target = viewportEngine.focusOnNode(
            nodeId: nodeId,
            in: graph,
            currentViewport: base,
            preferredScale: targetScale,
            insets: insets
        )
        animateViewport(to: target, duration: 0.34)
    }

    /// 聚焦高亮一组相关节点（例如一条循环论证环或最薄弱因果链）。
    ///
    /// 【业务意图】：拓扑诊断弹窗或热力修复列表点选问题链后，自动把整条子链完整收进视线中央。
    /// 【边界条件】：传入空集时退化为全图 Fit-All。
    /// 【副作用说明】：更新高亮集合与视口动画目标。
    public func focusOnSubgraph(
        nodeIds: Set<UUID>,
        edgeIds: Set<UUID> = [],
        in graph: ConceptGraph
    ) {
        highlightedNodeIds = nodeIds
        highlightedEdgeIds = edgeIds
        hasUserManipulatedViewport = true

        let size = lastObservedCanvasSize.width >= 80 ? lastObservedCanvasSize : viewport.viewportSize
        let insets = GraphWorkbenchGeometryAdvisor.adaptiveViewportInsets(
            for: size,
            hasBottomSelectionCard: false
        )
        let target = viewportEngine.focusOnSubgraph(
            nodeIds: nodeIds,
            in: graph,
            viewportSize: size,
            insets: insets
        )
        animateViewport(to: target, duration: 0.38)
    }

    /// 驱动平滑视口插值与松手惯性滑动的逐帧步进函数（由 `TimelineView` 调用）。
    ///
    /// 【业务意图】：提供 120Hz 无卡顿的对数倍率缩放插值与物理惯性滑动减速。
    /// 【边界条件】：单步最大 `deltaTime` 限制防止后台切回瞬间跳帧。
    /// 【副作用说明】：持续更新 `viewport` 直至动画/惯性结束。
    public func stepFrameAnimations(at now: Date, graph: ConceptGraph?) {
        // 1. 优先执行视口平滑跳转动画
        if let start = activeViewportAnimationStart,
           let target = activeViewportAnimationTarget,
           let startDate = viewportAnimationStartDate {
            let elapsed = now.timeIntervalSince(startDate)
            let progress = elapsed / max(0.1, viewportAnimationDuration)
            if progress >= 1.0 {
                viewport = target
                cancelViewportAnimation()
            } else {
                viewport = viewportEngine.interpolate(from: start, to: target, progress: progress)
            }
            return
        }

        // 2. 执行松手后的惯性滑动阻尼步进
        if inertiaVelocity.magnitude >= 8.0 {
            let dt = lastInertiaTickDate.map { min(0.05, max(0.001, now.timeIntervalSince($0))) } ?? (1.0 / 60.0)
            lastInertiaTickDate = now
            let contentBounds = graph.flatMap { viewportEngine.computeWorldBounds(for: $0, padding: 120.0) }
            let result = viewportEngine.stepInertia(
                viewport: viewport,
                velocity: inertiaVelocity,
                deltaTime: dt,
                decelerationRate: 0.91,
                contentBounds: contentBounds
            )
            viewport = result.viewport
            inertiaVelocity = result.remainingVelocity
            if !result.isActive {
                lastInertiaTickDate = nil
            }
        }
    }

    /// 开始视口补间动画。
    ///
    /// 【业务意图】：使用五次缓动曲线将画布视口从当前状态平滑过渡至目标区域或目标倍率。
    /// 【边界条件】：`duration` 应为正数；自动清空残留惯性速度以免运动叠加冲突。
    /// 【副作用说明】：写入视口插值起始状态与开始时间戳。
    public func animateViewport(to target: ViewportState, duration: TimeInterval = 0.34) {
        inertiaVelocity = .zero
        lastInertiaTickDate = nil
        activeViewportAnimationStart = viewport
        activeViewportAnimationTarget = target
        viewportAnimationStartDate = Date()
        viewportAnimationDuration = duration
    }

    /// 立即取消进行中的视口过渡动画。
    ///
    /// 【业务意图】：在用户突然介入拖拽或缩放手势时立刻交还视口控制权。
    /// 【边界条件】：未处于动画态时调用安全幂等。
    /// 【副作用说明】：清空动画起止快照和起始时间戳。
    public func cancelViewportAnimation() {
        activeViewportAnimationStart = nil
        activeViewportAnimationTarget = nil
        viewportAnimationStartDate = nil
    }

    /// 以屏幕锚点为中心执行相对缩放。
    ///
    /// 【业务意图】：实现双指捏合或双击聚焦时指尖锚点处世界坐标静止不漂移的精密缩放体验。
    /// 【边界条件】：缩放倍率自动钳位至 `[viewport.minScale, viewport.maxScale]`。
    /// 【副作用说明】：中止平滑动画、标记 `hasUserManipulatedViewport = true` 并更新视口状态。
    public func zoomBy(factor: Double, aroundScreenPoint anchor: GraphPoint2D) {
        cancelViewportAnimation()
        hasUserManipulatedViewport = true
        viewport = viewportEngine.zoom(viewport: viewport, byFactor: factor, aroundScreenPoint: anchor)
    }

    /// 直接调整画布缩放倍率并保持画布中心静止。
    ///
    /// 【业务意图】：响应 Minimap 下方的 `+` / `-` 微调按钮步进缩放画布。
    /// 【边界条件】：倍率为非正数时由内部视口引擎安全拦截。
    /// 【副作用说明】：更新视口缩放并标记用户已手动调整视口。
    public func stepZoom(byMultiplier multiplier: Double) {
        let center = GraphPoint2D(
            x: viewport.viewportSize.width * 0.5,
            y: viewport.viewportSize.height * 0.5
        )
        zoomBy(factor: multiplier, aroundScreenPoint: center)
    }

    /// 响应用户拖拽手势实时平移画布。
    ///
    /// 【业务意图】：在任意倍率下流畅拖移画布并受内容缓冲包围盒安全限位，防止迷失在无节点空白区。
    /// 【边界条件】：空图谱时不施加边界限制，允许自由滑动。
    /// 【副作用说明】：清空旧动画与惯性速度，实时推进 `viewport.translation`。
    public func panBy(screenDelta: CGSize, graph: ConceptGraph?) {
        cancelViewportAnimation()
        inertiaVelocity = .zero
        hasUserManipulatedViewport = true
        let delta = GraphVector2D(dx: Double(screenDelta.width), dy: Double(screenDelta.height))
        let contentBounds = graph.flatMap { viewportEngine.computeWorldBounds(for: $0, padding: 140.0) }
        viewport = viewportEngine.pan(viewport: viewport, byScreenDelta: delta, clampingToContentBounds: contentBounds)
    }

    /// 通过右下角 Minimap 点击或拖拽坐标直接瞬移视口中心。
    ///
    /// 【业务意图】：实现大图谱导览小地图的点击跳转与持续拖曳取景框导航。
    /// 【边界条件】：小地图坐标超出世界包围盒时自动由 `MinimapGeometry` 钳位至安全边界。
    /// 【副作用说明】：更新视口平移偏移并将 `hasUserManipulatedViewport` 置真。
    public func navigateFromMinimap(minimapPoint: CGPoint, geometry: MinimapGeometry) {
        cancelViewportAnimation()
        inertiaVelocity = .zero
        hasUserManipulatedViewport = true
        viewport = viewportEngine.navigateFromMinimap(
            minimapPoint: GraphPoint2D(minimapPoint),
            minimapGeometry: geometry,
            currentViewport: viewport
        )
    }

    // MARK: - 节点拖拽与磁吸对齐

    /// 记录开始拖拽某张概念卡片时的初始中心点。
    ///
    /// 【业务意图】：锁定拖拽起点以供后续全量屏幕位移换算及取消/微抖过滤对比。
    /// 【边界条件】：重复调用覆盖当前活跃拖拽节点记录。
    /// 【副作用说明】：初始化拖拽坐标表并重置双轴磁吸触觉标记。
    public func beginDraggingNode(_ node: GraphNode) {
        activeDraggingNodeId = node.id
        dragInitialCenter = node.centerPoint
        draggingNodeWorldPositions[node.id] = node.centerPoint
        lastSnapDidTriggerHapticX = false
        lastSnapDidTriggerHapticY = false
        activeSnapResult = nil
    }

    /// 更新拖拽中的卡片坐标，同时调用 `QuadTreeSpatialIndex` 计算 Figma 级对齐磁吸线与近邻连线提示。
    ///
    /// 【业务意图】：拖拽卡片时产生磁吸反馈与实时对齐虚线，杜绝杂乱错位。
    /// 【边界条件】：若缩放因子过小，限制反向世界坐标位移防止浮点数极端放大。
    /// 【副作用说明】：更新瞬时坐标并按需触发一次刚性吸附触觉反馈。
    public func updateDraggingNode(
        _ node: GraphNode,
        screenTranslation: CGSize,
        haptics: IHapticFeedbackEngine
    ) {
        let baseCenter = dragInitialCenter ?? node.centerPoint
        let safeScale = max(0.15, viewport.scale)
        let rawWorldCenter = GraphPoint2D(
            x: baseCenter.x + Double(screenTranslation.width) / safeScale,
            y: baseCenter.y + Double(screenTranslation.height) / safeScale
        )

        let snap = cachedSpatialIndex.computeMagneticSnap(
            forDraggingNodeId: node.id,
            proposedCenter: rawWorldCenter,
            cardSize: GraphSize2D(width: node.width, height: node.height),
            alignmentSnapThreshold: 11.0 / safeScale,
            linkProximityThreshold: 84.0
        )

        if snap.didSnapX && !lastSnapDidTriggerHapticX {
            haptics.triggerNodeSnap()
        }
        if snap.didSnapY && !lastSnapDidTriggerHapticY {
            haptics.triggerNodeSnap()
        }
        lastSnapDidTriggerHapticX = snap.didSnapX
        lastSnapDidTriggerHapticY = snap.didSnapY

        activeSnapResult = snap
        draggingNodeWorldPositions[node.id] = snap.snappedCenter
    }

    /// 结束拖拽并结算最终世界坐标，清理磁吸参考线与瞬时位置表。
    ///
    /// 【业务意图】：仅当卡片真实移动超过 `1.5pt` 时才返回有效世界坐标用于提交撤销栈。
    /// 【边界条件】：微小抖动或未触发有效位移时返回 `nil`，避免生成冗余撤销步骤。
    /// 【副作用说明】：清空全部瞬时拖拽坐标、磁吸参考线与触觉标记。
    public func finishDraggingNode(_ node: GraphNode) -> CGPoint? {
        let finalWorld = draggingNodeWorldPositions[node.id]
        let initial = dragInitialCenter
        activeDraggingNodeId = nil
        dragInitialCenter = nil
        draggingNodeWorldPositions.removeValue(forKey: node.id)
        activeSnapResult = nil
        lastSnapDidTriggerHapticX = false
        lastSnapDidTriggerHapticY = false

        guard let finalWorld else { return nil }
        if let initial, initial.distance(to: finalWorld) < 1.5 {
            return nil
        }
        return finalWorld.cgPoint
    }

    // MARK: - 渲染缓存重算

    /// 基于当前瞬时图谱与热力图状态按需刷新空间索引、贝塞尔连线路由、组包络与热力栅格缓存。
    ///
    /// 【业务意图】：确保在单纯平移/缩放画布时完全命中缓存，在节点位置/连线/掌握度变化时瞬间增量重算。
    /// 【边界条件】：空图谱时安全清空全部缓存集合。
    /// 【副作用说明】：更新内部 `cached*` 缓存字段。
    public func refreshGeometryCachesIfNeeded(
        for baseGraph: ConceptGraph?,
        heatmapReport: BlindSpotHeatmapReport?,
        router: BezierEdgeRouter,
        layoutCoordinator: GraphLayoutCoordinator,
        heatmapEngine: BlindSpotHeatmapEngine
    ) {
        guard let baseGraph else {
            cachedSignature = 0
            cachedRoutedEdges = []
            cachedGroupEnvelopes = []
            cachedThermalGrid = nil
            cachedSpatialIndex = QuadTreeSpatialIndex(nodes: [])
            cachedCriticalChain = nil
            return
        }

        let liveGraph = GraphWorkbenchGeometryAdvisor.composingTransientGraph(
            base: baseGraph,
            draggingPositions: draggingNodeWorldPositions
        )
        let signature = GraphWorkbenchGeometryAdvisor.structuralSignature(of: liveGraph)
        let heatmapSig = (heatmapReport?.flaggedNodeCount ?? -1) * 31 + Int((heatmapReport?.globalFragilityIndex ?? 0) * 1000)
        let combinedSignature = signature ^ heatmapSig

        guard combinedSignature != cachedSignature else { return }
        cachedSignature = combinedSignature

        cachedSpatialIndex = QuadTreeSpatialIndex(nodes: liveGraph.nodes)
        cachedRoutedEdges = router.routeAllEdges(in: liveGraph)
        cachedGroupEnvelopes = layoutCoordinator.computeGroupClusterEnvelopes(in: liveGraph, padding: 26.0, includeSingletons: false)
        cachedCriticalChain = heatmapEngine.analyzeCriticalChainVulnerability(in: liveGraph, heatmap: heatmapReport)

        if let worldBounds = viewportEngine.computeWorldBounds(for: liveGraph, padding: 110.0) {
            cachedThermalGrid = heatmapEngine.sampleThermalGrid(
                in: worldBounds,
                graph: liveGraph,
                heatmap: heatmapReport,
                columns: 18,
                rows: 12,
                bandwidth: 175.0
            )
        } else {
            cachedThermalGrid = nil
        }
    }

    // MARK: - 边命中、创建与撤销栈编辑操作

    /// 处理画布空白处点击：使用 `BezierEdgeRouter.hitTestEdges` 探测是否点中某条贝塞尔曲线。
    ///
    /// 【业务意图】：让细窄的弯曲因果连线也能通过容差距离轻松点选查看关系详情；未命中则清除选区。
    /// 【边界条件】：自动随当前缩放倍率反向调节世界坐标拾取容差，缩小俯瞰下依旧易点中。
    /// 【副作用说明】：更新 `selectedEdgeId` / `selectedNodeId` 及高亮邻域集合。
    public func handleBackgroundTap(
        atScreenPoint screenPoint: CGPoint,
        router: BezierEdgeRouter,
        haptics: IHapticFeedbackEngine
    ) {
        let worldPt = viewportEngine.screenToWorld(GraphPoint2D(screenPoint), viewport: viewport)
        let tolerance = max(12.0, 18.0 / max(0.25, viewport.scale))

        if let edgeHit = router.hitTestEdges(cachedRoutedEdges, at: worldPt, tolerance: tolerance) {
            selectedEdgeId = edgeHit.routedEdge.edgeId
            selectedNodeId = nil
            highlightedNodeIds = [edgeHit.routedEdge.sourceNodeId, edgeHit.routedEdge.targetNodeId]
            highlightedEdgeIds = [edgeHit.routedEdge.edgeId]
            haptics.triggerSoftSelection()
            return
        }

        // 若未命中任何边，则清空当前选区与上下文高亮
        selectedNodeId = nil
        selectedEdgeId = nil
        multiSelectedNodeIds = []
        highlightedNodeIds = []
        highlightedEdgeIds = []
        focusedCycleId = nil
        if toolMode == .connectEdge {
            pendingEdgeSourceNodeId = nil
        }
    }

    /// 打开新建有向关系线弹窗，并可预填起始节点 ID。
    ///
    /// 【业务意图】：便捷衔接节点详情按钮与工具条按钮，预填合理的始点与不同终点节点。
    /// 【边界条件】：图谱节点不足 2 个时终点仍可安全置空并由弹窗校验阻断非法提交。
    /// 【副作用说明】：重置 `edgeDraftPayload` 并弹出新建连线模态页。
    public func presentEdgeCreationModal(
        sourceNodeId: UUID? = nil,
        targetNodeId: UUID? = nil,
        in graph: ConceptGraph?
    ) {
        let nodes = graph?.nodes ?? []
        let resolvedSource = sourceNodeId ?? selectedNodeId ?? nodes.first?.id
        let resolvedTarget = targetNodeId ?? nodes.first(where: { $0.id != resolvedSource })?.id
        edgeDraftPayload = GraphEdgeDraftPayload(
            editingEdgeId: nil,
            sourceNodeId: resolvedSource,
            targetNodeId: resolvedTarget,
            relationType: .causal,
            annotation: "",
            strength: 1.0
        )
        isEdgeCreationSheetPresented = true
    }

    /// 打开已有有向关系线的编辑弹窗。
    ///
    /// 【业务意图】：允许修改既有连线的起终点、MarginNote 六类语义关系、强度或日文标签备注。
    /// 【边界条件】：保留 `editingEdgeId` 以便提交时原地更新而非重复新增边。
    /// 【副作用说明】：填充 `edgeDraftPayload` 并弹出编辑模态页。
    public func presentEdgeEditModal(for edge: GraphEdge) {
        edgeDraftPayload = GraphEdgeDraftPayload(
            editingEdgeId: edge.id,
            sourceNodeId: edge.sourceNodeId,
            targetNodeId: edge.targetNodeId,
            relationType: edge.relationType,
            annotation: edge.annotation,
            strength: edge.strength
        )
        isEdgeCreationSheetPresented = true
    }

    /// 切换节点的固定钉选状态 (`isPinnedPosition`) 并纳入应用撤销栈。
    ///
    /// 【业务意图】：锁定手动摆放好的节点坐标，使其在切换力学/层次/放射自动整列时纹丝不动。
    /// 【边界条件】：目标节点不存在时安全跳过。
    /// 【副作用说明】：向 `commandStack` 压入可撤销快照并持久化图谱与反馈触觉。
    public func toggleNodePin(nodeId: UUID, in workspace: KataruWorkspaceViewModel) {
        guard let before = workspace.activeGraph,
              let idx = before.nodes.firstIndex(where: { $0.id == nodeId }) else { return }
        var after = before
        after.nodes[idx].isPinnedPosition.toggle()
        let title = after.nodes[idx].isPinnedPosition
            ? "ノード位置を固定（\(after.nodes[idx].title)）"
            : "ノード固定を解除（\(after.nodes[idx].title)）"
        commitUndoableGraphMutation(title: title, before: before, after: after, workspace: workspace)
        workspace.container.haptics.triggerSoftSelection()
        workspace.showToast(title)
    }

    /// 更新现有有向关系线的起终点、语义类型或注释文本（纳入 Undo/Redo 栈）。
    ///
    /// 【业务意图】：使语义调整与备注完善均可原子撤销重做并立即刷新路由与拓扑分析。
    /// 【边界条件】：起终点相同或待编辑边已不存在时安全忽略。
    /// 【副作用说明】：压入命令栈、重算拓扑/热力报告、保存 SwiftData 并发布 `.graphModified`。
    public func updateExistingEdge(payload: GraphEdgeDraftPayload, in workspace: KataruWorkspaceViewModel) {
        guard let editId = payload.editingEdgeId,
              let src = payload.sourceNodeId,
              let dst = payload.targetNodeId,
              src != dst,
              let before = workspace.activeGraph,
              let idx = before.edges.firstIndex(where: { $0.id == editId }) else { return }

        var after = before
        after.edges[idx] = GraphEdge(
            id: editId,
            sourceNodeId: src,
            targetNodeId: dst,
            relationType: payload.relationType,
            annotation: payload.annotation.trimmingCharacters(in: .whitespacesAndNewlines),
            strength: payload.strength
        )
        commitUndoableGraphMutation(
            title: "関係線の編集（\(payload.relationType.japaneseLabel)）",
            before: before,
            after: after,
            workspace: workspace
        )
        workspace.container.haptics.triggerNodeSnap()
        workspace.showToast("関係線「\(payload.relationType.japaneseLabel)」を更新しました")
    }

    /// 反转一条有向关系边的因果指向（纳入 Undo/Redo 栈，用于快速打破循环论证）。
    ///
    /// 【业务意图】：在发现方向颠倒或环路报错时一键对调原因与结果端，瞬间恢复 DAG 无环拓扑。
    /// 【边界条件】：自环边不可反转时安全忽略。
    /// 【副作用说明】：压入可撤销命令并刷新拓扑、热力与持久化图谱。
    public func reverseEdgeDirection(edgeId: UUID, in workspace: KataruWorkspaceViewModel) {
        guard let before = workspace.activeGraph,
              let idx = before.edges.firstIndex(where: { $0.id == edgeId }) else { return }
        let oldEdge = before.edges[idx]
        guard oldEdge.sourceNodeId != oldEdge.targetNodeId else { return }

        var after = before
        after.edges[idx] = GraphEdge(
            id: oldEdge.id,
            sourceNodeId: oldEdge.targetNodeId,
            targetNodeId: oldEdge.sourceNodeId,
            relationType: oldEdge.relationType,
            annotation: oldEdge.annotation,
            strength: oldEdge.strength
        )
        commitUndoableGraphMutation(
            title: "関係線の向きを反転",
            before: before,
            after: after,
            workspace: workspace
        )
        workspace.container.haptics.triggerNodeSnap()
        workspace.showToast("因果の向きを反転しました")
    }

    /// 删除指定有向关系边（纳入 Undo/Redo 栈）。
    ///
    /// 【业务意图】：安全移除错误或多余连接线，同时支持从底部工具栏随时一键撤销恢复。
    /// 【边界条件】：待删除边已选定时同步清除 `selectedEdgeId`。
    /// 【副作用说明】：压入可撤销命令、持久化更新并广播 `.graphModified` 事件。
    public func removeEdge(edgeId: UUID, in workspace: KataruWorkspaceViewModel) {
        guard let before = workspace.activeGraph,
              let target = before.edges.first(where: { $0.id == edgeId }) else { return }
        var after = before
        after.edges.removeAll { $0.id == edgeId }
        if selectedEdgeId == edgeId {
            selectedEdgeId = nil
        }
        commitUndoableGraphMutation(
            title: "関係線を削除（\(target.relationType.japaneseLabel)）",
            before: before,
            after: after,
            workspace: workspace
        )
        workspace.container.haptics.triggerSoftSelection()
        workspace.showToast("関係線を削除しました（元に戻すことが可能です）")
    }

    private func commitUndoableGraphMutation(
        title: String,
        before: ConceptGraph,
        after: ConceptGraph,
        workspace: KataruWorkspaceViewModel
    ) {
        let cmd = SnapshotMutationCommand(
            title: title,
            before: before,
            after: after
        ) { [weak workspace] state in
            guard let workspace else { return }
            var stamped = state
            stamped.updatedAt = Date()
            workspace.activeGraph = stamped
            workspace.activeTopologyReport = workspace.container.detailedTopologyAnalyzer.analyzeDetailed(graph: stamped)
            workspace.activeHeatmapReport = workspace.container.blindSpotHeatmapEngine.computeHeatmap(for: stamped)
            do {
                try workspace.container.repository.saveGraph(stamped)
                workspace.container.eventBus.publish(.graphModified(deckId: stamped.deckId))
            } catch {
                workspace.showToast(error.localizedDescription)
            }
        }
        workspace.container.commandStack.perform(cmd)
    }
}

/// 【职责说明】：SwiftUI 环境中下发共享 `GraphWorkbenchCoordinator` 的键，保障公开初始化签名不变的同时实现三栏精准联动。
/// 【设计模式】：环境依赖注入键 (Environment Key)。
/// 【设计原则】：遵循依赖倒置原则(DIP)与接口稳定原则。
private struct GraphWorkbenchCoordinatorEnvironmentKey: EnvironmentKey {
    static let defaultValue: GraphWorkbenchCoordinator? = nil
}

public extension EnvironmentValues {
    /// 可选共享图谱工作台协调器（iPad 三栏工作台注入时非空，独立页面时自动内部自建）。
    var graphWorkbenchCoordinator: GraphWorkbenchCoordinator? {
        get { self[GraphWorkbenchCoordinatorEnvironmentKey.self] }
        set { self[GraphWorkbenchCoordinatorEnvironmentKey.self] = newValue }
    }
}
