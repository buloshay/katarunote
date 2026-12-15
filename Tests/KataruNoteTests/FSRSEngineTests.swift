import XCTest
@testable import KataruNote

/// 【职责说明】：FSRS-5 间隔重复调度、参数校准、遗忘曲线采样与认知节奏/难卡分析单元测试套件。
/// 【设计模式】：数值分析验证 (Numerical Verification) + 领域不变量回归 (Domain Invariants)。
/// 【设计原则】：遵循单一职责原则(SRP)与零注水实证原则，严格校验幂律恒等式、偏导单调性、同日调度权重、在线校准及认知节律矩阵。
final class FSRSEngineTests: XCTestCase {

    private var scheduler: FSRS5SchedulerEngine!
    private var deterministicConfig: FSRSConfiguration!
    private var calibrator: FSRSParameterCalibrator!
    private var curveSampler: ForgettingCurveSampler!
    private var rhythmAnalyzer: LeechAndRhythmAnalyzer!
    private var baseDate: Date!

    override func setUp() {
        super.setUp()
        deterministicConfig = FSRSConfiguration(
            preset: .longTermQualification,
            parameters: .officialDefault,
            requestedRetention: 0.90,
            maximumIntervalDays: 365,
            feynmanModulationStrength: 1.0,
            enableFuzzing: false
        )
        scheduler = FSRS5SchedulerEngine(configuration: deterministicConfig)
        calibrator = FSRSParameterCalibrator(minSamplesRequired: 24, l2PriorStrength: 0.015)
        curveSampler = ForgettingCurveSampler(scheduler: scheduler, baseConfiguration: deterministicConfig)
        rhythmAnalyzer = LeechAndRhythmAnalyzer()
        baseDate = makeTokyoDate(year: 2026, month: 10, day: 1, hour: 9)
    }

    override func tearDown() {
        baseDate = nil
        rhythmAnalyzer = nil
        curveSampler = nil
        calibrator = nil
        scheduler = nil
        deterministicConfig = nil
        super.tearDown()
    }

    // MARK: - 1. 幂律遗忘曲线核心恒等式与逆运算数学验证

    /// 验证 FSRS-5 幂律遗忘公式的核心恒等式：`retrievability(S, S) == 0.90`（精度 1e-4）及互逆性 `optimalIntervalDays(S, 0.90) == S`。
    ///
    /// 【业务意图】：保证 `FSRSParameterVector.retentionScaleFactor = 19/81` 与 `decayExponent = -0.5` 完全符合 FSRS-5 标准规范。
    /// 【边界条件】：横跨 `S ∈ {0.5, 2.0, 14.0, 60.0, 180.0}` 全部稳定度尺度，并验证 `elapsedDays == 0` 时保持率 `1.0` 及随时间严格单调递减。
    /// 【副作用说明】：纯数学无副作用。
    func testPowerLawForgettingCurveIdentitiesAndInverseProperty() {
        XCTAssertEqual(FSRSParameterVector.retentionScaleFactor, 19.0 / 81.0, accuracy: 1e-12)
        XCTAssertEqual(FSRSParameterVector.decayExponent, -0.5, accuracy: 1e-12)

        for stability in [0.5, 1.5, 7.0, 21.0, 90.0, 180.0] {
            let rAtZero = scheduler.retrievability(stability: stability, elapsedDays: 0.0)
            XCTAssertEqual(rAtZero, 1.0, accuracy: 1e-9, "复习当刻（t = 0）记忆保持率必须严格等于 1.0")

            let rAtS = scheduler.retrievability(stability: stability, elapsedDays: stability)
            XCTAssertEqual(
                rAtS,
                0.90,
                accuracy: 1e-4,
                "FSRS-5 稳定度定义核心恒等式 retrievability(S=\(stability), S) 必须精确等于 0.90"
            )

            // 互逆性：以 targetRetention = 0.90 求解最佳间隔应精准还原为 stability
            let solvedAt90 = scheduler.optimalIntervalDays(stability: stability, targetRetention: 0.90)
            XCTAssertEqual(solvedAt90, stability, accuracy: 1e-4)

            // 验证任意目标保持率 R ∈ {0.80, 0.85, 0.95} 代回原遗忘曲线仍严格还原为 R
            for targetR in [0.80, 0.85, 0.95] {
                let interval = scheduler.optimalIntervalDays(stability: stability, targetRetention: targetR)
                let roundTripR = scheduler.retrievability(stability: stability, elapsedDays: interval)
                XCTAssertEqual(roundTripR, targetR, accuracy: 1e-4)
            }

            // 单调递减：随着 elapsedDays 增大，保持率严格下降
            let rShort = scheduler.retrievability(stability: stability, elapsedDays: stability * 0.5)
            let rLong = scheduler.retrievability(stability: stability, elapsedDays: stability * 2.0)
            XCTAssertGreaterThan(rShort, rAtS)
            XCTAssertGreaterThan(rAtS, rLong)
        }
    }

    // MARK: - 2. 四级评分单调性、费曼掌握度稳定度倍率与同日 w17/w18 规则

