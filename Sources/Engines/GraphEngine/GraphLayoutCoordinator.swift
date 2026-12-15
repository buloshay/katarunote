import Foundation

/// 【职责说明】：2D 图谱布局策略通用配置选项，统一控制卡片间距、画布边距、对齐方向与碰撞消解强度。
/// 【设计模式】：参数对象 (Parameter Object)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)。
public struct GraphLayoutOptions: Codable, Hashable, Sendable {
    /// 卡片外接矩形四周要求保留的最小净空边距（pt）。
    public var cardClearancePadding: Double
    /// 布局边界相对画布边缘的安全留白（pt）。
    public var canvasMargin: Double
    /// 是否强制在所有策略结束后执行矩形分离防重叠扫掠。
    public var enforceOverlapElimination: Bool
    /// 是否对 `groupLabel` 相同的概念卡片施加集群凝聚偏好。
    public var clusterByGroupLabel: Bool
    /// 分层因果布局的优先推进方向（默认自上而下，支持自左向右）。
    public var preferLeftToRightHierarchy: Bool
    /// 显式指定的放射布局中心焦点节点 ID（可选）。
    public var preferredFocalNodeId: UUID?

    public static let standard = GraphLayoutOptions()

    public init(
        cardClearancePadding: Double = 28.0,
        canvasMargin: Double = 56.0,
        enforceOverlapElimination: Bool = true,
        clusterByGroupLabel: Bool = true,
        preferLeftToRightHierarchy: Bool = false,
        preferredFocalNodeId: UUID? = nil
    ) {
        self.cardClearancePadding = max(4.0, cardClearancePadding)
        self.canvasMargin = max(16.0, canvasMargin)
        self.enforceOverlapElimination = enforceOverlapElimination
        self.clusterByGroupLabel = clusterByGroupLabel
        self.preferLeftToRightHierarchy = preferLeftToRightHierarchy
        self.preferredFocalNodeId = preferredFocalNodeId
    }
}

/// 【职责说明】：单个局部布局策略执行完成后产出的结构化几何成果与辅助路径点。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct GraphStrategyExecutionResult: Hashable, Sendable {
    public let nodes: [GraphNode]
    /// 某些分层或放射算法为长跨边生成的建议中间拐点（可供曲线路由参考）。
    public let suggestedEdgeWaypoints: [UUID: [GraphPoint2D]]
    public let iterationCount: Int
    public let converged: Bool
    public let strategyNote: String

    public init(
        nodes: [GraphNode],
        suggestedEdgeWaypoints: [UUID: [GraphPoint2D]] = [:],
        iterationCount: Int = 1,
        converged: Bool = true,
        strategyNote: String = ""
    ) {
        self.nodes = nodes
        self.suggestedEdgeWaypoints = suggestedEdgeWaypoints
        self.iterationCount = iterationCount
        self.converged = converged
        self.strategyNote = strategyNote
    }
}

/// 【职责说明】：可插拔的 2D 图谱布局策略接口（力导向 / Sugiyama 分层 / 放射状导图均遵循此契约）。
/// 【设计模式】：策略模式接口 (Strategy Interface)。
/// 【设计原则】：遵循开闭原则(OCP)、里氏替换原则(LSP)与接口隔离原则(ISP)。
public protocol IGraphLayoutStrategy: Sendable {
    /// 本策略注册响应的布局模式键。
    var layoutMode: GraphLayoutMode { get }

    /// 计算图谱节点的新坐标集合，严格保证标记 `isPinnedPosition == true` 的节点原地不动。
    ///
    /// 【业务意图】：将不同图谱排版算法与调度协调器解耦，支持按需注册扩展。
    /// 【边界条件】：调用前已确保图谱包含 `>= 2` 个节点，策略内部仍需防范 0 长度、平行边与自环。
    /// 【副作用说明】：纯函数无副作用。
    func computeLayout(
        graph: ConceptGraph,
        canvasSize: GraphCanvasSize,
        options: GraphLayoutOptions
    ) -> GraphStrategyExecutionResult
}

/// 【职责说明】：布局品质定量评估指标（卡片重叠数、连线交叉数、边长离散度与紧凑度）。
/// 【设计模式】：分析快照值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct GraphLayoutQualityMetrics: Hashable, Sendable {
    public let nodeCount: Int
    public let edgeCount: Int
    public let overlappingCardPairs: Int
    public let edgeCrossingCount: Int
    public let averageEdgeLength: Double
    public let edgeLengthStdDev: Double
    public let boundingBox: GraphRect2D
    public let layoutScore: Double

    public init(
        nodeCount: Int,
        edgeCount: Int,
        overlappingCardPairs: Int,
        edgeCrossingCount: Int,
        averageEdgeLength: Double,
        edgeLengthStdDev: Double,
        boundingBox: GraphRect2D,
        layoutScore: Double
    ) {
        self.nodeCount = nodeCount
        self.edgeCount = edgeCount
        self.overlappingCardPairs = overlappingCardPairs
        self.edgeCrossingCount = edgeCrossingCount
        self.averageEdgeLength = averageEdgeLength
        self.edgeLengthStdDev = edgeLengthStdDev
        self.boundingBox = boundingBox
        self.layoutScore = layoutScore
    }
}

