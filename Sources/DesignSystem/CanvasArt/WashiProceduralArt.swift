import SwiftUI

/// 【职责说明】：确定性伪随机数生成器（SplitMix64），确保 SwiftUI `Canvas` 绘制和纸纤维与印章纹理时在重绘间保持像素级稳定。
/// 【设计模式】：值类型状态生成器 (Deterministic PRNG)。
/// 【设计原则】：遵循单一职责原则(SRP)，无全局可变状态，天然满足 `Sendable`。
public struct DeterministicArtRNG: Sendable {
    private var state: UInt64

    /// 【业务意图】：使用指定整型种子初始化 SplitMix64 确定性伪随机数生成器，保证每次重绘纹理与粒子位置完全一致。
    /// 【边界条件】：若传入 0 种子，内部自动偏移为固定非零常数值以防全零锁死。
    /// 【副作用说明】：仅初始化内部 64 位状态寄存器，无全局状态影响。
    public init(seed: Int) {
        let raw = UInt64(bitPattern: Int64(seed))
        self.state = raw == 0 ? 0x9E3779B97F4A7C15 : raw
    }

    /// 【业务意图】：通过 SplitMix64 混淆算法推进状态并返回下一个均匀分布的无符号 64 位整数。
    /// 【边界条件】：溢出加法采用 `&+=` 与 `&*` 环绕语义，绝不会发生算术溢出崩溃。
    /// 【副作用说明】：变异接收者内部的 `state` 寄存器。
    public mutating func nextUInt64() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    /// 【业务意图】：将 64 位无符号随机整数归一化为 `[0.0, 1.0)` 区间内的双精度浮点数。
    /// 【边界条件】：仅提取高 53 位精度，严格确保结果小于 1.0。
    /// 【副作用说明】：内部调用 `nextUInt64()` 并推进伪随机状态。
    public mutating func nextUnitDouble() -> Double {
        let value = nextUInt64() >> 11
        return Double(value) / Double(1 << 53)
    }

    /// 【业务意图】：生成指定闭区间 `[minValue, maxValue]` 内的确定性随机 CGFloat，用于纤维角度与墨点坐标采样。
    /// 【边界条件】：当 `minValue >= maxValue` 时直接退化返回 `minValue`，避免除零或倒置区间异常。
    /// 【副作用说明】：推进内部伪随机状态。
    public mutating func nextRange(_ minValue: CGFloat, _ maxValue: CGFloat) -> CGFloat {
        let span = max(0, maxValue - minValue)
        return minValue + span * CGFloat(nextUnitDouble())
    }
}

/// 【职责说明】：使用 SwiftUI `Canvas` 程序化绘制越前和纸／深夜墨纸的细腻楮（こうぞ）纤维肌理与微尘噪点。
/// 【设计模式】：程序化纹理画布组件 (Procedural Canvas Art)。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)，所有墨色和纸纤维透明度严格跟随 `KataruPalette` 明暗语义切换。
public struct WashiFiberCanvas: View {
    @Environment(\.kataruPalette) private var palette
    private let seed: Int
    private let intensity: Double

    /// 初始化和纸纤维底纹画布。
    ///
    /// 【业务意图】：彻底告别平庸单色块底色，在极低对比度下营造纸墨呼吸感同时严守 WCAG AA 可读性。
    /// 【边界条件】：`intensity` 被钳制在 `0.2 ... 1.5` 区间，防止纹理喧宾夺主影响文字辨识。
    /// 【副作用说明】：纯声明式绘图，无副作用。
    public init(seed: Int = 42, intensity: Double = 1.0) {
        self.seed = seed
        self.intensity = min(1.5, max(0.2, intensity))
    }

