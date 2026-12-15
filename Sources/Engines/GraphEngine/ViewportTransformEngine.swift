import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// 【职责说明】：纯粹与 UI 框架解耦的二维坐标点值对象，供图谱几何计算、布局、空间索引与视口投影共用。
/// 【设计模式】：值对象 (Value Object)。
/// 【设计原则】：遵循依赖倒置原则(DIP)与单一职责原则(SRP)，保证引擎层无需耦合 SwiftUI/UIKit。
public struct GraphPoint2D: Codable, Hashable, Sendable {
    public var x: Double
    public var y: Double

    /// 原点坐标 `(0, 0)`。
    public static let zero = GraphPoint2D(x: 0.0, y: 0.0)

    /// 初始化二维坐标点，自动拦截非有限浮点数。
    ///
    /// 【业务意图】：防止脏坐标或极端缩放运算向图谱链路传播 `NaN` / `Infinity`。
    /// 【边界条件】：若输入为非有限数（`NaN` / `inf`），回退至 `0.0`。
    /// 【副作用说明】：纯值构造，无副作用。
    public init(x: Double, y: Double) {
        self.x = x.isFinite ? x : 0.0
        self.y = y.isFinite ? y : 0.0
    }

    /// 计算与目标点之间的欧氏距离。
    ///
    /// 【业务意图】：供碰撞判定、最近邻查找与曲线长度估算使用。
    /// 【边界条件】：始终返回非负有限数。
    /// 【副作用说明】：纯函数无副作用。
    public func distance(to other: GraphPoint2D) -> Double {
        let dx = other.x - x
        let dy = other.y - y
        return hypot(dx, dy)
    }

    /// 计算与目标点之间的欧氏距离平方（避免开方开销）。
    ///
    /// 【业务意图】：在四叉树剪枝与力学迭代循环中提供高速距离比较。
    /// 【边界条件】：结果非负；若两点极近则返回 `0.0`。
    /// 【副作用说明】：纯函数无副作用。
    public func distanceSquared(to other: GraphPoint2D) -> Double {
        let dx = other.x - x
        let dy = other.y - y
        return dx * dx + dy * dy
    }

    /// 在当前点与目标点之间按插值因子进行线性插值。
    ///
    /// 【业务意图】：支持布局切换动画插值与贝塞尔 De Casteljau 递归求值。
    /// 【边界条件】：允许外插，常规动画场景由调用方约束 `t ∈ [0, 1]`。
    /// 【副作用说明】：纯函数无副作用。
    public func interpolated(to other: GraphPoint2D, factor t: Double) -> GraphPoint2D {
        GraphPoint2D(
            x: x + (other.x - x) * t,
            y: y + (other.y - y) * t
        )
    }

    /// 构造由起点指向终点的二维位移向量。
    public func vector(to other: GraphPoint2D) -> GraphVector2D {
        GraphVector2D(dx: other.x - x, dy: other.y - y)
    }

    /// 平移指定二维向量后得到的新坐标点。
    public func translated(by vector: GraphVector2D) -> GraphPoint2D {
        GraphPoint2D(x: x + vector.dx, y: y + vector.dy)
    }

    public static func + (lhs: GraphPoint2D, rhs: GraphVector2D) -> GraphPoint2D {
        GraphPoint2D(x: lhs.x + rhs.dx, y: lhs.y + rhs.dy)
    }

    public static func - (lhs: GraphPoint2D, rhs: GraphVector2D) -> GraphPoint2D {
        GraphPoint2D(x: lhs.x - rhs.dx, y: lhs.y - rhs.dy)
    }

    public static func - (lhs: GraphPoint2D, rhs: GraphPoint2D) -> GraphVector2D {
        GraphVector2D(dx: lhs.x - rhs.x, dy: lhs.y - rhs.y)
    }
}

