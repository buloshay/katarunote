import SwiftUI

/// 【职责说明】：复盘竞技场顶部待复盘队列横条、每日时间预算筛选条、主动练习三模式切换器以及 FSRS-5 四档评分行动栏。
/// 【设计模式】：复合交互容器组件族 (Composite Header & Action Bar)。
/// 【设计原则】：遵循单一职责原则(SRP)与反同质化规范，全色值读自 `KataruPalette`，高对比采用 `palette.onAccentInk`。
public struct ReviewQueueHeaderStrip: View {
    @Environment(\.kataruPalette) private var palette
    @Bindable private var viewModel: ReviewArenaViewModel
    private let isVerticalColumnLayout: Bool

    /// 初始化待复盘队列与练习模式切换头部区。
    ///
    /// 【业务意图】：把“今天该先救哪几张卡”和“用哪种深度主动召回方式考自己”紧邻置于舞台上方，一目了然。
    /// 【边界条件】：队列为空时显示温和和纸引导条，不产生崩溃或布局塌陷；iPad 侧栏模式自动转为纵向紧凑列表。
    /// 【副作用说明】：点选卡片或预算切换会更新 `ReviewArenaViewModel` 焦点。
    public init(viewModel: ReviewArenaViewModel, isVerticalColumnLayout: Bool = false) {
        self.viewModel = viewModel
        self.isVerticalColumnLayout = isVerticalColumnLayout
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            budgetAndFilterHeader

            if isVerticalColumnLayout {
                modeSwitcherSection
                queueVerticalStackList
            } else {
                queueHorizontalScrollStrip
                modeSwitcherSection
            }
        }
    }

    // MARK: - 每日预算与待复盘概览行

    private var upcomingPreviewToggleButton: some View {
        Button {
            withAnimation(KataruMotion.snappySpring) {
                viewModel.includeUpcomingPreview.toggle()
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: viewModel.includeUpcomingPreview ? "calendar.badge.checkmark" : "calendar")
                    .font(.system(size: 11, weight: .semibold))
                Text("3日以内も予習")
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(viewModel.includeUpcomingPreview ? palette.indigo : palette.inkSecondary)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(
                Capsule(style: .continuous)
                    .fill(viewModel.includeUpcomingPreview ? palette.indigoSoft : palette.sunken)
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(
                                viewModel.includeUpcomingPreview ? palette.indigo.opacity(0.45) : palette.hairline,
                                lineWidth: 0.9
                            )
                    )
            )
        }
        .buttonStyle(TactilePressButtonStyle())
        .fixedSize(horizontal: true, vertical: false)
    }

    private var budgetAndFilterHeader: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack(alignment: .center, spacing: KataruSpacing.xs) {
                Label("優先復習キュー", systemImage: "tray.full.fill")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)

                KataruMetricPill(
                    label: "期限",
                    valueText: "\(viewModel.remainingDueCount)件",
                    tone: viewModel.remainingDueCount > 0 ? .vermilion : .evergreen,
                    compact: true
                )

                if viewModel.sessionReviewedCount > 0 {
                    KataruMetricPill(
                        label: "今回完了",
                        valueText: "\(viewModel.sessionReviewedCount)件",
                        systemIcon: "checkmark.seal.fill",
                        tone: .evergreen,
                        compact: true
                    )
                }

                Spacer(minLength: 4)

                if !isVerticalColumnLayout {
                    upcomingPreviewToggleButton
                }
            }

            if isVerticalColumnLayout {
                HStack {
                    upcomingPreviewToggleButton
                    Spacer(minLength: 0)
                }
            }

            // 预算精选条 + 每日预算建议文案
            HStack(spacing: KataruSpacing.xs) {
                Text("時間枠:")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(palette.inkTertiary)

                ForEach([15, 25, 40, 0], id: \.self) { minutes in
                    let isSelected = viewModel.dailyBudgetMinutes == minutes
                    Button {
                        withAnimation(KataruMotion.snappySpring) {
                            viewModel.dailyBudgetMinutes = minutes
                        }
                    } label: {
                        Text(minutes == 0 ? "全件" : "\(minutes)分")
                            .font(KataruTypography.monoMetric(size: 11))
                            .foregroundStyle(isSelected ? palette.onAccentInk : palette.inkSecondary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(isSelected ? palette.indigo : palette.sunken)
                            )
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }

                Spacer()
            }

            if let plan = viewModel.dailySessionPlan {
                Text(plan.japaneseSessionAdvice)
                    .font(.system(size: 11.5, weight: .regular))
                    .foregroundStyle(palette.inkSecondary)
                    .lineSpacing(3)
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
    }

    // MARK: - 横向滑动待复盘队列条

    private var queueVerticalStackList: some View {
        let selectedIdsInPlan = Set(viewModel.dailySessionPlan?.selectedItems.map(\.card.conceptId) ?? [])

        return VStack(alignment: .leading, spacing: 8) {
            if viewModel.prioritizedQueue.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(palette.evergreen)
                    Text("書斎に概念が登録されると、ここに FSRS-5 優先復習キューが並びます。")
                        .font(.system(size: 12))
                        .foregroundStyle(palette.inkSecondary)
                }
                .padding(KataruSpacing.sm)
                .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: 0)
            } else {
                ForEach(viewModel.prioritizedQueue.prefix(6)) { item in
                    if let concept = viewModel.concept(for: item.card.conceptId) {
                        queueCardTile(
                            item: item,
                            concept: concept,
                            isSelected: viewModel.activeConcept?.id == concept.id,
                            isInTodayBudgetPlan: selectedIdsInPlan.contains(concept.id),
                            isCompletedInSession: viewModel.sessionCompletedConceptIds.contains(concept.id),
                            fillWidth: true
                        )
                    }
                }
            }
        }
    }

    private var queueHorizontalScrollStrip: some View {
        let selectedIdsInPlan = Set(viewModel.dailySessionPlan?.selectedItems.map(\.card.conceptId) ?? [])

        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: KataruSpacing.xs) {
                if viewModel.prioritizedQueue.isEmpty {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles")
                            .foregroundStyle(palette.evergreen)
                        Text("書斎に概念が登録されると、ここに FSRS-5 優先復習キューが並びます。")
                            .font(.system(size: 12.5))
                            .foregroundStyle(palette.inkSecondary)
                    }
                    .padding(.horizontal, KataruSpacing.md)
                    .padding(.vertical, KataruSpacing.sm)
                    .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: 0)
                } else {
                    ForEach(viewModel.prioritizedQueue) { item in
                        if let concept = viewModel.concept(for: item.card.conceptId) {
                            queueCardTile(
                                item: item,
                                concept: concept,
                                isSelected: viewModel.activeConcept?.id == concept.id,
                                isInTodayBudgetPlan: selectedIdsInPlan.contains(concept.id),
                                isCompletedInSession: viewModel.sessionCompletedConceptIds.contains(concept.id),
                                fillWidth: false
                            )
                        }
                    }
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func queueCardTile(
        item: ReviewQueuePriorityItem,
        concept: ConceptUnit,
        isSelected: Bool,
        isInTodayBudgetPlan: Bool,
        isCompletedInSession: Bool,
        fillWidth: Bool
    ) -> some View {
        let disciplineTone = palette.color(for: concept.discipline)
        let retentionColor: Color = {
            if item.currentRetrievability < 0.72 { return palette.crimson }
            if item.currentRetrievability <= 0.92 { return palette.evergreen }
            return palette.indigo
        }()

        return Button {
            viewModel.selectConceptForReview(conceptId: concept.id, applyPreferredMode: true)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(disciplineTone)
                        .frame(width: 7, height: 7)

                    Text(concept.discipline.shortJapaneseTitle)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(disciplineTone)

                    Spacer(minLength: 4)

                    if isCompletedInSession {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(palette.evergreen)
                    } else if isInTodayBudgetPlan {
                        Text("厳選")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(palette.vermilion)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1.5)
                            .background(Capsule(style: .continuous).fill(palette.vermilionSoft))
                    }
                }

                Text(concept.title)
                    .font(.system(size: 13.5, weight: .bold, design: .serif))
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minHeight: fillWidth ? nil : 36, alignment: .topLeading)

                HStack(spacing: 6) {
                    MasteryStampView(mastery: concept.masteryLevel, style: .compactPill)
                        .fixedSize()

                    Text("保持 \(JapaneseFormatters.percentageString(item.currentRetrievability))")
                        .font(KataruTypography.monoMetric(size: 10.5))
                        .foregroundStyle(retentionColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)

                    Spacer(minLength: 2)

                    Text("安定 \(String(format: "%.1f", max(0.5, item.card.stability)))日")
                        .font(KataruTypography.monoMetric(size: 10))
                        .foregroundStyle(palette.inkTertiary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }

                Text(item.japaneseUrgencyTag)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(item.currentRetrievability < 0.72 ? palette.crimson : palette.inkTertiary)
                    .lineLimit(1)
            }
            .frame(maxWidth: fillWidth ? .infinity : nil, alignment: .leading)
            .frame(width: fillWidth ? nil : 174, alignment: .leading)
            .sumiCard(
                elevation: isSelected ? .elevated : .standard,
                cornerRadius: KataruRadius.card,
                padding: KataruSpacing.sm,
                isSelected: isSelected
            )
            .focusHalo(isActive: isSelected, accentColor: palette.vermilion, cornerRadius: KataruRadius.card)
        }
        .buttonStyle(TactilePressButtonStyle())
    }

    // MARK: - 主动理解练习三模式切换条

    private var modeSwitcherSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            KataruSegmentedControl(
                options: ReviewPracticeMode.allCases,
                selection: $viewModel.selectedMode,
                titleProvider: { isVerticalColumnLayout ? compactModeTitle($0) : $0.japaneseTitle },
                iconProvider: { mode in
                    switch mode {
                    case .blankSheetRecall: return "pencil.and.outline"
                    case .brokenGraphFill: return "puzzlepiece.extension.fill"
                    case .boundaryCounterChallenge: return "bolt.shield.fill"
                    }
                },
                accentTone: .vermilion
            )

            Text(modeTagline(for: viewModel.selectedMode))
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(palette.inkSecondary)
                .padding(.horizontal, 4)
        }
    }

    private func compactModeTitle(_ mode: ReviewPracticeMode) -> String {
        switch mode {
        case .blankSheetRecall: return "白紙再現"
        case .brokenGraphFill: return "欠損図解"
        case .boundaryCounterChallenge: return "境界・反例"
        }
    }

    private func modeTagline(for mode: ReviewPracticeMode) -> String {
        switch mode {
        case .blankSheetRecall:
            return "原文を隠した状態で自分の平易な言葉へ翻訳し、三眼チェックで「説明できたか」を判定します。"
        case .brokenGraphFill:
            return "一部が欠けた因果ネットワークへ概念カードと矢印を補い、構造同型率を検証します。"
        case .boundaryCounterChallenge:
            return "法則や比喩が通用しなくなる極端条件・例外境界を言語化してから答えを照合します。"
        }
    }
}

