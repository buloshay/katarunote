import Foundation

/// 【职责说明】：遗忘曲线上的记忆提取风险带划分枚举（指导图表色带与窗口标记）。
/// 【设计模式】：枚举分层策略。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum RetentionRiskZone: String, Codable, CaseIterable, Hashable, Sendable {
    /// 新鲜高保持期（`R > 0.92`，尚无需过早打扰复习）。
    case freshHigh
    /// 黄金最佳复习窗口（`0.85 <= R <= 0.92`，间隔效益比最高）。
    case goldenWindow
    /// 注意衰退期（`0.70 <= R < 0.85`，建议尽快安排回忆巩固）。
    case decayingCaution
    /// 遗忘悬崖危险区（`R < 0.70`，极易断裂需优先救济）。
    case criticalCliff

    public var japaneseTitle: String {
        switch self {
        case .freshHigh: return "定着安定帯（92%超）"
        case .goldenWindow: return "黄金復習ウィンドウ（85〜92%）"
        case .decayingCaution: return "忘却進行帯（70〜85%）"
        case .criticalCliff: return "忘却危険域（70%未満）"
        }
    }

    /// 根据提取概率 `R` 自动判定风险区间。
    public static func from(retrievability r: Double) -> RetentionRiskZone {
        if r > 0.92 { return .freshHigh }
        if r >= 0.85 { return .goldenWindow }
        if r >= 0.70 { return .decayingCaution }
        return .criticalCliff
    }
}

/// 【职责说明】：遗忘曲线上的单个时序采样数据点（可直接驱动 Swift Charts LineMark/AreaMark）。
/// 【设计模式】：只读图表视图模型 (Chart Point)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ForgettingCurvePoint: Identifiable, Hashable, Sendable {
    public var id: Double { dayOffsetFromAnchor }
    /// 距离参考锚点日期的天数偏移（支持小数，如 `0.5` 天）。
    public let dayOffsetFromAnchor: Double
    /// 对应日历日期。
    public let date: Date
    /// FSRS-5 记忆提取概率 `R ∈ [0.0, 1.0]`。
    public let retrievability: Double
    /// 是否恰好处于最佳黄金窗口 `[0.85, 0.92]`。
    public let isInGoldenWindow: Bool
    /// 当前点所处记忆风险区间。
    public let riskZone: RetentionRiskZone
}

/// 【职责说明】：任意概念卡片的 FSRS-5 黄金复习窗口区间与关键日期解析结果。
/// 【设计模式】：分析值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct GoldenReviewWindow: Hashable, Sendable {
    /// 【职责说明】：卡片当前相对于黄金复习窗口（`R ∈ [0.85, 0.92]`）所处状态枚举。
    /// 【设计模式】：状态描述枚举。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public enum WindowStatus: String, Codable, Hashable, Sendable {
        case upcoming
        case activeNow
        case passedIntoCaution
        case criticalOverdue

        public var japaneseLabel: String {
            switch self {
            case .upcoming: return "安定期間中"
            case .activeNow: return "黄金タイミング"
            case .passedIntoCaution: return "やや遅れ・要復習"
            case .criticalOverdue: return "急ぎ再構築推奨"
            }
        }
    }

    public let cardId: UUID
    public let stabilityDays: Double
    /// 黄金区间起始保持率阈值（默认 `0.92`）及对应日期。
    public let upperRetentionBound: Double
    public let lowerRetentionBound: Double
    public let windowStartDaySinceLastReview: Double
    public let windowEndDaySinceLastReview: Double
    public let optimalTargetDaySinceLastReview: Double
    public let criticalCliffDaySinceLastReview: Double
    public let windowStartDate: Date
    public let windowEndDate: Date
    public let optimalDate: Date
    public let currentRetrievability: Double
    public let status: WindowStatus
    /// 相比盲目每天复习节省的时间效益倍率估算。
    public let spacingEfficiencyGainRatio: Double
    public let japaneseWindowSummary: String
}

/// 【职责说明】：对比“今日不复习继续遗忘”与“今日采取不同评分复盘后新曲线”的四轨推演数据组。
/// 【设计模式】：对比分析视图模型。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ComparativeCurveBundle: Hashable, Sendable {
    public let cardId: UUID
    public let baselineDecayCurve: [ForgettingCurvePoint]
    public let projectedCurvesByRating: [ReviewRating: [ForgettingCurvePoint]]
    public let goldenWindow: GoldenReviewWindow
}

