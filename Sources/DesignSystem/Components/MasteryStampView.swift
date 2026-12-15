import SwiftUI

/// 【职责说明】：掌握度印章徽章的展示尺寸与排版变体。
/// 【设计模式】：外观配置枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum MasteryStampStyle: Sendable {
    /// 紧凑型胶囊徽章（用于列表行、图谱节点卡片与顶部栏）。
    case compactPill
    /// 书斋卡片印章角标（带微型朱印图标与日语等级名）。
    case cardBadge
    /// 完整荣誉落款印章（用于 L3 达成弹层或诊断详情页）。
    case sealMedallion
}

/// 【职责说明】：费曼四级掌握度（L0 未着手 ~ L3 自由自在）落款印章徽章组件，以传统朱印与语义色彩取代冰冷百分比。
/// 【设计模式】：复合展示组件 (Composite View)。
/// 【设计原则】：遵循单一职责原则(SRP)与双模式语义配色原则（全色值取自 `KataruPalette`）。
public struct MasteryStampView: View {
    @Environment(\.kataruPalette) private var palette
    private let mastery: MasteryLevel
    private let style: MasteryStampStyle
    private let showDescriptionHint: Bool
    @State private var sealPulseScale: CGFloat = 1.0

    /// 初始化掌握度印章视图。
    ///
    /// 【业务意图】：用可直观辨识的日语印章（未・詞・理・達）呈现概念的因果掌握深度。
    /// 【边界条件】：在 L3 模式下自动采用朱印认证高亮与填充式印章；L2 采用常磐绿统一语义。
    /// 【副作用说明】：在 `.sealMedallion` 且达到 L3 时触发温和一次弹性印章缩放。
    public init(
        mastery: MasteryLevel,
        style: MasteryStampStyle = .cardBadge,
        showDescriptionHint: Bool = false
    ) {
        self.mastery = mastery
        self.style = style
        self.showDescriptionHint = showDescriptionHint
    }