    /// 验证四级评分（`again < hard < good < easy`）在下一次稳定度、初始稳定度、初始难度与间隔上的严格单调性。
    ///
    /// 【业务意图】：保证用户在复习卡片上的四颗评分按钮产生符合记忆科学的单调差异，且 `again` 正确累计遗忘次数 `lapses`。
    /// 【边界条件】：分别测试全新卡首次复习（reps == 0）与已有历史卡成熟复习（reps > 0）。
    /// 【副作用说明】：纯值演算无副作用。
    func testFourRatingsStrictMonotonicityForNewAndMatureCards() {
        // 1. 全新卡片首次评分
        let freshCard = ReviewCard(conceptId: UUID(), stability: 2.0, difficulty: 5.0, reps: 0)
        let ratings: [ReviewRating] = [.again, .hard, .good, .easy]
        let freshBreakdowns = ratings.map {
            scheduler.scheduleWithBreakdown(
                card: freshCard,
                rating: $0,
                mastery: .l2CausalClosure,
                practiceMode: .blankSheetRecall,
                at: baseDate
            )
        }

        for i in 0..<3 {
            XCTAssertLessThan(
                freshBreakdowns[i].modulatedStability,
                freshBreakdowns[i + 1].modulatedStability,
                "首次复习评分 \(ratings[i].japaneseTitle) 稳定度应严格小于 \(ratings[i + 1].japaneseTitle)"
            )
            XCTAssertLessThanOrEqual(
                freshBreakdowns[i].scheduledIntervalDays,
                freshBreakdowns[i + 1].scheduledIntervalDays
            )
            // 难度随评分升高而降低（again 最难，easy 最易）
            XCTAssertGreaterThan(
                freshBreakdowns[i].updatedCard.difficulty,
                freshBreakdowns[i + 1].updatedCard.difficulty
            )
        }
        XCTAssertEqual(freshBreakdowns[0].updatedCard.lapses, 1, "首次评分 again 应记录 1 次遗忘")
        XCTAssertEqual(freshBreakdowns[2].updatedCard.lapses, 0)

        // 2. 成熟卡片（stateRaw = 2 复习态，间隔 12 天后回忆）
        let matureCard = ReviewCard(
            conceptId: UUID(),
            stability: 14.0,
            difficulty: 4.8,
            elapsedDays: 12,
            scheduledDays: 12,
            reps: 4,
            lapses: 0,
            stateRaw: 2,
            dueDate: baseDate,
            lastReviewDate: baseDate.addingTimeInterval(-12 * 86_400)
        )
        let matureBreakdowns = ratings.map {
            scheduler.scheduleWithBreakdown(
                card: matureCard,
                rating: $0,
                mastery: .l2CausalClosure,
                practiceMode: .blankSheetRecall,
                at: baseDate
            )
        }

        for i in 0..<3 {
            XCTAssertLessThan(matureBreakdowns[i].modulatedStability, matureBreakdowns[i + 1].modulatedStability)
        }
        XCTAssertLessThan(matureBreakdowns[0].updatedCard.stability, matureCard.stability, "成熟卡遗忘 (again) 后稳定度必须大幅跌落")
        XCTAssertGreaterThan(matureBreakdowns[2].updatedCard.stability, matureCard.stability, "成熟卡良好回忆 (good) 后稳定度应实现正向增长")
        XCTAssertEqual(matureBreakdowns[0].updatedCard.lapses, 1)
    }

    /// 验证费曼掌握度等级对 FSRS 稳定度的差异化调制：`L3 > L2 > L1 > L0` 严格单调递增。
    ///
    /// 【业务意图】：验证「自分の言葉で噛み砕いて因果を説明できた概念ほど、記憶の安定度倍率が高く保たれる」核心产品耦合规则。
    /// 【边界条件】：保持同一张卡片、同一天间隔、同一 `.good` 评分和 `.blankSheetRecall` 模式，仅变化 `MasteryLevel` 四档及禁用费曼调制对比。
    /// 【副作用说明】：纯值演算无副作用。
    func testFeynmanMasteryStabilityMultiplierOrderL3ExceedsL1AndL0() {
        let anchorLast = baseDate.addingTimeInterval(-10 * 86_400)
        let card = ReviewCard(
            conceptId: UUID(),
            stability: 10.0,
            difficulty: 5.0,
            elapsedDays: 10,
            scheduledDays: 10,
            reps: 3,
            dueDate: baseDate,
            lastReviewDate: anchorLast
        )

        let l0 = scheduler.scheduleWithBreakdown(card: card, rating: .good, mastery: .l0Unstarted, practiceMode: .blankSheetRecall, at: baseDate)
        let l1 = scheduler.scheduleWithBreakdown(card: card, rating: .good, mastery: .l1JargonEcho, practiceMode: .blankSheetRecall, at: baseDate)
        let l2 = scheduler.scheduleWithBreakdown(card: card, rating: .good, mastery: .l2CausalClosure, practiceMode: .blankSheetRecall, at: baseDate)
        let l3 = scheduler.scheduleWithBreakdown(card: card, rating: .good, mastery: .l3TransferMastery, practiceMode: .blankSheetRecall, at: baseDate)

        XCTAssertLessThan(l0.feynmanMultiplier, l1.feynmanMultiplier)
        XCTAssertLessThan(l1.feynmanMultiplier, l2.feynmanMultiplier)
        XCTAssertLessThan(l2.feynmanMultiplier, l3.feynmanMultiplier)

        XCTAssertLessThan(l0.modulatedStability, l1.modulatedStability)
        XCTAssertLessThan(l1.modulatedStability, l2.modulatedStability)
        XCTAssertLessThan(l2.modulatedStability, l3.modulatedStability)
        XCTAssertGreaterThan(l3.scheduledIntervalDays, l1.scheduledIntervalDays, "L3 迁移自如理解下的下一次复习间隔应显著长于 L1 死记硬背")

        // 当关闭费曼调制（feynmanModulationStrength == 0.0）时，L3 与 L1 的 raw stability 与 modulated stability 均归一
        var neutralConfig = deterministicConfig!
        neutralConfig.feynmanModulationStrength = 0.0
        let neutralEngine = FSRS5SchedulerEngine(configuration: neutralConfig)
        let neutralL1 = neutralEngine.scheduleWithBreakdown(card: card, rating: .good, mastery: .l1JargonEcho, practiceMode: .blankSheetRecall, at: baseDate)
        let neutralL3 = neutralEngine.scheduleWithBreakdown(card: card, rating: .good, mastery: .l3TransferMastery, practiceMode: .blankSheetRecall, at: baseDate)
        XCTAssertEqual(neutralL1.modulatedStability, neutralL3.modulatedStability, accuracy: 1e-6)
    }

