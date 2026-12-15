import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// 【职责说明】：统一度量胶囊与状态徽标的语义色调枚举。
/// 【设计模式】：语义色调映射值对象。
/// 【设计原则】：遵循依赖倒置原则(DIP)，所有实际 RGB 色彩通过 `KataruPalette` 解析。
public enum KataruSemanticTone: String, Sendable, CaseIterable {
    case neutral
    case vermilion
    case indigo
    case evergreen
    case ochre
    case crimson

    /// 【业务意图】：解析当前语义色调在指定调色板中的前景色与柔和衬底色，保证徽章在昼夜主题均保持克制高对比。
    /// 【边界条件】：全枚举分支穷尽匹配 `KataruPalette` 语义令牌，不依赖硬编码色值。
    /// 【副作用说明】：纯函数只读查询，无副作用。
    public func colors(in palette: KataruPalette) -> (foreground: Color, softBackground: Color) {
        switch self {
        case .neutral: return (palette.inkSecondary, palette.sunken)
        case .vermilion: return (palette.vermilion, palette.vermilionSoft)
        case .indigo: return (palette.indigo, palette.indigoSoft)
        case .evergreen: return (palette.evergreen, palette.evergreenSoft)
        case .ochre: return (palette.ochre, palette.ochreSoft)
        case .crimson: return (palette.crimson, palette.crimsonSoft)
        }
    }
}

/// 【职责说明】：等宽数字度量胶囊组件（KataruMetricPill），专用于显示汉字率、FSRS 间隔天数、字数与摩尔语速。
/// 【设计模式】：不可变数值展示组件。
/// 【设计原则】：遵循单一职责原则(SRP)与日语组版等宽数字红线（`.monospacedDigit()`）。
public struct KataruMetricPill: View {
    @Environment(\.kataruPalette) private var palette
    private let label: String
    private let valueText: String
    private let systemIcon: String?
    private let tone: KataruSemanticTone
    private let compact: Bool

    /// 初始化等宽数字计数胶囊。
    ///
    /// 【业务意图】：防止数字跳动造成日语文本排版抖动，同时在窄屏与宽屏均保持锐利语义对比度。
    /// 【边界条件】：`compact == true` 时压缩内边距，适合多指标并排布局。
    /// 【副作用说明】：纯视图渲染。
    public init(
        label: String,
        valueText: String,
        systemIcon: String? = nil,
        tone: KataruSemanticTone = .neutral,
        compact: Bool = false
    ) {
        self.label = label
        self.valueText = valueText
        self.systemIcon = systemIcon
        self.tone = tone
        self.compact = compact
    }

    public var body: some View {
        let resolved = tone.colors(in: palette)

        HStack(spacing: compact ? 4 : 6) {
            if let systemIcon {
                Image(systemName: systemIcon)
                    .font(.system(size: compact ? 10.5 : 12, weight: .semibold))
                    .foregroundStyle(resolved.foreground)
            }

            if !label.isEmpty {
                Text(label)
                    .font(.system(size: compact ? 10.5 : 11.5, weight: .medium))
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)
            }

            Text(valueText)
                .font(KataruTypography.monoMetric(size: compact ? 11.5 : 13))
                .foregroundStyle(tone == .neutral ? palette.inkPrimary : resolved.foreground)
                .lineLimit(1)
        }
        .padding(.horizontal, compact ? 8 : 11)
        .padding(.vertical, compact ? 4 : 6)
        .background(
            Capsule(style: .continuous)
                .fill(resolved.softBackground)
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(
                            tone == .neutral ? palette.hairline : resolved.foreground.opacity(0.32),
                            lineWidth: 0.9
                        )
                )
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label) \(valueText)")
    }
}

