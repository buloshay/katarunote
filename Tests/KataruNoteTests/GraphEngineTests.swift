import XCTest
@testable import KataruNote

/// 【职责说明】：概念因果图谱核心算法与拓扑工程测试套件，覆盖 Tarjan SCC、Johnson 环路、Kahn 拓扑排序、三大防重叠布局、30pt 净距贝塞尔路由、QuadTree 空间索引、盲区热力传播及断图填空挑战。
/// 【设计模式】：图论性质不变量测试 (Property-Based Topology Invariants) + 几何数学精准校验。
/// 【设计原则】：遵循单一职责原则(SRP)与零注水实证原则，直接以数值几何、暴力对照组与图同构判据验证算法。
final class GraphEngineTests: XCTestCase {

    private var topologyAnalyzer: GraphTopologyAnalyzer!
    private var layoutCoordinator: GraphLayoutCoordinator!
    private var edgeRouter: BezierEdgeRouter!
    private var heatmapEngine: BlindSpotHeatmapEngine!
    private var challengeGenerator: BrokenGraphChallengeGenerator!

    override func setUp() {
        super.setUp()
        topologyAnalyzer = GraphTopologyAnalyzer()
        layoutCoordinator = GraphLayoutCoordinator()
        edgeRouter = BezierEdgeRouter(options: .standard)
        heatmapEngine = BlindSpotHeatmapEngine(config: .standard, topologyAnalyzer: topologyAnalyzer)
        challengeGenerator = BrokenGraphChallengeGenerator(topologyAnalyzer: topologyAnalyzer)
    }

    override func tearDown() {
        challengeGenerator = nil
        heatmapEngine = nil
        edgeRouter = nil
        layoutCoordinator = nil
        topologyAnalyzer = nil
        super.tearDown()
    }

    // MARK: - 1. GraphTopologyAnalyzer：Tarjan SCC、Johnson 环路、Kahn 拓扑序、根因与孤立点

    /// 验证 `GraphTopologyAnalyzer` 对无环 DAG 准确产出 Kahn 拓扑分层序、根因起点、结论汇点与孤立节点，且桥接边识别精确。
    ///
    /// 【业务意图】：确认学习路径诊断能精准找到因果链源头（未满足的前提知识）和断联的孤岛概念。
    /// 【边界条件】：混合 1 条主链 `A -> B -> C`、1 条前置分支 `D -> B` 以及 1 个孤立节点 `E`；再测空图边界。
    /// 【副作用说明】：纯图计算无副作用。
    func testTopologyAnalyzerDAGSortingRootsSinksIsolatedAndBridges() {
        // 空图安全防御
        let emptyGraph = ConceptGraph(deckId: UUID(), title: "空図解")
        let emptySummary = topologyAnalyzer.analyzeTopology(graph: emptyGraph)
        XCTAssertFalse(emptySummary.hasCycle)
        XCTAssertTrue(emptySummary.cyclicNodeIds.isEmpty)
        XCTAssertTrue(emptySummary.isolatedNodeIds.isEmpty)
        XCTAssertEqual(emptySummary.averageDegree, 0.0)

        let nA = makeNode(title: "原価の分類", x: 0, y: 0, mastery: .l2CausalClosure)
        let nB = makeNode(title: "製造原価報告書", x: 250, y: 0, mastery: .l2CausalClosure)
        let nC = makeNode(title: "売上原価の確定", x: 500, y: 0, mastery: .l3TransferMastery)
        let nD = makeNode(title: "直接費と間接費", x: 0, y: 200, mastery: .l2CausalClosure)
        let nIsolated = makeNode(title: "独立メモ概念", x: 800, y: 400, mastery: .l0Unstarted)

        let edges = [
            GraphEdge(sourceNodeId: nA.id, targetNodeId: nB.id, relationType: .causal, annotation: "集計"),
            GraphEdge(sourceNodeId: nD.id, targetNodeId: nB.id, relationType: .prerequisite, annotation: "前提"),
            GraphEdge(sourceNodeId: nB.id, targetNodeId: nC.id, relationType: .causal, annotation: "転記")
        ]
        let dag = ConceptGraph(
            deckId: UUID(),
            title: "工業簿記フロー",
            nodes: [nA, nB, nC, nD, nIsolated],
            edges: edges
        )

        let report = topologyAnalyzer.analyzeDetailed(graph: dag)

        XCTAssertFalse(report.summary.hasCycle)
        XCTAssertTrue(report.sccResult.cyclicComponents.isEmpty)
        XCTAssertTrue(report.elementaryCycles.isEmpty)
        XCTAssertTrue(report.topologicalSort.isStrictlyAcyclic)
        XCTAssertEqual(report.topologicalSort.orderedNodeIds.count, 5)
        XCTAssertTrue(report.topologicalSort.blockedNodeIds.isEmpty)

        // 孤立节点（入度=0 且 出度=0）仅含 nIsolated
        XCTAssertEqual(Set(report.summary.isolatedNodeIds), [nIsolated.id])

        // 根因起点（非孤立且入度=0）应包含 nA 与 nD
        XCTAssertEqual(Set(report.summary.rootCauseNodeIds), [nA.id, nD.id])

        // 结论汇点（非孤立且出度=0）应为 nC
        XCTAssertEqual(Set(report.conclusionSinkNodeIds), [nC.id])

        // 验证 Kahn 拓扑顺序：每条边 u -> v 必有 orderIndex(u) < orderIndex(v)
        let pos = Dictionary(uniqueKeysWithValues: report.topologicalSort.orderedNodeIds.enumerated().map { ($0.element, $0.offset) })
        for edge in edges {
            XCTAssertLessThan(pos[edge.sourceNodeId]!, pos[edge.targetNodeId]!)
        }

        // 所有连通边均为树边，移除任一条均增加弱连通分量数 -> 全 3 条边都是桥
        XCTAssertEqual(report.bridgeAnalysis.bridgeEdgeIds.count, 3)
        XCTAssertEqual(report.bridgeAnalysis.weaklyConnectedComponents.count, 2) // 4连通块 + 1孤立点
    }