/// 【职责说明】：二维数学向量值对象，提供模长、单位化、点积、叉积与正交法向量运算。
/// 【设计模式】：值对象 (Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct GraphVector2D: Codable, Hashable, Sendable {
    public var dx: Double
    public var dy: Double

    /// 零向量。
    public static let zero = GraphVector2D(dx: 0.0, dy: 0.0)

    public init(dx: Double, dy: Double) {
        self.dx = dx.isFinite ? dx : 0.0
        self.dy = dy.isFinite ? dy : 0.0
    }

    /// 从极坐标角度与模长构建向量。
    ///
    /// 【业务意图】：服务放射状布局的扇区矢量定位与自环控制柄角度生成。
    /// 【边界条件】：模长为负时仍按三角函数精确映射方向。
    /// 【副作用说明】：纯函数无副作用。
    public init(angleRadians: Double, magnitude: Double) {
        let safeAngle = angleRadians.isFinite ? angleRadians : 0.0
        let safeMag = magnitude.isFinite ? magnitude : 0.0
        self.dx = cos(safeAngle) * safeMag
        self.dy = sin(safeAngle) * safeMag
    }

    /// 向量模长平方。
    public var magnitudeSquared: Double {
        dx * dx + dy * dy
    }

    /// 向量欧氏模长。
    public var magnitude: Double {
        hypot(dx, dy)
    }

    /// 极角（弧度，范围 `[-π, π]`）。
    public var angleRadians: Double {
        atan2(dy, dx)
    }

    /// 单位方向向量；若原向量接近零长度则返回回退单位向量。
    ///
    /// 【业务意图】：防止力导向斥力或边法向偏移计算出现除以零异常。
    /// 【边界条件】：当 `magnitude < 1e-9` 时返回指定回退向量（默认水平向右 `(1, 0)`）。
    /// 【副作用说明】：纯函数无副作用。
    public func normalized(fallback: GraphVector2D = GraphVector2D(dx: 1.0, dy: 0.0)) -> GraphVector2D {
        let len = magnitude
        guard len > 1e-9 else { return fallback }
        return GraphVector2D(dx: dx / len, dy: dy / len)
    }

    /// 逆时针旋转 90 度的左手法向向量 `(-dy, dx)`。
    public var perpendicularLeft: GraphVector2D {
        GraphVector2D(dx: -dy, dy: dx)
    }

    /// 顺时针旋转 90 度的右手法向向量 `(dy, -dx)`。
    public var perpendicularRight: GraphVector2D {
        GraphVector2D(dx: dy, dy: -dx)
    }

    /// 向量点积。
    public func dot(_ other: GraphVector2D) -> Double {
        dx * other.dx + dy * other.dy
    }

    /// 二维伪叉积（标量 z 分量）。
    public func cross(_ other: GraphVector2D) -> Double {
        dx * other.dy - dy * other.dx
    }

    /// 按最大模长限幅，保持方向不变。
    ///
    /// 【业务意图】：在退火力学仿真中约束单步最大位移，防止高速震荡飞出画布。
    /// 【边界条件】：`maxLength <= 0` 时返回零向量。
    /// 【副作用说明】：纯函数无副作用。
    public func clamped(maxLength: Double) -> GraphVector2D {
        guard maxLength > 0 else { return .zero }
        let len = magnitude
        guard len > maxLength, len > 1e-12 else { return self }
        let scale = maxLength / len
        return GraphVector2D(dx: dx * scale, dy: dy * scale)
    }

    /// 按任意弧度旋转当前向量。
    public func rotated(byRadians angle: Double) -> GraphVector2D {
        let c = cos(angle)
        let s = sin(angle)
        return GraphVector2D(dx: dx * c - dy * s, dy: dx * s + dy * c)
    }

    public static func + (lhs: GraphVector2D, rhs: GraphVector2D) -> GraphVector2D {
        GraphVector2D(dx: lhs.dx + rhs.dx, dy: lhs.dy + rhs.dy)
    }

    public static func - (lhs: GraphVector2D, rhs: GraphVector2D) -> GraphVector2D {
        GraphVector2D(dx: lhs.dx - rhs.dx, dy: lhs.dy - rhs.dy)
    }

    public static func * (lhs: GraphVector2D, rhs: Double) -> GraphVector2D {
        GraphVector2D(dx: lhs.dx * rhs, dy: lhs.dy * rhs)
    }

    public static func * (lhs: Double, rhs: GraphVector2D) -> GraphVector2D {
        GraphVector2D(dx: rhs.dx * lhs, dy: rhs.dy * lhs)
    }

    public static prefix func - (vector: GraphVector2D) -> GraphVector2D {
        GraphVector2D(dx: -vector.dx, dy: -vector.dy)
    }
}

/// 【职责说明】：二维矩形尺寸值对象。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct GraphSize2D: Codable, Hashable, Sendable {
    public var width: Double
    public var height: Double

    public static let zero = GraphSize2D(width: 0.0, height: 0.0)

    public init(width: Double, height: Double) {
        self.width = (width.isFinite && width >= 0.0) ? width : 0.0
        self.height = (height.isFinite && height >= 0.0) ? height : 0.0
    }

    /// 矩形面积。
    public var area: Double { width * height }

    /// 对角线长度。
    public var diagonal: Double { hypot(width, height) }
}

/// 【职责说明】：二维轴对齐包围盒（AABB），提供交集、并集、包含、扩张与最近距离计算。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)与代码复用原则(DRY)。
public struct GraphRect2D: Codable, Hashable, Sendable {
    public var origin: GraphPoint2D
    public var size: GraphSize2D

    public static let zero = GraphRect2D(origin: .zero, size: .zero)

    public init(origin: GraphPoint2D, size: GraphSize2D) {
        self.origin = origin
        self.size = size
    }

    public init(x: Double, y: Double, width: Double, height: Double) {
        let safeW = width.isFinite ? max(0.0, width) : 0.0
        let safeH = height.isFinite ? max(0.0, height) : 0.0
        self.origin = GraphPoint2D(x: x, y: y)
        self.size = GraphSize2D(width: safeW, height: safeH)
    }

    /// 通过中心点与宽高构建矩形包围盒。
    ///
    /// 【业务意图】：与 `GraphNode` 以 `(positionX, positionY)` 作为矩形中心点的语义保持精确一致。
    /// 【边界条件】：宽高负值自动钳位到 `0.0`。
    /// 【副作用说明】：纯值构造，无副作用。
    public init(center: GraphPoint2D, width: Double, height: Double) {
        let safeW = width.isFinite ? max(0.0, width) : 0.0
        let safeH = height.isFinite ? max(0.0, height) : 0.0
        self.origin = GraphPoint2D(x: center.x - safeW * 0.5, y: center.y - safeH * 0.5)
        self.size = GraphSize2D(width: safeW, height: safeH)
    }

    public var minX: Double { origin.x }
    public var midX: Double { origin.x + size.width * 0.5 }
    public var maxX: Double { origin.x + size.width }
    public var minY: Double { origin.y }
    public var midY: Double { origin.y + size.height * 0.5 }
    public var maxY: Double { origin.y + size.height }
    public var width: Double { size.width }
    public var height: Double { size.height }

    /// 矩形中心点。
    public var center: GraphPoint2D {
        GraphPoint2D(x: midX, y: midY)
    }

    /// 是否为空面积矩形。
    public var isEmpty: Bool {
        size.width <= 0.0 || size.height <= 0.0
    }

    /// 判定给定点是否落在矩形内部（含边界）。
    public func contains(_ point: GraphPoint2D) -> Bool {
        point.x >= minX && point.x <= maxX && point.y >= minY && point.y <= maxY
    }

    /// 判定当前矩形是否完整包含另一矩形。
    public func contains(_ other: GraphRect2D) -> Bool {
        other.minX >= minX && other.maxX <= maxX && other.minY >= minY && other.maxY <= maxY
    }

    /// 判定当前矩形是否与另一矩形相交（开区间重叠或边界接触）。
    public func intersects(_ other: GraphRect2D) -> Bool {
        !(other.maxX < minX || other.minX > maxX || other.maxY < minY || other.minY > maxY)
    }