    public var body: some View {
        Canvas(rendersAsynchronously: true) { context, size in
            guard size.width > 8 && size.height > 8 else { return }

            var rng = DeterministicArtRNG(seed: seed)
            let areaFactor = Double((size.width * size.height) / (390.0 * 844.0))
            let fiberCount = min(160, max(28, Int((78.0 * areaFactor).rounded())))
            let fleckCount = min(220, max(36, Int((110.0 * areaFactor).rounded())))

            let primaryFiberColor = palette.isDark
                ? palette.inkPrimary.opacity(0.036 * intensity)
                : palette.inkSecondary.opacity(0.048 * intensity)
            let secondaryFiberColor = palette.isDark
                ? palette.ochre.opacity(0.025 * intensity)
                : palette.ochre.opacity(0.035 * intensity)

            // 1) 绘制弯曲细长的楮木天然长纤维束。
            for index in 0..<fiberCount {
                let startX = rng.nextRange(-16, size.width + 16)
                let startY = rng.nextRange(-16, size.height + 16)
                let angle = rng.nextRange(0, .pi * 2)
                let length = rng.nextRange(18, 54)
                let bend = rng.nextRange(-12, 12)

                let endX = startX + cos(angle) * length
                let endY = startY + sin(angle) * length
                let midX = (startX + endX) * 0.5 - sin(angle) * bend
                let midY = (startY + endY) * 0.5 + cos(angle) * bend

                var path = Path()
                path.move(to: CGPoint(x: startX, y: startY))
                path.addQuadCurve(
                    to: CGPoint(x: endX, y: endY),
                    control: CGPoint(x: midX, y: midY)
                )

                let strokeColor = (index % 5 == 0) ? secondaryFiberColor : primaryFiberColor
                let lineWidth = rng.nextRange(0.45, 0.95)
                context.stroke(
                    path,
                    with: .color(strokeColor),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
            }

            // 2) 点缀微细矿物质纸点（ちり）。
            let fleckColor = palette.isDark
                ? palette.inkTertiary.opacity(0.055 * intensity)
                : palette.inkTertiary.opacity(0.08 * intensity)
            for _ in 0..<fleckCount {
                let x = rng.nextRange(0, size.width)
                let y = rng.nextRange(0, size.height)
                let radius = rng.nextRange(0.4, 1.15)
                let rect = CGRect(x: x, y: y, width: radius * 2, height: radius * 2)
                context.fill(Path(ellipseIn: rect), with: .color(fleckColor))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// 【职责说明】：为 6 大日本学科生成独一无二的文化几何封面纹样（藍染回路格・法典天秤・算盤黄金律・心電膜波・和算算額・青海波巻物）。
/// 【设计模式】：策略分派绘图组件 (Strategy Canvas Renderer)。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)，完全依靠矢量数学绘制，零外部贴图依赖。
public struct DisciplineGeometricCoverView: View {
    @Environment(\.kataruPalette) private var palette
    private let discipline: StudyDiscipline
    private let coverSeed: Int
    private let accentOverride: Color?

    /// 初始化指定学科的程序化几何封面画布。
    ///
    /// 【业务意图】：在书斋卡片封面、学科横幅与报告顶栏呈现各自领域的直观视觉符号。
    /// 【边界条件】：画布宽高小于 16pt 时安全跳过描画避免除以零。
    /// 【副作用说明】：纯绘制视图，无副作用。
    public init(
        discipline: StudyDiscipline,
        coverSeed: Int = 101,
        accentOverride: Color? = nil
    ) {
        self.discipline = discipline
        self.coverSeed = coverSeed
        self.accentOverride = accentOverride
    }

    public var body: some View {
        Canvas(rendersAsynchronously: true) { context, size in
            guard size.width >= 16 && size.height >= 16 else { return }

            let accent = accentOverride ?? defaultAccent(for: discipline)
            let secondary = palette.isDark ? palette.inkSecondary : palette.inkPrimary
            let softBg = palette.isDark ? palette.surfaceElevated : palette.sunken

            // 底衬渐变晕染，保持与纸墨面板自然融接。
            let backgroundGradient = Gradient(colors: [
                softBg.opacity(0.65),
                accent.opacity(palette.isDark ? 0.14 : 0.08)
            ])
            context.fill(
                Path(CGRect(origin: .zero, size: size)),
                with: .linearGradient(
                    backgroundGradient,
                    startPoint: .zero,
                    endPoint: CGPoint(x: size.width, y: size.height)
                )
            )

            switch discipline {
            case .appliedIT:
                drawAppliedITCircuitLattice(in: &context, size: size, accent: accent, secondary: secondary)
            case .civilAdminLaw:
                drawCivilLawScalesGeometry(in: &context, size: size, accent: accent, secondary: secondary)
            case .accountingFinance:
                drawAccountingLedgerAbacus(in: &context, size: size, accent: accent, secondary: secondary)
            case .nursingPathology:
                drawNursingPulseMembrane(in: &context, size: size, accent: accent, secondary: secondary)
            case .physicsStatistics:
                drawPhysicsWasanGaussian(in: &context, size: size, accent: accent, secondary: secondary)
            case .classicalJapaneseHistory:
                drawClassicalSeigaihaScroll(in: &context, size: size, accent: accent, secondary: secondary)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func defaultAccent(for discipline: StudyDiscipline) -> Color {
        palette.color(for: discipline)
    }

    // 1. 応用情報・IT設計：藍染麻の葉回路格子＋暗号対称リング
    private func drawAppliedITCircuitLattice(
        in context: inout GraphicsContext,
        size: CGSize,
        accent: Color,
        secondary: Color
    ) {
        var rng = DeterministicArtRNG(seed: coverSeed)
        let step: CGFloat = max(22, min(size.width, size.height) * 0.24)
        var gridPath = Path()

        var x: CGFloat = -step
        while x <= size.width + step {
            gridPath.move(to: CGPoint(x: x, y: 0))
            gridPath.addLine(to: CGPoint(x: x + size.height * 0.35, y: size.height))
            x += step
        }
        var y: CGFloat = 0
        while y <= size.height + step {
            gridPath.move(to: CGPoint(x: 0, y: y))
            gridPath.addLine(to: CGPoint(x: size.width, y: y))
            y += step
        }
        context.stroke(gridPath, with: .color(accent.opacity(0.14)), lineWidth: 0.75)

        // 对称非対称鍵の同心演算環
        let center = CGPoint(x: size.width * 0.72, y: size.height * 0.48)
        let maxR = min(size.width, size.height) * 0.38
        for ring in 1...3 {
            let r = maxR * CGFloat(ring) / 3.0
            let circleRect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
            let dash: [CGFloat] = (ring == 2) ? [4, 3] : []
            context.stroke(
                Path(ellipseIn: circleRect),
                with: .color(accent.opacity(ring == 1 ? 0.55 : 0.28)),
                style: StrokeStyle(lineWidth: 1.2, dash: dash)
            )
        }

        // 散布データパケット接点
        for idx in 0..<8 {
            let px = rng.nextRange(size.width * 0.12, size.width * 0.88)
            let py = rng.nextRange(size.height * 0.18, size.height * 0.82)
            let nodeSize: CGFloat = (idx % 3 == 0) ? 5.5 : 3.5
            let nodeRect = CGRect(x: px - nodeSize * 0.5, y: py - nodeSize * 0.5, width: nodeSize, height: nodeSize)
            context.fill(Path(ellipseIn: nodeRect), with: .color(idx % 2 == 0 ? accent.opacity(0.55) : secondary.opacity(0.28)))
        }
    }

    // 2. 民法・行政法記述：均衡天秤と法典規矩紋
    private func drawCivilLawScalesGeometry(
        in context: inout GraphicsContext,
        size: CGSize,
        accent: Color,
        secondary: Color
    ) {
        let cx = size.width * 0.68
        let cy = size.height * 0.54
        let unit = min(size.width, size.height)

        // 中央柱と均衡天秤梁
        var pillar = Path()
        pillar.move(to: CGPoint(x: cx, y: cy - unit * 0.34))
        pillar.addLine(to: CGPoint(x: cx, y: cy + unit * 0.34))
        pillar.move(to: CGPoint(x: cx - unit * 0.38, y: cy - unit * 0.16))
        pillar.addLine(to: CGPoint(x: cx + unit * 0.38, y: cy - unit * 0.22))
        context.stroke(pillar, with: .color(accent.opacity(0.45)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))

        // 左右利益衡量の皿弧
        for side in [-1.0, 1.0] {
            let panX = cx + CGFloat(side) * unit * 0.36
            let panY = cy + (side < 0 ? unit * 0.08 : unit * 0.02)
            var pan = Path()
            pan.move(to: CGPoint(x: panX, y: cy - (side < 0 ? unit * 0.16 : unit * 0.22)))
            pan.addLine(to: CGPoint(x: panX - unit * 0.12, y: panY))
            pan.move(to: CGPoint(x: panX, y: cy - (side < 0 ? unit * 0.16 : unit * 0.22)))
            pan.addLine(to: CGPoint(x: panX + unit * 0.12, y: panY))
            pan.addArc(
                center: CGPoint(x: panX, y: panY),
                radius: unit * 0.12,
                startAngle: .degrees(0),
                endAngle: .degrees(180),
                clockwise: false
            )
            context.stroke(pan, with: .color(accent.opacity(0.35)), lineWidth: 1.1)
        }

        // 規矩の四重隅線
        var frame = Path()
        let inset: CGFloat = 10
        frame.addRect(CGRect(x: inset, y: inset, width: size.width - inset * 2, height: size.height - inset * 2))
        context.stroke(frame, with: .color(secondary.opacity(0.12)), lineWidth: 0.8)
    }

    // 3. 簿記・財務会計：貸借対照算盤柱と黄金比分割線
    private func drawAccountingLedgerAbacus(
        in context: inout GraphicsContext,
        size: CGSize,
        accent: Color,
        secondary: Color
    ) {
        let columns = 6
        let margin: CGFloat = 16
        let usableW = max(20, size.width - margin * 2)
        let colStep = usableW / CGFloat(columns)

        var rods = Path()
        for idx in 0...columns {
            let x = margin + CGFloat(idx) * colStep
            rods.move(to: CGPoint(x: x, y: size.height * 0.15))
            rods.addLine(to: CGPoint(x: x, y: size.height * 0.85))
        }
        // 中央梁（梁上の五玉と梁下の一玉）
        let beamY = size.height * 0.38
        rods.move(to: CGPoint(x: margin * 0.6, y: beamY))
        rods.addLine(to: CGPoint(x: size.width - margin * 0.6, y: beamY))
        context.stroke(rods, with: .color(secondary.opacity(0.16)), lineWidth: 0.9)

        var rng = DeterministicArtRNG(seed: coverSeed)
        for col in 0..<columns {
            let x = margin + (CGFloat(col) + 0.5) * colStep
            let beadW: CGFloat = min(16, colStep * 0.52)
            let beadH: CGFloat = 7
            let topBeadY = rng.nextUnitDouble() > 0.45 ? beamY - 12 : size.height * 0.20
            let beadRect = CGRect(x: x - beadW * 0.5, y: topBeadY, width: beadW, height: beadH)
            context.fill(Path(roundedRect: beadRect, cornerRadius: 3), with: .color(accent.opacity(0.42)))

            let lowerCount = 1 + Int(rng.nextUInt64() % 3)
            for row in 0..<lowerCount {
                let by = beamY + 12 + CGFloat(row) * 11
                let rect = CGRect(x: x - beadW * 0.5, y: by, width: beadW, height: beadH)
                context.fill(Path(roundedRect: rect, cornerRadius: 3), with: .color(accent.opacity(0.24)))
            }
        }
    }

    // 4. 看護・病態生理：動脈脈波と半透膜同心波紋
    private func drawNursingPulseMembrane(
        in context: inout GraphicsContext,
        size: CGSize,
        accent: Color,
        secondary: Color
    ) {
        // 同心細胞膜透過リング
        let center = CGPoint(x: size.width * 0.74, y: size.height * 0.45)
        for i in 1...4 {
            let r = CGFloat(i) * min(size.width, size.height) * 0.14
            let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
            context.stroke(
                Path(ellipseIn: rect),
                with: .color(accent.opacity(0.32 - Double(i) * 0.05)),
                style: StrokeStyle(lineWidth: 1.0, dash: i == 2 ? [5, 4] : [])
            )
        }

        // 心拍・動脈圧の二重波形
        var wavePath = Path()
        let midY = size.height * 0.62
        let amplitude = size.height * 0.20
        let sampleCount = 64
        for step in 0...sampleCount {
            let t = CGFloat(step) / CGFloat(sampleCount)
            let x = t * size.width
            // 収縮期ピーク＋重複切痕（dicrotic notch）を模擬
            let cycle = (t * 2.6).truncatingRemainder(dividingBy: 1.0)
            let primaryPeak = exp(-pow((cycle - 0.24) / 0.075, 2)) * 1.0
            let notchPeak = exp(-pow((cycle - 0.46) / 0.09, 2)) * 0.42
            let y = midY - (primaryPeak + notchPeak) * amplitude
            if step == 0 {
                wavePath.move(to: CGPoint(x: x, y: y))
            } else {
                wavePath.addLine(to: CGPoint(x: x, y: y))
            }
        }
        context.stroke(wavePath, with: .color(accent.opacity(0.52)), style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round))

        var baseline = Path()
        baseline.move(to: CGPoint(x: 0, y: midY))
        baseline.addLine(to: CGPoint(x: size.width, y: midY))
        context.stroke(baseline, with: .color(secondary.opacity(0.12)), lineWidth: 0.7)
    }

    // 5. 物理・統計直感：江戸和算の算額内接円 × ガウス釣鐘曲線
    private func drawPhysicsWasanGaussian(
        in context: inout GraphicsContext,
        size: CGSize,
        accent: Color,
        secondary: Color
    ) {
        let baseY = size.height * 0.78
        let amp = size.height * 0.48
        var bell = Path()
        let steps = 56
        for i in 0...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let x = t * size.width
            let z = (t - 0.56) / 0.16
            let y = baseY - exp(-0.5 * z * z) * amp
            if i == 0 {
                bell.move(to: CGPoint(x: x, y: y))
            } else {
                bell.addLine(to: CGPoint(x: x, y: y))
            }
        }
        context.stroke(bell, with: .color(accent.opacity(0.54)), lineWidth: 1.6)

        // 和算算額風の三接円幾何
        let cx = size.width * 0.56
        let cy = size.height * 0.48
        let outerR = min(size.width, size.height) * 0.34
        let outerRect = CGRect(x: cx - outerR, y: cy - outerR, width: outerR * 2, height: outerR * 2)
        context.stroke(Path(ellipseIn: outerRect), with: .color(secondary.opacity(0.20)), lineWidth: 1.0)

        let innerR = outerR * 0.48
        let leftRect = CGRect(x: cx - innerR * 1.45, y: cy - innerR * 0.65, width: innerR * 1.3, height: innerR * 1.3)
        let rightRect = CGRect(x: cx + innerR * 0.15, y: cy - innerR * 0.65, width: innerR * 1.3, height: innerR * 1.3)
        context.stroke(Path(ellipseIn: leftRect), with: .color(accent.opacity(0.32)), lineWidth: 1.0)
        context.stroke(Path(ellipseIn: rightRect), with: .color(accent.opacity(0.32)), lineWidth: 1.0)
    }

    // 6. 古文・日本史因果：青海波の重層弧と和本罫線
    private func drawClassicalSeigaihaScroll(
        in context: inout GraphicsContext,
        size: CGSize,
        accent: Color,
        secondary: Color
    ) {
        // 縦書き和本風の優雅な罫線
        let lineSpacing: CGFloat = 24
        var keisen = Path()
        var lx: CGFloat = 18
        while lx < size.width - 14 {
            keisen.move(to: CGPoint(x: lx, y: 12))
            keisen.addLine(to: CGPoint(x: lx, y: size.height - 12))
            lx += lineSpacing
        }
        context.stroke(keisen, with: .color(secondary.opacity(0.11)), lineWidth: 0.7)

        // 右下コーナーに広がる伝統的な青海波文様
        let waveRadius: CGFloat = 26
        let originX = size.width * 0.52
        let originY = size.height * 0.56
        for row in 0..<3 {
            for col in 0..<4 {
                let cx = originX + CGFloat(col) * waveRadius * 1.45 + (row % 2 == 1 ? waveRadius * 0.72 : 0)
                let cy = originY + CGFloat(row) * waveRadius * 0.78
                for ring in 1...3 {
                    let r = waveRadius * CGFloat(ring) / 3.0
                    var arc = Path()
                    arc.addArc(
                        center: CGPoint(x: cx, y: cy),
                        radius: r,
                        startAngle: .degrees(200),
                        endAngle: .degrees(340),
                        clockwise: false
                    )
                    context.stroke(arc, with: .color(accent.opacity(0.36 - Double(ring) * 0.07)), lineWidth: 1.05)
                }
            }
        }
    }
}

/// 【职责说明】：使用 SwiftUI `Canvas` 绘制手工朱印章（落款・達人印），还原印泥かすれ纹理与略带石刻波动的朱印边框。
/// 【设计模式】：程序化印章画布组件 (Procedural Stamp Canvas)。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)，所有朱印颜色响应当前明暗语义主题。
public struct HankoSealCanvasView: View {
    @Environment(\.kataruPalette) private var palette
    private let character: String
    private let tintColor: Color?
    private let seed: Int
    private let isFilledSeal: Bool
    private let size: CGFloat

    /// 初始化朱印章画布视图。
    ///
    /// 【业务意图】：在 L3 达人徽章、白纸讲义按钮与完成祝贺弹窗中提供具有日本文房四宝仪式感的朱印。
    /// 【边界条件】：印章尺寸最小值限定 `22pt`，防止内部文字重叠截断。
    /// 【副作用说明】：纯视图渲染。
    public init(
        character: String = "達",
        tintColor: Color? = nil,
        seed: Int = 77,
        isFilledSeal: Bool = true,
        size: CGFloat = 34
    ) {
        self.character = character
        self.tintColor = tintColor
        self.seed = seed
        self.isFilledSeal = isFilledSeal
        self.size = max(22, size)
    }

    public var body: some View {
        let sealColor = tintColor ?? palette.vermilion

        ZStack {
            Canvas { context, canvasSize in
                var rng = DeterministicArtRNG(seed: seed)
                let inset: CGFloat = 2.0
                let rect = CGRect(
                    x: inset,
                    y: inset,
                    width: canvasSize.width - inset * 2,
                    height: canvasSize.height - inset * 2
                )
                let corner = max(4, canvasSize.width * 0.16)
                let borderPath = Path(roundedRect: rect, cornerRadius: corner)

                if isFilledSeal {
                    context.fill(borderPath, with: .color(sealColor.opacity(palette.isDark ? 0.90 : 0.94)))
                    // 印泥の微細な掠れ（白い繊維抜けを極薄く入れる）。
                    let grainCount = Int(canvasSize.width * 0.9)
                    for _ in 0..<grainCount {
                        let gx = rng.nextRange(rect.minX + 2, rect.maxX - 2)
                        let gy = rng.nextRange(rect.minY + 2, rect.maxY - 2)
                        let gr = rng.nextRange(0.4, 1.05)
                        context.fill(
                            Path(ellipseIn: CGRect(x: gx, y: gy, width: gr * 1.4, height: gr)),
                            with: .color(palette.canvas.opacity(0.24))
                        )
                    }
                } else {
                    context.stroke(borderPath, with: .color(sealColor), style: StrokeStyle(lineWidth: 1.6, lineJoin: .round))
                    let innerRect = rect.insetBy(dx: 2.2, dy: 2.2)
                    context.stroke(
                        Path(roundedRect: innerRect, cornerRadius: max(2, corner - 1.5)),
                        with: .color(sealColor.opacity(0.45)),
                        lineWidth: 0.75
                    )
                }
            }

            Text(character)
                .font(.system(size: size * (character.count > 1 ? 0.34 : 0.48), weight: .bold, design: .serif))
                .foregroundStyle(isFilledSeal ? palette.onAccentInk : sealColor)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// 【职责说明】：无状态水墨风空态插画场景枚举（空书斋、检索零命中、今日复盘完成、口述准备）。
/// 【设计模式】：类型化插画策略枚举。
/// 【设计原则】：遵循单一职责原则(SRP)与日语体验红线。
public enum SumiEmptyIllustrationKind: String, Sendable {
    case emptyLibrary
    case emptySearch
    case reviewsCompleted
    case oralStandby

    /// 默认地道日语空态标题。
    public var defaultJapaneseTitle: String {
        switch self {
        case .emptyLibrary: return "まだ概念カードがありません"
        case .emptySearch: return "一致する語句が見つかりません"
        case .reviewsCompleted: return "本日の復習はすべて完了しました"
        case .oralStandby: return "白紙のままで60秒講義を始めましょう"
        }
    }

    /// 默认地道日语引导说明。
    public var defaultJapaneseSubtitle: String {
        switch self {
        case .emptyLibrary: return "右上の新規ボタンから、最初の概念を自分の言葉で書き出してみましょう。"
        case .emptySearch: return "ひらがな・カタカナ・タグ名（#）など、別のキーワードでも検索できます。"
        case .reviewsCompleted: return "記憶が定着する時間です。新しい概念を紐解くか、図解盤を見直せます。"
        case .oralStandby: return "専門用語に頼らず「なぜそうなるか」を声に出すと、曖昧な箇所が浮かび上がります。"
        }
    }
}

/// 【职责说明】：使用 SwiftUI `Canvas` 绘制东方水墨意境（遠山と満月・開かれた和本・竹の波紋）的无状态空态插画卡。
/// 【设计模式】：纯视图画布组件。
/// 【设计原则】：遵循单一职责原则(SRP)与暗黑/浅色双模式红线。
public struct SumiEmptyStateIllustration: View {
    @Environment(\.kataruPalette) private var palette
    private let kind: SumiEmptyIllustrationKind
    private let titleOverride: String?
    private let subtitleOverride: String?

    /// 【业务意图】：初始化水墨空态插画卡片，支持按场景种类覆写主标题与副标题日语引导文案。
    /// 【边界条件】：`title` 或 `subtitle` 传 `nil` 时自动回退为 `kind` 内置默认地道日语提示。
    /// 【副作用说明】：纯视图结构体值初始化，无副作用。
    public init(
        kind: SumiEmptyIllustrationKind,
        title: String? = nil,
        subtitle: String? = nil
    ) {
        self.kind = kind
        self.titleOverride = title
        self.subtitleOverride = subtitle
    }

    public var body: some View {
        VStack(spacing: KataruSpacing.md) {
            Canvas { context, size in
                let ink = palette.inkPrimary
                let muted = palette.inkTertiary
                let accent = accentColor(for: kind)

                // 淡墨圆相（Enso）背景笔触
                let center = CGPoint(x: size.width * 0.5, y: size.height * 0.48)
                let ensoR = min(size.width, size.height) * 0.34
                var enso = Path()
                enso.addArc(
                    center: center,
                    radius: ensoR,
                    startAngle: .degrees(-65),
                    endAngle: .degrees(260),
                    clockwise: false
                )
                context.stroke(
                    enso,
                    with: .color(muted.opacity(0.28)),
                    style: StrokeStyle(lineWidth: 5.5, lineCap: .round)
                )

                switch kind {
                case .emptyLibrary:
                    drawOpenWahonBook(in: &context, center: center, radius: ensoR, ink: ink, accent: accent)
                case .emptySearch:
                    drawInkRipplesAndLens(in: &context, center: center, radius: ensoR, ink: ink, accent: accent)
                case .reviewsCompleted:
                    drawMoonAndMountainPeak(in: &context, center: center, radius: ensoR, ink: ink, accent: accent)
                case .oralStandby:
                    drawInkSoundWaves(in: &context, center: center, radius: ensoR, ink: ink, accent: accent)
                }
            }
            .frame(width: 150, height: 118)

            Text(titleOverride ?? kind.defaultJapaneseTitle)
                .font(KataruTypography.cardHeadline())
                .foregroundStyle(palette.inkPrimary)
                .multilineTextAlignment(.center)

            Text(subtitleOverride ?? kind.defaultJapaneseSubtitle)
                .font(KataruTypography.bodyJapanese(baseSize: 13.5))
                .foregroundStyle(palette.inkSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .frame(maxWidth: 320)
        }
        .padding(.vertical, KataruSpacing.xl)
        .padding(.horizontal, KataruSpacing.lg)
    }

    private func accentColor(for kind: SumiEmptyIllustrationKind) -> Color {
        switch kind {
        case .emptyLibrary: return palette.vermilion
        case .emptySearch: return palette.indigo
        case .reviewsCompleted: return palette.evergreen
        case .oralStandby: return palette.vermilion
        }
    }

    private func drawOpenWahonBook(
        in context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        ink: Color,
        accent: Color
    ) {
        let w = radius * 1.45
        let h = radius * 0.92
        var book = Path()
        book.move(to: CGPoint(x: center.x, y: center.y - h * 0.42))
        book.addQuadCurve(
            to: CGPoint(x: center.x - w * 0.55, y: center.y - h * 0.36),
            control: CGPoint(x: center.x - w * 0.28, y: center.y - h * 0.55)
        )
        book.addLine(to: CGPoint(x: center.x - w * 0.55, y: center.y + h * 0.42))
        book.addQuadCurve(
            to: CGPoint(x: center.x, y: center.y + h * 0.36),
            control: CGPoint(x: center.x - w * 0.28, y: center.y + h * 0.25)
        )
        book.addQuadCurve(
            to: CGPoint(x: center.x + w * 0.55, y: center.y + h * 0.42),
            control: CGPoint(x: center.x + w * 0.28, y: center.y + h * 0.25)
        )
        book.addLine(to: CGPoint(x: center.x + w * 0.55, y: center.y - h * 0.36))
        book.addQuadCurve(
            to: CGPoint(x: center.x, y: center.y - h * 0.42),
            control: CGPoint(x: center.x + w * 0.28, y: center.y - h * 0.55)
        )
        book.move(to: CGPoint(x: center.x, y: center.y - h * 0.42))
        book.addLine(to: CGPoint(x: center.x, y: center.y + h * 0.36))
        context.stroke(book, with: .color(ink.opacity(0.68)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))

        // 朱色の栞紐
        var ribbon = Path()
        ribbon.move(to: CGPoint(x: center.x + w * 0.18, y: center.y - h * 0.44))
        ribbon.addLine(to: CGPoint(x: center.x + w * 0.18, y: center.y + h * 0.08))
        ribbon.addLine(to: CGPoint(x: center.x + w * 0.23, y: center.y))
        ribbon.addLine(to: CGPoint(x: center.x + w * 0.28, y: center.y + h * 0.08))
        ribbon.addLine(to: CGPoint(x: center.x + w * 0.28, y: center.y - h * 0.45))
        context.stroke(ribbon, with: .color(accent.opacity(0.85)), lineWidth: 1.4)
    }

    private func drawInkRipplesAndLens(
        in context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        ink: Color,
        accent: Color
    ) {
        for ring in 1...3 {
            let r = radius * 0.28 * CGFloat(ring)
            let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
            context.stroke(
                Path(ellipseIn: rect),
                with: .color(ring == 2 ? accent.opacity(0.55) : ink.opacity(0.32)),
                style: StrokeStyle(lineWidth: 1.3, dash: ring == 3 ? [4, 4] : [])
            )
        }
        var handle = Path()
        handle.move(to: CGPoint(x: center.x + radius * 0.42, y: center.y + radius * 0.42))
        handle.addLine(to: CGPoint(x: center.x + radius * 0.85, y: center.y + radius * 0.85))
        context.stroke(handle, with: .color(ink.opacity(0.65)), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
    }

    private func drawMoonAndMountainPeak(
        in context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        ink: Color,
        accent: Color
    ) {
        let moonR = radius * 0.22
        let moonCenter = CGPoint(x: center.x + radius * 0.34, y: center.y - radius * 0.32)
        context.fill(
            Path(ellipseIn: CGRect(x: moonCenter.x - moonR, y: moonCenter.y - moonR, width: moonR * 2, height: moonR * 2)),
            with: .color(accent.opacity(0.75))
        )

        var ridge = Path()
        ridge.move(to: CGPoint(x: center.x - radius * 0.92, y: center.y + radius * 0.55))
        ridge.addLine(to: CGPoint(x: center.x - radius * 0.24, y: center.y - radius * 0.08))
        ridge.addLine(to: CGPoint(x: center.x + radius * 0.14, y: center.y + radius * 0.24))
        ridge.addLine(to: CGPoint(x: center.x + radius * 0.52, y: center.y + radius * 0.02))
        ridge.addLine(to: CGPoint(x: center.x + radius * 0.94, y: center.y + radius * 0.55))
        context.stroke(ridge, with: .color(ink.opacity(0.62)), style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round))
    }

    private func drawInkSoundWaves(
        in context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        ink: Color,
        accent: Color
    ) {
        let heights: [CGFloat] = [0.22, 0.52, 0.88, 0.64, 0.95, 0.44, 0.28]
        let spacing: CGFloat = 9.5
        let startX = center.x - CGFloat(heights.count - 1) * spacing * 0.5
        for (idx, hRatio) in heights.enumerated() {
            let x = startX + CGFloat(idx) * spacing
            let halfH = radius * 0.55 * hRatio
            var bar = Path()
            bar.move(to: CGPoint(x: x, y: center.y - halfH))
            bar.addLine(to: CGPoint(x: x, y: center.y + halfH))
            let color = (idx == 2 || idx == 4) ? accent.opacity(0.85) : ink.opacity(0.50)
            context.stroke(bar, with: .color(color), style: StrokeStyle(lineWidth: 3.0, lineCap: .round))
        }
    }
}

/// 【职责说明】：手写毛笔感水平分割线（和本罫線），替代系统死板 1px 灰线。
/// 【设计模式】：装饰绘图组件。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct WashiKeisenDivider: View {
    @Environment(\.kataruPalette) private var palette
    private let accentDot: Bool

    /// 【业务意图】：初始化和纸罫线分割线组件，可选在中央镶嵌朱印装饰圆点形成视觉呼吸节点。
    /// 【边界条件】：`accentDot` 默认为 `false`，保持低调分割线外观。
    /// 【副作用说明】：无副作用。
    public init(accentDot: Bool = false) {
        self.accentDot = accentDot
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
                        palette.hairline.opacity(0.15),
                        palette.hairline,
                        palette.hairline.opacity(0.15)
                    ]),
                    startPoint: .zero,
                    endPoint: CGPoint(x: size.width, y: 0)
                ),
                lineWidth: 1.0
            )
            if accentDot {
                let cx = size.width * 0.5
                let r: CGFloat = 2.5
                context.fill(
                    Path(ellipseIn: CGRect(x: cx - r, y: midY - r, width: r * 2, height: r * 2)),
                    with: .color(palette.vermilion.opacity(0.65))
                )
            }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }
}

/// 【职责说明】：学科主题合集顶部艺术封面横幅（组合程序化几何画布、学科徽标与掌握进度带）。
/// 【设计模式】：组合展示组件 (Composite Banner)。
/// 【设计原则】：遵循单一职责原则(SRP)与双模式色彩一致性原则。
public struct WashiDeckCoverBannerView: View {
    @Environment(\.kataruPalette) private var palette
    private let deck: StudyDeck
    private let conceptCount: Int
    private let masteredCount: Int
    private let dueCount: Int

    /// 初始化学科主题封面横幅。
    ///
    /// 【业务意图】：在书斋主题卡片和学科详情页首部展现浓郁日系专著美学与即时进度汇总。
    /// 【边界条件】：`conceptCount <= 0` 时安全显示 0 进度，不发生除零异常。
    /// 【副作用说明】：纯视图渲染。
    public init(
        deck: StudyDeck,
        conceptCount: Int,
        masteredCount: Int,
        dueCount: Int
    ) {
        self.deck = deck
        self.conceptCount = max(0, conceptCount)
        self.masteredCount = max(0, masteredCount)
        self.dueCount = max(0, dueCount)
    }

    public var body: some View {
        let disciplineAccent = palette.color(for: deck.discipline)
        ZStack(alignment: .bottomLeading) {
            DisciplineGeometricCoverView(discipline: deck.discipline, coverSeed: deck.coverSeed)
                .frame(height: 88)
                .clipped()

            LinearGradient(
                colors: [
                    palette.surface.opacity(0.05),
                    palette.surface.opacity(0.84),
                    palette.surface
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: KataruSpacing.xs) {
                    Label(deck.discipline.shortJapaneseTitle, systemImage: deck.discipline.symbolName)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(disciplineAccent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(
                            Capsule(style: .continuous)
                                .fill(disciplineAccent.opacity(palette.isDark ? 0.22 : 0.12))
                        )

                    Spacer()

                    if dueCount > 0 {
                        Text("要復習 \(dueCount)")
                            .font(KataruTypography.monoMetric(size: 11))
                            .foregroundStyle(palette.vermilion)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(palette.surfaceElevated)
                                    .overlay(
                                        Capsule(style: .continuous)
                                            .strokeBorder(palette.vermilion.opacity(0.4), lineWidth: 0.8)
                                    )
                            )
                    }
                }

                Text(deck.title)
                    .font(KataruTypography.editorialTitle(scale: 0.86))
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(1)

                HStack(spacing: KataruSpacing.sm) {
                    Text(deck.subtitle)
                        .font(.system(size: 11.5, weight: .regular))
                        .foregroundStyle(palette.inkSecondary)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text("\(masteredCount)/\(conceptCount) 達人")
                        .font(KataruTypography.monoMetric(size: 11))
                        .foregroundStyle(palette.evergreen)
                }
            }
            .padding(10)
        }
        .clipShape(RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 1.0)
        )
    }
}

/// 【职责说明】：模仿日本古典版画蔵書票与学習鑑定書风格的学习成就印鉴卡片（可用于导出分享与每周复盘小结）。
/// 【设计模式】：装饰画布展示卡片 (Certificate Canvas View)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct WashiWeeklySealCertificateCard: View {
    @Environment(\.kataruPalette) private var palette
    private let learnerName: String
    private let streakDays: Int
    private let totalReviewsCount: Int
    private let masteredL3Count: Int
    private let totalConceptCount: Int
    private let issuedDate: Date

    /// 【业务意图】：初始化每周学习印鉴证书卡片，用于展示连续学习天数、L3 掌握数与手写风朱印日期章。
    /// 【边界条件】：统计数字为 0 时仍完整展示证书框体与默认印鉴。
    /// 【副作用说明】：纯视图结构体构造，无持久化或网络副作用。
    public init(
        learnerName: String,
        streakDays: Int,
        totalReviewsCount: Int,
        masteredL3Count: Int,
        totalConceptCount: Int,
        issuedDate: Date = Date()
    ) {
        self.learnerName = learnerName
        self.streakDays = max(0, streakDays)
        self.totalReviewsCount = max(0, totalReviewsCount)
        self.masteredL3Count = max(0, masteredL3Count)
        self.totalConceptCount = max(1, totalConceptCount)
        self.issuedDate = issuedDate
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("語るノート・探究記録票")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.vermilion)
                    Text("\(learnerName)の因果習得報告")
                        .font(KataruTypography.editorialTitle(scale: 0.90))
                        .foregroundStyle(palette.inkPrimary)
                    Text(JapaneseFormatters.fullDateWithWeekday(issuedDate))
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(palette.inkTertiary)
                }
                Spacer()
                HankoSealCanvasView(character: "精進", tintColor: palette.vermilion, seed: 808, isFilledSeal: true, size: 42)
                    .rotationEffect(.degrees(-4))
            }

            WashiKeisenDivider(accentDot: true)

            HStack(spacing: KataruSpacing.sm) {
                certificateMetric(title: "連続日数", value: "\(streakDays)日", accent: palette.ochre)
                certificateMetric(title: "累計復習", value: "\(totalReviewsCount)回", accent: palette.indigo)
                certificateMetric(title: "L3達人", value: "\(masteredL3Count)/\(totalConceptCount)", accent: palette.color(for: .l3TransferMastery))
            }
        }
        .padding(KataruSpacing.md)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                    .fill(palette.surfaceElevated)
                WashiFiberCanvas(seed: 512, intensity: 0.95)
                    .clipShape(RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous))
            }
            .overlay(
                RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                    .strokeBorder(palette.hairline, lineWidth: 1.2)
            )
            .overlay(
                RoundedRectangle(cornerRadius: KataruRadius.card - 4, style: .continuous)
                    .strokeBorder(palette.vermilion.opacity(0.22), lineWidth: 0.7)
                    .padding(4)
            )
        )
    }

    private func certificateMetric(title: String, value: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(palette.inkSecondary)
            Text(value)
                .font(KataruTypography.monoMetric(size: 16))
                .foregroundStyle(accent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(KataruSpacing.xs)
        .background(
            RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                .fill(palette.sunken)
        )
    }
}

