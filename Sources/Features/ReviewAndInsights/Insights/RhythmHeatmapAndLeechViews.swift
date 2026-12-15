import SwiftUI
import Charts

/// 【职责说明】：学习节律热力图（28天画布 + 12周交互矩阵）、24小时昼夜认知曲线、练习模式效能对比与「沼ハマり（Leech）」顽固概念救济工作台。
/// 【设计模式】：复合统计诊断展示组件族 (Rhythm & Leech Remediation Views)。
/// 【设计原则】：遵循单一职责原则(SRP)与双模式色彩语义规范，支持从卡点一键跳转「執筆工房」重塑比喻。
public struct RhythmHeatmapAndLeechViews: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Bindable private var viewModel: MemoryInsightsViewModel
    private let onLaunchArenaRescue: (UUID, ReviewPracticeMode) -> Void

    /// 初始化节律热力图与沼ハマり救济组合面板。
    ///
    /// 【业务意图】：既通过和纸朱印热力矩阵激励每日输出，又精准捕获死记硬背的卡点概念并给出直达写作工房的救济通道。
    /// 【边界条件】：各子模块对空日志、零卡点状态均安全渲染完整引导语。
    /// 【副作用说明】：按钮点击触发导航跳转至「執筆工房」或切换复盘竞技场模式。
    public init(
        viewModel: MemoryInsightsViewModel,
        onLaunchArenaRescue: @escaping (UUID, ReviewPracticeMode) -> Void
    ) {
        self.viewModel = viewModel
        self.onLaunchArenaRescue = onLaunchArenaRescue
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.md) {
            if horizontalSizeClass == .regular {
                HStack(alignment: .top, spacing: KataruSpacing.md) {
                    Washi28DayHeatmapCanvas(dailyCounts: viewModel.dailyCounts28Days)
                        .frame(maxWidth: .infinity)

                    if let matrix = viewModel.heatmapMatrix12Weeks {
                        TwelveWeekHeatmapInteractiveCard(
                            matrix: matrix,
                            inspectedCell: $viewModel.inspectedHeatmapCell
                        )
                        .frame(maxWidth: .infinity)
                    }
                }
            } else {
                Washi28DayHeatmapCanvas(dailyCounts: viewModel.dailyCounts28Days)

                if let matrix = viewModel.heatmapMatrix12Weeks {
                    TwelveWeekHeatmapInteractiveCard(
                        matrix: matrix,
                        inspectedCell: $viewModel.inspectedHeatmapCell
                    )
                }
            }

            if let rhythm = viewModel.cognitiveRhythmReport {
                CognitiveRhythmAndModeCard(
                    rhythmReport: rhythm,
                    fatigueReport: viewModel.fatigueDriftReport,
                    modeEfficacyItems: viewModel.modeEfficacyItems
                )
            }

            LeechRescueListCard(
                leechItems: viewModel.leechItems,
                watchCandidates: viewModel.watchCandidates,
                onJumpToStudio: { conceptId in
                    viewModel.jumpToStudioForMetaphorRescue(conceptId: conceptId)
                },
                onJumpToGraph: { conceptId in
                    viewModel.jumpToGraphForRescue(conceptId: conceptId)
                },
                onLaunchArenaRescue: onLaunchArenaRescue
            )
        }
    }
}

/// 【职责说明】：12 周（84 天）月曜起始和纸朱印热力矩阵交互卡片（带月份跨列锚标、点击逐日详情与连续动能总结）。
/// 【设计模式】：矩阵交互热力视图 (Interactive Heatmap Matrix Card)。
/// 【设计原则】：遵循单一职责原则(SRP)与 100% 日语日历组版规范。
public struct TwelveWeekHeatmapInteractiveCard: View {
    @Environment(\.kataruPalette) private var palette
    private let matrix: StudyHeatmapMatrix
    @Binding private var inspectedCell: HeatmapCell?

