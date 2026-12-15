import Foundation

/// 【职责说明】：FSRS-5 卡片生命周期状态枚举（映射到 `ReviewCard.stateRaw` 整数存储）。
/// 【设计模式】：状态值对象枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum FSRSCardState: Int, Codable, CaseIterable, Hashable, Sendable {
    /// 新学概念（尚未进行任何复盘）。
    case new = 0
    /// 首次学习巩固阶段。
    case learning = 1
    /// 长期记忆常规复习阶段。
    case review = 2
    /// 遗忘后重学阶段（曾经记住但本次评分为 `again`）。
    case relearning = 3

    public var japaneseTitle: String {
        switch self {
        case .new: return "新規"
        case .learning: return "初期定着"
        case .review: return "長期復習"
        case .relearning: return "再定着"
        }
    }
}

/// 【职责说明】：单次 FSRS-5 调度演算的详细透明度拆解（展示原始 FSRS-5 稳定度、费曼调制系数、难度变迁与下次预定日）。
/// 【设计模式】：计算审计值对象 (Diagnostic Breakdown)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FSRSScheduleBreakdown: Hashable, Sendable {
    public let updatedCard: ReviewCard
    public let priorRetrievability: Double
    public let rawFSRS5Stability: Double
    public let feynmanMultiplier: Double
    public let practiceModeMultiplier: Double
    public let modulatedStability: Double
    public let priorDifficulty: Double
    public let updatedDifficulty: Double
    public let unroundedOptimalInterval: Double
    public let appliedFuzzDeltaDays: Int
    public let scheduledIntervalDays: Int
    public let isSameDayReview: Bool
    public let japaneseScheduleNote: String
}

/// 【职责说明】：复盘界面四个评分按钮下方预计算的日语间隔预览标签（例：`明日` / `5日後` / `2週間後`）。
/// 【设计模式】：只读视图模型 (Preview DTO)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RatingIntervalPreview: Identifiable, Hashable, Sendable {
    public var id: ReviewRating { rating }
    public let rating: ReviewRating
    public let scheduledDays: Int
    public let projectedStability: Double
    public let nextDueDate: Date
    public let japaneseIntervalLabel: String
}

/// 【职责说明】：待复习卡片智能队列优先级排序条目（融合遗忘紧急度、未掌握风险与反复遗忘权重）。
/// 【设计模式】：队列排序项值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ReviewQueuePriorityItem: Identifiable, Hashable, Sendable {
    public var id: UUID { card.id }
    public let card: ReviewCard
    public let masteryLevel: MasteryLevel
    public let currentRetrievability: Double
    public let overdueDays: Double
    public let urgencyScore: Double
    public let japaneseUrgencyTag: String
}

/// 【职责说明】：严格实现 FSRS-5（19参数 + 同日短期修正 + 平均回归难度）并融汇 KataruNote 费曼掌握度稳定度加权的间隔重复调度引擎。
/// 【设计模式】：策略模式 (Concrete Strategy) + 无状态调度器。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP)与依赖倒置原则(DIP)，完整实现 `IFSRSScheduler`。
public struct FSRS5SchedulerEngine: IFSRSScheduler, Sendable {
    public let configuration: FSRSConfiguration

    public init(configuration: FSRSConfiguration = .standard) {
        self.configuration = configuration
    }

    public init(preset: FSRSStudyPreset, enableFuzzing: Bool = true) {
        self.configuration = preset.makeConfiguration(enableDeterministicFuzzing: enableFuzzing)
    }

    // MARK: - IFSRSScheduler 核心协议实现

    /// 根据本次复盘评分与概念当前费曼掌握等级，计算更新后的稳定度、难度、复习次数与下次到期日期。
    ///
    /// 【业务意图】：
    /// 1. 在标准 FSRS-5 记忆动力学之上，融合费曼掌握度系数（L0/L1 收紧间隔防止死记假象，L2/L3 释放长周期红利）。
    /// 2. 结合卡点重学记录（lapses）精确维护卡片生命周期状态机。
    /// 【边界条件】：
    /// 1. 新卡（`reps == 0` 且 `lastReviewDate == nil`）使用 FSRS-5 `S0(G)` 与 `D0(G)`。
    /// 2. 同一天多次复盘（`elapsedDays == 0`）启用 FSRS-5 核心新增的 `w17/w18` 短期稳定度公式。
    /// 3. 计算出的 `scheduledDays` 严格限制在 `[0, configuration.maximumIntervalDays]` 并保证 `>= 1`（除 `again` 重学模式可置为当日/次日）。
    /// 【副作用说明】：返回更新字段后的新 `ReviewCard` 值副本。
    public func schedule(
        card: ReviewCard,
        rating: ReviewRating,
        mastery: MasteryLevel,
        at date: Date
    ) -> ReviewCard {
        scheduleWithBreakdown(
            card: card,
            rating: rating,
            mastery: mastery,
            practiceMode: card.preferredMode,
            at: date
        ).updatedCard
    }