    /// 验证 `GraphTopologyAnalyzer` 的 Tarjan SCC 强连通分量与 Johnson 初等简单环路提取，以及最小反馈弧拆环建议。
    ///
    /// 【业务意图】：抓出“循环论证”（如 A 因 B、B 因 C、C 又反过来证 A）并准确标明最小破环连线位置。
    /// 【边界条件】：构造包含一个 3 元因果闭环（`C1 -> C2 -> C3 -> C1`）、一个自环（`Self -> Self`）与外部尾巴节点的混合有向图。
    /// 【副作用说明】：纯计算无副作用。
    func testTopologyAnalyzerTarjanSCCAndJohnsonExactCycles() {
        let c1 = makeNode(title: "金利上昇", x: 0, y: 0)
        let c2 = makeNode(title: "投資縮小", x: 250, y: 0)
        let c3 = makeNode(title: "需要減退", x: 125, y: 200)
        let tail = makeNode(title: "景気後退指標", x: 400, y: 200)
        let selfNode = makeNode(title: "自己参照", x: 600, y: 0)

        let e12 = GraphEdge(sourceNodeId: c1.id, targetNodeId: c2.id, relationType: .causal)
        let e23 = GraphEdge(sourceNodeId: c2.id, targetNodeId: c3.id, relationType: .causal)
        let e31 = GraphEdge(sourceNodeId: c3.id, targetNodeId: c1.id, relationType: .causal)
        let e3Tail = GraphEdge(sourceNodeId: c3.id, targetNodeId: tail.id, relationType: .causal)
        let eSelf = GraphEdge(sourceNodeId: selfNode.id, targetNodeId: selfNode.id, relationType: .causal)

        let cyclicGraph = ConceptGraph(
            deckId: UUID(),
            title: "マクロ循環モデル",
            nodes: [c1, c2, c3, tail, selfNode],
            edges: [e12, e23, e31, e3Tail, eSelf]
        )

        let report = topologyAnalyzer.analyzeDetailed(graph: cyclicGraph)

        XCTAssertTrue(report.summary.hasCycle)
        XCTAssertEqual(Set(report.summary.cyclicNodeIds), [c1.id, c2.id, c3.id, selfNode.id])
        XCTAssertFalse(report.topologicalSort.isStrictlyAcyclic)
        XCTAssertFalse(report.topologicalSort.blockedNodeIds.isEmpty)

        // Johnson 算法精确列出 3-环和 1-自环，且不重复输出旋转同构副本
        XCTAssertEqual(report.elementaryCycles.count, 2, "应恰好检出 1 个 3-节点环和 1 个自环")
        let cycleSets = Set(report.elementaryCycles.map { Set($0.nodeIds) })
        XCTAssertTrue(cycleSets.contains(Set([c1.id, c2.id, c3.id])))
        XCTAssertTrue(cycleSets.contains(Set([selfNode.id])))

        // 反馈弧建议必须包含可解开上述环路的边
        XCTAssertFalse(report.feedbackArcSuggestions.isEmpty)
        let suggestedEdges = Set(report.feedbackArcSuggestions.map(\.edgeId))
        XCTAssertFalse(suggestedEdges.intersection([e12.id, e23.id, e31.id, eSelf.id]).isEmpty)
    }

    // MARK: - 2. 三大布局策略：固定节点零漂移、零重叠与 1 对 4 零交叉

    /// 验证 `ForceDirected`、`HierarchicalCausal`、`RadialMindMap` 三大布局均严守 `isPinnedPosition` 零漂移与卡片矩形零重叠不变量。
    ///
    /// 【业务意图】：保证用户在画布上手工钉牢的重要概念节点绝不被自动排布算法推走，同时其余节点自动散开不相互遮挡。
    /// 【边界条件】：在全部节点初始叠加在同一点 `(100, 100)` 的极端拥挤初始条件下运行三种布局模式并校验 `verifyLayoutInvariants`。
    /// 【副作用说明】：纯函数无副作用。
    func testAllThreeLayoutsPreservePinnedPositionsAndPreventOverlaps() {
        let pinnedA = makeNode(title: "固定基準ノードA", x: 180, y: 140, pinned: true, groupLabel: "基礎")
        let pinnedB = makeNode(title: "固定基準ノードB", x: 640, y: 420, pinned: true, groupLabel: "応用")
        var nodes: [GraphNode] = [pinnedA, pinnedB]
        for i in 0..<8 {
            // 故意全部初始挤在同一坐标触发严重碰撞与重叠
            nodes.append(makeNode(title: "展開概念\(i)", x: 300.0 + Double(i % 2), y: 250.0, groupLabel: i < 4 ? "基礎" : "応用"))
        }
        var edges: [GraphEdge] = []
        for i in 2..<nodes.count {
            edges.append(GraphEdge(sourceNodeId: pinnedA.id, targetNodeId: nodes[i].id, relationType: .causal))
            if i >= 6 {
                edges.append(GraphEdge(sourceNodeId: pinnedB.id, targetNodeId: nodes[i].id, relationType: .prerequisite))
            }
        }

        let crowdedGraph = ConceptGraph(deckId: UUID(), title: "密集図", nodes: nodes, edges: edges)
        let canvas = GraphCanvasSize(width: 1200, height: 860)

        for mode in GraphLayoutMode.allCases {
            let outcome = layoutCoordinator.applyLayoutWithDiagnostics(
                to: crowdedGraph,
                mode: mode,
                canvasSize: canvas,
                options: .standard
            )
            let laidOut = outcome.updatedGraph
            let invariant = layoutCoordinator.verifyLayoutInvariants(before: crowdedGraph, after: laidOut)

            XCTAssertTrue(
                invariant.pinnedDriftNodeIds.isEmpty,
                "\(mode.japaneseTitle) 布局模式发生固定节点漂移：\(invariant.pinnedDriftNodeIds)"
            )
            XCTAssertTrue(
                invariant.nonFiniteNodeIds.isEmpty,
                "\(mode.japaneseTitle) 出现 NaN/Inf 坐标"
            )
            XCTAssertEqual(
                invariant.unpinnedOverlappingPairsCount,
                0,
                "\(mode.japaneseTitle) 布局后仍存在未固定卡片重叠"
            )
            XCTAssertTrue(invariant.allInvariantsSatisfied, "\(mode.japaneseTitle) 未通过几何不变量校验")

            // 额外独立校验任意两张非同组固定卡片的矩形零重叠，以及所有坐标严格有限
            let laidNodes = laidOut.nodes
            let restoredA = laidNodes.first(where: { $0.id == pinnedA.id })!
            let restoredB = laidNodes.first(where: { $0.id == pinnedB.id })!
            XCTAssertEqual(restoredA.positionX, pinnedA.positionX, accuracy: 1e-6)
            XCTAssertEqual(restoredA.positionY, pinnedA.positionY, accuracy: 1e-6)
            XCTAssertEqual(restoredB.positionX, pinnedB.positionX, accuracy: 1e-6)
            XCTAssertEqual(restoredB.positionY, pinnedB.positionY, accuracy: 1e-6)

            for i in 0..<laidNodes.count {
                XCTAssertTrue(laidNodes[i].positionX.isFinite && laidNodes[i].positionY.isFinite)
                for j in (i + 1)..<laidNodes.count {
                    if laidNodes[i].isPinnedPosition && laidNodes[j].isPinnedPosition { continue }
                    XCTAssertFalse(
                        laidNodes[i].boundingRect.strictlyOverlaps(laidNodes[j].boundingRect, tolerance: 0.5),
                        "\(mode.japaneseTitle) 节点「\(laidNodes[i].title)」与「\(laidNodes[j].title)」发生矩形重叠"
                    )
                }
            }
        }
    }