/// 【职责说明】：学习合集或全局卡片池的当前记忆健康与 30 天自然衰退总览。
/// 【设计模式】：只读聚合报表 (Aggregate Summary)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct DeckRetentionSummary: Hashable, Sendable {
    public let totalCards: Int
    public let averageCurrentRetrievability: Double
    public let medianStabilityDays: Double
    public let freshCount: Int
    public let goldenWindowCount: Int
    public let cautionCount: Int
    public let criticalCount: Int
    /// 若从今天起完全不复习，未来 30 天全卡池平均保持率走势。
    public let unattendedDecayCurve: [ForgettingCurvePoint]
    public let japaneseDeckReport: String
}

/// 【职责说明】：基于 FSRS-5 幂律遗忘曲线的 30 天保持率曲线采样器与最佳黄金复盘窗口（`R ∈ [0.85, 0.92]`）解析引擎。
/// 【设计模式】：数值采样分析服务 (Curve Sampling Engine)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约。
public struct ForgettingCurveSampler: Sendable {
    private let scheduler: any IFSRSScheduler
    private let baseConfiguration: FSRSConfiguration
    public let goldenLowerRetention: Double
    public let goldenUpperRetention: Double

    public init(
        scheduler: any IFSRSScheduler = FSRS5SchedulerEngine(),
        baseConfiguration: FSRSConfiguration = .standard,
        goldenLowerRetention: Double = 0.85,
        goldenUpperRetention: Double = 0.92
    ) {
        self.scheduler = scheduler
        self.baseConfiguration = (scheduler as? FSRS5SchedulerEngine)?.configuration ?? baseConfiguration
        let low = min(0.96, max(0.60, goldenLowerRetention))
        let high = min(0.99, max(low + 0.01, goldenUpperRetention))
        self.goldenLowerRetention = low
        self.goldenUpperRetention = high
    }

    /// 为单张概念卡片生成未来 `horizonDays`（默认 30 天）的记忆保持率曲线采样序列。
    ///
    /// 【业务意图】：精确勾勒每张概念卡从参考日期起的幂律衰减曲线，并标注最佳黄金复习带。
    /// 【边界条件】：
    /// 1. 若卡片已从上次复习流逝了一段时间，参数 `startFromCurrentTime == true` 会从当前时刻的真实 `elapsed` 接着往后推演 30 天。
    /// 2. `horizonDays` 限制在 `[1, 365]`，`stepsPerDay` 限制在 `[1, 12]`。
    /// 【副作用说明】：纯函数无副作用。
    public func sampleCurve(
        for card: ReviewCard,
        referenceDate: Date = Date(),
        horizonDays: Int = 30,
        stepsPerDay: Int = 1,
        startFromCurrentTime: Bool = true
    ) -> [ForgettingCurvePoint] {
        let horizon = max(1, min(365, horizonDays))
        let steps = max(1, min(12, stepsPerDay))
        let stability = max(0.05, card.stability)

        let baseElapsedDays: Double
        if startFromCurrentTime, let lastReview = card.lastReviewDate {
            baseElapsedDays = max(0.0, referenceDate.timeIntervalSince(lastReview) / 86400.0)
        } else {
            baseElapsedDays = 0.0
        }

        let totalSteps = horizon * steps
        var points: [ForgettingCurvePoint] = []
        points.reserveCapacity(totalSteps + 1)

        for i in 0...totalSteps {
            let offsetDays = Double(i) / Double(steps)
            let totalElapsed = baseElapsedDays + offsetDays
            let r = scheduler.retrievability(stability: stability, elapsedDays: totalElapsed)
            let sampleDate = referenceDate.addingTimeInterval(offsetDays * 86400.0)
            let inGolden = (r >= goldenLowerRetention && r <= goldenUpperRetention)

            points.append(
                ForgettingCurvePoint(
                    dayOffsetFromAnchor: offsetDays,
                    date: sampleDate,
                    retrievability: r,
                    isInGoldenWindow: inGolden,
                    riskZone: RetentionRiskZone.from(retrievability: r)
                )
            )
        }

        return points
    }