    /// 逐日推演未来指定天数（通常为 30 或 90 天）的每日待复习卡片数与预计口述/补全耗时。
    ///
    /// 【业务意图】：在「復習分析」看板绘制未来负荷柱状图，提前警示考前复习洪峰，并支持结合费曼掌握度调制。
    /// 【边界条件】：
    /// 1. `days <= 0` 或 `cards.isEmpty` 安全返回空数组或全零曲线。
    /// 2. 采用基于预期提取概率的滚动前向推演：一张今天复习完的卡会在后续第 k 天再次到期，从而真实反映复利叠加后的复习量！
    /// 【副作用说明】：纯计算无副作用。
    public func forecastWorkload(
        cards: [ReviewCard],
        days: Int,
        from startDate: Date
    ) -> [DailyForecastPoint] {
        forecastWorkload(cards: cards, masteryByConceptId: [:], days: days, from: startDate)
    }

    /// 结合各概念真实费曼掌握等级（`masteryByConceptId`）及 `feynmanModulationStrength` 逐日推演未来工作量。
    ///
    /// 【业务意图】：当 L0/L1 概念占比高时，在未来 30/90 天预测中准确体现因费曼间隔收紧带来的近期复盘密度提升。
    /// 【边界条件】：字典缺失的概念依复习次数平滑推定默认掌握度（新卡 L1，已复习卡 L2）。
    /// 【副作用说明】：纯计算无副作用。
    public func forecastWorkload(
        cards: [ReviewCard],
        masteryByConceptId: [UUID: MasteryLevel],
        days: Int,
        from startDate: Date
    ) -> [DailyForecastPoint] {
        let horizon = max(1, min(365, days))
        let calendar = Calendar(identifier: .gregorian)
        let startOfFirstDay = calendar.startOfDay(for: startDate)

        guard !cards.isEmpty else {
            return (0..<horizon).compactMap { offset -> DailyForecastPoint? in
                guard let day = calendar.date(byAdding: .day, value: offset, to: startOfFirstDay) else { return nil }
                return DailyForecastPoint(date: day, dueCount: 0, estimatedMinutes: 0)
            }
        }

        /// 【职责说明】：前向多日负荷推演中跟踪单张卡片模拟记忆状态的值类型。
        /// 【设计模式】：轻量模拟状态快照。
        /// 【设计原则】：遵循单一职责原则(SRP)。
        struct SimCard {
            var stability: Double
            var difficulty: Double
            var reps: Int
            var lapses: Int
            var stateRaw: Int
            var dueDayOffset: Int
            var lastReviewDayOffset: Int
            let mode: ReviewPracticeMode
            let mastery: MasteryLevel
        }

        var simQueue: [SimCard] = cards.map { card in
            let dueStart = calendar.startOfDay(for: card.dueDate)
            let dayDiff = calendar.dateComponents([.day], from: startOfFirstDay, to: dueStart).day ?? 0
            // 已经过期积压的卡片归入第 0 天（今日待办）
            let clampedDue = max(0, dayDiff)
            let lastOffset: Int
            if let last = card.lastReviewDate {
                let lastStart = calendar.startOfDay(for: last)
                lastOffset = calendar.dateComponents([.day], from: startOfFirstDay, to: lastStart).day ?? -card.elapsedDays
            } else {
                lastOffset = -max(0, card.elapsedDays)
            }
            let inferredMastery = masteryByConceptId[card.conceptId] ?? (card.reps == 0 ? .l1JargonEcho : .l2CausalClosure)
            return SimCard(
                stability: max(0.1, card.stability),
                difficulty: min(10.0, max(1.0, card.difficulty)),
                reps: card.reps,
                lapses: card.lapses,
                stateRaw: card.stateRaw,
                dueDayOffset: clampedDue,
                lastReviewDayOffset: lastOffset,
                mode: card.preferredMode,
                mastery: inferredMastery
            )
        }

        var dailyCounts = Array(repeating: 0, count: horizon)
        var dailyMinutesRaw = Array(repeating: 0.0, count: horizon)

        // 逐日扫描各卡片是否到期，并模拟完成该次复习后下一次落到未来哪一天
        for day in 0..<horizon {
            for idx in simQueue.indices {
                guard simQueue[idx].dueDayOffset == day else { continue }
                dailyCounts[day] += 1
                dailyMinutesRaw[day] += configuration.estimatedMinutes(for: simQueue[idx].mode, mastery: simQueue[idx].mastery)

                // 估算该卡片在当天复习时的回忆概率 R，用于决定大概率模拟评级
                let elapsed = max(0, day - simQueue[idx].lastReviewDayOffset)
                let r = simQueue[idx].reps == 0
                    ? configuration.requestedRetention
                    : retrievability(stability: simQueue[idx].stability, elapsedDays: Double(elapsed))

                // 模拟预期评分：R >= 0.86 取 Good，略低且高难度取 Hard，过低（< 0.60）触发遗忘重学
                let expectedRating: ReviewRating
                if r < 0.60 {
                    expectedRating = .again
                } else if r < 0.80 && simQueue[idx].difficulty >= 6.8 {
                    expectedRating = .hard
                } else if r >= 0.94 && simQueue[idx].difficulty <= 4.2 && simQueue[idx].reps >= 2 {
                    expectedRating = .easy
                } else {
                    expectedRating = .good
                }

                // 使用含费曼调节系数 `feynmanModulationStrength` 的纯无模糊引擎状态前推
                let nextState = stepSimulatedCard(
                    stability: simQueue[idx].stability,
                    difficulty: simQueue[idx].difficulty,
                    reps: simQueue[idx].reps,
                    stateRaw: simQueue[idx].stateRaw,
                    elapsedDays: Double(elapsed),
                    rating: expectedRating,
                    mastery: simQueue[idx].mastery
                )

                simQueue[idx].stability = nextState.stability
                simQueue[idx].difficulty = nextState.difficulty
                simQueue[idx].reps += 1
                if expectedRating == .again {
                    simQueue[idx].lapses += 1
                }
                simQueue[idx].stateRaw = nextState.stateRaw
                simQueue[idx].lastReviewDayOffset = day
                // 若模拟是 Again（重学间隔 <= 1），排到次日避免在同一日无限自增计数
                let stepDays = max(1, nextState.intervalDays)
                simQueue[idx].dueDayOffset = day + stepDays
            }
        }

        var points: [DailyForecastPoint] = []
        points.reserveCapacity(horizon)
        for day in 0..<horizon {
            if let date = calendar.date(byAdding: .day, value: day, to: startOfFirstDay) {
                points.append(
                    DailyForecastPoint(
                        date: date,
                        dueCount: dailyCounts[day],
                        estimatedMinutes: dailyCounts[day] == 0 ? 0 : max(1, Int(dailyMinutesRaw[day].rounded()))
                    )
                )
            }
        }
        return points
    }

