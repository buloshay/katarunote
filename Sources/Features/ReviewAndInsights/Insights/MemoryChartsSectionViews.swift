import SwiftUI
import Charts

/// 【职责说明】：记忆与习得洞察页面的 Swift Charts 核心可视化图表集合（30日忘却曲线＆黄金復習窓、今後30日負荷予測＆試験シミュレーション、6大学科 L0–L3 堆叠掌握分布）。
/// 【设计模式】：图表展示模块组合 (Chart Visualization Views)。
/// 【设计原则】：遵循单一职责原则(SRP)、全双模式语义色彩规范（明暗高对比坐标轴）及 100% 原生日语标注红线。
public struct MemoryChartsSectionViews: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Bindable private var viewModel: MemoryInsightsViewModel

    /// 初始化记忆科学图表模块组。
    ///
    /// 【业务意图】：将 FSRS-5 动力学预测与学科知识掌握度结构以 Bear × MarginNote 级别的高密度交互图表呈现在用户面前。
    /// 【边界条件】：在无卡片或少日志的冷启动下依然维持坐标轴安定与温柔日语说明。
    /// 【副作用说明】：交互点选仅修改 `MemoryInsightsViewModel` 中的高亮游标，不写入数据库。
    public init(viewModel: MemoryInsightsViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.md) {
            if horizontalSizeClass == .regular {
                HStack(alignment: .top, spacing: KataruSpacing.md) {
                    ForgettingCurveChartCard(viewModel: viewModel)
                        .frame(maxWidth: .infinity)

                    WorkloadForecastChartCard(viewModel: viewModel)
                        .frame(maxWidth: .infinity)
                }
            } else {
                ForgettingCurveChartCard(viewModel: viewModel)
                WorkloadForecastChartCard(viewModel: viewModel)
            }

            DisciplineMasteryStackedChartCard(viewModel: viewModel)
        }
    }
}

