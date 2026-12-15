import Foundation

/// 【职责说明】：贝塞尔连线路由参数配置（卡片圆角半径、平行边间距、避障灵敏度与箭头尺寸）。
/// 【设计模式】：参数对象 (Parameter Object)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct EdgeRoutingOptions: Codable, Hashable, Sendable {
    /// 卡片圆角半径（与设计令牌 `KataruRadius.node = 14` 对齐）。
    public var cardCornerRadius: Double
    /// 平行多条连线之间的法向分离步长（pt）。
    public var parallelBundleSpacing: Double
    /// 常规单边控制柄长度比例（相对弦长）。
    public var defaultHandleFactor: Double
    /// 遇到中间遮挡卡片时的法向绕行偏移增益。
    public var obstacleDeflectionStrength: Double
    /// 终点箭头三角形长度。
    public var arrowheadLength: Double
    /// 终点箭头半翼展宽度。
    public var arrowheadHalfWidth: Double
    /// 是否启用基于四叉树的中间卡片避障偏移。
    public var enableObstacleAvoidance: Bool

    public static let standard = EdgeRoutingOptions()

    public init(
        cardCornerRadius: Double = 14.0,
        parallelBundleSpacing: Double = 30.0,
        defaultHandleFactor: Double = 0.34,
        obstacleDeflectionStrength: Double = 1.25,
        arrowheadLength: Double = 11.5,
        arrowheadHalfWidth: Double = 5.4,
        enableObstacleAvoidance: Bool = true
    ) {
        self.cardCornerRadius = max(0.0, cardCornerRadius)
        self.parallelBundleSpacing = max(8.0, parallelBundleSpacing)
        self.defaultHandleFactor = max(0.1, min(0.75, defaultHandleFactor))
        self.obstacleDeflectionStrength = max(0.0, obstacleDeflectionStrength)
        self.arrowheadLength = max(4.0, arrowheadLength)
        self.arrowheadHalfWidth = max(2.0, arrowheadHalfWidth)
        self.enableObstacleAvoidance = enableObstacleAvoidance
    }
}

