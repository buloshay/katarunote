import SwiftUI

/// 【职责说明】：渲染四级渐进苏格拉底追问卡（T0 核心問診 → T1 日常比喩ヒント → T2 二択構造分解 → T3 帰謬パラドックス）。
/// 【设计模式】：渐进脚手架教学卡片组件 (Scaffolding Coach Card)。
/// 【设计原则】：遵循单一职责原则(SRP)与最小直接剧透教育心理学原则，支持用户振假名偏好切换。
public struct SocraticScaffoldingCoachCard: View {
    @Environment(\.kataruPalette) private var palette
    private let prompt: SocraticPrompt
    private let hasNextTier: Bool
    private let showRuby: Bool
    private let onSelectBinaryChoice: ((String) -> Void)?
    private let onEscalateTier: (() -> Void)?
    private let onSubmitVerification: ((String) -> Void)?

    @State private var showHint = false
    @State private var showReveal = false
    @State private var selectedChoice: String?
    @State private var draftVerificationText = ""

    /// 初始化四级苏格拉底渐进脚手架追问卡。
    ///
    /// 【业务意图】：根据当前学习者认知阻塞程度，依次揭示微提示、二选一判断与反例归谬。
    /// 【边界条件】：`showRuby` 遵循学习者偏好设置；未提供回调时安全只读展示。
    /// 【副作用说明】：纯视图渲染与局部状态折叠。
    public init(
        prompt: SocraticPrompt,
        hasNextTier: Bool = true,
        showRuby: Bool = true,
        onSelectBinaryChoice: ((String) -> Void)? = nil,
        onEscalateTier: (() -> Void)? = nil,
        onSubmitVerification: ((String) -> Void)? = nil
    ) {
        self.prompt = prompt
        self.hasNextTier = hasNextTier
        self.showRuby = showRuby
        self.onSelectBinaryChoice = onSelectBinaryChoice
        self.onEscalateTier = onEscalateTier
        self.onSubmitVerification = onSubmitVerification
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack(spacing: 8) {
                SocraticTierBadgeView(tier: prompt.tier)
                GapCategoryChipView(category: prompt.targetGap)
                Spacer()
            }

            RubyJapaneseTextView(
                prompt.questionText,
                showRuby: showRuby,
                fontSize: 15,
                baseWeight: .semibold,
                textColor: palette.inkPrimary,
                lineSpacing: 6
            )

            if !prompt.hintExample.isEmpty {
                hintDisclosureSection
            }

            if !prompt.binaryChoiceOptions.isEmpty {
                binaryChoiceSection
            }

            Divider()

            footerActionRow

            if showReveal {
                instantRevealSection
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private var hintDisclosureSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                withAnimation(KataruMotion.gentleEase) {
                    showHint.toggle()
                }
            } label: {
                Label(showHint ? "日常のヒントを閉じる" : "日常の例えヒントを見る", systemImage: "lightbulb")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.evergreen)
            }
            .buttonStyle(.plain)

            if showHint {
                Text(prompt.hintExample)
                    .font(.system(size: 13))
                    .foregroundStyle(palette.inkSecondary)
                    .lineSpacing(5)
                    .padding(KataruSpacing.xs)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                            .fill(palette.evergreenSoft)
                    )
            }
        }
    }

    private var binaryChoiceSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("直感でどちらが構造に合うか選ぶ")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(palette.inkSecondary)

            ForEach(prompt.binaryChoiceOptions, id: \.self) { option in
                let isChosen = selectedChoice == option
                Button {
                    withAnimation(KataruMotion.snappySpring) {
                        selectedChoice = option
                    }
                    onSelectBinaryChoice?(option)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: isChosen ? "largecircle.fill.circle" : "circle")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(isChosen ? palette.indigo : palette.inkTertiary)
                        Text(option)
                            .font(.system(size: 13, weight: isChosen ? .semibold : .regular))
                            .foregroundStyle(palette.inkPrimary)
                            .multilineTextAlignment(.leading)
                        Spacer()
                    }
                    .padding(KataruSpacing.xs)
                    .background(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .fill(isChosen ? palette.indigoSoft : palette.sunken)
                            .overlay(
                                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                    .strokeBorder(isChosen ? palette.indigo.opacity(0.5) : palette.hairline, lineWidth: 1)
                            )
                    )
                }
                .buttonStyle(TactilePressButtonStyle())
            }
        }
    }

    private var footerActionRow: some View {
        HStack(spacing: KataruSpacing.sm) {
            Button {
                withAnimation(KataruMotion.gentleEase) {
                    showReveal.toggle()
                }
            } label: {
                Label(showReveal ? "考え方の答えを隠す" : "詰まったので答え合わせ", systemImage: "eye")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.inkSecondary)
            }
            .buttonStyle(.plain)

            Spacer()

            if hasNextTier, let onEscalateTier {
                Button(action: onEscalateTier) {
                    HStack(spacing: 4) {
                        Text("次の足場へ")
                            .font(.system(size: 12, weight: .bold))
                        Image(systemName: "arrow.down.forward.circle.fill")
                            .font(.system(size: 12))
                    }
                    .foregroundStyle(palette.vermilion)
                }
                .buttonStyle(TactilePressButtonStyle())
            }
        }
    }

    private var instantRevealSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text("核心のメカニズム")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(palette.indigo)
                RubyJapaneseTextView(
                    prompt.instantRevealAnswer,
                    showRuby: showRuby,
                    fontSize: 13.5,
                    baseWeight: .regular,
                    textColor: palette.inkPrimary,
                    lineSpacing: 5
                )
            }
            .padding(KataruSpacing.xs)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                    .fill(palette.indigoSoft)
            )

            if !prompt.rampVerificationQuestion.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    RubyJapaneseTextView(
                        "定着チェック：\(prompt.rampVerificationQuestion)",
                        showRuby: showRuby,
                        fontSize: 12.5,
                        baseWeight: .semibold,
                        textColor: palette.vermilion,
                        lineSpacing: 4
                    )

                    if let onSubmitVerification {
                        HStack(spacing: 6) {
                            TextField("自分の言葉で1行書いてみる", text: $draftVerificationText)
                                .font(.system(size: 13))
                                .foregroundStyle(palette.inkPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(
                                    RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                                        .fill(palette.sunken)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                                                .strokeBorder(palette.hairline, lineWidth: 0.9)
                                        )
                                )
                            Button {
                                let trimmed = draftVerificationText.trimmingCharacters(in: .whitespacesAndNewlines)
                                if !trimmed.isEmpty {
                                    onSubmitVerification(trimmed)
                                    draftVerificationText = ""
                                }
                            } label: {
                                Text("記録")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(palette.onAccentInk)
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 7)
                                    .background(RoundedRectangle(cornerRadius: KataruRadius.micro).fill(palette.evergreen))
                            }
                            .buttonStyle(TactilePressButtonStyle())
                        }
                    }
                }
            }
        }
    }
}