    /// 解析任意卡片的黄金复习窗口区间（`R ∈ [0.85, 0.92]`）及当前实时所处状态。
    ///
    /// 【业务意图】：以精准天数与日语建议告知用户何时复习该概念“花最少时间换最高长期稳定度”。
    /// 【边界条件】：
    /// 1. 未学习过的新卡（`reps == 0 && lastReviewDate == nil`）以 `referenceDate` 为锚点并提示即刻首次学习。
    /// 2. 确保 `windowStartDay <= optimalTargetDay <= windowEndDay <= criticalCliffDay`。
    /// 【副作用说明】：纯函数无副作用。
    public func computeGoldenWindow(
        for card: ReviewCard,
        at referenceDate: Date = Date()
    ) -> GoldenReviewWindow {
        let s = max(0.05, card.stability)
        let anchorDate = card.lastReviewDate ?? referenceDate

        let startDay = resolveOptimalIntervalDays(stability: s, targetRetention: goldenUpperRetention)
        let optDay = resolveOptimalIntervalDays(stability: s, targetRetention: 0.90)
        let endDay = resolveOptimalIntervalDays(stability: s, targetRetention: goldenLowerRetention)
        let cliffDay = resolveOptimalIntervalDays(stability: s, targetRetention: 0.70)

        let startDate = anchorDate.addingTimeInterval(startDay * 86400.0)
        let optDate = anchorDate.addingTimeInterval(optDay * 86400.0)
        let endDate = anchorDate.addingTimeInterval(endDay * 86400.0)

        let currentElapsed = max(0.0, referenceDate.timeIntervalSince(anchorDate) / 86400.0)
        let currentR = card.reps == 0 && card.lastReviewDate == nil
            ? 0.5
            : scheduler.retrievability(stability: s, elapsedDays: currentElapsed)

        let status: GoldenReviewWindow.WindowStatus
        if card.reps == 0 && card.lastReviewDate == nil {
            status = .activeNow
        } else if currentR > goldenUpperRetention {
            status = .upcoming
        } else if currentR >= goldenLowerRetention {
            status = .activeNow
        } else if currentR >= 0.70 {
            status = .passedIntoCaution
        } else {
            status = .criticalOverdue
        }

        // 间隔效应收益比：若每次在黄金窗口（~90%）复盘一次即可跨越 s 天，相较天天重刷节省的比例
        let efficiencyGain = max(1.0, endDay / max(1.0, 1.0))

        let pct = Int((currentR * 100.0).rounded())
        let summary: String
        switch status {
        case .upcoming:
            let daysUntilOpen = max(0.1, startDay - currentElapsed)
            let daysText = daysUntilOpen < 1.0 ? "本日後半" : "あと\(Int(daysUntilOpen.rounded()))日"
            summary = "現在の保持率は\(pct)%で良好です。\(daysText)に黄金ウィンドウ（85〜92%）へ入ります。"
        case .activeNow:
            if card.reps == 0 && card.lastReviewDate == nil {
                summary = "新規概念です。まずは白紙ゼロ再現で初回の定着土台を作りましょう。"
            } else {
                let remaining = max(0.0, endDay - currentElapsed)
                summary = "現在の保持率は\(pct)%、まさに黄金復習ウィンドウ内です（あと\(String(format: "%.1f", remaining))日で92→85%帯を通過）。"
            }
        case .passedIntoCaution:
            summary = "保持率が\(pct)%まで低下しています。記憶が切れる前に早めの口述再現をおすすめします。"
        case .criticalOverdue:
            summary = "保持率\(pct)%の忘却危険域です。図解を見直すか、段階対話で再定着させましょう。"
        }

        return GoldenReviewWindow(
            cardId: card.id,
            stabilityDays: s,
            upperRetentionBound: goldenUpperRetention,
            lowerRetentionBound: goldenLowerRetention,
            windowStartDaySinceLastReview: startDay,
            windowEndDaySinceLastReview: endDay,
            optimalTargetDaySinceLastReview: optDay,
            criticalCliffDaySinceLastReview: cliffDay,
            windowStartDate: startDate,
            windowEndDate: endDate,
            optimalDate: optDate,
            currentRetrievability: currentR,
            status: status,
            spacingEfficiencyGainRatio: efficiencyGain,
            japaneseWindowSummary: summary
        )
    }

    /// 生成“不复习基线 vs 今天按 4 种评分复盘后”的多轨 30 天预测曲线对比集。
    ///
    /// 【业务意图】：在概念卡片的深度记忆详情弹窗中，直观展现“现在白纸复述一次能把 30 天后的遗忘率拉高多少”。
    /// 【边界条件】：对各评分分别调用调度器并保证推演稳定度安全有序。
    /// 【副作用说明】：纯函数无副作用。
    public func generateComparativeCurves(
        card: ReviewCard,
        mastery: MasteryLevel,
        at referenceDate: Date = Date(),
        horizonDays: Int = 30
    ) -> ComparativeCurveBundle {
        let baseline = sampleCurve(
            for: card,
            referenceDate: referenceDate,
            horizonDays: horizonDays,
            stepsPerDay: 1,
            startFromCurrentTime: true
        )

        var byRating: [ReviewRating: [ForgettingCurvePoint]] = [:]
        for rating in ReviewRating.allCases {
            let simulated = scheduler.schedule(card: card, rating: rating, mastery: mastery, at: referenceDate)
            // 从刚刚完成模拟复习的此刻（elapsed = 0）开始采样未来 30 天衰减走势
            let postCurve = sampleCurve(
                for: simulated,
                referenceDate: referenceDate,
                horizonDays: horizonDays,
                stepsPerDay: 1,
                startFromCurrentTime: false
            )
            byRating[rating] = postCurve
        }

        let window = computeGoldenWindow(for: card, at: referenceDate)
        return ComparativeCurveBundle(
            cardId: card.id,
            baselineDecayCurve: baseline,
            projectedCurvesByRating: byRating,
            goldenWindow: window
        )
    }