    /// 计算自上次复习起经过 `elapsedDays` 天后的记忆提取概率 `R(t, S)`（范围 `0.0 ~ 1.0`）。
    ///
    /// 【业务意图】：精确复现 FSRS-5 幂律遗忘曲线：`R(t, S) = (1 + (19/81) * t / S)^(-0.5)`。
    /// 【边界条件】：`elapsedDays <= 0` 返回 `1.0`；极小稳定度钳位为 `>= 0.05` 防止除以零。
    /// 【副作用说明】：纯函数无副作用。
    public func retrievability(stability: Double, elapsedDays: Double) -> Double {
        guard elapsedDays.isFinite, elapsedDays > 0.0 else { return 1.0 }
        let safeStability = stability.isFinite ? max(0.05, stability) : 0.05
        let base = 1.0 + FSRSParameterVector.retentionScaleFactor * (elapsedDays / safeStability)
        let r = pow(base, FSRSParameterVector.decayExponent)
        return min(1.0, max(0.0, r))
    }

    // MARK: - 完整数学调度与透明分解接口

    /// 执行一次完整的 FSRS-5 + 费曼掌握度 + 练习模式调度，并返回详尽演算分解报告。
    ///
    /// 【业务意图】：既更新调度卡片状态，又向 UI 展示“なぜ次回が N 日後なのか”的记忆科学依据。
    /// 【边界条件】：所有计算严格校验有限性与上下界，保持单调有序（`again <= hard <= good <= easy`）。
    /// 【副作用说明】：纯函数无副作用。
    public func scheduleWithBreakdown(
        card: ReviewCard,
        rating: ReviewRating,
        mastery: MasteryLevel,
        practiceMode: ReviewPracticeMode,
        at date: Date
    ) -> FSRSScheduleBreakdown {
        let w = configuration.parameters
        let isNewCard = (card.reps == 0 && card.lastReviewDate == nil) || card.stateRaw == FSRSCardState.new.rawValue

        // 计算距离上次复习的真实天数
        let actualElapsedDays: Double
        if let lastDate = card.lastReviewDate {
            let seconds = max(0.0, date.timeIntervalSince(lastDate))
            actualElapsedDays = seconds / 86400.0
        } else {
            actualElapsedDays = Double(max(0, card.elapsedDays))
        }
        let elapsedWholeDays = max(0, Int(floor(actualElapsedDays)))
        let isSameDay = !isNewCard && actualElapsedDays < 1.0

        let priorStability = max(0.05, card.stability.isFinite ? card.stability : 2.0)
        let priorDifficulty = min(10.0, max(1.0, card.difficulty.isFinite ? card.difficulty : w.w4InitialDifficultyBaseline))
        let priorR = isNewCard ? 1.0 : retrievability(stability: priorStability, elapsedDays: actualElapsedDays)

        // 1. 演算基础 FSRS-5 新稳定度 S' 与新难度 D'
        let rawStability: Double
        let nextDifficultyValue: Double
        let nextState: FSRSCardState
        let nextLapses: Int

        if isNewCard {
            rawStability = w.initialStability(for: rating)
            nextDifficultyValue = initialDifficulty(for: rating)
            nextState = (rating == .again || rating == .hard) ? .learning : .review
            nextLapses = card.lapses + (rating == .again ? 1 : 0)
        } else if isSameDay {
            // FSRS-5 核心特性：同日多次练习采用 w17/w18 短期稳定度修正
            rawStability = shortTermStability(currentStability: priorStability, rating: rating)
            nextDifficultyValue = nextDifficulty(currentDifficulty: priorDifficulty, rating: rating)
            if rating == .again {
                nextState = .relearning
                nextLapses = card.lapses + 1
            } else {
                nextState = .review
                nextLapses = card.lapses
            }
        } else {
            nextDifficultyValue = nextDifficulty(currentDifficulty: priorDifficulty, rating: rating)
            if rating == .again {
                rawStability = nextForgetStability(
                    difficulty: priorDifficulty,
                    stability: priorStability,
                    retrievability: priorR
                )
                nextState = .relearning
                nextLapses = card.lapses + 1
            } else {
                rawStability = nextRecallStability(
                    difficulty: priorDifficulty,
                    stability: priorStability,
                    retrievability: priorR,
                    rating: rating
                )
                nextState = .review
                nextLapses = card.lapses
            }
        }

        // 2. 应用 KataruNote 独创的「费曼掌握度稳定度加权」与「主动练习模式加权」
        let feynmanBase = mastery.fsrsStabilityMultiplier
        let blendedFeynman = 1.0 + (feynmanBase - 1.0) * configuration.feynmanModulationStrength
        let feynmanMult: Double
        let modeMult: Double

        if rating == .again {
            // 遗忘时若掌握度低则按原样缩紧，若原本 L2/L3 却突然忘记则不额外放大稳定度
            feynmanMult = min(1.0, blendedFeynman)
            modeMult = 1.0
        } else {
            feynmanMult = min(1.45, max(0.55, blendedFeynman))
            modeMult = practiceModeConsolidationMultiplier(mode: practiceMode, rating: rating)
        }

        let modulatedStability = max(0.05, min(3650.0, rawStability * feynmanMult * modeMult))

        // 3. 将稳定度换算为目标提取率 `requestedRetention` 下的最优间隔天数
        let unroundedInterval = optimalIntervalDays(
            stability: modulatedStability,
            targetRetention: configuration.requestedRetention
        )

        var scheduledDays: Int
        if rating == .again {
            // 遗忘卡片收紧为当日（0天/数小时重练）或次日（1天）
            scheduledDays = isSameDay ? 0 : 1
        } else {
            let rounded = Int(unroundedInterval.rounded())
            scheduledDays = max(1, min(configuration.maximumIntervalDays, rounded))
            if rating == .easy && scheduledDays == 1 && !isNewCard {
                scheduledDays = min(configuration.maximumIntervalDays, 2)
            }
        }

        // 4. 若开启模糊分散（Fuzzing）且间隔 > 7 天，应用确定性伪随机平滑分散
        var fuzzDelta = 0
        if configuration.enableFuzzing && scheduledDays > 7 && rating != .again {
            let fuzzed = applyDeterministicFuzz(
                interval: scheduledDays,
                cardId: card.id,
                reps: card.reps,
                rating: rating
            )
            fuzzDelta = fuzzed - scheduledDays
            scheduledDays = fuzzed
        }

        let calendar = Calendar(identifier: .gregorian)
        let nextDueDate: Date
        if scheduledDays == 0 {
            // 当日再挑战：安排 15 分钟后
            nextDueDate = date.addingTimeInterval(15 * 60)
        } else {
            let baseStart = calendar.startOfDay(for: date)
            nextDueDate = calendar.date(byAdding: .day, value: scheduledDays, to: baseStart) ?? date.addingTimeInterval(Double(scheduledDays) * 86400.0)
        }

        var updatedCard = card
        updatedCard.stability = modulatedStability
        updatedCard.difficulty = nextDifficultyValue
        updatedCard.elapsedDays = elapsedWholeDays
        updatedCard.scheduledDays = scheduledDays
        updatedCard.reps = card.reps + 1
        updatedCard.lapses = nextLapses
        updatedCard.stateRaw = nextState.rawValue
        updatedCard.dueDate = nextDueDate
        updatedCard.lastReviewDate = date
        updatedCard.preferredMode = practiceMode

        let note = synthesizeJapaneseScheduleNote(
            rating: rating,
            mastery: mastery,
            feynmanMult: feynmanMult,
            scheduledDays: scheduledDays,
            isSameDay: isSameDay
        )

        return FSRSScheduleBreakdown(
            updatedCard: updatedCard,
            priorRetrievability: priorR,
            rawFSRS5Stability: rawStability,
            feynmanMultiplier: feynmanMult,
            practiceModeMultiplier: modeMult,
            modulatedStability: modulatedStability,
            priorDifficulty: priorDifficulty,
            updatedDifficulty: nextDifficultyValue,
            unroundedOptimalInterval: unroundedInterval,
            appliedFuzzDeltaDays: fuzzDelta,
            scheduledIntervalDays: scheduledDays,
            isSameDayReview: isSameDay,
            japaneseScheduleNote: note
        )
    }