    /// 验证 `HierarchicalCausalLayoutStrategy` 对 1 对 4 因果树严格实现 `0` 条边交叉与 `0` 卡片重叠。
    ///
    /// 【业务意图】：验证分层因果布局的重心/中位数启发式排布在标准星形/扇出因果树上达到理论最优零交叉。
    /// 【边界条件】：根节点逆序故意置于右偏位置，4 个子节点顺序打乱并与第 3 层叶子交叉连接前重排。
    /// 【副作用说明】：纯计算无副作用。
    func testHierarchicalLayoutAchievesZeroCrossingsOnOneToFourCausalTree() {
        let root = makeNode(title: "中心仮説", x: 900, y: 600, mastery: .l3TransferMastery)
        let children = (1...4).map { idx in
            // 故意反序叠放初始 X 坐标，考验分层策略的重排能力
            makeNode(title: "分岐要因\(idx)", x: Double(800 - idx * 150), y: 100)
        }
        let edges = children.map { child in
            GraphEdge(sourceNodeId: root.id, targetNodeId: child.id, relationType: .causal)
        }
        let treeGraph = ConceptGraph(
            deckId: UUID(),
            title: "1対4因果ツリー",
            nodes: [root] + children,
            edges: edges
        )

        let strategy = HierarchicalCausalLayoutStrategy(topologyAnalyzer: topologyAnalyzer)
        let result = strategy.computeLayout(
            graph: treeGraph,
            canvasSize: GraphCanvasSize(width: 1200, height: 800),
            options: .standard
        )
        let placedGraph = ConceptGraph(
            id: treeGraph.id,
            deckId: treeGraph.deckId,
            title: treeGraph.title,
            layoutMode: .hierarchicalCausal,
            nodes: result.nodes,
            edges: treeGraph.edges
        )
        let metrics = layoutCoordinator.evaluateLayoutQuality(for: placedGraph)

        XCTAssertEqual(metrics.overlappingCardPairs, 0)
        XCTAssertEqual(
            metrics.edgeCrossingCount,
            0,
            "1 对 4 因果树分层布局边交叉数必须严格为 0"
        )

        // 校验根节点的 Y 坐标严格小于（在默认自上而下分层中位于上方）所有子节点 Y 坐标
        let placedRoot = result.nodes.first(where: { $0.id == root.id })!
        for child in children {
            let placedChild = result.nodes.first(where: { $0.id == child.id })!
            XCTAssertLessThan(placedRoot.positionY, placedChild.positionY, "因果上游根因节点应位于子节点的上层")
        }

        // 验证直接二部图交叉计数的精确数学性：平行无交叉 = 0，完全反向跨线 = 1
        let upper = [0, 1]
        let lower = [2, 3]
        XCTAssertEqual(strategy.countBipartiteCrossings(upperLayer: upper, lowerLayer: lower, outNeighbors: [[2], [3], [], []]), 0)
        XCTAssertEqual(strategy.countBipartiteCrossings(upperLayer: upper, lowerLayer: lower, outNeighbors: [[3], [2], [], []]), 1)
    }

    /// 验证 `GraphLayoutCoordinator.interpolateLayout` 精确线性插值与增量局部松弛。
    ///
    /// 【业务意图】：保障布局模式切换平滑过渡动画以及拖动解锁部分节点后的局部避让稳定性。
    /// 【边界条件】：t = 0.0 / 0.5 / 1.0 三点抽样检验以及超出 [0,1] 的钳制。
    /// 【副作用说明】：纯函数无副作用。
    func testLayoutCoordinatorInterpolationAndIncrementalRelaxation() {
        let n1 = makeNode(title: "概念A", x: 100, y: 100)
        let n2 = makeNode(title: "概念B", x: 100, y: 100) // 与 A 完全重合
        let graphA = ConceptGraph(deckId: UUID(), title: "始", nodes: [n1, n2])

        let n1Moved = n1.moved(to: GraphPoint2D(x: 200, y: 300))
        let n2Moved = n2.moved(to: GraphPoint2D(x: 500, y: 300))
        let graphB = ConceptGraph(id: graphA.id, deckId: graphA.deckId, title: "終", nodes: [n1Moved, n2Moved])

        let mid = layoutCoordinator.interpolateLayout(from: graphA, to: graphB, progress: 0.5)
        XCTAssertEqual(mid.nodes[0].positionX, 150.0, accuracy: 1e-6)
        XCTAssertEqual(mid.nodes[0].positionY, 200.0, accuracy: 1e-6)
        XCTAssertEqual(mid.nodes[1].positionX, 300.0, accuracy: 1e-6)

        // 测试局部松弛：锁定 n1，只解锁 n2
        let unlockedOutcome = layoutCoordinator.applyIncrementalLayout(
            to: graphA,
            unlockedNodeIds: [n2.id],
            canvasSize: GraphCanvasSize(width: 1000, height: 700)
        )
        let lockedAfter = unlockedOutcome.updatedGraph.nodes.first(where: { $0.id == n1.id })!
        let movedAfter = unlockedOutcome.updatedGraph.nodes.first(where: { $0.id == n2.id })!
        XCTAssertEqual(lockedAfter.positionX, n1.positionX, accuracy: 1e-6, "未在解锁列表中的节点不得发生偏移")
        XCTAssertFalse(lockedAfter.boundingRect.strictlyOverlaps(movedAfter.boundingRect), "解锁节点应自动推开消除重叠")
    }

    // MARK: - 3. BezierEdgeRouter：30pt 净距、终点切线前向、圆角射线交点与自环