    /// 汇总整组卡片池当前的记忆健康分层分布及若全部停学 30 天的平均衰退曲线。
    ///
    /// 【业务意图】：驱动「復習分析」仪表盘顶部的全盘记忆保持率健康摘要卡片。
    /// 【边界条件】：空卡池返回全零结构并附带自然日语引导文案。
    /// 【副作用说明】：纯函数无副作用。
    public func summarizeDeckRetention(
        cards: [ReviewCard],
        at referenceDate: Date = Date(),
        horizonDays: Int = 30
    ) -> DeckRetentionSummary {
        guard !cards.isEmpty else {
            return DeckRetentionSummary(
                totalCards: 0,
                averageCurrentRetrievability: 0.0,
                medianStabilityDays: 0.0,
                freshCount: 0,
                goldenWindowCount: 0,
                cautionCount: 0,
                criticalCount: 0,
                unattendedDecayCurve: [],
                japaneseDeckReport: "復習対象カードがまだ登録されていません。学習を始めると記憶曲線が表示されます。"
            )
        }

        var fresh = 0
        var golden = 0
        var caution = 0
        var critical = 0
        var sumR = 0.0
        var cardMetrics: [(stability: Double, elapsed: Double)] = []
        cardMetrics.reserveCapacity(cards.count)

        for card in cards {
            let s = max(0.05, card.stability)
            let elapsed: Double
            if let last = card.lastReviewDate {
                elapsed = max(0.0, referenceDate.timeIntervalSince(last) / 86400.0)
            } else {
                elapsed = Double(max(0, card.elapsedDays))
            }
            cardMetrics.append((stability: s, elapsed: elapsed))

            let r = (card.reps == 0 && card.lastReviewDate == nil)
                ? 0.65
                : scheduler.retrievability(stability: s, elapsedDays: elapsed)
            sumR += r

            switch RetentionRiskZone.from(retrievability: r) {
            case .freshHigh: fresh += 1
            case .goldenWindow: golden += 1
            case .decayingCaution: caution += 1
            case .criticalCliff: critical += 1
            }
        }

        // 仅在独立副本上排序求稳健中位数，绝对保持 cardMetrics 内每张卡的 (stability, elapsed) 一一对应
        let sortedStabilities = cardMetrics.map(\.stability).sorted()
        let mid = sortedStabilities.count / 2
        let medianS = sortedStabilities.count % 2 == 1
            ? sortedStabilities[mid]
            : (sortedStabilities[mid - 1] + sortedStabilities[mid]) * 0.5

        let avgR = sumR / Double(cards.count)
        let horizon = max(1, min(180, horizonDays))
        var aggregateCurve: [ForgettingCurvePoint] = []
        aggregateCurve.reserveCapacity(horizon + 1)

        for day in 0...horizon {
            var dayRSum = 0.0
            for entry in cardMetrics {
                let totalT = entry.elapsed + Double(day)
                dayRSum += scheduler.retrievability(stability: entry.stability, elapsedDays: totalT)
            }
            let meanR = dayRSum / Double(cards.count)
            let date = referenceDate.addingTimeInterval(Double(day) * 86400.0)
            aggregateCurve.append(
                ForgettingCurvePoint(
                    dayOffsetFromAnchor: Double(day),
                    date: date,
                    retrievability: meanR,
                    isInGoldenWindow: meanR >= goldenLowerRetention && meanR <= goldenUpperRetention,
                    riskZone: RetentionRiskZone.from(retrievability: meanR)
                )
            )
        }

        let pct = Int((avgR * 100.0).rounded())
        let report: String
        if critical > 0 {
            report = "全\(cards.count)枚・平均保持率\(pct)%（記憶安定度中央値 \(String(format: "%.1f", medianS))日）。黄金ウィンドウ\(golden)枚・急ぎ再定着\(critical)枚を優先しましょう。"
        } else if golden > 0 {
            report = "全\(cards.count)枚・平均保持率\(pct)%：現在\(golden)枚が黄金復習ウィンドウ（85〜92%）に入っています。"
        } else {
            report = "全\(cards.count)枚・平均保持率\(pct)%で良好に定着しています（安定度中央値 \(String(format: "%.1f", medianS))日）。"
        }

        return DeckRetentionSummary(
            totalCards: cards.count,
            averageCurrentRetrievability: avgR,
            medianStabilityDays: medianS,
            freshCount: fresh,
            goldenWindowCount: golden,
            cautionCount: caution,
            criticalCount: critical,
            unattendedDecayCurve: aggregateCurve,
            japaneseDeckReport: report
        )
    }

