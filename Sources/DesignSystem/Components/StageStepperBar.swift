import SwiftUI

/// 【职责说明】：五阶段步进条的排版密度模式。
/// 【设计模式】：展示配置枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum StageStepperLayoutMode: Sendable {
    /// 紧凑条带（适用于 iPhone 顶部窄栏或卡片内进度预览）。
    case compact
    /// 完整节点与日语阶段名（适用于费曼工作室顶栏与 iPad 检视面板）。
    case expanded
}

/// 【职责说明】：费曼五阶段（S1 原典抜粋 → S2 素描執筆 → S3 三眼診断 → S4 対話補完 → S5 口述定着）进度步进与导航条。
/// 【设计模式】：状态指示交互组件 (Stateful Stepper View)。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)，全语义色彩均读自 `KataruPalette`。
public struct StageStepperBar: View {
    @Environment(\.kataruPalette) private var palette
    private let currentStage: FeynmanStage
    private let highestReachedStage: FeynmanStage
    private let layoutMode: StageStepperLayoutMode
    private let onSelectStage: ((FeynmanStage) -> Void)?

    /// 初始化五阶段步进条组件。
    ///
    /// 【业务意图】：清晰标示当前所处的费曼深化阶段，并允许用户回溯或直达后续步骤。
    /// 【边界条件】：若 `highestReachedStage < currentStage`，自动夹紧保持至少等于 `currentStage`。
    /// 【副作用说明】：点击可用阶段节点时触发 `onSelectStage` 回调。
    public init(
        currentStage: FeynmanStage,
        highestReachedStage: FeynmanStage? = nil,
        layoutMode: StageStepperLayoutMode = .expanded,
        onSelectStage: ((FeynmanStage) -> Void)? = nil
    ) {
        self.currentStage = currentStage
        let resolvedHigh = highestReachedStage ?? currentStage
        self.highestReachedStage = max(currentStage, resolvedHigh)
        self.layoutMode = layoutMode
        self.onSelectStage = onSelectStage
    }

    public var body: some View {
        switch layoutMode {
        case .compact:
            compactView
        case .expanded:
            expandedView
        }
    }

    private var compactView: some View {
        HStack(spacing: 6) {
            ForEach(FeynmanStage.allCases) { stage in
                let isCurrent = stage == currentStage
                let isCompleted = stage < currentStage
                let isVisited = stage <= highestReachedStage

                Capsule(style: .continuous)
                    .fill(stepFillColor(isCurrent: isCurrent, isCompleted: isCompleted, isVisited: isVisited))
                    .frame(height: isCurrent ? 7 : 5)
                    .frame(maxWidth: isCurrent ? 34 : 20)
                    .overlay {
                        if isCurrent {
                            Capsule(style: .continuous)
                                .strokeBorder(palette.vermilion.opacity(0.45), lineWidth: 1)
                        }
                    }
                    .animation(KataruMotion.snappySpring, value: currentStage)
            }

            Text("\(currentStage.code) \(currentStage.japaneseTitle)")
                .font(KataruTypography.tagBadge())
                .fontWeight(.semibold)
                .foregroundStyle(palette.vermilion)
                .lineLimit(1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("学習ステップ \(currentStage.code) \(currentStage.japaneseTitle)")
    }

    private var expandedView: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack(spacing: 0) {
                ForEach(Array(FeynmanStage.allCases.enumerated()), id: \.element.id) { index, stage in
                    let isCurrent = stage == currentStage
                    let isCompleted = stage < currentStage
                    let isVisited = stage <= highestReachedStage

                    Button {
                        onSelectStage?(stage)
                    } label: {
                        VStack(spacing: 5) {
                            ZStack {
                                Circle()
                                    .fill(circleFill(isCurrent: isCurrent, isCompleted: isCompleted))
                                    .frame(width: 28, height: 28)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(
                                                circleBorder(isCurrent: isCurrent, isCompleted: isCompleted, isVisited: isVisited),
                                                lineWidth: isCurrent ? 1.8 : 1.0
                                            )
                                    )

                                if isCompleted {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(palette.onAccentInk)
                                } else {
                                    Text(stage.code)
                                        .font(KataruTypography.monoMetric(size: 10.5))
                                        .foregroundStyle(
                                            isCurrent
                                                ? palette.onAccentInk
                                                : (isVisited ? palette.inkPrimary : palette.inkTertiary)
                                        )
                                }
                            }

                            Text(stage.japaneseTitle)
                                .font(.system(size: 10.5, weight: isCurrent ? .bold : .medium))
                                .foregroundStyle(
                                    isCurrent
                                        ? palette.vermilion
                                        : (isCompleted ? palette.evergreen : palette.inkSecondary)
                                )
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(TactilePressButtonStyle())
                    .disabled(onSelectStage == nil)

                    if index < FeynmanStage.allCases.count - 1 {
                        Rectangle()
                            .fill(stage < currentStage ? palette.evergreen.opacity(0.65) : palette.hairline)
                            .frame(height: 1.5)
                            .frame(maxWidth: 22)
                            .padding(.bottom, 18)
                    }
                }
            }
        }
        .padding(.vertical, KataruSpacing.xs)
        .padding(.horizontal, KataruSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                .fill(palette.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 1)
                )
        )
    }

