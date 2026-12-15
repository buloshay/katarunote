import SwiftUI

/// 【职责说明】：纸墨卡片容器的视觉层级变体枚举。
/// 【设计模式】：外观配置枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum SumiCardElevation: Sendable {
    /// 常规主工作区纸面卡片（`palette.surface` + 1px `hairline` 描边）。
    case standard
    /// 悬浮或高优先级检查卡片（`palette.surfaceElevated` + 强化阴影与描边）。
    case elevated
    /// 带有学科/掌握度语义色左缘或边框的焦点卡片。
    case accented(Color)
}

/// 【职责说明】：纸墨卡片装饰器（Decorator），为任意容器注入明暗自适应的和纸表面、精密描边与柔和纸面投射阴影。
/// 【设计模式】：装饰器模式 (Decorator / SwiftUI `ViewModifier`)。
/// 【设计原则】：遵循开闭原则(OCP)与依赖倒置原则(DIP)，所有材质与描边颜色完全读自 `KataruPalette`，彻底消除系统灰白分组底色。
public struct SumiCardModifier: ViewModifier {
    @Environment(\.kataruPalette) private var palette
    private let elevation: SumiCardElevation
    private let cornerRadius: CGFloat
    private let padding: CGFloat?
    private let isSelected: Bool

    /// 初始化纸墨卡片装饰器。
    ///
    /// 【业务意图】：统一书斋卡片、三眼诊断报告、苏格拉底追问卡与比喻实验室的精致纸墨边界感。
    /// 【边界条件】：在 Dark Mode 下增强描边对比与边缘微光，防止黑底卡片融成一团。
    /// 【副作用说明】：仅影响视图布局与绘制修饰，无业务副作用。
    public init(
        elevation: SumiCardElevation = .standard,
        cornerRadius: CGFloat = KataruRadius.card,
        padding: CGFloat? = KataruSpacing.md,
        isSelected: Bool = false
    ) {
        self.elevation = elevation
        self.cornerRadius = cornerRadius
        self.padding = padding
        self.isSelected = isSelected
    }

    /// 【业务意图】：为任意基础视图包装 paper-and-ink 纸墨卡片表面、发丝描边与柔和落影。
    /// 【边界条件】：当 `elevation == .sunken` 时压低阴影半径并用凹槽底色，选中状态自动加粗高亮描边。
    /// 【副作用说明】：仅生成 SwiftUI 修饰后视图层级，无状态变异。
    public func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let backgroundColor: Color = switch elevation {
        case .standard: palette.surface
        case .elevated: palette.surfaceElevated
        case .accented: palette.surface
        }
        let borderColor: Color = {
            if isSelected {
                return palette.vermilion.opacity(palette.isDark ? 0.85 : 0.78)
            }
            switch elevation {
            case .standard:
                return palette.hairline
            case .elevated:
                return palette.hairline.opacity(palette.isDark ? 1.0 : 0.9)
            case .accented(let color):
                return color.opacity(palette.isDark ? 0.55 : 0.42)
            }
        }()

        let lineWidth: CGFloat = isSelected ? 1.5 : 1.0

        Group {
            if let padding {
                content.padding(padding)
            } else {
                content
            }
        }
        .background(
            shape.fill(backgroundColor)
                .overlay(
                    shape.strokeBorder(borderColor, lineWidth: lineWidth)
                )
        )
        .shadow(
            color: palette.shadowColor.opacity(shadowOpacity),
            radius: shadowRadius,
            x: 0,
            y: shadowYOffset
        )
    }

    private var shadowOpacity: Double {
        switch elevation {
        case .standard: return palette.isDark ? 0.65 : 0.75
        case .elevated: return palette.isDark ? 0.90 : 1.0
        case .accented: return palette.isDark ? 0.70 : 0.85
        }
    }

    private var shadowRadius: CGFloat {
        switch elevation {
        case .standard: return palette.isDark ? 8 : 6
        case .elevated: return palette.isDark ? 16 : 14
        case .accented: return palette.isDark ? 10 : 8
        }
    }

    private var shadowYOffset: CGFloat {
        switch elevation {
        case .standard: return 2
        case .elevated: return 6
        case .accented: return 3
        }
    }
}