/// 【职责说明】：图谱布局协调器对外返回的完整输出包（含更新后图谱、建议拐点、质量评估与日语反馈摘要）。
/// 【设计模式】：外观输出聚合体 (Facade Outcome)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct GraphLayoutOutcome: Hashable, Sendable {
    public let updatedGraph: ConceptGraph
    public let qualityMetrics: GraphLayoutQualityMetrics
    public let suggestedEdgeWaypoints: [UUID: [GraphPoint2D]]
    public let iterationCount: Int
    public let japaneseSummary: String

    public init(
        updatedGraph: ConceptGraph,
        qualityMetrics: GraphLayoutQualityMetrics,
        suggestedEdgeWaypoints: [UUID: [GraphPoint2D]],
        iterationCount: Int,
        japaneseSummary: String
    ) {
        self.updatedGraph = updatedGraph
        self.qualityMetrics = qualityMetrics
        self.suggestedEdgeWaypoints = suggestedEdgeWaypoints
        self.iterationCount = iterationCount
        self.japaneseSummary = japaneseSummary
    }
}

/// 【职责说明】：2D 概念图谱布局总控协调器，基于策略注册表分派三种布局算法并执行边界守卫、增量局部重排、消重与动画插值。
/// 【设计模式】：策略模式上下文 + 注册表 + 外观 (Strategy Context + Registry + Facade)。
/// 【设计原则】：遵循开闭原则(OCP)、依赖倒置原则(DIP)与单一职责原则(SRP)，实现 `IGraphLayoutEngine`。
public struct GraphLayoutCoordinator: IGraphLayoutEngine, Sendable {
    private let strategies: [GraphLayoutMode: any IGraphLayoutStrategy]
    private let defaultOptions: GraphLayoutOptions

    /// 使用内置三大布局策略注册初始化协调器，也支持注入自定义扩展策略覆盖默认行为。
    ///
    /// 【业务意图】：通过构造函数注入策略字典，消除巨型 `switch` 分支，遵循开闭原则。
    /// 【边界条件】：若自定义列表中存在重复 `layoutMode`，后者覆盖前者；缺省模式由标准策略补齐。
    /// 【副作用说明】：纯初始化，无副作用。
    public init(
        strategies: [any IGraphLayoutStrategy]? = nil,
        defaultOptions: GraphLayoutOptions = .standard
    ) {
        var registry: [GraphLayoutMode: any IGraphLayoutStrategy] = [
            .forceDirected: ForceDirectedLayoutStrategy(),
            .hierarchicalCausal: HierarchicalCausalLayoutStrategy(),
            .radialMindMap: RadialMindMapLayoutStrategy()
        ]
        if let customStrategies = strategies {
            for strategy in customStrategies {
                registry[strategy.layoutMode] = strategy
            }
        }
        self.strategies = registry
        self.defaultOptions = defaultOptions
    }

    /// 注册或替换特定布局模式的策略实现并返回新的协调器副本（纯值不可变演进）。
    public func registering(_ strategy: any IGraphLayoutStrategy) -> GraphLayoutCoordinator {
        var updated = strategies
        updated[strategy.layoutMode] = strategy
        return GraphLayoutCoordinator(strategies: Array(updated.values), defaultOptions: defaultOptions)
    }

    // MARK: - IGraphLayoutEngine 核心契约

    /// 根据指定模式计算图谱中非固定节点的优化坐标。
    ///
    /// 【业务意图】：满足 `IGraphLayoutEngine` 协议要求，在力学均衡、因果层次与放射导图间无缝切换。
    /// 【边界条件】：对空图谱、单节点、双节点及异常 `NaN` 坐标提供完整前置防线，确保 `isPinnedPosition` 节点零位移。
    /// 【副作用说明】：返回更新后位置的新 `ConceptGraph` 值副本。
    public func applyLayout(
        to graph: ConceptGraph,
        mode: GraphLayoutMode,
        canvasSize: GraphCanvasSize
    ) -> ConceptGraph {
        applyLayoutWithDiagnostics(
            to: graph,
            mode: mode,
            canvasSize: canvasSize,
            options: defaultOptions
        ).updatedGraph
    }