/// 【职责说明】：Swift Charts 图表 1 — FSRS-5 30日忘却曲線＆黄金復習窓（`0.85〜0.92` 半透明带与 4 档策略对比）。
/// 【设计模式】：图表交互卡片 (Interactive Chart Card)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ForgettingCurveChartCard: View {
    @Environment(\.kataruPalette) private var palette
    @Bindable private var viewModel: MemoryInsightsViewModel

    /// 初始化忘却曲线交互面板。
    ///
    /// 【业务意图】：让学习者直观看见“现在不复习 30 天会忘到几成”以及“何时处于性价比最高的 85–92% 黄金窗”。
    /// 【边界条件】：支持空卡池降级提示与触摸滑动天数游标越界保护。
    /// 【副作用说明】：切换概念或模式会刷新只读采样曲线。
    public init(viewModel: MemoryInsightsViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            // 1. 头部标题与当前模式选择器
            HStack(alignment: .center, spacing: 8) {
                Label("FSRS-5 30日忘却曲線＆黄金復習窓", systemImage: "waveform.path.ecg.rectangle.fill")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.indigo)

                Spacer()

                if let gw = viewModel.activeGoldenWindow {
                    Text(gw.status.japaneseLabel)
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(windowStatusColor(gw.status))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(
                            Capsule(style: .continuous)
                                .fill(windowStatusColor(gw.status).opacity(palette.isDark ? 0.22 : 0.12))
                        )
                }
            }

            KataruSegmentedControl(
                options: ForgettingCurveViewMode.allCases,
                selection: $viewModel.curveViewMode,
                titleProvider: { $0.japaneseTitle },
                accentTone: .indigo
            )

            // 2. 概念选择器胶囊条（在单卡与 4 档对比模式下允许任意切换概念）
            if viewModel.curveViewMode != .deckAggregate && !viewModel.selectableConceptsForCurve.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(viewModel.selectableConceptsForCurve.prefix(12)) { concept in
                            let isSelected = (viewModel.selectedCurveConcept?.id == concept.id)
                            Button {
                                viewModel.selectCurveConcept(concept.id)
                            } label: {
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(palette.color(for: concept.masteryLevel))
                                        .frame(width: 6, height: 6)
                                    Text(concept.title)
                                        .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                                        .lineLimit(1)
                                }
                                .foregroundStyle(isSelected ? palette.onAccentInk : palette.inkSecondary)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(isSelected ? palette.indigo : palette.sunken)
                                )
                            }
                            .buttonStyle(TactilePressButtonStyle())
                        }
                    }
                    .padding(.vertical, 1)
                }
            }

            // 3. 悬浮读取值胶囊或图例条
            curveTelemetryHeader

            // 4. Swift Charts 曲线主体
            if viewModel.activeForgettingCurve.isEmpty {
                SumiEmptyStateIllustration(
                    kind: .emptyLibrary,
                    title: "忘却曲線データがありません",
                    subtitle: "学習カードが登録されると記憶保持率の30日予測が描かれます。"
                )
            } else {
                forgettingCurveChartBody
            }

            // 5. 黄金窗口解读摘要与里程碑时间条
            if viewModel.curveViewMode == .deckAggregate, let summary = viewModel.deckRetentionSummary {
                Text(summary.japaneseDeckReport)
                    .font(.system(size: 12))
                    .foregroundStyle(palette.inkSecondary)
                    .lineSpacing(3.5)
                    .editorialCallout(accentColor: palette.indigo)
            } else if let gw = viewModel.activeGoldenWindow {
                goldenWindowSummaryFooter(gw)
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    @ViewBuilder
    private var curveTelemetryHeader: some View {
        if let inspected = viewModel.inspectedCurvePoint, viewModel.curveViewMode != .comparativeRatings {
            HStack(spacing: 8) {
                Text("+\(Int(inspected.dayOffsetFromAnchor.rounded()))日後（\(JapaneseFormatters.shortMonthDay(inspected.date))）")
                    .font(KataruTypography.monoMetric(size: 11.5))
                    .foregroundStyle(palette.inkPrimary)

                Text("保持率 \(JapaneseFormatters.percentageString(inspected.retrievability))")
                    .font(KataruTypography.monoMetric(size: 12))
                    .foregroundStyle(inspected.isInGoldenWindow ? palette.evergreen : palette.indigo)

                Spacer()

                Text(inspected.riskZone.japaneseTitle)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(riskZoneColor(inspected.riskZone))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                    .fill(palette.sunken)
            )
        } else {
            HStack(spacing: 12) {
                legendDot(label: "黄金帯（85〜92%）", color: palette.evergreen)
                legendDot(label: "危険ライン（70%）", color: palette.crimson)
                Spacer()
                Text("グラフをなぞって日別の保持率を確認")
                    .font(.system(size: 10))
                    .foregroundStyle(palette.inkTertiary)
            }
        }
    }

    private var forgettingCurveChartBody: some View {
        Chart {
            // 0.85 ~ 0.92 黄金最佳复盘窗口半透明带
            RectangleMark(
                xStart: .value("開始日", 0.0),
                xEnd: .value("終了日", 30.0),
                yStart: .value("黄金下限", 85.0),
                yEnd: .value("黄金上限", 92.0)
            )
            .foregroundStyle(palette.evergreen.opacity(palette.isDark ? 0.22 : 0.14))

            // 70% 遗忘警戒水平线
            RuleMark(y: .value("警戒ライン", 70.0))
                .lineStyle(StrokeStyle(lineWidth: 1.0, dash: [4, 4]))
                .foregroundStyle(palette.crimson.opacity(0.65))
                .annotation(position: .top, alignment: .trailing) {
                    Text("忘却警戒 70%")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(palette.crimson)
                }

            if viewModel.curveViewMode == .comparativeRatings {
                ForEach(viewModel.comparativeSeriesPoints) { pt in
                    LineMark(
                        x: .value("経過日数", pt.dayOffset),
                        y: .value("保持率", pt.retentionPercent),
                        series: .value("評価", pt.seriesJapaneseLabel)
                    )
                    .foregroundStyle(by: .value("評価", pt.seriesJapaneseLabel))
                    .lineStyle(StrokeStyle(
                        lineWidth: pt.isBaseline ? 1.8 : 2.3,
                        dash: pt.isBaseline ? [5, 4] : []
                    ))
                    .interpolationMethod(.catmullRom)
                }
            } else {
                ForEach(viewModel.activeForgettingCurve) { pt in
                    let retentionPct = pt.retrievability * 100.0

                    AreaMark(
                        x: .value("経過日数", pt.dayOffsetFromAnchor),
                        yStart: .value("基線", 0.0),
                        yEnd: .value("保持率", retentionPct)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                palette.indigo.opacity(palette.isDark ? 0.34 : 0.22),
                                palette.indigo.opacity(0.02)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("経過日数", pt.dayOffsetFromAnchor),
                        y: .value("保持率", retentionPct)
                    )
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2.6, lineCap: .round))
                    .foregroundStyle(palette.indigo)
                }

                // 标出滑动探测点
                if let inspected = viewModel.inspectedCurvePoint {
                    RuleMark(x: .value("選択日", inspected.dayOffsetFromAnchor))
                        .lineStyle(StrokeStyle(lineWidth: 1.2, dash: [3, 3]))
                        .foregroundStyle(palette.vermilion.opacity(0.7))

                    PointMark(
                        x: .value("選択日", inspected.dayOffsetFromAnchor),
                        y: .value("保持率", inspected.retrievability * 100.0)
                    )
                    .symbolSize(70)
                    .foregroundStyle(palette.vermilion)
                }
            }
        }
        .chartYScale(domain: 0...100)
        .chartXScale(domain: 0...30)
        .chartXAxis {
            AxisMarks(values: [0, 7, 14, 21, 30]) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6, dash: [2, 3]))
                    .foregroundStyle(palette.hairline)
                AxisValueLabel {
                    if let day = value.as(Int.self) {
                        Text(day == 0 ? "今日" : "\(day)日")
                            .font(KataruTypography.monoMetric(size: 10))
                            .foregroundStyle(palette.inkTertiary)
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: [0, 50, 70, 85, 92, 100]) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6))
                    .foregroundStyle(palette.hairline.opacity(0.75))
                AxisValueLabel {
                    if let pct = value.as(Int.self) {
                        Text("\(pct)%")
                            .font(KataruTypography.monoMetric(size: 9.5))
                            .foregroundStyle(pct == 85 || pct == 92 ? palette.evergreen : palette.inkTertiary)
                    }
                }
            }
        }
        .chartForegroundStyleScale([
            "復習しない場合": palette.inkTertiary,
            "再挑戦後": palette.crimson,
            "要補強後": palette.ochre,
            "説明できた後": palette.indigo,
            "完璧に語れた後": palette.evergreen
        ])
        .chartXSelection(value: $viewModel.inspectedCurveDay)
        .frame(height: 220)
    }

    private func goldenWindowSummaryFooter(_ gw: GoldenReviewWindow) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(gw.japaneseWindowSummary)
                .font(.system(size: 12))
                .foregroundStyle(palette.inkPrimary)
                .lineSpacing(3.5)
                .editorialCallout(accentColor: windowStatusColor(gw.status))

            if let schedule = viewModel.activeMilestones {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        KataruMetricPill(
                            label: "記憶安定度 S",
                            valueText: "\(String(format: "%.1f", schedule.stabilityDays))日",
                            tone: .indigo,
                            compact: true
                        )
                        KataruMetricPill(
                            label: "記憶半減期(50%)",
                            valueText: "\(String(format: "%.1f", schedule.memoryHalfLifeDays))日",
                            tone: .neutral,
                            compact: true
                        )
                        KataruMetricPill(
                            label: "黄金帯窓",
                            valueText: "\(Int(gw.windowStartDaySinceLastReview.rounded()))〜\(Int(gw.windowEndDaySinceLastReview.rounded()))日目",
                            tone: .evergreen,
                            compact: true
                        )
                    }
                }
            }
        }
    }

    private func legendDot(label: String, color: Color) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(color)
                .frame(width: 10, height: 6)
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(palette.inkSecondary)
        }
    }

    private func windowStatusColor(_ status: GoldenReviewWindow.WindowStatus) -> Color {
        switch status {
        case .upcoming: return palette.indigo
        case .activeNow: return palette.evergreen
        case .passedIntoCaution: return palette.ochre
        case .criticalOverdue: return palette.crimson
        }
    }

    private func riskZoneColor(_ zone: RetentionRiskZone) -> Color {
        switch zone {
        case .freshHigh: return palette.indigo
        case .goldenWindow: return palette.evergreen
        case .decayingCaution: return palette.ochre
        case .criticalCliff: return palette.crimson
        }
    }
}