/// 【职责说明】：纯粹数学三次贝塞尔曲线段值对象，支持 De Casteljau 求值、精确导数切线、高斯-勒让德弧长积分及最近点命中测试。
/// 【设计模式】：数学几何值对象 (Parametric Curve Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct CubicBezierSegment: Codable, Hashable, Sendable {
    public let p0: GraphPoint2D
    public let c1: GraphPoint2D
    public let c2: GraphPoint2D
    public let p3: GraphPoint2D

    public init(p0: GraphPoint2D, c1: GraphPoint2D, c2: GraphPoint2D, p3: GraphPoint2D) {
        self.p0 = p0
        self.c1 = c1
        self.c2 = c2
        self.p3 = p3
    }

    /// 使用 De Casteljau 数值稳定算法在参数 `t ∈ [0, 1]` 处求值。
    ///
    /// 【业务意图】：精确采样贝塞尔曲线坐标以供绘制、命中探测与标签定位。
    /// 【边界条件】：参数 `t` 自动钳位到 `[0, 1]`。
    /// 【副作用说明】：纯函数无副作用。
    public func point(at rawT: Double) -> GraphPoint2D {
        let t = min(1.0, max(0.0, rawT.isFinite ? rawT : 0.0))
        let a = p0.interpolated(to: c1, factor: t)
        let b = c1.interpolated(to: c2, factor: t)
        let c = c2.interpolated(to: p3, factor: t)
        let d = a.interpolated(to: b, factor: t)
        let e = b.interpolated(to: c, factor: t)
        return d.interpolated(to: e, factor: t)
    }

    /// 计算参数 `t` 处的一阶导数切向量 `B'(t)`。
    ///
    /// 【业务意图】：用于计算终点箭头的精准朝向切线与起点出射方向。
    /// 【边界条件】：若控制柄与端点重合导致导数为零向量，自动回退为相邻支撑点连线或全局弦方向。
    /// 【副作用说明】：纯函数无副作用。
    public func derivative(at rawT: Double) -> GraphVector2D {
        let t = min(1.0, max(0.0, rawT.isFinite ? rawT : 0.0))
        let omt = 1.0 - t
        let term1 = (c1 - p0) * (3.0 * omt * omt)
        let term2 = (c2 - c1) * (6.0 * omt * t)
        let term3 = (p3 - c2) * (3.0 * t * t)
        let d = term1 + term2 + term3
        if d.magnitudeSquared > 1e-9 {
            return d
        }
        // 处理退化重合控制柄：取高阶局部割线作为方向回退
        if t > 0.5 {
            let fallback = p3 - c1
            if fallback.magnitudeSquared > 1e-9 { return fallback }
        } else {
            let fallback = c2 - p0
            if fallback.magnitudeSquared > 1e-9 { return fallback }
        }
        return p3 - p0
    }

    /// 计算参数 `t` 处的单位切向量。
    public func unitTangent(at t: Double) -> GraphVector2D {
        derivative(at: t).normalized()
    }

    /// 使用 5 点高斯-勒让德（Gauss-Legendre）积分近似计算子区间 `[0, tEnd]` 的精确弧长。
    ///
    /// 【业务意图】：计算曲线实际视觉长度并用于等弧长中点定位，避免标签在非对称控制柄下偏离视觉中心。
    /// 【边界条件】：`tEnd <= 0` 返回 `0.0`。
    /// 【副作用说明】：纯函数无副作用。
    public func arcLength(upTo rawTEnd: Double = 1.0) -> Double {
        let tEnd = min(1.0, max(0.0, rawTEnd))
        guard tEnd > 1e-6 else { return 0.0 }

        // 5点 Gauss-Legendre 节点 [-1, 1] 与权重
        let abscissae = [-0.9061798459386640, -0.5384693101056831, 0.0, 0.5384693101056831, 0.9061798459386640]
        let weights = [0.2369268850561891, 0.4786286704993665, 0.5688888888888889, 0.4786286704993665, 0.2369268850561891]

        // 将 [0, tEnd] 分为 4 个子区间做复合积分，对三次曲率精度极高
        let segments = 4
        let segSize = tEnd / Double(segments)
        var total = 0.0

        for s in 0..<segments {
            let a = Double(s) * segSize
            let b = a + segSize
            let half = (b - a) * 0.5
            let mid = (a + b) * 0.5
            var segSum = 0.0
            for k in 0..<5 {
                let t = mid + half * abscissae[k]
                segSum += weights[k] * derivative(at: t).magnitude
            }
            total += half * segSum
        }
        return total
    }

    /// 利用累积弧长表＋二分查找求曲线真正视觉弧长中点（默认 `fraction = 0.5`）。
    ///
    /// 【业务意图】：令连线关系标签胶囊（如「因果・導出」）精准贴合曲线视觉正中央。
    /// 【边界条件】：弧长近零时回退返回 `p0`。
    /// 【副作用说明】：纯函数无副作用。
    public func pointAtArcFraction(_ rawFraction: Double = 0.5) -> (point: GraphPoint2D, parameterT: Double, tangent: GraphVector2D) {
        let fraction = min(1.0, max(0.0, rawFraction))
        let samples = 24
        var cumulativeLengths = Array(repeating: 0.0, count: samples + 1)
        var prev = p0
        for i in 1...samples {
            let t = Double(i) / Double(samples)
            let curr = point(at: t)
            cumulativeLengths[i] = cumulativeLengths[i - 1] + prev.distance(to: curr)
            prev = curr
        }
        let totalLen = cumulativeLengths[samples]
        guard totalLen > 1e-6 else {
            return (p0, 0.5, unitTangent(at: 0.5))
        }

        let targetLen = totalLen * fraction
        // 在采样表内二分定位再线性细化
        var low = 0
        var high = samples
        while low + 1 < high {
            let mid = (low + high) / 2
            if cumulativeLengths[mid] <= targetLen {
                low = mid
            } else {
                high = mid
            }
        }
        let segLen = max(1e-9, cumulativeLengths[high] - cumulativeLengths[low])
        let localRatio = (targetLen - cumulativeLengths[low]) / segLen
        let refinedT = (Double(low) + localRatio) / Double(samples)
        return (point(at: refinedT), refinedT, unitTangent(at: refinedT))
    }

    /// 计算外部查询点到三次贝塞尔曲线的最短距离及对应参数 `t*`。
    ///
    /// 【业务意图】：支持用户在画布上精确点选纤细的弯曲连线（弹出关系编辑或删除菜单）。
    /// 【边界条件】：先以 20 点均匀网格粗搜最近区间，再用黄金分割精化 14 步，确保不会陷入局部极大值陷阱。
    /// 【副作用说明】：纯函数无副作用。
    public func closestPoint(to target: GraphPoint2D) -> (point: GraphPoint2D, parameterT: Double, distance: Double) {
        let gridSteps = 20
        var bestT = 0.0
        var bestDistSq = Double.greatestFiniteMagnitude

        for i in 0...gridSteps {
            let t = Double(i) / Double(gridSteps)
            let pt = point(at: t)
            let dSq = pt.distanceSquared(to: target)
            if dSq < bestDistSq {
                bestDistSq = dSq
                bestT = t
            }
        }

        // 在最佳粗样点邻域区间执行黄金分割搜索精化
        let halfWindow = 1.0 / Double(gridSteps)
        var lo = max(0.0, bestT - halfWindow)
        var hi = min(1.0, bestT + halfWindow)
        let invPhi = 0.6180339887498949 // (sqrt(5) - 1) / 2

        var x1 = hi - (hi - lo) * invPhi
        var x2 = lo + (hi - lo) * invPhi
        var f1 = point(at: x1).distanceSquared(to: target)
        var f2 = point(at: x2).distanceSquared(to: target)

        for _ in 0..<14 {
            if f1 < f2 {
                hi = x2
                x2 = x1
                f2 = f1
                x1 = hi - (hi - lo) * invPhi
                f1 = point(at: x1).distanceSquared(to: target)
            } else {
                lo = x1
                x1 = x2
                f1 = f2
                x2 = lo + (hi - lo) * invPhi
                f2 = point(at: x2).distanceSquared(to: target)
            }
        }

        let finalT = (lo + hi) * 0.5
        let finalPt = point(at: finalT)
        return (finalPt, finalT, finalPt.distance(to: target))
    }

    /// 估算整条贝塞尔曲线控制多边形外接包围盒（用于视口快速剔除与小地图包围估算）。
    public var controlBoundingBox: GraphRect2D {
        let minX = min(min(p0.x, c1.x), min(c2.x, p3.x))
        let maxX = max(max(p0.x, c1.x), max(c2.x, p3.x))
        let minY = min(min(p0.y, c1.y), min(c2.y, p3.y))
        let maxY = max(max(p0.y, c1.y), max(c2.y, p3.y))
        return GraphRect2D(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }
}