    /// 执行布局并返回包含几何品质评分、中间拐点建议与地道日语反馈的完整报告。
    ///
    /// 【业务意图】：供图谱工作台 ViewModel 在用户点击排版切换时展示直观反馈与流畅过渡。
    /// 【边界条件】：保证即使注册表意外缺失对应策略也能优雅回退至力导向策略或保持原图。
    /// 【副作用说明】：纯函数无副作用。
    public func applyLayoutWithDiagnostics(
        to graph: ConceptGraph,
        mode: GraphLayoutMode,
        canvasSize: GraphCanvasSize,
        options: GraphLayoutOptions = .standard
    ) -> GraphLayoutOutcome {
        let safeCanvas = GraphCanvasSize(width: canvasSize.width, height: canvasSize.height)
        var sanitizedGraph = sanitizeGraph(graph)
        sanitizedGraph.layoutMode = mode

        // 边界守卫 1：空图谱直接安全返回
        guard !sanitizedGraph.nodes.isEmpty else {
            let emptyMetrics = evaluateLayoutQuality(for: sanitizedGraph, padding: options.cardClearancePadding)
            return GraphLayoutOutcome(
                updatedGraph: sanitizedGraph,
                qualityMetrics: emptyMetrics,
                suggestedEdgeWaypoints: [:],
                iterationCount: 0,
                japaneseSummary: "概念カードが未登録のため、レイアウトは待機状態です。"
            )
        }

        // 边界守卫 2：单节点居中安放（若未锁定）
        if sanitizedGraph.nodes.count == 1 {
            var single = sanitizedGraph.nodes[0]
            if !single.isPinnedPosition {
                single.positionX = safeCanvas.width * 0.5
                single.positionY = safeCanvas.height * 0.5
            }
            sanitizedGraph.nodes = [single]
            sanitizedGraph.updatedAt = Date()
            let singleMetrics = evaluateLayoutQuality(for: sanitizedGraph, padding: options.cardClearancePadding)
            return GraphLayoutOutcome(
                updatedGraph: sanitizedGraph,
                qualityMetrics: singleMetrics,
                suggestedEdgeWaypoints: [:],
                iterationCount: 1,
                japaneseSummary: "\(mode.japaneseTitle)：単一概念「\(single.title)」をキャンバス中央へ配置しました。"
            )
        }

        // 记录固定锚点原坐标以便后验核对
        let pinnedAnchors: [UUID: GraphPoint2D] = Dictionary(
            uniqueKeysWithValues: sanitizedGraph.nodes
                .filter(\.isPinnedPosition)
                .map { ($0.id, $0.centerPoint) }
        )

        // 从策略注册表分派执行
        let strategy = strategies[mode] ?? ForceDirectedLayoutStrategy()
        let rawOutcome = strategy.computeLayout(
            graph: sanitizedGraph,
            canvasSize: safeCanvas,
            options: options
        )

        // 按原图节点顺序重排并二次校验固定节点零偏移 + 非法浮点数清洗
        let computedById = Dictionary(uniqueKeysWithValues: rawOutcome.nodes.map { ($0.id, $0) })
        var finalNodes: [GraphNode] = sanitizedGraph.nodes.map { original in
            var node = computedById[original.id] ?? original
            node = node.sanitized(defaultPosition: original.centerPoint)
            if let pinnedCenter = pinnedAnchors[original.id] {
                node.positionX = pinnedCenter.x
                node.positionY = pinnedCenter.y
            }
            return node
        }

        // 若启用强制无重叠保护且仍检测到残余重叠，则执行非固定节点分离松弛
        if options.enforceOverlapElimination {
            finalNodes = resolveOverlaps(
                nodes: finalNodes,
                padding: max(8.0, options.cardClearancePadding * 0.65),
                maxPasses: 24
            )
            // 再次确保固定节点绝对零漂移
            for idx in finalNodes.indices {
                if let pinnedCenter = pinnedAnchors[finalNodes[idx].id] {
                    finalNodes[idx].positionX = pinnedCenter.x
                    finalNodes[idx].positionY = pinnedCenter.y
                }
            }
        }

        sanitizedGraph.nodes = finalNodes
        sanitizedGraph.updatedAt = Date()

        let quality = evaluateLayoutQuality(for: sanitizedGraph, padding: 2.0)
        let summary = buildJapaneseLayoutSummary(
            mode: mode,
            quality: quality,
            strategyNote: rawOutcome.strategyNote
        )

        return GraphLayoutOutcome(
            updatedGraph: sanitizedGraph,
            qualityMetrics: quality,
            suggestedEdgeWaypoints: rawOutcome.suggestedEdgeWaypoints,
            iterationCount: rawOutcome.iterationCount,
            japaneseSummary: summary
        )
    }