    /// 判定两个矩形是否发生严格内部面积重叠（允许贴边而不算碰撞）。
    public func strictlyOverlaps(_ other: GraphRect2D, tolerance: Double = 1e-6) -> Bool {
        let overlapX = min(maxX, other.maxX) - max(minX, other.minX)
        let overlapY = min(maxY, other.maxY) - max(minY, other.minY)
        return overlapX > tolerance && overlapY > tolerance
    }

    /// 返回四周均匀外扩后的矩形。
    public func expandedBy(dx: Double, dy: Double) -> GraphRect2D {
        let newW = max(0.0, size.width + dx * 2.0)
        let newH = max(0.0, size.height + dy * 2.0)
        return GraphRect2D(
            x: origin.x - dx,
            y: origin.y - dy,
            width: newW,
            height: newH
        )
    }

    /// 返回包含当前矩形与另一矩形的最小外接矩形。
    public func union(_ other: GraphRect2D) -> GraphRect2D {
        if isEmpty { return other }
        if other.isEmpty { return self }
        let x0 = min(minX, other.minX)
        let y0 = min(minY, other.minY)
        let x1 = max(maxX, other.maxX)
        let y1 = max(maxY, other.maxY)
        return GraphRect2D(x: x0, y: y0, width: x1 - x0, height: y1 - y0)
    }

    /// 计算矩形到外部任意点的最短欧氏距离平方（若点在矩形内则为 `0.0`）。
    ///
    /// 【业务意图】：四叉树最近邻搜索分支限界剪枝的核心下界估计函数。
    /// 【边界条件】：点落在矩形内部或边上时返回 `0.0`。
    /// 【副作用说明】：纯函数无副作用。
    public func distanceSquared(to point: GraphPoint2D) -> Double {
        let dx: Double
        if point.x < minX {
            dx = minX - point.x
        } else if point.x > maxX {
            dx = point.x - maxX
        } else {
            dx = 0.0
        }

        let dy: Double
        if point.y < minY {
            dy = minY - point.y
        } else if point.y > maxY {
            dy = point.y - maxY
        } else {
            dy = 0.0
        }
        return dx * dx + dy * dy
    }

    /// 计算从一堆矩形中求取联合外接包围盒；空集返回 `nil`。
    public static func boundingRect(of rects: [GraphRect2D]) -> GraphRect2D? {
        guard var combined = rects.first else { return nil }
        for rect in rects.dropFirst() {
            combined = combined.union(rect)
        }
        return combined
    }
}

public extension GraphNode {
    /// 获取节点以卡片中心为锚点的二维点坐标。
    var centerPoint: GraphPoint2D {
        GraphPoint2D(x: positionX, y: positionY)
    }

    /// 获取节点在世界坐标系下的卡片矩形包围盒。
    ///
    /// 【业务意图】：统一所有布局、碰撞检测、四叉树索引与贝塞尔连线对节点矩形空间的解读。
    /// 【边界条件】：宽高若出现非正异常值，自动钳位为安全最小卡片尺寸（`48 x 32`）。
    /// 【副作用说明】：纯函数无副作用。
    var boundingRect: GraphRect2D {
        let safeW = width.isFinite ? max(48.0, width) : 216.0
        let safeH = height.isFinite ? max(32.0, height) : 94.0
        return GraphRect2D(center: centerPoint, width: safeW, height: safeH)
    }

    /// 返回清洗并修正非有限坐标/异常尺寸后的安全副本。
    func sanitized(defaultPosition: GraphPoint2D = .zero) -> GraphNode {
        var copy = self
        copy.positionX = positionX.isFinite ? positionX : defaultPosition.x
        copy.positionY = positionY.isFinite ? positionY : defaultPosition.y
        copy.width = (width.isFinite && width >= 48.0) ? width : 216.0
        copy.height = (height.isFinite && height >= 32.0) ? height : 94.0
        return copy
    }

    /// 返回将节点中心移动到新位置后的新值副本。
    func moved(to center: GraphPoint2D) -> GraphNode {
        var copy = self
        copy.positionX = center.x.isFinite ? center.x : positionX
        copy.positionY = center.y.isFinite ? center.y : positionY
        return copy
    }
}

#if canImport(CoreGraphics)
public extension GraphPoint2D {
    /// 转换为 CoreGraphics `CGPoint`。
    var cgPoint: CGPoint { CGPoint(x: x, y: y) }
    /// 从 `CGPoint` 初始化。
    init(_ point: CGPoint) {
        self.init(x: Double(point.x), y: Double(point.y))
    }
}

public extension GraphSize2D {
    /// 转换为 CoreGraphics `CGSize`。
    var cgSize: CGSize { CGSize(width: width, height: height) }
    /// 从 `CGSize` 初始化。
    init(_ size: CGSize) {
        self.init(width: Double(size.width), height: Double(size.height))
    }
}

public extension GraphRect2D {
    /// 转换为 CoreGraphics `CGRect`。
    var cgRect: CGRect { CGRect(x: minX, y: minY, width: width, height: height) }
    /// 从 `CGRect` 初始化。
    init(_ rect: CGRect) {
        self.init(
            x: Double(rect.origin.x),
            y: Double(rect.origin.y),
            width: Double(rect.size.width),
            height: Double(rect.size.height)
        )
    }
}
#endif

