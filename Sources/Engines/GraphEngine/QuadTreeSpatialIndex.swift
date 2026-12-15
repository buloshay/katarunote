import Foundation

/// 【职责说明】：四叉树空间索引的配置参数（单节点分裂阈值、最大树深、边界扩充边距与触控容差）。
/// 【设计模式】：参数值对象 (Configuration Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct QuadTreeConfig: Codable, Hashable, Sendable {
    public let maxItemsPerLeaf: Int
    public let maxDepth: Int
    public let boundaryPadding: Double
    public let defaultTouchPadding: Double

    public static let standard = QuadTreeConfig()

    public init(
        maxItemsPerLeaf: Int = 6,
        maxDepth: Int = 12,
        boundaryPadding: Double = 240.0,
        defaultTouchPadding: Double = 8.0
    ) {
        self.maxItemsPerLeaf = max(2, maxItemsPerLeaf)
        self.maxDepth = max(4, min(20, maxDepth))
        self.boundaryPadding = max(32.0, boundaryPadding)
        self.defaultTouchPadding = max(0.0, defaultTouchPadding)
    }
}

/// 【职责说明】：存储在四叉树中的概念卡片空间条目，封装包围盒、中心点、层级与质量权重。
/// 【设计模式】：空间索引代理项 (Spatial Proxy Entry)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SpatialCardEntry: Identifiable, Hashable, Sendable {
    public var id: UUID { nodeId }
    public let nodeId: UUID
    public let title: String
    public let bounds: GraphRect2D
    public let center: GraphPoint2D
    public let zOrder: Int
    public let masteryLevel: MasteryLevel
    public let isPinnedPosition: Bool
    /// 用于 Barnes-Hut 引斥力聚合的质量权重（默认与卡片面积及度数相关）。
    public let massWeight: Double

    public init(node: GraphNode, zOrder: Int = 0, massWeight: Double = 1.0) {
        let safe = node.sanitized()
        let rect = safe.boundingRect
        self.nodeId = safe.id
        self.title = safe.title
        self.bounds = rect
        self.center = rect.center
        self.zOrder = zOrder
        self.masteryLevel = safe.masteryLevel
        self.isPinnedPosition = safe.isPinnedPosition
        self.massWeight = max(0.1, massWeight.isFinite ? massWeight : 1.0)
    }

    public init(
        nodeId: UUID,
        title: String = "",
        bounds: GraphRect2D,
        zOrder: Int = 0,
        masteryLevel: MasteryLevel = .l1JargonEcho,
        isPinnedPosition: Bool = false,
        massWeight: Double = 1.0
    ) {
        self.nodeId = nodeId
        self.title = title
        self.bounds = bounds
        self.center = bounds.center
        self.zOrder = zOrder
        self.masteryLevel = masteryLevel
        self.isPinnedPosition = isPinnedPosition
        self.massWeight = max(0.1, massWeight.isFinite ? massWeight : 1.0)
    }
}

/// 【职责说明】：矩形框选查询的匹配语义。
/// 【设计模式】：枚举策略模式 (Selection Predicate)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum SpatialSelectionMode: String, Codable, Hashable, Sendable {
    /// 卡片矩形与框选框发生任意交叠即选中。
    case intersects
    /// 卡片矩形必须完全被框选框包裹才选中。
    case fullyContained
}

/// 【职责说明】：卡片重叠冲突对（由宽阶段四叉树碰撞扫掠检出）。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SpatialCollisionPair: Hashable, Sendable {
    public let firstNodeId: UUID
    public let secondNodeId: UUID
    public let overlapRect: GraphRect2D
    public let overlapArea: Double
    public let minimumTranslationVector: GraphVector2D
}

/// 【职责说明】：智能磁吸对齐参考线描述符（供 Canvas 绘制虚线对齐标尺）。
/// 【设计模式】：视图几何描述符 (Overlay Guide Model)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MagneticSnapGuide: Identifiable, Hashable, Sendable {
    /// 【职责说明】：智能磁吸对齐参考线的几何方向轴枚举。
    /// 【设计模式】：枚举方向键。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public enum Axis: String, Codable, Hashable, Sendable {
        case horizontal
        case vertical
    }

    /// 【职责说明】：智能磁吸对齐所触发的边缘/中线对齐类型枚举。
    /// 【设计模式】：枚举分类策略。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public enum AlignmentKind: String, Codable, Hashable, Sendable {
        case centerAxis
        case leadingOrTopEdge
        case trailingOrBottomEdge
        case equalGapGrid
        case linkCandidateProximity
    }

    public let id: String
    public let axis: Axis
    public let kind: AlignmentKind
    public let lineStart: GraphPoint2D
    public let lineEnd: GraphPoint2D
    public let referenceNodeId: UUID
    public let japaneseLabel: String
}

/// 【职责说明】：拖拽节点时的磁吸对齐计算输出（吸附后坐标 + 对齐参考线 + 最近可连线候选节点）。
/// 【设计模式】：结果值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MagneticSnapResult: Hashable, Sendable {
    public let snappedCenter: GraphPoint2D
    public let didSnapX: Bool
    public let didSnapY: Bool
    public let activeGuides: [MagneticSnapGuide]
    public let nearestLinkCandidateId: UUID?
    public let distanceToLinkCandidate: Double?
}