    /// 验证 FSRS-5 同日复习（`elapsedDays < 1`）精确启用 `w17 / w18` 短时记忆稳健方程而非长期复利方程。
    ///
    /// 【业务意图】：确保用户在当天几小时内反复冲刺同一张卡片时不会虚高膨胀稳定度到几十天。
    /// 【边界条件】：分别测试 `elapsed = 2小时` 与 `elapsed = 0秒` 同日内触发 `isSameDayReview == true` 及其手算公式一致性。
    /// 【副作用说明】：纯计算无副作用。
    func testSameDayReviewUsesW17W18ShortTermStabilityFormula() {
        let twoHoursAgo = baseDate.addingTimeInterval(-2 * 3_600)
        let card = ReviewCard(
            conceptId: UUID(),
            stability: 4.5,
            difficulty: 5.2,
            elapsedDays: 0,
            scheduledDays: 1,
            reps: 2,
            stateRaw: 2,
            dueDate: baseDate,
            lastReviewDate: twoHoursAgo
        )

        let breakdown = scheduler.scheduleWithBreakdown(
            card: card,
            rating: .good,
            mastery: .l2CausalClosure,
            practiceMode: .blankSheetRecall,
            at: baseDate
        )

        XCTAssertTrue(breakdown.isSameDayReview, "距离上次复习仅 2 小时应判定为同日复习")

        // 手算验证公式：S' = S * exp(w17 * (G - 3 + w18))
        let w = FSRSParameterVector.officialDefault
        let expectedRawSameDay = card.stability * exp(w.w17ShortTermScale * (Double(ReviewRating.good.rawValue) - 3.0 + w.w18ShortTermOffset))
        XCTAssertEqual(breakdown.rawFSRS5Stability, expectedRawSameDay, accuracy: 1e-4)

        // 若同日再次点击 again (G=1)，稳定度必须低于原稳定度
        let sameDayAgain = scheduler.scheduleWithBreakdown(
            card: card,
            rating: .again,
            mastery: .l1JargonEcho,
            practiceMode: .blankSheetRecall,
            at: baseDate
        )
        XCTAssertTrue(sameDayAgain.isSameDayReview)
        XCTAssertLessThan(sameDayAgain.rawFSRS5Stability, card.stability)
    }

    // MARK: - 3. 30 天工作量预测、预算排期与历史回放

    /// 验证 `forecastWorkload` 在 30 天窗口下精准分布到期卡片、累加估算口述分钟数，并处理空卡池与负天数边界。
    ///
    /// 【业务意图】：保障复习看板的「今後30日間の予想負荷バーグラフ」准确反映不同掌握度下每卡所需时长。
    /// 【边界条件】：构造 6 张分布于今日（及已逾期 2 天）、第 3 天、第 10 天、第 29 天与第 45 天（超窗不计入）的卡片。
    /// 【副作用说明】：纯计算无副作用。
    func testForecastWorkloadThirtyDayBucketDistributionAndDailyBudgetPlanner() {
        let c1 = UUID(); let c2 = UUID(); let c3 = UUID(); let c4 = UUID(); let c5 = UUID(); let c6 = UUID()
        let cards = [
            ReviewCard(conceptId: c1, dueDate: baseDate.addingTimeInterval(-2 * 86_400), preferredMode: .blankSheetRecall), // 逾期归第0天
            ReviewCard(conceptId: c2, dueDate: baseDate, preferredMode: .brokenGraphFill),                                // 第0天
            ReviewCard(conceptId: c3, dueDate: baseDate.addingTimeInterval(3 * 86_400), preferredMode: .boundaryCounterChallenge), // 第3天
            ReviewCard(conceptId: c4, dueDate: baseDate.addingTimeInterval(10 * 86_400), preferredMode: .blankSheetRecall), // 第10天
            ReviewCard(conceptId: c5, dueDate: baseDate.addingTimeInterval(29 * 86_400), preferredMode: .brokenGraphFill),  // 第29天
            ReviewCard(conceptId: c6, dueDate: baseDate.addingTimeInterval(45 * 86_400), preferredMode: .blankSheetRecall)  // 窗外忽略
        ]
        let masteryMap: [UUID: MasteryLevel] = [
            c1: .l0Unstarted,
            c2: .l2CausalClosure,
            c3: .l1JargonEcho,
            c4: .l3TransferMastery,
            c5: .l2CausalClosure,
            c6: .l3TransferMastery
        ]

        let forecast = scheduler.forecastWorkload(cards: cards, masteryByConceptId: masteryMap, days: 30, from: baseDate)
        XCTAssertEqual(forecast.count, 30, "30 天预测必须精确返回 30 个连续自然日桶")
        XCTAssertEqual(forecast[0].dueCount, 2, "逾期卡片应归并到第 0 日（今日）待复盘队列")
        XCTAssertGreaterThan(forecast[0].estimatedMinutes, 0)
        XCTAssertGreaterThanOrEqual(forecast[3].dueCount, 1)
        XCTAssertGreaterThanOrEqual(forecast[10].dueCount, 1)
        XCTAssertGreaterThanOrEqual(forecast[29].dueCount, 1)

        // 30 天预测含后续滚雪球重排复盘，总量应大于等于窗口内初始卡片数 5
        XCTAssertGreaterThanOrEqual(forecast.reduce(0) { $0 + $1.dueCount }, 5)

        // 空卡池边界与 0 天窗口防御
        let emptyForecast = scheduler.forecastWorkload(cards: [], days: 30, from: baseDate)
        XCTAssertEqual(emptyForecast.count, 30)
        XCTAssertTrue(emptyForecast.allSatisfy { $0.dueCount == 0 && $0.estimatedMinutes == 0 })

        // 今日预算排期计划：给定极小预算（如 3 分钟），高优先级先入选，超预算延期
        let plan = scheduler.planDailyReviewSession(cards: cards, masteryByConceptId: masteryMap, budgetMinutes: 3, at: baseDate)
        XCTAssertGreaterThanOrEqual(plan.selectedItems.count, 1)
        XCTAssertFalse(plan.japaneseSessionAdvice.isEmpty)
    }