/// 【职责说明】：FSRS-5 四档评分提交栏（实时渲染间隔天数、推荐高亮及数学演算透明拆解入口）。
/// 【设计模式】：策略行动按钮组 (Rating Action Bar)。
/// 【设计原则】：遵循单一职责原则(SRP)与高对比度双模式排版规范（实心焦点钮严守 `palette.onAccentInk`）。
public struct FSRSRatingActionBar: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let previews: [RatingIntervalPreview]
    private let recommendedRating: ReviewRating?
    private let inspectedBreakdown: FSRSScheduleBreakdown?
    private let onSubmitRating: (ReviewRating) -> Void
    private let onInspectBreakdown: (ReviewRating) -> Void

    @State private var isBreakdownExpanded = false

    /// 初始化 FSRS 四档评分提交面板。
    ///
    /// 【业务意图】：在每次理解度练习底部实时呈现 4 个 FSRS-5 间隔预览与推荐评估高亮。
    /// 【边界条件】：若 `previews` 尚为空，安全渲染默认 4 档占位。
    /// 【副作用说明】：点击按钮提交复盘或触发推演明细查询。
    public init(
        previews: [RatingIntervalPreview],
        recommendedRating: ReviewRating? = nil,
        inspectedBreakdown: FSRSScheduleBreakdown? = nil,
        onSubmitRating: @escaping (ReviewRating) -> Void,
        onInspectBreakdown: @escaping (ReviewRating) -> Void
    ) {
        self.previews = previews
        self.recommendedRating = recommendedRating
        self.inspectedBreakdown = inspectedBreakdown
        self.onSubmitRating = onSubmitRating
        self.onInspectBreakdown = onInspectBreakdown
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Label("FSRS-5 理解度評価・次回スケジュール", systemImage: "clock.arrow.2.circlepath")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)

                Spacer()

                Button {
                    withAnimation(KataruMotion.gentleEase) {
                        if !isBreakdownExpanded {
                            onInspectBreakdown(recommendedRating ?? .good)
                        }
                        isBreakdownExpanded.toggle()
                    }
                } label: {
                    Label(isBreakdownExpanded ? "根拠を閉じる" : "間隔の計算根拠", systemImage: "function")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.indigo)
                }
                .buttonStyle(.plain)
            }

            if horizontalSizeClass == .regular {
                HStack(spacing: KataruSpacing.xs) {
                    ForEach(resolvedRatingEntries, id: \.rating.id) { item in
                        ratingButton(rating: item.rating, intervalLabel: item.intervalLabel, stability: item.stability)
                    }
                }
            } else {
                let rows = [
                    Array(resolvedRatingEntries.prefix(2)),
                    Array(resolvedRatingEntries.dropFirst(2))
                ]
                VStack(spacing: KataruSpacing.xs) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                        HStack(spacing: KataruSpacing.xs) {
                            ForEach(row, id: \.rating.id) { item in
                                ratingButton(rating: item.rating, intervalLabel: item.intervalLabel, stability: item.stability)
                            }
                        }
                    }
                }
            }

            if isBreakdownExpanded, let breakdown = inspectedBreakdown {
                formulaBreakdownPanel(breakdown)
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private var resolvedRatingEntries: [(rating: ReviewRating, intervalLabel: String, stability: Double)] {
        if !previews.isEmpty {
            return previews.map { ($0.rating, $0.japaneseIntervalLabel, $0.projectedStability) }
        }
        return [
            (.again, "今日（15分後）", 0.5),
            (.hard, "2日後", 1.8),
            (.good, "5日後", 4.2),
            (.easy, "12日後", 11.4)
        ]
    }

    private func ratingButton(rating: ReviewRating, intervalLabel: String, stability: Double) -> some View {
        let tone = color(for: rating)
        let soft = softColor(for: rating)
        let isRecommended = (recommendedRating == rating)

        return Button {
            onSubmitRating(rating)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Circle()
                        .fill(isRecommended ? palette.onAccentInk : tone)
                        .frame(width: 6, height: 6)

                    Text(shortTitle(for: rating))
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(isRecommended ? palette.onAccentInk : palette.inkPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Spacer(minLength: 2)

                    if isRecommended {
                        Text("推奨")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(tone)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1.5)
                            .background(Capsule(style: .continuous).fill(palette.onAccentInk))
                    }
                }

                Text(intervalLabel)
                    .font(KataruTypography.monoMetric(size: 15))
                    .foregroundStyle(isRecommended ? palette.onAccentInk : tone)
                    .lineLimit(1)

                Text("安定度 S: \(String(format: "%.1f", stability))日")
                    .font(KataruTypography.monoMetric(size: 10))
                    .foregroundStyle(isRecommended ? palette.onAccentInk.opacity(0.85) : palette.inkTertiary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, KataruSpacing.sm)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                    .fill(isRecommended ? tone : soft)
                    .overlay(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .strokeBorder(tone.opacity(isRecommended ? 0.95 : 0.42), lineWidth: isRecommended ? 1.5 : 1.0)
                    )
            )
        }
        .buttonStyle(TactilePressButtonStyle())
        .contextMenu {
            Button {
                onInspectBreakdown(rating)
                isBreakdownExpanded = true
            } label: {
                Label("この評価の計算詳細を見る", systemImage: "function")
            }
        }
    }

    private func formulaBreakdownPanel(_ bd: FSRSScheduleBreakdown) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("FSRS-5 × ファインマン変調の内訳")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(palette.indigo)
                Spacer()
                Text("評価別タップで長押しプレビュー可能")
                    .font(.system(size: 10))
                    .foregroundStyle(palette.inkTertiary)
            }

            HStack(spacing: KataruSpacing.xs) {
                breakdownChip(title: "現在記憶率 R", value: JapaneseFormatters.percentageString(bd.priorRetrievability))
                breakdownChip(title: "基礎安定度 S'", value: "\(String(format: "%.1f", bd.rawFSRS5Stability))日")
                breakdownChip(title: "習得係数", value: "×\(String(format: "%.2f", bd.feynmanMultiplier))")
                breakdownChip(title: "最終S", value: "\(String(format: "%.1f", bd.modulatedStability))日")
            }

            Text(bd.japaneseScheduleNote)
                .font(.system(size: 12))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(3)
        }
        .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.sm)
    }

    private func breakdownChip(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 9.5, weight: .medium))
                .foregroundStyle(palette.inkTertiary)
                .lineLimit(1)
            Text(value)
                .font(KataruTypography.monoMetric(size: 11.5))
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func shortTitle(for rating: ReviewRating) -> String {
        switch rating {
        case .again: return "詰まった・再挑戦"
        case .hard: return "あいまい・要補強"
        case .good: return "因果を説明できた"
        case .easy: return "60秒で完璧に語れた"
        }
    }

    private func color(for rating: ReviewRating) -> Color {
        switch rating {
        case .again: return palette.crimson
        case .hard: return palette.ochre
        case .good: return palette.indigo
        case .easy: return palette.evergreen
        }
    }

    private func softColor(for rating: ReviewRating) -> Color {
        switch rating {
        case .again: return palette.crimsonSoft
        case .hard: return palette.ochreSoft
        case .good: return palette.indigoSoft
        case .easy: return palette.evergreenSoft
        }
    }
}