/// 【职责说明】：最近邻检索结果条目，附带到目标查询点及矩形边界的精确距离。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct NearestNodeMatch: Hashable, Sendable {
    public let entry: SpatialCardEntry
    /// 到卡片中心点的距离。
    public let centerDistance: Double
    /// 到卡片矩形外缘的最短距离（在卡片内为 `0.0`）。
    public let edgeDistance: Double
}

/// 【职责说明】：四叉树内部结构统计指标（用于性能诊断与单测校验空间分割质量）。
/// 【设计模式】：遥测快照值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct QuadTreeStatistics: Hashable, Sendable {
    public let itemCount: Int
    public let treeNodeCount: Int
    public let leafNodeCount: Int
    public let maxReachedDepth: Int
    public let straddlingItemCount: Int
    public let worldBounds: GraphRect2D
}

/// 【职责说明】：支持矩形面积卡片、Barnes-Hut 质量聚合与 O(log N) 查询的二维四叉树空间索引引擎。
/// 【设计模式】：空间划分数据结构 + 不可变并发安全查询树 (Spatial Index + Immutable Snapshot)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 并发安全契约。
public struct QuadTreeSpatialIndex: Sendable {
    /// 四叉树内部节点（采用递归间接值类型或不可变引用；使用 `indirect enum` 或内部 `final class` 严格只读隔离）。
    /// 此处采用不可变 `Node` 结构体配合数组存储子下标（扁平化 Arena 索引），兼具极致缓存局部性与 100% 值语义 `Sendable`。
    private struct QuadArenaNode: Sendable {
        let bounds: GraphRect2D
        let depth: Int
        /// 无法完全落入单一象限、跨越分割线的卡片列表（Loose/Straddling 策略保证零漏检）。
        var straddlingIndices: [Int]
        /// 叶子节点在未分裂前持有的条目下标。
        var leafIndices: [Int]
        /// 四个子象限在 `arena` 中的下标：`[topLeft, topRight, bottomLeft, bottomRight]`，`-1` 表示尚未分裂。
        var childNodeIndices: [Int]
        var isLeaf: Bool

        // Barnes-Hut 聚合属性：以该节点包围子树所有卡片的质量中心与总权重
        var totalMass: Double
        var centerOfMass: GraphPoint2D
        var subtreeItemCount: Int
    }

    public let config: QuadTreeConfig
    public let worldBounds: GraphRect2D
    private let entries: [SpatialCardEntry]
    private let entryIndexById: [UUID: Int]
    private let arena: [QuadArenaNode]

    public var count: Int { entries.count }
    public var isEmpty: Bool { entries.isEmpty }

    /// 根据节点列表构建扁平 Arena 存储的 2D 四叉树空间索引。
    ///
    /// 【业务意图】：把图谱画布上的全部矩形概念卡片组织成空间树，支撑毫秒级点击命中、框选、磁吸对齐及力导向质心加速。
    /// 【边界条件】：空节点集构造空索引；共点堆叠节点到达 `maxDepth` 时停止继续分裂，防止无限递归。
    /// 【副作用说明】：纯构造，无外部副作用。
    public init(nodes: [GraphNode], config: QuadTreeConfig = .standard) {
        let entries = nodes.enumerated().map { idx, node in
            SpatialCardEntry(node: node, zOrder: idx)
        }
        self.init(entries: entries, config: config)
    }