    /// 初始化 12 周互动热力图卡片。
    ///
    /// 【业务意图】：在 28 天总览之外提供长达一个季度（84天）的学习节奏全景与单日详细复盘/口述统计点击查看。
    /// 【边界条件】：矩阵固定为 12 列 × 7 行，空单元格点击亦安全展示当日记录提示。
    /// 【副作用说明】：点选格子更新 `inspectedCell` 绑定状态。
    public init(matrix: StudyHeatmapMatrix, inspectedCell: Binding<HeatmapCell?>) {
        self.matrix = matrix
        self._inspectedCell = inspectedCell
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack(alignment: .center, spacing: 6) {
                Label("12週間の学習リズム（84日）", systemImage: "square.grid.3x3.fill")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)

                Spacer()

                KataruMetricPill(
                    label: "最長",
                    valueText: "\(matrix.longestStreakDays)日",
                    tone: .evergreen,
                    compact: true
                )
                KataruMetricPill(
                    label: "稼働",
                    valueText: "\(matrix.totalActiveDays)日",
                    tone: .indigo,
                    compact: true
                )
            }

            // 顶部月份位置标注行
            HStack(spacing: 4) {
                Text("")
                    .frame(width: 16)
                ForEach(0..<matrix.columns.count, id: \.self) { col in
                    let marker = matrix.monthMarkers.first { $0.weekColumnIndex == col }
                    Text(marker?.japaneseMonthLabel ?? "")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(palette.inkTertiary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .lineLimit(1)
                }
            }

            // 12 列 × 7 行网格
            HStack(alignment: .top, spacing: 4) {
                VStack(spacing: 3.5) {
                    ForEach(0..<7, id: \.self) { row in
                        Text(matrix.weekdayRowLabels[row])
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(palette.inkTertiary)
                            .frame(width: 16, height: 14)
                    }
                }

                ForEach(0..<matrix.columns.count, id: \.self) { col in
                    VStack(spacing: 3.5) {
                        ForEach(matrix.columns[col]) { cell in
                            let isChosen = (inspectedCell?.id == cell.id)
                            Button {
                                withAnimation(KataruMotion.snappySpring) {
                                    inspectedCell = isChosen ? nil : cell
                                }
                            } label: {
                                RoundedRectangle(cornerRadius: 3, style: .continuous)
                                    .fill(cellFillColor(for: cell))
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 14)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                                            .strokeBorder(
                                                isChosen ? palette.inkPrimary : (cell.intensityLevel == 0 && !cell.isFuturePadding ? palette.hairline.opacity(0.6) : Color.clear),
                                                lineWidth: isChosen ? 1.4 : 0.6
                                            )
                                    )
                            }
                            .buttonStyle(.plain)
                            .disabled(cell.isFuturePadding)
                            .accessibilityLabel(cell.japaneseTooltip)
                        }
                    }
                }
            }

            // 点选日详情或总体动能摘要
            if let cell = inspectedCell {
                HStack(spacing: 6) {
                    Circle()
                        .fill(cellFillColor(for: cell))
                        .frame(width: 8, height: 8)
                    Text(cell.japaneseTooltip)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(palette.inkPrimary)
                    Spacer()
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                        .fill(palette.sunken)
                )
            } else {
                Text(matrix.japaneseMomentumSummary)
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.inkSecondary)
                    .lineSpacing(3)
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
    }

    private func cellFillColor(for cell: HeatmapCell) -> Color {
        if cell.isFuturePadding {
            return palette.sunken.opacity(0.35)
        }
        switch cell.intensityLevel {
        case 0: return palette.sunken
        case 1: return palette.indigo.opacity(palette.isDark ? 0.34 : 0.24)
        case 2: return palette.evergreen.opacity(palette.isDark ? 0.56 : 0.48)
        case 3: return palette.evergreen.opacity(palette.isDark ? 0.85 : 0.78)
        default: return palette.vermilion.opacity(palette.isDark ? 0.90 : 0.86)
        }
    }
}