/// 【职责说明】：对比展示概念草稿从「L1 専門語中心初稿」到「L2/L3 平易推敲稿」的量化蜕变与全文对照视图。
/// 【设计模式】：对比差异展示组件 (Evolution Comparison Card)。
/// 【设计原则】：遵循单一职责原则(SRP)与等宽数值可视化原则。
public struct DraftRevisionEvolutionCard: View {
    @Environment(\.kataruPalette) private var palette
    private let initialRevision: DraftRevision
    private let refinedRevision: DraftRevision
    private let showRuby: Bool

    @State private var selectedMode: Int = 1

    /// 初始化草稿修订版本进化对照卡片。
    ///
    /// 【业务意图】：通过量化差值胶囊直观凸显术语削减与平易化提升，并支持初稿/推敲稿一键对比切换。
    /// 【边界条件】：默认优先高亮最新推敲版（`selectedMode = 1`）；`showRuby` 透传至内置日语排版器。
    /// 【副作用说明】：纯视图渲染与局部切换标签状态。
    public init(
        initialRevision: DraftRevision,
        refinedRevision: DraftRevision,
        showRuby: Bool = true
    ) {
        self.initialRevision = initialRevision
        self.refinedRevision = refinedRevision
        self.showRuby = showRuby
    }

    public var body: some View {
        let initialScore = Int(initialRevision.readabilityScore.rounded())
        let refinedScore = Int(refinedRevision.readabilityScore.rounded())
        let activeRevision = (selectedMode == 0) ? initialRevision : refinedRevision

        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Label("推敲による理解の深化", systemImage: "arrow.up.right.and.arrow.down.left.rectangle")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                Text("v\(initialRevision.versionNumber) → v\(refinedRevision.versionNumber)")
                    .font(KataruTypography.monoMetric(size: 11.5))
                    .foregroundStyle(palette.indigo)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: KataruSpacing.xs) {
                    KataruComparisonDeltaPill(
                        metricTitle: "専門語残数",
                        beforeValue: "\(initialRevision.jargonCount)個",
                        afterValue: "\(refinedRevision.jargonCount)個",
                        isImprovement: refinedRevision.jargonCount <= initialRevision.jargonCount
                    )
                    KataruComparisonDeltaPill(
                        metricTitle: "平易さ",
                        beforeValue: "\(initialScore)点",
                        afterValue: "\(refinedScore)点",
                        isImprovement: refinedScore >= initialScore
                    )
                    KataruComparisonDeltaPill(
                        metricTitle: "対象聴衆",
                        beforeValue: initialRevision.audience.japaneseTitle,
                        afterValue: refinedRevision.audience.japaneseTitle,
                        isImprovement: true
                    )
                }
            }

            HStack(spacing: 6) {
                revisionTabButton(title: "v\(initialRevision.versionNumber) 初稿（変換前）", index: 0, tone: palette.ochre)
                revisionTabButton(title: "v\(refinedRevision.versionNumber) 推敲後", index: 1, tone: palette.evergreen)
            }

            RubyJapaneseTextView(
                activeRevision.content,
                showRuby: showRuby,
                fontSize: 14,
                baseWeight: .regular,
                textColor: palette.inkPrimary,
                lineSpacing: 6.5
            )
            .padding(KataruSpacing.sm)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                    .fill(palette.sunken)
                    .overlay(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .strokeBorder(
                                selectedMode == 0 ? palette.ochre.opacity(0.32) : palette.evergreen.opacity(0.36),
                                lineWidth: 1
                            )
                    )
            )
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func revisionTabButton(title: String, index: Int, tone: Color) -> some View {
        let isSelected = (selectedMode == index)
        return Button {
            withAnimation(KataruMotion.snappySpring) {
                selectedMode = index
            }
        } label: {
            Text(title)
                .font(.system(size: 12, weight: isSelected ? .bold : .medium))
                .foregroundStyle(isSelected ? tone : palette.inkSecondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                        .fill(isSelected ? tone.opacity(palette.isDark ? 0.22 : 0.12) : palette.sunken)
                        .overlay(
                            RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                                .strokeBorder(isSelected ? tone.opacity(0.45) : palette.hairline, lineWidth: 0.9)
                        )
                )
        }
        .buttonStyle(TactilePressButtonStyle())
    }
}