    /// 根据预构建空间条目集合构建四叉树索引。
    ///
    /// 【业务意图】：允许调用方传入自定义 `zOrder` 与 Barnes-Hut `massWeight`。
    /// 【边界条件】：自动过滤重复 `UUID`，并包裹所有卡片外接框加扩展边距，确保边界不越界。
    /// 【副作用说明】：纯构造，无外部副作用。
    public init(entries rawEntries: [SpatialCardEntry], config: QuadTreeConfig = .standard) {
        self.config = config

        var seenIds = Set<UUID>()
        var uniqueEntries: [SpatialCardEntry] = []
        uniqueEntries.reserveCapacity(rawEntries.count)
        for entry in rawEntries {
            if seenIds.insert(entry.nodeId).inserted {
                uniqueEntries.append(entry)
            }
        }
        self.entries = uniqueEntries

        var idMap: [UUID: Int] = [:]
        idMap.reserveCapacity(uniqueEntries.count)
        for (idx, entry) in uniqueEntries.enumerated() {
            idMap[entry.nodeId] = idx
        }
        self.entryIndexById = idMap

        guard !uniqueEntries.isEmpty else {
            self.worldBounds = GraphRect2D(x: -500, y: -500, width: 1000, height: 1000)
            self.arena = []
            return
        }

        let tightBounds = GraphRect2D.boundingRect(of: uniqueEntries.map(\.bounds)) ?? GraphRect2D(x: 0, y: 0, width: 400, height: 400)
        // 使世界框略带方形并外扩容差，避免细长条图谱导致高纵横比四叉树退化
        let maxSide = max(tightBounds.width, tightBounds.height, 400.0) + config.boundaryPadding * 2.0
        let rootCenter = tightBounds.center
        let rootBounds = GraphRect2D(center: rootCenter, width: maxSide, height: maxSide)
        self.worldBounds = rootBounds

        var arenaNodes: [QuadArenaNode] = [
            QuadArenaNode(
                bounds: rootBounds,
                depth: 0,
                straddlingIndices: [],
                leafIndices: [],
                childNodeIndices: [],
                isLeaf: true,
                totalMass: 0.0,
                centerOfMass: .zero,
                subtreeItemCount: 0
            )
        ]

        func insert(entryIndex: Int, into nodeIndex: Int) {
            let entry = uniqueEntries[entryIndex]
            let currentNode = arenaNodes[nodeIndex]

            // 增量更新当前四叉树节点子树质心（Barnes-Hut 必需）
            let prevMass = currentNode.totalMass
            let newMass = prevMass + entry.massWeight
            if newMass > 1e-9 {
                let weightedX = currentNode.centerOfMass.x * prevMass + entry.center.x * entry.massWeight
                let weightedY = currentNode.centerOfMass.y * prevMass + entry.center.y * entry.massWeight
                arenaNodes[nodeIndex].centerOfMass = GraphPoint2D(x: weightedX / newMass, y: weightedY / newMass)
                arenaNodes[nodeIndex].totalMass = newMass
            }
            arenaNodes[nodeIndex].subtreeItemCount += 1

            if arenaNodes[nodeIndex].isLeaf {
                arenaNodes[nodeIndex].leafIndices.append(entryIndex)
                if arenaNodes[nodeIndex].leafIndices.count > config.maxItemsPerLeaf &&
                    arenaNodes[nodeIndex].depth < config.maxDepth &&
                    arenaNodes[nodeIndex].bounds.width > 16.0 {
                    subdivide(nodeIndex: nodeIndex)
                }
            } else {
                if let childQuadrant = matchingQuadrant(for: entry.bounds, parentBounds: arenaNodes[nodeIndex].bounds) {
                    let childIdx = arenaNodes[nodeIndex].childNodeIndices[childQuadrant]
                    insert(entryIndex: entryIndex, into: childIdx)
                } else {
                    // 跨越象限分割线的矩形留在父节点的 straddlingIndices，确保检索永不漏失
                    arenaNodes[nodeIndex].straddlingIndices.append(entryIndex)
                }
            }
        }

        func subdivide(nodeIndex: Int) {
            let parent = arenaNodes[nodeIndex]
            let b = parent.bounds
            let halfW = b.width * 0.5
            let halfH = b.height * 0.5
            let midX = b.midX
            let midY = b.midY
            let nextDepth = parent.depth + 1

            let quadRects = [
                GraphRect2D(x: b.minX, y: b.minY, width: halfW, height: halfH), // 0: 左上
                GraphRect2D(x: midX, y: b.minY, width: halfW, height: halfH),   // 1: 右上
                GraphRect2D(x: b.minX, y: midY, width: halfW, height: halfH),   // 2: 左下
                GraphRect2D(x: midX, y: midY, width: halfW, height: halfH)    // 3: 右下
            ]

            var childIndices: [Int] = []
            childIndices.reserveCapacity(4)
            for rect in quadRects {
                let childIdx = arenaNodes.count
                arenaNodes.append(
                    QuadArenaNode(
                        bounds: rect,
                        depth: nextDepth,
                        straddlingIndices: [],
                        leafIndices: [],
                        childNodeIndices: [],
                        isLeaf: true,
                        totalMass: 0.0,
                        centerOfMass: .zero,
                        subtreeItemCount: 0
                    )
                )
                childIndices.append(childIdx)
            }

            let existingItems = parent.leafIndices
            arenaNodes[nodeIndex].leafIndices = []
            arenaNodes[nodeIndex].childNodeIndices = childIndices
            arenaNodes[nodeIndex].isLeaf = false

            for itemIdx in existingItems {
                let entry = uniqueEntries[itemIdx]
                if let quad = matchingQuadrant(for: entry.bounds, parentBounds: b) {
                    let childIdx = childIndices[quad]
                    // 子节点重插需要同步更新子节点的质心与计数字段（父节点自身质心已包含此元素）
                    insertIntoChildOnly(entryIndex: itemIdx, nodeIndex: childIdx)
                } else {
                    arenaNodes[nodeIndex].straddlingIndices.append(itemIdx)
                }
            }
        }

        func insertIntoChildOnly(entryIndex: Int, nodeIndex: Int) {
            let entry = uniqueEntries[entryIndex]
            let prevMass = arenaNodes[nodeIndex].totalMass
            let newMass = prevMass + entry.massWeight
            if newMass > 1e-9 {
                let weightedX = arenaNodes[nodeIndex].centerOfMass.x * prevMass + entry.center.x * entry.massWeight
                let weightedY = arenaNodes[nodeIndex].centerOfMass.y * prevMass + entry.center.y * entry.massWeight
                arenaNodes[nodeIndex].centerOfMass = GraphPoint2D(x: weightedX / newMass, y: weightedY / newMass)
                arenaNodes[nodeIndex].totalMass = newMass
            }
            arenaNodes[nodeIndex].subtreeItemCount += 1

            if arenaNodes[nodeIndex].isLeaf {
                arenaNodes[nodeIndex].leafIndices.append(entryIndex)
                if arenaNodes[nodeIndex].leafIndices.count > config.maxItemsPerLeaf &&
                    arenaNodes[nodeIndex].depth < config.maxDepth &&
                    arenaNodes[nodeIndex].bounds.width > 16.0 {
                    subdivide(nodeIndex: nodeIndex)
                }
            } else {
                if let quad = matchingQuadrant(for: entry.bounds, parentBounds: arenaNodes[nodeIndex].bounds) {
                    insertIntoChildOnly(entryIndex: entryIndex, nodeIndex: arenaNodes[nodeIndex].childNodeIndices[quad])
                } else {
                    arenaNodes[nodeIndex].straddlingIndices.append(entryIndex)
                }
            }
        }

        func matchingQuadrant(for rect: GraphRect2D, parentBounds: GraphRect2D) -> Int? {
            let midX = parentBounds.midX
            let midY = parentBounds.midY

            let fitsLeft = rect.maxX <= midX
            let fitsRight = rect.minX >= midX
            let fitsTop = rect.maxY <= midY
            let fitsBottom = rect.minY >= midY

            if fitsTop && fitsLeft { return 0 }
            if fitsTop && fitsRight { return 1 }
            if fitsBottom && fitsLeft { return 2 }
            if fitsBottom && fitsRight { return 3 }
            return nil
        }

        for i in 0..<uniqueEntries.count {
            insert(entryIndex: i, into: 0)
        }

        self.arena = arenaNodes
    }