/// 【职责说明】：带滑动纸墨游标动画的自定义分段选择器（彻底取代系统原生灰色 `Picker(.segmented)`）。
/// 【设计模式】：泛型受控选择器 (Generic Controlled Picker)。
/// 【设计原则】：遵循单一职责原则(SRP)与反系统平庸控件红线。
public struct KataruSegmentedControl<Option: Identifiable & Hashable>: View {
    @Environment(\.kataruPalette) private var palette
    @Namespace private var thumbNamespace

    private let options: [Option]
    @Binding private var selection: Option
    private let titleProvider: (Option) -> String
    private let iconProvider: ((Option) -> String)?
    private let accentTone: KataruSemanticTone
    private let onChanged: ((Option) -> Void)?

    /// 初始化自定义滑动墨块分段控制器。
    ///
    /// 【业务意图】：在双栏编辑切换（原稿 vs 推敲比較）、图谱布局模式切换与主题明暗切换中提供顺滑一致的触感响应。
    /// 【边界条件】：选项数为空时安全渲染空占位；选项过多时自动缩放字体避免换行破裂。
    /// 【副作用说明】：切换选项时更新绑定值并执行一次 `onChanged` 回调。
    public init(
        options: [Option],
        selection: Binding<Option>,
        titleProvider: @escaping (Option) -> String,
        iconProvider: ((Option) -> String)? = nil,
        accentTone: KataruSemanticTone = .indigo,
        onChanged: ((Option) -> Void)? = nil
    ) {
        self.options = options
        self._selection = selection
        self.titleProvider = titleProvider
        self.iconProvider = iconProvider
        self.accentTone = accentTone
        self.onChanged = onChanged
    }