/// 【职责说明】：单条图谱有向边经由路由引擎解算后的完整几何渲染描述。
/// 【设计模式】：几何输出聚合体 (Routed Edge Geometry)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RoutedGraphEdge: Identifiable, Hashable, Sendable {
    public var id: UUID { edgeId }
    public let edgeId: UUID
    public let sourceNodeId: UUID
    public let targetNodeId: UUID
    public let relationType: EdgeRelationType
    public let annotation: String
    public let strength: Double
    public let isSelfLoop: Bool
    /// 平行边组中的序号与总数（用于展示提示）。
    public let parallelIndex: Int
    public let parallelBundleCount: Int
    /// 三次贝塞尔曲线几何。
    public let bezier: CubicBezierSegment
    /// 连线起点端口位置（位于源卡片圆角边界上）。
    public let sourceAnchor: GraphPoint2D
    /// 连线终点尖端位置（位于目标卡片圆角边界上）。
    public let targetAnchor: GraphPoint2D
    /// 用于绘制关系胶囊标签的中点坐标（等弧长 50% 位置）。
    public let labelMidpoint: GraphPoint2D
    /// 标签所在处的切线角度（弧度）。
    public let labelTangentAngle: Double
    /// 终点实心箭头三角形顶点数组（通常为 3 点：`[tip, leftWing, rightWing]`）。
    public let arrowheadPolygon: [GraphPoint2D]
    /// 曲线估算弧长（pt）。
    public let approximateLength: Double
    /// 所使用虚线样式。
    public let dashPattern: [Double]
}

/// 【职责说明】：点击图谱连线命中探测的返回结果。
/// 【设计模式】：查询结果值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct EdgeHitTestResult: Hashable, Sendable {
    public let routedEdge: RoutedGraphEdge
    public let closestPointOnCurve: GraphPoint2D
    public let parameterT: Double
    public let distance: Double
}

/// 【职责说明】：专业级贝塞尔有向边几何路由引擎，精确计算圆角矩形端口交点、平行多重边法向分散、自环耳形环、避障绕行曲线、标签等弧长中点及箭头多边形。
/// 【设计模式】：几何路由器引擎 (Geometric Router Service)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 无状态契约。
public struct BezierEdgeRouter: Sendable {
    private let options: EdgeRoutingOptions

    public init(options: EdgeRoutingOptions = .standard) {
        self.options = options
    }

    /// 批量路由整张图谱中的所有有效边，自动识别平行多重边束并利用四叉树进行障碍卡绕行。
    ///
    /// 【业务意图】：一次遍历生成渲染层所需的全部精准连线几何，避免在 SwiftUI `Canvas` 逐帧绘制中重复计算几何。
    /// 【边界条件】：
    /// 1. 端点缺失的悬空边安全跳过。
    /// 2. 自环边自动生成右上方优雅耳环，不会坍缩为长度为 0 的坏曲线。
    /// 3. 双向边（A→B 与 B→A）自动朝相反法向对称分开，绝不文字叠压。
    /// 【副作用说明】：纯函数无副作用。
    public func routeAllEdges(
        in graph: ConceptGraph,
        suggestedWaypoints: [UUID: [GraphPoint2D]] = [:]
    ) -> [RoutedGraphEdge] {
        let sanitizedNodes = graph.nodes.map { $0.sanitized() }
        let nodeById = Dictionary(uniqueKeysWithValues: sanitizedNodes.map { ($0.id, $0) })
        let spatialIndex = options.enableObstacleAvoidance ? QuadTreeSpatialIndex(nodes: sanitizedNodes) : nil

        // 按无序节点对分组识别平行边（包括同向多关系和反向对称边）
        var bundles: [String: [GraphEdge]] = [:]
        var orderedBundleKeys: [String] = []
        var selfLoopsByNode: [UUID: [GraphEdge]] = [:]

        for edge in graph.edges {
            guard nodeById[edge.sourceNodeId] != nil, nodeById[edge.targetNodeId] != nil else { continue }
            if edge.sourceNodeId == edge.targetNodeId {
                selfLoopsByNode[edge.sourceNodeId, default: []].append(edge)
                continue
            }
            let a = edge.sourceNodeId.uuidString
            let b = edge.targetNodeId.uuidString
            let key = a < b ? "\(a)|\(b)" : "\(b)|\(a)"
            if bundles[key] == nil {
                orderedBundleKeys.append(key)
            }
            bundles[key, default: []].append(edge)
        }

        var routedEdges: [RoutedGraphEdge] = []
        routedEdges.reserveCapacity(graph.edges.count)

        // 1. 路由常规非自环平行边束
        for key in orderedBundleKeys {
            guard let group = bundles[key] else { continue }
            // 按边语义、方向、UUID 稳定排序确保束内排布顺序确定
            let sortedGroup = group.sorted {
                if $0.sourceNodeId.uuidString != $1.sourceNodeId.uuidString {
                    return $0.sourceNodeId.uuidString < $1.sourceNodeId.uuidString
                }
                return $0.id.uuidString < $1.id.uuidString
            }

            let count = sortedGroup.count
            for (index, edge) in sortedGroup.enumerated() {
                guard let sourceNode = nodeById[edge.sourceNodeId],
                      let targetNode = nodeById[edge.targetNodeId] else { continue }

                // 确定规范的基准方向（从字典序小节点指向大节点），这样双向边会对称分居两侧！
                let isCanonicalForward = edge.sourceNodeId.uuidString < edge.targetNodeId.uuidString
                let baseStart = isCanonicalForward ? sourceNode.centerPoint : targetNode.centerPoint
                let baseEnd = isCanonicalForward ? targetNode.centerPoint : sourceNode.centerPoint
                let canonicalChord = baseStart.vector(to: baseEnd)
                let canonicalNormal = canonicalChord.normalized().perpendicularLeft

                let signedSlot = Double(index) - Double(count - 1) * 0.5
                let normalOffset = signedSlot * options.parallelBundleSpacing

                let routed = routeSingleEdge(
                    edge: edge,
                    sourceNode: sourceNode,
                    targetNode: targetNode,
                    bundleIndex: index,
                    bundleCount: count,
                    normalOffset: normalOffset,
                    canonicalNormal: canonicalNormal,
                    suggestedWaypoints: suggestedWaypoints[edge.id],
                    spatialIndex: spatialIndex,
                    layoutMode: graph.layoutMode
                )
                routedEdges.append(routed)
            }
        }

        // 2. 路由自环边
        for (nodeId, loops) in selfLoopsByNode {
            guard let node = nodeById[nodeId] else { continue }
            for (idx, edge) in loops.enumerated() {
                routedEdges.append(routeSelfLoop(edge: edge, node: node, loopIndex: idx))
            }
        }

        // 3. 对密集交错的关系标签中点执行微步滑移避让（防止标签胶囊叠压在一起或压在卡片边上）
        let labelAdjusted = resolveLabelPillCollisions(in: routedEdges, nodes: sanitizedNodes)

        // 按原始图谱边顺序恢复稳定排列
        let orderIndex = Dictionary(uniqueKeysWithValues: graph.edges.enumerated().map { ($1.id, $0) })
        return labelAdjusted.sorted { (orderIndex[$0.edgeId] ?? Int.max) < (orderIndex[$1.edgeId] ?? Int.max) }
    }