/// 【职责说明】：Swift Charts 图表 2 — 今後30日間の復習負荷予測（平滑柱状图）＋目標保持率トレードオフ＆資格試験本番シミュレーション。
/// 【设计模式】：多视角统计预测面板 (Multi-Perspective Forecast Card)。
/// 【设计原则】：遵循单一职责原则(SRP)与双模式视觉规范。
public struct WorkloadForecastChartCard: View {
    @Environment(\.kataruPalette) private var palette
    @Bindable private var viewModel: MemoryInsightsViewModel

    /// 初始化未来 30 天负荷预测与备考模拟器面板。
    ///
    /// 【业务意图】：预测未来一个月每天待复盘负担并提前预警考试日前的记忆跌破危险卡片。
    /// 【边界条件】：无卡片时渲染全零安全柱状图。
    /// 【副作用说明】：切换预测预设与考试日期仅重新运算投影视图模型，不改写用户主配置。
    public init(viewModel: MemoryInsightsViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Label("今後30日間の復習負荷予測", systemImage: "calendar.badge.clock")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.vermilion)

                Spacer()

                KataruMetricPill(
                    label: "30日計",
                    valueText: "\(viewModel.totalProjectedReviews30Days)件",
                    tone: .indigo,
                    compact: true
                )
            }

            KataruSegmentedControl(
                options: WorkloadForecastViewMode.allCases,
                selection: $viewModel.workloadViewMode,
                titleProvider: { $0.japaneseTitle },
                accentTone: .vermilion
            )

            switch viewModel.workloadViewMode {
            case .dailyLoad30Days:
                dailyLoad30DaysView
            case .retentionTradeoff:
                retentionTradeoffView
            case .examSimulation:
                examSimulationView
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    // MARK: - 视角 A：未来 30 日平滑柱状负荷图

    private var dailyLoad30DaysView: some View {
        let peak = max(1, viewModel.peakDailyLoadCount)

        return VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            // FSRS 战略预设切换胶囊
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    Text("戦略比較:")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(palette.inkTertiary)

                    ForEach(FSRSStudyPreset.allCases) { preset in
                        let isSelected = (viewModel.forecastPreset == preset)
                        Button {
                            withAnimation(KataruMotion.snappySpring) {
                                viewModel.forecastPreset = preset
                            }
                        } label: {
                            Text(preset.japaneseTitle)
                                .font(.system(size: 10.5, weight: isSelected ? .bold : .medium))
                                .foregroundStyle(isSelected ? palette.onAccentInk : palette.inkSecondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4.5)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(isSelected ? palette.vermilion : palette.sunken)
                                )
                        }
                        .buttonStyle(TactilePressButtonStyle())
                    }
                }
            }

            if let inspected = viewModel.inspectedForecastPoint {
                HStack {
                    Text(JapaneseFormatters.fullDateWithWeekday(inspected.date))
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(palette.inkPrimary)
                    Spacer()
                    Text("予定 \(inspected.dueCount)件（約\(inspected.estimatedMinutes)分）")
                        .font(KataruTypography.monoMetric(size: 11.5))
                        .foregroundStyle(palette.vermilion)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                        .fill(palette.sunken)
                )
            }

            Chart(viewModel.dailyWorkloadForecast) { point in
                BarMark(
                    x: .value("日付", point.date, unit: .day),
                    y: .value("件数", point.dueCount)
                )
                .cornerRadius(4)
                .foregroundStyle(point.dueCount == peak && peak > 1 ? palette.vermilion : palette.indigo)

                if viewModel.averageDailyLoadCount > 0 {
                    RuleMark(y: .value("日平均", viewModel.averageDailyLoadCount))
                        .lineStyle(StrokeStyle(lineWidth: 1.1, dash: [4, 4]))
                        .foregroundStyle(palette.ochre)
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: 7)) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 3]))
                        .foregroundStyle(palette.hairline)
                    AxisValueLabel {
                        if let dt = value.as(Date.self) {
                            Text(JapaneseFormatters.shortMonthDay(dt))
                                .font(KataruTypography.monoMetric(size: 9.5))
                                .foregroundStyle(palette.inkTertiary)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6))
                        .foregroundStyle(palette.hairline.opacity(0.75))
                    AxisValueLabel {
                        if let count = value.as(Int.self) {
                            Text("\(count)")
                                .font(KataruTypography.monoMetric(size: 10))
                                .foregroundStyle(palette.inkTertiary)
                        }
                    }
                }
            }
            .chartXSelection(value: $viewModel.inspectedForecastDate)
            .frame(height: 196)

            HStack(spacing: KataruSpacing.xs) {
                KataruMetricPill(
                    label: "1日平均",
                    valueText: "\(String(format: "%.1f", viewModel.averageDailyLoadCount))件",
                    tone: .neutral,
                    compact: true
                )
                KataruMetricPill(
                    label: "ピーク日",
                    valueText: "\(viewModel.peakDailyLoadCount)件",
                    tone: viewModel.peakDailyLoadCount >= 10 ? .vermilion : .evergreen,
                    compact: true
                )
                Spacer()
                Text(viewModel.forecastPreset.japaneseDescription)
                    .font(.system(size: 10.5))
                    .foregroundStyle(palette.inkTertiary)
                    .lineLimit(1)
            }
        }
    }

    // MARK: - 视角 B：目标保持率 vs 学习时间权衡

    private var retentionTradeoffView: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            Text("目標記憶保持率（80%〜94%）を引き上げた際の1日あたり平均復習件数の変化を可視化します。")
                .font(.system(size: 12))
                .foregroundStyle(palette.inkSecondary)

            Chart(viewModel.retentionTradeoffPoints) { pt in
                AreaMark(
                    x: .value("目標保持率", Int((pt.targetRetention * 100).rounded())),
                    y: .value("平均復習数", pt.averageDailyReviews)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [palette.vermilion.opacity(0.28), palette.vermilion.opacity(0.02)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                LineMark(
                    x: .value("目標保持率", Int((pt.targetRetention * 100).rounded())),
                    y: .value("平均復習数", pt.averageDailyReviews)
                )
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .foregroundStyle(palette.vermilion)

                PointMark(
                    x: .value("目標保持率", Int((pt.targetRetention * 100).rounded())),
                    y: .value("平均復習数", pt.averageDailyReviews)
                )
                .symbolSize(55)
                .foregroundStyle(pt.targetRetention == 0.90 ? palette.evergreen : palette.vermilion)
                .annotation(position: .top) {
                    Text("\(String(format: "%.1f", pt.averageDailyReviews))枚")
                        .font(KataruTypography.monoMetric(size: 9.5))
                        .foregroundStyle(palette.inkPrimary)
                }
            }
            .chartXScale(domain: 79...95)
            .chartXAxis {
                AxisMarks(values: [80, 85, 88, 90, 92, 94]) { value in
                    AxisGridLine().foregroundStyle(palette.hairline.opacity(0.6))
                    AxisValueLabel {
                        if let pct = value.as(Int.self) {
                            Text("\(pct)%")
                                .font(KataruTypography.monoMetric(size: 10))
                                .foregroundStyle(pct == 90 ? palette.evergreen : palette.inkTertiary)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisGridLine().foregroundStyle(palette.hairline.opacity(0.6))
                    AxisValueLabel {
                        if let count = value.as(Double.self) {
                            Text("\(String(format: "%.0f", count))")
                                .font(KataruTypography.monoMetric(size: 10))
                                .foregroundStyle(palette.inkTertiary)
                        }
                    }
                }
            }
            .frame(height: 196)

            if let balanced = viewModel.retentionTradeoffPoints.first(where: { abs($0.targetRetention - 0.90) < 0.01 }) {
                Text("推奨基準 90%：平均 \(String(format: "%.1f", balanced.averageDailyReviews))件/日（約\(String(format: "%.1f", balanced.averageDailyMinutes))分）— \(balanced.japaneseTierComment)")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(palette.evergreen)
                    .editorialCallout(accentColor: palette.evergreen)
            }
        }
    }

    // MARK: - 视角 C：资格考试本番日预测模拟

    private var examSimulationView: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            examDateSelectorCard

            if let proj = viewModel.examReadinessProjection {
                HStack(spacing: KataruSpacing.sm) {
                    KataruProgressRing(
                        progress: proj.expectedExamDayAverageRetention,
                        centerLabel: JapaneseFormatters.percentageString(proj.expectedExamDayAverageRetention),
                        subtitleLabel: "本番予測",
                        size: 58,
                        lineWidth: 5.5,
                        tone: proj.expectedExamDayAverageRetention >= 0.88 ? .evergreen : .ochre
                    )

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            KataruMetricPill(label: "安全圏", valueText: "\(proj.readyCardCount)枚", tone: .evergreen, compact: true)
                            KataruMetricPill(
                                label: "補強推奨",
                                valueText: "\(proj.atRiskCardCount)枚",
                                tone: proj.atRiskCardCount > 0 ? .vermilion : .evergreen,
                                compact: true
                            )
                        }

                        Text(proj.japaneseReadinessSummary)
                            .font(.system(size: 11.5))
                            .foregroundStyle(palette.inkPrimary)
                            .lineSpacing(3)
                    }
                }

                if !proj.atRiskCards.isEmpty {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("本番までに補強すべき上位概念")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(palette.crimson)

                        ForEach(proj.atRiskCards.prefix(3)) { risk in
                            HStack(spacing: 8) {
                                Text(risk.conceptTitle)
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(palette.inkPrimary)
                                    .lineLimit(1)
                                Spacer()
                                Text("本番 \(JapaneseFormatters.percentageString(risk.projectedExamRetention))")
                                    .font(KataruTypography.monoMetric(size: 11))
                                    .foregroundStyle(palette.crimson)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                                    .fill(palette.sunken)
                            )
                        }
                    }
                }
            }
        }
    }

    private var examCalendar: Calendar {
        Calendar(identifier: .gregorian)
    }

    private var remainingDaysToExam: Int {
        let todayStart = examCalendar.startOfDay(for: Date())
        let targetStart = examCalendar.startOfDay(for: viewModel.targetExamDate)
        return max(0, examCalendar.dateComponents([.day], from: todayStart, to: targetStart).day ?? 0)
    }

    private var examDateSelectorCard: some View {
        let daysLeft = remainingDaysToExam
        let milestoneDays = [14, 30, 60, 90]
        let stepDeltas = [-7, -1, 1, 7]

        return VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack(alignment: .center, spacing: 8) {
                Label("試験本番日の設定", systemImage: "calendar.badge.checkmark")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(palette.inkSecondary)

                Spacer(minLength: 4)

                Text("本番まで あと \(daysLeft)日")
                    .font(KataruTypography.monoMetric(size: 11))
                    .foregroundStyle(palette.vermilionReadable)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3.5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(palette.vermilionSoft)
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(palette.vermilionReadable.opacity(0.32), lineWidth: 0.9)
                            )
                    )
            }

            Text(JapaneseFormatters.fullDateWithWeekday(viewModel.targetExamDate))
                .font(KataruTypography.editorialTitle(scale: 0.88))
                .monospacedDigit()
                .foregroundStyle(palette.inkPrimary)

            // クイック節目プリセット（14 / 30 / 60 / 90日後）
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(milestoneDays, id: \.self) { days in
                        let isSelected = (daysLeft == days)
                        Button {
                            setExamDate(daysFromToday: days)
                        } label: {
                            Text("\(days)日後")
                                .font(KataruTypography.monoMetric(size: 11))
                                .foregroundStyle(isSelected ? palette.onAccentInk : palette.inkSecondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(isSelected ? palette.vermilion : palette.surfaceElevated)
                                        .overlay(
                                            Capsule(style: .continuous)
                                                .strokeBorder(isSelected ? palette.vermilion : palette.hairline, lineWidth: 0.9)
                                        )
                                )
                        }
                        .buttonStyle(TactilePressButtonStyle())
                    }
                }
            }

            // 微調整ステッパーカプセル（-7日 / -1日 / +1日 / +7日）
            HStack(spacing: 6) {
                ForEach(stepDeltas, id: \.self) { delta in
                    let isDecrement = delta < 0
                    let isDisabled = isDecrement && daysLeft <= 0
                    let label = delta > 0 ? "+\(delta)日" : "\(delta)日"

                    Button {
                        shiftExamDate(byDays: delta)
                    } label: {
                        Text(label)
                            .font(KataruTypography.monoMetric(size: 11))
                            .foregroundStyle(
                                isDisabled
                                    ? palette.inkTertiary.opacity(0.55)
                                    : (isDecrement ? palette.inkPrimary : palette.indigoReadable)
                            )
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(palette.surface)
                                    .overlay(
                                        Capsule(style: .continuous)
                                            .strokeBorder(palette.hairline, lineWidth: 0.9)
                                    )
                            )
                    }
                    .buttonStyle(TactilePressButtonStyle(pressedScale: 0.94))
                    .disabled(isDisabled)
                    .accessibilityLabel("試験日を\(label)変更")
                }
            }
        }
        .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.sm)
    }

    private func setExamDate(daysFromToday days: Int) {
        let clamped = max(0, min(1095, days))
        guard let nextDate = examCalendar.date(byAdding: .day, value: clamped, to: Date()) else { return }
        withAnimation(KataruMotion.snappySpring) {
            viewModel.targetExamDate = nextDate
        }
    }

    private func shiftExamDate(byDays delta: Int) {
        let now = Date()
        let maxDate = examCalendar.date(byAdding: .day, value: 1095, to: now) ?? viewModel.targetExamDate
        let shifted = examCalendar.date(byAdding: .day, value: delta, to: viewModel.targetExamDate) ?? viewModel.targetExamDate
        let clamped = min(maxDate, max(now, shifted))
        withAnimation(KataruMotion.snappySpring) {
            viewModel.targetExamDate = clamped
        }
    }
}