    // MARK: - 记忆半衰期、試験日到達予測与保持率負荷トレードオフ曲線

    /// 解析单张卡片从上次复习日起经过各关键保持率阈值（`95% / 90% / 85% / 70% / 50% 半衰期`）的时间里程碑。
    ///
    /// 【业务意图】：用可视化刻度标出「黄金復習開始」「標準復習線」「記憶半減期」的具体日付。
    /// 【边界条件】：若卡片尚未有任何复习记录，则以 `referenceDate` 作为起算原点。
    /// 【副作用说明】：纯函数无副作用。
    public func computeRetentionMilestones(
        for card: ReviewCard,
        referenceDate: Date = Date()
    ) -> RetentionMilestoneSchedule {
        let s = max(0.05, card.stability)
        let anchor = card.lastReviewDate ?? referenceDate
        let thresholds: [(targetR: Double, label: String)] = [
            (0.95, "超鮮明維持ライン（95%）"),
            (goldenUpperRetention, "黄金ウィンドウ入口（92%）"),
            (0.90, "標準FSRS目標（90%）"),
            (goldenLowerRetention, "黄金ウィンドウ出口（85%）"),
            (0.70, "忘却警戒ライン（70%）"),
            (0.50, "記憶半減期（50%）")
        ]

        let milestones: [RetentionMilestone] = thresholds.map { entry in
            let days = resolveOptimalIntervalDays(stability: s, targetRetention: entry.targetR)
            let date = anchor.addingTimeInterval(days * 86400.0)
            let remainingFromNow = date.timeIntervalSince(referenceDate) / 86400.0
            return RetentionMilestone(
                targetRetention: entry.targetR,
                daysSinceLastReview: days,
                daysFromReferenceDate: remainingFromNow,
                milestoneDate: date,
                japaneseLabel: entry.label
            )
        }

        let halfLifeDays = resolveOptimalIntervalDays(stability: s, targetRetention: 0.50)
        return RetentionMilestoneSchedule(
            cardId: card.id,
            stabilityDays: s,
            memoryHalfLifeDays: halfLifeDays,
            milestones: milestones
        )
    }