/// 【职责说明】：2D 仿射变换矩阵（缩放＋平移，支持组合与求逆），为世界坐标与屏幕坐标互转提供精密代数支撑。
/// 【设计模式】：值对象 + 代数变换封装。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct AffineTransform2D: Codable, Hashable, Sendable {
    public let scaleX: Double
    public let scaleY: Double
    public let translateX: Double
    public let translateY: Double

    public static let identity = AffineTransform2D(scaleX: 1.0, scaleY: 1.0, translateX: 0.0, translateY: 0.0)

    public init(scaleX: Double, scaleY: Double, translateX: Double, translateY: Double) {
        self.scaleX = scaleX.isFinite ? scaleX : 1.0
        self.scaleY = scaleY.isFinite ? scaleY : 1.0
        self.translateX = translateX.isFinite ? translateX : 0.0
        self.translateY = translateY.isFinite ? translateY : 0.0
    }

    /// 构造等比缩放与平移仿射矩阵。
    public init(uniformScale: Double, translation: GraphPoint2D) {
        self.init(
            scaleX: uniformScale,
            scaleY: uniformScale,
            translateX: translation.x,
            translateY: translation.y
        )
    }

    /// 将点经当前仿射矩阵正向变换。
    public func apply(to point: GraphPoint2D) -> GraphPoint2D {
        GraphPoint2D(
            x: point.x * scaleX + translateX,
            y: point.y * scaleY + translateY
        )
    }

    /// 将矩形经当前仿射矩阵正向变换（假定正缩放）。
    public func apply(to rect: GraphRect2D) -> GraphRect2D {
        let p0 = apply(to: rect.origin)
        let sx = abs(scaleX)
        let sy = abs(scaleY)
        let nx = scaleX >= 0 ? p0.x : p0.x - rect.width * sx
        let ny = scaleY >= 0 ? p0.y : p0.y - rect.height * sy
        return GraphRect2D(
            x: nx,
            y: ny,
            width: rect.width * sx,
            height: rect.height * sy
        )
    }

    /// 计算逆变换矩阵；若矩阵奇异（缩放分量接近 0）则返回 `nil`。
    ///
    /// 【业务意图】：将屏幕触控点击与框选矩形精确逆映射回图谱世界空间。
    /// 【边界条件】：当 `abs(scaleX) < 1e-9` 或 `abs(scaleY) < 1e-9` 时返回 `nil`。
    /// 【副作用说明】：纯函数无副作用。
    public func inverted() -> AffineTransform2D? {
        guard abs(scaleX) > 1e-9, abs(scaleY) > 1e-9 else { return nil }
        let invSX = 1.0 / scaleX
        let invSY = 1.0 / scaleY
        return AffineTransform2D(
            scaleX: invSX,
            scaleY: invSY,
            translateX: -translateX * invSX,
            translateY: -translateY * invSY
        )
    }

    /// 复合两个仿射变换（先应用 `self`，再应用 `following`）。
    public func concatenating(_ following: AffineTransform2D) -> AffineTransform2D {
        AffineTransform2D(
            scaleX: scaleX * following.scaleX,
            scaleY: scaleY * following.scaleY,
            translateX: translateX * following.scaleX + following.translateX,
            translateY: translateY * following.scaleY + following.translateY
        )
    }
}

/// 【职责说明】：描述概念图谱根据当前缩放比例自动切换的语义细节层级（LOD）。
/// 【设计模式】：枚举状态分层策略。
/// 【设计原则】：遵循单一职责原则(SRP)，辅助 Canvas 在宏观俯瞰时隐藏细节以保持 120Hz 流畅度。
public enum SemanticLODLevel: String, Codable, Hashable, Sendable {
    /// 俯瞰星图模式（`scale < 0.38`）：仅显示色彩区块、盲点脉冲光环与主要因果线。
    case macroSilhouette
    /// 中景卡片模式（`0.38 <= scale < 0.72`）：显示标题与 L0-L3 印章，隐藏副标题与关系小胶囊。
    case compactCard
    /// 精读工坊模式（`scale >= 0.72`）：显示全量标题、摘要副标题、朱印印章与全部连线标签。
    case fullDetail

    /// 根据当前缩放倍数判定语义细节层级。
    public static func from(scale: Double) -> SemanticLODLevel {
        if scale < 0.38 {
            return .macroSilhouette
        } else if scale < 0.72 {
            return .compactCard
        } else {
            return .fullDetail
        }
    }

    /// 地道日语显示名称（供缩放状态胶囊提示）。
    public var japaneseLabel: String {
        switch self {
        case .macroSilhouette: return "全体鳥瞰"
        case .compactCard: return "構造俯瞰"
        case .fullDetail: return "全体マップ"
        }
    }
}

/// 【职责说明】：图谱画布视口状态快照（包含缩放倍率、世界平移偏移、边界约束及当前视口尺寸）。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ViewportState: Codable, Hashable, Sendable {
    public var scale: Double
    public var translation: GraphPoint2D
    public var viewportSize: GraphSize2D
    public var minScale: Double
    public var maxScale: Double

    public init(
        scale: Double = 1.0,
        translation: GraphPoint2D = .zero,
        viewportSize: GraphSize2D = GraphSize2D(width: 390, height: 640),
        minScale: Double = 0.2,
        maxScale: Double = 2.8
    ) {
        let safeMin = max(0.05, minScale.isFinite ? minScale : 0.2)
        let safeMax = max(safeMin, maxScale.isFinite ? maxScale : 2.8)
        let clampedScale = min(safeMax, max(safeMin, scale.isFinite ? scale : 1.0))
        self.minScale = safeMin
        self.maxScale = safeMax
        self.scale = clampedScale
        self.translation = translation
        self.viewportSize = GraphSize2D(
            width: max(60.0, viewportSize.width),
            height: max(60.0, viewportSize.height)
        )
    }

    /// 构造从世界坐标到屏幕坐标的正向仿射矩阵。
    public var worldToScreenTransform: AffineTransform2D {
        AffineTransform2D(uniformScale: scale, translation: translation)
    }

    /// 构造从屏幕坐标到世界坐标的逆向仿射矩阵。
    public var screenToWorldTransform: AffineTransform2D {
        worldToScreenTransform.inverted() ?? .identity
    }

    /// 当前屏幕可视区在世界坐标系下的投影矩形。
    public var visibleWorldRect: GraphRect2D {
        let screenRect = GraphRect2D(origin: .zero, size: viewportSize)
        return screenToWorldTransform.apply(to: screenRect)
    }

    /// 当前视口对应的语义细节层级。
    public var semanticLOD: SemanticLODLevel {
        SemanticLODLevel.from(scale: scale)
    }

    /// 屏幕正中心对应的世界坐标点。
    public var worldCenter: GraphPoint2D {
        let screenCenter = GraphPoint2D(x: viewportSize.width * 0.5, y: viewportSize.height * 0.5)
        return screenToWorldTransform.apply(to: screenCenter)
    }

    /// 格式化的日语缩放倍率标签（例：`100%`）。
    public var formattedZoomPercentage: String {
        "\(Int((scale * 100.0).rounded()))%"
    }
}

