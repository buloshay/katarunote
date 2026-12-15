import SwiftUI

/// 【职责说明】：MarginNote 5 级 2D 交互式概念图解盘主工作台视图（支持自动 Fit-All 居中、贝塞尔多语义连线、盲点脉冲热力图、PencilKit 手绘墨迹、实时 Minimap 与撤销重做栈）。
/// 【设计模式】：外观组合视图 (Workbench Facade View) + 协调器环境适配。
/// 【设计原则】：遵循单一职责原则(SRP)、迪米特法则(LoD)及暗黑/浅色双模式语义令牌铁律。
public struct ConceptGraphWorkbenchView: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.graphWorkbenchCoordinator) private var externalCoordinator

    private let workspace: KataruWorkspaceViewModel
    private let router: AppRouter

    @State private var internalCoordinator = GraphWorkbenchCoordinator()
    @State private var isMinimapCollapsedOnCompact: Bool = false
    @State private var lastPanTranslation: CGSize = .zero
    @State private var lastPinchMagnification: CGFloat = 1.0

    private var coordinator: GraphWorkbenchCoordinator {
        externalCoordinator ?? internalCoordinator
    }

    /// 初始化 2D 概念图解盘主工作台视图。
    ///
    /// 【业务意图】：提供独立的「図解盤」页签或嵌入 iPad 三栏工作台中央的核心知识图谱画布。
    /// 【边界条件】：严格保持 `(workspace: KataruWorkspaceViewModel, router: AppRouter)` 公开签名，不依赖外部必传参数。
    /// 【副作用说明】：视图出现时自动加载活跃专题图谱并执行 Fit-All 居中计算。
    public init(workspace: KataruWorkspaceViewModel, router: AppRouter) {
        self.workspace = workspace
        self.router = router
    }

    public var body: some View {
        let coord = coordinator
        let baseGraph = workspace.activeGraph
        let liveGraph = baseGraph.map {
            GraphWorkbenchGeometryAdvisor.composingTransientGraph(
                base: $0,
                draggingPositions: coord.draggingNodeWorldPositions
            )
        }
        let needsAnimationTick = (coord.activeViewportAnimationTarget != nil || coord.inertiaVelocity.magnitude >= 8.0)

        GeometryReader { proxy in
            let canvasSize = proxy.size

            ZStack {
                // Layer 0: 越前和纸 / 深夜墨黑底纹 + 自适应坐标系点阵
                palette.canvas
                    .ignoresSafeArea()
                GraphWorldGridCanvas(viewport: coord.viewport)

                if let liveGraph {
                    // Layer 1: 分组包络框 + 高斯核密度盲点热力场底晕
                    GraphThermalAndGroupLayerCanvas(
                        viewport: coord.viewport,
                        groupEnvelopes: coord.cachedGroupEnvelopes,
                        showGroupEnvelopes: coord.showGroupEnvelopes,
                        isHeatmapEnabled: coord.isHeatmapEnabled,
                        thermalGrid: coord.cachedThermalGrid,
                        heatmapReport: workspace.activeHeatmapReport,
                        nodes: liveGraph.nodes
                    )

                    // Layer 2: 交互平移/缩放/点选空白/框选捕获底板
                    canvasGestureCaptureLayer(canvasSize: canvasSize, liveGraph: liveGraph, coord: coord)

                    // Layer 3: 贝塞尔多语义有向连线、尾端符号、箭头、标签胶囊与磁吸导引线
                    GraphBezierEdgesCanvas(
                        routedEdges: coord.cachedRoutedEdges,
                        nodes: liveGraph.nodes,
                        edgeRouter: workspace.container.bezierEdgeRouter,
                        viewport: coord.viewport,
                        selectedEdgeId: coord.selectedEdgeId,
                        highlightedEdgeIds: coord.highlightedEdgeIds,
                        hasActiveHighlightContext: !coord.highlightedNodeIds.isEmpty || !coord.highlightedEdgeIds.isEmpty,
                        cyclicEdgeIds: activeCyclicEdgeIds,
                        isHeatmapEnabled: coord.isHeatmapEnabled,
                        heatmapReport: workspace.activeHeatmapReport,
                        showEdgeLabels: coord.showEdgeLabels,
                        snapGuides: coord.activeSnapResult?.activeGuides ?? [],
                        pendingEdgeSourcePointWorld: pendingSourceNodeCenter(in: liveGraph, coord: coord),
                        liveEdgeTargetPointWorld: coord.liveEdgeDraftTargetPointWorld,
                        marqueeScreenRect: currentMarqueeRect(coord: coord)
                    )

                    // Layer 4: 精致纸墨概念卡片节点层
                    nodeCardsLayer(liveGraph: liveGraph, coord: coord)

                    // Layer 5: PencilKit 世界坐标手绘墨迹批注叠加层
                    GraphInkAnnotationOverlayView(
                        graphId: liveGraph.id,
                        inkDrawingData: liveGraph.inkDrawingData,
                        viewport: coord.viewport,
                        isInkInteractive: coord.isInkOverlayEnabled,
                        brushStyle: coord.inkBrushStyle,
                        brushWidth: coord.inkBrushWidth,
                        clearGeneration: coord.inkClearGeneration
                    ) { updatedData in
                        workspace.updateGraphInkData(updatedData)
                    }
                } else {
                    emptyGraphStateView
                }

                // Layer 6: 悬浮专业 HUD 控制层（顶部栏、详情卡、Minimap、底部胶囊工具条）
                floatingControlsOverlay(canvasSize: canvasSize, liveGraph: liveGraph, coord: coord)
            }
            .clipped()
            .onAppear {
                bootstrapIfNeeded(canvasSize: canvasSize)
            }
            .onChange(of: proxy.size) { _, newSize in
                coordinator.synchronizeViewportForGraphOrResize(graph: workspace.activeGraph, canvasSize: newSize)
            }
            .onChange(of: workspace.activeGraph?.id) { _, _ in
                coordinator.synchronizeViewportForGraphOrResize(graph: workspace.activeGraph, canvasSize: proxy.size)
                refreshCaches()
            }
            .onChange(of: workspace.activeGraph?.updatedAt) { _, _ in
                refreshCaches()
            }
            .onChange(of: coordinator.draggingNodeWorldPositions.count) { _, _ in
                refreshCaches()
            }
            .onChange(of: coordinator.activeDraggingNodeId) { _, _ in
                refreshCaches()
            }
            .onChange(of: workspace.activeHeatmapReport?.flaggedNodeCount) { _, _ in
                refreshCaches()
            }
            .onChange(of: workspace.activeConceptId) { _, newConceptId in
                if canvasSize.width >= 520 {
                    syncExternalConceptSelection(newConceptId)
                }
            }
            .overlay {
                TimelineView(.animation(paused: !needsAnimationTick)) { timeline in
                    Color.clear
                        .frame(width: 0, height: 0)
                        .allowsHitTesting(false)
                        .onChange(of: timeline.date) { _, now in
                            coordinator.stepFrameAnimations(at: now, graph: workspace.activeGraph)
                        }
                }
            }
            .sheet(isPresented: Bindable(coord).isEdgeCreationSheetPresented) {
                if let graph = workspace.activeGraph {
                    GraphCreateEdgeSheet(
                        nodes: graph.nodes,
                        initialPayload: coord.edgeDraftPayload
                    ) { submitted in
                        if submitted.editingEdgeId != nil {
                            coord.updateExistingEdge(payload: submitted, in: workspace)
                        } else if let src = submitted.sourceNodeId, let dst = submitted.targetNodeId {
                            workspace.addGraphEdge(
                                from: src,
                                to: dst,
                                relation: submitted.relationType,
                                annotation: submitted.annotation.trimmingCharacters(in: .whitespacesAndNewlines)
                            )
                            coord.toolMode = .navigateAndSelect
                            coord.pendingEdgeSourceNodeId = nil
                        }
                    }
                }
            }
            .sheet(isPresented: Bindable(coord).isNewNodeSheetPresented) {
                GraphCreateNodeSheet(
                    defaultDiscipline: workspace.activeDeck?.discipline ?? workspace.activeConcept?.discipline ?? .appliedIT
                ) { title, rubyTitle, discipline, thesis, excerpt in
                    workspace.createNewConcept(
                        title: title,
                        rubyTitle: rubyTitle,
                        discipline: discipline,
                        coreThesis: thesis,
                        excerptText: excerpt
                    )
                }
            }
            .sheet(isPresented: Bindable(coord).isTopologyInspectorPresented) {
                if let graph = workspace.activeGraph,
                   let topology = workspace.activeTopologyReport,
                   let heatmap = workspace.activeHeatmapReport {
                    let groupRisks = workspace.container.blindSpotHeatmapEngine.summarizeGroupThermalRisks(
                        in: graph,
                        heatmap: heatmap
                    )
                    GraphTopologyAndHeatmapSheet(
                        graph: graph,
                        topology: topology,
                        heatmap: heatmap,
                        criticalChain: coord.cachedCriticalChain,
                        groupRisks: groupRisks,
                        onFocusNodes: { nodeIds, edgeIds in
                            if nodeIds.count == 1, let single = nodeIds.first {
                                coord.focusOnNode(nodeId: single, in: graph)
                            } else {
                                coord.focusOnSubgraph(nodeIds: nodeIds, edgeIds: edgeIds, in: graph)
                            }
                        },
                        onReverseCycleEdge: { edgeId in
                            coord.reverseEdgeDirection(edgeId: edgeId, in: workspace)
                        }
                    )
                }
            }
        }
    }

    // MARK: - 画布手势捕获与节点层

    private func canvasGestureCaptureLayer(
        canvasSize: CGSize,
        liveGraph: ConceptGraph,
        coord: GraphWorkbenchCoordinator
    ) -> some View {
        Color.clear
            .contentShape(Rectangle())
            .allowsHitTesting(!coord.isInkOverlayEnabled)
            .gesture(
                SpatialTapGesture(count: 2)
                    .onEnded { value in
                        guard !coord.isInkOverlayEnabled else { return }
                        if coord.viewport.scale >= 1.45 {
                            coord.performFitAll(graph: workspace.activeGraph, animated: true)
                        } else {
                            coord.zoomBy(factor: 1.45, aroundScreenPoint: GraphPoint2D(value.location))
                        }
                        workspace.container.haptics.triggerSoftSelection()
                    }
            )
            .simultaneousGesture(
                SpatialTapGesture(count: 1)
                    .onEnded { value in
                        guard !coord.isInkOverlayEnabled else { return }
                        coord.handleBackgroundTap(
                            atScreenPoint: value.location,
                            router: workspace.container.bezierEdgeRouter,
                            haptics: workspace.container.haptics
                        )
                    }
            )
            .simultaneousGesture(
                DragGesture(minimumDistance: 6)
                    .onChanged { value in
                        guard !coord.isInkOverlayEnabled else { return }
                        if coord.toolMode == .marqueeSelect {
                            if coord.marqueeStartScreen == nil {
                                coord.marqueeStartScreen = value.startLocation
                            }
                            coord.marqueeCurrentScreen = value.location
                        } else {
                            let stepDelta = CGSize(
                                width: value.translation.width - lastPanTranslation.width,
                                height: value.translation.height - lastPanTranslation.height
                            )
                            lastPanTranslation = value.translation
                            coord.panBy(screenDelta: stepDelta, graph: liveGraph)
                        }
                    }
                    .onEnded { value in
                        guard !coord.isInkOverlayEnabled else {
                            lastPanTranslation = .zero
                            return
                        }
                        if coord.toolMode == .marqueeSelect {
                            if let rect = currentMarqueeRect(coord: coord) {
                                let matched = GraphWorkbenchGeometryAdvisor.nodesInMarqueeScreenRect(
                                    rect,
                                    viewport: coord.viewport,
                                    spatialIndex: coord.cachedSpatialIndex
                                )
                                coord.multiSelectedNodeIds = matched
                                coord.highlightedNodeIds = matched
                                if matched.count == 1 {
                                    coord.selectedNodeId = matched.first
                                }
                                workspace.container.haptics.triggerSoftSelection()
                            }
                            coord.marqueeStartScreen = nil
                            coord.marqueeCurrentScreen = nil
                            coord.toolMode = .navigateAndSelect
                        } else {
                            lastPanTranslation = .zero
                            // 注入基于 predictedEndTranslation 的平滑物理惯性滑移
                            let vx = Double(value.predictedEndTranslation.width - value.translation.width) * 2.4
                            let vy = Double(value.predictedEndTranslation.height - value.translation.height) * 2.4
                            let vel = GraphVector2D(dx: vx, dy: vy).clamped(maxLength: 1400.0)
                            if vel.magnitude > 28.0 {
                                coord.inertiaVelocity = vel
                                coord.lastInertiaTickDate = Date()
                            }
                        }
                    }
            )
            .simultaneousGesture(
                MagnifyGesture()
                    .onChanged { value in
                        guard !coord.isInkOverlayEnabled else { return }
                        let stepFactor = Double(value.magnification / max(0.05, lastPinchMagnification))
                        lastPinchMagnification = value.magnification
                        let centerPt = GraphPoint2D(
                            x: Double(canvasSize.width) * 0.5,
                            y: Double(canvasSize.height) * 0.5
                        )
                        coord.zoomBy(factor: stepFactor, aroundScreenPoint: centerPt)
                    }
                    .onEnded { _ in
                        lastPinchMagnification = 1.0
                    }
            )
    }

    private func nodeCardsLayer(liveGraph: ConceptGraph, coord: GraphWorkbenchCoordinator) -> some View {
        let lod = coord.viewport.semanticLOD
        let hasHighlightContext = !coord.highlightedNodeIds.isEmpty || !coord.highlightedEdgeIds.isEmpty
        let cyclicSet = Set(workspace.activeTopologyReport?.summary.cyclicNodeIds ?? [])
        let metricsById = Dictionary(
            uniqueKeysWithValues: (workspace.activeTopologyReport?.nodeMetrics ?? []).map { ($0.nodeId, $0) }
        )
        let linkSnapId = coord.activeSnapResult?.nearestLinkCandidateId

        return ZStack {
            ForEach(liveGraph.nodes) { node in
                let screenPoint = coord.viewport.worldToScreenTransform.apply(to: node.centerPoint).cgPoint
                let isSelected = (coord.selectedNodeId == node.id)
                let isMulti = coord.multiSelectedNodeIds.contains(node.id)
                let isHighlighted = coord.highlightedNodeIds.contains(node.id)
                let isDimmed = hasHighlightContext && !isSelected && !isHighlighted && !isMulti

                GraphNodeCardView(
                    node: node,
                    lodLevel: lod,
                    isSelected: isSelected,
                    isMultiSelected: isMulti,
                    isHighlighted: isHighlighted,
                    isDimmed: isDimmed,
                    isCyclicMember: cyclicSet.contains(node.id),
                    isHeatmapEnabled: coord.isHeatmapEnabled,
                    nodeHeat: workspace.activeHeatmapReport?.nodeHeats[node.id],
                    structuralRole: metricsById[node.id]?.role,
                    isLinkSource: coord.pendingEdgeSourceNodeId == node.id,
                    isLinkSnapCandidate: linkSnapId == node.id,
                    isInteractive: !coord.isInkOverlayEnabled,
                    onTapSelect: {
                        handleNodeTap(node, in: liveGraph, coord: coord)
                    },
                    onDoubleTapStudio: {
                        openNodeInStudio(node, in: liveGraph)
                    },
                    onDragChanged: { translation in
                        if coord.activeDraggingNodeId != node.id {
                            coord.beginDraggingNode(node)
                        }
                        coord.updateDraggingNode(
                            node,
                            screenTranslation: translation,
                            haptics: workspace.container.haptics
                        )
                    },
                    onDragEnded: { translation in
                        coord.updateDraggingNode(
                            node,
                            screenTranslation: translation,
                            haptics: workspace.container.haptics
                        )
                        if let committedPoint = coord.finishDraggingNode(node) {
                            workspace.moveGraphNode(nodeId: node.id, to: committedPoint)
                        }
                    },
                    onFocusNode: {
                        coord.focusOnNode(nodeId: node.id, in: liveGraph)
                        workspace.container.haptics.triggerSoftSelection()
                    },
                    onStartConnectEdge: {
                        coord.toolMode = .connectEdge
                        coord.pendingEdgeSourceNodeId = node.id
                        coord.selectedNodeId = node.id
                        workspace.container.haptics.triggerSoftSelection()
                        workspace.showToast("「\(node.title)」から接続する終点カードをタップしてください")
                    },
                    onTogglePin: {
                        coord.toggleNodePin(nodeId: node.id, in: workspace)
                    },
                    onOpenOral: {
                        selectLinkedConceptOrFallback(for: node)
                        router.isBlankRecallPresented = true
                        router.navigate(to: .oral, conceptId: workspace.activeConceptId)
                    }
                )
                .scaleEffect(CGFloat(coord.viewport.scale), anchor: .center)
                .position(screenPoint)
                .zIndex(isSelected ? 20 : (coord.activeDraggingNodeId == node.id ? 30 : (isHighlighted ? 10 : 1)))
            }
        }
    }

    // MARK: - 悬浮 HUD 控制层（零重叠自适应布局）

    private func floatingControlsOverlay(
        canvasSize: CGSize,
        liveGraph: ConceptGraph?,
        coord: GraphWorkbenchCoordinator
    ) -> some View {
        let isCompactWidth = canvasSize.width < 660

        return VStack(spacing: 0) {
            // 顶部极简浮条
            VStack(spacing: 6) {
                GraphTopFloatingBar(
                    decks: workspace.decks,
                    activeDeck: workspace.activeDeck,
                    activeLayoutMode: liveGraph?.layoutMode ?? .hierarchicalCausal,
                    topologyReport: workspace.activeTopologyReport,
                    heatmapReport: workspace.activeHeatmapReport,
                    isHeatmapEnabled: coord.isHeatmapEnabled,
                    availableWidth: canvasSize.width,
                    onSelectDeck: { deck in
                        workspace.selectDeck(deck)
                        workspace.container.haptics.triggerSoftSelection()
                    },
                    onSelectLayoutMode: { mode in
                        let layoutSize = GraphCanvasSize(
                            width: max(840, Double(canvasSize.width) * 1.15),
                            height: max(580, Double(canvasSize.height) * 1.15)
                        )
                        workspace.applyGraphLayout(mode, canvasSize: layoutSize)
                        refreshCaches()
                        coord.performFitAll(graph: workspace.activeGraph, animated: true)
                    },
                    onTapTopologyHealth: {
                        coord.isTopologyInspectorPresented = true
                        workspace.container.haptics.triggerSoftSelection()
                    }
                )

                // 工具辅助子浮条（手绘墨迹笔刷 或 交互式连线模式提示）
                if coord.isInkOverlayEnabled {
                    GraphInkToolbarStrip(
                        selectedBrush: Bindable(coord).inkBrushStyle,
                        brushWidth: Bindable(coord).inkBrushWidth,
                        hasInkStrokes: !(liveGraph?.inkDrawingData?.isEmpty ?? true),
                        onClearInk: {
                            coord.inkClearGeneration += 1
                            workspace.updateGraphInkData(nil)
                            workspace.container.haptics.triggerSoftSelection()
                        },
                        onFinishInkMode: {
                            withAnimation(KataruMotion.snappySpring) {
                                coord.isInkOverlayEnabled = false
                                coord.toolMode = .navigateAndSelect
                            }
                        }
                    )
                    .padding(.horizontal, 12)
                    .transition(.move(edge: .top).combined(with: .opacity))
                } else if coord.toolMode == .connectEdge {
                    connectEdgeGuidanceBanner(in: liveGraph, coord: coord)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }

            Spacer(minLength: 8)

            // 底部层：详情卡 + Minimap + 底部居中操作胶囊（严格分栏/堆叠防止任何遮挡）
            VStack(spacing: 8) {
                if let liveGraph {
                    bottomMiddleAccessoryArea(
                        canvasSize: canvasSize,
                        isCompactWidth: isCompactWidth,
                        liveGraph: liveGraph,
                        coord: coord
                    )
                }

                GraphBottomFloatingToolbar(
                    canUndo: workspace.container.commandStack.canUndo,
                    canRedo: workspace.container.commandStack.canRedo,
                    isHeatmapEnabled: coord.isHeatmapEnabled,
                    isInkEnabled: coord.isInkOverlayEnabled,
                    isConnectMode: coord.toolMode == .connectEdge,
                    availableWidth: canvasSize.width,
                    onUndo: {
                        workspace.undoGraphOrEdit()
                    },
                    onRedo: {
                        workspace.redoGraphOrEdit()
                    },
                    onFitAll: {
                        coord.performFitAll(graph: workspace.activeGraph, animated: true)
                        workspace.container.haptics.triggerSoftSelection()
                    },
                    onCreateEdge: {
                        coord.presentEdgeCreationModal(in: workspace.activeGraph)
                        workspace.container.haptics.triggerSoftSelection()
                    },
                    onToggleHeatmap: {
                        withAnimation(KataruMotion.snappySpring) {
                            coord.isHeatmapEnabled.toggle()
                        }
                        workspace.container.haptics.triggerSoftSelection()
                    },
                    onToggleInk: {
                        withAnimation(KataruMotion.snappySpring) {
                            coord.isInkOverlayEnabled.toggle()
                            coord.toolMode = coord.isInkOverlayEnabled ? .inkAnnotation : .navigateAndSelect
                        }
                        workspace.container.haptics.triggerSoftSelection()
                    },
                    onCreateNode: {
                        coord.isNewNodeSheetPresented = true
                        workspace.container.haptics.triggerSoftSelection()
                    }
                )
            }
            .padding(.horizontal, isCompactWidth ? 10 : 16)
            .padding(.bottom, isCompactWidth ? 10 : 14)
        }
    }

    @ViewBuilder
    private func bottomMiddleAccessoryArea(
        canvasSize: CGSize,
        isCompactWidth: Bool,
        liveGraph: ConceptGraph,
        coord: GraphWorkbenchCoordinator
    ) -> some View {
        let minimapSize = isCompactWidth
            ? GraphSize2D(width: 126, height: 86)
            : GraphSize2D(width: 156, height: 108)
        let minimapGeo = workspace.container.viewportTransformEngine.buildMinimapGeometry(
            graph: liveGraph,
            viewport: coord.viewport,
            minimapSize: minimapSize,
            selectedNodeIds: coord.selectedNodeId.map { [$0] } ?? coord.multiSelectedNodeIds
        )

        let selectedNode = coord.selectedNodeId.flatMap { id in liveGraph.nodes.first { $0.id == id } }
        let selectedEdge = coord.selectedEdgeId.flatMap { id in liveGraph.edges.first { $0.id == id } }
        let hasDetailCard = (selectedNode != nil || selectedEdge != nil)

        if isCompactWidth {
            VStack(alignment: .trailing, spacing: 8) {
                HStack {
                    Spacer()
                    GraphMinimapHUDView(
                        geometry: minimapGeo,
                        viewport: coord.viewport,
                        isHeatmapEnabled: coord.isHeatmapEnabled,
                        isCollapsed: hasDetailCard ? true : isMinimapCollapsedOnCompact,
                        onToggleCollapsed: {
                            withAnimation(KataruMotion.snappySpring) {
                                isMinimapCollapsedOnCompact.toggle()
                            }
                        },
                        onNavigatePoint: { pt, geo in
                            coord.navigateFromMinimap(minimapPoint: pt, geometry: geo)
                        },
                        onZoomStep: { factor in
                            coord.stepZoom(byMultiplier: factor)
                        },
                        onFitAll: {
                            coord.performFitAll(graph: workspace.activeGraph, animated: true)
                        }
                    )
                }

                if let selectedNode {
                    selectedNodeCard(for: selectedNode, in: liveGraph, coord: coord)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else if let selectedEdge {
                    selectedEdgeCard(for: selectedEdge, in: liveGraph, coord: coord)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        } else {
            HStack(alignment: .bottom, spacing: 14) {
                if let selectedNode {
                    selectedNodeCard(for: selectedNode, in: liveGraph, coord: coord)
                        .frame(maxWidth: min(420, canvasSize.width * 0.56))
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else if let selectedEdge {
                    selectedEdgeCard(for: selectedEdge, in: liveGraph, coord: coord)
                        .frame(maxWidth: min(400, canvasSize.width * 0.52))
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                Spacer(minLength: 8)

                GraphMinimapHUDView(
                    geometry: minimapGeo,
                    viewport: coord.viewport,
                    isHeatmapEnabled: coord.isHeatmapEnabled,
                    isCollapsed: isMinimapCollapsedOnCompact,
                    onToggleCollapsed: {
                        withAnimation(KataruMotion.snappySpring) {
                            isMinimapCollapsedOnCompact.toggle()
                        }
                    },
                    onNavigatePoint: { pt, geo in
                        coord.navigateFromMinimap(minimapPoint: pt, geometry: geo)
                    },
                    onZoomStep: { factor in
                        coord.stepZoom(byMultiplier: factor)
                    },
                    onFitAll: {
                        coord.performFitAll(graph: workspace.activeGraph, animated: true)
                    }
                )
            }
        }
    }

    private func selectedNodeCard(
        for node: GraphNode,
        in liveGraph: ConceptGraph,
        coord: GraphWorkbenchCoordinator
    ) -> some View {
        let linkedConcept = node.conceptId.flatMap { cid in
            workspace.concepts.first { $0.id == cid }
        }
        let neighborIds = GraphWorkbenchGeometryAdvisor.oneHopNeighborhood(of: node.id, in: liveGraph).nodeIds
        let neighborTitles = liveGraph.nodes
            .filter { $0.id != node.id && neighborIds.contains($0.id) }
            .map(\.title)
        let metrics = workspace.activeTopologyReport?.nodeMetrics.first { $0.nodeId == node.id }

        return GraphSelectedNodeFloatingCard(
            node: node,
            linkedConcept: linkedConcept,
            connectedNodeTitles: neighborTitles,
            nodeHeat: workspace.activeHeatmapReport?.nodeHeats[node.id],
            nodeMetrics: metrics,
            showRuby: workspace.profile.showRubyAnnotations,
            isExpanded: coord.isNodeDetailExpanded,
            onToggleExpanded: {
                withAnimation(KataruMotion.snappySpring) {
                    coord.isNodeDetailExpanded.toggle()
                }
            },
            onClose: {
                withAnimation(KataruMotion.gentleEase) {
                    coord.selectedNodeId = nil
                    coord.highlightedNodeIds = []
                    coord.highlightedEdgeIds = []
                }
            },
            onOpenStudio: {
                openNodeInStudio(node, in: liveGraph)
            },
            onFocusNode: {
                coord.focusOnNode(nodeId: node.id, in: liveGraph)
            },
            onStartConnectEdge: {
                coord.presentEdgeCreationModal(sourceNodeId: node.id, in: liveGraph)
            }
        )
    }

    private func selectedEdgeCard(
        for edge: GraphEdge,
        in liveGraph: ConceptGraph,
        coord: GraphWorkbenchCoordinator
    ) -> some View {
        let srcTitle = liveGraph.nodes.first { $0.id == edge.sourceNodeId }?.title ?? "始点"
        let dstTitle = liveGraph.nodes.first { $0.id == edge.targetNodeId }?.title ?? "終点"
        return GraphSelectedEdgeFloatingCard(
            edge: edge,
            sourceTitle: srcTitle,
            targetTitle: dstTitle,
            fragility: workspace.activeHeatmapReport?.edgeHeats[edge.id],
            onEdit: {
                coord.presentEdgeEditModal(for: edge)
            },
            onReverse: {
                coord.reverseEdgeDirection(edgeId: edge.id, in: workspace)
            },
            onDelete: {
                coord.removeEdge(edgeId: edge.id, in: workspace)
            },
            onClose: {
                withAnimation(KataruMotion.gentleEase) {
                    coord.selectedEdgeId = nil
                    coord.highlightedNodeIds = []
                    coord.highlightedEdgeIds = []
                }
            }
        )
    }

    private func connectEdgeGuidanceBanner(in liveGraph: ConceptGraph?, coord: GraphWorkbenchCoordinator) -> some View {
        let sourceTitle = coord.pendingEdgeSourceNodeId.flatMap { sid in
            liveGraph?.nodes.first(where: { $0.id == sid })?.title
        }
        let message = sourceTitle.map { "始点「\($0)」→ 終点となるカードをタップしてください" }
            ?? "始点となる概念カードをタップしてください"

        return HStack(spacing: 8) {
            Image(systemName: "arrow.up.right.circle.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(palette.vermilion)
            Text(message)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)

            Spacer(minLength: 4)

            Button("詳細作成") {
                coord.presentEdgeCreationModal(sourceNodeId: coord.pendingEdgeSourceNodeId, in: liveGraph)
            }
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(palette.indigo)

            Button("終了") {
                coord.toolMode = .navigateAndSelect
                coord.pendingEdgeSourceNodeId = nil
            }
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(palette.vermilion)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(
            Capsule(style: .continuous)
                .fill(palette.surfaceElevated.opacity(0.94))
                .overlay(Capsule(style: .continuous).strokeBorder(palette.vermilion.opacity(0.45), lineWidth: 1))
        )
        .shadow(color: palette.shadowColor, radius: 8, x: 0, y: 3)
        .padding(.horizontal, 12)
    }

    private var emptyGraphStateView: some View {
        VStack(spacing: KataruSpacing.md) {
            SumiEmptyStateIllustration(
                kind: .emptyLibrary,
                title: "図解キャンバスが待機中です",
                subtitle: "左上のテーマを切り替えるか、下の追加ボタンから概念カードを配置してください。"
            )
        }
    }

    // MARK: - 交互联动与状态同步逻辑

    private var activeCyclicEdgeIds: Set<UUID> {
        guard let cycles = workspace.activeTopologyReport?.elementaryCycles else { return [] }
        return Set(cycles.flatMap(\.edgeIds))
    }

    private func pendingSourceNodeCenter(in graph: ConceptGraph, coord: GraphWorkbenchCoordinator) -> GraphPoint2D? {
        guard coord.toolMode == .connectEdge,
              let srcId = coord.pendingEdgeSourceNodeId else { return nil }
        return graph.nodes.first(where: { $0.id == srcId })?.centerPoint
    }

    private func currentMarqueeRect(coord: GraphWorkbenchCoordinator) -> CGRect? {
        guard let p0 = coord.marqueeStartScreen, let p1 = coord.marqueeCurrentScreen else { return nil }
        return CGRect(
            x: min(p0.x, p1.x),
            y: min(p0.y, p1.y),
            width: abs(p1.x - p0.x),
            height: abs(p1.y - p0.y)
        )
    }

    private func bootstrapIfNeeded(canvasSize: CGSize) {
        if workspace.activeGraph == nil, let deck = workspace.activeDeck {
            workspace.loadGraph(for: deck.id)
        }
        coordinator.synchronizeViewportForGraphOrResize(graph: workspace.activeGraph, canvasSize: canvasSize)
        refreshCaches()
        if canvasSize.width >= 520, let cid = workspace.activeConceptId {
            syncExternalConceptSelection(cid)
        }
    }

    private func refreshCaches() {
        coordinator.refreshGeometryCachesIfNeeded(
            for: workspace.activeGraph,
            heatmapReport: workspace.activeHeatmapReport,
            router: workspace.container.bezierEdgeRouter,
            layoutCoordinator: workspace.container.graphLayoutCoordinator,
            heatmapEngine: workspace.container.blindSpotHeatmapEngine
        )
    }

    private func handleNodeTap(
        _ node: GraphNode,
        in liveGraph: ConceptGraph,
        coord: GraphWorkbenchCoordinator
    ) {
        if coord.toolMode == .connectEdge {
            if let sourceId = coord.pendingEdgeSourceNodeId {
                if sourceId == node.id {
                    coord.pendingEdgeSourceNodeId = nil
                    workspace.container.haptics.triggerSoftSelection()
                } else {
                    coord.presentEdgeCreationModal(sourceNodeId: sourceId, targetNodeId: node.id, in: liveGraph)
                    coord.pendingEdgeSourceNodeId = nil
                }
            } else {
                coord.pendingEdgeSourceNodeId = node.id
                workspace.container.haptics.triggerSoftSelection()
            }
            return
        }

        withAnimation(KataruMotion.snappySpring) {
            coord.selectedNodeId = node.id
            coord.selectedEdgeId = nil
            coord.multiSelectedNodeIds = []
            coord.isNodeDetailExpanded = true
            let neighbor = GraphWorkbenchGeometryAdvisor.oneHopNeighborhood(of: node.id, in: liveGraph)
            coord.highlightedNodeIds = neighbor.nodeIds
            coord.highlightedEdgeIds = neighbor.edgeIds
        }
        selectLinkedConceptOrFallback(for: node)
        workspace.container.haptics.triggerSoftSelection()
    }

    private func selectLinkedConceptOrFallback(for node: GraphNode) {
        if let cid = node.conceptId,
           let concept = workspace.concepts.first(where: { $0.id == cid }) {
            if workspace.activeConceptId != concept.id {
                workspace.selectConcept(concept)
            }
            router.selectedConceptId = concept.id
        }
    }

    private func openNodeInStudio(_ node: GraphNode, in liveGraph: ConceptGraph) {
        if let cid = node.conceptId,
           let concept = workspace.concepts.first(where: { $0.id == cid }) {
            workspace.selectConcept(concept)
            router.navigate(to: .studio, conceptId: concept.id)
            workspace.container.haptics.triggerStageAdvance()
            return
        }

        // 若该图谱节点是尚未独立建卡的子概念，则直接按其标题与邻域创建概念ノート并进入執筆工房
        let neighborTitles = liveGraph.edges.compactMap { edge -> String? in
            if edge.sourceNodeId == node.id {
                return liveGraph.nodes.first(where: { $0.id == edge.targetNodeId })?.title
            } else if edge.targetNodeId == node.id {
                return liveGraph.nodes.first(where: { $0.id == edge.sourceNodeId })?.title
            }
            return nil
        }
        let defaultThesis = node.subtitle.isEmpty
            ? "「\(node.title)」がどのように全体の因果構造を支えているかを自分の言葉で説明します。"
            : "\(node.subtitle)（関連概念：\(neighborTitles.prefix(2).joined(separator: "・"))）"
        let discipline = workspace.activeDeck?.discipline ?? workspace.activeConcept?.discipline ?? .appliedIT

        workspace.createNewConcept(
            title: node.title,
            rubyTitle: node.title,
            discipline: discipline,
            coreThesis: defaultThesis,
            excerptText: node.subtitle
        )
        router.navigate(to: .studio, conceptId: workspace.activeConceptId)
        workspace.container.haptics.triggerStageAdvance()
    }

    private func syncExternalConceptSelection(_ conceptId: UUID?) {
        guard let conceptId,
              let graph = workspace.activeGraph else { return }
        let concept = workspace.concepts.first { $0.id == conceptId }
        guard let matchedNode = GraphWorkbenchGeometryAdvisor.resolveGraphNode(
            for: conceptId,
            conceptTitle: concept?.title,
            in: graph
        ) else { return }

        if coordinator.selectedNodeId != matchedNode.id {
            coordinator.selectedNodeId = matchedNode.id
            coordinator.selectedEdgeId = nil
            coordinator.highlightedNodeIds = []
            coordinator.highlightedEdgeIds = []
        }
    }
}