/// 【职责说明】：越前和纸 / 深夜松烟墨全屏底纹背景装饰器。
/// 【设计模式】：装饰器模式 (Decorator)。
/// 【设计原则】：遵循单一职责原则(SRP)与双模式适配原则。
public struct WashiCanvasBackgroundModifier: ViewModifier {
    @Environment(\.kataruPalette) private var palette
    private let showPaperGrain: Bool
    private let grainSeed: Int
    private let grainIntensity: Double

    /// 初始化和纸背景装饰器。
    ///
    /// 【业务意图】：为所有页面铺设温和护眼的昼夜纸墨主背景与可选程序化和纸纤维纹理。
    /// 【边界条件】：默认自动填充安全区外边缘（`.ignoresSafeArea()`）。
    /// 【副作用说明】：纯视图背景绘制。
    public init(
        showPaperGrain: Bool = true,
        grainSeed: Int = 108,
        grainIntensity: Double = 0.85
    ) {
        self.showPaperGrain = showPaperGrain
        self.grainSeed = grainSeed
        self.grainIntensity = grainIntensity
    }

    /// 【业务意图】：铺设适配和纸昼光与墨黑书斋双模调色板的主背景与可选楮纤维肌理底纹。
    /// 【边界条件】：当 `showPaperGrain == false` 时仅填充纯色和纸画布并跳过 GPU/Canvas 纤维绘制。
    /// 【副作用说明】：无数据或持久化副作用。
    public func body(content: Content) -> some View {
        ZStack {
            palette.canvas
                .ignoresSafeArea()

            if showPaperGrain {
                WashiFiberCanvas(seed: grainSeed, intensity: grainIntensity)
                    .ignoresSafeArea()
            }

            content
        }
    }
}

/// 【职责说明】：焦点光晕与盲点脉冲警示装饰器（用于图谱选中节点、高危认知漏洞卡与活跃口述卡片）。
/// 【设计模式】：装饰器模式 (Decorator)。
/// 【设计原则】：遵循单一职责原则(SRP)与动态无障碍降级（自动考虑颜色对比度）。
public struct FocusHaloModifier: ViewModifier {
    @Environment(\.kataruPalette) private var palette
    private let isActive: Bool
    private let accentColor: Color?
    private let cornerRadius: CGFloat
    private let pulse: Bool
    @State private var pulsePhase: Bool = false

    /// 初始化焦点光晕装饰器。
    ///
    /// 【业务意图】：以克制的日系光晕与脉冲呼吸环标识当前焦距对象或存在因果断层的节点。
    /// 【边界条件】：`isActive == false` 时仅透传原视图，不触发多余动画定时器。
    /// 【副作用说明】：`pulse == true && isActive == true` 时启用循环缓动动画。
    public init(
        isActive: Bool,
        accentColor: Color? = nil,
        cornerRadius: CGFloat = KataruRadius.card,
        pulse: Bool = false
    ) {
        self.isActive = isActive
        self.accentColor = accentColor
        self.cornerRadius = cornerRadius
        self.pulse = pulse
    }

    /// 【业务意图】：根据焦点或漏洞激活状态为卡片外缘叠加语义辉光及可选轻量呼吸脉冲动画。
    /// 【边界条件】：`isActive == false` 时仅保留零透明度零宽度透明边，防止布局尺寸跳变；`accentColor` 为空回退朱砂色。
    /// 【副作用说明】：开启 `pulse` 时触发循环重复动画，依赖 `isActive` 生命周期管理。
    public func body(content: Content) -> some View {
        let glowColor = accentColor ?? palette.vermilion
        let shape = RoundedRectangle(cornerRadius: cornerRadius + 3, style: .continuous)

        content
            .overlay {
                if isActive {
                    shape
                        .strokeBorder(
                            glowColor.opacity(pulse ? (pulsePhase ? 0.78 : 0.25) : 0.68),
                            lineWidth: pulse ? (pulsePhase ? 2.4 : 1.2) : 2.0
                        )
                        .padding(-3)
                        .shadow(
                            color: glowColor.opacity(palette.isDark ? 0.42 : 0.22),
                            radius: pulse && pulsePhase ? 12 : 7
                        )
                        .allowsHitTesting(false)
                }
            }
            .onAppear {
                updatePulseAnimation()
            }
            .onChange(of: isActive) { _, _ in
                updatePulseAnimation()
            }
            .onChange(of: pulse) { _, _ in
                updatePulseAnimation()
            }
    }

