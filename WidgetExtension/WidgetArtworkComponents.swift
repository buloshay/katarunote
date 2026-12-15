import SwiftUI

/// 【职责说明】：小组件专用确定性 SplitMix64 伪随机数生成器，保证每次 WidgetKit 时间线渲染和纸纹理稳固不变。
/// 【设计模式】：值语义确定性生成器 (Deterministic PRNG)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 无全局状态规则。
private struct WidgetArtRNG: Sendable {
    private var state: UInt64

    init(seed: Int) {
        let raw = UInt64(bitPattern: Int64(seed))
        self.state = raw == 0 ? 0x9E3779B97F4A7C15 : raw
    }

    mutating func nextUInt64() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    mutating func nextUnit() -> Double {
        Double(nextUInt64() >> 11) / Double(1 << 53)
    }

    mutating func nextRange(_ minVal: CGFloat, _ maxVal: CGFloat) -> CGFloat {
        let span = max(0, maxVal - minVal)
        return minVal + span * CGFloat(nextUnit())
    }
}

/// 【职责说明】：为桌面小组件提供越前和纸・深夜墨纸的微细楮纤维底纹画布（零动画、WidgetKit 静态快拍安全）。
/// 【设计模式】：程序化纹理视图 (Procedural Canvas View)。
/// 【设计原则】：遵循单一职责原则(SRP)与双模式语义配色原则。
public struct WidgetWashiBackgroundView: View {
    private let palette: WidgetThemePalette
    private let seed: Int

    /// 初始化小组件和纸背景层。
    ///
    /// 【业务意图】：在 iOS 桌面为三种尺寸小组件铺设带有纸浆细纤维与微小矿点肌理的纸墨底色。
    /// 【边界条件】：画布尺寸过小（< 12pt）时安全跳过纤维绘制，防止除零或无效渲染开销。
    /// 【副作用说明】：纯 `Canvas` 渲染，无内存泄漏或后台定时器。
    public init(palette: WidgetThemePalette, seed: Int = 2026) {
        self.palette = palette
        self.seed = seed
    }