    public var body: some View {
        Group {
            switch style {
            case .compactPill:
                compactPillBody
            case .cardBadge:
                cardBadgeBody
            case .sealMedallion:
                sealMedallionBody
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("習得レベル \(mastery.japaneseTitle)")
        .accessibilityHint(mastery.criteriaDescription)
    }

    private var sealGlyph: String {
        switch mastery {
        case .l0Unstarted: return "未"
        case .l1JargonEcho: return "詞"
        case .l2CausalClosure: return "理"
        case .l3TransferMastery: return "達"
        }
    }

    private var accentColor: Color {
        palette.color(for: mastery)
    }

    private var softBackground: Color {
        palette.softBackground(for: mastery)
    }

    private var compactPillBody: some View {
        HStack(spacing: 4) {
            HankoSealCanvasView(
                character: sealGlyph,
                tintColor: accentColor,
                seed: 31 + mastery.rawValue * 17,
                isFilledSeal: mastery == .l3TransferMastery,
                size: 16
            )
            Text(mastery.code)
                .font(KataruTypography.monoMetric(size: 11))
                .foregroundStyle(accentColor)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3.5)
        .background(
            Capsule(style: .continuous)
                .fill(softBackground)
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(accentColor.opacity(palette.isDark ? 0.55 : 0.35), lineWidth: 0.9)
                )
        )
    }

    private var cardBadgeBody: some View {
        HStack(spacing: 6) {
            HankoSealCanvasView(
                character: sealGlyph,
                tintColor: accentColor,
                seed: 51 + mastery.rawValue * 23,
                isFilledSeal: mastery == .l3TransferMastery,
                size: 22
            )

            VStack(alignment: .leading, spacing: 1) {
                Text(mastery.japaneseTitle)
                    .font(KataruTypography.tagBadge())
                    .fontWeight(.semibold)
                    .foregroundStyle(accentColor)
                    .lineLimit(1)

                if showDescriptionHint {
                    Text(shortStatusSubtitle)
                        .font(.system(size: 10.5, weight: .regular))
                        .foregroundStyle(palette.inkSecondary)
                        .lineLimit(1)
                }
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                .fill(softBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .strokeBorder(accentColor.opacity(palette.isDark ? 0.55 : 0.34), lineWidth: 1.0)
                )
        )
    }

    private var sealMedallionBody: some View {
        VStack(spacing: KataruSpacing.xs) {
            HankoSealCanvasView(
                character: mastery == .l3TransferMastery ? "達人" : sealGlyph,
                tintColor: accentColor,
                seed: 91 + mastery.rawValue * 19,
                isFilledSeal: mastery >= .l2CausalClosure,
                size: 56
            )
            .rotationEffect(.degrees(mastery == .l3TransferMastery ? -5 : 0))
            .scaleEffect(sealPulseScale)
            .onAppear {
                guard mastery == .l3TransferMastery else { return }
                sealPulseScale = 1.12
                withAnimation(KataruMotion.sealPulse) {
                    sealPulseScale = 1.0
                }
            }

            Text(mastery.japaneseTitle)
                .font(KataruTypography.uiLabelOrDefault)
                .foregroundStyle(accentColor)

            if showDescriptionHint {
                Text(mastery.criteriaDescription)
                    .font(.system(size: 12.5, weight: .regular))
                    .foregroundStyle(palette.inkSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3.5)
                    .frame(maxWidth: 280)
            }
        }
        .padding(KataruSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                .fill(softBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                        .strokeBorder(accentColor.opacity(0.45), lineWidth: 1.2)
                )
        )
    }

    private var shortStatusSubtitle: String {
        switch mastery {
        case .l0Unstarted: return "白紙執筆待ち"
        case .l1JargonEcho: return "用語平易化が必要"
        case .l2CausalClosure: return "合格ライン到達"
        case .l3TransferMastery: return "口述・境界も完結"
        }
    }
}

private extension KataruTypography {
    static var uiLabelOrDefault: Font {
        .system(size: 14, weight: .semibold, design: .default)
    }
}

/// 【职责说明】：展示 L0→L3 四级费曼掌握阶梯的全景对比条，支持查看每个等级的日语判定准则。
/// 【设计模式】：数据驱动阶梯视图。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MasteryLadderProgressView: View {
    @Environment(\.kataruPalette) private var palette
    private let currentMastery: MasteryLevel
    private let onSelectLevel: ((MasteryLevel) -> Void)?

    /// 初始化掌握度四阶阶梯条视图。
    ///
    /// 【业务意图】：横排展示 L0→L3 掌握等级台阶与当前级别判断标准。
    /// 【边界条件】：`onSelectLevel == nil` 时安全禁用分段点击，转为纯展示模式。
    /// 【副作用说明】：纯视图渲染，仅在点击有效台阶时回调外部状态。
    public init(
        currentMastery: MasteryLevel,
        onSelectLevel: ((MasteryLevel) -> Void)? = nil
    ) {
        self.currentMastery = currentMastery
        self.onSelectLevel = onSelectLevel
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Text("習得ルブリック階梯")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                Text("現在：\(currentMastery.japaneseTitle)")
                    .font(KataruTypography.tagBadge())
                    .foregroundStyle(palette.color(for: currentMastery))
            }

            HStack(spacing: KataruSpacing.xs) {
                ForEach(MasteryLevel.allCases) { level in
                    let isReached = level <= currentMastery
                    let isCurrent = level == currentMastery
                    let tone = palette.color(for: level)

                    Button {
                        onSelectLevel?(level)
                    } label: {
                        VStack(spacing: 4) {
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(isReached ? tone : palette.sunken)
                                .frame(height: 6)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                                        .strokeBorder(isCurrent ? tone : Color.clear, lineWidth: 1)
                                )

                            Text(level.code)
                                .font(KataruTypography.monoMetric(size: 11.5))
                                .foregroundStyle(isCurrent ? tone : (isReached ? palette.inkPrimary : palette.inkTertiary))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(TactilePressButtonStyle())
                    .disabled(onSelectLevel == nil)
                }
            }

            Text(currentMastery.criteriaDescription)
                .font(.system(size: 12.5, weight: .regular))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(3)
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
    }
}

/// 【职责说明】：展示某学科或全局题库中 L0–L3 掌握度分布比例的堆叠彩条与图例组件。
/// 【设计模式】：数据分布条形视图。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MasteryDistributionRibbon: View {
    @Environment(\.kataruPalette) private var palette
    private let l0Count: Int
    private let l1Count: Int
    private let l2Count: Int
    private let l3Count: Int

    /// 初始化掌握度分布统计彩条。
    ///
    /// 【业务意图】：按比例直观呈现书斋或单学科内 L0–L3 概念分布数量。
    /// 【边界条件】：所有负数输入均安全钳位至 `0`；全零时自动使用防除零兜底逻辑。
    /// 【副作用说明】：纯只读视图渲染。
    public init(l0Count: Int, l1Count: Int, l2Count: Int, l3Count: Int) {
        self.l0Count = max(0, l0Count)
        self.l1Count = max(0, l1Count)
        self.l2Count = max(0, l2Count)
        self.l3Count = max(0, l3Count)
    }

    public var body: some View {
        let total = max(1, l0Count + l1Count + l2Count + l3Count)
        let segments: [(level: MasteryLevel, count: Int, color: Color)] = [
            (.l3TransferMastery, l3Count, palette.color(for: .l3TransferMastery)),
            (.l2CausalClosure, l2Count, palette.color(for: .l2CausalClosure)),
            (.l1JargonEcho, l1Count, palette.color(for: .l1JargonEcho)),
            (.l0Unstarted, l0Count, palette.color(for: .l0Unstarted).opacity(0.45))
        ]

        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            GeometryReader { proxy in
                HStack(spacing: 2) {
                    ForEach(segments, id: \.level.id) { item in
                        if item.count > 0 {
                            let ratio = CGFloat(item.count) / CGFloat(total)
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(item.color)
                                .frame(width: max(6, (proxy.size.width - 6) * ratio))
                        }
                    }
                }
            }
            .frame(height: 8)
            .padding(2)
            .background(
                Capsule(style: .continuous)
                    .fill(palette.sunken)
            )

            HStack(spacing: KataruSpacing.sm) {
                ForEach(segments, id: \.level.id) { item in
                    HStack(spacing: 4) {
                        Circle()
                            .fill(item.color)
                            .frame(width: 7, height: 7)
                        Text(item.level.code)
                            .font(KataruTypography.monoMetric(size: 10.5))
                            .foregroundStyle(palette.inkSecondary)
                        Text("\(item.count)")
                            .font(KataruTypography.monoMetric(size: 11))
                            .foregroundStyle(palette.inkPrimary)
                    }
                }
            }
        }
    }
}