/// 【职责说明】：24 小时昼夜认知峰值曲线、练习模式定着效能对比与连续会话疲劳拐点分析面板。
/// 【设计模式】：认知科学与效率分析视图 (Cognitive Rhythm Chart Card)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct CognitiveRhythmAndModeCard: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let rhythmReport: CognitiveRhythmReport
    private let fatigueReport: SessionFatigueDriftReport?
    private let modeEfficacyItems: [PracticeModeEfficacyItem]

    /// 初始化认知节律与模式效率分析卡片。
    ///
    /// 【业务意图】：帮助考证用户了解自己一天中最清醒的黄金 2 小时，以及三种复盘模式各自的记忆回报率。
    /// 【边界条件】：在历史日志不足 8 条时显示温和过渡态但不隐去现有柱线。
    /// 【副作用说明】：纯视图渲染，无状态修改。
    public init(
        rhythmReport: CognitiveRhythmReport,
        fatigueReport: SessionFatigueDriftReport?,
        modeEfficacyItems: [PracticeModeEfficacyItem]
    ) {
        self.rhythmReport = rhythmReport
        self.fatigueReport = fatigueReport
        self.modeEfficacyItems = modeEfficacyItems
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack(spacing: 8) {
                Label("昼夜認知リズム＆モード効能", systemImage: "sun.and.horizon.fill")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.ochre)

                Spacer()

                Text(rhythmReport.chronotype.japaneseTitle)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(palette.vermilion)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3.5)
                    .background(Capsule(style: .continuous).fill(palette.vermilionSoft))
            }

            if horizontalSizeClass == .regular {
                HStack(alignment: .top, spacing: KataruSpacing.md) {
                    hourlyRhythmChartSection
                        .frame(maxWidth: .infinity)
                    modeAndFatigueComparisonSection
                        .frame(maxWidth: .infinity)
                }
            } else {
                hourlyRhythmChartSection
                WashiKeisenDivider()
                modeAndFatigueComparisonSection
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private var hourlyRhythmChartSection: some View {
        let peakStart = rhythmReport.peakStartHour
        let peakEnd = min(23, peakStart + 2)

        return VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack {
                Text("時間帯別 記憶想起効率")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(palette.inkPrimary)
                Spacer()
                KataruMetricPill(
                    label: "黄金帯",
                    valueText: rhythmReport.peakWindowLabel,
                    tone: .ochre,
                    compact: true
                )
            }

            Chart {
                RectangleMark(
                    xStart: .value("開始時", peakStart),
                    xEnd: .value("終了時", peakEnd),
                    yStart: .value("下限", 0),
                    yEnd: .value("上限", 100)
                )
                .foregroundStyle(palette.ochre.opacity(palette.isDark ? 0.18 : 0.13))

                ForEach(rhythmReport.hourlyStats) { stat in
                    AreaMark(
                        x: .value("時刻", stat.hour),
                        y: .value("効率", stat.cognitiveEfficiencyScore)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [palette.ochre.opacity(0.32), palette.ochre.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("時刻", stat.hour),
                        y: .value("効率", stat.cognitiveEfficiencyScore)
                    )
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))
                    .foregroundStyle(palette.ochre)
                }
            }
            .chartYScale(domain: 0...100)
            .chartXScale(domain: 0...23)
            .chartXAxis {
                AxisMarks(values: [0, 6, 12, 18, 23]) { value in
                    AxisGridLine().foregroundStyle(palette.hairline.opacity(0.5))
                    AxisValueLabel {
                        if let hr = value.as(Int.self) {
                            Text("\(hr)時")
                                .font(KataruTypography.monoMetric(size: 9.5))
                                .foregroundStyle(palette.inkTertiary)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading, values: [0, 50, 100]) { value in
                    AxisGridLine().foregroundStyle(palette.hairline.opacity(0.6))
                    AxisValueLabel {
                        if let sc = value.as(Int.self) {
                            Text("\(sc)")
                                .font(KataruTypography.monoMetric(size: 9.5))
                                .foregroundStyle(palette.inkTertiary)
                        }
                    }
                }
            }
            .frame(height: 150)

            Text(rhythmReport.chronotype.japaneseAdvice)
                .font(.system(size: 11.5))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(3)
        }
    }

    private var modeAndFatigueComparisonSection: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            Text("練習モード別の定着効能")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(palette.inkPrimary)

            ForEach(modeEfficacyItems) { item in
                HStack(spacing: 8) {
                    Text(item.mode.japaneseTitle)
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(palette.inkPrimary)
                        .frame(width: 114, alignment: .leading)
                        .lineLimit(1)

                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule(style: .continuous)
                                .fill(palette.sunken)
                            Capsule(style: .continuous)
                                .fill(item.passRate >= 0.78 ? palette.evergreen : palette.indigo)
                                .frame(width: max(4, proxy.size.width * min(1.0, item.passRate)))
                        }
                    }
                    .frame(height: 8)

                    Text(item.totalAttempts > 0 ? "\(JapaneseFormatters.percentageString(item.passRate)) (\(item.totalAttempts)回)" : "未実施")
                        .font(KataruTypography.monoMetric(size: 10.5))
                        .foregroundStyle(palette.inkSecondary)
                        .frame(width: 78, alignment: .trailing)
                }
                .padding(.vertical, 3)
            }

            if let fatigue = fatigueReport {
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Label("推奨連続セット上限", systemImage: "battery.75percent")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(palette.evergreen)
                        Spacer()
                        Text("1セット \(fatigue.recommendedOptimalBurstCards)枚目安")
                            .font(KataruTypography.monoMetric(size: 11))
                            .foregroundStyle(palette.inkPrimary)
                    }

                    Text(fatigue.japaneseFatigueAdvice)
                        .font(.system(size: 11.5))
                        .foregroundStyle(palette.inkSecondary)
                        .lineSpacing(3)
                }
                .padding(KataruSpacing.xs)
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .fill(palette.sunken)
                )
            }
        }
    }
}