    public var body: some View {
        ZStack {
            palette.canvas

            Canvas { context, size in
                guard size.width >= 12 && size.height >= 12 else { return }
                var rng = WidgetArtRNG(seed: seed)
                let areaScale = Double((size.width * size.height) / (170.0 * 170.0))
                let fiberCount = min(72, max(16, Int((28.0 * areaScale).rounded())))
                let fleckCount = min(90, max(20, Int((36.0 * areaScale).rounded())))

                let fiberInk = palette.isDark
                    ? palette.inkPrimary.opacity(0.032)
                    : palette.inkSecondary.opacity(0.044)
                let warmFiberInk = palette.ochre.opacity(palette.isDark ? 0.024 : 0.032)

                for index in 0..<fiberCount {
                    let sx = rng.nextRange(-6, size.width + 6)
                    let sy = rng.nextRange(-6, size.height + 6)
                    let angle = rng.nextRange(0, .pi * 2)
                    let len = rng.nextRange(12, 34)
                    let bend = rng.nextRange(-8, 8)
                    let ex = sx + cos(angle) * len
                    let ey = sy + sin(angle) * len
                    let mx = (sx + ex) * 0.5 - sin(angle) * bend
                    let my = (sy + ey) * 0.5 + cos(angle) * bend

                    var path = Path()
                    path.move(to: CGPoint(x: sx, y: sy))
                    path.addQuadCurve(to: CGPoint(x: ex, y: ey), control: CGPoint(x: mx, y: my))
                    context.stroke(
                        path,
                        with: .color(index % 4 == 0 ? warmFiberInk : fiberInk),
                        style: StrokeStyle(lineWidth: rng.nextRange(0.4, 0.85), lineCap: .round)
                    )
                }

                let fleckColor = palette.inkTertiary.opacity(palette.isDark ? 0.05 : 0.075)
                for _ in 0..<fleckCount {
                    let fx = rng.nextRange(0, size.width)
                    let fy = rng.nextRange(0, size.height)
                    let fr = rng.nextRange(0.35, 0.95)
                    context.fill(
                        Path(ellipseIn: CGRect(x: fx, y: fy, width: fr * 2, height: fr * 2)),
                        with: .color(fleckColor)
                    )
                }
            }

            // 左上角至右下角极微柔和紙面明暗过渡，增添物理和纸卡纵深
            LinearGradient(
                colors: [
                    palette.surfaceElevated.opacity(palette.isDark ? 0.14 : 0.35),
                    Color.clear,
                    palette.sunken.opacity(palette.isDark ? 0.18 : 0.25)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

/// 【职责说明】：小组件专用的手工朱印落款印章视图（用于「語」「連続」「達人」等印鉴视觉锚点）。
/// 【设计模式】：程序化印章视图组件。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct WidgetHankoSealView: View {
    private let character: String
    private let palette: WidgetThemePalette
    private let tintColor: Color?
    private let isFilled: Bool
    private let size: CGFloat
    private let seed: Int

    /// 初始化小组件朱印印章。
    ///
    /// 【业务意图】：在桌面卡片右上角点缀细腻石刻印泥肌理落款，建立强烈的「語るノート」日系识别度。
    /// 【边界条件】：印章最小尺寸钳位至 `20pt`，多字印章自动缩小字号防止截断。
    /// 【副作用说明】：纯视图渲染。
    public init(
        character: String,
        palette: WidgetThemePalette,
        tintColor: Color? = nil,
        isFilled: Bool = true,
        size: CGFloat = 26,
        seed: Int = 88
    ) {
        self.character = character
        self.palette = palette
        self.tintColor = tintColor
        self.isFilled = isFilled
        self.size = max(20, size)
        self.seed = seed
    }

    public var body: some View {
        let sealColor = tintColor ?? palette.vermilion

        ZStack {
            Canvas { context, canvasSize in
                var rng = WidgetArtRNG(seed: seed)
                let inset: CGFloat = 1.5
                let rect = CGRect(
                    x: inset,
                    y: inset,
                    width: canvasSize.width - inset * 2,
                    height: canvasSize.height - inset * 2
                )
                let corner = max(3.5, canvasSize.width * 0.18)
                let borderPath = Path(roundedRect: rect, cornerRadius: corner)

                if isFilled {
                    context.fill(borderPath, with: .color(sealColor.opacity(palette.isDark ? 0.92 : 0.96)))
                    let grainCount = max(8, Int(canvasSize.width * 0.75))
                    for _ in 0..<grainCount {
                        let gx = rng.nextRange(rect.minX + 2, rect.maxX - 2)
                        let gy = rng.nextRange(rect.minY + 2, rect.maxY - 2)
                        let gr = rng.nextRange(0.35, 0.9)
                        context.fill(
                            Path(ellipseIn: CGRect(x: gx, y: gy, width: gr * 1.3, height: gr)),
                            with: .color(palette.canvas.opacity(0.24))
                        )
                    }
                } else {
                    context.stroke(borderPath, with: .color(sealColor), style: StrokeStyle(lineWidth: 1.4, lineJoin: .round))
                    let inner = rect.insetBy(dx: 2.0, dy: 2.0)
                    context.stroke(
                        Path(roundedRect: inner, cornerRadius: max(2, corner - 1.5)),
                        with: .color(sealColor.opacity(0.45)),
                        lineWidth: 0.7
                    )
                }
            }

            Text(character)
                .font(.system(size: size * (character.count > 1 ? 0.34 : 0.48), weight: .bold, design: .serif))
                .foregroundStyle(isFilled ? palette.onAccentInk : sealColor)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
        }
        .frame(width: size, height: size)
    }
}

/// 【职责说明】：小组件专用高精 L3 掌握率圆环仪表盘（带等宽百分比与可选副标签）。
/// 【设计模式】：数值可视化子组件。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct WidgetMasteryRing: View {
    private let progress: Double
    private let palette: WidgetThemePalette
    private let accentColor: Color
    private let size: CGFloat
    private let lineWidth: CGFloat
    private let subtitle: String?

    /// 初始化小组件 L3 掌握度环形指示器。
    ///
    /// 【业务意图】：在 Small 与 Medium 小组件中一眼呈现总体 L3 精通比例。
    /// 【边界条件】：`progress` 严格限制在 `0.0...1.0`。
    /// 【副作用说明】：纯只读视图渲染。
    public init(
        progress: Double,
        palette: WidgetThemePalette,
        accentColor: Color? = nil,
        size: CGFloat = 46,
        lineWidth: CGFloat = 5,
        subtitle: String? = "L3"
    ) {
        self.progress = min(1.0, max(0.0, progress.isFinite ? progress : 0.0))
        self.palette = palette
        self.accentColor = accentColor ?? palette.evergreen
        self.size = max(32, size)
        self.lineWidth = max(3, lineWidth)
        self.subtitle = subtitle
    }

    public var body: some View {
        ZStack {
            Circle()
                .stroke(palette.sunken, lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    accentColor,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))

            VStack(spacing: 0) {
                Text(WidgetJapaneseFormatter.integerPercent(progress))
                    .font(.system(size: size * 0.24, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(palette.inkPrimary)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)

                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: max(7.5, size * 0.16), weight: .semibold, design: .rounded))
                        .foregroundStyle(palette.inkSecondary)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, lineWidth)
        }
        .frame(width: size, height: size)
    }
}

/// 【职责说明】：Large 尺寸日报小组件专用的分段式 L3 全体达成率进度条，附刻度节点与达人数量对照。
/// 【设计模式】：分段进度可视化组件。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct WidgetSegmentedMasteryBar: View {
    private let masteredL3Count: Int
    private let totalCount: Int
    private let palette: WidgetThemePalette