    // MARK: - 1. O(log N) 点击命中检测

    /// 在给定世界坐标执行点击命中测试，返回最上层（最高 `zOrder`）的卡片条目。
    ///
    /// 【业务意图】：支持用户在成百上千张卡片的大画布上指尖精准点选概念卡片。
    /// 【边界条件】：默认自动外扩 `touchPadding` 增强触控容差；空索引返回 `nil`。
    /// 【副作用说明】：纯查询无副作用。
    public func hitTest(at point: GraphPoint2D, touchPadding: Double? = nil) -> SpatialCardEntry? {
        let hits = hitTestAll(at: point, touchPadding: touchPadding)
        return hits.first
    }

    /// 返回点击位置下方的全部重叠卡片列表（按 `zOrder` 从高到低、中心距由近及远排列）。
    ///
    /// 【业务意图】：当用户重叠放置了两张卡片时，可提供“下層カードを選択”切换能力。
    /// 【边界条件】：若点位落在世界大包络外，借助触控外扩盒仍能正确探测边缘节点。
    /// 【副作用说明】：纯查询无副作用。
    public func hitTestAll(at point: GraphPoint2D, touchPadding: Double? = nil) -> [SpatialCardEntry] {
        guard !arena.isEmpty else { return [] }
        let pad = max(0.0, touchPadding ?? config.defaultTouchPadding)
        let probeRect = GraphRect2D(center: point, width: pad * 2.0, height: pad * 2.0)

        var candidateIndices: [Int] = []
        var stack = [0]

        while let nodeIdx = stack.popLast() {
            let qNode = arena[nodeIdx]
            // 若探索矩形与当前象限不相交（注意跨象限大卡片可能略超出自身象限边界，因此判断外扩或原始交集：
            // 因为所有条目保证严格被父 node.bounds 包含，所以仅需测试 qNode.bounds.intersects(probeRect) 即可安全剪枝！）
            guard qNode.bounds.intersects(probeRect) else { continue }

            for itemIdx in qNode.straddlingIndices {
                if entries[itemIdx].bounds.expandedBy(dx: pad, dy: pad).contains(point) {
                    candidateIndices.append(itemIdx)
                }
            }

            if qNode.isLeaf {
                for itemIdx in qNode.leafIndices {
                    if entries[itemIdx].bounds.expandedBy(dx: pad, dy: pad).contains(point) {
                        candidateIndices.append(itemIdx)
                    }
                }
            } else {
                for childIdx in qNode.childNodeIndices {
                    stack.append(childIdx)
                }
            }
        }

        return candidateIndices
            .map { entries[$0] }
            .sorted { lhs, rhs in
                if lhs.zOrder != rhs.zOrder { return lhs.zOrder > rhs.zOrder }
                return lhs.center.distanceSquared(to: point) < rhs.center.distanceSquared(to: point)
            }
    }

    // MARK: - 2. 框选与圆形套索区域检索

