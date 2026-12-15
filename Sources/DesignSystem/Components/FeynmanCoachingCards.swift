import SwiftUI

/// 【职责说明】：可视化展示「比喻实验室 (AnalogyCard)」的双域映射桥与「比喻失效边界 (Breaking Boundary)」警示卡。
/// 【设计模式】：结构映射展示组件 (Mapping Bridge Card)。
/// 【设计原则】：遵循单一职责原则(SRP)与防伪掌握（必须揭示比喻破绽边界）教学原则。
public struct AnalogyBridgeComparisonCard: View {
    @Environment(\.kataruPalette) private var palette
    private let analogy: AnalogyCard
    private let showRuby: Bool

    /// 初始化比喻结构映射卡片。
    ///
    /// 【业务意图】：将“日常熟悉事物 ⇄ 核心一致结构 ⇄ 比喻破绽边界”三层结构完整可视化呈现。
    /// 【边界条件】：`resonanceScore` 自动钳位到 `0.0...1.0`；`showRuby` 透传控制文本振假名显示。
    /// 【副作用说明】：纯视图渲染。
    public init(analogy: AnalogyCard, showRuby: Bool = true) {
        self.analogy = analogy
        self.showRuby = showRuby
    }

    public var body: some View {
        let scorePercent = Int((min(1.0, max(0.0, analogy.resonanceScore)) * 100.0).rounded())
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack(spacing: 8) {
                Label("日常のたとえ", systemImage: "arrow.triangle.branch")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.indigo)

                Spacer()

                HStack(spacing: 4) {
                    Text("構造共鳴度")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(palette.inkTertiary)
                    Text("\(scorePercent)%")
                        .font(KataruTypography.monoMetric(size: 12))
                        .foregroundStyle(scorePercent >= 85 ? palette.evergreen : palette.indigo)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule(style: .continuous).fill(palette.sunken))
            }

            RubyJapaneseTextView(
                analogy.sourceDomainThing,
                showRuby: showRuby,
                fontSize: 15,
                baseWeight: .bold,
                textColor: palette.inkPrimary,
                lineSpacing: 5
            )

            VStack(alignment: .leading, spacing: 4) {
                Text("構造の一致点")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(palette.evergreen)
                RubyJapaneseTextView(
                    analogy.mappingExplanation,
                    showRuby: showRuby,
                    fontSize: 13.5,
                    baseWeight: .regular,
                    textColor: palette.inkSecondary,
                    lineSpacing: 6
                )
            }
            .padding(KataruSpacing.xs)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                    .fill(palette.evergreenSoft)
            )

            VStack(alignment: .leading, spacing: 4) {
                Label("たとえが壊れる境界（厳密な例外）", systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(palette.vermilion)
                RubyJapaneseTextView(
                    analogy.breakingBoundary,
                    showRuby: showRuby,
                    fontSize: 13,
                    baseWeight: .regular,
                    textColor: palette.inkPrimary,
                    lineSpacing: 5
                )
            }
            .padding(KataruSpacing.xs)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                    .fill(palette.vermilionSoft)
                    .overlay(
                        RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                            .strokeBorder(palette.vermilion.opacity(0.32), lineWidth: 0.9)
                    )
            )
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }
}

/// 【职责说明】：渲染单条概念下的因果检查点核验清单（Causal Checkpoints），支持点击展开追问与关键词命中指示。
/// 【设计模式】：可折叠核验清单组件。
/// 【设计原则】：遵循单一职责原则(SRP)与透明反馈原则。
public struct CausalCheckpointChecklistCard: View {
    @Environment(\.kataruPalette) private var palette
    private let checkpoints: [CausalCheckpoint]
    private let satisfiedIds: Set<UUID>
    private let onToggleCheckpoint: ((CausalCheckpoint) -> Void)?

    @State private var expandedIds: Set<UUID> = []