    /// 针对特定资格考试/口述面试日期，逐卡预测考场当天的记忆保持率并生成考前突击清单。
    ///
    /// 【业务意图】：帮助日本资格考试考生直观回答「試験本番の日、いまのままだとどの概念が抜け落ちるか？」
    /// 【边界条件】：若 `examDate <= referenceDate`，视为即刻考试投影（0天间隔）；空卡池返回 0% 安全结果。
    /// 【副作用说明】：纯函数无副作用。
    public func projectExamReadiness(
        cards: [ReviewCard],
        concepts: [ConceptUnit],
        examDate: Date,
        from referenceDate: Date = Date(),
        minimumSafeRetention: Double = 0.88
    ) -> ExamReadinessProjection {
        let safeThreshold = min(0.97, max(0.65, minimumSafeRetention))
        let daysUntilExam = max(0.0, examDate.timeIntervalSince(referenceDate) / 86400.0)
        guard !cards.isEmpty else {
            return ExamReadinessProjection(
                examDate: examDate,
                daysUntilExam: daysUntilExam,
                minimumSafeRetention: safeThreshold,
                expectedExamDayAverageRetention: 0.0,
                readyCardCount: 0,
                atRiskCardCount: 0,
                atRiskCards: [],
                recommendedDailyCatchupCards: 0,
                japaneseReadinessSummary: "対象カードがまだ登録されていません。試験範囲の概念を追加しましょう。"
            )
        }

        let conceptById = Dictionary(uniqueKeysWithValues: concepts.map { ($0.id, $0) })
        var readinessItems: [ExamAtRiskCard] = []
        var readyCount = 0
        var retentionSum = 0.0

        for card in cards {
            let concept = conceptById[card.conceptId]
            let title = concept?.title ?? "未設定概念"
            let mastery = concept?.masteryLevel ?? .l1JargonEcho
            let anchor = card.lastReviewDate ?? referenceDate
            let totalElapsedAtExam = max(0.0, examDate.timeIntervalSince(anchor) / 86400.0)

            let examR = (card.reps == 0 && card.lastReviewDate == nil)
                ? 0.25
                : scheduler.retrievability(stability: max(0.05, card.stability), elapsedDays: totalElapsedAtExam)

            retentionSum += examR
            if examR >= safeThreshold && mastery >= .l2CausalClosure {
                readyCount += 1
            } else {
                // 计算至少需要在考前多少天做一次强化，才能让考场保持率稳在安全线以上
                let deficit = max(0.0, safeThreshold - examR)
                let masteryPenalty = mastery <= .l1JargonEcho ? 0.15 : 0.0
                let urgency = deficit + masteryPenalty
                let actionHint: String
                if mastery <= .l1JargonEcho {
                    actionHint = "現在\(mastery.code)のため理解の穴あり。試験前にL2（因果閉環）まで書き直しましょう。"
                } else {
                    actionHint = "本番までに記憶保持率が\(Int((examR * 100).rounded()))%へ低下予定。黄金帯で1回口述復習を挟むと安全です。"
                }
                readinessItems.append(
                    ExamAtRiskCard(
                        cardId: card.id,
                        conceptId: card.conceptId,
                        conceptTitle: title,
                        currentMastery: mastery,
                        projectedExamRetention: examR,
                        riskScore: urgency,
                        japaneseActionHint: actionHint
                    )
                )
            }
        }

        readinessItems.sort { $0.riskScore > $1.riskScore }
        let avgExamR = retentionSum / Double(cards.count)
        let dailyNeed = daysUntilExam >= 1.0
            ? Int(ceil(Double(readinessItems.count) / max(1.0, daysUntilExam)))
            : readinessItems.count

        let pct = Int((avgExamR * 100.0).rounded())
        let summary: String
        if readinessItems.isEmpty {
            summary = "試験本番（あと\(Int(daysUntilExam.rounded()))日）の予測平均保持率は\(pct)%で、全\(cards.count)枚が安全圏に収まっています。"
        } else {
            summary = "本番まであと\(Int(daysUntilExam.rounded()))日：予測平均保持率\(pct)%・補強推奨\(readinessItems.count)枚（1日\(max(1, dailyNeed))枚ペースの復習で安全圏到達）。"
        }

        return ExamReadinessProjection(
            examDate: examDate,
            daysUntilExam: daysUntilExam,
            minimumSafeRetention: safeThreshold,
            expectedExamDayAverageRetention: avgExamR,
            readyCardCount: readyCount,
            atRiskCardCount: readinessItems.count,
            atRiskCards: readinessItems,
            recommendedDailyCatchupCards: dailyNeed,
            japaneseReadinessSummary: summary
        )
    }

    /// 模拟不同目标记忆保持率（`80% 〜 94%`）下的 30 日平均每日复习负荷，绘制“保持率 vs 学习时长”权衡曲线。
    ///
    /// 【业务意图】：解释为什么盲目把保持率拉到 `97%` 会导致复习量暴增，帮助学习者选择最理性的目标保持率。
    /// 【边界条件】：基于真实输入卡池进行 30 天滚动模拟，避免拍脑袋经验公式。
    /// 【副作用说明】：纯函数无副作用。
    public func simulateRetentionWorkloadTradeoff(
        cards: [ReviewCard],
        from startDate: Date = Date(),
        simulationDays: Int = 30
    ) -> [RetentionWorkloadTradeoffPoint] {
        let candidateTargets = [0.80, 0.85, 0.88, 0.90, 0.92, 0.94]
        var points: [RetentionWorkloadTradeoffPoint] = []
        points.reserveCapacity(candidateTargets.count)

        for targetR in candidateTargets {
            var config = baseConfiguration
            config.requestedRetention = targetR
            config.enableFuzzing = false
            let engine = FSRS5SchedulerEngine(configuration: config)
            let forecast = engine.forecastWorkload(cards: cards, days: simulationDays, from: startDate)
            let totalReviews = forecast.reduce(0) { $0 + $1.dueCount }
            let totalMinutes = forecast.reduce(0) { $0 + $1.estimatedMinutes }
            let avgDailyReviews = Double(totalReviews) / Double(max(1, forecast.count))
            let avgDailyMinutes = Double(totalMinutes) / Double(max(1, forecast.count))

            let comment: String
            if targetR <= 0.85 {
                comment = "負荷最軽量・教養維持向き"
            } else if targetR <= 0.90 {
                comment = "効率と長期定着の最適バランス"
            } else if targetR <= 0.92 {
                comment = "口述・記述対策の高精度帯"
            } else {
                comment = "直前期向け高密度スケジュール"
            }

            points.append(
                RetentionWorkloadTradeoffPoint(
                    targetRetention: targetR,
                    averageDailyReviews: avgDailyReviews,
                    averageDailyMinutes: avgDailyMinutes,
                    totalReviewsOverHorizon: totalReviews,
                    japaneseTierComment: comment
                )
            )
        }
        return points
    }