    /// 在给定矩形选择框内检索所有符合相交或完全包含条件的卡片条目。
    ///
    /// 【业务意图】：支持 iPad 与 iPhone 上的拖拽框选批量移动、归组或触发局部拓扑诊断。
    /// 【边界条件】：矩形面积为零时退化为点查；结果按原始 `zOrder` 稳定排序。
    /// 【副作用说明】：纯查询无副作用。
    public func queryNodes(
        in rect: GraphRect2D,
        selectionMode: SpatialSelectionMode = .intersects
    ) -> [SpatialCardEntry] {
        guard !arena.isEmpty else { return [] }
        var resultIndices: [Int] = []
        var stack = [0]

        while let nodeIdx = stack.popLast() {
            let qNode = arena[nodeIdx]
            guard qNode.bounds.intersects(rect) else { continue }

            let bucket = qNode.isLeaf ? (qNode.straddlingIndices + qNode.leafIndices) : qNode.straddlingIndices
            for itemIdx in bucket {
                let b = entries[itemIdx].bounds
                switch selectionMode {
                case .intersects:
                    if b.intersects(rect) {
                        resultIndices.append(itemIdx)
                    }
                case .fullyContained:
                    if rect.contains(b) {
                        resultIndices.append(itemIdx)
                    }
                }
            }

            if !qNode.isLeaf {
                for childIdx in qNode.childNodeIndices {
                    stack.append(childIdx)
                }
            }
        }

        return resultIndices.map { entries[$0] }.sorted { $0.zOrder < $1.zOrder }
    }

    /// 检索卡片矩形落在指定圆形区域内的所有节点（用于边避障探测与局部雷达搜索）。
    ///
    /// 【业务意图】：快速找出线段周围半径内可能阻挡连线的障碍卡片。
    /// 【边界条件】：`radius <= 0` 返回空数组。
    /// 【副作用说明】：纯查询无副作用。
    public func queryNodes(withinRadius radius: Double, of center: GraphPoint2D) -> [SpatialCardEntry] {
        guard !arena.isEmpty, radius > 0 else { return [] }
        let r2 = radius * radius
        let bounding = GraphRect2D(center: center, width: radius * 2.0, height: radius * 2.0)

        var matches: [SpatialCardEntry] = []
        var stack = [0]

        while let nodeIdx = stack.popLast() {
            let qNode = arena[nodeIdx]
            guard qNode.bounds.intersects(bounding),
                  qNode.bounds.distanceSquared(to: center) <= r2 else { continue }

            let bucket = qNode.isLeaf ? (qNode.straddlingIndices + qNode.leafIndices) : qNode.straddlingIndices
            for itemIdx in bucket {
                let entry = entries[itemIdx]
                if entry.bounds.distanceSquared(to: center) <= r2 {
                    matches.append(entry)
                }
            }

            if !qNode.isLeaf {
                for childIdx in qNode.childNodeIndices {
                    stack.append(childIdx)
                }
            }
        }
        return matches.sorted { $0.center.distanceSquared(to: center) < $1.center.distanceSquared(to: center) }
    }

    // MARK: - 3. 分支限界最近邻与 K 近邻吸附搜索

    /// 使用四叉树 Best-First 分支限界剪枝算法查找距离查询点最近的卡片。
    ///
    /// 【业务意图】：在 O(log N) 期望时间内定位最接近光标或连线终点的目标概念卡。
    /// 【边界条件】：可通过 `excluding` 跳过当前正在拖拽的自身卡片；可通过 `maxDistance` 限定吸附半径。
    /// 【副作用说明】：纯查询无副作用。
    public func nearestNode(
        to point: GraphPoint2D,
        excluding excludedIds: Set<UUID> = [],
        maxDistance: Double = .infinity,
        measureByEdge: Bool = true
    ) -> NearestNodeMatch? {
        kNearestNodes(
            to: point,
            k: 1,
            excluding: excludedIds,
            maxDistance: maxDistance,
            measureByEdge: measureByEdge
        ).first
    }