    public var body: some View {
        let resolvedTone = accentTone.colors(in: palette)

        HStack(spacing: 3) {
            ForEach(options) { option in
                let isSelected = (selection == option)

                Button {
                    guard selection != option else { return }
                    withAnimation(KataruMotion.snappySpring) {
                        selection = option
                    }
                    onChanged?(option)
                } label: {
                    HStack(spacing: 5) {
                        if let icon = iconProvider?(option) {
                            Image(systemName: icon)
                                .font(.system(size: 11.5, weight: .semibold))
                        }
                        Text(titleProvider(option))
                            .font(.system(size: 12.5, weight: isSelected ? .bold : .medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .foregroundStyle(isSelected ? (palette.isDark ? palette.inkPrimary : resolvedTone.foreground) : palette.inkSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 7)
                    .background {
                        if isSelected {
                            RoundedRectangle(cornerRadius: KataruRadius.well - 3, style: .continuous)
                                .fill(palette.surface)
                                .overlay(
                                    RoundedRectangle(cornerRadius: KataruRadius.well - 3, style: .continuous)
                                        .strokeBorder(resolvedTone.foreground.opacity(0.35), lineWidth: 1.0)
                                )
                                .shadow(color: palette.shadowColor.opacity(0.65), radius: 4, x: 0, y: 1)
                                .matchedGeometryEffect(id: "KataruSegmentThumb", in: thumbNamespace)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(3.5)
        .background(
            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                .fill(palette.sunken)
                .overlay(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 0.9)
                )
        )
    }
}

/// 【职责说明】：高精圆形记忆保持率 / 费曼达成率进度环组件（带中心等宽数值）。
/// 【设计模式】：数值可视化子组件。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct KataruProgressRing: View {
    @Environment(\.kataruPalette) private var palette
    private let progress: Double
    private let centerLabel: String?
    private let subtitleLabel: String?
    private let size: CGFloat
    private let lineWidth: CGFloat
    private let tone: KataruSemanticTone

    /// 初始化环形进度指示器。
    ///
    /// 【业务意图】：展示 FSRS 记忆保持概率 R、L3 达人比例或 60 秒口述倒计时环。
    /// 【边界条件】：`progress` 严格钳制在 `0.0 ... 1.0`。
    /// 【副作用说明】：纯视图绘制。
    public init(
        progress: Double,
        centerLabel: String? = nil,
        subtitleLabel: String? = nil,
        size: CGFloat = 68,
        lineWidth: CGFloat = 6.5,
        tone: KataruSemanticTone = .vermilion
    ) {
        self.progress = min(1.0, max(0.0, progress))
        self.centerLabel = centerLabel
        self.subtitleLabel = subtitleLabel
        self.size = max(34, size)
        self.lineWidth = max(3, lineWidth)
        self.tone = tone
    }

    public var body: some View {
        let resolved = tone.colors(in: palette)
        let displayLabel = centerLabel ?? JapaneseFormatters.percentageString(progress)

        ZStack {
            Circle()
                .stroke(palette.sunken, lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    resolved.foreground,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(KataruMotion.snappySpring, value: progress)

            VStack(spacing: 1) {
                Text(displayLabel)
                    .font(KataruTypography.monoMetric(size: size * 0.23))
                    .foregroundStyle(palette.inkPrimary)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)

                if let subtitleLabel, !subtitleLabel.isEmpty {
                    Text(subtitleLabel)
                        .font(.system(size: max(8.5, size * 0.13), weight: .medium))
                        .foregroundStyle(palette.inkSecondary)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, lineWidth + 2)
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(subtitleLabel ?? "達成率") \(displayLabel)")
    }
}

/// 【职责说明】：洞察看板与诊断总结共用的等宽数字指标磁贴卡片。
/// 【设计模式】：展示卡片组件。
/// 【设计原则】：遵循单一职责原则(SRP)与 `sumiCard` 装饰器复用原则。
public struct KataruStatTileCard: View {
    @Environment(\.kataruPalette) private var palette
    private let title: String
    private let primaryValue: String
    private let footnote: String
    private let systemIcon: String
    private let tone: KataruSemanticTone

    /// 【业务意图】：初始化书斋风格单指标统计瓷砖卡片，呈现核心数值、日语标题、图标与脚注说明。
    /// 【边界条件】：默认使用 `.indigo`（藍）色调；数值文本过长时视图内部自动缩放防截断。
    /// 【副作用说明】：纯视图值构造，无副作用。
    public init(
        title: String,
        primaryValue: String,
        footnote: String,
        systemIcon: String,
        tone: KataruSemanticTone = .indigo
    ) {
        self.title = title
        self.primaryValue = primaryValue
        self.footnote = footnote
        self.systemIcon = systemIcon
        self.tone = tone
    }

    public var body: some View {
        let resolved = tone.colors(in: palette)

        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)
                Spacer()
                Image(systemName: systemIcon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(resolved.foreground)
                    .frame(width: 26, height: 26)
                    .background(
                        RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                            .fill(resolved.softBackground)
                    )
            }

            Text(primaryValue)
                .font(KataruTypography.monoTimer(size: 24))
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Text(footnote)
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(palette.inkTertiary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
    }
}

/// 【职责说明】：面向日语汉字率与平均句长阈值的可视化刻度标尺（对齐不同听众层级上限）。
/// 【设计模式】：阈值刻度可视化视图。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct KataruReadabilityGaugeBar: View {
    @Environment(\.kataruPalette) private var palette
    private let title: String
    private let actualValue: Double
    private let recommendedMax: Double
    private let upperScaleBound: Double
    private let valueFormatter: (Double) -> String

    /// 初始化可读性阈值尺条。
    ///
    /// 【业务意图】：直观标示「漢字率 51%」为何超出「高校生向け上限 34%」，引导用平假名和日常动词拆分。
    /// 【边界条件】：所有数值钳制在 `0.0 ... upperScaleBound`。
    /// 【副作用说明】：纯视图渲染。
    public init(
        title: String,
        actualValue: Double,
        recommendedMax: Double,
        upperScaleBound: Double,
        valueFormatter: @escaping (Double) -> String
    ) {
        self.title = title
        self.actualValue = max(0, actualValue)
        self.recommendedMax = max(0.01, recommendedMax)
        self.upperScaleBound = max(recommendedMax * 1.2, upperScaleBound)
        self.valueFormatter = valueFormatter
    }

    public var body: some View {
        let isWithinTarget = actualValue <= recommendedMax
        let barColor = isWithinTarget ? palette.evergreen : (actualValue <= recommendedMax * 1.28 ? palette.ochre : palette.crimson)
        let actualRatio = min(1.0, actualValue / upperScaleBound)
        let thresholdRatio = min(1.0, recommendedMax / upperScaleBound)

        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(title)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                Text("現在 \(valueFormatter(actualValue)) / 推奨上限 \(valueFormatter(recommendedMax))")
                    .font(KataruTypography.monoMetric(size: 11))
                    .foregroundStyle(barColor)
            }

            GeometryReader { proxy in
                let w = max(20, proxy.size.width)
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(palette.sunken)

                    Capsule(style: .continuous)
                        .fill(barColor)
                        .frame(width: max(8, w * actualRatio))
                        .animation(KataruMotion.snappySpring, value: actualRatio)

                    // 推奨上限ラインの目盛り
                    Rectangle()
                        .fill(palette.inkPrimary)
                        .frame(width: 2, height: 12)
                        .offset(x: max(0, min(w - 2, w * thresholdRatio - 1)))
                }
            }
            .frame(height: 12)
        }
    }
}

/// 【职责说明】：三眼照妖镜诊断三维分值对比卡（平易明晰度 / 因果闭环度 / 境界完整度）。
/// 【设计模式】：三维柱状指示器。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct KataruTripleAxisCard: View {
    @Environment(\.kataruPalette) private var palette
    private let clarityScore: Double
    private let causalScore: Double
    private let boundaryScore: Double
    private let overallScore: Double

    /// 【业务意图】：初始化三轴评分雷达/柱条综合卡，对比清晰度、因果连贯度与边界严密度的均衡状态。
    /// 【边界条件】：各轴分数与综合总分均期望位于 `0.0...100.0` 百分制区间，超出区间由构造器裁剪至 `0...100`。
    /// 【副作用说明】：纯视图值构造，无副作用。
    public init(
        clarityScore: Double,
        causalScore: Double,
        boundaryScore: Double,
        overallScore: Double
    ) {
        self.clarityScore = min(100, max(0, clarityScore))
        self.causalScore = min(100, max(0, causalScore))
        self.boundaryScore = min(100, max(0, boundaryScore))
        self.overallScore = min(100, max(0, overallScore))
    }

    public var body: some View {
        HStack(spacing: KataruSpacing.md) {
            KataruProgressRing(
                progress: overallScore / 100.0,
                centerLabel: "\(Int(overallScore.rounded()))",
                subtitleLabel: "総合点",
                size: 68,
                lineWidth: 6,
                tone: overallScore >= 85 ? .evergreen : (overallScore >= 65 ? .indigo : .ochre)
            )

            VStack(spacing: 7) {
                axisRow(title: "平易さ・翻訳度", score: clarityScore, color: palette.indigo)
                axisRow(title: "因果の鎖・根拠", score: causalScore, color: palette.evergreen)
                axisRow(title: "境界・反例の強さ", score: boundaryScore, color: palette.vermilion)
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
    }

    private func axisRow(title: String, score: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                Text("\(Int(score.rounded()))")
                    .font(KataruTypography.monoMetric(size: 11.5))
                    .foregroundStyle(palette.inkPrimary)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(palette.sunken)
                    Capsule(style: .continuous)
                        .fill(color)
                        .frame(width: max(4, proxy.size.width * (score / 100.0)))
                }
            }
            .frame(height: 5)
        }
    }
}

/// 【职责说明】：对比「初稿 vs 推敲稿」量化改善幅度的对比胶囊组件（如専門用語 6個 → 1個）。
/// 【设计模式】：对比度量展示组件。
/// 【设计原则】：遵循单一职责原则(SRP)与等宽数字原则。
public struct KataruComparisonDeltaPill: View {
    @Environment(\.kataruPalette) private var palette
    private let metricTitle: String
    private let beforeValue: String
    private let afterValue: String
    private let isImprovement: Bool

    /// 【业务意图】：初始化前后对比增量徽章，直观呈现修订前后的评分或口头禅指标改善幅度。
    /// 【边界条件】：`isImprovement` 控制升降箭头方向及对应的正向（常盤緑）或警示（朱）语义色。
    /// 【副作用说明】：纯视图值构造，无副作用。
    public init(
        metricTitle: String,
        beforeValue: String,
        afterValue: String,
        isImprovement: Bool
    ) {
        self.metricTitle = metricTitle
        self.beforeValue = beforeValue
        self.afterValue = afterValue
        self.isImprovement = isImprovement
    }

    public var body: some View {
        let toneColor = isImprovement ? palette.evergreen : palette.ochre
        let softBg = isImprovement ? palette.evergreenSoft : palette.ochreSoft

        HStack(spacing: 6) {
            Text(metricTitle)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(palette.inkSecondary)

            Text(beforeValue)
                .font(KataruTypography.monoMetric(size: 11.5))
                .foregroundStyle(palette.inkTertiary)
                .strikethrough(isImprovement, color: palette.inkTertiary)

            Image(systemName: "arrow.right")
                .font(.system(size: 9.5, weight: .bold))
                .foregroundStyle(toneColor)

            Text(afterValue)
                .font(KataruTypography.monoMetric(size: 12))
                .foregroundStyle(toneColor)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            Capsule(style: .continuous)
                .fill(softBg)
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(toneColor.opacity(0.35), lineWidth: 0.9)
                )
        )
    }
}

/// 【职责说明】：和纸游标刻度滑动器组件（WashiVernierSlider），以凹槽和纸滑轨、刻度游标、可拖拽印章游标、触觉棘轮微震与精密加减钮彻底替代系统原生 `Slider`。
/// 【设计模式】：受控定制输入组件 (Controlled Vernier Slider) + 语义色调策略映射。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP，色调通过 `KataruSemanticTone` 注入)及反系统默认控件红线。
public struct WashiVernierSlider: View {
    @Environment(\.kataruPalette) private var palette