    /// 一次性预计算四个评分按钮对应的下一次复盘间隔预览，供复盘按钮展示。
    ///
    /// 【业务意图】：让学习者在按下「詰まった」「因果を説明できた」「完璧に語れた」前直观看见复盘跨度。
    /// 【边界条件】：强制保证 `again <= hard <= good <= easy` 单调有序显示，即便在罕见离散舍入边界亦然。
    /// 【副作用说明】：纯函数无副作用。
    public func previewAllRatings(
        card: ReviewCard,
        mastery: MasteryLevel,
        practiceMode: ReviewPracticeMode? = nil,
        at date: Date = Date()
    ) -> [RatingIntervalPreview] {
        let mode = practiceMode ?? card.preferredMode
        var previews: [RatingIntervalPreview] = []
        var prevDays = -1

        for rating in [ReviewRating.again, .hard, .good, .easy] {
            let result = scheduleWithBreakdown(
                card: card,
                rating: rating,
                mastery: mastery,
                practiceMode: mode,
                at: date
            )
            var days = result.scheduledIntervalDays
            if days < prevDays {
                days = prevDays
            }
            if rating == .good && days == prevDays && days > 0 && card.reps > 0 && prevDays < configuration.maximumIntervalDays {
                // 若 Hard 与 Good 撞在同一离散天数，微增 1 天保证视觉区分度
                days = min(configuration.maximumIntervalDays, prevDays + 1)
            }
            if rating == .easy && days <= prevDays && prevDays < configuration.maximumIntervalDays {
                days = min(configuration.maximumIntervalDays, prevDays + 1)
            }
            prevDays = days

            previews.append(
                RatingIntervalPreview(
                    rating: rating,
                    scheduledDays: days,
                    projectedStability: result.modulatedStability,
                    nextDueDate: result.updatedCard.dueDate,
                    japaneseIntervalLabel: formatJapaneseInterval(days: days)
                )
            )
        }
        return previews
    }