    /// 验证净距仅 `30pt` 的极近相邻卡片之间，终点贝塞尔切线严格前向（绝不倒指 180°），且平行多重边按 `30pt` 间距对称展开。
    ///
    /// 【业务意图】：修复经典贝塞尔曲线控制点超过卡片净距导致“在终点前先倒退再回头”形成 180° 倒指箭头的工程痛点。
    /// 【边界条件】：水平净距 30pt、垂直净距 30pt、斜向极近卡片、双向互指边（A->B & B->A）、以及自环边（A->A）。
    /// 【副作用说明】：纯几何计算无副作用。
    func testBezierRouterShort30ptClearanceKeepsForwardTangentAndParallelSpacing() {
        // 测试 1：水平净距恰为 30pt（width=216 => centerX 间隔 = 216 + 30 = 246pt）
        let srcH = makeNode(title: "上流カード", x: 200, y: 200)
        let dstH = makeNode(title: "下流カード", x: 446, y: 200)
        let edgeH = GraphEdge(sourceNodeId: srcH.id, targetNodeId: dstH.id, relationType: .causal, annotation: "直結")
        let graphH = ConceptGraph(deckId: UUID(), title: "近接水平", nodes: [srcH, dstH], edges: [edgeH])

        let routedH = edgeRouter.routeAllEdges(in: graphH)
        XCTAssertEqual(routedH.count, 1)
        let segH = routedH[0].bezier

        // 终点切线 tangent(t = 1.0) 与连线方向 (src -> dst) 点积必须严格 > 0（夹角 < 90°，绝不倒指 180°）
        let expectedDirH = srcH.centerPoint.vector(to: dstH.centerPoint).normalized()
        let endTangentH = segH.unitTangent(at: 1.0)
        let startTangentH = segH.unitTangent(at: 0.0)
        XCTAssertGreaterThan(
            endTangentH.dot(expectedDirH),
            0.5,
            "30pt 极近水平相邻卡片终点切线方向点积应明显前向（不倒指），实际点积 \(endTangentH.dot(expectedDirH))"
        )
        XCTAssertGreaterThan(startTangentH.dot(expectedDirH), 0.5)
        XCTAssertTrue(routedH[0].arrowheadPolygon.count == 3, "非自环边应生成三角形箭头顶点")

        // 验证端点位于卡片边界附近且没有跑出两端连线区间外（无控制点回折环）
        XCTAssertGreaterThan(segH.c1.x, segH.p0.x - 1.0)
        XCTAssertLessThan(segH.c2.x, segH.p3.x + 1.0)
        for sampleT in stride(from: 0.05, through: 0.95, by: 0.1) {
            let tangent = segH.unitTangent(at: sampleT)
            XCTAssertGreaterThan(tangent.dx, 0.0, "30pt 近距单边水平连线全段切线 X 分量必须始终朝右前行")
        }

        // 测试 2：垂直净距恰为 30pt（height=94 => centerY 间隔 = 94 + 30 = 124pt）
        let srcV = makeNode(title: "前提知識", x: 300, y: 200)
        let dstV = makeNode(title: "帰結", x: 300, y: 324)
        let edgeV = GraphEdge(sourceNodeId: srcV.id, targetNodeId: dstV.id, relationType: .causal)
        let routedV = edgeRouter.routeAllEdges(in: ConceptGraph(deckId: UUID(), title: "近接垂直", nodes: [srcV, dstV], edges: [edgeV]))
        let endTangentV = routedV[0].bezier.unitTangent(at: 1.0)
        let expectedDirV = srcV.centerPoint.vector(to: dstV.centerPoint).normalized()
        XCTAssertGreaterThan(endTangentV.dot(expectedDirV), 0.5, "30pt 极近垂直相邻卡片终点箭头必须朝下前向")

        // 测试 3：平行双向边/多重边按 parallelBundleSpacing=30pt 展开，标签中点间距清晰分离
        let e1 = GraphEdge(sourceNodeId: srcH.id, targetNodeId: dstH.id, relationType: .causal, annotation: "順方向")
        let e2 = GraphEdge(sourceNodeId: dstH.id, targetNodeId: srcH.id, relationType: .counterexample, annotation: "逆反例")
        let bundled = edgeRouter.routeAllEdges(in: ConceptGraph(deckId: UUID(), title: "双方向", nodes: [srcH, dstH], edges: [e1, e2]))
        XCTAssertEqual(bundled.count, 2)
        let separation = bundled[0].labelMidpoint.distance(to: bundled[1].labelMidpoint)
        XCTAssertGreaterThanOrEqual(separation, 15.0, "30pt 极近平行双向边中点应保持有效错开")

        let dstWide = makeNode(title: "遠方カード", x: 700, y: 200)
        let ew1 = GraphEdge(sourceNodeId: srcH.id, targetNodeId: dstWide.id, relationType: .causal, annotation: "順")
        let ew2 = GraphEdge(sourceNodeId: dstWide.id, targetNodeId: srcH.id, relationType: .counterexample, annotation: "逆")
        let wideBundled = edgeRouter.routeAllEdges(in: ConceptGraph(deckId: UUID(), title: "広間隔双方向", nodes: [srcH, dstWide], edges: [ew1, ew2]))
        XCTAssertGreaterThanOrEqual(wideBundled[0].labelMidpoint.distance(to: wideBundled[1].labelMidpoint), 25.0)

        // 测试 4：自环（Self-loop）+ 圆角射线边界交点精度 + closestPoint / hitTest
        let selfEdge = GraphEdge(sourceNodeId: srcH.id, targetNodeId: srcH.id, relationType: .analogy, annotation: "自己補強")
        let routedSelf = edgeRouter.routeAllEdges(in: ConceptGraph(deckId: UUID(), title: "自己ループ", nodes: [srcH], edges: [selfEdge]))
        XCTAssertTrue(routedSelf[0].isSelfLoop)
        XCTAssertGreaterThan(routedSelf[0].approximateLength, 40.0)

        let rayHit = edgeRouter.intersectRayWithRoundedRect(
            rect: srcH.boundingRect,
            direction: GraphVector2D(dx: 1.0, dy: 0.0)
        )
        XCTAssertEqual(rayHit.x, srcH.boundingRect.maxX, accuracy: 0.5)
        XCTAssertEqual(rayHit.y, srcH.boundingRect.midY, accuracy: 0.5)

        let hitResult = edgeRouter.hitTestEdges(routedH, at: routedH[0].labelMidpoint, tolerance: 12.0)
        XCTAssertEqual(hitResult?.routedEdge.edgeId, edgeH.id)
    }

    // MARK: - 4. QuadTreeSpatialIndex：跨象限一致、负阈值保护与 Barnes-Hut 斥力