/// 【职责说明】：「沼ハマり（Leech）」顽固遗忘停滞 L1 概念救济清单卡片，提供根因分诊、推荐救济模式及一键跳转「執筆工房」重塑比喻。
/// 【设计模式】：行动救济列表卡片 (Remediation Action List Card)。
/// 【设计原则】：遵循单一职责原则(SRP)与高对比朱印交互规范（`palette.onAccentInk`）。
public struct LeechRescueListCard: View {
    @Environment(\.kataruPalette) private var palette
    private let leechItems: [LeechDiagnosticItem]
    private let watchCandidates: [LeechWatchCandidate]
    private let onJumpToStudio: (UUID) -> Void
    private let onJumpToGraph: (UUID) -> Void
    private let onLaunchArenaRescue: (UUID, ReviewPracticeMode) -> Void

    /// 初始化沼ハマり（Leech）救济清单卡片。
    ///
    /// 【业务意图】：主动拦截在 L1 反复挫败的顽固概念，指引学习者回到「執筆工房」重写生活比喻或回「図解盤」补充前置因果节点。
    /// 【边界条件】：无高危沼卡时自动切换显示常磐绿无卡点表彰与轻度关注列表。
    /// 【副作用说明】：按钮点击触发外层工作区导航或竞技场聚焦。
    public init(
        leechItems: [LeechDiagnosticItem],
        watchCandidates: [LeechWatchCandidate],
        onJumpToStudio: @escaping (UUID) -> Void,
        onJumpToGraph: @escaping (UUID) -> Void,
        onLaunchArenaRescue: @escaping (UUID, ReviewPracticeMode) -> Void
    ) {
        self.leechItems = leechItems
        self.watchCandidates = watchCandidates
        self.onJumpToStudio = onJumpToStudio
        self.onJumpToGraph = onJumpToGraph
        self.onLaunchArenaRescue = onLaunchArenaRescue
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Label("沼ハマり（Leech）救済リスト", systemImage: "lifepreserver.fill")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(leechItems.isEmpty ? palette.evergreen : palette.crimson)

                Spacer()

                KataruMetricPill(
                    label: "要救済",
                    valueText: "\(leechItems.count)件",
                    tone: leechItems.isEmpty ? .evergreen : .crimson,
                    compact: true
                )
            }