    /// 根据当前时间提取并按紧迫程度排序今日待复习卡片队列。
    ///
    /// 【业务意图】：优先把“提取概率已跌破警戒线 + 掌握度尚处于 L0/L1”的高危卡片排到队列最前。
    /// 【边界条件】：若传入 `includeUpcomingWithinDays > 0`，可附带明天预习卡片。
    /// 【副作用说明】：纯函数无副作用。
    public func prioritizeDueQueue(
        cards: [ReviewCard],
        masteryByConceptId: [UUID: MasteryLevel],
        at date: Date = Date(),
        includeUpcomingWithinDays: Int = 0
    ) -> [ReviewQueuePriorityItem] {
        let cutoffDate = date.addingTimeInterval(Double(max(0, includeUpcomingWithinDays)) * 86400.0)
        var items: [ReviewQueuePriorityItem] = []

        for card in cards where card.dueDate <= cutoffDate {
            let mastery = masteryByConceptId[card.conceptId] ?? .l1JargonEcho
            let elapsed: Double
            if let last = card.lastReviewDate {
                elapsed = max(0.0, date.timeIntervalSince(last) / 86400.0)
            } else {
                elapsed = Double(max(0, card.elapsedDays))
            }

            let r = card.reps == 0 ? 0.5 : retrievability(stability: card.stability, elapsedDays: elapsed)
            let overdueDays = max(0.0, date.timeIntervalSince(card.dueDate) / 86400.0)
            let masteryUrgency: Double
            switch mastery {
            case .l0Unstarted: masteryUrgency = 22.0
            case .l1JargonEcho: masteryUrgency = 15.0
            case .l2CausalClosure: masteryUrgency = 5.0
            case .l3TransferMastery: masteryUrgency = 0.0
            }

            let lapseWeight = Double(min(8, card.lapses)) * 3.5
            let memoryDecayUrgency = (1.0 - r) * 65.0
            let overdueBoost = min(20.0, overdueDays * 2.5)
            let urgency = memoryDecayUrgency + masteryUrgency + lapseWeight + overdueBoost

            let tag: String
            if overdueDays >= 2.0 && r < 0.72 {
                tag = "忘却危険・要救済"
            } else if mastery <= .l1JargonEcho {
                tag = "理解不足（\(mastery.code)）"
            } else if card.reps == 0 {
                tag = "新規導入"
            } else if overdueDays >= 0.5 {
                tag = "期限超過 \(Int(overdueDays.rounded()))日"
            } else {
                tag = "最適タイミング"
            }

            items.append(
                ReviewQueuePriorityItem(
                    card: card,
                    masteryLevel: mastery,
                    currentRetrievability: r,
                    overdueDays: overdueDays,
                    urgencyScore: urgency,
                    japaneseUrgencyTag: tag
                )
            )
        }

        return items.sorted { lhs, rhs in
            if abs(lhs.urgencyScore - rhs.urgencyScore) > 1e-4 {
                return lhs.urgencyScore > rhs.urgencyScore
            }
            return lhs.card.dueDate < rhs.card.dueDate
        }
    }

    // MARK: - FSRS-5 核心数学公式组

    /// 计算首次学习评定后的初始难度 `D0(G) = clamp(w4 - exp(w5 * (G - 1)) + 1, 1, 10)`。
    ///
    /// 【业务意图】：依据首次回忆轻松度确立卡片内在难度基线，越快答出则初始难度越低。
    /// 【边界条件】：严格将难度钳位在 FSRS 标准闭区间 `[1.0, 10.0]`。
    /// 【副作用说明】：纯数学公式，无副作用。
    public func initialDifficulty(for rating: ReviewRating) -> Double {
        let w = configuration.parameters
        let g = Double(rating.rawValue)
        let d0 = w.w4InitialDifficultyBaseline - exp(w.w5InitialDifficultyDecay * (g - 1.0)) + 1.0
        return min(10.0, max(1.0, d0))
    }

    /// 计算 FSRS-5 线性阻尼＋平均回归难度更新 `D'(D, G)`（以 `D0(4)` 为回归锚点）。
    ///
    /// 【业务意图】：在多次复盘间动态调整概念难度，既避免极难卡无限卡在 10 分，也平滑回归全局易度均值。
    /// 【边界条件】：采用 `(10 - D)/9` 阻尼抑制极端漂移，结果严格限制在 `[1.0, 10.0]`。
    /// 【副作用说明】：纯数学公式，无副作用。
    public func nextDifficulty(currentDifficulty d: Double, rating: ReviewRating) -> Double {
        let w = configuration.parameters
        let g = Double(rating.rawValue)
        let deltaD = -w.w6DifficultyDelta * (g - 3.0)
        // FSRS-5 线性阻尼：越接近 10 分上限，继续向上攀升越平缓
        let linearDamped = d + deltaD * ((10.0 - d) / 9.0)
        let anchorD0Easy = initialDifficulty(for: .easy)
        let reverted = w.w7MeanReversionWeight * anchorD0Easy + (1.0 - w.w7MeanReversionWeight) * linearDamped
        return min(10.0, max(1.0, reverted))
    }