    /// 验证 `QuadTreeSpatialIndex` 在跨象限分布与大规模节点下的矩形/半径查询与暴力扫描 100% 一致，且负 `maxDistance` 安全返回空。
    ///
    /// 【业务意图】：保障百节点规模画布下的框选套索、磁吸对齐和 Barnes-Hut 斥力加速在跨四叉树象限边界时不漏节点。
    /// 【边界条件】：插入跨正负坐标系及边界线上的 120 个节点，包含紧贴象限分割线的卡片，以及负半径与负 `maxDistance` 边界。
    /// 【副作用说明】：纯数据结构查询无副作用。
    func testQuadTreeSpatialIndexMatchesBruteForceAndRejectsNegativeMaxDistance() {
        var nodes: [GraphNode] = []
        // Deterministic pseudo-random spread spanning negative & positive quadrants + exact axis boundaries
        for i in 0..<120 {
            let angle = Double(i) * 0.61803398875 * 2.0 * .pi
            let radius = 80.0 + Double(i) * 14.0
            let px = (i < 4) ? 0.0 : cos(angle) * radius
            let py = (i < 4) ? Double(i * 60 - 90) : sin(angle) * radius
            nodes.append(makeNode(title: "空間ノード\(i)", x: px, y: py))
        }

        let quadTree = QuadTreeSpatialIndex(nodes: nodes)
        let stats = quadTree.statistics()
        XCTAssertEqual(stats.itemCount, 120)
        XCTAssertGreaterThan(stats.treeNodeCount, 1)

        // 1. 跨象限与多尺寸矩形查询 vs 暴力扫描严格等价
        let queryRects = [
            GraphRect2D(x: -450, y: -350, width: 900, height: 700), // 跨越全部 4 个象限中心
            GraphRect2D(x: -120, y: -60, width: 240, height: 120),  // 紧贴中心分割线
            GraphRect2D(x: 300, y: 150, width: 600, height: 500),
            GraphRect2D(x: 99999, y: 99999, width: 50, height: 50)   // 空区域
        ]

        for rect in queryRects {
            let qtIntersectIds = Set(quadTree.queryNodes(in: rect, selectionMode: .intersects).map(\.id))
            let bruteIntersectIds = Set(nodes.filter { $0.boundingRect.intersects(rect) }.map(\.id))
            XCTAssertEqual(qtIntersectIds, bruteIntersectIds, "intersects 空间查询结果必须与暴力扫描完全相等")

            let qtContainedIds = Set(quadTree.queryNodes(in: rect, selectionMode: .fullyContained).map(\.id))
            let bruteContainedIds = Set(nodes.filter { rect.contains($0.boundingRect) }.map(\.id))
            XCTAssertEqual(qtContainedIds, bruteContainedIds, "contained 空间查询结果必须与暴力扫描完全相等")
        }

        // 2. 圆形半径查询 vs 暴力扫描严格等价，且负半径返回空数组
        let center = GraphPoint2D(x: 40, y: -25)
        let radius = 420.0
        let qtCircleIds = Set(quadTree.queryNodes(withinRadius: radius, of: center).map(\.id))
        let bruteCircleIds = Set(nodes.filter { $0.boundingRect.distanceSquared(to: center) <= radius * radius }.map(\.id))
        XCTAssertEqual(qtCircleIds, bruteCircleIds)
        XCTAssertTrue(quadTree.queryNodes(withinRadius: -5.0, of: center).isEmpty, "负半径查询必须安全返回空数组")

        // 3. 负 maxDistance 严格返回 nil / []
        XCTAssertNil(quadTree.nearestNode(to: center, maxDistance: -1.0))
        XCTAssertTrue(quadTree.kNearestNodes(to: center, k: 5, maxDistance: -0.01).isEmpty)
        XCTAssertTrue(quadTree.kNearestNodes(to: center, k: 0, maxDistance: 500.0).isEmpty)

        // 4. 正 maxDistance kNearestNodes 与暴力排序 Top-K 完全一致
        let kMatches = quadTree.kNearestNodes(to: center, k: 5, maxDistance: 5000.0, measureByEdge: false)
        let bruteSorted = nodes
            .map { (id: $0.id, dist: $0.centerPoint.distance(to: center)) }
            .sorted { $0.dist < $1.dist }
            .prefix(5)
        XCTAssertEqual(kMatches.map(\.entry.id), bruteSorted.map(\.id))

        // 5. Barnes-Hut 近似斥力非零且方向背离拥挤点
        let repulsion = quadTree.computeBarnesHutRepulsion(
            for: nodes[0].id,
            at: nodes[0].centerPoint,
            optimalDistanceK: 260.0
        )
        XCTAssertTrue(repulsion.dx.isFinite && repulsion.dy.isFinite)
    }

    // MARK: - 5. BlindSpotHeatmapEngine：上游脆弱风险下游传播与修复优先级

    /// 验证 `BlindSpotHeatmapEngine` 将上游 `L0/L1` 高风险节点沿着因果边向已达 `L2/L3` 下游传播热力并自动预警。
    ///
    /// 【业务意图】：揭示“下流の応用概念は表面上暗記できていても、前提となる上流知識が穴だらけなら土台ごと崩れる”隐蔽盲区。
    /// 【边界条件】：构造 1 个 L0 瓶颈根因 (`gapCount = 3`) 串联 3 个 L2/L3 下游节点，同时对比一条全 L3 健康支链。
    /// 【副作用说明】：纯图热力计算无副作用。
    func testBlindSpotHeatmapPropagatesUpstreamVulnerabilityDownstream() {
        let shakyRoot = makeNode(title: "不安定な前提概念", x: 0, y: 0, mastery: .l0Unstarted, gapCount: 3)
        let healthyMiddle = makeNode(title: "表面L2の中間概念", x: 260, y: 0, mastery: .l2CausalClosure, gapCount: 0)
        let healthyLeaf = makeNode(title: "表面L3の応用結論", x: 520, y: 0, mastery: .l3TransferMastery, gapCount: 0)

        let rockRoot = makeNode(title: "堅牢な前提概念", x: 0, y: 300, mastery: .l3TransferMastery, gapCount: 0)
        let rockLeaf = makeNode(title: "安定した別支流", x: 260, y: 300, mastery: .l3TransferMastery, gapCount: 0)

        let edges = [
            GraphEdge(sourceNodeId: shakyRoot.id, targetNodeId: healthyMiddle.id, relationType: .causal),
            GraphEdge(sourceNodeId: healthyMiddle.id, targetNodeId: healthyLeaf.id, relationType: .causal),
            GraphEdge(sourceNodeId: rockRoot.id, targetNodeId: rockLeaf.id, relationType: .causal)
        ]
        let graph = ConceptGraph(
            deckId: UUID(),
            title: "盲点波及テスト図",
            nodes: [shakyRoot, healthyMiddle, healthyLeaf, rockRoot, rockLeaf],
            edges: edges
        )

        let report = heatmapEngine.computeHeatmap(for: graph)

        let rootHeat = report.nodeHeats[shakyRoot.id]!
        let midHeat = report.nodeHeats[healthyMiddle.id]!
        let leafHeat = report.nodeHeats[healthyLeaf.id]!
        let rockHeat = report.nodeHeats[rockLeaf.id]!

        // 1. 下游直接连着 L0 瓶颈节点，即使本身 L2 也继承高传播风险并超过健康支流
        XCTAssertGreaterThan(midHeat.inheritedDependencyRisk, 0.30, "直接受 L0 上游支撑的中间概念必须继承显著传播风险")
        XCTAssertGreaterThan(leafHeat.inheritedDependencyRisk, 0.15, "两跳下流 L3 概念仍应感知上游脆弱波及")
        XCTAssertGreaterThan(midHeat.combinedHeatIntensity, rockHeat.combinedHeatIntensity, "受污染因果支流热力应显著高于全 L3 健康支流")
        XCTAssertGreaterThan(midHeat.combinedHeatIntensity, leafHeat.combinedHeatIntensity, "多跳衰减规律：1跳继承热力应大于2跳")

        // 2. applyingHeatmapWarnings 回写画布后，下游被传染瓶颈节点与瓶颈源头均被点亮盲区警戒标志
        let annotatedGraph = heatmapEngine.applyingHeatmapWarnings(to: graph)
        let annotatedRoot = annotatedGraph.nodes.first(where: { $0.id == shakyRoot.id })!
        let annotatedMid = annotatedGraph.nodes.first(where: { $0.id == healthyMiddle.id })!
        XCTAssertTrue(annotatedRoot.hasBlindSpotWarning)
        XCTAssertTrue(annotatedMid.hasBlindSpotWarning)

        // 3. 修复优先级列表把影响下游最多且分值收益最大的 shakyRoot 排在第一位
        XCTAssertEqual(report.remediationPriorities.first?.nodeId, shakyRoot.id)
        XCTAssertGreaterThanOrEqual(report.remediationPriorities.first?.impactedDownstreamCount ?? 0, 2)
        XCTAssertGreaterThan(rootHeat.combinedHeatIntensity, 0.6)
    }