    @Binding private var value: Double
    private let range: ClosedRange<Double>
    private let step: Double
    private let leadingLabel: String
    private let trailingLabel: String
    private let accentTone: KataruSemanticTone
    private let accessibilityLabelText: String
    private let formattedValue: (Double) -> String
    private let onEditingChanged: ((Bool) -> Void)?
    private let onDetentStep: (() -> Void)?

    @State private var isDragging: Bool = false
    @State private var lastDetentStepIndex: Int?

    /// 初始化和纸游标刻度滑动器。
    ///
    /// 【业务意图】：为日语组版字号、行距等连续分档参数提供带精密刻度和触觉棘轮反馈的非标调节器。
    /// 【边界条件】：`step` 须为正数；`value` 在拖拽与步进加减时均严格对齐至 `range` 内的离散步进点并消除浮点尾数误差。
    /// 【副作用说明】：拖拽或点按加减钮时更新双向绑定 `value`，在跨越步进刻度时触发轻量触觉并回调 `onEditingChanged`。
    public init(
        value: Binding<Double>,
        in range: ClosedRange<Double>,
        step: Double,
        leadingLabel: String = "",
        trailingLabel: String = "",
        accentTone: KataruSemanticTone = .vermilion,
        accessibilityLabel: String = "数値調整",
        formattedValue: @escaping (Double) -> String = { String(format: "%.2f", $0) },
        onEditingChanged: ((Bool) -> Void)? = nil,
        onDetentStep: (() -> Void)? = nil
    ) {
        self._value = value
        self.range = range
        self.step = max(0.0001, step)
        self.leadingLabel = leadingLabel
        self.trailingLabel = trailingLabel
        self.accentTone = accentTone
        self.accessibilityLabelText = accessibilityLabel
        self.formattedValue = formattedValue
        self.onEditingChanged = onEditingChanged
        self.onDetentStep = onDetentStep
    }