/// 【职责说明】：使用 SwiftUI `Canvas` 绘制 60 秒费曼口述讲解声学振幅波形图及犹豫停顿（間・詰まり）朱印标尺。
/// 【设计模式】：声学波形画布组件 (Waveform Canvas)。
/// 【设计原则】：遵循单一职责原则(SRP)与明暗双模颜色规范。
public struct WashiAcousticWaveformCanvas: View {
    @Environment(\.kataruPalette) private var palette
    private let samples: [Double]
    private let hesitationMarkers: [OralHesitationMarker]
    private let durationSeconds: Double
    private let playbackProgress: Double?

    /// 初始化口述讲解波形画布。
    ///
    /// 【业务意图】：在口述记录卡和 60 秒回放界面直观显示说话节奏与卡壳停顿位置。
    /// 【边界条件】：空采样数组安全绘制平滑静音底线；`durationSeconds` 钳制至少 1 秒防除零。
    /// 【副作用说明】：纯视图绘制。
    public init(
        samples: [Double],
        hesitationMarkers: [OralHesitationMarker] = [],
        durationSeconds: Double = 60.0,
        playbackProgress: Double? = nil
    ) {
        self.samples = samples
        self.hesitationMarkers = hesitationMarkers
        self.durationSeconds = max(1.0, durationSeconds)
        self.playbackProgress = playbackProgress
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Canvas { context, size in
                let midY = size.height * 0.5
                let maxBarHalfHeight = max(6, size.height * 0.42)

                // 中央基准墨线
                var baseline = Path()
                baseline.move(to: CGPoint(x: 0, y: midY))
                baseline.addLine(to: CGPoint(x: size.width, y: midY))
                context.stroke(baseline, with: .color(palette.hairline), lineWidth: 0.8)

                // 先绘制停顿（詰まり）区间朱印浅底帯
                for marker in hesitationMarkers {
                    let centerRatio = CGFloat(min(1.0, max(0.0, marker.secondOffset / durationSeconds)))
                    let halfWidthRatio = CGFloat(max(0.015, (marker.durationSeconds / durationSeconds) * 0.5))
                    let x = max(0, (centerRatio - halfWidthRatio) * size.width)
                    let w = min(size.width - x, halfWidthRatio * 2 * size.width)
                    let bandRect = CGRect(x: x, y: 2, width: max(4, w), height: size.height - 4)
                    context.fill(
                        Path(roundedRect: bandRect, cornerRadius: 3),
                        with: .color(palette.vermilionSoft)
                    )
                }

                // 绘制归一化振幅对称竖条
                let count = max(1, samples.count)
                let slotWidth = size.width / CGFloat(count)
                let barWidth = max(2.0, slotWidth * 0.58)
                let playheadX = playbackProgress.map { CGFloat(min(1.0, max(0.0, $0))) * size.width }

                for (index, amp) in samples.enumerated() {
                    let clamped = min(1.0, max(0.06, amp))
                    let barHalfH = max(2.0, CGFloat(clamped) * maxBarHalfHeight)
                    let x = CGFloat(index) * slotWidth + (slotWidth - barWidth) * 0.5
                    let rect = CGRect(x: x, y: midY - barHalfH, width: barWidth, height: barHalfH * 2)

                    let isPlayed = playheadX.map { x <= $0 } ?? false
                    let isDip = clamped < 0.22
                    let barColor: Color = {
                        if isDip { return palette.ochre }
                        if isPlayed { return palette.vermilion }
                        return palette.indigo.opacity(palette.isDark ? 0.82 : 0.72)
                    }()

                    context.fill(Path(roundedRect: rect, cornerRadius: barWidth * 0.5), with: .color(barColor))
                }

                // 若存在播放进度则绘制垂直指示游标
                if let playheadX {
                    var needle = Path()
                    needle.move(to: CGPoint(x: playheadX, y: 0))
                    needle.addLine(to: CGPoint(x: playheadX, y: size.height))
                    context.stroke(needle, with: .color(palette.vermilion), lineWidth: 1.5)
                }
            }
            .frame(height: 62)

            HStack {
                Text("00:00")
                Spacer()
                if !hesitationMarkers.isEmpty {
                    Label("淀み・間 \(hesitationMarkers.count)箇所", systemImage: "pause.circle.fill")
                        .foregroundStyle(palette.ochre)
                }
                Spacer()
                Text(JapaneseFormatters.timerString(seconds: Int(durationSeconds.rounded())))
            }
            .font(KataruTypography.monoMetric(size: 10.5))
            .foregroundStyle(palette.inkTertiary)
        }
        .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.sm)
    }
}