/// 【职责说明】：一键 Fit-All 与聚焦操作的内边距与遮挡安全区域配置。
/// 【设计模式】：参数对象 (Parameter Object)。
/// 【设计原则】：遵循单一职责原则(SRP)，适配 iPad 三栏工作台与悬浮 Bottom Dock 遮挡区域。
public struct ViewportInsets: Codable, Hashable, Sendable {
    public let top: Double
    public let leading: Double
    public let bottom: Double
    public let trailing: Double

    public static let standard = ViewportInsets(top: 36, leading: 36, bottom: 56, trailing: 36)

    public init(top: Double = 32, leading: Double = 32, bottom: Double = 32, trailing: Double = 32) {
        self.top = max(0, top)
        self.leading = max(0, leading)
        self.bottom = max(0, bottom)
        self.trailing = max(0, trailing)
    }
}

/// 【职责说明】：投影到小地图（Minimap）内部的单张概念卡片微缩几何描述符。
/// 【设计模式】：只读视图投影模型 (Read Model)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MinimapNodeProjection: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let rect: GraphRect2D
    public let masteryLevel: MasteryLevel
    public let hasBlindSpotWarning: Bool
    public let isSelected: Bool

    public init(
        id: UUID,
        rect: GraphRect2D,
        masteryLevel: MasteryLevel,
        hasBlindSpotWarning: Bool,
        isSelected: Bool
    ) {
        self.id = id
        self.rect = rect
        self.masteryLevel = masteryLevel
        self.hasBlindSpotWarning = hasBlindSpotWarning
        self.isSelected = isSelected
    }
}

/// 【职责说明】：右下角实时交互式小地图（Minimap）完整几何投影数据包。
/// 【设计模式】：视图投影聚合体 (Projection Aggregate)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MinimapGeometry: Hashable, Sendable {
    public let minimapSize: GraphSize2D
    public let worldBounds: GraphRect2D
    public let projectionScale: Double
    public let projectionOffset: GraphPoint2D
    public let nodeProjections: [MinimapNodeProjection]
    public let viewportIndicatorRect: GraphRect2D
    public let isViewportPartiallyOutsideBounds: Bool

    public init(
        minimapSize: GraphSize2D,
        worldBounds: GraphRect2D,
        projectionScale: Double,
        projectionOffset: GraphPoint2D,
        nodeProjections: [MinimapNodeProjection],
        viewportIndicatorRect: GraphRect2D,
        isViewportPartiallyOutsideBounds: Bool
    ) {
        self.minimapSize = minimapSize
        self.worldBounds = worldBounds
        self.projectionScale = projectionScale
        self.projectionOffset = projectionOffset
        self.nodeProjections = nodeProjections
        self.viewportIndicatorRect = viewportIndicatorRect
        self.isViewportPartiallyOutsideBounds = isViewportPartiallyOutsideBounds
    }

    /// 将世界坐标点映射到小地图内部局部坐标。
    public func projectWorldPoint(_ worldPoint: GraphPoint2D) -> GraphPoint2D {
        GraphPoint2D(
            x: (worldPoint.x - worldBounds.minX) * projectionScale + projectionOffset.x,
            y: (worldPoint.y - worldBounds.minY) * projectionScale + projectionOffset.y
        )
    }

    /// 将用户在小地图上的点击/拖拽坐标反算为世界坐标。
    ///
    /// 【业务意图】：支持 iPad 与 iPhone 拖拽小地图视口框快速跳转至图谱任意角落。
    /// 【边界条件】：若 `projectionScale <= 1e-9`，返回 `worldBounds.center`。
    /// 【副作用说明】：纯函数无副作用。
    public func unprojectMinimapPoint(_ minimapPoint: GraphPoint2D) -> GraphPoint2D {
        guard projectionScale > 1e-9 else { return worldBounds.center }
        let wx = (minimapPoint.x - projectionOffset.x) / projectionScale + worldBounds.minX
        let wy = (minimapPoint.y - projectionOffset.y) / projectionScale + worldBounds.minY
        return GraphPoint2D(
            x: min(worldBounds.maxX, max(worldBounds.minX, wx)),
            y: min(worldBounds.maxY, max(worldBounds.minY, wy))
        )
    }
}

/// 【职责说明】：图谱画布视口数学变换引擎，负责世界⇄屏幕坐标映射、锚点缩放、一键 Fit-All、节点居中与小地图投影。
/// 【设计模式】：无状态数学服务引擎 (Stateless Domain Math Service)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 纯函数契约。
public struct ViewportTransformEngine: Sendable {
    public init() {}

    /// 将世界坐标转换为当前视口下的屏幕坐标。
    ///
    /// 【业务意图】：渲染图谱卡片与边端点时将图谱空间映射至设备像素空间。
    /// 【边界条件】：对非有限输入安全钳位。
    /// 【副作用说明】：纯函数无副作用。
    public func worldToScreen(_ point: GraphPoint2D, viewport: ViewportState) -> GraphPoint2D {
        viewport.worldToScreenTransform.apply(to: point)
    }

    /// 将世界矩形转换为屏幕矩形。
    public func worldToScreen(_ rect: GraphRect2D, viewport: ViewportState) -> GraphRect2D {
        viewport.worldToScreenTransform.apply(to: rect)
    }

    /// 将屏幕触控点逆映射为图谱世界坐标。
    ///
    /// 【业务意图】：用户点击、长按、连线拖拽或圈选时精确还原真实画布坐标。
    /// 【边界条件】：安全应对极小缩放值。
    /// 【副作用说明】：纯函数无副作用。
    public func screenToWorld(_ point: GraphPoint2D, viewport: ViewportState) -> GraphPoint2D {
        viewport.screenToWorldTransform.apply(to: point)
    }

    /// 将屏幕选择框矩形逆映射为世界矩形（用于四叉树框选查询）。
    public func screenToWorld(_ rect: GraphRect2D, viewport: ViewportState) -> GraphRect2D {
        viewport.screenToWorldTransform.apply(to: rect)
    }