    /// 计算 FSRS-5 同日短期复习稳定度更新 `S'_short(S, G) = S * exp(w17 * (G - 3 + w18))`。
    ///
    /// 【业务意图】：解决 24 小时内重复刷卡（`elapsedDays < 1`）时传统模型过度虚增间隔的问题。
    /// 【边界条件】：当评分为 `.again` 时严格强制收缩稳定度（`<= 0.85 * S`），总体钳位在 `[0.05, 3650.0]`。
    /// 【副作用说明】：纯数学公式，无副作用。
    public func shortTermStability(currentStability s: Double, rating: ReviewRating) -> Double {
        let w = configuration.parameters
        let g = Double(rating.rawValue)
        let exponent = w.w17ShortTermScale * (g - 3.0 + w.w18ShortTermOffset)
        var next = s * exp(exponent)
        if rating == .again {
            next = min(s * 0.85, next)
        }
        return max(0.05, min(3650.0, next))
    }

    /// 计算 FSRS-5 回忆成功稳定度跃迁 `S'_r(D, S, R, G)`。
    ///
    /// 【业务意图】：实现间隔效应（Spacing Effect）动力学——在接近遗忘边缘（较低 `R`）仍回忆成功时赋予更大稳定度跃迁。
    /// 【边界条件】：`Hard` 与 `Easy` 分别乘以 `w15`/`w16` 调权；稳定度至少不低于原稳定度并封顶 `3650.0` 天。
    /// 【副作用说明】：纯数学公式，无副作用。
    public func nextRecallStability(
        difficulty d: Double,
        stability s: Double,
        retrievability r: Double,
        rating: ReviewRating
    ) -> Double {
        let w = configuration.parameters
        let hardPenalty = (rating == .hard) ? w.w15HardFactor : 1.0
        let easyBonus = (rating == .easy) ? w.w16EasyFactor : 1.0

        let growth = exp(w.w8RecallGrowthBase)
            * (11.0 - d)
            * pow(max(0.05, s), -w.w9StabilitySaturationExponent)
            * (exp(w.w10RetentionGainSensitivity * (1.0 - r)) - 1.0)
            * hardPenalty
            * easyBonus

        let next = s * (1.0 + max(0.0, growth))
        return max(s, min(3650.0, next))
    }

    /// 计算 FSRS-5 遗忘后重学稳定度 `S'_f(D, S, R)`（严格不超过遗忘前稳定度）。
    ///
    /// 【业务意图】：刻画遗忘后的“再学习节省效应（Savings）”，保留部分既有记忆痕迹而非完全清零。
    /// 【边界条件】：重学后稳定度严格不高于遗忘前 `s`，且至少保持 `0.05` 天下限。
    /// 【副作用说明】：纯数学公式，无副作用。
    public func nextForgetStability(
        difficulty d: Double,
        stability s: Double,
        retrievability r: Double
    ) -> Double {
        let w = configuration.parameters
        let raw = w.w11ForgetBaseStability
            * pow(max(1.0, d), -w.w12ForgetDifficultyExponent)
            * (pow(max(0.05, s) + 1.0, w.w13ForgetStabilityExponent) - 1.0)
            * exp(w.w14ForgetRetentionSensitivity * (1.0 - r))
        return max(0.05, min(s, raw))
    }

    /// 根据稳定度 `S` 与目标保持率 `R_t` 精确反求最优复习间隔天数 `I(S, R_t)`。
    ///
    /// 【业务意图】：将抽象记忆稳定度转化为用户可执行的日程天数。
    /// 【边界条件】：目标保持率钳位在 `[0.50, 0.99]`，稳定度非负。
    /// 【副作用说明】：纯函数无副作用。
    public func optimalIntervalDays(stability: Double, targetRetention: Double) -> Double {
        let safeS = max(0.05, stability)
        let clampedR = min(0.99, max(0.50, targetRetention))
        // 由于 DECAY = -0.5，1 / DECAY = -2.0
        let invPower = 1.0 / FSRSParameterVector.decayExponent
        let interval = (safeS / FSRSParameterVector.retentionScaleFactor) * (pow(clampedR, invPower) - 1.0)
        return max(0.0, interval)
    }

    // MARK: - 费曼调制、模糊分散与日语格式化辅助

    private func practiceModeConsolidationMultiplier(
        mode: ReviewPracticeMode,
        rating: ReviewRating
    ) -> Double {
        guard rating != .again else { return 1.0 }
        switch mode {
        case .blankSheetRecall:
            // 白纸零还原口述挑战认知提取深度高，赋予适度巩固加成
            return rating == .easy ? 1.08 : 1.04
        case .brokenGraphFill:
            return 1.00
        case .boundaryCounterChallenge:
            // 境界与反例测试最考验高阶迁移理解，通过后额外稳固间隔
            return rating.rawValue >= ReviewRating.good.rawValue ? 1.10 : 1.03
        }
    }