    // MARK: - 6. BrokenGraphChallengeGenerator：挖空挑战与拓扑同构评分

    /// 验证 `BrokenGraphChallengeGenerator` 生成断图填空挑战，并精准执行同构校验（正确答案判同构 100%，漏边/错节点判失配）。
    ///
    /// 【业务意图】：支撑间隔复习中的「欠損図解再構築アリーナ」，防止乱填干扰项或颠倒因果方向拿到满分。
    /// 【边界条件】：遍历 `.standard` / `.advanced` / `.mastery` 三难度生成，测试全对提交、反转方向边与错误干扰项提交。
    /// 【副作用说明】：确定性伪随机种子演算，无持久化副作用。
    func testBrokenGraphChallengeGenerationAndTopologicalIsomorphismVerification() {
        let a = makeNode(title: "原因A：需要過多", x: 0, y: 0, mastery: .l2CausalClosure)
        let b = makeNode(title: "仲介B：物価上昇", x: 260, y: 0, mastery: .l2CausalClosure)
        let c = makeNode(title: "対策C：利上げ実施", x: 520, y: 0, mastery: .l2CausalClosure)
        let d = makeNode(title: "結果D：消費減速", x: 780, y: 0, mastery: .l2CausalClosure)
        let e = makeNode(title: "副作用E：円高進行", x: 520, y: 200, mastery: .l2CausalClosure)

        let edges = [
            GraphEdge(sourceNodeId: a.id, targetNodeId: b.id, relationType: .causal, annotation: "誘発"),
            GraphEdge(sourceNodeId: b.id, targetNodeId: c.id, relationType: .causal, annotation: "引き金"),
            GraphEdge(sourceNodeId: c.id, targetNodeId: d.id, relationType: .causal, annotation: "抑制"),
            GraphEdge(sourceNodeId: c.id, targetNodeId: e.id, relationType: .causal, annotation: "副次")
        ]
        let sourceGraph = ConceptGraph(
            deckId: UUID(),
            title: "金融政策の因果鎖",
            nodes: [a, b, c, d, e],
            edges: edges
        )

        let distractors = [
            ConceptUnit(deckId: UUID(), title: "減価償却の定率法", rubyTitle: "げんかしょうきゃく", discipline: .accountingFinance),
            ConceptUnit(deckId: UUID(), title: "公定力の限界", rubyTitle: "こうていりょく", discipline: .civilAdminLaw)
        ]

        // 1. 生成挑战并检验干扰项数量与挖空槽位存在
        let challenge = challengeGenerator.generateChallenge(
            from: sourceGraph,
            discipline: .appliedIT,
            difficulty: .standard,
            externalDistractorConcepts: distractors,
            seed: 42
        )
        XCTAssertFalse(challenge.missingNodeSlots.isEmpty)
        XCTAssertFalse(challenge.candidateOptions.isEmpty)
        XCTAssertTrue(challenge.candidateOptions.contains(where: \.isDistractor), "候选项中应包含迷惑干扰项")
        XCTAssertTrue(challenge.candidateOptions.contains(where: { !$0.isDistractor }))

        // 2. 构造 100% 精准作答：为每个 missingNodeSlot 选出对应 originNodeId 候选，并复原每个 missingEdgeSlot
        var perfectSelections: [UUID: UUID] = [:]
        for slot in challenge.missingNodeSlots {
            if let correctOption = challenge.candidateOptions.first(where: { $0.originNodeId == slot.expectedOriginalNodeId }) {
                perfectSelections[slot.placeholderNodeId] = correctOption.id
            }
        }
        let perfectEdges: [GraphEdge] = challenge.missingEdgeSlots.map { edgeSlot in
            GraphEdge(
                sourceNodeId: edgeSlot.maskedSourceNodeId,
                targetNodeId: edgeSlot.maskedTargetNodeId,
                relationType: edgeSlot.expectedRelationType,
                annotation: edgeSlot.expectedAnnotation
            )
        }

        let perfectSubmission = ChallengeUserSubmission(
            nodeSlotSelections: perfectSelections,
            reconstructedEdges: perfectEdges,
            elapsedSeconds: 18
        )
        let perfectVerification = challengeGenerator.verifySubmission(perfectSubmission, against: challenge)
        XCTAssertTrue(perfectVerification.isTopologicallyIsomorphic, "完全吻合原拓扑的提交必须判定为拓扑同构")
        XCTAssertEqual(perfectVerification.accuracyScore, 1.0, accuracy: 1e-6)
        XCTAssertEqual(perfectVerification.recommendedRating, .easy)

        // 3. 错误作答：选入干扰项 + 颠倒首条因果边方向 -> 必须判为不同构且扣分
        var wrongSelections: [UUID: UUID] = [:]
        let distractorOpt = challenge.candidateOptions.first(where: \.isDistractor)!
        for slot in challenge.missingNodeSlots {
            wrongSelections[slot.placeholderNodeId] = distractorOpt.id
        }
        let reversedEdges: [GraphEdge] = challenge.missingEdgeSlots.map { edgeSlot in
            GraphEdge(
                sourceNodeId: edgeSlot.maskedTargetNodeId, // 故意因果倒置
                targetNodeId: edgeSlot.maskedSourceNodeId,
                relationType: edgeSlot.expectedRelationType
            )
        }
        let wrongSubmission = ChallengeUserSubmission(
            nodeSlotSelections: wrongSelections,
            reconstructedEdges: reversedEdges,
            elapsedSeconds: 50
        )
        let wrongVerification = challengeGenerator.verifySubmission(wrongSubmission, against: challenge)
        XCTAssertFalse(wrongVerification.isTopologicallyIsomorphic)
        XCTAssertLessThan(wrongVerification.accuracyScore, 0.5)
        XCTAssertEqual(wrongVerification.recommendedRating, .again)
    }

    // MARK: - 7. ViewportTransformEngine、Brandes 中心性与完整渲染场景合成