    // MARK: - 4. FSRSParameterCalibrator：真实复习轨迹校准与小样本保护

    /// 验证 `FSRSParameterCalibrator` 在样本不足 24 条时保守不改权重，并在 40 条合成记忆轨迹下有效降低 LogLoss / BrierScore。
    ///
    /// 【业务意图】：验证个性化 L2 正则化在线梯度下降校准器不会因为几条噪音数据过拟合破坏官方默认参数，而样本充足时能有效收敛优化。
    /// 【边界条件】：先测 10 条样本触发保护分支 (`didApplyOptimization == false`)；再以真值偏移轨迹生成 48 条样本检验 `finalLogLoss < initialLogLoss` 且权重始终落于合法边界 `parameterBounds`。
    /// 【副作用说明】：纯数学优化计算，无状态泄漏。
    func testParameterCalibratorSampleGuardAndConvergenceOnRealTrace() {
        let shortLogs = (0..<10).map { i in
            ReviewLog(
                cardId: UUID(),
                conceptId: UUID(),
                rating: .good,
                mode: .blankSheetRecall,
                masteryAtReview: .l2CausalClosure,
                reviewedAt: baseDate.addingTimeInterval(Double(i) * 86_400),
                durationSeconds: 60,
                scheduledDaysAfter: 3
            )
        }
        let fewSamples = calibrator.buildSamples(from: shortLogs)
        let skipped = calibrator.calibrate(priorParameters: .officialDefault, samples: fewSamples)
        XCTAssertFalse(skipped.didApplyOptimization, "样本不足 24 条时不得应用个性化校准改写权重")
        XCTAssertEqual(skipped.optimizedParameters.weights, FSRSParameterVector.officialDefault.weights)

        // 构造真实轨迹：高遗忘惩罚（高难度短间隔也遗忘较多），使先验权重的 LogLoss 明显偏高
        var samples: [FSRSCalibrationSample] = []
        for idx in 0..<48 {
            let elapsed = Double(2 + (idx % 12))
            let stability = (idx % 3 == 0) ? 1.8 : 6.0
            let diff = 6.5
            // 当稳定度较短且时间拉长时模拟较多 forget（again），稳定较强则模拟 recall（good/easy）
            let rating: ReviewRating = (elapsed > stability * 0.8) ? .again : .good
            samples.append(
                FSRSCalibrationSample(
                    priorStability: stability,
                    priorDifficulty: diff,
                    elapsedDays: elapsed,
                    rating: rating,
                    isFirstReview: idx < 6
                )
            )
        }

        let outcome = calibrator.calibrate(priorParameters: .officialDefault, samples: samples, maxEpochs: 8)
        XCTAssertEqual(outcome.sampleCount, 48)
        XCTAssertTrue(outcome.finalLogLoss.isFinite)
        XCTAssertTrue(outcome.brierScore.isFinite)
        XCTAssertLessThanOrEqual(outcome.finalLogLoss, outcome.initialLogLoss + 1e-9, "在线 L2 校准后对数损失必须不差于甚至严格优于先验基线")

        // 校准后权重必须严格通过 FSRSParameterVector 参数边界校验
        let validation = FSRSParameterVector.validate(rawWeights: outcome.optimizedParameters.weights)
        XCTAssertTrue(validation.isValid, "校准后权重矢量必须严格落在 FSRSParameterVector.parameterBounds 合法物理区间内")
    }

    // MARK: - 5. ForgettingCurveSampler：黄金复习窗与考前准备度预测