/// 【职责说明】：Swift Charts 图表 3 — 6 大学科 L0–L3 掌握度堆叠分布图及分学科详细指标切片卡片。
/// 【设计模式】：分布矩阵图表组件 (Stacked Mastery Distribution Chart)。
/// 【设计原则】：遵循单一职责原则(SRP)与全双模式语义着色规范。
public struct DisciplineMasteryStackedChartCard: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Bindable private var viewModel: MemoryInsightsViewModel

    /// 初始化六大学科 L0–L3 掌握度堆叠分布图。
    ///
    /// 【业务意图】：横跨 IT・法律・会計・看護・物理統計・古文日本史 六大学科，量化呈现各领域真正的因果达人分布。
    /// 【边界条件】：所有空学科维持 0 值占位行，不压缩纵轴类别。
    /// 【副作用说明】：点选学科磁贴仅高亮局部统计筛选。
    public init(viewModel: MemoryInsightsViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Label("6大学科 L0–L3 習得分布", systemImage: "chart.bar.xaxis")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.evergreen)

                Spacer()

                KataruMetricPill(
                    label: "L3達人率",
                    valueText: JapaneseFormatters.percentageString(viewModel.l3MasteryRatio),
                    tone: .vermilion,
                    compact: true
                )
            }

            // Swift Charts 水平堆叠条形图
            Chart(viewModel.disciplineChartSegments) { seg in
                BarMark(
                    x: .value("概念数", seg.conceptCount),
                    y: .value("学科", seg.disciplineShortLabel)
                )
                .foregroundStyle(by: .value("習得レベル", seg.masteryLevel.japaneseTitle))
                .cornerRadius(3)
            }
            .chartForegroundStyleScale([
                MasteryLevel.l3TransferMastery.japaneseTitle: palette.vermilion,
                MasteryLevel.l2CausalClosure.japaneseTitle: palette.evergreen,
                MasteryLevel.l1JargonEcho.japaneseTitle: palette.ochre,
                MasteryLevel.l0Unstarted.japaneseTitle: palette.inkTertiary.opacity(0.45)
            ])
            .chartXAxis {
                AxisMarks { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6))
                        .foregroundStyle(palette.hairline.opacity(0.7))
                    AxisValueLabel {
                        if let count = value.as(Int.self) {
                            Text("\(count)件")
                                .font(KataruTypography.monoMetric(size: 10))
                                .foregroundStyle(palette.inkTertiary)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks { value in
                    AxisValueLabel {
                        if let label = value.as(String.self) {
                            Text(label)
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(palette.inkPrimary)
                        }
                    }
                }
            }
            .chartLegend(position: .top, alignment: .leading, spacing: 10)
            .frame(height: 224)

            // 学科分卡片密度概览网格
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: horizontalSizeClass == .regular ? 220 : 155), spacing: KataruSpacing.xs)],
                spacing: KataruSpacing.xs
            ) {
                ForEach(viewModel.disciplineSummaries) { summary in
                    disciplineSummaryTile(summary)
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func disciplineSummaryTile(_ summary: DisciplineProgressSummary) -> some View {
        let tone = palette.color(for: summary.discipline)
        let isFocused = (viewModel.selectedDisciplineFilter == summary.discipline)

        return Button {
            withAnimation(KataruMotion.snappySpring) {
                viewModel.selectedDisciplineFilter = isFocused ? nil : summary.discipline
            }
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 5) {
                    Image(systemName: summary.discipline.symbolName)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(tone)
                    Text(summary.discipline.shortJapaneseTitle)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(palette.inkPrimary)
                        .lineLimit(1)
                    Spacer()
                    if summary.dueReviewCount > 0 {
                        Text("待\(summary.dueReviewCount)")
                            .font(KataruTypography.monoMetric(size: 10))
                            .foregroundStyle(palette.vermilion)
                    }
                }

                MasteryDistributionRibbon(
                    l0Count: summary.l0Count,
                    l1Count: summary.l1Count,
                    l2Count: summary.l2Count,
                    l3Count: summary.l3Count
                )

                HStack {
                    Text("閉環率 \(JapaneseFormatters.percentageString(summary.closureOrMasteryRatio))")
                        .font(KataruTypography.monoMetric(size: 10.5))
                        .foregroundStyle(palette.evergreen)
                    Spacer()
                    if summary.averageFeynmanScore > 0 {
                        Text("平均 \(Int(summary.averageFeynmanScore.rounded()))点")
                            .font(KataruTypography.monoMetric(size: 10.5))
                            .foregroundStyle(palette.inkSecondary)
                    }
                }
            }
            .padding(KataruSpacing.xs)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                    .fill(isFocused ? tone.opacity(palette.isDark ? 0.16 : 0.08) : palette.sunken)
                    .overlay(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .strokeBorder(isFocused ? tone : palette.hairline, lineWidth: isFocused ? 1.3 : 0.8)
                    )
            )
        }
        .buttonStyle(TactilePressButtonStyle())
    }
}