    /// 生成未来 N 天（默认 14 天）每日落入「黄金復習ウィンドウ（R ∈ [0.85, 0.92]）」与跌破警戒线的卡片数目日历条。
    ///
    /// 【业务意图】：在复盘分析顶部展示近两周每天“最值得复习多少张黄金窗口卡”的时间条。
    /// 【边界条件】：对空卡池返回全零安全序列；使用本地公历按自然日聚拢。
    /// 【副作用说明】：纯函数无副作用。
    public func buildRetentionCalendarStrip(
        cards: [ReviewCard],
        days: Int = 14,
        from startDate: Date = Date()
    ) -> [DailyGoldenWindowLoad] {
        let horizon = max(1, min(60, days))
        let calendar = Calendar(identifier: .gregorian)
        let startDay = calendar.startOfDay(for: startDate)

        let jaDateFormatter = DateFormatter()
        jaDateFormatter.locale = Locale(identifier: "ja_JP")
        jaDateFormatter.dateFormat = "M/d(E)"

        var strip: [DailyGoldenWindowLoad] = []
        strip.reserveCapacity(horizon)

        for offset in 0..<horizon {
            guard let targetDate = calendar.date(byAdding: .day, value: offset, to: startDay) else { continue }
            var goldenCount = 0
            var cliffCount = 0

            for card in cards {
                let anchor = card.lastReviewDate ?? startDay
                let elapsed = max(0.0, targetDate.timeIntervalSince(anchor) / 86400.0)
                let r = (card.reps == 0 && card.lastReviewDate == nil)
                    ? 0.88
                    : scheduler.retrievability(stability: max(0.05, card.stability), elapsedDays: elapsed)
                if r >= goldenLowerRetention && r <= goldenUpperRetention {
                    goldenCount += 1
                } else if r < 0.70 {
                    cliffCount += 1
                }
            }

            strip.append(
                DailyGoldenWindowLoad(
                    date: targetDate,
                    dayOffset: offset,
                    goldenWindowCardsCount: goldenCount,
                    criticalCliffCardsCount: cliffCount,
                    japaneseDateLabel: offset == 0 ? "今日" : jaDateFormatter.string(from: targetDate)
                )
            )
        }
        return strip
    }

    /// 模拟单张概念卡片若从 L1 逐步突破至 L3 并持续按期复习，在未来 180 天内的稳定度跃迁轨迹。
    ///
    /// 【业务意图】：向学习者展示“真正把概念讲透（L1→L2→L3）之后，记忆间隔是如何呈指数级拉长解放时间的”。
    /// 【边界条件】：默认模拟 `8` 次常规周期复习（若某步间隔跨越到 180 天后即停止）。
    /// 【副作用说明】：纯函数无副作用。
    public func simulateMasteryProgressionTrajectory(
        startingCard: ReviewCard,
        masterySequence: [MasteryLevel] = [.l1JargonEcho, .l1JargonEcho, .l2CausalClosure, .l2CausalClosure, .l3TransferMastery, .l3TransferMastery, .l3TransferMastery, .l3TransferMastery],
        from startDate: Date = Date()
    ) -> [MasteryProgressionStep] {
        var card = startingCard
        var currentDate = startDate
        var cumulativeDays = 0
        var steps: [MasteryProgressionStep] = []

        for (idx, mastery) in masterySequence.enumerated() {
            let rating: ReviewRating = mastery >= .l3TransferMastery ? .easy : .good
            card.preferredMode = idx >= 4 ? .boundaryCounterChallenge : .blankSheetRecall
            card = scheduler.schedule(card: card, rating: rating, mastery: mastery, at: currentDate)
            let stepDays = max(1, card.scheduledDays)
            cumulativeDays += stepDays
            currentDate = currentDate.addingTimeInterval(Double(stepDays) * 86400.0)

            let intervalText = (scheduler as? FSRS5SchedulerEngine)?.formatJapaneseInterval(days: stepDays) ?? "\(stepDays)日後"
            steps.append(
                MasteryProgressionStep(
                    reviewNumber: idx + 1,
                    cumulativeDay: cumulativeDays,
                    masteryLevel: mastery,
                    stabilityDays: card.stability,
                    grantedIntervalDays: stepDays,
                    japaneseMilestoneNote: "\(idx + 1)回目（\(mastery.code)）→ 次回 \(intervalText)"
                )
            )
            if cumulativeDays >= 180 { break }
        }
        return steps
    }