    private func updatePulseAnimation() {
        if isActive && pulse {
            withAnimation(.easeInOut(duration: 1.35).repeatForever(autoreverses: true)) {
                pulsePhase = true
            }
        } else {
            pulsePhase = false
        }
    }
}

/// 【职责说明】：具备弹性阻尼压缩与触觉联动回调的拟物按压按钮样式（Tactile Press Style）。
/// 【设计模式】：策略样式装饰器 (ButtonStyle Strategy)。
/// 【设计原则】：遵循单一职责原则(SRP)与反同质化微交互红线。
public struct TactilePressButtonStyle: ButtonStyle {
    private let pressedScale: CGFloat
    private let pressedOpacity: Double
    private let onPressDown: (@MainActor () -> Void)?

    /// 初始化弹性触感按钮样式。
    ///
    /// 【业务意图】：消除扁平系统按钮的僵硬点击感，按压瞬间产生清晰阻尼缩放并可选激发微震动。
    /// 【边界条件】：`pressedScale` 钳制在 `0.88 ... 1.0` 之间。
    /// 【副作用说明】：按压状态由 `false` 变为 `true` 时触发一次 `onPressDown`。
    public init(
        pressedScale: CGFloat = 0.965,
        pressedOpacity: Double = 0.90,
        onPressDown: (@MainActor () -> Void)? = nil
    ) {
        self.pressedScale = min(1.0, max(0.88, pressedScale))
        self.pressedOpacity = min(1.0, max(0.5, pressedOpacity))
        self.onPressDown = onPressDown
    }

    /// 【业务意图】：渲染按压弹性缩放、透明度收敛与按下瞬时触觉回调反馈。
    /// 【边界条件】：仅在 `isPressed` 从 `false` 跃迁为 `true` 时触发一次 `onPressDown`，防止重复震动。
    /// 【副作用说明】：按压瞬间可能执行外部传入的 `onPressDown` 闭包含触觉或音效反馈。
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1.0)
            .opacity(configuration.isPressed ? pressedOpacity : 1.0)
            .animation(KataruMotion.snappySpring, value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { oldValue, newValue in
                if !oldValue && newValue {
                    onPressDown?()
                }
            }
    }
}

/// 【职责说明】：Bear 风格階層 `#タグ` 与语义标签胶囊装饰器。
/// 【设计模式】：装饰器模式 (Decorator)。
/// 【设计原则】：遵循单一职责原则(SRP)与跨主题颜色一致原则。
public struct RubyTagChipModifier: ViewModifier {
    @Environment(\.kataruPalette) private var palette
    private let toneColor: Color?
    private let isSelected: Bool

    /// 初始化标签胶囊装饰器。
    ///
    /// 【业务意图】：将平铺标签或层级路径呈现为可点击、边界清晰的紙墨胶囊。
    /// 【边界条件】：`toneColor == nil` 时默认采用 `palette.indigo`。
    /// 【副作用说明】：仅影响外观。
    public init(toneColor: Color? = nil, isSelected: Bool = false) {
        self.toneColor = toneColor
        self.isSelected = isSelected
    }