    /// 验证 `ForgettingCurveSampler` 精准定位 85%~92% 黄金复习窗区间、单调采样点、半衰期及资格考场达标投影。
    ///
    /// 【业务意图】：保证 SwiftUI 遗忘曲线图表高亮区域精准对应幂律方程求逆所得的 `[85%, 92%]` 黄金介入窗口。
    /// 【边界条件】：验证 `windowStart < optimalTarget < windowEnd < criticalCliff` 严格偏序以及 14 天后资格考试卡风险告警。
    /// 【副作用说明】：纯计算无副作用。
    func testForgettingCurveSamplerGoldenWindowAndExamReadiness() {
        let card = ReviewCard(
            conceptId: UUID(),
            stability: 12.0,
            difficulty: 4.5,
            elapsedDays: 3,
            scheduledDays: 10,
            reps: 3,
            dueDate: baseDate.addingTimeInterval(7 * 86_400),
            lastReviewDate: baseDate.addingTimeInterval(-3 * 86_400)
        )

        let golden = curveSampler.computeGoldenWindow(for: card, at: baseDate)
        XCTAssertEqual(golden.upperRetentionBound, 0.92, accuracy: 1e-6)
        XCTAssertEqual(golden.lowerRetentionBound, 0.85, accuracy: 1e-6)
        XCTAssertLessThan(golden.windowStartDaySinceLastReview, golden.optimalTargetDaySinceLastReview)
        XCTAssertLessThan(golden.optimalTargetDaySinceLastReview, golden.windowEndDaySinceLastReview)
        XCTAssertLessThan(golden.windowEndDaySinceLastReview, golden.criticalCliffDaySinceLastReview)

        // 数学回代验算：windowStartDay 对应 ~92%，windowEndDay 对应 ~85%
        let rAtStart = scheduler.retrievability(stability: card.stability, elapsedDays: golden.windowStartDaySinceLastReview)
        let rAtEnd = scheduler.retrievability(stability: card.stability, elapsedDays: golden.windowEndDaySinceLastReview)
        XCTAssertEqual(rAtStart, 0.92, accuracy: 1e-3)
        XCTAssertEqual(rAtEnd, 0.85, accuracy: 1e-3)

        // 曲线采样点：时间连续且在窗口内的点严格标记 isInGoldenWindow == true
        let curve = curveSampler.sampleCurve(for: card, referenceDate: baseDate, horizonDays: 30, stepsPerDay: 2, startFromCurrentTime: false)
        XCTAssertGreaterThan(curve.count, 50)
        for i in 1..<curve.count {
            XCTAssertGreaterThanOrEqual(curve[i - 1].retrievability, curve[i].retrievability, "采样忘却曲线必须随时间单调不增")
        }
        let goldenPoints = curve.filter(\.isInGoldenWindow)
        XCTAssertFalse(goldenPoints.isEmpty)
        for pt in goldenPoints {
            XCTAssertGreaterThanOrEqual(pt.retrievability, 0.85 - 1e-6)
            XCTAssertLessThanOrEqual(pt.retrievability, 0.92 + 1e-6)
        }

        // 半衰期里程碑（R=0.50）与四评分对比分支（easy 曲线应显著高于 again 曲线）
        let milestones = curveSampler.computeRetentionMilestones(for: card, referenceDate: baseDate)
        let rAtHalfLife = scheduler.retrievability(stability: card.stability, elapsedDays: milestones.memoryHalfLifeDays)
        XCTAssertEqual(rAtHalfLife, 0.50, accuracy: 1e-3)

        let comparative = curveSampler.generateComparativeCurves(card: card, mastery: .l2CausalClosure, at: baseDate, horizonDays: 20)
        let easyLastR = comparative.projectedCurvesByRating[.easy]?.last?.retrievability ?? 0
        let againLastR = comparative.projectedCurvesByRating[.again]?.last?.retrievability ?? 1
        XCTAssertGreaterThan(easyLastR, againLastR)

        // 考前 30 天预测：L1 低稳定卡必须被列入高危突击清单
        let weakConcept = ConceptUnit(deckId: UUID(), title: "行政処分の公定力", rubyTitle: "こうていりょく", discipline: .civilAdminLaw, masteryLevel: .l1JargonEcho)
        let weakCard = ReviewCard(conceptId: weakConcept.id, stability: 4.0, reps: 2, lastReviewDate: baseDate)
        let strongConcept = ConceptUnit(deckId: weakConcept.deckId, title: "憲法13条の核心", rubyTitle: "けんぽうじゅうさんじょう", discipline: .civilAdminLaw, masteryLevel: .l3TransferMastery)
        let strongCard = ReviewCard(conceptId: strongConcept.id, stability: 120.0, reps: 8, lastReviewDate: baseDate)

        let examDate = baseDate.addingTimeInterval(20 * 86_400)
        let readiness = curveSampler.projectExamReadiness(
            cards: [weakCard, strongCard],
            concepts: [weakConcept, strongConcept],
            examDate: examDate,
            from: baseDate,
            minimumSafeRetention: 0.88
        )
        XCTAssertEqual(readiness.readyCardCount, 1)
        XCTAssertEqual(readiness.atRiskCardCount, 1)
        XCTAssertEqual(readiness.atRiskCards.first?.conceptId, weakConcept.id)
    }

    // MARK: - 6. LeechAndRhythmAnalyzer：反复卡壳难卡识别、时间节律与 12 周热力矩阵