    /// 初始化因果检查点核验清单卡。
    ///
    /// 【业务意图】：在费曼工房与图解盘侧栏展示因果闭环必需的逻辑关节与达成状态。
    /// 【边界条件】：兼容空清单或只读展示（`onToggleCheckpoint == nil`）。
    /// 【副作用说明】：纯视图渲染与局部折叠展开切换。
    public init(
        checkpoints: [CausalCheckpoint],
        satisfiedIds: Set<UUID> = [],
        onToggleCheckpoint: ((CausalCheckpoint) -> Void)? = nil
    ) {
        self.checkpoints = checkpoints
        self.satisfiedIds = satisfiedIds
        self.onToggleCheckpoint = onToggleCheckpoint
    }

    public var body: some View {
        let doneCount = checkpoints.filter { $0.isSatisfied || satisfiedIds.contains($0.id) }.count

        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Label("因果の必須チェックポイント", systemImage: "checklist")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                Text("\(doneCount)/\(checkpoints.count) 達成")
                    .font(KataruTypography.monoMetric(size: 12))
                    .foregroundStyle(doneCount == checkpoints.count && !checkpoints.isEmpty ? palette.evergreen : palette.inkPrimary)
            }

            ForEach(checkpoints) { cp in
                checkpointRow(cp)
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
    }

    @ViewBuilder
    private func checkpointRow(_ cp: CausalCheckpoint) -> some View {
        let isDone = cp.isSatisfied || satisfiedIds.contains(cp.id)
        let isExpanded = expandedIds.contains(cp.id)

        VStack(alignment: .leading, spacing: 6) {
            checkpointRowHeader(cp: cp, isDone: isDone, isExpanded: isExpanded)
            if isExpanded {
                checkpointExpandedBody(cp: cp, isDone: isDone)
            }
        }
        .padding(KataruSpacing.xs)
        .background(checkpointRowBackground(isDone: isDone))
    }

    @ViewBuilder
    private func checkpointRowHeader(cp: CausalCheckpoint, isDone: Bool, isExpanded: Bool) -> some View {
        HStack(spacing: 8) {
            Button {
                onToggleCheckpoint?(cp)
            } label: {
                Image(systemName: isDone ? "checkmark.seal.fill" : "circle.dashed")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(isDone ? palette.evergreen : palette.inkTertiary)
            }
            .buttonStyle(.plain)

            Button {
                withAnimation(KataruMotion.gentleEase) {
                    if isExpanded {
                        expandedIds.remove(cp.id)
                    } else {
                        expandedIds.insert(cp.id)
                    }
                }
            } label: {
                HStack {
                    Text(cp.title)
                        .font(.system(size: 13.5, weight: isDone ? .semibold : .bold))
                        .foregroundStyle(palette.inkPrimary)
                        .multilineTextAlignment(.leading)
                    Spacer()
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(palette.inkTertiary)
                }
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func checkpointExpandedBody(cp: CausalCheckpoint, isDone: Bool) -> some View {
        Text(cp.causalQuestion)
            .font(.system(size: 12.5))
            .foregroundStyle(palette.inkSecondary)
            .lineSpacing(4)
            .padding(.leading, 24)

        if !cp.expectedKeywords.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    ForEach(cp.expectedKeywords, id: \.self) { kw in
                        Text(kw)
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(isDone ? palette.evergreen : palette.inkSecondary)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(isDone ? palette.evergreenSoft : palette.sunken)
                            )
                    }
                }
                .padding(.leading, 24)
            }
        }
    }

    private func checkpointRowBackground(isDone: Bool) -> some View {
        let fillColor = isDone ? palette.evergreenSoft.opacity(0.6) : palette.sunken
        let borderColor = isDone ? palette.evergreen.opacity(0.32) : palette.hairline
        return RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
            .fill(fillColor)
            .overlay(
                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: 0.9)
            )
    }
}