    /// 局部增量排版：锁定既有的用户布局位置，仅允许指定集合内的未锚定新节点寻找不重叠且靠近邻接节点的落位。
    ///
    /// 【业务意图】：当用户从文献新摘录 1~3 张卡片加入已有大图谱时，避免“牵一发动全身”把用户手排好的架构图打乱。
    /// 【边界条件】：若所有节点均在 `unlockedNodeIds` 中，自动退化为标准全局布局。
    /// 【副作用说明】：返回更新后的 `ConceptGraph` 值副本，原输入中未包含在 `unlockedNodeIds` 的节点绝对不动。
    public func applyIncrementalLayout(
        to graph: ConceptGraph,
        unlockedNodeIds: Set<UUID>,
        canvasSize: GraphCanvasSize,
        options: GraphLayoutOptions = .standard
    ) -> GraphLayoutOutcome {
        guard !unlockedNodeIds.isEmpty else {
            let quality = evaluateLayoutQuality(for: graph, padding: 2.0)
            return GraphLayoutOutcome(
                updatedGraph: graph,
                qualityMetrics: quality,
                suggestedEdgeWaypoints: [:],
                iterationCount: 0,
                japaneseSummary: "位置固定対象が指定されていないため、現在の配置を維持しました。"
            )
        }

        let allIds = Set(graph.nodes.map(\.id))
        if unlockedNodeIds.isSuperset(of: allIds) {
            return applyLayoutWithDiagnostics(to: graph, mode: graph.layoutMode, canvasSize: canvasSize, options: options)
        }

        // 先将待安置的新节点先移动到相连固定邻居的重心附近，避免初始离群过远
        var prepared = sanitizeGraph(graph)
        let originalPinFlags = Dictionary(uniqueKeysWithValues: prepared.nodes.map { ($0.id, $0.isPinnedPosition) })
        let nodeById = Dictionary(uniqueKeysWithValues: prepared.nodes.map { ($0.id, $0) })

        for idx in prepared.nodes.indices {
            let node = prepared.nodes[idx]
            if unlockedNodeIds.contains(node.id) && !node.isPinnedPosition {
                // 临时解除锁定标志以参与局部力平衡；非目标节点全部临时设为 pinned
                let linkedNeighbors = prepared.edges.compactMap { edge -> GraphNode? in
                    if edge.sourceNodeId == node.id { return nodeById[edge.targetNodeId] }
                    if edge.targetNodeId == node.id { return nodeById[edge.sourceNodeId] }
                    return nil
                }.filter { !unlockedNodeIds.contains($0.id) }

                if !linkedNeighbors.isEmpty {
                    let avgX = linkedNeighbors.map(\.positionX).reduce(0.0, +) / Double(linkedNeighbors.count)
                    let avgY = linkedNeighbors.map(\.positionY).reduce(0.0, +) / Double(linkedNeighbors.count)
                    // 给予轻量偏移避免与邻居完全重合
                    let angle = Double(idx) * 1.15
                    prepared.nodes[idx].positionX = avgX + cos(angle) * (node.width + 64.0)
                    prepared.nodes[idx].positionY = avgY + sin(angle) * (node.height + 56.0)
                }
            } else {
                prepared.nodes[idx].isPinnedPosition = true
            }
        }

        // 利用力导向策略进行受约束的局部平衡收敛
        let forceStrategy = strategies[.forceDirected] ?? ForceDirectedLayoutStrategy()
        let result = forceStrategy.computeLayout(graph: prepared, canvasSize: canvasSize, options: options)

        var restoredNodes = result.nodes
        for idx in restoredNodes.indices {
            let id = restoredNodes[idx].id
            restoredNodes[idx].isPinnedPosition = originalPinFlags[id] ?? false
        }

        prepared.nodes = resolveOverlaps(nodes: restoredNodes, padding: options.cardClearancePadding * 0.7, maxPasses: 20)
        // 严格恢复锁定位
        for idx in prepared.nodes.indices {
            let id = prepared.nodes[idx].id
            if !unlockedNodeIds.contains(id) || (originalPinFlags[id] == true) {
                if let orig = nodeById[id] {
                    prepared.nodes[idx].positionX = orig.positionX
                    prepared.nodes[idx].positionY = orig.positionY
                }
            }
        }
        prepared.updatedAt = Date()

        let quality = evaluateLayoutQuality(for: prepared, padding: 2.0)
        return GraphLayoutOutcome(
            updatedGraph: prepared,
            qualityMetrics: quality,
            suggestedEdgeWaypoints: [:],
            iterationCount: result.iterationCount,
            japaneseSummary: "新規・未固定の\(unlockedNodeIds.count)枚の概念を既存構造を崩さず周辺へ整列しました。"
        )
    }