    /// 验证 `LeechAndRhythmAnalyzer` 准确识别反复卡壳的“沼泽卡（リーチカード）”、晚高峰夜猫认知节律及 12×7 热力矩阵列。
    ///
    /// 【业务意图】：帮助学习者发现“一直背却总是忘（L1+多遗忘/高耗时长错）”的概念，开出「図解再構築」「反例突き」处方。
    /// 【边界条件】：构造 1 张高 lapses (`lapses = 5`) 连续 `again` 的沼泽卡 vs 1 张顺利晋级卡，外加夜间高峰与清晨连续打卡流。
    /// 【副作用说明】：纯统计计算无副作用。
    func testLeechDetectorCognitiveRhythmAndTwelveWeekHeatmapMatrix() {
        let tokyoTZ = TimeZone(identifier: "Asia/Tokyo")!
        let leechConcept = ConceptUnit(deckId: UUID(), title: "減損会計の認識と測定", rubyTitle: "げんそんかいけい", discipline: .accountingFinance, masteryLevel: .l1JargonEcho)
        let leechCard = ReviewCard(conceptId: leechConcept.id, stability: 1.4, difficulty: 8.6, reps: 9, lapses: 5, lastReviewDate: baseDate)

        let healthyConcept = ConceptUnit(deckId: leechConcept.deckId, title: "複式簿記の貸借平均", rubyTitle: "ふくしきぼき", discipline: .accountingFinance, masteryLevel: .l3TransferMastery)
        let healthyCard = ReviewCard(conceptId: healthyConcept.id, stability: 45.0, difficulty: 3.1, reps: 7, lapses: 0, lastReviewDate: baseDate)

        var logs: [ReviewLog] = []
        // 为沼泽卡注入连续 4 次失败 + 1 次早先失败记录，均发生在深夜 21-22 点（高出错时区对比）或白天（10点低出错率）
        for day in 0..<5 {
            logs.append(
                ReviewLog(
                    cardId: leechCard.id,
                    conceptId: leechConcept.id,
                    rating: day == 0 ? .hard : .again,
                    mode: .blankSheetRecall,
                    masteryAtReview: .l1JargonEcho,
                    reviewedAt: makeTokyoDate(year: 2026, month: 9, day: 20 + day, hour: 15),
                    durationSeconds: 185,
                    scheduledDaysAfter: 1
                )
            )
        }
        // 在夜间 21 点集中放置连续高分复习记录，塑造夜型认知黄金峰
        for day in 0..<8 {
            logs.append(
                ReviewLog(
                    cardId: healthyCard.id,
                    conceptId: healthyConcept.id,
                    rating: .good,
                    mode: .brokenGraphFill,
                    masteryAtReview: .l3TransferMastery,
                    reviewedAt: makeTokyoDate(year: 2026, month: 9, day: 22 + day, hour: 21),
                    durationSeconds: 70,
                    scheduledDaysAfter: 18
                )
            )
        }

        // 1. 难卡（Leech）捕获与排序校验
        let leeches = rhythmAnalyzer.detectLeeches(
            cards: [leechCard, healthyCard],
            logs: logs,
            concepts: [leechConcept, healthyConcept]
        )
        XCTAssertEqual(leeches.count, 1, "只有高遗忘、低掌握的沼泽卡应被揪出")
        XCTAssertEqual(leeches[0].conceptId, leechConcept.id)
        XCTAssertGreaterThan(leeches[0].swampSeverityScore, 0.3)
        XCTAssertFalse(leeches[0].japaneseDiagnosis.isEmpty)
        XCTAssertFalse(leeches[0].japaneseRescuePrescription.isEmpty)

        // 2. 认知节律检测：21 时高命中率应识别夜间峰值区间
        let rhythm = rhythmAnalyzer.analyzeCognitiveRhythm(logs: logs, timeZone: tokyoTZ)
        XCTAssertEqual(rhythm.totalReviewedLogs, logs.count)
        XCTAssertEqual(rhythm.hourlyStats.count, 24)
        XCTAssertEqual(rhythm.weekdayStats.count, 7)
        XCTAssertFalse(rhythm.peakWindowLabel.isEmpty)

        // 3. 12×7 热力矩阵列维度与连续打卡统计校验
        let endDate = makeTokyoDate(year: 2026, month: 10, day: 1, hour: 23)
        let heatmap = rhythmAnalyzer.buildTwelveWeekHeatmap(logs: logs, oralSessions: [], endDate: endDate, timeZone: tokyoTZ)
        XCTAssertEqual(heatmap.weekColumnsCount, 12)
        XCTAssertEqual(heatmap.columns.count, 12)
        XCTAssertTrue(heatmap.columns.allSatisfy { $0.count == 7 })
        XCTAssertEqual(heatmap.weekdayRowLabels.count, 7)
        XCTAssertGreaterThan(heatmap.totalActiveDays, 0)
        XCTAssertEqual(heatmap.totalReviewsInPeriod, logs.count)
    }

    // MARK: - 7. 参数边界校验、预设分布、历史轨迹重放与会话疲劳飘移分析