/// 【职责说明】：使用 SwiftUI `Canvas` 绘制 4 周（28天）日语墨色浓淡复习热力图格子。
/// 【设计模式】：热力图画布组件 (Heatmap Canvas)。
/// 【设计原则】：遵循单一职责原则(SRP)与等宽数值可读性原则。
public struct Washi28DayHeatmapCanvas: View {
    @Environment(\.kataruPalette) private var palette
    /// 长度为 28 的每日复习次数数组（下标 0 为 27 天前，下标 27 为今日）。
    private let dailyCounts: [Int]
    private let weekdayLabels: [String] = ["月", "火", "水", "木", "金", "土", "日"]

    /// 初始化 28 天学习热力图。
    ///
    /// 【业务意图】：在复盘洞察看板中以墨色深浅直观呈现连续学习韵律。
    /// 【边界条件】：若传入不足或超过 28 项，自动左补零或截取最近 28 天，绝对不越界。
    /// 【副作用说明】：纯视图绘制。
    public init(dailyCounts: [Int]) {
        if dailyCounts.count >= 28 {
            self.dailyCounts = Array(dailyCounts.suffix(28))
        } else {
            self.dailyCounts = Array(repeating: 0, count: 28 - dailyCounts.count) + dailyCounts
        }
    }

    public var body: some View {
        let maxCount = max(1, dailyCounts.max() ?? 1)

        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack {
                Text("過去28日間の語り密度")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                HStack(spacing: 4) {
                    Text("少")
                        .font(.system(size: 10))
                        .foregroundStyle(palette.inkTertiary)
                    ForEach(0..<4, id: \.self) { level in
                        RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                            .fill(cellColor(intensity: Double(level) / 3.0, isToday: false))
                            .frame(width: 10, height: 10)
                    }
                    Text("多")
                        .font(.system(size: 10))
                        .foregroundStyle(palette.inkTertiary)
                }
            }

            HStack(spacing: 6) {
                ForEach(0..<7, id: \.self) { col in
                    Text(weekdayLabels[col])
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(palette.inkTertiary)
                        .frame(maxWidth: .infinity)
                }
            }

            Canvas { context, size in
                let cols = 7
                let rows = 4
                let gap: CGFloat = 6
                let cellW = max(8, (size.width - gap * CGFloat(cols - 1)) / CGFloat(cols))
                let cellH = max(8, (size.height - gap * CGFloat(rows - 1)) / CGFloat(rows))

                for index in 0..<28 {
                    let row = index / cols
                    let col = index % cols
                    let x = CGFloat(col) * (cellW + gap)
                    let y = CGFloat(row) * (cellH + gap)
                    let count = max(0, dailyCounts[index])
                    let intensity = count == 0 ? 0.0 : min(1.0, max(0.25, Double(count) / Double(maxCount)))
                    let isToday = (index == 27)

                    let rect = CGRect(x: x, y: y, width: cellW, height: cellH)
                    let path = Path(roundedRect: rect, cornerRadius: 5)
                    context.fill(path, with: .color(cellColor(intensity: intensity, isToday: isToday)))

                    if isToday {
                        context.stroke(path, with: .color(palette.vermilion), lineWidth: 1.5)
                    } else if count == 0 {
                        context.stroke(path, with: .color(palette.hairline.opacity(0.6)), lineWidth: 0.7)
                    }
                }
            }
            .frame(height: 112)
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
    }

    private func cellColor(intensity: Double, isToday: Bool) -> Color {
        if intensity <= 0.01 {
            return palette.sunken
        }
        let base = isToday ? palette.vermilion : palette.evergreen
        return base.opacity(palette.isDark ? (0.28 + intensity * 0.65) : (0.22 + intensity * 0.72))
    }
}