    /// 仅对图谱节点执行矩形碰撞消重推挤，保留整体手排结构，同时尊重 `isPinnedPosition`。
    ///
    /// 【业务意图】：用户手动拖拽卡片松手或调整卡片字数尺寸后，自动推开被挤占的自由邻居卡片。
    /// 【边界条件】：若两张固定卡片相互重叠，出于锁定优先契约二者均不移动。
    /// 【副作用说明】：返回无（非固定）重叠的新节点列表或图谱副本。
    public func resolveOverlaps(
        nodes rawNodes: [GraphNode],
        padding: Double = 16.0,
        maxPasses: Int = 28
    ) -> [GraphNode] {
        guard rawNodes.count >= 2 else { return rawNodes }
        var nodes = rawNodes.map { $0.sanitized() }
        let safePad = max(0.0, padding)

        for pass in 0..<max(1, maxPasses) {
            let spatial = QuadTreeSpatialIndex(nodes: nodes)
            let collisions = spatial.detectOverlappingPairs(padding: safePad)
            if collisions.isEmpty { break }

            let indexById = Dictionary(uniqueKeysWithValues: nodes.enumerated().map { ($1.id, $0) })
            var deltas = Array(repeating: GraphVector2D.zero, count: nodes.count)
            var hadMovableCollision = false

            for pair in collisions {
                guard let i = indexById[pair.firstNodeId],
                      let j = indexById[pair.secondNodeId] else { continue }
                let pinI = nodes[i].isPinnedPosition
                let pinJ = nodes[j].isPinnedPosition
                if pinI && pinJ { continue }

                hadMovableCollision = true
                // 加微小扰动防止完全同心导致 MTV 方向退化
                var mtv = pair.minimumTranslationVector
                if mtv.magnitudeSquared < 1e-6 {
                    let angle = Double((i + j + pass) % 8) * (.pi * 0.25)
                    mtv = GraphVector2D(angleRadians: angle, magnitude: max(24.0, safePad))
                } else {
                    // 放大一点额外缓冲步长加速消散
                    mtv = mtv * 1.06
                }

                if pinI {
                    deltas[j] = deltas[j] + mtv
                } else if pinJ {
                    deltas[i] = deltas[i] - mtv
                } else {
                    deltas[i] = deltas[i] - (mtv * 0.5)
                    deltas[j] = deltas[j] + (mtv * 0.5)
                }
            }

            if !hadMovableCollision { break }
            for idx in nodes.indices where !nodes[idx].isPinnedPosition {
                let clamped = deltas[idx].clamped(maxLength: 240.0)
                nodes[idx].positionX += clamped.dx
                nodes[idx].positionY += clamped.dy
            }
        }
        return nodes
    }

    /// 在两份布局快照之间执行平滑过渡插值（用于 120Hz 排版切换动画）。
    ///
    /// 【业务意图】：切换「力学 ↔ 因果階層 ↔ 放射」模式时让卡片沿优雅曲线滑行到位，保持空间认知连续性。
    /// 【边界条件】：`progress` 自动钳位至 `[0, 1]`；若途中新增或删除了节点，安全取目标或源端已有坐标。
    /// 【副作用说明】：返回插值中间帧的 `ConceptGraph`。
    public func interpolateLayout(
        from startGraph: ConceptGraph,
        to targetGraph: ConceptGraph,
        progress: Double
    ) -> ConceptGraph {
        let t = min(1.0, max(0.0, progress.isFinite ? progress : 1.0))
        // 三次平滑缓动（Cubic EaseInOut）
        let eased: Double = t < 0.5
            ? 4.0 * t * t * t
            : 1.0 - pow(-2.0 * t + 2.0, 3.0) / 2.0

        let startById = Dictionary(uniqueKeysWithValues: startGraph.nodes.map { ($0.id, $0) })
        var result = targetGraph
        result.nodes = targetGraph.nodes.map { endNode in
            guard let beginNode = startById[endNode.id] else { return endNode }
            if endNode.isPinnedPosition { return endNode }
            var interpolated = endNode
            interpolated.positionX = beginNode.positionX + (endNode.positionX - beginNode.positionX) * eased
            interpolated.positionY = beginNode.positionY + (endNode.positionY - beginNode.positionY) * eased
            return interpolated
        }
        return result
    }

    // MARK: - 布局几何品质评估器