    /// 以指定屏幕点（如双指中心或鼠标光标）为不动锚点执行缩放。
    ///
    /// 【业务意图】：实现 Apple 地图 / MarginNote 级别的“指尖所指处缩放不漂移”体验。
    /// 【边界条件】：缩放倍率自动限制在 `[viewport.minScale, viewport.maxScale]` 内，非法增量忽略。
    /// 【副作用说明】：返回更新后的 `ViewportState` 值副本。
    public func zoom(
        viewport: ViewportState,
        byFactor factor: Double,
        aroundScreenPoint anchorScreen: GraphPoint2D
    ) -> ViewportState {
        guard factor.isFinite, factor > 0.0 else { return viewport }
        let targetScale = min(viewport.maxScale, max(viewport.minScale, viewport.scale * factor))
        return setScale(viewport: viewport, to: targetScale, aroundScreenPoint: anchorScreen)
    }

    /// 直接设置缩放倍率并保持指定屏幕锚点对应的世界坐标静止不动。
    ///
    /// 【业务意图】：支持工具栏滑块、双击放大与 `+ / -` 快捷缩放按钮精确聚焦。
    /// 【边界条件】：若缩放倍率无实质变化则原样返回。
    /// 【副作用说明】：返回更新后的 `ViewportState` 值副本。
    public func setScale(
        viewport: ViewportState,
        to targetScale: Double,
        aroundScreenPoint anchorScreen: GraphPoint2D
    ) -> ViewportState {
        guard targetScale.isFinite else { return viewport }
        let clampedScale = min(viewport.maxScale, max(viewport.minScale, targetScale))
        guard abs(clampedScale - viewport.scale) > 1e-7 else { return viewport }

        let anchorWorld = screenToWorld(anchorScreen, viewport: viewport)
        let newTranslation = GraphPoint2D(
            x: anchorScreen.x - anchorWorld.x * clampedScale,
            y: anchorScreen.y - anchorWorld.y * clampedScale
        )
        var updated = viewport
        updated.scale = clampedScale
        updated.translation = newTranslation
        return updated
    }

    /// 按屏幕手势平移增量更新视口，并可选约束在世界内容合理缓冲边界内。
    ///
    /// 【业务意图】：防止用户无意把画布拖离所有节点 10,000px 外找不到回家路。
    /// 【边界条件】：若提供 `worldContentBounds`，保证至少有一部分可视区与内容缓冲框交叠。
    /// 【副作用说明】：返回平移后的 `ViewportState` 值副本。
    public func pan(
        viewport: ViewportState,
        byScreenDelta delta: GraphVector2D,
        clampingToContentBounds contentBounds: GraphRect2D? = nil
    ) -> ViewportState {
        var updated = viewport
        updated.translation = GraphPoint2D(
            x: viewport.translation.x + delta.dx,
            y: viewport.translation.y + delta.dy
        )
        if let contentBounds {
            updated = clampViewport(updated, toWorldBounds: contentBounds)
        }
        return updated
    }

    /// 约束视口确保中心点不超过内容外接矩形外延缓冲带。
    ///
    /// 【业务意图】：兼顾自由漫游余量与边界回弹保护。
    /// 【边界条件】：缓冲余量随视口与缩放自动调整，空内容框时不做强约束。
    /// 【副作用说明】：纯函数无副作用。
    public func clampViewport(
        _ viewport: ViewportState,
        toWorldBounds worldBounds: GraphRect2D,
        edgeMarginFraction: Double = 0.35
    ) -> ViewportState {
        guard !worldBounds.isEmpty else { return viewport }
        let visibleW = viewport.viewportSize.width / viewport.scale
        let visibleH = viewport.viewportSize.height / viewport.scale
        let marginX = max(120.0, visibleW * edgeMarginFraction)
        let marginY = max(120.0, visibleH * edgeMarginFraction)

        let allowedMinX = worldBounds.minX - marginX
        let allowedMaxX = worldBounds.maxX + marginX
        let allowedMinY = worldBounds.minY - marginY
        let allowedMaxY = worldBounds.maxY + marginY

        let currentCenter = viewport.worldCenter
        let clampedCenter = GraphPoint2D(
            x: min(allowedMaxX, max(allowedMinX, currentCenter.x)),
            y: min(allowedMaxY, max(allowedMinY, currentCenter.y))
        )
        return centeringViewport(viewport, atWorldPoint: clampedCenter)
    }

    /// 计算将整张图谱完整居中收纳于安全视口框内的最佳 `ViewportState`（一键 Fit-All）。
    ///
    /// 【业务意图】：无论当前图谱处于 2 个还是 80 个节点，点击「全体を表示」即可完整落入画面。
    /// 【边界条件】：空图谱将缩放重置为 `1.0` 并以世界原点居中；单个极小节点不放大超过 `maxAutoScale`（默认 `1.15`）。
    /// 【副作用说明】：纯函数无副作用。
    public func fitAll(
        graph: ConceptGraph,
        viewportSize: GraphSize2D,
        insets: ViewportInsets = .standard,
        minScale: Double = 0.2,
        maxScale: Double = 2.8,
        maxAutoFitScale: Double = 1.15
    ) -> ViewportState {
        let safeSize = GraphSize2D(width: max(60.0, viewportSize.width), height: max(60.0, viewportSize.height))
        guard let worldBounds = computeWorldBounds(for: graph) else {
            return ViewportState(
                scale: 1.0,
                translation: GraphPoint2D(x: safeSize.width * 0.5, y: safeSize.height * 0.5),
                viewportSize: safeSize,
                minScale: minScale,
                maxScale: maxScale
            )
        }

        let usableWidth = max(40.0, safeSize.width - insets.leading - insets.trailing)
        let usableHeight = max(40.0, safeSize.height - insets.top - insets.bottom)

        let fitScaleX = usableWidth / max(1.0, worldBounds.width)
        let fitScaleY = usableHeight / max(1.0, worldBounds.height)
        let rawScale = min(fitScaleX, fitScaleY)
        let clampedScale = min(maxAutoFitScale, min(maxScale, max(minScale, rawScale)))

        let targetScreenCenter = GraphPoint2D(
            x: insets.leading + usableWidth * 0.5,
            y: insets.top + usableHeight * 0.5
        )
        let worldCenter = worldBounds.center
        let translation = GraphPoint2D(
            x: targetScreenCenter.x - worldCenter.x * clampedScale,
            y: targetScreenCenter.y - worldCenter.y * clampedScale
        )

        return ViewportState(
            scale: clampedScale,
            translation: translation,
            viewportSize: safeSize,
            minScale: minScale,
            maxScale: maxScale
        )
    }