    /// 精确计算射线从卡片中心点出发与圆角矩形边界的交点坐标。
    ///
    /// 【业务意图】：让连线箭头精确止步于圆角卡片的 1px 描边外沿，绝不刺入文字或悬空留白。
    /// 【边界条件】：
    /// 1. 射线穿过矩形 45° 圆角区时，精确求解射线与圆角四分之一圆弧方程的解析交点。
    /// 2. 方向向量极接近零时回退向右出射。
    /// 【副作用说明】：纯函数无副作用。
    public func intersectRayWithRoundedRect(
        rect: GraphRect2D,
        direction rawDirection: GraphVector2D,
        cornerRadius rawCornerRadius: Double? = nil,
        outwardMargin: Double = 0.0
    ) -> GraphPoint2D {
        let expanded = outwardMargin > 0.0 ? rect.expandedBy(dx: outwardMargin, dy: outwardMargin) : rect
        let dir = rawDirection.normalized()
        let halfW = max(1.0, expanded.width * 0.5)
        let halfH = max(1.0, expanded.height * 0.5)
        let r = min(min(halfW, halfH), max(0.0, rawCornerRadius ?? options.cardCornerRadius))
        let center = expanded.center

        // 先求与普通轴对齐直边矩形的交点参数 t_box
        let tx = abs(dir.dx) > 1e-9 ? (halfW / abs(dir.dx)) : Double.greatestFiniteMagnitude
        let ty = abs(dir.dy) > 1e-9 ? (halfH / abs(dir.dy)) : Double.greatestFiniteMagnitude
        let tBox = min(tx, ty)

        let rawHitX = dir.dx * tBox
        let rawHitY = dir.dy * tBox

        // 判断交点是否落入四个圆角切角正方形区 [halfW - r, halfW] x [halfH - r, halfH]
        let innerW = halfW - r
        let innerH = halfH - r
        if r > 0.5 && abs(rawHitX) > innerW && abs(rawHitY) > innerH {
            // 圆角圆心所在象限偏移
            let cx = rawHitX >= 0 ? innerW : -innerW
            let cy = rawHitY >= 0 ? innerH : -innerH

            // 求解射线 P(t) = (t*dx, t*dy) 与圆 (x - cx)^2 + (y - cy)^2 = r^2 的正交点
            // t^2 - 2*(dx*cx + dy*cy)*t + (cx^2 + cy^2 - r^2) = 0
            let bDot = dir.dx * cx + dir.dy * cy
            let cTerm = cx * cx + cy * cy - r * r
            let discriminant = bDot * bDot - cTerm
            if discriminant >= 0.0 {
                let tArc = bDot + sqrt(discriminant)
                if tArc > 0.0 {
                    return GraphPoint2D(x: center.x + dir.dx * tArc, y: center.y + dir.dy * tArc)
                }
            }
        }

        return GraphPoint2D(x: center.x + rawHitX, y: center.y + rawHitY)
    }

    /// 在给定画布点对已路由的所有贝塞尔连线进行命中测试，返回最近且距离小于 `tolerance` 的边。
    ///
    /// 【业务意图】：让用户能够轻松点中任意弯曲或交叉的因果连线。
    /// 【边界条件】：使用控制多边形扩展包围盒先快速剪枝，再运行高斯+黄金分割精确求距。
    /// 【副作用说明】：纯函数无副作用。
    public func hitTestEdges(
        _ routedEdges: [RoutedGraphEdge],
        at point: GraphPoint2D,
        tolerance: Double = 14.0
    ) -> EdgeHitTestResult? {
        let safeTol = max(2.0, tolerance)
        var best: EdgeHitTestResult?

        for routed in routedEdges {
            let bbox = routed.bezier.controlBoundingBox.expandedBy(dx: safeTol, dy: safeTol)
            guard bbox.contains(point) else { continue }
            let closest = routed.bezier.closestPoint(to: point)
            if closest.distance <= safeTol {
                if best == nil || closest.distance < best!.distance {
                    best = EdgeHitTestResult(
                        routedEdge: routed,
                        closestPointOnCurve: closest.point,
                        parameterT: closest.parameterT,
                        distance: closest.distance
                    )
                }
            }
        }
        return best
    }

    // MARK: - 单条边与自环核心路由实现