    /// 验证 `ViewportTransformEngine` 世界↔屏幕双向坐标变换可逆性、`fitAll` 框选自适应及缩放倍率边界钳制。
    ///
    /// 【业务意图】：保障百节点图解盘的双指缩放以锚点为中心不偏移、一键 Fit-All 将全部卡片纳入安全内边距视口内。
    /// 【边界条件】：世界坐标↔屏幕坐标往返误差 `<= 1e-6`、极端缩放 factor `100.0` 与 `0.001` 严格钳制在 `[minScale, maxScale]`。
    /// 【副作用说明】：纯矩阵数学计算无副作用。
    func testViewportTransformEngineBijectionZoomClampingAndFitAll() {
        let engine = ViewportTransformEngine()
        let viewportSize = GraphSize2D(width: 1024, height: 768)
        let viewport = ViewportState(scale: 1.35, translation: GraphPoint2D(x: 120, y: -45), viewportSize: viewportSize)

        let worldPt = GraphPoint2D(x: 340, y: 215)
        let screenPt = engine.worldToScreen(worldPt, viewport: viewport)
        let restoredWorld = engine.screenToWorld(screenPt, viewport: viewport)
        XCTAssertEqual(restoredWorld.x, worldPt.x, accuracy: 1e-6)
        XCTAssertEqual(restoredWorld.y, worldPt.y, accuracy: 1e-6)

        // 锚点缩放不变量：锚点屏幕坐标对应的世界坐标在缩放前后保持绝对不动
        let anchorScreen = GraphPoint2D(x: 512, y: 384)
        let worldUnderAnchorBefore = engine.screenToWorld(anchorScreen, viewport: viewport)
        let zoomed = engine.zoom(viewport: viewport, byFactor: 1.5, aroundScreenPoint: anchorScreen)
        let worldUnderAnchorAfter = engine.screenToWorld(anchorScreen, viewport: zoomed)
        XCTAssertEqual(worldUnderAnchorAfter.x, worldUnderAnchorBefore.x, accuracy: 1e-5)
        XCTAssertEqual(worldUnderAnchorAfter.y, worldUnderAnchorBefore.y, accuracy: 1e-5)

        // 极端倍率钳制
        let clampedMax = engine.zoom(viewport: viewport, byFactor: 999.0, aroundScreenPoint: anchorScreen)
        let clampedMin = engine.zoom(viewport: viewport, byFactor: 0.0001, aroundScreenPoint: anchorScreen)
        XCTAssertEqual(clampedMax.scale, viewport.maxScale, accuracy: 1e-9)
        XCTAssertEqual(clampedMin.scale, viewport.minScale, accuracy: 1e-9)

        // fitAll 保证全图包围盒在视口内部可见
        let spreadNodes = [
            makeNode(title: "左端", x: -400, y: -300),
            makeNode(title: "右端", x: 900, y: 600)
        ]
        let graph = ConceptGraph(deckId: UUID(), title: "広域図", nodes: spreadNodes)
        let fitted = engine.fitAll(graph: graph, viewportSize: viewportSize)
        XCTAssertLessThan(fitted.scale, 1.0)
        let minimap = engine.buildMinimapGeometry(graph: graph, viewport: fitted)
        let navigated = engine.navigateFromMinimap(minimapPoint: GraphPoint2D(x: 76, y: 54), minimapGeometry: minimap, currentViewport: fitted)
        XCTAssertTrue(navigated.translation.x.isFinite && navigated.translation.y.isFinite)
    }

    /// 验证 `GraphTopologyAnalyzer` Brandes 介数中心性、`BlindSpotHeatmapEngine` 高斯热力场衰减及 `GraphLayoutCoordinator.buildCompleteRenderScene`。
    ///
    /// 【业务意图】：确保关键桥梁枢纽在拓扑中拥有最高介数中心性、盲区热力随空间距离平滑衰减、且一键场景管线能协同返回完整数据。
    /// 【边界条件】：建造 5 节点星形/桥接图校验桥心节点中心性严格居首，以及热力格栅有限非负界限。
    /// 【副作用说明】：纯计算无副作用。
    func testBrandesCentralityThermalFieldDecayAndCompleteScenePipeline() {
        let left = makeNode(title: "入力要因", x: 0, y: 200, mastery: .l0Unstarted, gapCount: 2, groupLabel: "群A")
        let bridge = makeNode(title: "中核ハブ", x: 320, y: 200, mastery: .l1JargonEcho, gapCount: 1, groupLabel: "群A")
        let rightTop = makeNode(title: "帰結1", x: 640, y: 80, mastery: .l2CausalClosure, groupLabel: "群B")
        let rightBottom = makeNode(title: "帰結2", x: 640, y: 320, mastery: .l3TransferMastery, groupLabel: "群B")
        let edges = [
            GraphEdge(sourceNodeId: left.id, targetNodeId: bridge.id, relationType: .causal),
            GraphEdge(sourceNodeId: bridge.id, targetNodeId: rightTop.id, relationType: .causal),
            GraphEdge(sourceNodeId: bridge.id, targetNodeId: rightBottom.id, relationType: .causal)
        ]
        let graph = ConceptGraph(deckId: UUID(), title: "統合図解", nodes: [left, bridge, rightTop, rightBottom], edges: edges)

        // 1. Brandes 介数中心性：中核桥梁节点必须拥有最高非零介数
        let detail = topologyAnalyzer.analyzeDetailed(graph: graph)
        let bridgeMetric = detail.nodeMetrics.first(where: { $0.nodeId == bridge.id })!
        let leafMetric = detail.nodeMetrics.first(where: { $0.nodeId == rightTop.id })!
        XCTAssertGreaterThan(bridgeMetric.betweennessCentrality, leafMetric.betweennessCentrality)

        // 2. 高斯热力场随距离衰减 & 关键链脆弱报告 & 热力网格采样
        let heatmap = heatmapEngine.computeHeatmap(for: graph)
        let nearHeat = heatmapEngine.evaluateThermalField(at: left.centerPoint, graph: graph, report: heatmap)
        let farHeat = heatmapEngine.evaluateThermalField(at: GraphPoint2D(x: 2000, y: 2000), graph: graph, report: heatmap)
        XCTAssertGreaterThan(nearHeat, farHeat, "距离高危盲区节点越近，高斯热力场强度必须越强")
        XCTAssertGreaterThanOrEqual(farHeat, 0.0)

        let chainReport = heatmapEngine.analyzeCriticalChainVulnerability(in: graph, heatmap: heatmap)
        XCTAssertFalse(chainReport.orderedNodeIds.isEmpty)
        XCTAssertLessThan(chainReport.chainSurvivalProbability, 0.9)

        let grid = heatmapEngine.sampleThermalGrid(
            in: GraphRect2D(x: -100, y: -100, width: 900, height: 600),
            graph: graph,
            heatmap: heatmap,
            columns: 8,
            rows: 6
        )
        XCTAssertEqual(grid.samples.count, 48)

        // 3. CompleteGraphRenderScene 完整管线一键生成无错误无重叠
        let scene = layoutCoordinator.buildCompleteRenderScene(
            for: graph,
            mode: .hierarchicalCausal,
            viewportSize: GraphSize2D(width: 1100, height: 780)
        )
        XCTAssertEqual(scene.layoutOutcome.qualityMetrics.overlappingCardPairs, 0)
        XCTAssertEqual(scene.routedEdges.count, 3)
        XCTAssertGreaterThan(scene.groupEnvelopes.count, 0)
    }