    /// 计算聚焦特定概念节点（及其可选一跳邻域）的目标视口状态。
    ///
    /// 【业务意图】：在文献区点击高亮或三眼诊断点按某漏洞词条时，平滑居中聚焦对应图谱卡片。
    /// 【边界条件】：节点不存在时保持原视口不变。
    /// 【副作用说明】：纯函数无副作用。
    public func focusOnNode(
        nodeId: UUID,
        in graph: ConceptGraph,
        currentViewport: ViewportState,
        preferredScale: Double? = nil,
        insets: ViewportInsets = .standard
    ) -> ViewportState {
        guard let node = graph.nodes.first(where: { $0.id == nodeId })?.sanitized() else {
            return currentViewport
        }
        let targetScale = min(
            currentViewport.maxScale,
            max(currentViewport.minScale, preferredScale ?? max(currentViewport.scale, 1.0))
        )
        let usableWidth = max(40.0, currentViewport.viewportSize.width - insets.leading - insets.trailing)
        let usableHeight = max(40.0, currentViewport.viewportSize.height - insets.top - insets.bottom)
        let screenAnchor = GraphPoint2D(
            x: insets.leading + usableWidth * 0.5,
            y: insets.top + usableHeight * 0.5
        )
        let center = node.centerPoint
        var result = currentViewport
        result.scale = targetScale
        result.translation = GraphPoint2D(
            x: screenAnchor.x - center.x * targetScale,
            y: screenAnchor.y - center.y * targetScale
        )
        return result
    }

    /// 聚焦一组指定节点构成的局部子图（如一条因果环或盲点链）。
    ///
    /// 【业务意图】：拓扑分析检出循环论证或盲点传播链后，一键拉近展示整条问题子链。
    /// 【边界条件】：若匹配节点为空，则退化为全图 Fit-All。
    /// 【副作用说明】：纯函数无副作用。
    public func focusOnSubgraph(
        nodeIds: Set<UUID>,
        in graph: ConceptGraph,
        viewportSize: GraphSize2D,
        insets: ViewportInsets = .standard,
        minScale: Double = 0.25,
        maxScale: Double = 1.6
    ) -> ViewportState {
        let subNodes = graph.nodes.filter { nodeIds.contains($0.id) }
        guard !subNodes.isEmpty else {
            return fitAll(graph: graph, viewportSize: viewportSize, insets: insets)
        }
        let subGraph = ConceptGraph(
            id: graph.id,
            deckId: graph.deckId,
            title: graph.title,
            layoutMode: graph.layoutMode,
            nodes: subNodes,
            edges: []
        )
        return fitAll(
            graph: subGraph,
            viewportSize: viewportSize,
            insets: insets,
            minScale: minScale,
            maxScale: maxScale,
            maxAutoFitScale: 1.25
        )
    }

    /// 将当前世界视口中心重定位到指定的世界坐标点，保持缩放倍率不变。
    public func centeringViewport(_ viewport: ViewportState, atWorldPoint worldPoint: GraphPoint2D) -> ViewportState {
        var copy = viewport
        copy.translation = GraphPoint2D(
            x: viewport.viewportSize.width * 0.5 - worldPoint.x * viewport.scale,
            y: viewport.viewportSize.height * 0.5 - worldPoint.y * viewport.scale
        )
        return copy
    }

    /// 在两个视口状态之间计算平滑插值（用于动画逐帧驱动）。
    ///
    /// 【业务意图】：配合 `CADisplayLink` 或 `TimelineView` 实现 Fit-All 与节点跳转的流畅阻尼动效。
    /// 【边界条件】：`progress` 自动钳位至 `[0, 1]`；采用五次缓动曲线防止起止突兀。
    /// 【副作用说明】：纯函数无副作用。
    public func interpolate(from start: ViewportState, to end: ViewportState, progress: Double) -> ViewportState {
        let t = min(1.0, max(0.0, progress.isFinite ? progress : 1.0))
        // Smootherstep 五次平滑曲线：6t^5 - 15t^4 + 10t^3
        let eased = t * t * t * (t * (t * 6.0 - 15.0) + 10.0)
        // 对缩放采用对数插值，视觉倍率变化更线性自然
        let logStart = log(max(1e-4, start.scale))
        let logEnd = log(max(1e-4, end.scale))
        let currentScale = exp(logStart + (logEnd - logStart) * eased)
        let currentCenter = start.worldCenter.interpolated(to: end.worldCenter, factor: eased)

        var result = end
        result.scale = min(end.maxScale, max(end.minScale, currentScale))
        return centeringViewport(result, atWorldPoint: currentCenter)
    }

    /// 计算图谱在世界坐标系下的外接包围盒（含安全留白边距）。
    ///
    /// 【业务意图】：为 Fit-All、边界限位及小地图提供精确的图谱总空间包络。
    /// 【边界条件】：空图返回 `nil`。
    /// 【副作用说明】：纯函数无副作用。
    public func computeWorldBounds(for graph: ConceptGraph, padding: Double = 44.0) -> GraphRect2D? {
        let rects = graph.nodes.map { $0.sanitized().boundingRect }
        guard let combined = GraphRect2D.boundingRect(of: rects) else { return nil }
        return combined.expandedBy(dx: padding, dy: padding)
    }