    private func routeSingleEdge(
        edge: GraphEdge,
        sourceNode: GraphNode,
        targetNode: GraphNode,
        bundleIndex: Int,
        bundleCount: Int,
        normalOffset: Double,
        canonicalNormal: GraphVector2D,
        suggestedWaypoints: [GraphPoint2D]?,
        spatialIndex: QuadTreeSpatialIndex?,
        layoutMode: GraphLayoutMode
    ) -> RoutedGraphEdge {
        let srcCenter = sourceNode.centerPoint
        let dstCenter = targetNode.centerPoint
        let chord = srcCenter.vector(to: dstCenter)
        let chordLength = max(1.0, chord.magnitude)
        let chordDir = chord.normalized()

        // 1. 计算避障与平行边偏移向量
        var totalLateralOffset = normalOffset
        if let spatialIndex, options.enableObstacleAvoidance, chordLength > 40.0 {
            let deflection = computeObstacleDeflection(
                sourceId: sourceNode.id,
                targetId: targetNode.id,
                srcCenter: srcCenter,
                dstCenter: dstCenter,
                canonicalNormal: canonicalNormal,
                spatialIndex: spatialIndex
            )
            // 若原本无平行偏移，或者同向助推绕开阻挡卡片，叠加避障弯度
            totalLateralOffset += deflection
        }

        // 2. 先确定卡片边界上的精确出射/入射方向，并计算实际卡片圆角矩形端口 p0 / p3
        let rawBowRatio = min(0.65, max(-0.65, totalLateralOffset / max(90.0, chordLength)))
        let initialOutDir: GraphVector2D
        let initialInDir: GraphVector2D

        if let waypoints = suggestedWaypoints, !waypoints.isEmpty {
            let firstWP = waypoints[0]
            let lastWP = waypoints[waypoints.count - 1]
            let outVec = srcCenter.vector(to: firstWP)
            let inVec = dstCenter.vector(to: lastWP)
            initialOutDir = outVec.magnitudeSquared > 4.0 ? outVec : chordDir
            initialInDir = inVec.magnitudeSquared > 4.0 ? inVec : (-chordDir)
        } else if layoutMode == .hierarchicalCausal && abs(chord.dy) > abs(chord.dx) * 0.55 && abs(totalLateralOffset) < 12.0 {
            let signY = chord.dy >= 0.0 ? 1.0 : -1.0
            let lateralTilt = chord.dx / max(120.0, abs(chord.dy)) * 0.22
            initialOutDir = GraphVector2D(dx: lateralTilt, dy: signY)
            initialInDir = GraphVector2D(dx: -lateralTilt, dy: -signY)
        } else {
            initialOutDir = (chordDir + canonicalNormal * rawBowRatio).normalized(fallback: chordDir)
            initialInDir = ((-chordDir) + canonicalNormal * rawBowRatio).normalized(fallback: -chordDir)
        }

        let p0 = intersectRayWithRoundedRect(
            rect: sourceNode.boundingRect,
            direction: initialOutDir,
            outwardMargin: 1.5
        )
        let p3 = intersectRayWithRoundedRect(
            rect: targetNode.boundingRect,
            direction: initialInDir,
            outwardMargin: 2.0
        )

        // 3. 基于真实端口向量 p0 -> p3 及其外法向放置控制柄，严禁控制点折返到卡片内部
        let rawPortChord = p0.vector(to: p3)
        let rawPortDist = rawPortChord.magnitude
        let forwardPortDir: GraphVector2D
        if rawPortDist > 2.0 && rawPortChord.dot(chordDir) > 0.0 {
            forwardPortDir = rawPortChord.normalized()
        } else {
            // 极端紧密/重叠卡兜底：沿中心连线前向推进，保证箭头永不倒指
            forwardPortDir = chordDir
        }
        let portDist = max(8.0, rawPortDist)
        let lowerBound = min(18.0, portDist * 0.25)
        let upperBound = max(24.0, portDist * 0.45)
        let handleSpan = min(upperBound, max(lowerBound, portDist * options.defaultHandleFactor))

        let srcOutNormal = roundedRectOutwardNormal(rect: sourceNode.boundingRect, at: p0)
        let dstOutNormal = roundedRectOutwardNormal(rect: targetNode.boundingRect, at: p3)

        let c1: GraphPoint2D
        let c2: GraphPoint2D

        if let waypoints = suggestedWaypoints, !waypoints.isEmpty {
            let firstWP = waypoints[0]
            let lastWP = waypoints[waypoints.count - 1]
            let midWaypoint = waypoints[waypoints.count / 2]
            let exitDir = blendOutwardDirection(portDir: p0.vector(to: firstWP).normalized(fallback: forwardPortDir), cardNormal: srcOutNormal, weightNormal: 0.25)
            let entryForwardDir = blendOutwardDirection(portDir: lastWP.vector(to: p3).normalized(fallback: forwardPortDir), cardNormal: -dstOutNormal, weightNormal: 0.25)
            let midPull = midWaypoint.vector(to: p0.interpolated(to: p3, factor: 0.5)) * 0.20
            let lateralShift = canonicalNormal * (totalLateralOffset * min(1.0, portDist / 120.0))
            c1 = p0.translated(by: exitDir * handleSpan + lateralShift - midPull)
            c2 = p3.translated(by: (-entryForwardDir) * handleSpan + lateralShift - midPull)
        } else if layoutMode == .hierarchicalCausal && abs(chord.dy) > abs(chord.dx) * 0.55 && abs(totalLateralOffset) < 12.0 {
            let signY = chord.dy >= 0.0 ? 1.0 : -1.0
            let vSpan = min(upperBound, max(lowerBound, abs(p3.y - p0.y) * 0.45))
            let lateralShift = canonicalNormal * (totalLateralOffset * min(1.0, portDist / 120.0))
            c1 = GraphPoint2D(x: p0.x + lateralShift.dx, y: p0.y + signY * vSpan + lateralShift.dy)
            c2 = GraphPoint2D(x: p3.x + lateralShift.dx, y: p3.y - signY * vSpan + lateralShift.dy)
        } else {
            let exitDir = blendOutwardDirection(portDir: forwardPortDir, cardNormal: srcOutNormal, weightNormal: 0.32)
            let entryForwardDir = blendOutwardDirection(portDir: forwardPortDir, cardNormal: -dstOutNormal, weightNormal: 0.32)
            // 当两卡极近时按比例缩减弓起幅度，保证终端切线与 p3 - p0 保持前向同侧，避免箭头倒旋
            let bowFactor = min(1.0, portDist / 120.0)
            let curveBow = totalLateralOffset * 0.95 * bowFactor
            let bowVec = canonicalNormal * curveBow
            var candC1 = p0.translated(by: exitDir * handleSpan + bowVec)
            var candC2 = p3.translated(by: (-entryForwardDir) * handleSpan + bowVec)

            // 终极前向同向守卫：确保 (c1 - p0)·forwardPortDir > 0 且 (p3 - c2)·forwardPortDir > 0
            if (candC1 - p0).dot(forwardPortDir) <= 1.0 {
                candC1 = p0.translated(by: forwardPortDir * max(4.0, lowerBound) + bowVec * 0.35)
            }
            if (p3 - candC2).dot(forwardPortDir) <= 1.0 {
                candC2 = p3.translated(by: (-forwardPortDir) * max(4.0, lowerBound) + bowVec * 0.35)
            }
            c1 = candC1
            c2 = candC2
        }

        let finalBezier = CubicBezierSegment(p0: p0, c1: c1, c2: c2, p3: p3)
        let midResult = finalBezier.pointAtArcFraction(0.5)
        let incomingTangent = finalBezier.unitTangent(at: 1.0)
        let arrow = buildArrowheadPolygon(tip: p3, incomingDirection: incomingTangent)
        let approxLen = finalBezier.arcLength(upTo: 1.0)

        return RoutedGraphEdge(
            edgeId: edge.id,
            sourceNodeId: edge.sourceNodeId,
            targetNodeId: edge.targetNodeId,
            relationType: edge.relationType,
            annotation: edge.annotation,
            strength: edge.strength,
            isSelfLoop: false,
            parallelIndex: bundleIndex,
            parallelBundleCount: bundleCount,
            bezier: finalBezier,
            sourceAnchor: p0,
            targetAnchor: p3,
            labelMidpoint: midResult.point,
            labelTangentAngle: midResult.tangent.angleRadians,
            arrowheadPolygon: arrow,
            approximateLength: approxLen,
            dashPattern: edge.relationType.dashPattern
        )
    }