    /// 查找距离给定点最近的 K 张概念卡片（分支限界剪枝）。
    ///
    /// 【业务意图】：同时提供多个候选磁吸参照物或近期连线建议。
    /// 【边界条件】：`k <= 0`、图谱为空、或 `maxDistance < 0` / `NaN` 时直接返回空数组。
    /// 【副作用说明】：纯查询无副作用。
    public func kNearestNodes(
        to point: GraphPoint2D,
        k: Int,
        excluding excludedIds: Set<UUID> = [],
        maxDistance: Double = .infinity,
        measureByEdge: Bool = true
    ) -> [NearestNodeMatch] {
        guard !arena.isEmpty, k > 0, !maxDistance.isNaN, maxDistance >= 0.0 else { return [] }

        let initialLimitSq = maxDistance.isFinite
            ? (maxDistance * maxDistance)
            : Double.greatestFiniteMagnitude

        var bestMatches: [(entry: SpatialCardEntry, metricSq: Double, centerDist: Double, edgeDist: Double)] = []
        bestMatches.reserveCapacity(k + 1)

        func currentWorstMetricSq() -> Double {
            if bestMatches.count < k { return initialLimitSq }
            return bestMatches.last?.metricSq ?? initialLimitSq
        }

        /// 【职责说明】：四叉树分支限界 K 近邻检索的优先扩展边界节点。
        /// 【设计模式】：优先搜索队列元素。
        /// 【设计原则】：遵循单一职责原则(SRP)。
        struct QueueNode {
            let arenaIndex: Int
            let lowerBoundSq: Double
        }

        var frontier: [QueueNode] = [
            QueueNode(arenaIndex: 0, lowerBoundSq: arena[0].bounds.distanceSquared(to: point))
        ]

        while !frontier.isEmpty {
            // 取出下界最小的子节点
            frontier.sort { $0.lowerBoundSq > $1.lowerBoundSq }
            let next = frontier.removeLast()

            if next.lowerBoundSq > currentWorstMetricSq() {
                break
            }

            let qNode = arena[next.arenaIndex]
            let bucket = qNode.isLeaf ? (qNode.straddlingIndices + qNode.leafIndices) : qNode.straddlingIndices

            for itemIdx in bucket {
                let entry = entries[itemIdx]
                guard !excludedIds.contains(entry.nodeId) else { continue }

                let edgeSq = entry.bounds.distanceSquared(to: point)
                let centerSq = entry.center.distanceSquared(to: point)
                let metricSq = measureByEdge ? edgeSq : centerSq

                if metricSq <= currentWorstMetricSq() {
                    let match = (
                        entry: entry,
                        metricSq: metricSq,
                        centerDist: sqrt(centerSq),
                        edgeDist: sqrt(edgeSq)
                    )
                    bestMatches.append(match)
                    bestMatches.sort { $0.metricSq < $1.metricSq }
                    if bestMatches.count > k {
                        bestMatches.removeLast()
                    }
                }
            }

            if !qNode.isLeaf {
                let threshold = currentWorstMetricSq()
                for childIdx in qNode.childNodeIndices {
                    let lb = arena[childIdx].bounds.distanceSquared(to: point)
                    if lb <= threshold {
                        frontier.append(QueueNode(arenaIndex: childIdx, lowerBoundSq: lb))
                    }
                }
            }
        }

        return bestMatches.map {
            NearestNodeMatch(
                entry: $0.entry,
                centerDistance: $0.centerDist,
                edgeDistance: $0.edgeDist
            )
        }
    }

    // MARK: - 4. 智能磁吸对齐与拖拽引导线计算