    /// 初始化全体 L3 达成率分段进度条。
    ///
    /// 【业务意图】：将概念掌握比例以带有四分之一刻度的精密标尺呈现在日报卡片上。
    /// 【边界条件】：当 `totalCount <= 0` 时安全渲染空进度条，不产生除零异常。
    /// 【副作用说明】：纯视图渲染。
    public init(masteredL3Count: Int, totalCount: Int, palette: WidgetThemePalette) {
        self.masteredL3Count = max(0, masteredL3Count)
        self.totalCount = max(0, totalCount)
        self.palette = palette
    }

    public var body: some View {
        let ratio = totalCount > 0 ? min(1.0, Double(masteredL3Count) / Double(totalCount)) : 0.0

        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(palette.vermilion)
                        .frame(width: 6, height: 6)
                    Text("全体 L3 自由自在 達成度")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.inkSecondary)
                }
                Spacer()
                Text("\(masteredL3Count) / \(totalCount) 概念（\(WidgetJapaneseFormatter.integerPercent(ratio))）")
                    .font(.system(size: 11.5, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(palette.inkPrimary)
            }

            GeometryReader { proxy in
                let width = max(20, proxy.size.width)
                let fillW = max(ratio > 0 ? 8 : 0, width * ratio)

                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(palette.sunken)
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(palette.hairline, lineWidth: 0.7)
                        )

                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [palette.evergreen, palette.vermilion],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: fillW)

                    // 25% / 50% / 75% 精密刻度细线
                    ForEach([0.25, 0.50, 0.75], id: \.self) { tick in
                        Rectangle()
                            .fill(palette.surface.opacity(0.65))
                            .frame(width: 1, height: 8)
                            .offset(x: width * tick)
                    }
                }
            }
            .frame(height: 10)
        }
    }
}

/// 【职责说明】：模仿日本古典和本罫线的渐变发丝分割线（可选中央朱印节点）。
/// 【设计模式】：装饰绘图子组件。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct WidgetWashiDivider: View {
    private let palette: WidgetThemePalette
    private let showCenterDot: Bool

    /// 初始化小组件和本罫线分割线。
    ///
    /// 【业务意图】：在日报小组件的不同信息区块之间制造克制的书斋留白边界。
    /// 【边界条件】：高度固定 `6pt` 以保持高密度排版。
    /// 【副作用说明】：纯视图渲染。
    public init(palette: WidgetThemePalette, showCenterDot: Bool = false) {
        self.palette = palette
        self.showCenterDot = showCenterDot
    }

    public var body: some View {
        Canvas { context, size in
            let midY = size.height * 0.5
            var line = Path()
            line.move(to: CGPoint(x: 0, y: midY))
            line.addLine(to: CGPoint(x: size.width, y: midY))
            context.stroke(
                line,
                with: .linearGradient(
                    Gradient(colors: [
                        palette.hairline.opacity(0.2),
                        palette.hairline,
                        palette.hairline.opacity(0.2)
                    ]),
                    startPoint: .zero,
                    endPoint: CGPoint(x: size.width, y: 0)
                ),
                lineWidth: 0.9
            )
            if showCenterDot {
                let cx = size.width * 0.5
                let r: CGFloat = 2.0
                context.fill(
                    Path(ellipseIn: CGRect(x: cx - r, y: midY - r, width: r * 2, height: r * 2)),
                    with: .color(palette.vermilion.opacity(0.72))
                )
            }
        }
        .frame(height: 6)
    }
}

/// 【职责说明】：连续学习天数朱印火候胶囊徽章，统一服务 Medium 与 Large 尺寸小组件。
/// 【设计模式】：徽章展示子组件。
/// 【设计原则】：遵循单一职责原则(SRP)与日语等宽数字规范。
public struct WidgetStreakBadge: View {
    private let streakDays: Int
    private let palette: WidgetThemePalette
    private let compact: Bool

    /// 初始化连续天数徽章。
    ///
    /// 【业务意图】：强化日常连续输出的仪式感正反馈。
    /// 【边界条件】：负数天数安全钳制为 `0`。
    /// 【副作用说明】：纯只读视图渲染。
    public init(streakDays: Int, palette: WidgetThemePalette, compact: Bool = false) {
        self.streakDays = max(0, streakDays)
        self.palette = palette
        self.compact = compact
    }

    public var body: some View {
        HStack(spacing: compact ? 3 : 4) {
            Image(systemName: "flame.fill")
                .font(.system(size: compact ? 9.5 : 10.5, weight: .bold))
                .foregroundStyle(palette.vermilion)

            Text("連続\(streakDays)日")
                .font(.system(size: compact ? 10 : 11, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)
        }
        .padding(.horizontal, compact ? 6 : 8)
        .padding(.vertical, compact ? 3 : 4)
        .background(
            Capsule(style: .continuous)
                .fill(palette.vermilionSoft)
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(palette.vermilion.opacity(palette.isDark ? 0.45 : 0.30), lineWidth: 0.8)
                )
        )
    }
}