/// 【职责说明】：极限边界与反例攻防训练卡片（对应 L3 达人认定与「境界・反例テスト」复习模式）。
/// 【设计模式】：卡片展示与揭晓控制组件 (Challenge Card)。
/// 【设计原则】：遵循单一职责原则(SRP)与防伪理解原则——先自述成立前提再对照反例。
public struct BoundaryCounterexampleChallengeCard: View {
    @Environment(\.kataruPalette) private var palette
    private let discipline: StudyDiscipline
    private let coreThesis: String
    private let boundaryCounterexample: String
    private let showRuby: Bool
    private let onConfirmMastered: (() -> Void)?

    @State private var isRevealed = false

    /// 初始化极限边界与反例压力测试卡。
    ///
    /// 【业务意图】：先展示中心命题供学习者回忆成立边界，再展开反例检验是否具备真实迁移能力。
    /// 【边界条件】：`onConfirmMastered == nil` 时安全隐藏确认达成按钮；`showRuby` 遵循用户全局设置。
    /// 【副作用说明】：纯视图渲染与揭晓状态切换。
    public init(
        discipline: StudyDiscipline,
        coreThesis: String,
        boundaryCounterexample: String,
        showRuby: Bool = true,
        onConfirmMastered: (() -> Void)? = nil
    ) {
        self.discipline = discipline
        self.coreThesis = coreThesis
        self.boundaryCounterexample = boundaryCounterexample
        self.showRuby = showRuby
        self.onConfirmMastered = onConfirmMastered
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack(spacing: 8) {
                Label("境界・反例ストレステスト", systemImage: "shield.lefthalf.filled.badge.checkmark")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.vermilion)
                Spacer()
                Text(discipline.shortJapaneseTitle)
                    .font(KataruTypography.tagBadge())
                    .foregroundStyle(palette.indigo)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule(style: .continuous).fill(palette.indigoSoft))
            }

            Text(discipline.diagnosticFocusHint)
                .font(.system(size: 12))
                .foregroundStyle(palette.inkTertiary)

            VStack(alignment: .leading, spacing: 4) {
                Text("まず確認する中心命題")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(palette.inkSecondary)
                RubyJapaneseTextView(
                    coreThesis,
                    showRuby: showRuby,
                    fontSize: 14,
                    baseWeight: .semibold,
                    textColor: palette.inkPrimary,
                    lineSpacing: 5
                )
            }
            .padding(KataruSpacing.xs)
            .sunkenWell(cornerRadius: KataruRadius.micro, padding: KataruSpacing.xs)

            Button {
                withAnimation(KataruMotion.gentleEase) {
                    isRevealed.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: isRevealed ? "eye.slash" : "bolt.trianglebadge.exclamationmark.fill")
                        .font(.system(size: 12, weight: .bold))
                    Text(isRevealed ? "反例・例外条件を隠す" : "この法則が壊れる例外条件・反例を見る")
                        .font(.system(size: 12.5, weight: .bold))
                    Spacer()
                }
                .foregroundStyle(isRevealed ? palette.inkSecondary : palette.vermilion)
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .fill(isRevealed ? palette.sunken : palette.vermilionSoft)
                        .overlay(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .strokeBorder(isRevealed ? palette.hairline : palette.vermilion.opacity(0.4), lineWidth: 1)
                        )
                )
            }
            .buttonStyle(TactilePressButtonStyle())

            if isRevealed {
                VStack(alignment: .leading, spacing: 8) {
                    RubyJapaneseTextView(
                        boundaryCounterexample,
                        showRuby: showRuby,
                        fontSize: 14,
                        baseWeight: .regular,
                        textColor: palette.inkPrimary,
                        lineSpacing: 6
                    )
                    .editorialCallout(accentColor: palette.vermilion)

                    if let onConfirmMastered {
                        HStack {
                            Spacer()
                            Button(action: onConfirmMastered) {
                                Label("例外条件まで説明できた", systemImage: "checkmark.seal.fill")
                                    .font(.system(size: 12.5, weight: .bold))
                                    .foregroundStyle(palette.onAccentInk)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(Capsule(style: .continuous).fill(palette.evergreen))
                            }
                            .buttonStyle(TactilePressButtonStyle())
                        }
                    }
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }
}
