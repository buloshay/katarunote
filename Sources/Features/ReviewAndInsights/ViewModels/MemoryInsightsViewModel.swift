import Foundation
import SwiftUI

/// 【职责说明】：记忆与习得洞察工作台视图模型，协调 `ForgettingCurveSampler`、`FSRS5SchedulerEngine` 与 `LeechAndRhythmAnalyzer` 驱动全套 Swift Charts 与卡点救济清单。
/// 【设计模式】：外观视图模型 (Analytics Facade ViewModel)。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)，所有量化计算均委托纯净引擎执行，视图仅绑定只读投影结果。
@Observable
@MainActor
public final class MemoryInsightsViewModel {
    private let workspace: KataruWorkspaceViewModel
    private let router: AppRouter

    // MARK: - 曲线与预测配置状态

    /// 忘却曲线当前选定观察的概念 ID。
    public var selectedCurveConceptId: UUID? {
        didSet {
            guard oldValue != selectedCurveConceptId else { return }
            recomputeForgettingCurves()
        }
    }

    /// 忘却曲线展示模式（单概念 30 天 / 4 档对比 / 全盘平均）。
    public var curveViewMode: ForgettingCurveViewMode = .selectedConcept {
        didSet { recomputeForgettingCurves() }
    }

    /// 未来负荷分析模式（30日負荷予測 / 保持率トレードオフ / 試験日シミュレーション）。
    public var workloadViewMode: WorkloadForecastViewMode = .dailyLoad30Days {
        didSet { recomputeWorkloadAndExam() }
    }

    /// 预测柱状图选用的 FSRS 调度策略预设（方便比较直前期 vs 长期合格）。
    public var forecastPreset: FSRSStudyPreset = .longTermQualification {
        didSet { recomputeWorkloadAndExam() }
    }

    /// 资格考试目标日期（默认距今 21 天）。
    public var targetExamDate: Date = Calendar(identifier: .gregorian).date(byAdding: .day, value: 21, to: Date()) ?? Date() {
        didSet { recomputeWorkloadAndExam() }
    }

    /// 考试当日要求的安全最低保持率门槛（默认 88%）。
    public var examSafeRetentionThreshold: Double = 0.88 {
        didSet { recomputeWorkloadAndExam() }
    }

    /// 学科分布图中当前点选高亮过滤的学科。
    public var selectedDisciplineFilter: StudyDiscipline?

    // MARK: - 交互式图表面板点选状态

    /// 忘却曲线图表用户手指滑动查看的天数下标（0〜30）。
    public var inspectedCurveDay: Double?

    /// 负荷预测柱状图用户点选的日历日期。
    public var inspectedForecastDate: Date?

    /// 12 周和纸热力图中用户点选查看详情的单元格。
    public var inspectedHeatmapCell: HeatmapCell?

    // MARK: - 引擎输出投影缓存

    /// 单卡或全盘 30 日记忆保持率采样点。
    public var activeForgettingCurve: [ForgettingCurvePoint] = []

    /// 4 档评级推演多线对比数据（扁平化方便 Swift Charts 直接绘图）。
    public var comparativeSeriesPoints: [ComparativeCurveSeriesPoint] = []

    /// 当前概念卡的黄金复习窗口解析结果（`0.85〜0.92`）。
    public var activeGoldenWindow: GoldenReviewWindow?

    /// 当前概念卡的关键保持率时间里程碑（95%/92%/90%/85%/70%/50%半衰期）。
    public var activeMilestones: RetentionMilestoneSchedule?

    /// 全卡片池当前记忆健康摘要。
    public var deckRetentionSummary: DeckRetentionSummary?

    /// 未来 30 日每日复习负荷柱状图序列。
    public var dailyWorkloadForecast: [DailyForecastPoint] = []

    /// 目标保持率（80%〜94%）与每日学习时间权衡采样序列。
    public var retentionTradeoffPoints: [RetentionWorkloadTradeoffPoint] = []

    /// 考试当日就绪度推演及高危补强列表。
    public var examReadinessProjection: ExamReadinessProjection?

    /// 6 大学科 × L0–L3 掌握度堆叠图表数据。
    public var disciplineChartSegments: [DisciplineChartSegment] = []

    /// 过去 28 天每日复习活跃计数（驱动 `Washi28DayHeatmapCanvas`）。
    public var dailyCounts28Days: [Int] = Array(repeating: 0, count: 28)