    /// 在用户拖拽卡片时基于四叉树周围邻居计算精准磁吸坐标、对齐辅助线与连线吸附目标。
    ///
    /// 【业务意图】：复刻专业白板工具（如 Figma / MarginNote）的丝滑磁吸手感，自动对齐中心线或边缘。
    /// 【边界条件】：若周边无邻卡落在 `snapThreshold` 容差内，直接返回原始中心点且无参考线。
    /// 【副作用说明】：纯函数无副作用。
    public func computeMagneticSnap(
        forDraggingNodeId nodeId: UUID,
        proposedCenter: GraphPoint2D,
        cardSize: GraphSize2D,
        alignmentSnapThreshold: Double = 10.0,
        linkProximityThreshold: Double = 88.0,
        searchRadius: Double = 520.0
    ) -> MagneticSnapResult {
        let excluded: Set<UUID> = [nodeId]
        let nearby = queryNodes(withinRadius: searchRadius, of: proposedCenter)
            .filter { !excluded.contains($0.nodeId) }

        let draggedRect = GraphRect2D(center: proposedCenter, width: cardSize.width, height: cardSize.height)

        var bestXDelta = alignmentSnapThreshold + 1.0
        var snappedX = proposedCenter.x
        var bestXCandidate: (guideKind: MagneticSnapGuide.AlignmentKind, neighbor: SpatialCardEntry, anchorX: Double, label: String)?

        var bestYDelta = alignmentSnapThreshold + 1.0
        var snappedY = proposedCenter.y
        var bestYCandidate: (guideKind: MagneticSnapGuide.AlignmentKind, neighbor: SpatialCardEntry, anchorY: Double, label: String)?

        for neighbor in nearby {
            let nb = neighbor.bounds
            // X 轴候选（垂直参考线）：中线对中线、左边对左边、右边对右边
            let xChecks: [(Double, Double, MagneticSnapGuide.AlignmentKind, String)] = [
                (nb.midX, draggedRect.midX, .centerAxis, "中央揃え"),
                (nb.minX, draggedRect.minX, .leadingOrTopEdge, "左端揃え"),
                (nb.maxX, draggedRect.maxX, .trailingOrBottomEdge, "右端揃え")
            ]
            for (targetX, currentX, kind, label) in xChecks {
                let delta = targetX - currentX
                if abs(delta) <= alignmentSnapThreshold && abs(delta) < abs(bestXDelta) {
                    bestXDelta = delta
                    snappedX = proposedCenter.x + delta
                    bestXCandidate = (kind, neighbor, targetX, label)
                }
            }

            // Y 轴候选（水平参考线）：中线对中线、顶边对顶边、底边对底边
            let yChecks: [(Double, Double, MagneticSnapGuide.AlignmentKind, String)] = [
                (nb.midY, draggedRect.midY, .centerAxis, "水平中央揃え"),
                (nb.minY, draggedRect.minY, .leadingOrTopEdge, "上端揃え"),
                (nb.maxY, draggedRect.maxY, .trailingOrBottomEdge, "下端揃え")
            ]
            for (targetY, currentY, kind, label) in yChecks {
                let delta = targetY - currentY
                if abs(delta) <= alignmentSnapThreshold && abs(delta) < abs(bestYDelta) {
                    bestYDelta = delta
                    snappedY = proposedCenter.y + delta
                    bestYCandidate = (kind, neighbor, targetY, label)
                }
            }
        }

        let didSnapX = bestXCandidate != nil
        let didSnapY = bestYCandidate != nil
        let finalCenter = GraphPoint2D(x: snappedX, y: snappedY)
        let finalRect = GraphRect2D(center: finalCenter, width: cardSize.width, height: cardSize.height)

        var guides: [MagneticSnapGuide] = []
        if let xCand = bestXCandidate {
            let nb = xCand.neighbor.bounds
            let minY = min(finalRect.minY, nb.minY) - 18.0
            let maxY = max(finalRect.maxY, nb.maxY) + 18.0
            guides.append(
                MagneticSnapGuide(
                    id: "snap-v-\(xCand.neighbor.nodeId.uuidString)",
                    axis: .vertical,
                    kind: xCand.guideKind,
                    lineStart: GraphPoint2D(x: xCand.anchorX, y: minY),
                    lineEnd: GraphPoint2D(x: xCand.anchorX, y: maxY),
                    referenceNodeId: xCand.neighbor.nodeId,
                    japaneseLabel: xCand.label
                )
            )
        }
        if let yCand = bestYCandidate {
            let nb = yCand.neighbor.bounds
            let minX = min(finalRect.minX, nb.minX) - 18.0
            let maxX = max(finalRect.maxX, nb.maxX) + 18.0
            guides.append(
                MagneticSnapGuide(
                    id: "snap-h-\(yCand.neighbor.nodeId.uuidString)",
                    axis: .horizontal,
                    kind: yCand.guideKind,
                    lineStart: GraphPoint2D(x: minX, y: yCand.anchorY),
                    lineEnd: GraphPoint2D(x: maxX, y: yCand.anchorY),
                    referenceNodeId: yCand.neighbor.nodeId,
                    japaneseLabel: yCand.label
                )
            )
        }

        let nearestForLink = nearestNode(
            to: finalCenter,
            excluding: excluded,
            maxDistance: linkProximityThreshold,
            measureByEdge: true
        )

        return MagneticSnapResult(
            snappedCenter: finalCenter,
            didSnapX: didSnapX,
            didSnapY: didSnapY,
            activeGuides: guides,
            nearestLinkCandidateId: nearestForLink?.entry.nodeId,
            distanceToLinkCandidate: nearestForLink?.edgeDistance
        )
    }

    // MARK: - 5. 宽阶段矩形重叠检测与 Barnes-Hut 近似查询

    /// 借助四叉树执行宽阶段矩形重叠检测，找出所有发生碰撞的卡片对及最小分离平移向量（MTV）。
    ///
    /// 【业务意图】：用于布局后验无重叠校验以及用户放手后的自动微弹消重。
    /// 【边界条件】：每对碰撞节点仅报告一次（按 `UUID` 字典序规范去重）。
    /// 【副作用说明】：纯函数无副作用。
    public func detectOverlappingPairs(padding: Double = 0.0) -> [SpatialCollisionPair] {
        guard !arena.isEmpty else { return [] }
        let safePad = max(0.0, padding)
        var seenPairs = Set<String>()
        var collisions: [SpatialCollisionPair] = []

        for i in 0..<entries.count {
            let entryA = entries[i]
            let expandedA = entryA.bounds.expandedBy(dx: safePad, dy: safePad)
            let candidates = queryNodes(in: expandedA, selectionMode: .intersects)
            for entryB in candidates {
                guard entryA.nodeId != entryB.nodeId else { continue }
                let id1 = entryA.nodeId.uuidString
                let id2 = entryB.nodeId.uuidString
                let pairKey = id1 < id2 ? "\(id1)|\(id2)" : "\(id2)|\(id1)"
                guard seenPairs.insert(pairKey).inserted else { continue }

                let expandedB = entryB.bounds.expandedBy(dx: safePad, dy: safePad)
                let overlapX = min(expandedA.maxX, expandedB.maxX) - max(expandedA.minX, expandedB.minX)
                let overlapY = min(expandedA.maxY, expandedB.maxY) - max(expandedA.minY, expandedB.minY)
                guard overlapX > 1e-3, overlapY > 1e-3 else { continue }

                let overlapRect = GraphRect2D(
                    x: max(expandedA.minX, expandedB.minX),
                    y: max(expandedA.minY, expandedB.minY),
                    width: overlapX,
                    height: overlapY
                )

                // 选择最小穿透轴构造分离向量（由 A 推向 B）
                let mtv: GraphVector2D
                if overlapX < overlapY {
                    let sign = entryB.center.x >= entryA.center.x ? 1.0 : -1.0
                    mtv = GraphVector2D(dx: sign * overlapX, dy: 0.0)
                } else {
                    let sign = entryB.center.y >= entryA.center.y ? 1.0 : -1.0
                    mtv = GraphVector2D(dx: 0.0, dy: sign * overlapY)
                }

                collisions.append(
                    SpatialCollisionPair(
                        firstNodeId: entryA.nodeId,
                        secondNodeId: entryB.nodeId,
                        overlapRect: overlapRect,
                        overlapArea: overlapX * overlapY,
                        minimumTranslationVector: mtv
                    )
                )
            }
        }
        return collisions
    }