    private func routeSelfLoop(
        edge: GraphEdge,
        node: GraphNode,
        loopIndex: Int
    ) -> RoutedGraphEdge {
        let rect = node.boundingRect
        let tierExpand = Double(loopIndex) * 24.0
        // 在右上象限形成优雅的回环耳形曲线
        let p0 = intersectRayWithRoundedRect(
            rect: rect,
            direction: GraphVector2D(dx: 0.72, dy: -0.68),
            outwardMargin: 1.5
        )
        let p3 = intersectRayWithRoundedRect(
            rect: rect,
            direction: GraphVector2D(dx: 0.96, dy: 0.28),
            outwardMargin: 2.0
        )

        let loopExtent = 68.0 + tierExpand
        let c1 = GraphPoint2D(x: p0.x + loopExtent * 0.65, y: p0.y - loopExtent * 0.95)
        let c2 = GraphPoint2D(x: p3.x + loopExtent * 1.10, y: p3.y + loopExtent * 0.22)

        let bezier = CubicBezierSegment(p0: p0, c1: c1, c2: c2, p3: p3)
        let mid = bezier.pointAtArcFraction(0.5)
        let tangentEnd = bezier.unitTangent(at: 1.0)
        let arrow = buildArrowheadPolygon(tip: p3, incomingDirection: tangentEnd)

        return RoutedGraphEdge(
            edgeId: edge.id,
            sourceNodeId: edge.sourceNodeId,
            targetNodeId: edge.targetNodeId,
            relationType: edge.relationType,
            annotation: edge.annotation,
            strength: edge.strength,
            isSelfLoop: true,
            parallelIndex: loopIndex,
            parallelBundleCount: 1,
            bezier: bezier,
            sourceAnchor: p0,
            targetAnchor: p3,
            labelMidpoint: mid.point,
            labelTangentAngle: mid.tangent.angleRadians,
            arrowheadPolygon: arrow,
            approximateLength: bezier.arcLength(upTo: 1.0),
            dashPattern: edge.relationType.dashPattern
        )
    }

    /// 探测弦段走廊内是否有中间概念卡片阻塞，并计算出朝空白侧绕行的偏置量。
    private func computeObstacleDeflection(
        sourceId: UUID,
        targetId: UUID,
        srcCenter: GraphPoint2D,
        dstCenter: GraphPoint2D,
        canonicalNormal: GraphVector2D,
        spatialIndex: QuadTreeSpatialIndex
    ) -> Double {
        let mid = srcCenter.interpolated(to: dstCenter, factor: 0.5)
        let halfLen = srcCenter.distance(to: dstCenter) * 0.5
        let nearby = spatialIndex.queryNodes(withinRadius: halfLen + 40.0, of: mid)

        let chordVec = srcCenter.vector(to: dstCenter)
        let chordLen = max(1.0, chordVec.magnitude)
        let chordDir = chordVec.normalized()

        var signedPressure = 0.0
        for entry in nearby {
            guard entry.nodeId != sourceId, entry.nodeId != targetId else { continue }
            let toObstacle = srcCenter.vector(to: entry.center)
            let projAlong = toObstacle.dot(chordDir)
            // 仅考察真正位于起止端点之间的中间卡片
            guard projAlong > 40.0 && projAlong < chordLen - 40.0 else { continue }

            let signedPerpDist = toObstacle.dot(canonicalNormal)
            let clearanceNeeded = max(entry.bounds.width, entry.bounds.height) * 0.52 + 18.0
            if abs(signedPerpDist) < clearanceNeeded {
                let penetration = clearanceNeeded - abs(signedPerpDist)
                // 障碍卡片在法向正侧（>0），曲线朝负侧（-1）避让；反之向正侧避让
                let evadeSign = signedPerpDist >= 0.0 ? -1.0 : 1.0
                signedPressure += evadeSign * penetration * options.obstacleDeflectionStrength
            }
        }
        return min(180.0, max(-180.0, signedPressure))
    }