    private func stepFillColor(isCurrent: Bool, isCompleted: Bool, isVisited: Bool) -> Color {
        if isCurrent { return palette.vermilion }
        if isCompleted { return palette.evergreen }
        if isVisited { return palette.indigo.opacity(0.45) }
        return palette.hairline
    }

    private func circleFill(isCurrent: Bool, isCompleted: Bool) -> Color {
        if isCurrent { return palette.vermilion }
        if isCompleted { return palette.evergreen }
        return palette.sunken
    }

    private func circleBorder(isCurrent: Bool, isCompleted: Bool, isVisited: Bool) -> Color {
        if isCurrent { return palette.vermilion }
        if isCompleted { return palette.evergreen }
        if isVisited { return palette.indigo.opacity(0.6) }
        return palette.hairline
    }
}

/// 【职责说明】：结合当前阶段与目标听众展示日语操作引导的阶段指令卡。
/// 【设计模式】：展示子组件。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct StageGuidanceCard: View {
    @Environment(\.kataruPalette) private var palette
    private let stage: FeynmanStage
    private let onAdvanceAction: (() -> Void)?
    private let actionTitle: String?

    /// 初始化阶段引导卡片。
    ///
    /// 【业务意图】：在费曼工房当前页签上方给出自然日语行动指引与直达行动钮。
    /// 【边界条件】：当 `actionTitle == nil` 或 `onAdvanceAction == nil` 时仅呈现纯指导文本。
    /// 【副作用说明】：纯视图渲染，仅点击行动按钮时触发回调。
    public init(
        stage: FeynmanStage,
        actionTitle: String? = nil,
        onAdvanceAction: (() -> Void)? = nil
    ) {
        self.stage = stage
        self.actionTitle = actionTitle
        self.onAdvanceAction = onAdvanceAction
    }

    public var body: some View {
        HStack(alignment: .top, spacing: KataruSpacing.sm) {
            Image(systemName: stage.symbolName)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(palette.vermilion)
                .frame(width: 32, height: 32)
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                        .fill(palette.vermilionSoft)
                )

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text("\(stage.code)・\(stage.japaneseTitle)")
                        .font(KataruTypography.cardHeadline(scale: 0.9))
                        .foregroundStyle(palette.inkPrimary)
                    Spacer(minLength: 0)
                    if let onAdvanceAction, let actionTitle {
                        Button(action: onAdvanceAction) {
                            Text(actionTitle)
                                .font(KataruTypography.tagBadge())
                                .fontWeight(.semibold)
                                .foregroundStyle(palette.onAccentInk)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(palette.vermilion)
                                )
                        }
                        .buttonStyle(TactilePressButtonStyle())
                    }
                }

                Text(stage.promptInstruction)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(palette.inkSecondary)
                    .lineSpacing(3.5)
            }
        }
        .editorialCallout(accentColor: palette.vermilion)
    }
}