    /// 使用 Barnes-Hut 多极近似（阈值 `theta`）计算图谱内其余节点对给定位置节点的斥力矢量合力。
    ///
    /// 【业务意图】：当图谱规模扩大到 80+ 张卡片时，将力导向算法的斥力复杂度由 O(N²) 降至 O(N log N)。
    /// 【边界条件】：当区域边长 / 距离 < `theta` 且目标卡片不在当前内部节点子树（或叶子仅单元素）时，直接使用质心整体近似。
    /// 【副作用说明】：纯函数无副作用。
    public func computeBarnesHutRepulsion(
        for entryId: UUID,
        at position: GraphPoint2D,
        optimalDistanceK: Double,
        theta: Double = 0.72
    ) -> GraphVector2D {
        guard !arena.isEmpty, optimalDistanceK > 0.0 else { return .zero }

        var forceX = 0.0
        var forceY = 0.0
        let kSq = optimalDistanceK * optimalDistanceK
        var stack = [0]

        while let nodeIdx = stack.popLast() {
            let qNode = arena[nodeIdx]
            guard qNode.subtreeItemCount > 0 else { continue }

            let dx = position.x - qNode.centerOfMass.x
            let dy = position.y - qNode.centerOfMass.y
            let distSq = dx * dx + dy * dy
            let dist = sqrt(max(1.0, distSq))

            let width = qNode.bounds.width
            // 若内部仅 1 个节点且正好是自己，直接跳过
            if qNode.isLeaf && qNode.leafIndices.count == 1 &&
                qNode.straddlingIndices.isEmpty &&
                entries[qNode.leafIndices[0]].nodeId == entryId {
                continue
            }

            let containsSelf = qNode.bounds.contains(position)
            if !containsSelf && !qNode.isLeaf && (width / dist) < theta {
                // Barnes-Hut 远场质心近似
                let rep = (kSq / dist) * qNode.totalMass
                forceX += (dx / dist) * rep
                forceY += (dy / dist) * rep
            } else if qNode.isLeaf {
                let bucket = qNode.straddlingIndices + qNode.leafIndices
                for itemIdx in bucket {
                    let other = entries[itemIdx]
                    guard other.nodeId != entryId else { continue }
                    let rx = position.x - other.center.x
                    let ry = position.y - other.center.y
                    let rDist = max(1.0, hypot(rx, ry))
                    let rep = (kSq / rDist) * other.massWeight
                    forceX += (rx / rDist) * rep
                    forceY += (ry / rDist) * rep
                }
            } else {
                // 跨边界条目逐一精确累加
                for itemIdx in qNode.straddlingIndices {
                    let other = entries[itemIdx]
                    guard other.nodeId != entryId else { continue }
                    let rx = position.x - other.center.x
                    let ry = position.y - other.center.y
                    let rDist = max(1.0, hypot(rx, ry))
                    let rep = (kSq / rDist) * other.massWeight
                    forceX += (rx / rDist) * rep
                    forceY += (ry / rDist) * rep
                }
                for childIdx in qNode.childNodeIndices {
                    stack.append(childIdx)
                }
            }
        }

        return GraphVector2D(dx: forceX, dy: forceY)
    }

    // MARK: - 6. 索引诊断统计

    /// 采集四叉树的内部树深、分裂节点数、跨界卡片数量与整体包络信息。
    public func statistics() -> QuadTreeStatistics {
        guard !arena.isEmpty else {
            return QuadTreeStatistics(
                itemCount: 0,
                treeNodeCount: 0,
                leafNodeCount: 0,
                maxReachedDepth: 0,
                straddlingItemCount: 0,
                worldBounds: worldBounds
            )
        }

        var leafCount = 0
        var maxDepth = 0
        var straddlingCount = 0
        for qNode in arena {
            if qNode.isLeaf { leafCount += 1 }
            maxDepth = max(maxDepth, qNode.depth)
            straddlingCount += qNode.straddlingIndices.count
        }

        return QuadTreeStatistics(
            itemCount: entries.count,
            treeNodeCount: arena.count,
            leafNodeCount: leafCount,
            maxReachedDepth: maxDepth,
            straddlingItemCount: straddlingCount,
            worldBounds: worldBounds
        )
    }

    /// 按节点 ID 检索已索引条目。
    public func entry(for nodeId: UUID) -> SpatialCardEntry? {
        guard let idx = entryIndexById[nodeId] else { return nil }
        return entries[idx]
    }
}