    /// 【业务意图】：将平铺或层级标签渲染为圆角纸墨胶囊，在选中与未选中态均维持清晰对比。
    /// 【边界条件】：`toneColor == nil` 时默认使用调色板靛蓝色 `palette.indigo`。
    /// 【副作用说明】：纯视图修饰，无副作用。
    public func body(content: Content) -> some View {
        let baseColor = toneColor ?? palette.indigo
        let fillColor = isSelected
            ? baseColor.opacity(palette.isDark ? 0.28 : 0.16)
            : palette.sunken.opacity(palette.isDark ? 0.95 : 0.82)
        let textColor = isSelected ? baseColor : palette.inkSecondary
        let borderColor = isSelected ? baseColor.opacity(0.65) : palette.hairline

        content
            .font(KataruTypography.tagBadge())
            .foregroundStyle(textColor)
            .padding(.horizontal, KataruSpacing.sm)
            .padding(.vertical, 5)
            .background(
                Capsule(style: .continuous)
                    .fill(fillColor)
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(borderColor, lineWidth: isSelected ? 1.2 : 0.8)
                    )
            )
    }
}

/// 【职责说明】：内凹紙槽（Sunken Well）容器装饰器，专用于搜索槽、引文摘录底托与统计明细内嵌区。
/// 【设计模式】：装饰器模式 (Decorator)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SunkenWellModifier: ViewModifier {
    @Environment(\.kataruPalette) private var palette
    private let cornerRadius: CGFloat
    private let padding: CGFloat

    /// 【业务意图】：初始化内凹纸槽容器装饰器，指定圆角半径与内边距。
    /// 【边界条件】：默认采用 `KataruRadius.well` 与 `KataruSpacing.sm`。
    /// 【副作用说明】：纯值修饰器构造，无副作用。
    public init(cornerRadius: CGFloat = KataruRadius.well, padding: CGFloat = KataruSpacing.sm) {
        self.cornerRadius = cornerRadius
        self.padding = padding
    }

    /// 【业务意图】：为内容套上内凹纸槽 `palette.sunken` 底托及细腻发丝边框。
    /// 【边界条件】：内边距与圆角完全由初始化参数驱动。
    /// 【副作用说明】：纯视图修饰，无副作用。
    public func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .padding(padding)
            .background(
                shape.fill(palette.sunken)
                    .overlay(
                        shape.strokeBorder(palette.hairline.opacity(0.85), lineWidth: 0.9)
                    )
            )
    }
}

/// 【职责说明】：和本批注引文装饰器（Editorial Callout），在左侧绘制语义竖线标尺（因果・反例・比喻・警示）。
/// 【设计模式】：装饰器模式 (Decorator)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct EditorialCalloutModifier: ViewModifier {
    @Environment(\.kataruPalette) private var palette
    private let accentColor: Color?

    /// 【业务意图】：初始化和本批注引文竖线装饰器，可指定语义竖线高亮色。
    /// 【边界条件】：`accentColor == nil` 时在 `body` 内回退为 `palette.indigo`。
    /// 【副作用说明】：纯值修饰器构造，无副作用。
    public init(accentColor: Color? = nil) {
        self.accentColor = accentColor
    }

    /// 【业务意图】：在内容左侧绘制 3.5pt 语义竖线标尺与淡色阅读底纹，突出原典引文、因果或反例。
    /// 【边界条件】：横向填满父容器可用宽度并左对齐，自适应昼夜透明度差异。
    /// 【副作用说明】：纯视图修饰，无副作用。
    public func body(content: Content) -> some View {
        let barColor = accentColor ?? palette.indigo
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, KataruSpacing.xs)
            .padding(.trailing, KataruSpacing.sm)
            .padding(.leading, KataruSpacing.md + 2)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                    .fill(barColor.opacity(palette.isDark ? 0.11 : 0.06))
                    .overlay(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(barColor)
                            .frame(width: 3.5)
                            .padding(.vertical, 6)
                            .padding(.leading, 6)
                    }
            )
    }
}