    /// 计算右下角实时小地图（Minimap）的全部几何投影，包括缩略节点块与当前视口取景框。
    ///
    /// 【业务意图】：复刻 MarginNote 级专业大图谱导览体验，让学习者随时感知全局方位。
    /// 【边界条件】：空图谱时基于视口本身构造默认坐标域，不会发生除以零。
    /// 【副作用说明】：纯函数无副作用。
    public func buildMinimapGeometry(
        graph: ConceptGraph,
        viewport: ViewportState,
        minimapSize: GraphSize2D = GraphSize2D(width: 152.0, height: 108.0),
        selectedNodeIds: Set<UUID> = [],
        innerPadding: Double = 8.0
    ) -> MinimapGeometry {
        let safeMiniSize = GraphSize2D(width: max(48.0, minimapSize.width), height: max(48.0, minimapSize.height))
        let visibleRect = viewport.visibleWorldRect
        let contentBounds = computeWorldBounds(for: graph, padding: 64.0) ?? visibleRect
        // 小地图世界域包络同时容纳图谱与少量可视区域，但限制视口框不要无限撑大世界域
        let worldBounds = contentBounds

        let drawW = max(12.0, safeMiniSize.width - innerPadding * 2.0)
        let drawH = max(12.0, safeMiniSize.height - innerPadding * 2.0)
        let scaleX = drawW / max(1.0, worldBounds.width)
        let scaleY = drawH / max(1.0, worldBounds.height)
        let projScale = min(scaleX, scaleY)

        let projectedW = worldBounds.width * projScale
        let projectedH = worldBounds.height * projScale
        let offsetX = innerPadding + (drawW - projectedW) * 0.5
        let offsetY = innerPadding + (drawH - projectedH) * 0.5
        let offset = GraphPoint2D(x: offsetX, y: offsetY)

        let nodeProjections: [MinimapNodeProjection] = graph.nodes.map { rawNode in
            let node = rawNode.sanitized()
            let r = node.boundingRect
            let miniRect = GraphRect2D(
                x: (r.minX - worldBounds.minX) * projScale + offsetX,
                y: (r.minY - worldBounds.minY) * projScale + offsetY,
                width: max(3.5, r.width * projScale),
                height: max(2.5, r.height * projScale)
            )
            return MinimapNodeProjection(
                id: node.id,
                rect: miniRect,
                masteryLevel: node.masteryLevel,
                hasBlindSpotWarning: node.hasBlindSpotWarning,
                isSelected: selectedNodeIds.contains(node.id)
            )
        }

        let rawViewportMini = GraphRect2D(
            x: (visibleRect.minX - worldBounds.minX) * projScale + offsetX,
            y: (visibleRect.minY - worldBounds.minY) * projScale + offsetY,
            width: max(8.0, visibleRect.width * projScale),
            height: max(8.0, visibleRect.height * projScale)
        )

        let isOutside = !worldBounds.contains(visibleRect)
        // 将取景框投影安全裁切到小地图边框以内，防止溢出渲染边界
        let miniCanvasRect = GraphRect2D(origin: .zero, size: safeMiniSize)
        let clampedMinX = min(miniCanvasRect.maxX - 8.0, max(0.0, rawViewportMini.minX))
        let clampedMinY = min(miniCanvasRect.maxY - 8.0, max(0.0, rawViewportMini.minY))
        let clampedMaxX = max(clampedMinX + 8.0, min(miniCanvasRect.maxX, rawViewportMini.maxX))
        let clampedMaxY = max(clampedMinY + 8.0, min(miniCanvasRect.maxY, rawViewportMini.maxY))
        let clampedViewportMini = GraphRect2D(
            x: clampedMinX,
            y: clampedMinY,
            width: clampedMaxX - clampedMinX,
            height: clampedMaxY - clampedMinY
        )

        return MinimapGeometry(
            minimapSize: safeMiniSize,
            worldBounds: worldBounds,
            projectionScale: projScale,
            projectionOffset: offset,
            nodeProjections: nodeProjections,
            viewportIndicatorRect: clampedViewportMini,
            isViewportPartiallyOutsideBounds: isOutside
        )
    }

    /// 根据小地图上的交互点击/拖动位置，返回应将主画布定位到的目标 `ViewportState`。
    ///
    /// 【业务意图】：实现小地图点击瞬移与拖拽导航栏交互。
    /// 【边界条件】：当图谱为空或投影缩放无效时返回原视口。
    /// 【副作用说明】：纯函数无副作用。
    public func navigateFromMinimap(
        minimapPoint: GraphPoint2D,
        minimapGeometry: MinimapGeometry,
        currentViewport: ViewportState
    ) -> ViewportState {
        let targetWorld = minimapGeometry.unprojectMinimapPoint(minimapPoint)
        return centeringViewport(currentViewport, atWorldPoint: targetWorld)
    }

    /// 执行一步惯性滑动速度衰减计算（用于松手后顺滑惯性停稳）。
    ///
    /// 【业务意图】：提升大画布单手扫动时的物理惯性感，速率衰减至阈值以下即自动停帧节能。
    /// 【边界条件】：`deltaTime <= 0` 或速度低于 `8.0 pt/s` 时停止。
    /// 【副作用说明】：纯函数无副作用，返回更新后的视口、衰减后的剩余速度及是否仍在运动。
    public func stepInertia(
        viewport: ViewportState,
        velocity: GraphVector2D,
        deltaTime: Double,
        decelerationRate: Double = 0.92,
        contentBounds: GraphRect2D? = nil
    ) -> (viewport: ViewportState, remainingVelocity: GraphVector2D, isActive: Bool) {
        guard deltaTime > 0, deltaTime < 0.25 else {
            return (viewport, .zero, false)
        }
        let speed = velocity.magnitude
        guard speed >= 8.0 else {
            return (viewport, .zero, false)
        }
        // 以 60fps 为基准时间尺度计算指数阻尼衰减因子
        let normalizedFrames = deltaTime * 60.0
        let damping = pow(min(0.99, max(0.5, decelerationRate)), normalizedFrames)
        let displacement = velocity * deltaTime
        let movedViewport = pan(viewport: viewport, byScreenDelta: displacement, clampingToContentBounds: contentBounds)
        let nextVelocity = velocity * damping
        return (movedViewport, nextVelocity, nextVelocity.magnitude >= 8.0)
    }
}