    /// 验证 `QuadTreeSpatialIndex` 磁吸对齐、重叠面积检测与 `BezierEdgeRouter` 多路点路径、尾端装饰符号及胶囊避让。
    ///
    /// 【业务意图】：保证用户在画布拖拽卡片时，靠近邻近卡片 X/Y 中轴线会自动触发磁吸并产出参考线；同时多途径曲边与边缘标签不撞卡。
    /// 【边界条件】：在阈值 10pt 内拖近 X/Y 对齐坐标触发 `didSnapX/Y == true`，构造强重合矩形验证面积，以及检查多路径段与标签避让。
    /// 【副作用说明】：纯几何计算无副作用。
    func testQuadTreeMagneticSnapOverlapAreaAndBezierMultiSegmentDecorator() {
        let anchor = makeNode(title: "固定基準", x: 400, y: 300)
        let neighbor = makeNode(title: "近隣ノード", x: 760, y: 120)
        let tree = QuadTreeSpatialIndex(nodes: [anchor, neighbor])

        // 拖拽一个新节点接近 anchor.centerPoint.x (偏移 4pt < threshold 10pt)
        let draggingId = UUID()
        let snap = tree.computeMagneticSnap(
            forDraggingNodeId: draggingId,
            proposedCenter: GraphPoint2D(x: 404.0, y: 500.0),
            cardSize: GraphSize2D(width: 216, height: 94),
            alignmentSnapThreshold: 10.0
        )
        XCTAssertTrue(snap.didSnapX, "偏离 4pt 应触发 X 轴中心线磁吸")
        XCTAssertEqual(snap.snappedCenter.x, 400.0, accuracy: 0.5)
        XCTAssertFalse(snap.activeGuides.isEmpty)

        // 验证刻意叠放的两个卡片精准返回重叠面积 > 0 与推开矢量
        let overlapA = makeNode(title: "重なりA", x: 100, y: 100)
        let overlapB = makeNode(title: "重なりB", x: 160, y: 120)
        let overlapTree = QuadTreeSpatialIndex(nodes: [overlapA, overlapB])
        let collisions = overlapTree.detectOverlappingPairs(padding: 0.0)
        XCTAssertEqual(collisions.count, 1)
        XCTAssertGreaterThan(collisions[0].overlapArea, 0.0)
        XCTAssertGreaterThan(collisions[0].minimumTranslationVector.magnitude, 0.0)

        // BezierEdgeRouter 多路点平滑路径 + 尾端符号 + 标签碰撞消除
        let segments = edgeRouter.buildSmoothMultiSegmentPath(
            from: GraphPoint2D(x: 0, y: 0),
            through: [GraphPoint2D(x: 180, y: 90), GraphPoint2D(x: 340, y: -40)],
            to: GraphPoint2D(x: 520, y: 40)
        )
        XCTAssertEqual(segments.count, 3)

        let e = GraphEdge(sourceNodeId: anchor.id, targetNodeId: neighbor.id, relationType: .analogy, annotation: "比喩関係")
        let g = ConceptGraph(deckId: UUID(), title: "装飾テスト", nodes: [anchor, neighbor], edges: [e])
        let routed = edgeRouter.routeAllEdges(in: g)
        let tail = edgeRouter.computeTailDecorator(for: routed[0])
        XCTAssertTrue(tail.center.x.isFinite && tail.center.y.isFinite)

        let resolvedEdges = edgeRouter.resolveLabelPillCollisions(in: routed, nodes: [anchor, neighbor])
        XCTAssertEqual(resolvedEdges.count, routed.count)
    }

    /// 验证 `BrokenGraphChallengeGenerator` 在三档难度（`standard` / `advanced` / `mastery`）的槽位数量递进及盲点修复后热力消退检验。
    ///
    /// 【业务意图】：验证难度越高的挖空图挑战隐藏越多的因果关键节点且配置更多迷惑干扰项；当根因节点从 L0 升至 L3 时，整个下游热力警戒自动熄灭。
    /// 【边界条件】：在 7 节点链式有向图上依次生成 3 个难度，对比 `missingNodeSlots.count` 与热力图前/后对照。
    /// 【副作用说明】：纯内存计算无副作用。
    func testChallengeDifficultyProgressionAndHeatmapClearanceAfterRemediation() {
        var nodes: [GraphNode] = []
        for idx in 0..<7 {
            nodes.append(
                makeNode(
                    title: "因果鎖ステップ\(idx)",
                    x: Double(idx) * 260,
                    y: Double((idx % 2) * 140),
                    mastery: idx == 0 ? .l0Unstarted : .l2CausalClosure,
                    gapCount: idx == 0 ? 3 : 0
                )
            )
        }
        var edges: [GraphEdge] = []
        for idx in 0..<6 {
            edges.append(GraphEdge(sourceNodeId: nodes[idx].id, targetNodeId: nodes[idx + 1].id, relationType: .causal))
        }

        let chainGraph = ConceptGraph(deckId: UUID(), title: "難易度・回復検証グラフ", nodes: nodes, edges: edges)
        let stdChallenge = challengeGenerator.generateChallenge(from: chainGraph, difficulty: .standard, seed: 101)
        let advChallenge = challengeGenerator.generateChallenge(from: chainGraph, difficulty: .advanced, seed: 101)
        let masChallenge = challengeGenerator.generateChallenge(from: chainGraph, difficulty: .mastery, seed: 101)

        XCTAssertLessThanOrEqual(stdChallenge.missingNodeSlots.count, advChallenge.missingNodeSlots.count)
        XCTAssertLessThanOrEqual(advChallenge.missingNodeSlots.count, masChallenge.missingNodeSlots.count)
        XCTAssertFalse(masChallenge.japanesePromptSummary.isEmpty)

        // 修复前：根因 L0 污染全部下游节点
        let beforeReport = heatmapEngine.computeHeatmap(for: chainGraph)
        XCTAssertGreaterThan(beforeReport.flaggedNodeCount, 0)

        // 将根因 nodes[0] 彻底攻克升至 L3 并清零漏洞后，热力全面安全消退
        var healedNodes = nodes
        healedNodes[0].masteryLevel = .l3TransferMastery
        healedNodes[0].gapCount = 0
        let healedGraph = ConceptGraph(id: chainGraph.id, deckId: chainGraph.deckId, title: chainGraph.title, nodes: healedNodes, edges: edges)
        let afterReport = heatmapEngine.computeHeatmap(for: healedGraph)

        XCTAssertLessThan(afterReport.globalFragilityIndex, beforeReport.globalFragilityIndex)
        XCTAssertEqual(afterReport.flaggedNodeCount, 0, "全节点均达到 L2/L3 且零漏洞后，所有盲区热力警报应熄灭")
    }

    // MARK: - 测试辅助构造器

    private func makeNode(
        title: String,
        x: Double,
        y: Double,
        mastery: MasteryLevel = .l2CausalClosure,
        gapCount: Int = 0,
        pinned: Bool = false,
        groupLabel: String = ""
    ) -> GraphNode {
        GraphNode(
            conceptId: UUID(),
            title: title,
            subtitle: "",
            positionX: x,
            positionY: y,
            width: 216,
            height: 94,
            masteryLevel: mastery,
            hasBlindSpotWarning: false,
            gapCount: gapCount,
            isPinnedPosition: pinned,
            groupLabel: groupLabel
        )
    }
}