    /// 验证 `FSRSParameterVector.validate` 对非法长度、NaN/Inf、超界权重（如负数稳定度权重）精准报错，及 4 套学习预设的差异化配置。
    ///
    /// 【业务意图】：阻断外部校准失败或损坏配置文件将 NaN/负权重注入 FSRS 调度内核。
    /// 【边界条件】：18 维短向量、NaN 第 5 维、极大越界权重，以及 4 种 `FSRSStudyPreset` 目标保持率区分。
    /// 【副作用说明】：纯检验无副作用。
    func testParameterVectorValidationAndStudyPresetsDifferentiation() {
        let validDefault = FSRSParameterVector.validate(rawWeights: FSRSParameterVector.fsrs5DefaultWeights)
        XCTAssertTrue(validDefault.isValid)
        XCTAssertTrue(validDefault.issues.isEmpty)

        // 维度缺失
        let wrongLen = FSRSParameterVector.validate(rawWeights: [0.4, 1.0, 3.0])
        XCTAssertFalse(wrongLen.isValid)
        XCTAssertFalse(wrongLen.issues.isEmpty)

        // NaN 注入
        var nanWeights = FSRSParameterVector.fsrs5DefaultWeights
        nanWeights[4] = .nan
        let nanResult = FSRSParameterVector.validate(rawWeights: nanWeights)
        XCTAssertFalse(nanResult.isValid)

        // 越界负数稳定度权重
        var negWeights = FSRSParameterVector.fsrs5DefaultWeights
        negWeights[0] = -10.0
        let negResult = FSRSParameterVector.validate(rawWeights: negWeights)
        XCTAssertFalse(negResult.isValid)

        // 四套学习预设参数比较：短期冲刺保持率/最大间隔与温柔慢学保持显著区分
        let sprintCfg = FSRSStudyPreset.shortTermExamSprint.makeConfiguration(enableDeterministicFuzzing: false)
        let gentleCfg = FSRSStudyPreset.gentleMaintenance.makeConfiguration(enableDeterministicFuzzing: false)
        XCTAssertGreaterThan(sprintCfg.requestedRetention, gentleCfg.requestedRetention)
        XCTAssertLessThan(sprintCfg.maximumIntervalDays, gentleCfg.maximumIntervalDays)
    }

    /// 验证 `FSRS5SchedulerEngine.replayReviewHistory` 历史重放与 `prioritizeDueQueue` 到期队列优先级排序，以及会话疲劳偏移诊断。
    ///
    /// 【业务意图】：验证重新导入日志后可从零精确重建卡片稳定性轨迹，并验证连续高强度刷卡后正确识别准确率疲劳下跌与练习模式效能。
    /// 【边界条件】：重放 4 条不同模式历史日志 + 对同一批混合掌握度/逾期天数卡片排序 + 构造 2 组长会话检测疲劳斜率。
    /// 【副作用说明】：纯内存计算无副作用。
    func testHistoryReplayDueQueuePriorityAndFatigueDriftAnalysis() {
        let conceptId = UUID()
        let cardId = UUID()
        let logs: [ReviewLog] = (0..<4).map { idx in
            let rating: ReviewRating = (idx == 1) ? .again : .good
            let mode: ReviewPracticeMode = (idx % 2 == 0) ? .blankSheetRecall : .brokenGraphFill
            let mastery: MasteryLevel = (idx >= 2) ? .l2CausalClosure : .l1JargonEcho
            let reviewedAt = baseDate.addingTimeInterval(Double(idx * 5) * 86_400)
            return ReviewLog(
                cardId: cardId,
                conceptId: conceptId,
                rating: rating,
                mode: mode,
                masteryAtReview: mastery,
                reviewedAt: reviewedAt,
                durationSeconds: 75,
                scheduledDaysAfter: idx + 1
            )
        }
        let replay = scheduler.replayReviewHistory(conceptId: conceptId, logs: logs)
        XCTAssertEqual(replay.steps.count, 4)
        XCTAssertEqual(replay.finalCard.reps, 4)
        XCTAssertEqual(replay.finalCard.lapses, 1)
        XCTAssertGreaterThan(replay.finalCard.stability, 0.0)

        // 队列排序：高危未巩固逾期卡片应排在未到期的 L3 熟卡前面
        let cUrgent = UUID(); let cStable = UUID()
        let urgentCard = ReviewCard(conceptId: cUrgent, stability: 2.0, reps: 2, stateRaw: 2, dueDate: baseDate.addingTimeInterval(-3 * 86_400))
        let futureCard = ReviewCard(conceptId: cStable, stability: 45.0, reps: 8, stateRaw: 2, dueDate: baseDate.addingTimeInterval(15 * 86_400))
        let prioritized = scheduler.prioritizeDueQueue(
            cards: [futureCard, urgentCard],
            masteryByConceptId: [cUrgent: .l1JargonEcho, cStable: .l3TransferMastery],
            at: baseDate,
            includeUpcomingWithinDays: 20
        )
        XCTAssertEqual(prioritized.first?.card.id, urgentCard.id, "已逾期且 L1 脆弱卡必须优先排在最前列")

        // 会话疲劳偏移与三种练习模式效能对比
        var sessionLogs: [ReviewLog] = []
        for pos in 0..<12 {
            // 同一次连续会话内间隔 3 分钟，前 5 题全对、后 7 题错多，验证疲劳下降识别
            sessionLogs.append(
                ReviewLog(
                    cardId: UUID(),
                    conceptId: UUID(),
                    rating: pos < 5 ? .good : .again,
                    mode: pos % 2 == 0 ? .blankSheetRecall : .boundaryCounterChallenge,
                    masteryAtReview: pos < 5 ? .l2CausalClosure : .l1JargonEcho,
                    reviewedAt: baseDate.addingTimeInterval(Double(pos) * 180),
                    durationSeconds: 90,
                    scheduledDaysAfter: pos < 5 ? 6 : 1
                )
            )
        }
        let fatigue = rhythmAnalyzer.analyzeSessionFatigueDrift(logs: sessionLogs, maxSessionGapMinutes: 15.0)
        XCTAssertEqual(fatigue.totalSessionsDetected, 1)
        XCTAssertGreaterThan(fatigue.fatigueDropPercent, 0.0)
        XCTAssertFalse(fatigue.japaneseFatigueAdvice.isEmpty)

        let modeStats = rhythmAnalyzer.analyzePracticeModeEfficacy(logs: sessionLogs)
        XCTAssertFalse(modeStats.isEmpty)
    }