    /// 12 周（84 天）完整日语热力矩阵与连击动能。
    public var heatmapMatrix12Weeks: StudyHeatmapMatrix?

    /// 昼夜 24 小时与星期认知效率节律报告。
    public var cognitiveRhythmReport: CognitiveRhythmReport?

    /// 连续会话疲劳拐点分析。
    public var fatigueDriftReport: SessionFatigueDriftReport?

    /// 三种主动召回模式效能对比。
    public var modeEfficacyItems: [PracticeModeEfficacyItem] = []

    /// 检出的“沼ハマり（Leech）”顽固卡点概念清单。
    public var leechItems: [LeechDiagnosticItem] = []

    /// 尚不构成高危沼卡但值得留意的次级关注概念。
    public var watchCandidates: [LeechWatchCandidate] = []

    // MARK: - 构造器

    /// 初始化记忆与习得洞察视图模型。
    ///
    /// 【业务意图】：绑定工作区容器与导航器，在构造瞬间完成首轮全量洞察数据演算。
    /// 【边界条件】：若工作区尚无概念，安全产出一组空态占位值不触发除零崩溃。
    /// 【副作用说明】：计算全部图表投影缓存。
    public init(workspace: KataruWorkspaceViewModel, router: AppRouter) {
        self.workspace = workspace
        self.router = router
        rebuildAllInsights()
    }

    // MARK: - 只读汇总属性

    /// 学习者昵称。
    public var learnerName: String {
        workspace.profile.displayName
    }

    /// 连续学习天数（取配置记录与热力矩阵真实计算较大者保证严谨）。
    public var effectiveStreakDays: Int {
        max(workspace.profile.streakDays, heatmapMatrix12Weeks?.currentStreakDays ?? 0)
    }

    /// 历史总概念数。
    public var totalConceptCount: Int {
        workspace.concepts.count
    }

    /// 已获 L3 达人印章数量。
    public var masteredL3Count: Int {
        workspace.masteredL3Count
    }

    /// L3 达人占比（0.0~1.0）。
    public var l3MasteryRatio: Double {
        guard totalConceptCount > 0 else { return 0.0 }
        return Double(masteredL3Count) / Double(totalConceptCount)
    }

    /// 当前待复盘卡片数。
    public var dueTodayCount: Int {
        let now = Date()
        return workspace.reviewCards.filter { $0.dueDate <= now }.count
    }

    /// 累计复盘日志总数。
    public var totalReviewLogsCount: Int {
        workspace.reviewLogs.count
    }

    /// 所有学科进度摘要集合。
    public var disciplineSummaries: [DisciplineProgressSummary] {
        workspace.disciplineSummaries
    }

    /// 当前忘却曲线正在审视的概念对象。
    public var selectedCurveConcept: ConceptUnit? {
        if let selectedCurveConceptId,
           let found = workspace.concepts.first(where: { $0.id == selectedCurveConceptId }) {
            return found
        }
        return workspace.activeConcept ?? workspace.concepts.first
    }

    /// 当前用于卡片列表选择的有序概念（优先突出正在黄金窗口、L1 顽固概念或用户活跃概念）。
    public var selectableConceptsForCurve: [ConceptUnit] {
        workspace.concepts
    }

    /// 根据当前手指悬浮天数查找距离最近的曲线数据点。
    public var inspectedCurvePoint: ForgettingCurvePoint? {
        guard let targetDay = inspectedCurveDay, !activeForgettingCurve.isEmpty else { return nil }
        return activeForgettingCurve.min {
            abs($0.dayOffsetFromAnchor - targetDay) < abs($1.dayOffsetFromAnchor - targetDay)
        }
    }

    /// 根据当前手指点选日期查找负荷预测数据点。
    public var inspectedForecastPoint: DailyForecastPoint? {
        guard let targetDate = inspectedForecastDate, !dailyWorkloadForecast.isEmpty else { return nil }
        let cal = Calendar(identifier: .gregorian)
        return dailyWorkloadForecast.min {
            abs($0.date.timeIntervalSince(targetDate)) < abs($1.date.timeIntervalSince(targetDate))
        } ?? dailyWorkloadForecast.first { cal.isDate($0.date, inSameDayAs: targetDate) }
    }