/// 【职责说明】：提交单次 FSRS-5 复盘后的轻量庆祝与下一跳回执横幅。
/// 【设计模式】：瞬态反馈横幅组件 (Transient Feedback Banner)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ReviewSubmissionFeedbackBanner: View {
    @Environment(\.kataruPalette) private var palette
    private let conceptTitle: String
    private let breakdown: FSRSScheduleBreakdown
    private let onDismiss: () -> Void

    /// 初始化复盘提交回执横幅。
    ///
    /// 【业务意图】：清楚交代刚刚提交的概念已安排到多久后复盘，强化正面反馈闭环。
    /// 【边界条件】：可一键关闭而不阻塞下一张卡片练习。
    /// 【副作用说明】：纯视图渲染与关闭回调。
    public init(
        conceptTitle: String,
        breakdown: FSRSScheduleBreakdown,
        onDismiss: @escaping () -> Void
    ) {
        self.conceptTitle = conceptTitle
        self.breakdown = breakdown
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(alignment: .top, spacing: KataruSpacing.sm) {
            HankoSealCanvasView(
                character: breakdown.scheduledIntervalDays <= 1 ? "再" : "済",
                tintColor: breakdown.scheduledIntervalDays <= 1 ? palette.ochre : palette.evergreen,
                seed: 61,
                isFilledSeal: true,
                size: 32
            )

            VStack(alignment: .leading, spacing: 3) {
                Text("「\(conceptTitle)」を記録しました")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(palette.inkPrimary)

                Text(breakdown.japaneseScheduleNote)
                    .font(.system(size: 12))
                    .foregroundStyle(palette.inkSecondary)
                    .lineSpacing(3)
            }

            Spacer(minLength: 4)

            Button(action: onDismiss) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(palette.inkTertiary)
            }
            .buttonStyle(.plain)
        }
        .padding(KataruSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                .fill(palette.evergreenSoft)
                .overlay(
                    RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                        .strokeBorder(palette.evergreen.opacity(0.42), lineWidth: 1.0)
                )
        )
    }
}