    /// 遵循 DIP 通过抽象调度器反解指定保持率对应的间隔天数（若为标准 FSRS-5 引擎走解析闭式解，自定义实现走单调二分求逆）。
    private func resolveOptimalIntervalDays(stability: Double, targetRetention: Double) -> Double {
        if let engine = scheduler as? FSRS5SchedulerEngine {
            return engine.optimalIntervalDays(stability: stability, targetRetention: targetRetention)
        }
        let safeS = max(0.05, stability)
        let target = min(0.99, max(0.30, targetRetention))
        var lo = 0.0
        var hi = max(1.0, safeS * 64.0)
        for _ in 0..<8 where scheduler.retrievability(stability: safeS, elapsedDays: hi) > target {
            hi *= 2.0
        }
        for _ in 0..<44 {
            let mid = (lo + hi) * 0.5
            if scheduler.retrievability(stability: safeS, elapsedDays: mid) > target {
                lo = mid
            } else {
                hi = mid
            }
        }
        return (lo + hi) * 0.5
    }
}

/// 【职责说明】：单日进入黄金复习窗口与面临遗忘悬崖的卡片负载数条目。
/// 【设计模式】：日历条视图模型。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct DailyGoldenWindowLoad: Identifiable, Hashable, Sendable {
    public var id: Int { dayOffset }
    public let date: Date
    public let dayOffset: Int
    public let goldenWindowCardsCount: Int
    public let criticalCliffCardsCount: Int
    public let japaneseDateLabel: String
}

/// 【职责说明】：概念从 L1 成长至 L3 过程的中长期 FSRS-5 稳定度跃迁轨迹点。
/// 【设计模式】：轨迹点值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MasteryProgressionStep: Identifiable, Hashable, Sendable {
    public var id: Int { reviewNumber }
    public let reviewNumber: Int
    public let cumulativeDay: Int
    public let masteryLevel: MasteryLevel
    public let stabilityDays: Double
    public let grantedIntervalDays: Int
    public let japaneseMilestoneNote: String
}

/// 【职责说明】：记忆衰减曲线上的单个关键保持率里程碑节点。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RetentionMilestone: Identifiable, Hashable, Sendable {
    public var id: Double { targetRetention }
    public let targetRetention: Double
    public let daysSinceLastReview: Double
    public let daysFromReferenceDate: Double
    public let milestoneDate: Date
    public let japaneseLabel: String
}

/// 【职责说明】：单张卡片从高保持到记忆半衰期的全部时间里程碑集合。
/// 【设计模式】：分析值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RetentionMilestoneSchedule: Hashable, Sendable {
    public let cardId: UUID
    public let stabilityDays: Double
    public let memoryHalfLifeDays: Double
    public let milestones: [RetentionMilestone]
}

/// 【职责说明】：考前记忆力预测中被标记存在跌破安全线或尚未达到 L2 风险的概念条目。
/// 【设计模式】：预警条目值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ExamAtRiskCard: Identifiable, Hashable, Sendable {
    public var id: UUID { cardId }
    public let cardId: UUID
    public let conceptId: UUID
    public let conceptTitle: String
    public let currentMastery: MasteryLevel
    public let projectedExamRetention: Double
    public let riskScore: Double
    public let japaneseActionHint: String
}

/// 【职责说明】：未来特定资格考试日的全盘备考就绪度模拟预测结果。
/// 【设计模式】：聚合预测报告 (Readiness Aggregate)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ExamReadinessProjection: Hashable, Sendable {
    public let examDate: Date
    public let daysUntilExam: Double
    public let minimumSafeRetention: Double
    public let expectedExamDayAverageRetention: Double
    public let readyCardCount: Int
    public let atRiskCardCount: Int
    public let atRiskCards: [ExamAtRiskCard]
    public let recommendedDailyCatchupCards: Int
    public let japaneseReadinessSummary: String
}

/// 【职责说明】：目标保持率与每日平均复习投入时间的权衡模拟采样点。
/// 【设计模式】：只读视图模型。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RetentionWorkloadTradeoffPoint: Identifiable, Hashable, Sendable {
    public var id: Double { targetRetention }
    public let targetRetention: Double
    public let averageDailyReviews: Double
    public let averageDailyMinutes: Double
    public let totalReviewsOverHorizon: Int
    public let japaneseTierComment: String
}