/// 【职责说明】：L3 达人印章角标叠加装饰器（Vernier Seal），在右上角或右下角叠加微型朱印落款。
/// 【设计模式】：装饰器模式 (Decorator)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct VernierSealOverlayModifier: ViewModifier {
    private let mastery: MasteryLevel
    private let alignment: Alignment

    /// 【业务意图】：初始化 L3 达人朱印角标叠加装饰器，指定掌握等级与落印对齐锚点。
    /// 【边界条件】：仅当 `mastery == .l3TransferMastery` 时在 `body` 中渲染朱印，其它等级零遮挡直通。
    /// 【副作用说明】：纯值修饰器构造，无副作用。
    public init(mastery: MasteryLevel, alignment: Alignment = .topTrailing) {
        self.mastery = mastery
        self.alignment = alignment
    }

    /// 【业务意图】：在达人态卡片指定角落叠加微倾 6° 的「達」字手写风朱印，关闭命中测试以免遮挡交互。
    /// 【边界条件】：未达 L3 掌握态时不叠加任何可见角标。
    /// 【副作用说明】：纯视图修饰，无副作用。
    public func body(content: Content) -> some View {
        content.overlay(alignment: alignment) {
            if mastery == .l3TransferMastery {
                HankoSealCanvasView(character: "達", isFilledSeal: true, size: 26)
                    .rotationEffect(.degrees(-6))
                    .padding(KataruSpacing.xs)
                    .allowsHitTesting(false)
            }
        }
    }
}

// MARK: - SwiftUI View 便捷装饰器扩展

public extension View {
    /// 【业务意图】：应用 paper-and-ink 纸墨卡片表面、描边与投影装饰。
    /// 【边界条件】：`padding` 传 `nil` 时不附加统一内边距，便于内部多段铺满边缘设计。
    /// 【副作用说明】：纯视图修饰包装，无副作用。
    func sumiCard(
        elevation: SumiCardElevation = .standard,
        cornerRadius: CGFloat = KataruRadius.card,
        padding: CGFloat? = KataruSpacing.md,
        isSelected: Bool = false
    ) -> some View {
        modifier(
            SumiCardModifier(
                elevation: elevation,
                cornerRadius: cornerRadius,
                padding: padding,
                isSelected: isSelected
            )
        )
    }

    /// 【业务意图】：铺设明暗双模和纸主背景及楮纤维底纹。
    /// 【边界条件】：`grainSeed` 用于保证每次重绘纹理稳定，`showPaperGrain == false` 时退化为纯色背景。
    /// 【副作用说明】：纯视图修饰包装，无副作用。
    func washiCanvasBackground(
        showPaperGrain: Bool = true,
        grainSeed: Int = 108,
        grainIntensity: Double = 0.85
    ) -> some View {
        modifier(
            WashiCanvasBackgroundModifier(
                showPaperGrain: showPaperGrain,
                grainSeed: grainSeed,
                grainIntensity: grainIntensity
            )
        )
    }

    /// 【业务意图】：为焦点或存在漏洞的卡片叠加语义光晕与可选脉冲呼吸边框。
    /// 【边界条件】：`isActive == false` 时维持零视觉高亮且不改变卡片占宽。
    /// 【副作用说明】：纯视图修饰包装，开启 `pulse` 时触发周期性柔和呼吸动画。
    func focusHalo(
        isActive: Bool,
        accentColor: Color? = nil,
        cornerRadius: CGFloat = KataruRadius.card,
        pulse: Bool = false
    ) -> some View {
        modifier(
            FocusHaloModifier(
                isActive: isActive,
                accentColor: accentColor,
                cornerRadius: cornerRadius,
                pulse: pulse
            )
        )
    }

    /// 【业务意图】：将标签文本渲染为 Bear 风格纸墨胶囊。
    /// 【边界条件】：`toneColor` 省略时采用调色板靛蓝，`isSelected` 控制高亮边框与底纹深度。
    /// 【副作用说明】：纯视图修饰包装，无副作用。
    func rubyTagChip(toneColor: Color? = nil, isSelected: Bool = false) -> some View {
        modifier(RubyTagChipModifier(toneColor: toneColor, isSelected: isSelected))
    }

    /// 【业务意图】：应用内凹纸槽底托样式。
    /// 【边界条件】：默认使用 `KataruRadius.well` 与 `KataruSpacing.sm`。
    /// 【副作用说明】：纯视图修饰包装，无副作用。
    func sunkenWell(cornerRadius: CGFloat = KataruRadius.well, padding: CGFloat = KataruSpacing.sm) -> some View {
        modifier(SunkenWellModifier(cornerRadius: cornerRadius, padding: padding))
    }