    /// 计算圆角矩形边界端口处的外法线方向向量，用于自然导出或收敛贝塞尔控制柄。
    private func roundedRectOutwardNormal(rect: GraphRect2D, at borderPoint: GraphPoint2D) -> GraphVector2D {
        let localX = borderPoint.x - rect.midX
        let localY = borderPoint.y - rect.midY
        let halfW = max(1.0, rect.width * 0.5)
        let halfH = max(1.0, rect.height * 0.5)
        let r = min(min(halfW, halfH), options.cardCornerRadius)
        let innerW = halfW - r
        let innerH = halfH - r

        if r > 0.5 && abs(localX) > innerW && abs(localY) > innerH {
            let cx = localX >= 0 ? innerW : -innerW
            let cy = localY >= 0 ? innerH : -innerH
            return GraphVector2D(dx: localX - cx, dy: localY - cy).normalized()
        }

        let normX = abs(localX) / halfW
        let normY = abs(localY) / halfH
        if normX >= normY {
            return GraphVector2D(dx: localX >= 0 ? 1.0 : -1.0, dy: 0.0)
        } else {
            return GraphVector2D(dx: 0.0, dy: localY >= 0 ? 1.0 : -1.0)
        }
    }

    /// 融合端口主弦方向与卡片外法向，保证曲线顺滑离开或进入卡片边框而不折返。
    private func blendOutwardDirection(
        portDir: GraphVector2D,
        cardNormal: GraphVector2D,
        weightNormal: Double
    ) -> GraphVector2D {
        let safeWeight = cardNormal.dot(portDir) > -0.25 ? weightNormal : 0.0
        let blended = portDir * (1.0 - safeWeight) + cardNormal * safeWeight
        return blended.normalized(fallback: portDir)
    }

    /// 生成严格指向终点的锐利箭头三角形顶点 `[tip, leftWing, rightWing]`。
    private func buildArrowheadPolygon(
        tip: GraphPoint2D,
        incomingDirection rawDir: GraphVector2D
    ) -> [GraphPoint2D] {
        let dir = rawDir.normalized()
        let perp = dir.perpendicularLeft
        let backBase = tip - dir * options.arrowheadLength
        let leftWing = backBase + perp * options.arrowheadHalfWidth
        let rightWing = backBase - perp * options.arrowheadHalfWidth
        return [tip, leftWing, rightWing]
    }

    // MARK: - C1 样条长跨边分段转换、尾端装饰锚点与标签碰撞滑移避让

    /// 将长跨边途经的多个虚拟层拐点转化为 C1 连续的多段三次贝塞尔样条链（Catmull-Rom 转 Cubic Bézier）。
    ///
    /// 【业务意图】：当分层因果图中某条长边跨越 3 层以上时，多段平滑样条可严格贴合虚拟中间走廊绕行，不压过中间概念卡片。
    /// 【边界条件】：点列不足 2 个时返回空数组；点列恰好 2 个时生成平滑直线段贝塞尔。
    /// 【副作用说明】：纯函数无副作用。
    public func buildSmoothMultiSegmentPath(
        from sourceAnchor: GraphPoint2D,
        through waypoints: [GraphPoint2D],
        to targetAnchor: GraphPoint2D,
        tension: Double = 0.5
    ) -> [CubicBezierSegment] {
        let points = [sourceAnchor] + waypoints + [targetAnchor]
        guard points.count >= 2 else { return [] }
        if points.count == 2 {
            let p0 = points[0]
            let p3 = points[1]
            return [
                CubicBezierSegment(
                    p0: p0,
                    c1: p0.interpolated(to: p3, factor: 1.0 / 3.0),
                    c2: p0.interpolated(to: p3, factor: 2.0 / 3.0),
                    p3: p3
                )
            ]
        }

        let safeTension = min(1.0, max(0.0, tension))
        let scale = safeTension / 3.0
        var segments: [CubicBezierSegment] = []
        segments.reserveCapacity(points.count - 1)

        for i in 0..<(points.count - 1) {
            let pPrev = i > 0 ? points[i - 1] : points[0] - (points[1] - points[0])
            let p0 = points[i]
            let p3 = points[i + 1]
            let pNext = (i + 2 < points.count) ? points[i + 2] : points[i + 1] + (points[i + 1] - points[i])

            let tangent0 = (p3 - pPrev) * scale
            let tangent1 = (pNext - p0) * scale

            let c1 = p0.translated(by: tangent0)
            let c2 = p3.translated(by: -tangent1)
            segments.append(CubicBezierSegment(p0: p0, c1: c1, c2: c2, p3: p3))
        }
        return segments
    }