    private func applyDeterministicFuzz(
        interval: Int,
        cardId: UUID,
        reps: Int,
        rating: ReviewRating
    ) -> Int {
        // 围绕卡片 UUID 与复盘次数做确定性哈希，保证同输入输出可复现
        var hash: UInt64 = 14695981039346656037
        for byte in cardId.uuidString.utf8 {
            hash ^= UInt64(byte)
            hash &*= 1099511628211
        }
        hash ^= UInt64(reps &* 131 + rating.rawValue)
        hash &*= 0x9E3779B97F4A7C15
        let unit = Double(hash % 10000) / 10000.0 * 2.0 - 1.0 // [-1.0, +1.0)

        let fuzzRadius: Double
        if interval < 15 {
            fuzzRadius = max(1.0, Double(interval) * 0.08)
        } else if interval < 30 {
            fuzzRadius = Double(interval) * 0.06
        } else {
            fuzzRadius = min(8.0, Double(interval) * 0.05)
        }
        let delta = Int((unit * fuzzRadius).rounded())
        return max(2, min(configuration.maximumIntervalDays, interval + delta))
    }

    private func stepSimulatedCard(
        stability: Double,
        difficulty: Double,
        reps: Int,
        stateRaw: Int,
        elapsedDays: Double,
        rating: ReviewRating,
        mastery: MasteryLevel
    ) -> (stability: Double, difficulty: Double, stateRaw: Int, intervalDays: Int) {
        let isNew = reps == 0 || stateRaw == FSRSCardState.new.rawValue
        let nextD = isNew ? initialDifficulty(for: rating) : nextDifficulty(currentDifficulty: difficulty, rating: rating)
        let rawS: Double
        if isNew {
            rawS = configuration.parameters.initialStability(for: rating)
        } else if elapsedDays < 1.0 {
            rawS = shortTermStability(currentStability: stability, rating: rating)
        } else if rating == .again {
            let r = retrievability(stability: stability, elapsedDays: elapsedDays)
            rawS = nextForgetStability(difficulty: difficulty, stability: stability, retrievability: r)
        } else {
            let r = retrievability(stability: stability, elapsedDays: elapsedDays)
            rawS = nextRecallStability(difficulty: difficulty, stability: stability, retrievability: r, rating: rating)
        }
        let blendedFeynman = 1.0 + (mastery.fsrsStabilityMultiplier - 1.0) * configuration.feynmanModulationStrength
        let mult = rating == .again ? min(1.0, blendedFeynman) : min(1.45, max(0.55, blendedFeynman))
        let modS = max(0.05, min(3650.0, rawS * mult))
        let optInterval = optimalIntervalDays(stability: modS, targetRetention: configuration.requestedRetention)
        let interval = rating == .again ? 1 : max(1, min(configuration.maximumIntervalDays, Int(optInterval.rounded())))
        let nextState = rating == .again ? FSRSCardState.relearning.rawValue : FSRSCardState.review.rawValue
        return (modS, nextD, nextState, interval)
    }

    /// 将间隔天数转换为简洁自然的日语标签。
    public func formatJapaneseInterval(days: Int) -> String {
        if days <= 0 { return "今日（15分後）" }
        if days == 1 { return "明日" }
        if days < 14 { return "\(days)日後" }
        if days < 30 {
            let weeks = Int((Double(days) / 7.0).rounded())
            return "約\(weeks)週間後"
        }
        if days < 365 {
            let months = Double(days) / 30.0
            if abs(months - months.rounded()) < 0.25 {
                return "約\(Int(months.rounded()))ヶ月後"
            }
            return "約\(String(format: "%.1f", months))ヶ月後"
        }
        let years = Double(days) / 365.0
        return "約\(String(format: "%.1f", years))年後"
    }

    private func synthesizeJapaneseScheduleNote(
        rating: ReviewRating,
        mastery: MasteryLevel,
        feynmanMult: Double,
        scheduledDays: Int,
        isSameDay: Bool
    ) -> String {
        let intervalText = formatJapaneseInterval(days: scheduledDays)
        if rating == .again {
            return "記憶の連鎖が途切れたため再定着モードへ移行しました（次回：\(intervalText)）。"
        }
        if isSameDay {
            return "同日反復として短期記憶パラメータで調整しました（次回：\(intervalText)）。"
        }
        if mastery <= .l1JargonEcho {
            return "\(mastery.japaneseTitle)段階のため間隔を安全側（×\(String(format: "%.2f", feynmanMult))）に圧縮し、\(intervalText)に再確認します。"
        }
        if mastery == .l3TransferMastery {
            return "L3熟達ボーナス（×\(String(format: "%.2f", feynmanMult))）により記憶安定度が伸び、次回は\(intervalText)です。"
        }
        return "因果閉環（L2）定着に基づき、最適な忘却手前となる\(intervalText)へスケジュールしました。"
    }

    // MARK: - 每日预算感知最优复盘规划器 & 历史回放回测器