    /// 未来 30 天预测总复习任务件数。
    public var totalProjectedReviews30Days: Int {
        dailyWorkloadForecast.reduce(0) { $0 + $1.dueCount }
    }

    /// 未来 30 天预计最高单日峰值负荷件数。
    public var peakDailyLoadCount: Int {
        dailyWorkloadForecast.map(\.dueCount).max() ?? 0
    }

    /// 未来 30 天每日平均复盘件数。
    public var averageDailyLoadCount: Double {
        guard !dailyWorkloadForecast.isEmpty else { return 0.0 }
        return Double(totalProjectedReviews30Days) / Double(dailyWorkloadForecast.count)
    }

    // MARK: - 全量分析重建与交互动作

    /// 全量刷新忘却曲线、30 天预测、学科分布、热力图、认知节律及“沼ハマり”救济清单。
    ///
    /// 【业务意图】：当切入洞察页或复盘/编辑产生新数据时，保持所有可视化图形绝对实时准确。
    /// 【边界条件】：在空数据集下返回安全默认值而不崩溃。
    /// 【副作用说明】：刷新视图模型内部所有只读统计缓存。
    public func rebuildAllInsights() {
        if selectedCurveConceptId == nil {
            selectedCurveConceptId = workspace.activeConcept?.id ?? workspace.concepts.first?.id
        } else if let currentId = selectedCurveConceptId,
                  !workspace.concepts.contains(where: { $0.id == currentId }) {
            selectedCurveConceptId = workspace.concepts.first?.id
        }

        recomputeForgettingCurves()
        recomputeWorkloadAndExam()
        recomputeDisciplineAndRhythm()
    }

    /// 切换忘却曲线聚焦概念并重置交互标尺。
    public func selectCurveConcept(_ conceptId: UUID) {
        inspectedCurveDay = nil
        selectedCurveConceptId = conceptId
        workspace.container.haptics.triggerSoftSelection()
    }

    /// 仅重新采样忘却曲线、黄金窗口与 4 档对比路径。
    public func recomputeForgettingCurves() {
        let sampler = workspace.container.forgettingCurveSampler
        let now = Date()
        let cards = workspace.reviewCards
        deckRetentionSummary = sampler.summarizeDeckRetention(cards: cards, at: now, horizonDays: 30)

        guard let concept = selectedCurveConcept,
              let card = cards.first(where: { $0.conceptId == concept.id }) ?? cards.first else {
            activeForgettingCurve = []
            comparativeSeriesPoints = []
            activeGoldenWindow = nil
            activeMilestones = nil
            return
        }

        let golden = sampler.computeGoldenWindow(for: card, at: now)
        activeGoldenWindow = golden
        activeMilestones = sampler.computeRetentionMilestones(for: card, referenceDate: now)

        switch curveViewMode {
        case .selectedConcept:
            activeForgettingCurve = sampler.sampleCurve(
                for: card,
                referenceDate: now,
                horizonDays: 30,
                stepsPerDay: 2,
                startFromCurrentTime: true
            )
            comparativeSeriesPoints = []

        case .comparativeRatings:
            let bundle = sampler.generateComparativeCurves(
                card: card,
                mastery: concept.masteryLevel,
                at: now,
                horizonDays: 30
            )
            activeForgettingCurve = bundle.baselineDecayCurve
            comparativeSeriesPoints = ReviewAnalyticsAggregator.flattenComparativeCurves(bundle)

        case .deckAggregate:
            activeForgettingCurve = deckRetentionSummary?.unattendedDecayCurve ?? []
            comparativeSeriesPoints = []
        }
    }

    /// 重新运算 30 日负荷预测、保持率-负荷权衡及考试日就绪模拟。
    public func recomputeWorkloadAndExam() {
        let now = Date()
        let cards = workspace.reviewCards
        let masteryMap = Dictionary(uniqueKeysWithValues: workspace.concepts.map { ($0.id, $0.masteryLevel) })

        let engine = FSRS5SchedulerEngine(preset: forecastPreset, enableFuzzing: true)
        dailyWorkloadForecast = engine.forecastWorkload(
            cards: cards,
            masteryByConceptId: masteryMap,
            days: 30,
            from: now
        )

        retentionTradeoffPoints = workspace.container.forgettingCurveSampler.simulateRetentionWorkloadTradeoff(
            cards: cards,
            from: now,
            simulationDays: 30
        )

        examReadinessProjection = workspace.container.forgettingCurveSampler.projectExamReadiness(
            cards: cards,
            concepts: workspace.concepts,
            examDate: targetExamDate,
            from: now,
            minimumSafeRetention: examSafeRetentionThreshold
        )
    }