/// 【职责说明】：对比诊断前后掌握度跃迁（例如 `L1 用語暗記 → L3 自由自在`）的动态提示胶囊。
/// 【设计模式】：状态跃迁展示视图。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MasteryTransitionBadge: View {
    @Environment(\.kataruPalette) private var palette
    private let fromMastery: MasteryLevel
    private let toMastery: MasteryLevel

    /// 初始化掌握度跃迁徽章。
    ///
    /// 【业务意图】：对比展示前后掌握度变化，若发生晋升则追加绿色「昇格達成」标志。
    /// 【边界条件】：前后级别一致或下降时静默隐藏晋升标语。
    /// 【副作用说明】：纯视图渲染。
    public init(from fromMastery: MasteryLevel, to toMastery: MasteryLevel) {
        self.fromMastery = fromMastery
        self.toMastery = toMastery
    }

    public var body: some View {
        let isPromotion = toMastery > fromMastery
        HStack(spacing: KataruSpacing.xs) {
            MasteryStampView(mastery: fromMastery, style: .compactPill)
            Image(systemName: isPromotion ? "arrow.right.circle.fill" : "arrow.right")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(isPromotion ? palette.evergreen : palette.inkTertiary)
            MasteryStampView(mastery: toMastery, style: .compactPill)

            if isPromotion {
                Text("昇格達成")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(palette.evergreen)
            }
        }
        .padding(.horizontal, KataruSpacing.sm)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                .fill(isPromotion ? palette.evergreenSoft : palette.sunken)
                .overlay(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .strokeBorder(isPromotion ? palette.evergreen.opacity(0.45) : palette.hairline, lineWidth: 1)
                )
        )
    }
}

/// 【职责说明】：Ethan Mollick T0–T3 渐进苏格拉底脚手架层级指示徽标。
/// 【设计模式】：枚举状态展示组件。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SocraticTierBadgeView: View {
    @Environment(\.kataruPalette) private var palette
    private let tier: ScaffoldingTier

    /// 初始化苏格拉底脚手架层级指示徽标。
    ///
    /// 【业务意图】：以四点圆珠与对应颜色区分 T0 核心问诊至 T3 归谬反诘层级。
    /// 【边界条件】：随主题亮暗自动调配背景与描边对比度。
    /// 【副作用说明】：纯视图渲染。
    public init(tier: ScaffoldingTier) {
        self.tier = tier
    }

    public var body: some View {
        let tone = tierColor
        HStack(spacing: 5) {
            HStack(spacing: 2.5) {
                ForEach(0..<4, id: \.self) { idx in
                    Circle()
                        .fill(idx <= tier.rawValue ? tone : palette.hairline)
                        .frame(width: 5, height: 5)
                }
            }
            Text(tier.japaneseTitle)
                .font(KataruTypography.tagBadge())
                .fontWeight(.semibold)
                .foregroundStyle(tone)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(
            Capsule(style: .continuous)
                .fill(tone.opacity(palette.isDark ? 0.20 : 0.11))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(tone.opacity(0.35), lineWidth: 0.8)
                )
        )
    }

    private var tierColor: Color {
        switch tier {
        case .t0Initial: return palette.indigo
        case .t1MicroClue: return palette.evergreen
        case .t2StructureChoice: return palette.ochre
        case .t3Reductio: return palette.vermilion
        }
    }
}

/// 【职责说明】：三眼照妖镜诊断漏洞类别与严重度（1~3级圆点）警示胶囊。
/// 【设计模式】：告警语义标签组件。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct GapCategoryChipView: View {
    @Environment(\.kataruPalette) private var palette
    private let category: GapCategory
    private let severity: Int

    /// 初始化三眼照妖镜漏洞类别警示胶囊。
    ///
    /// 【业务意图】：展示漏洞类型日文标签与 1–3 级严重度指示圆点。
    /// 【边界条件】：`severity` 超出 `1...3` 时自动钳位。
    /// 【副作用说明】：纯视图渲染。
    public init(category: GapCategory, severity: Int = 2) {
        self.category = category
        self.severity = min(3, max(1, severity))
    }

    public var body: some View {
        let color = palette.color(for: category)
        HStack(spacing: 6) {
            Text(category.japaneseTitle)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(color)

            HStack(spacing: 2) {
                ForEach(1...3, id: \.self) { level in
                    Circle()
                        .fill(level <= severity ? color : color.opacity(0.22))
                        .frame(width: 4.5, height: 4.5)
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule(style: .continuous)
                .fill(color.opacity(palette.isDark ? 0.18 : 0.11))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(color.opacity(0.35), lineWidth: 0.8)
                )
        )
    }
}