    /// 【业务意图】：应用和本引文/批注竖线装饰样式。
    /// 【边界条件】：`accentColor` 为空时默认使用调色板靛蓝竖线。
    /// 【副作用说明】：纯视图修饰包装，无副作用。
    func editorialCallout(accentColor: Color? = nil) -> some View {
        modifier(EditorialCalloutModifier(accentColor: accentColor))
    }

    /// 【业务意图】：在达到 L3 掌握度时自动叠加达人朱印角标。
    /// 【边界条件】：L0–L2 阶段保持原视图清洁无遮挡，仅 L3 落印。
    /// 【副作用说明】：纯视图修饰包装，无副作用。
    func vernierMasterySeal(_ mastery: MasteryLevel, alignment: Alignment = .topTrailing) -> some View {
        modifier(VernierSealOverlayModifier(mastery: mastery, alignment: alignment))
    }

    /// 【业务意图】：在卡片左侧叠加大和和本「四つ目綴じ」装帧线装饰，增强原典文献阅读识别度。
    /// 【边界条件】：装帧线自动贴合卡片动态高度；`accentColor` 为空时采用淡朱砂丝线。
    /// 【副作用说明】：纯视图修饰包装，无副作用。
    func wahonBindingSpine(accentColor: Color? = nil) -> some View {
        modifier(WahonBindingSpineModifier(accentColor: accentColor))
    }
}

/// 【职责说明】：日本传统和本「四つ目綴じ（四孔线装）」左侧装帧脊饰装饰器，用于文献阅读与抜粋卡增强辨识度。
/// 【设计模式】：装饰器模式 (Decorator)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct WahonBindingSpineModifier: ViewModifier {
    @Environment(\.kataruPalette) private var palette
    private let accentColor: Color?

    /// 【业务意图】：初始化大和和本「四つ目綴じ」左侧装帧脊饰装饰器，可选传入丝线强调色。
    /// 【边界条件】：`accentColor == nil` 时在 `body` 内回退 `palette.vermilion.opacity(0.65)`。
    /// 【副作用说明】：纯值修饰器构造，无副作用。
    public init(accentColor: Color? = nil) {
        self.accentColor = accentColor
    }

    /// 【业务意图】：使用 Canvas 绘制传统四孔双段丝线与孔眼节点，并在左侧预留 18pt 阅读装帧区。
    /// 【边界条件】：根据卡片实时高度比例布局 4 处孔位（0.18 / 0.39 / 0.61 / 0.82），高度过矮时仍保证最低线段长度。
    /// 【副作用说明】：纯 Canvas 绘制，无状态变更。
    public func body(content: Content) -> some View {
        let threadColor = accentColor ?? palette.vermilion.opacity(0.65)
        content
            .padding(.leading, 18)
            .overlay(alignment: .leading) {
                Canvas { context, size in
                    let spineX: CGFloat = 10
                    var verticalGuide = Path()
                    verticalGuide.move(to: CGPoint(x: spineX + 4, y: 8))
                    verticalGuide.addLine(to: CGPoint(x: spineX + 4, y: max(12, size.height - 8)))
                    context.stroke(verticalGuide, with: .color(palette.hairline), lineWidth: 0.8)

                    let stitchPositions: [CGFloat] = [0.16, 0.38, 0.62, 0.84]
                    for ratio in stitchPositions {
                        let sy = size.height * ratio
                        var stitch = Path()
                        stitch.move(to: CGPoint(x: 2, y: sy))
                        stitch.addLine(to: CGPoint(x: spineX + 2, y: sy))
                        context.stroke(stitch, with: .color(threadColor), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))

                        let knotRect = CGRect(x: spineX, y: sy - 2, width: 4, height: 4)
                        context.fill(Path(ellipseIn: knotRect), with: .color(threadColor))
                    }
                }
                .frame(width: 16)
                .allowsHitTesting(false)
            }
    }
}