    /// 根据学习者的每日目标分钟预算（如 `25分`），从到期队列中挑选收益密度最高的卡片清单。
    ///
    /// 【业务意图】：防止积压 50 张卡片时学习者产生压迫感放弃复习，而是聚焦“单位分钟挽救记忆量最大”的精选今日包。
    /// 【边界条件】：若预算极其紧凑（如 3 分钟）且队列非空，至少保证纳入 1 张最紧迫卡片。
    /// 【副作用说明】：纯函数无副作用。
    public func planDailyReviewSession(
        cards: [ReviewCard],
        masteryByConceptId: [UUID: MasteryLevel],
        budgetMinutes: Int,
        at date: Date = Date()
    ) -> DailyReviewSessionPlan {
        let prioritized = prioritizeDueQueue(cards: cards, masteryByConceptId: masteryByConceptId, at: date)
        guard !prioritized.isEmpty else {
            return DailyReviewSessionPlan(
                budgetMinutes: max(1, budgetMinutes),
                selectedItems: [],
                deferredItems: [],
                estimatedTotalMinutes: 0.0,
                japaneseSessionAdvice: "本日の期限到来カードはすべて完了しています。新しい概念の解体へ進めます。"
            )
        }

        let safeBudget = Double(max(1, budgetMinutes))
        // 计算每张卡的“单位时间挽救收益”（urgency / estimatedMinutes）并结合绝对紧迫度加权
        let ranked = prioritized.sorted { lhs, rhs in
            let minL = configuration.estimatedMinutes(for: lhs.card.preferredMode, mastery: lhs.masteryLevel)
            let minR = configuration.estimatedMinutes(for: rhs.card.preferredMode, mastery: rhs.masteryLevel)
            let densityL = lhs.urgencyScore * 0.65 + (lhs.urgencyScore / max(0.5, minL)) * 0.35
            let densityR = rhs.urgencyScore * 0.65 + (rhs.urgencyScore / max(0.5, minR)) * 0.35
            return densityL > densityR
        }

        var selected: [ReviewQueuePriorityItem] = []
        var deferred: [ReviewQueuePriorityItem] = []
        var spentMinutes = 0.0

        for item in ranked {
            let cost = configuration.estimatedMinutes(for: item.card.preferredMode, mastery: item.masteryLevel)
            if selected.isEmpty || (spentMinutes + cost <= safeBudget + 0.35) {
                selected.append(item)
                spentMinutes += cost
            } else {
                deferred.append(item)
            }
        }

        let roundedMinutes = max(1, Int(spentMinutes.rounded()))
        let advice: String
        if deferred.isEmpty {
            advice = "本日の復習\(selected.count)枚は目標時間内（約\(roundedMinutes)分）で無理なくすべて消化できます。"
        } else {
            advice = "本日の時間枠（\(budgetMinutes)分）に合わせて忘却リスクの高い\(selected.count)枚（約\(roundedMinutes)分）を厳選しました。残り\(deferred.count)枚は翌日へ繰り越し可能です。"
        }

        return DailyReviewSessionPlan(
            budgetMinutes: max(1, budgetMinutes),
            selectedItems: selected,
            deferredItems: deferred,
            estimatedTotalMinutes: spentMinutes,
            japaneseSessionAdvice: advice
        )
    }

    /// 依据历史复习日志从零回放重构任意卡片的 FSRS-5 记忆演化轨迹。
    ///
    /// 【业务意图】：当用户更换备考预设或重新校准参数后，可离线重新回放其历史以精确重构最新稳定度与预测对比。
    /// 【边界条件】：日志自动按时间升序排序；空日志返回原始卡状态。
    /// 【副作用说明】：纯函数无副作用。
    public func replayReviewHistory(
        conceptId: UUID,
        logs: [ReviewLog],
        initialMode: ReviewPracticeMode = .blankSheetRecall
    ) -> FSRSReplayReport {
        let sortedLogs = logs.filter { $0.conceptId == conceptId }.sorted { $0.reviewedAt < $1.reviewedAt }
        var card = ReviewCard(conceptId: conceptId, preferredMode: initialMode)
        var steps: [FSRSReplayStep] = []
        steps.reserveCapacity(sortedLogs.count)

        for log in sortedLogs {
            let breakdown = scheduleWithBreakdown(
                card: card,
                rating: log.rating,
                mastery: log.masteryAtReview,
                practiceMode: log.mode,
                at: log.reviewedAt
            )
            steps.append(
                FSRSReplayStep(
                    logId: log.id,
                    reviewedAt: log.reviewedAt,
                    rating: log.rating,
                    masteryAtReview: log.masteryAtReview,
                    predictedRetrievabilityBeforeReview: breakdown.priorRetrievability,
                    stabilityAfter: breakdown.modulatedStability,
                    difficultyAfter: breakdown.updatedDifficulty,
                    scheduledDaysAfter: breakdown.scheduledIntervalDays
                )
            )
            card = breakdown.updatedCard
        }

        return FSRSReplayReport(finalCard: card, steps: steps)
    }
}

/// 【职责说明】：根据学习者时间预算编排的今日高性价比复盘队列清单。
/// 【设计模式】：调度规划输出值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct DailyReviewSessionPlan: Hashable, Sendable {
    public let budgetMinutes: Int
    public let selectedItems: [ReviewQueuePriorityItem]
    public let deferredItems: [ReviewQueuePriorityItem]
    public let estimatedTotalMinutes: Double
    public let japaneseSessionAdvice: String
}

/// 【职责说明】：历史日志回放重构中的单步轨迹快照。
/// 【设计模式】：审计轨迹条目值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FSRSReplayStep: Identifiable, Hashable, Sendable {
    public var id: UUID { logId }
    public let logId: UUID
    public let reviewedAt: Date
    public let rating: ReviewRating
    public let masteryAtReview: MasteryLevel
    public let predictedRetrievabilityBeforeReview: Double
    public let stabilityAfter: Double
    public let difficultyAfter: Double
    public let scheduledDaysAfter: Int
}

/// 【职责说明】：卡片历史轨迹完整重放输出。
/// 【设计模式】：聚合报告对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FSRSReplayReport: Hashable, Sendable {
    public let finalCard: ReviewCard
    public let steps: [FSRSReplayStep]
}