    /// 计算与关系语义匹配的连线起始端装饰几何（实心圆点 / 构成菱形 / 对比短竖杠）。
    ///
    /// 【业务意图】：在无需凑近看文字的情况下，仅凭起止两端装饰形状就能瞬间分辨「前提基盤」「構成要素」「対比」。
    /// 【边界条件】：自动与 `sourceAnchor` 切线方向对齐。
    /// 【副作用说明】：纯函数无副作用。
    public func computeTailDecorator(for routed: RoutedGraphEdge) -> EdgeTailDecoratorGeometry {
        let dir = routed.bezier.unitTangent(at: 0.0)
        let perp = dir.perpendicularLeft
        let anchor = routed.sourceAnchor

        switch routed.relationType {
        case .causal:
            return EdgeTailDecoratorGeometry(
                kind: .originDot,
                center: anchor.translated(by: dir * 3.5),
                polygonVertices: []
            )
        case .prerequisite:
            return EdgeTailDecoratorGeometry(
                kind: .hollowCircle,
                center: anchor.translated(by: dir * 4.5),
                polygonVertices: []
            )
        case .component:
            // 空心/实心菱形顶点数 4
            let base = anchor.translated(by: dir * 1.5)
            let tip = base.translated(by: dir * 11.0)
            let mid = base.translated(by: dir * 5.5)
            let left = mid.translated(by: perp * 4.5)
            let right = mid.translated(by: -perp * 4.5)
            return EdgeTailDecoratorGeometry(
                kind: .diamond,
                center: mid,
                polygonVertices: [base, left, tip, right]
            )
        case .contrast, .counterexample:
            let barCenter = anchor.translated(by: dir * 5.0)
            let top = barCenter.translated(by: perp * 5.5)
            let bottom = barCenter.translated(by: -perp * 5.5)
            return EdgeTailDecoratorGeometry(
                kind: .perpendicularTick,
                center: barCenter,
                polygonVertices: [top, bottom]
            )
        case .analogy:
            return EdgeTailDecoratorGeometry(
                kind: .originDot,
                center: anchor.translated(by: dir * 3.5),
                polygonVertices: []
            )
        }
    }

    /// 对路由集合中关系标签胶囊可能发生重迭的边，在 `t ∈ [0.32, 0.68]` 范围内微步沿曲线滑移寻找最干净标签锚点。
    ///
    /// 【业务意图】：保证稠密知识图谱里「因果・導出」「比喩結合」小胶囊标签互不压盖、不遮挡卡片文字。
    /// 【边界条件】：滑移仅微调 `labelMidpoint` 与 `labelTangentAngle`，保持曲线起终点和弯曲路径不变。
    /// 【副作用说明】：纯函数无副作用。
    public func resolveLabelPillCollisions(
        in edges: [RoutedGraphEdge],
        nodes: [GraphNode],
        pillSize: GraphSize2D = GraphSize2D(width: 78.0, height: 24.0)
    ) -> [RoutedGraphEdge] {
        guard edges.count >= 2 else { return edges }
        let nodeRects = nodes.map(\.boundingRect)
        let candidateFractions = [0.50, 0.42, 0.58, 0.35, 0.65]

        var adjusted = edges
        var placedPillRects: [GraphRect2D] = []
        placedPillRects.reserveCapacity(edges.count)

        for i in adjusted.indices {
            let current = adjusted[i]
            guard !current.isSelfLoop else {
                placedPillRects.append(GraphRect2D(center: current.labelMidpoint, width: pillSize.width, height: pillSize.height))
                continue
            }

            var chosenMid = current.labelMidpoint
            var chosenAngle = current.labelTangentAngle
            var bestPenalty = Double.greatestFiniteMagnitude

            for frac in candidateFractions {
                let sample = current.bezier.pointAtArcFraction(frac)
                let box = GraphRect2D(center: sample.point, width: pillSize.width, height: pillSize.height)

                var penalty = abs(frac - 0.50) * 18.0
                for placed in placedPillRects where box.strictlyOverlaps(placed) {
                    penalty += 220.0
                }
                for nRect in nodeRects where box.strictlyOverlaps(nRect) {
                    penalty += 120.0
                }

                if penalty < bestPenalty {
                    bestPenalty = penalty
                    chosenMid = sample.point
                    chosenAngle = sample.tangent.angleRadians
                    if penalty < 1.0 { break }
                }
            }

            placedPillRects.append(GraphRect2D(center: chosenMid, width: pillSize.width, height: pillSize.height))
            if chosenMid != current.labelMidpoint {
                adjusted[i] = RoutedGraphEdge(
                    edgeId: current.edgeId,
                    sourceNodeId: current.sourceNodeId,
                    targetNodeId: current.targetNodeId,
                    relationType: current.relationType,
                    annotation: current.annotation,
                    strength: current.strength,
                    isSelfLoop: current.isSelfLoop,
                    parallelIndex: current.parallelIndex,
                    parallelBundleCount: current.parallelBundleCount,
                    bezier: current.bezier,
                    sourceAnchor: current.sourceAnchor,
                    targetAnchor: current.targetAnchor,
                    labelMidpoint: chosenMid,
                    labelTangentAngle: chosenAngle,
                    arrowheadPolygon: current.arrowheadPolygon,
                    approximateLength: current.approximateLength,
                    dashPattern: current.dashPattern
                )
            }
        }

        return adjusted
    }
}

/// 【职责说明】：连线起点语义装饰形状（原点、空心前提圆、构成菱形或对立短杠）。
/// 【设计模式】：几何描述符值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct EdgeTailDecoratorGeometry: Hashable, Sendable {
    /// 【职责说明】：连线起点语义装饰图形的几何分类枚举。
    /// 【设计模式】：枚举值对象。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public enum DecoratorKind: String, Codable, Hashable, Sendable {
        case originDot
        case hollowCircle
        case diamond
        case perpendicularTick
    }

    public let kind: DecoratorKind
    public let center: GraphPoint2D
    public let polygonVertices: [GraphPoint2D]
}