            if leechItems.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(palette.evergreen)
                        Text("現在、深刻な「沼ハマり（繰り返し忘却）」概念はありません。")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(palette.inkPrimary)
                    }
                    Text("暗記ループに陥る前に、平易な言葉と因果図解へ着実に翻訳できています。")
                        .font(.system(size: 12))
                        .foregroundStyle(palette.inkSecondary)
                }
                .padding(KataruSpacing.sm)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .fill(palette.evergreenSoft)
                )
            } else {
                Text("繰り返し忘却し L1（用語暗記）に留まっている概念です。回数だけ増やさず、比喩の作り直しや図解の前提補完で突破しましょう。")
                    .font(.system(size: 12))
                    .foregroundStyle(palette.inkSecondary)
                    .lineSpacing(3.5)

                ForEach(leechItems) { item in
                    leechDiagnosticRow(item)
                }
            }

            if !watchCandidates.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("先行ケア推奨（L1停滞・過去のつまずき履歴）")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.ochre)

                    ForEach(watchCandidates.prefix(4)) { watch in
                        HStack(spacing: 8) {
                            MasteryStampView(mastery: watch.masteryLevel, style: .compactPill)

                            VStack(alignment: .leading, spacing: 1) {
                                Text(watch.conceptTitle)
                                    .font(.system(size: 12.5, weight: .bold))
                                    .foregroundStyle(palette.inkPrimary)
                                    .lineLimit(1)
                                Text(watch.reasonJapanese)
                                    .font(.system(size: 11))
                                    .foregroundStyle(palette.inkSecondary)
                                    .lineLimit(2)
                            }

                            Spacer(minLength: 4)

                            Button {
                                onJumpToStudio(watch.conceptId)
                            } label: {
                                Text("執筆工房へ")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(palette.indigo)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 5)
                                    .background(Capsule(style: .continuous).fill(palette.indigoSoft))
                            }
                            .buttonStyle(TactilePressButtonStyle())
                        }
                        .padding(8)
                        .background(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .fill(palette.sunken)
                        )
                    }
                }
                .padding(.top, 4)
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func leechDiagnosticRow(_ item: LeechDiagnosticItem) -> some View {
        let severityInt = Int(item.swampSeverityScore.rounded())

        return VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack(alignment: .center, spacing: 6) {
                Text(item.causeCategory.japaneseTitle)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(palette.crimson)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule(style: .continuous).fill(palette.crimsonSoft))

                MasteryStampView(mastery: item.currentMastery, style: .compactPill)

                Spacer()

                KataruMetricPill(
                    label: "沼度",
                    valueText: "\(severityInt)",
                    tone: severityInt >= 70 ? .crimson : .ochre,
                    compact: true
                )
            }

            HStack(alignment: .firstTextBaseline) {
                Text(item.conceptTitle)
                    .font(KataruTypography.editorialTitle(scale: 0.84))
                    .foregroundStyle(palette.inkPrimary)
                Spacer()
                Text("忘却 \(item.totalLapses)回 / 復習 \(item.totalReps)回")
                    .font(KataruTypography.monoMetric(size: 11))
                    .foregroundStyle(palette.inkTertiary)
            }

            Text(item.japaneseDiagnosis)
                .font(.system(size: 12))
                .foregroundStyle(palette.inkSecondary)

            Text(item.japaneseRescuePrescription)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(palette.inkPrimary)
                .lineSpacing(3.5)
                .editorialCallout(accentColor: palette.crimson)

            // 救济直达行动钮：一键跳转「執筆工房」重塑比喻 / 切入推荐复盘模式
            HStack(spacing: KataruSpacing.xs) {
                Button {
                    onJumpToStudio(item.conceptId)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "pencil.and.sparkles")
                            .font(.system(size: 11.5, weight: .bold))
                        Text("執筆工房で比喩を作り直す")
                            .font(.system(size: 12, weight: .bold))
                    }
                    .foregroundStyle(palette.onAccentInk)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        Capsule(style: .continuous)
                            .fill(palette.vermilion)
                    )
                }
                .buttonStyle(TactilePressButtonStyle())

                Button {
                    onLaunchArenaRescue(item.conceptId, item.recommendedPracticeMode)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.clockwise.circle.fill")
                            .font(.system(size: 11.5))
                        Text(item.recommendedPracticeMode.japaneseTitle)
                            .font(.system(size: 11.5, weight: .bold))
                    }
                    .foregroundStyle(palette.indigo)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(
                        Capsule(style: .continuous)
                            .fill(palette.indigoSoft)
                    )
                }
                .buttonStyle(TactilePressButtonStyle())

                if item.causeCategory == .missingPrerequisite {
                    Spacer(minLength: 2)
                    Button {
                        onJumpToGraph(item.conceptId)
                    } label: {
                        Image(systemName: "point.3.connected.trianglepath.dotted")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(palette.inkSecondary)
                            .padding(8)
                            .background(Circle().fill(palette.surface))
                    }
                    .buttonStyle(TactilePressButtonStyle())
                    .accessibilityLabel("図解盤で前提ノードを確認")
                }
            }
            .padding(.top, 2)
        }
        .padding(KataruSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                .fill(palette.surfaceElevated)
                .overlay(
                    RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                        .strokeBorder(palette.crimson.opacity(palette.isDark ? 0.45 : 0.30), lineWidth: 1.0)
                )
        )
    }
}