    /// 定量评估当前图谱布局质量（卡片重叠数、连线弦交叉数、边长标准差与紧凑评分）。
    ///
    /// 【业务意图】：提供客观几何度量，可用于自我校验排版是否真正做到“密而不乱”。
    /// 【边界条件】：边数极大时交叉检测采用 $O(E^2)$ 精确扫掠但限定只计非共享端点的真实线段交点。
    /// 【副作用说明】：纯计算无副作用。
    public func evaluateLayoutQuality(
        for graph: ConceptGraph,
        padding: Double = 2.0
    ) -> GraphLayoutQualityMetrics {
        let nodes = graph.nodes.map { $0.sanitized() }
        guard !nodes.isEmpty else {
            return GraphLayoutQualityMetrics(
                nodeCount: 0,
                edgeCount: 0,
                overlappingCardPairs: 0,
                edgeCrossingCount: 0,
                averageEdgeLength: 0.0,
                edgeLengthStdDev: 0.0,
                boundingBox: .zero,
                layoutScore: 100.0
            )
        }

        let spatial = QuadTreeSpatialIndex(nodes: nodes)
        let overlapCount = spatial.detectOverlappingPairs(padding: padding).count
        let bbox = GraphRect2D.boundingRect(of: nodes.map(\.boundingRect)) ?? .zero

        let nodeById = Dictionary(uniqueKeysWithValues: nodes.map { ($0.id, $0) })
        var segments: [(u: UUID, v: UUID, p0: GraphPoint2D, p1: GraphPoint2D, length: Double)] = []
        segments.reserveCapacity(graph.edges.count)

        for edge in graph.edges {
            guard edge.sourceNodeId != edge.targetNodeId,
                  let src = nodeById[edge.sourceNodeId],
                  let dst = nodeById[edge.targetNodeId] else { continue }
            let p0 = src.centerPoint
            let p1 = dst.centerPoint
            segments.append((src.id, dst.id, p0, p1, p0.distance(to: p1)))
        }

        // 统计非共顶点弦交叉数
        var crossingCount = 0
        if segments.count >= 2 && segments.count <= 400 {
            for i in 0..<(segments.count - 1) {
                let s1 = segments[i]
                for j in (i + 1)..<segments.count {
                    let s2 = segments[j]
                    if s1.u == s2.u || s1.u == s2.v || s1.v == s2.u || s1.v == s2.v {
                        continue
                    }
                    if segmentsProperlyIntersect(s1.p0, s1.p1, s2.p0, s2.p1) {
                        crossingCount += 1
                    }
                }
            }
        }

        let lengths = segments.map(\.length)
        let avgLen = lengths.isEmpty ? 0.0 : lengths.reduce(0.0, +) / Double(lengths.count)
        let variance: Double
        if lengths.count >= 2 {
            variance = lengths.reduce(0.0) { $0 + ($1 - avgLen) * ($1 - avgLen) } / Double(lengths.count)
        } else {
            variance = 0.0
        }
        let stdDev = sqrt(variance)

        // 评分模型：重叠惩罚极重（每对扣 15 分），交叉每处扣 4 分，边长方差适度约束
        let overlapPenalty = Double(overlapCount) * 15.0
        let crossingPenalty = Double(crossingCount) * 4.0
        let uniformityPenalty = avgLen > 1.0 ? min(15.0, (stdDev / avgLen) * 12.0) : 0.0
        let score = max(0.0, min(100.0, 100.0 - overlapPenalty - crossingPenalty - uniformityPenalty))

        return GraphLayoutQualityMetrics(
            nodeCount: nodes.count,
            edgeCount: segments.count,
            overlappingCardPairs: overlapCount,
            edgeCrossingCount: crossingCount,
            averageEdgeLength: avgLen,
            edgeLengthStdDev: stdDev,
            boundingBox: bbox,
            layoutScore: score
        )
    }

    // MARK: - 内部几何辅助

    private func sanitizeGraph(_ graph: ConceptGraph) -> ConceptGraph {
        var copy = graph
        copy.nodes = graph.nodes.enumerated().map { idx, raw in
            let fallback = GraphPoint2D(
                x: Double(idx % 5) * 260.0 + 160.0,
                y: Double(idx / 5) * 150.0 + 140.0
            )
            return raw.sanitized(defaultPosition: fallback)
        }
        return copy
    }

    private func segmentsProperlyIntersect(
        _ a: GraphPoint2D,
        _ b: GraphPoint2D,
        _ c: GraphPoint2D,
        _ d: GraphPoint2D
    ) -> Bool {
        // 快速包围盒排斥测试
        if max(a.x, b.x) < min(c.x, d.x) || max(c.x, d.x) < min(a.x, b.x) ||
            max(a.y, b.y) < min(c.y, d.y) || max(c.y, d.y) < min(a.y, b.y) {
            return false
        }
        let d1 = orientationCross(c, d, a)
        let d2 = orientationCross(c, d, b)
        let d3 = orientationCross(a, b, c)
        let d4 = orientationCross(a, b, d)
        return ((d1 > 1e-6 && d2 < -1e-6) || (d1 < -1e-6 && d2 > 1e-6)) &&
            ((d3 > 1e-6 && d4 < -1e-6) || (d3 < -1e-6 && d4 > 1e-6))
    }