    /// 重新汇总 6 大学科掌握分布、28天/12周热力图、认知节律及 Leech 卡点诊断。
    public func recomputeDisciplineAndRhythm() {
        let now = Date()
        disciplineChartSegments = ReviewAnalyticsAggregator.buildDisciplineChartSegments(
            from: workspace.disciplineSummaries,
            concepts: workspace.concepts
        )

        dailyCounts28Days = ReviewAnalyticsAggregator.buildDailyCounts28Days(
            logs: workspace.reviewLogs,
            concepts: workspace.concepts,
            referenceDate: now
        )

        let allOralSessions = workspace.concepts.flatMap(\.oralSessions)
        let analyzer = workspace.container.leechAndRhythmAnalyzer

        heatmapMatrix12Weeks = analyzer.buildTwelveWeekHeatmap(
            logs: workspace.reviewLogs,
            oralSessions: allOralSessions,
            endDate: now
        )

        cognitiveRhythmReport = analyzer.analyzeCognitiveRhythm(logs: workspace.reviewLogs)
        fatigueDriftReport = analyzer.analyzeSessionFatigueDrift(logs: workspace.reviewLogs)
        modeEfficacyItems = analyzer.analyzePracticeModeEfficacy(logs: workspace.reviewLogs)

        let detected = analyzer.detectLeeches(
            cards: workspace.reviewCards,
            logs: workspace.reviewLogs,
            concepts: workspace.concepts
        )
        leechItems = detected
        let leechConceptIds = Set(detected.map(\.conceptId))
        watchCandidates = ReviewAnalyticsAggregator.buildWatchCandidates(
            cards: workspace.reviewCards,
            concepts: workspace.concepts,
            excludingLeechIds: leechConceptIds
        )
    }

    // MARK: - 救济跳转与洞察交互指令

    /// 一键从「沼ハマり（Leech）」救济清单跳转至「執筆工房」重塑比喻与通俗讲解。
    ///
    /// 【业务意图】：直接把反复遗忘停留在 L1 的卡点概念送进费曼工作室，打断死记硬背循环。
    /// 【边界条件】：概念 ID 在工作区中未命中时安全忽略。
    /// 【副作用说明】：切换工作区焦点概念、触发导航跳转并播放轻触触觉。
    public func jumpToStudioForMetaphorRescue(conceptId: UUID) {
        guard let concept = workspace.concepts.first(where: { $0.id == conceptId }) else { return }
        workspace.selectConcept(concept)
        router.navigate(to: .studio, conceptId: concept.id)
        workspace.container.haptics.triggerNodeSnap()
        workspace.showToast("「\(concept.title)」を執筆工房で開きました。日常の例えを作り直しましょう")
    }

    /// 携带选定概念跳转至「図解盤」补全上游前提节点。
    public func jumpToGraphForRescue(conceptId: UUID) {
        guard let concept = workspace.concepts.first(where: { $0.id == conceptId }) else { return }
        workspace.selectConcept(concept)
        router.navigate(to: .graph, conceptId: concept.id)
        workspace.container.haptics.triggerSoftSelection()
    }

    /// 生成可一键复制分享的日语学习周报鉴定摘要文本。
    public func buildJapaneseWeeklyReportCopy() -> String {
        let pct = Int((l3MasteryRatio * 100.0).rounded())
        let avgR = Int(((deckRetentionSummary?.averageCurrentRetrievability ?? 0) * 100.0).rounded())
        let chronotypeLabel = cognitiveRhythmReport?.chronotype.japaneseTitle ?? "リズム計測中"
        let peakWindow = cognitiveRhythmReport?.peakWindowLabel ?? "--:--"
        return """
        【語るノート・因果習得週間報告】
        ・連続探究日数：\(effectiveStreakDays)日
        ・L3 自由自在 達成：\(masteredL3Count) / \(totalConceptCount) 概念（\(pct)%）
        ・累計理解度チェック：\(totalReviewLogsCount)回
        ・平均記憶保持率：\(avgR)%
        ・認知ピーク時間帯：\(chronotypeLabel)（\(peakWindow)）
        """
    }
}