    private var totalSteps: Int {
        max(1, Int(((range.upperBound - range.lowerBound) / step).rounded()))
    }

    private var normalizedProgress: Double {
        let span = max(0.0001, range.upperBound - range.lowerBound)
        return min(1.0, max(0.0, (value - range.lowerBound) / span))
    }

    private var canDecrement: Bool {
        stepIndex(for: value) > 0
    }

    private var canIncrement: Bool {
        stepIndex(for: value) < totalSteps
    }

    public var body: some View {
        let toneColors = accentTone.colors(in: palette)

        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: KataruSpacing.xs) {
                precisionStepButton(
                    systemName: "minus",
                    accessibilityText: "\(accessibilityLabelText)を1段階下げる",
                    isEnabled: canDecrement,
                    accentColor: toneColors.foreground
                ) {
                    adjustBySteps(-1)
                }

                vernierTrackBody(accentColor: toneColors.foreground)

                precisionStepButton(
                    systemName: "plus",
                    accessibilityText: "\(accessibilityLabelText)を1段階上げる",
                    isEnabled: canIncrement,
                    accentColor: toneColors.foreground
                ) {
                    adjustBySteps(1)
                }
            }

            if !leadingLabel.isEmpty || !trailingLabel.isEmpty {
                HStack {
                    Text(leadingLabel)
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(palette.inkTertiary)
                    Spacer()
                    Text(trailingLabel)
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(palette.inkSecondary)
                }
                .padding(.horizontal, 34)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabelText)
        .accessibilityValue(formattedValue(value))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                adjustBySteps(1)
            case .decrement:
                adjustBySteps(-1)
            @unknown default:
                break
            }
        }
    }

    private func vernierTrackBody(accentColor: Color) -> some View {
        let thumbDiameter: CGFloat = 24

        return GeometryReader { proxy in
            let trackWidth = max(48, proxy.size.width)
            let usableWidth = max(1, trackWidth - thumbDiameter)
            let thumbCenterX = thumbDiameter * 0.5 + CGFloat(normalizedProgress) * usableWidth
            let activeFillWidth = max(thumbDiameter * 0.5, thumbCenterX)

            ZStack(alignment: .leading) {
                // 内凹和纸滑轨底槽
                Capsule(style: .continuous)
                    .fill(palette.sunken)
                    .frame(height: 10)
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(palette.hairline, lineWidth: 0.9)
                    )

                // 已激活语义色填充条
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [accentColor.opacity(0.78), accentColor],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: activeFillWidth, height: 10)

                // 游标精密刻度齿纹
                tickMarksOverlay(
                    usableWidth: usableWidth,
                    thumbRadius: thumbDiameter * 0.5
                )

                // 可拖拽和纸印章游标滑块
                ZStack {
                    Circle()
                        .fill(palette.surfaceElevated)
                        .frame(width: thumbDiameter, height: thumbDiameter)
                        .overlay(
                            Circle()
                                .strokeBorder(accentColor, lineWidth: isDragging ? 2.4 : 2.0)
                        )
                        .shadow(
                            color: palette.shadowColor.opacity(isDragging ? 1.35 : 0.95),
                            radius: isDragging ? 6 : 3,
                            x: 0,
                            y: 2
                        )

                    RoundedRectangle(cornerRadius: 1.2, style: .continuous)
                        .fill(accentColor)
                        .frame(width: 2.6, height: 10)
                }
                .scaleEffect(isDragging ? 1.10 : 1.0)
                .animation(KataruMotion.snappySpring, value: isDragging)
                .offset(x: thumbCenterX - thumbDiameter * 0.5)
            }
            .frame(height: 32)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        if !isDragging {
                            isDragging = true
                            lastDetentStepIndex = stepIndex(for: value)
                            onEditingChanged?(true)
                        }
                        let clampedX = min(max(0, drag.location.x - thumbDiameter * 0.5), usableWidth)
                        let ratio = Double(clampedX / usableWidth)
                        let rawValue = range.lowerBound + ratio * (range.upperBound - range.lowerBound)
                        let nextValue = snappedValue(for: rawValue)
                        let nextIndex = stepIndex(for: nextValue)
                        if nextIndex != lastDetentStepIndex {
                            lastDetentStepIndex = nextIndex
                            value = nextValue
                            triggerDetentHaptic()
                        } else if abs(nextValue - value) > 1e-6 {
                            value = nextValue
                        }
                    }
                    .onEnded { _ in
                        isDragging = false
                        lastDetentStepIndex = nil
                        onEditingChanged?(false)
                    }
            )
        }
        .frame(height: 32)
    }

    private func tickMarksOverlay(usableWidth: CGFloat, thumbRadius: CGFloat) -> some View {
        let count = totalSteps
        let majorStride = max(2, count / 4)

        return ZStack(alignment: .leading) {
            ForEach(0...count, id: \.self) { index in
                let progress = Double(index) / Double(max(1, count))
                let tickX = thumbRadius + CGFloat(progress) * usableWidth
                let isCovered = progress <= normalizedProgress + 0.0001
                let isMajor = (index == 0 || index == count || index % majorStride == 0)

                RoundedRectangle(cornerRadius: 0.75, style: .continuous)
                    .fill(isCovered ? palette.onAccentInk.opacity(0.62) : palette.inkTertiary.opacity(0.45))
                    .frame(width: isMajor ? 1.6 : 1.0, height: isMajor ? 7 : 4.5)
                    .offset(x: tickX - (isMajor ? 0.8 : 0.5))
            }
        }
        .allowsHitTesting(false)
    }

    private func precisionStepButton(
        systemName: String,
        accessibilityText: String,
        isEnabled: Bool,
        accentColor: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 11.5, weight: .bold))
                .foregroundStyle(isEnabled ? accentColor : palette.inkTertiary.opacity(0.55))
                .frame(width: 28, height: 28)
                .background(
                    Circle()
                        .fill(palette.sunken)
                        .overlay(
                            Circle()
                                .strokeBorder(isEnabled ? accentColor.opacity(0.32) : palette.hairline, lineWidth: 0.9)
                        )
                )
        }
        .buttonStyle(TactilePressButtonStyle(pressedScale: 0.92))
        .disabled(!isEnabled)
        .accessibilityLabel(accessibilityText)
    }

    private func adjustBySteps(_ delta: Int) {
        let currentIdx = stepIndex(for: value)
        let targetIdx = min(totalSteps, max(0, currentIdx + delta))
        guard targetIdx != currentIdx else { return }
        let targetValue = snappedValue(for: range.lowerBound + Double(targetIdx) * step)
        withAnimation(KataruMotion.snappySpring) {
            value = targetValue
        }
        triggerDetentHaptic()
        onEditingChanged?(false)
    }

    private func stepIndex(for raw: Double) -> Int {
        let clamped = min(range.upperBound, max(range.lowerBound, raw))
        return min(totalSteps, max(0, Int(((clamped - range.lowerBound) / step).rounded())))
    }

    private func snappedValue(for raw: Double) -> Double {
        let clamped = min(range.upperBound, max(range.lowerBound, raw))
        let idx = stepIndex(for: clamped)
        let stepped = range.lowerBound + Double(idx) * step
        let rounded = (stepped * 10_000.0).rounded() / 10_000.0
        return min(range.upperBound, max(range.lowerBound, rounded))
    }

    private func triggerDetentHaptic() {
        if let onDetentStep {
            onDetentStep()
            return
        }
        #if canImport(UIKit) && !targetEnvironment(simulator)
        let generator = UISelectionFeedbackGenerator()
        generator.prepare()
        generator.selectionChanged()
        #endif
    }
}