    private func orientationCross(_ p: GraphPoint2D, _ q: GraphPoint2D, _ r: GraphPoint2D) -> Double {
        (q.x - p.x) * (r.y - p.y) - (q.y - p.y) * (r.x - p.x)
    }

    private func buildJapaneseLayoutSummary(
        mode: GraphLayoutMode,
        quality: GraphLayoutQualityMetrics,
        strategyNote: String
    ) -> String {
        let overlapText = quality.overlappingCardPairs == 0
            ? "カードの重なりなし"
            : "重なり候補 \(quality.overlappingCardPairs)組"
        let crossingText = "交差 \(quality.edgeCrossingCount)箇所"
        let suffix = strategyNote.isEmpty ? "" : "（\(strategyNote)）"
        return "\(mode.japaneseTitle)：\(overlapText)・\(crossingText)で整列しました\(suffix)"
    }

    // MARK: - 场景组合流水线、主题组边框计算与几何不变量自检

    /// 按节点 `groupLabel` 计算带有 MarginNote 风格留白的主题分区外接矩形包络。
    ///
    /// 【业务意图】：在图谱底层渲染浅色分组边框及日语分组标题（如「#第1章/キャッシュ機構」）。
    /// 【边界条件】：忽略空标签或仅包含 0 个节点的分组；单节点分组仍可按选项决定是否保留框。
    /// 【副作用说明】：纯函数无副作用。
    public func computeGroupClusterEnvelopes(
        in graph: ConceptGraph,
        padding: Double = 24.0,
        includeSingletons: Bool = false
    ) -> [GroupClusterEnvelope] {
        let grouped = Dictionary(grouping: graph.nodes) { node in
            node.groupLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        var envelopes: [GroupClusterEnvelope] = []
        let minCount = includeSingletons ? 1 : 2

        for (label, nodes) in grouped where !label.isEmpty && nodes.count >= minCount {
            let rects = nodes.map { $0.sanitized().boundingRect }
            guard let rawBounds = GraphRect2D.boundingRect(of: rects) else { continue }
            // 上方预留额外标题高度
            let headerExtra = 26.0
            let padded = GraphRect2D(
                x: rawBounds.minX - padding,
                y: rawBounds.minY - padding - headerExtra,
                width: rawBounds.width + padding * 2.0,
                height: rawBounds.height + padding * 2.0 + headerExtra
            )
            envelopes.append(
                GroupClusterEnvelope(
                    groupLabel: label,
                    nodeIds: nodes.map(\.id),
                    boundingRect: padded,
                    averageMasteryRaw: Double(nodes.reduce(0) { $0 + $1.masteryLevel.rawValue }) / Double(nodes.count)
                )
            )
        }

        return envelopes.sorted { $0.groupLabel < $1.groupLabel }
    }

    /// 一站式编排完整图谱渲染场景：自动排版 → 贝塞尔连线路由 → 主题包络生成 → Fit-All 视口计算 → 盲点热力计算。
    ///
    /// 【业务意图】：为 iPad 三栏工作台与 iPhone 画布控制器提供单次纯函数场景构建管线。
    /// 【边界条件】：遵循迪米特法则(LoD)，通过统一外观组装各子引擎输出，避免 ViewModel 逐层散落调用。
    /// 【副作用说明】：纯函数无副作用。
    public func buildCompleteRenderScene(
        for graph: ConceptGraph,
        mode: GraphLayoutMode,
        viewportSize: GraphSize2D,
        options: GraphLayoutOptions = .standard,
        insets: ViewportInsets = .standard
    ) -> CompleteGraphRenderScene {
        let canvasSize = GraphCanvasSize(width: viewportSize.width, height: viewportSize.height)
        let layoutOutcome = applyLayoutWithDiagnostics(
            to: graph,
            mode: mode,
            canvasSize: canvasSize,
            options: options
        )
        let edgeRouter = BezierEdgeRouter()
        let routedEdges = edgeRouter.routeAllEdges(
            in: layoutOutcome.updatedGraph,
            suggestedWaypoints: layoutOutcome.suggestedEdgeWaypoints
        )
        let viewportEngine = ViewportTransformEngine()
        let fitViewport = viewportEngine.fitAll(
            graph: layoutOutcome.updatedGraph,
            viewportSize: viewportSize,
            insets: insets
        )
        let minimap = viewportEngine.buildMinimapGeometry(
            graph: layoutOutcome.updatedGraph,
            viewport: fitViewport
        )
        let spatialIndex = QuadTreeSpatialIndex(nodes: layoutOutcome.updatedGraph.nodes)
        let groupEnvelopes = computeGroupClusterEnvelopes(in: layoutOutcome.updatedGraph)
        let heatmapReport = BlindSpotHeatmapEngine().computeHeatmap(for: layoutOutcome.updatedGraph)

        return CompleteGraphRenderScene(
            layoutOutcome: layoutOutcome,
            routedEdges: routedEdges,
            fittedViewport: fitViewport,
            minimapGeometry: minimap,
            spatialIndex: spatialIndex,
            groupEnvelopes: groupEnvelopes,
            heatmapReport: heatmapReport
        )
    }

    /// 校验布局前后必须遵守的几何安全不变量（无 NaN/Inf、锁定节点零位移、未锁定卡片零穿模）。
    ///
    /// 【业务意图】：供单元测试与发布前 QA 检查严格审计排版契约。
    /// 【边界条件】：允许两张本身均被 `isPinnedPosition == true` 的卡片保持用户手动摆放的叠放位置。
    /// 【副作用说明】：纯校验无副作用。
    public func verifyLayoutInvariants(before: ConceptGraph, after: ConceptGraph) -> LayoutInvariantReport {
        let beforeById = Dictionary(uniqueKeysWithValues: before.nodes.map { ($0.id, $0) })
        var pinnedDriftIds: [UUID] = []
        var nonFiniteNodeIds: [UUID] = []

        for node in after.nodes {
            if !node.positionX.isFinite || !node.positionY.isFinite || !node.width.isFinite || !node.height.isFinite {
                nonFiniteNodeIds.append(node.id)
            }
            if let orig = beforeById[node.id], orig.isPinnedPosition {
                let drift = orig.centerPoint.distance(to: node.centerPoint)
                if drift > 1e-6 {
                    pinnedDriftIds.append(node.id)
                }
            }
        }

        let afterById = Dictionary(uniqueKeysWithValues: after.nodes.map { ($0.id, $0) })
        let spatial = QuadTreeSpatialIndex(nodes: after.nodes)
        let allOverlaps = spatial.detectOverlappingPairs(padding: 0.0)
        let movableOverlaps = allOverlaps.filter { pair in
            let pin1 = afterById[pair.firstNodeId]?.isPinnedPosition ?? false
            let pin2 = afterById[pair.secondNodeId]?.isPinnedPosition ?? false
            return !(pin1 && pin2)
        }

        let allSatisfied = pinnedDriftIds.isEmpty && nonFiniteNodeIds.isEmpty && movableOverlaps.isEmpty
        return LayoutInvariantReport(
            allInvariantsSatisfied: allSatisfied,
            pinnedDriftNodeIds: pinnedDriftIds,
            nonFiniteNodeIds: nonFiniteNodeIds,
            unpinnedOverlappingPairsCount: movableOverlaps.count
        )
    }
}

/// 【职责说明】：同组标签概念卡片的纸面分区包围盒模型。
/// 【设计模式】：只读视图几何模型。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct GroupClusterEnvelope: Identifiable, Hashable, Sendable {
    public var id: String { groupLabel }
    public let groupLabel: String
    public let nodeIds: [UUID]
    public let boundingRect: GraphRect2D
    public let averageMasteryRaw: Double
}

/// 【职责说明】：完整一站式渲染管线输出的不可变场景快照（包含布局、曲线路由、视口、小地图、四叉树、分组及热力图）。
/// 【设计模式】：聚合外观快照 (Render Scene Snapshot)。
/// 【设计原则】：遵循迪米特法则(LoD)与 Swift 6 `Sendable` 并发安全契约。
public struct CompleteGraphRenderScene: Sendable {
    public let layoutOutcome: GraphLayoutOutcome
    public let routedEdges: [RoutedGraphEdge]
    public let fittedViewport: ViewportState
    public let minimapGeometry: MinimapGeometry
    public let spatialIndex: QuadTreeSpatialIndex
    public let groupEnvelopes: [GroupClusterEnvelope]
    public let heatmapReport: BlindSpotHeatmapReport
}

/// 【职责说明】：布局后验数学不变量校验报告。
/// 【设计模式】：校验值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct LayoutInvariantReport: Hashable, Sendable {
    public let allInvariantsSatisfied: Bool
    public let pinnedDriftNodeIds: [UUID]
    public let nonFiniteNodeIds: [UUID]
    public let unpinnedOverlappingPairsCount: Int
}