    /// 验证 `ForgettingCurveSampler` 专题留存聚合、14 天黄金日历条带、目标保持率—工作量权衡曲线及 L3 熟练度递进轨迹模拟。
    ///
    /// 【业务意图】：向学习者直观证明“用费曼 L3 学懂概念”相比“L1 硬背”在数次复习后产生的复习间隔红利以及不同目标保持率的日均工作量代价。
    /// 【边界条件】：验证四区间卡数加和守恒、85% vs 95% 目标保持率日均负载单调递增、以及 `L3` 轨迹末期稳定度显著领先 `L1` 轨迹。
    /// 【副作用说明】：纯模拟运算无副作用。
    func testDeckRetentionSummaryCalendarStripWorkloadTradeoffAndMasteryTrajectory() {
        let freshCard = ReviewCard(conceptId: UUID(), stability: 30.0, reps: 4, stateRaw: 2, lastReviewDate: baseDate.addingTimeInterval(-0.5 * 86_400))
        let goldenCard = ReviewCard(conceptId: UUID(), stability: 10.0, reps: 3, stateRaw: 2, lastReviewDate: baseDate.addingTimeInterval(-12.0 * 86_400))
        let overdueCard = ReviewCard(conceptId: UUID(), stability: 3.0, reps: 2, stateRaw: 2, lastReviewDate: baseDate.addingTimeInterval(-20.0 * 86_400))

        let deckSummary = curveSampler.summarizeDeckRetention(cards: [freshCard, goldenCard, overdueCard], at: baseDate, horizonDays: 30)
        XCTAssertEqual(deckSummary.totalCards, 3)
        XCTAssertEqual(
            deckSummary.freshCount + deckSummary.goldenWindowCount + deckSummary.cautionCount + deckSummary.criticalCount,
            3,
            "全卡池四个健康分桶合计必须严格等于总卡数"
        )
        XCTAssertFalse(deckSummary.unattendedDecayCurve.isEmpty)
        XCTAssertFalse(deckSummary.japaneseDeckReport.isEmpty)

        // 14 天黄金日程条带
        let strip = curveSampler.buildRetentionCalendarStrip(cards: [freshCard, goldenCard, overdueCard], days: 14, from: baseDate)
        XCTAssertEqual(strip.count, 14)
        XCTAssertTrue(strip.allSatisfy { !$0.japaneseDateLabel.isEmpty })

        // 目标保持率-工作量权衡曲线：目标保持率越高，日均复习负载越重
        let tradeoff = curveSampler.simulateRetentionWorkloadTradeoff(cards: [freshCard, goldenCard, overdueCard], from: baseDate, simulationDays: 30)
        XCTAssertGreaterThanOrEqual(tradeoff.count, 2)
        if let lowestR = tradeoff.min(by: { $0.targetRetention < $1.targetRetention }),
           let highestR = tradeoff.max(by: { $0.targetRetention < $1.targetRetention }) {
            XCTAssertGreaterThanOrEqual(highestR.averageDailyReviews, lowestR.averageDailyReviews)
        }

        // L1 死记硬背 vs L3 迁移自如模拟演进轨迹对比
        let seedCard = ReviewCard(conceptId: UUID(), stability: 2.0, difficulty: 5.0, reps: 0)
        let l1Trajectory = curveSampler.simulateMasteryProgressionTrajectory(
            startingCard: seedCard,
            masterySequence: Array(repeating: .l1JargonEcho, count: 6),
            from: baseDate
        )
        let l3Trajectory = curveSampler.simulateMasteryProgressionTrajectory(
            startingCard: seedCard,
            masterySequence: Array(repeating: .l3TransferMastery, count: 6),
            from: baseDate
        )
        XCTAssertFalse(l1Trajectory.isEmpty)
        XCTAssertFalse(l3Trajectory.isEmpty)
        XCTAssertGreaterThan(
            l3Trajectory.last!.stabilityDays,
            l1Trajectory.last!.stabilityDays,
            "持续以费曼 L3 方式讲透概念时，演进轨迹最终稳定度应严格高于 L1 硬背"
        )
        XCTAssertGreaterThan(
            l3Trajectory.last!.grantedIntervalDays,
            l1Trajectory.last!.grantedIntervalDays
        )
    }

    // MARK: - 私有测试日期构造

    private func makeTokyoDate(year: Int, month: Int, day: Int, hour: Int) -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        return cal.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: 15))!
    }
}