/// 【职责说明】：紧凑圆形 S1–S5 阶段五段弧形徽标（供概念列表卡片与图谱右上角指示当前进度）。
/// 【设计模式】：矢量分段圆环组件。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FeynmanCycleRingIndicator: View {
    @Environment(\.kataruPalette) private var palette
    private let currentStage: FeynmanStage
    private let size: CGFloat

    /// 初始化紧凑五阶段弧形圆环指示器。
    ///
    /// 【业务意图】：在书斋卡片或图谱节点角落以 5 瓣圆环紧凑指示 S1–S5 所处位置。
    /// 【边界条件】：直径尺寸下限安全钳位至 `22pt` 以保证内部等宽阶段代号清晰可读。
    /// 【副作用说明】：纯矢量绘制，无副作用。
    public init(currentStage: FeynmanStage, size: CGFloat = 30) {
        self.currentStage = currentStage
        self.size = max(22, size)
    }

    public var body: some View {
        let total = Double(FeynmanStage.allCases.count)
        let activeIndex = currentStage.rawValue

        ZStack {
            ForEach(0..<5, id: \.self) { idx in
                let startFraction = Double(idx) / total + 0.025
                let endFraction = Double(idx + 1) / total - 0.025
                let stepNum = idx + 1
                let strokeColor: Color = {
                    if stepNum < activeIndex { return palette.evergreen }
                    if stepNum == activeIndex { return palette.vermilion }
                    return palette.hairline
                }()

                Circle()
                    .trim(from: startFraction, to: endFraction)
                    .stroke(strokeColor, style: StrokeStyle(lineWidth: 3.0, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }

            Text(currentStage.code)
                .font(KataruTypography.monoMetric(size: size * 0.30))
                .foregroundStyle(palette.inkPrimary)
        }
        .frame(width: size, height: size)
        .accessibilityLabel("現在ステップ \(currentStage.code) \(currentStage.japaneseTitle)")
    }
}

/// 【职责说明】：费曼工作室底部阶段流转导航栏（提供「前の段階へ戻る」与带语义文案的「次の段階へ進む」主行动）。
/// 【设计模式】：流转控制栏组件。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct StageTransitionActionFooter: View {
    @Environment(\.kataruPalette) private var palette
    private let currentStage: FeynmanStage
    private let onPrevious: (() -> Void)?
    private let onNext: (() -> Void)?

    /// 初始化费曼阶段推进底部导航栏。
    ///
    /// 【业务意图】：显式呈示“上一阶段”与“下一阶段”的日语阶段全称，消除纯“下一步”按钮的语义模糊。
    /// 【边界条件】：位于 S1 时自动隐藏左按钮，位于 S5 时自动隐藏右按钮；未提供回调时对应按钮安全不渲染。
    /// 【副作用说明】：纯视图渲染，仅在点选前进或后退时触发外部回调。
    public init(
        currentStage: FeynmanStage,
        onPrevious: (() -> Void)? = nil,
        onNext: (() -> Void)? = nil
    ) {
        self.currentStage = currentStage
        self.onPrevious = onPrevious
        self.onNext = onNext
    }

    public var body: some View {
        HStack(spacing: KataruSpacing.sm) {
            if let prev = previousStage, let onPrevious {
                Button(action: onPrevious) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 11, weight: .bold))
                        Text("\(prev.code) \(prev.japaneseTitle)")
                            .font(.system(size: 12.5, weight: .semibold))
                    }
                    .foregroundStyle(palette.inkSecondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .fill(palette.sunken)
                            .overlay(
                                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                    .strokeBorder(palette.hairline, lineWidth: 1)
                            )
                    )
                }
                .buttonStyle(TactilePressButtonStyle())
            }

            Spacer(minLength: 4)

            if let next = nextStage, let onNext {
                Button(action: onNext) {
                    HStack(spacing: 6) {
                        Text("\(next.code) \(next.japaneseTitle)へ進む")
                            .font(.system(size: 13, weight: .bold))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 11.5, weight: .bold))
                    }
                    .foregroundStyle(palette.onAccentInk)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .fill(palette.vermilion)
                    )
                }
                .buttonStyle(TactilePressButtonStyle())
            }
        }
        .padding(.vertical, KataruSpacing.xs)
    }

    private var previousStage: FeynmanStage? {
        FeynmanStage(rawValue: currentStage.rawValue - 1)
    }

    private var nextStage: FeynmanStage? {
        FeynmanStage(rawValue: currentStage.rawValue + 1)
    }
}
