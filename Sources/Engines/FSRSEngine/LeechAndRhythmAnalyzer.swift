import Foundation

/// 【职责说明】：“沼ハマり”（反复遗忘滞留 L1）卡点概念的根因分类枚举。
/// 【设计模式】：枚举诊断分类策略。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum LeechCauseCategory: String, Codable, CaseIterable, Hashable, Sendable {
    /// 用語暗記ループ（以 L1 死记术语硬背，缺少平易日语机理转化）。
    case jargonLoop
    /// 前提基盤の欠落（缺少前置因果节点支撑，反复在半途卡壳）。
    case missingPrerequisite
    /// 類似概念の混同（与对照概念在例外边界处发生混淆，时好时坏）。
    case boundaryConfusion
    /// 粒度の肥大化（单张卡片塞入过多论点，每次口述耗时过长且记不全）。
    case overloadedGranularity

    public var japaneseTitle: String {
        switch self {
        case .jargonLoop: return "用語丸暗記の沼"
        case .missingPrerequisite: return "前提基盤の欠落"
        case .boundaryConfusion: return "境界・類似混同"
        case .overloadedGranularity: return "論点の詰め込み過ぎ"
        }
    }

    /// 针对该卡点类别的日语救济处方。
    public var rescueActionSuggestion: String {
        switch self {
        case .jargonLoop:
            return "専門用語をいったん封じ、小学生に伝わる日常の例え話を1つ書き直しましょう。"
        case .missingPrerequisite:
            return "図解盤でこのカードの上流に「前提ノード」を1枚補い、因果の足場を作りましょう。"
        case .boundaryConfusion:
            return "「境界・反例テスト」に切り替え、成り立たない極端条件を1行だけ明文化しましょう。"
        case .overloadedGranularity:
            return "1枚のカードに複数の仕組みが混在しています。2枚の小さな因果カードへ分割しましょう。"
        }
    }
}

/// 【职责说明】：卡点（Leech）检测阈值配置参数。
/// 【设计模式】：参数对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct LeechDetectionConfig: Codable, Hashable, Sendable {
    /// 触发“沼ハマり”审查的最低遗忘次数阈值。
    public var minLapseThreshold: Int
    /// L0/L1 长期滞留告警的最低复习总次数。
    public var stagnationMinReps: Int
    /// 高耗时卡壳判定阈值（单次复盘秒数）。
    public var heavyDurationThresholdSeconds: Double
    /// 判定为高危卡点的综合严重指数门槛（`0 ~ 100`）。
    public var severityAlertThreshold: Double

    public static let standard = LeechDetectionConfig()

    public init(
        minLapseThreshold: Int = 3,
        stagnationMinReps: Int = 4,
        heavyDurationThresholdSeconds: Double = 140.0,
        severityAlertThreshold: Double = 42.0
    ) {
        self.minLapseThreshold = max(1, minLapseThreshold)
        self.stagnationMinReps = max(2, stagnationMinReps)
        self.heavyDurationThresholdSeconds = max(30.0, heavyDurationThresholdSeconds)
        self.severityAlertThreshold = min(95.0, max(10.0, severityAlertThreshold))
    }
}

/// 【职责说明】：检出的单个“沼ハマり（卡点）”概念详情与救济方案。
/// 【设计模式】：诊断结果实体。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct LeechDiagnosticItem: Identifiable, Hashable, Sendable {
    public var id: UUID { cardId }
    public let cardId: UUID
    public let conceptId: UUID
    public let conceptTitle: String
    public let currentMastery: MasteryLevel
    public let totalReps: Int
    public let totalLapses: Int
    public let recentFailureStreak: Int
    public let averageDurationSeconds: Double
    /// 沼陷严重指数（`0.0 ~ 100.0`）。
    public let swampSeverityScore: Double
    public let causeCategory: LeechCauseCategory
    public let recommendedPracticeMode: ReviewPracticeMode
    public let japaneseDiagnosis: String
    public let japaneseRescuePrescription: String
}

/// 【职责说明】：24 小时制中单个小时段的认知巅峰表现统计（采用贝叶斯收缩平滑防止小样本噪声）。
/// 【设计模式】：时序统计值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct HourlyCognitiveStats: Identifiable, Hashable, Sendable {
    public var id: Int { hour }
    public let hour: Int
    public let reviewCount: Int
    public let rawRecallSuccessRate: Double
    /// 经由全局先验贝叶斯收缩平滑后的稳健回忆成功率（`0.0 ~ 1.0`）。
    public let smoothedSuccessRate: Double
    public let averageDurationSeconds: Double
    /// 综合认知效率指数（融合回忆成功率、响应敏捷度与 L2/L3 突破贡献）。
    public let cognitiveEfficiencyScore: Double
    public let formattedHourRange: String
}

/// 【职责说明】：一周七天（日语曜日）维度的学习专注与记忆稳定性统计。
/// 【设计模式】：周期统计值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct WeekdayCognitiveStats: Identifiable, Hashable, Sendable {
    /// `1 = 日曜 ... 7 = 土曜`（遵照 Foundation `Calendar` 标准），或展示排序为月〜日。
    public var id: Int { weekdayNumber }
    public let weekdayNumber: Int
    public let japaneseShortLabel: String
    public let reviewCount: Int
    public let totalMinutes: Int
    public let smoothedSuccessRate: Double
}

/// 【职责说明】：学习者认知节律画像分类（朝型 / 昼型 / 夜深思索型 / 早晚双峰型）。
/// 【设计模式】：用户画像枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum CognitiveChronotype: String, Codable, CaseIterable, Hashable, Sendable {
    case morningFocus
    case afternoonSteady
    case nightThinker
    case bimodalPeak
    case insufficientHistory

    public var japaneseTitle: String {
        switch self {
        case .morningFocus: return "朝型集中タイプ"
        case .afternoonSteady: return "日中安定タイプ"
        case .nightThinker: return "夜更け思索タイプ"
        case .bimodalPeak: return "朝夜二峰性タイプ"
        case .insufficientHistory: return "リズム計測中"
        }
    }

    public var japaneseAdvice: String {
        switch self {
        case .morningFocus:
            return "午前中の想起精度と反応速度が突出しています。難解な「白紙ゼロ再現」や新規概念の解体は朝に回しましょう。"
        case .afternoonSteady:
            return "昼から夕方にかけて記憶が最も安定しています。すき間時間の「欠損図解の補完」と相性が抜群です。"
        case .nightThinker:
            return "夜間の深い集中帯に因果構造の整理力が高まります。夜は執筆と図解接続を行い、翌朝に短時間復習すると盤石です。"
        case .bimodalPeak:
            return "朝と夜にそれぞれ鋭いピークがあります。朝に口述想起、夜に三眼診断と比喩の推敲を行う二段構えが最適です。"
        case .insufficientHistory:
            return "各時間帯での復習ログが10件以上蓄積されると、あなたの記憶ピーク時間帯を自動で特定します。"
        }
    }
}

/// 【职责说明】：学习者昼夜认知节律完整分析报告。
/// 【设计模式】：只读分析报告。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct CognitiveRhythmReport: Hashable, Sendable {
    public let totalReviewedLogs: Int
    public let globalSuccessRate: Double
    public let hourlyStats: [HourlyCognitiveStats]
    public let weekdayStats: [WeekdayCognitiveStats]
    public let peakStartHour: Int
    public let peakEndHour: Int
    public let peakWindowLabel: String
    public let slumpStartHour: Int?
    public let chronotype: CognitiveChronotype
    public let japaneseSummary: String
}

/// 【职责说明】：12 周日语学习热力图矩阵中的单日方格单元格数据。
/// 【设计模式】：网格单元值对象 (Heatmap Cell)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct HeatmapCell: Identifiable, Hashable, Sendable {
    public var id: String { isoDayKey }
    public let isoDayKey: String
    public let date: Date
    public let weekColumnIndex: Int
    public let weekdayRowIndex: Int
    public let reviewCount: Int
    public let oralSessionCount: Int
    public let studyMinutes: Int
    public let l2OrHigherAchievements: Int
    /// 热力着墨强度等级（`0 = 未学习`, `1 = 浅墨`, `2 = 蓝染`, `3 = 常磐/朱印`, `4 = 浓朱印突破`）。
    public let intensityLevel: Int
    public let isFuturePadding: Bool
    public let japaneseDateLabel: String
    public let japaneseTooltip: String
}

/// 【职责说明】：热力图顶部月份跨列标签锚点（例：`10月`, `11月`, `12月`）。
/// 【设计模式】：布局辅助标签值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct HeatmapMonthMarker: Identifiable, Hashable, Sendable {
    public var id: String { "\(weekColumnIndex)-\(japaneseMonthLabel)" }
    public let weekColumnIndex: Int
    public let japaneseMonthLabel: String
}

/// 【职责说明】：12 周（84 天）完整日语学习热力图矩阵与连击动能统计。
/// 【设计模式】：矩阵聚合视图模型。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct StudyHeatmapMatrix: Hashable, Sendable {
    /// 固定 12 周列数。
    public let weekColumnsCount: Int
    /// 从周一到周日的本地化短标签 `["月", "火", "水", "木", "金", "土", "日"]`。
    public let weekdayRowLabels: [String]
    public let monthMarkers: [HeatmapMonthMarker]
    /// 矩阵二维数组：`columns[weekCol][weekdayRow]`（固定 `12 x 7`）。
    public let columns: [[HeatmapCell]]
    public let totalActiveDays: Int
    public let totalReviewsInPeriod: Int
    public let totalStudyMinutesInPeriod: Int
    public let currentStreakDays: Int
    public let longestStreakDays: Int
    public let recentWeekMomentumPercent: Int
    public let japaneseMomentumSummary: String
}

/// 【职责说明】：“沼ハマり”卡点侦测器、昼夜认知巅峰节律分析与 12 周日语学习热力图矩阵构建引擎。
/// 【设计模式】：复合统计诊断引擎 (Analytics Engine)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 并发安全契约。
public struct LeechAndRhythmAnalyzer: Sendable {
    private let leechConfig: LeechDetectionConfig

    public init(leechConfig: LeechDetectionConfig = .standard) {
        self.leechConfig = leechConfig
    }

    // MARK: - 1. “沼ハマり（反复遗忘且滞留 L1）”卡点检测引擎

    /// 检测陷入反复遗忘或长期滞留 L0/L1 的“沼ハマり”概念，诊断成因并匹配救济练习模式。
    ///
    /// 【业务意图】：防止学习者在无效死记硬背循环中耗尽耐心，及时提示退回图解拆解或比喻重写。
    /// 【边界条件】：
    /// 1. 仅复习次数 `< 2` 且遗忘数不足的新卡不会被误判为沼卡。
    /// 2. 自动兼容日志缺失场景（仅凭 `ReviewCard.lapses` / `reps` 与 `masteryLevel` 仍能准确评估）。
    /// 【副作用说明】：纯函数无副作用。
    public func detectLeeches(
        cards: [ReviewCard],
        logs: [ReviewLog],
        concepts: [ConceptUnit]
    ) -> [LeechDiagnosticItem] {
        guard !cards.isEmpty else { return [] }

        let conceptById = Dictionary(uniqueKeysWithValues: concepts.map { ($0.id, $0) })
        let logsByCardId = Dictionary(grouping: logs, by: \.cardId)
        var leeches: [LeechDiagnosticItem] = []

        for card in cards {
            let concept = conceptById[card.conceptId]
            let mastery = concept?.masteryLevel ?? .l1JargonEcho
            let cardLogs = (logsByCardId[card.id] ?? []).sorted { $0.reviewedAt < $1.reviewedAt }

            let effectiveReps = max(card.reps, cardLogs.count)
            let logAgainCount = cardLogs.filter { $0.rating == .again }.count
            let effectiveLapses = max(card.lapses, logAgainCount)

            // 必须满足最基本观测基数才做卡点评估
            guard effectiveLapses >= leechConfig.minLapseThreshold ||
                    (effectiveReps >= leechConfig.stagnationMinReps && mastery <= .l1JargonEcho) else {
                continue
            }

            // 计算近期连续失败次数与振荡模式
            var recentFailStreak = 0
            for log in cardLogs.reversed() {
                if log.rating == .again || log.rating == .hard {
                    recentFailStreak += 1
                } else {
                    break
                }
            }

            let avgDuration: Double
            if !cardLogs.isEmpty {
                avgDuration = Double(cardLogs.reduce(0) { $0 + $1.durationSeconds }) / Double(cardLogs.count)
            } else {
                avgDuration = 65.0
            }

            let recentWindow = Array(cardLogs.suffix(6))
            let recentFailureRatio: Double
            if !recentWindow.isEmpty {
                let fails = recentWindow.filter { $0.rating == .again }.count
                let hards = recentWindow.filter { $0.rating == .hard }.count
                recentFailureRatio = (Double(fails) + Double(hards) * 0.45) / Double(recentWindow.count)
            } else {
                recentFailureRatio = effectiveReps > 0 ? Double(effectiveLapses) / Double(effectiveReps) : 0.0
            }

            // 计算综合沼陷严重指数 (0 ~ 100)
            let lapseComponent = min(42.0, Double(effectiveLapses) * 9.5)
            let stagnationComponent: Double
            switch mastery {
            case .l0Unstarted:
                stagnationComponent = effectiveReps >= 2 ? 26.0 : 10.0
            case .l1JargonEcho:
                stagnationComponent = min(28.0, Double(effectiveReps) * 4.5)
            case .l2CausalClosure:
                stagnationComponent = 6.0
            case .l3TransferMastery:
                stagnationComponent = 0.0
            }
            let recentMomentumComponent = min(22.0, recentFailureRatio * 24.0 + Double(recentFailStreak) * 3.5)
            let durationStrain = avgDuration > leechConfig.heavyDurationThresholdSeconds ? 10.0 : 0.0

            let severity = min(100.0, lapseComponent + stagnationComponent + recentMomentumComponent + durationStrain)
            guard severity >= leechConfig.severityAlertThreshold else { continue }

            let cause = classifyLeechCause(
                mastery: mastery,
                concept: concept,
                cardLogs: cardLogs,
                avgDuration: avgDuration,
                lapses: effectiveLapses
            )
            let rescueMode = recommendedRescueMode(for: cause)
            let title = concept?.title ?? "未分類概念"

            let diagnosis = buildLeechJapaneseDiagnosis(
                title: title,
                mastery: mastery,
                lapses: effectiveLapses,
                reps: effectiveReps,
                cause: cause
            )

            leeches.append(
                LeechDiagnosticItem(
                    cardId: card.id,
                    conceptId: card.conceptId,
                    conceptTitle: title,
                    currentMastery: mastery,
                    totalReps: effectiveReps,
                    totalLapses: effectiveLapses,
                    recentFailureStreak: recentFailStreak,
                    averageDurationSeconds: avgDuration,
                    swampSeverityScore: severity,
                    causeCategory: cause,
                    recommendedPracticeMode: rescueMode,
                    japaneseDiagnosis: diagnosis,
                    japaneseRescuePrescription: cause.rescueActionSuggestion
                )
            )
        }

        return leeches.sorted { lhs, rhs in
            if abs(lhs.swampSeverityScore - rhs.swampSeverityScore) > 1e-4 {
                return lhs.swampSeverityScore > rhs.swampSeverityScore
            }
            return lhs.totalLapses > rhs.totalLapses
        }
    }

    private func classifyLeechCause(
        mastery: MasteryLevel,
        concept: ConceptUnit?,
        cardLogs: [ReviewLog],
        avgDuration: Double,
        lapses: Int
    ) -> LeechCauseCategory {
        // 检查是否存在好坏交替振荡（往往说明和类似概念发生边界混淆）
        let ratings = cardLogs.suffix(6).map(\.rating)
        var alternations = 0
        if ratings.count >= 2 {
            for i in 1..<ratings.count {
                let prevPass = ratings[i - 1].rawValue >= ReviewRating.good.rawValue
                let currPass = ratings[i].rawValue >= ReviewRating.good.rawValue
                if prevPass != currPass { alternations += 1 }
            }
        }

        if avgDuration >= leechConfig.heavyDurationThresholdSeconds || (concept?.checkpoints.count ?? 0) >= 5 {
            return .overloadedGranularity
        }
        if mastery <= .l1JargonEcho && (concept?.lastReport?.gaps.contains(where: { $0.category == .jargonCopOut }) == true || lapses >= 3) {
            return .jargonLoop
        }
        if alternations >= 2 || mastery >= .l2CausalClosure {
            return .boundaryConfusion
        }
        return .missingPrerequisite
    }

    private func recommendedRescueMode(for cause: LeechCauseCategory) -> ReviewPracticeMode {
        switch cause {
        case .jargonLoop: return .blankSheetRecall
        case .missingPrerequisite: return .brokenGraphFill
        case .boundaryConfusion: return .boundaryCounterChallenge
        case .overloadedGranularity: return .brokenGraphFill
        }
    }

    private func buildLeechJapaneseDiagnosis(
        title: String,
        mastery: MasteryLevel,
        lapses: Int,
        reps: Int,
        cause: LeechCauseCategory
    ) -> String {
        "「\(title)」は復習\(reps)回中\(lapses)回つまずき、\(mastery.japaneseTitle)で足踏みしています（主因：\(cause.japaneseTitle)）。"
    }

    // MARK: - 2. 昼夜认知巅峰时段与星期节律分析

    /// 统计每日 24 小时及一周七曜的回忆成功曲线，识别个人认知黄金 2 小时巅峰窗口与节律类型。
    ///
    /// 【业务意图】：帮助考证人士把最艰难的「白紙ゼロ再現」排到自身大脑清醒峰段。
    /// 【边界条件】：
    /// 1. 使用经验贝叶斯平滑（先验伪计数 `priorWeight = 5.0`），彻底杜绝凌晨 1 条 100% 日志误判为“全天最强时段”。
    /// 2. 日志少于 8 条时仍返回结构完整的统计表，但将 `chronotype` 标为 `.insufficientHistory`。
    /// 【副作用说明】：纯计算无副作用。
    public func analyzeCognitiveRhythm(
        logs: [ReviewLog],
        timeZone: TimeZone = .current
    ) -> CognitiveRhythmReport {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        let totalLogs = logs.count
        let globalSuccessCount = logs.filter { $0.rating != .again }.count
        let globalSuccessRate = totalLogs > 0 ? Double(globalSuccessCount) / Double(totalLogs) : 0.80
        let priorWeight = 5.0

        var logsByHour = Array(repeating: [ReviewLog](), count: 24)
        var logsByWeekday = Array(repeating: [ReviewLog](), count: 8) // 1..7

        for log in logs {
            let comps = calendar.dateComponents([.hour, .weekday], from: log.reviewedAt)
            if let hour = comps.hour, hour >= 0 && hour < 24 {
                logsByHour[hour].append(log)
            }
            if let wd = comps.weekday, wd >= 1 && wd <= 7 {
                logsByWeekday[wd].append(log)
            }
        }

        // 计算 24 小时指标
        var hourlyStats: [HourlyCognitiveStats] = []
        hourlyStats.reserveCapacity(24)

        for hour in 0..<24 {
            let bucket = logsByHour[hour]
            let count = bucket.count
            let passCount = bucket.filter { $0.rating != .again }.count
            let rawRate = count > 0 ? Double(passCount) / Double(count) : 0.0
            let smoothedRate = (Double(passCount) + priorWeight * globalSuccessRate) / (Double(count) + priorWeight)

            let avgSec = count > 0
                ? Double(bucket.reduce(0) { $0 + $1.durationSeconds }) / Double(count)
                : 60.0

            // 认知效率综合分 = 平滑正确率权重 72% + 敏捷度(越快越好但设下限防秒刷) 18% + 样本信心加权 10%
            let agilityScore = min(1.0, 55.0 / max(22.0, avgSec))
            let confidenceFactor = min(1.0, Double(count) / 12.0)
            let efficiency = smoothedRate * 72.0 + agilityScore * 18.0 + confidenceFactor * 10.0

            let rangeStr = String(format: "%02d:00〜%02d:00", hour, (hour + 1) % 24)
            hourlyStats.append(
                HourlyCognitiveStats(
                    hour: hour,
                    reviewCount: count,
                    rawRecallSuccessRate: rawRate,
                    smoothedSuccessRate: smoothedRate,
                    averageDurationSeconds: avgSec,
                    cognitiveEfficiencyScore: efficiency,
                    formattedHourRange: rangeStr
                )
            )
        }

        // 用环形 2 小时滑动窗口查找最强的连续黄金认知窗口
        var bestPeakStart = 8
        var bestWindowScore = -1.0
        var worstSlumpHour: Int?
        var worstEfficiency = Double.greatestFiniteMagnitude

        for h in 0..<24 {
            let nextH = (h + 1) % 24
            let combinedCount = hourlyStats[h].reviewCount + hourlyStats[nextH].reviewCount
            guard combinedCount > 0 else { continue }
            let winScore = (hourlyStats[h].cognitiveEfficiencyScore + hourlyStats[nextH].cognitiveEfficiencyScore) * 0.5
            if winScore > bestWindowScore {
                bestWindowScore = winScore
                bestPeakStart = h
            }
            if hourlyStats[h].reviewCount >= 3 && hourlyStats[h].cognitiveEfficiencyScore < worstEfficiency {
                worstEfficiency = hourlyStats[h].cognitiveEfficiencyScore
                worstSlumpHour = h
            }
        }
        let bestPeakEnd = (bestPeakStart + 2) % 24
        let peakWindowLabel = String(format: "%02d:00〜%02d:00", bestPeakStart, bestPeakEnd)

        // 周几统计（以日语周一〜周日阅读习惯顺序排列：2,3,4,5,6,7,1）
        let weekdayOrder = [
            (num: 2, label: "月"),
            (num: 3, label: "火"),
            (num: 4, label: "水"),
            (num: 5, label: "木"),
            (num: 6, label: "金"),
            (num: 7, label: "土"),
            (num: 1, label: "日")
        ]
        let weekdayStats: [WeekdayCognitiveStats] = weekdayOrder.map { entry in
            let bucket = logsByWeekday[entry.num]
            let count = bucket.count
            let passes = bucket.filter { $0.rating != .again }.count
            let totalMin = Int((Double(bucket.reduce(0) { $0 + $1.durationSeconds }) / 60.0).rounded())
            let smoothed = (Double(passes) + 3.0 * globalSuccessRate) / (Double(count) + 3.0)
            return WeekdayCognitiveStats(
                weekdayNumber: entry.num,
                japaneseShortLabel: entry.label,
                reviewCount: count,
                totalMinutes: totalMin,
                smoothedSuccessRate: smoothed
            )
        }

        // 判定昼夜节律型画像
        let chronotype = inferChronotype(totalLogs: totalLogs, hourlyStats: hourlyStats, peakStart: bestPeakStart)

        let ratePct = Int((globalSuccessRate * 100.0).rounded())
        let summary: String
        if chronotype == .insufficientHistory {
            summary = "現在の復習ログは\(totalLogs)件です。データが増えると最適な集中時間帯が可視化されます。"
        } else {
            summary = "認知タイプ「\(chronotype.japaneseTitle)」：\(peakWindowLabel)が最も定着効率が高いゴールデンタイムです（全体正答率 \(ratePct)%）。"
        }

        return CognitiveRhythmReport(
            totalReviewedLogs: totalLogs,
            globalSuccessRate: globalSuccessRate,
            hourlyStats: hourlyStats,
            weekdayStats: weekdayStats,
            peakStartHour: bestPeakStart,
            peakEndHour: bestPeakEnd,
            peakWindowLabel: peakWindowLabel,
            slumpStartHour: worstSlumpHour,
            chronotype: chronotype,
            japaneseSummary: summary
        )
    }

    private func inferChronotype(
        totalLogs: Int,
        hourlyStats: [HourlyCognitiveStats],
        peakStart: Int
    ) -> CognitiveChronotype {
        guard totalLogs >= 8 else { return .insufficientHistory }

        let morningLogs = (5...10).reduce(0) { $0 + hourlyStats[$1].reviewCount }
        let afternoonLogs = (11...17).reduce(0) { $0 + hourlyStats[$1].reviewCount }
        let nightLogs = ([18, 19, 20, 21, 22, 23, 0, 1]).reduce(0) { $0 + hourlyStats[$1].reviewCount }

        let morningPeak = (5...10).map { hourlyStats[$0].cognitiveEfficiencyScore }.max() ?? 0.0
        let nightPeak = ([19, 20, 21, 22, 23, 0]).map { hourlyStats[$0].cognitiveEfficiencyScore }.max() ?? 0.0

        if morningLogs >= 4 && nightLogs >= 4 && abs(morningPeak - nightPeak) <= 4.5 {
            return .bimodalPeak
        }
        if (5...10).contains(peakStart) {
            return .morningFocus
        }
        if (11...17).contains(peakStart) && afternoonLogs >= morningLogs {
            return .afternoonSteady
        }
        return .nightThinker
    }

    // MARK: - 3. 12 周（84 天）日语学习热力图矩阵

    /// 构建对齐日本周一至周日习俗的 12 周（`12 × 7`）学习热力图矩阵与连续坚持动能统计。
    ///
    /// 【业务意图】：在「復習分析」展示类似 Bear/GitHub 风格的和纸朱印热力矩阵，强化每天连续输出的正反馈。
    /// 【边界条件】：
    /// 1. 严格以 `endDate` 所在周的周日为第 12 周末尾（若今天尚未到周日，周内未来天数标为 `isFuturePadding = true` 并置为 0 强度）。
    /// 2. 动态分位数缩放：兼容刚入门用户（每天 2 条）和高强度备考用户（每天 40 条）都能呈现清晰的 0〜4 层次渐变。
    /// 【副作用说明】：纯计算无副作用。
    public func buildTwelveWeekHeatmap(
        logs: [ReviewLog],
        oralSessions: [OralSession] = [],
        endDate: Date = Date(),
        timeZone: TimeZone = .current
    ) -> StudyHeatmapMatrix {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        // 设定每周从星期一开始（符合日本手帐与备考习惯：月・火・水・木・金・土・日）
        calendar.firstWeekday = 2

        let todayStart = calendar.startOfDay(for: endDate)
        let weekdayComp = calendar.component(.weekday, from: todayStart)
        // 换算为周一=0 ... 周日=6 的行下标
        let todayRowIndex = (weekdayComp + 5) % 7
        // 当前周的周一日期
        let currentWeekMonday = calendar.date(byAdding: .day, value: -todayRowIndex, to: todayStart) ?? todayStart
        // 12 周共 11 周前的周一作为第 0 列第 0 行起点
        let matrixStartMonday = calendar.date(byAdding: .day, value: -(11 * 7), to: currentWeekMonday) ?? currentWeekMonday

        /// 【职责说明】：按公历日期 `yyyy-MM-dd` 聚合单日复盘次、口述次与有效突破次数的累加器。
        /// 【设计模式】：聚合累加器。
        /// 【设计原则】：遵循单一职责原则(SRP)。
        struct DayAccumulator {
            var reviewCount = 0
            var oralCount = 0
            var seconds = 0
            var highMasteryHits = 0
        }

        let keyFormatter = DateFormatter()
        keyFormatter.calendar = calendar
        keyFormatter.timeZone = timeZone
        keyFormatter.dateFormat = "yyyy-MM-dd"

        let jaDateFormatter = DateFormatter()
        jaDateFormatter.locale = Locale(identifier: "ja_JP")
        jaDateFormatter.timeZone = timeZone
        jaDateFormatter.dateFormat = "M月d日(E)"

        let jaMonthFormatter = DateFormatter()
        jaMonthFormatter.locale = Locale(identifier: "ja_JP")
        jaMonthFormatter.timeZone = timeZone
        jaMonthFormatter.dateFormat = "M月"

        var buckets: [String: DayAccumulator] = [:]

        for log in logs {
            let key = keyFormatter.string(from: log.reviewedAt)
            var acc = buckets[key, default: DayAccumulator()]
            acc.reviewCount += 1
            acc.seconds += max(15, log.durationSeconds)
            if log.masteryAtReview >= .l2CausalClosure && log.rating.rawValue >= ReviewRating.good.rawValue {
                acc.highMasteryHits += 1
            }
            buckets[key] = acc
        }

        for session in oralSessions {
            let key = keyFormatter.string(from: session.recordedAt)
            var acc = buckets[key, default: DayAccumulator()]
            acc.oralCount += 1
            acc.seconds += Int(max(10.0, session.durationSeconds).rounded())
            if session.fluencyScore >= 75.0 {
                acc.highMasteryHits += 1
            }
            buckets[key] = acc
        }

        // 先收集有效活跃日综合工作量得分用于动态分位数刻度
        var rawScoresGrid = Array(repeating: Array(repeating: 0.0, count: 7), count: 12)
        var nonZeroScores: [Double] = []

        for col in 0..<12 {
            for row in 0..<7 {
                let dayOffset = col * 7 + row
                guard let cellDate = calendar.date(byAdding: .day, value: dayOffset, to: matrixStartMonday) else { continue }
                let isFuture = cellDate > todayStart
                guard !isFuture else { continue }
                let key = keyFormatter.string(from: cellDate)
                if let acc = buckets[key] {
                    // 综合工作量得分 = 复习次数 + 口述加权 + 学习分钟/5
                    let score = Double(acc.reviewCount) + Double(acc.oralCount) * 1.6 + Double(acc.seconds) / 300.0
                    rawScoresGrid[col][row] = score
                    if score > 0.0 {
                        nonZeroScores.append(score)
                    }
                }
            }
        }

        nonZeroScores.sort()
        let q25 = quantile(sorted: nonZeroScores, p: 0.25, fallback: 1.5)
        let q55 = quantile(sorted: nonZeroScores, p: 0.55, fallback: 3.5)
        let q82 = quantile(sorted: nonZeroScores, p: 0.82, fallback: 6.5)

        var columns: [[HeatmapCell]] = []
        columns.reserveCapacity(12)
        var monthMarkers: [HeatmapMonthMarker] = []
        var lastMarkedMonth = ""

        var activeDays = 0
        var totalReviews = 0
        var totalSeconds = 0
        var currentWeekScore = 0
        var prevWeekScore = 0

        // 展平时间序以便计算当前连续天数与历史最长连续天数
        var dailyActiveTimeline: [Bool] = []

        for col in 0..<12 {
            var weekCells: [HeatmapCell] = []
            weekCells.reserveCapacity(7)

            if let mondayDate = calendar.date(byAdding: .day, value: col * 7, to: matrixStartMonday) {
                let monthLabel = jaMonthFormatter.string(from: mondayDate)
                if monthLabel != lastMarkedMonth {
                    monthMarkers.append(HeatmapMonthMarker(weekColumnIndex: col, japaneseMonthLabel: monthLabel))
                    lastMarkedMonth = monthLabel
                }
            }

            for row in 0..<7 {
                let dayOffset = col * 7 + row
                let cellDate = calendar.date(byAdding: .day, value: dayOffset, to: matrixStartMonday) ?? todayStart
                let isFuture = cellDate > todayStart
                let key = keyFormatter.string(from: cellDate)
                let acc = isFuture ? DayAccumulator() : (buckets[key] ?? DayAccumulator())

                let minutes = acc.seconds == 0 ? 0 : max(1, Int((Double(acc.seconds) / 60.0).rounded()))
                let score = rawScoresGrid[col][row]
                let level: Int
                if isFuture || score <= 0.0 {
                    level = 0
                } else if score < q25 {
                    level = 1
                } else if score < q55 {
                    level = 2
                } else if score < q82 {
                    level = 3
                } else {
                    level = 4
                }

                if !isFuture {
                    let isActive = (acc.reviewCount + acc.oralCount) > 0
                    dailyActiveTimeline.append(isActive)
                    if isActive { activeDays += 1 }
                    totalReviews += acc.reviewCount
                    totalSeconds += acc.seconds
                    if col == 11 { currentWeekScore += (acc.reviewCount + acc.oralCount) }
                    if col == 10 { prevWeekScore += (acc.reviewCount + acc.oralCount) }
                }

                let dateLabel = jaDateFormatter.string(from: cellDate)
                let tooltip: String
                if isFuture {
                    tooltip = "\(dateLabel)：予定日"
                } else if acc.reviewCount + acc.oralCount == 0 {
                    tooltip = "\(dateLabel)：記録なし"
                } else {
                    tooltip = "\(dateLabel)：復習\(acc.reviewCount)件・口述\(acc.oralCount)回（約\(minutes)分）"
                }

                weekCells.append(
                    HeatmapCell(
                        isoDayKey: key,
                        date: cellDate,
                        weekColumnIndex: col,
                        weekdayRowIndex: row,
                        reviewCount: acc.reviewCount,
                        oralSessionCount: acc.oralCount,
                        studyMinutes: minutes,
                        l2OrHigherAchievements: acc.highMasteryHits,
                        intensityLevel: level,
                        isFuturePadding: isFuture,
                        japaneseDateLabel: dateLabel,
                        japaneseTooltip: tooltip
                    )
                )
            }
            columns.append(weekCells)
        }

        // 计算最长连击与当前连续天数（若今日尚未开始但昨天已坚持，宽容计算到昨天为止的连续战绩或今日延续）
        var longestStreak = 0
        var running = 0
        for active in dailyActiveTimeline {
            if active {
                running += 1
                longestStreak = max(longestStreak, running)
            } else {
                running = 0
            }
        }

        var currentStreak = 0
        if let lastActive = dailyActiveTimeline.last {
            var cursor = dailyActiveTimeline.count - 1
            if !lastActive && cursor > 0 && dailyActiveTimeline[cursor - 1] {
                // 今天还没打开复习，但截至昨天连续不断
                cursor -= 1
            }
            while cursor >= 0 && dailyActiveTimeline[cursor] {
                currentStreak += 1
                cursor -= 1
            }
        }

        let totalMinutes = totalSeconds == 0 ? 0 : max(1, Int((Double(totalSeconds) / 60.0).rounded()))
        let momentumPercent: Int
        if prevWeekScore == 0 {
            momentumPercent = currentWeekScore > 0 ? 100 : 0
        } else {
            momentumPercent = Int(((Double(currentWeekScore - prevWeekScore) / Double(prevWeekScore)) * 100.0).rounded())
        }

        let momentumSummary: String
        if activeDays == 0 {
            momentumSummary = "12週間の学習記録はまだありません。まずは1枚の概念を声に出してみましょう。"
        } else if momentumPercent > 0 {
            momentumSummary = "直近12週間で\(activeDays)日稼働（連続\(currentStreak)日継続中）。今週は先週比 +\(momentumPercent)%の好調ペースです。"
        } else {
            momentumSummary = "直近12週間で計\(totalReviews)件の復習・\(totalMinutes)分の口述訓練を積み上げました（最長連続\(longestStreak)日）。"
        }

        return StudyHeatmapMatrix(
            weekColumnsCount: 12,
            weekdayRowLabels: ["月", "火", "水", "木", "金", "土", "日"],
            monthMarkers: monthMarkers,
            columns: columns,
            totalActiveDays: activeDays,
            totalReviewsInPeriod: totalReviews,
            totalStudyMinutesInPeriod: totalMinutes,
            currentStreakDays: currentStreak,
            longestStreakDays: longestStreak,
            recentWeekMomentumPercent: momentumPercent,
            japaneseMomentumSummary: momentumSummary
        )
    }

    private func quantile(sorted: [Double], p: Double, fallback: Double) -> Double {
        guard !sorted.isEmpty else { return fallback }
        let idx = min(sorted.count - 1, max(0, Int((Double(sorted.count - 1) * p).rounded())))
        return sorted[idx]
    }

    // MARK: - 4. 单次学习会话认知疲劳漂移侦测 & 练习模式效能评估

    /// 将同一连续学习会话（相邻两条日志间隔 `<= maxSessionGapMinutes`）切分序列并检测疲劳阈值（第几张后准确率下降）。
    ///
    /// 【业务意图】：用个人历史数据找出认知疲劳拐点（例：连续 16 枚后准确率骤降），智能建议休憩节奏。
    /// 【边界条件】：日志为空或少于 6 条时返回安全低样本报告；默认会话断点间隔为 15 分钟。
    /// 【副作用说明】：纯函数无副作用。
    public func analyzeSessionFatigueDrift(
        logs: [ReviewLog],
        maxSessionGapMinutes: Double = 15.0
    ) -> SessionFatigueDriftReport {
        guard !logs.isEmpty else {
            return SessionFatigueDriftReport(
                totalSessionsDetected: 0,
                averageSessionLengthCards: 0.0,
                positionBuckets: [],
                recommendedOptimalBurstCards: 12,
                fatigueDropPercent: 0.0,
                japaneseFatigueAdvice: "連続復習ログが蓄積されると、集中力が持続する最適な1セット枚数を自動提案します。"
            )
        }

        let sorted = logs.sorted { $0.reviewedAt < $1.reviewedAt }
        let gapThresholdSeconds = max(60.0, maxSessionGapMinutes * 60.0)

        var sessions: [[ReviewLog]] = []
        var currentSession: [ReviewLog] = [sorted[0]]

        for i in 1..<sorted.count {
            let delta = sorted[i].reviewedAt.timeIntervalSince(sorted[i - 1].reviewedAt)
            if delta <= gapThresholdSeconds {
                currentSession.append(sorted[i])
            } else {
                sessions.append(currentSession)
                currentSession = [sorted[i]]
            }
        }
        sessions.append(currentSession)

        // 分桶：第 1~5 张、6~12 张、13~20 张、21 张以上
        let bucketDefs: [(title: String, range: ClosedRange<Int>)] = [
            ("序盤（1〜5枚目）", 1...5),
            ("中盤（6〜12枚目）", 6...12),
            ("後半（13〜20枚目）", 13...20),
            ("長丁場（21枚目〜）", 21...Int.max)
        ]

        var bucketLogs = Array(repeating: [ReviewLog](), count: bucketDefs.count)
        for session in sessions {
            for (pos, log) in session.enumerated() {
                let rank = pos + 1
                if let bIdx = bucketDefs.firstIndex(where: { $0.range.contains(rank) }) {
                    bucketLogs[bIdx].append(log)
                }
            }
        }

        var buckets: [SessionPositionBucket] = []
        for (idx, def) in bucketDefs.enumerated() {
            let items = bucketLogs[idx]
            let count = items.count
            let passes = items.filter { $0.rating != .again }.count
            let rate = count > 0 ? Double(passes) / Double(count) : 0.0
            let avgSec = count > 0 ? Double(items.reduce(0) { $0 + $1.durationSeconds }) / Double(count) : 0.0
            buckets.append(
                SessionPositionBucket(
                    bucketLabel: def.title,
                    sampleCount: count,
                    recallSuccessRate: rate,
                    averageDurationSeconds: avgSec
                )
            )
        }

        let avgLen = Double(sorted.count) / Double(sessions.count)
        let earlyRate = buckets.first(where: { $0.sampleCount >= 3 })?.recallSuccessRate ?? 0.85
        let lateCandidates = buckets.dropFirst().filter { $0.sampleCount >= 3 }
        let lowestLateRate = lateCandidates.map(\.recallSuccessRate).min() ?? earlyRate
        let dropPercent = max(0.0, (earlyRate - lowestLateRate) * 100.0)

        let recommendedBurst: Int
        if dropPercent >= 16.0, let dropBucket = lateCandidates.first(where: { (earlyRate - $0.recallSuccessRate) * 100.0 >= 14.0 }) {
            recommendedBurst = dropBucket.bucketLabel.contains("6〜12") ? 8 : (dropBucket.bucketLabel.contains("13〜20") ? 14 : 20)
        } else {
            recommendedBurst = 18
        }

        let advice: String
        if sorted.count < 8 {
            advice = "現在\(sessions.count)セッション記録されています。あと数日続けると疲労カーブが正確に判定されます。"
        } else if dropPercent >= 14.0 {
            advice = "1セットで\(recommendedBurst)枚を超えると正答率が約\(Int(dropPercent.rounded()))%低下する傾向があります。こまめに3分休憩を挟みましょう。"
        } else {
            advice = "長時間の演習でも正答率が安定しています。現在のリズム（1セット約\(recommendedBurst)枚）が好調です。"
        }

        return SessionFatigueDriftReport(
            totalSessionsDetected: sessions.count,
            averageSessionLengthCards: avgLen,
            positionBuckets: buckets,
            recommendedOptimalBurstCards: recommendedBurst,
            fatigueDropPercent: dropPercent,
            japaneseFatigueAdvice: advice
        )
    }

    /// 按三种主动召回模式（「白紙ゼロ再現」「欠損図解の補完」「境界・反例テスト」）统计各自的巩固成功率与耗时效率。
    ///
    /// 【业务意图】：帮助学习者看清哪种主动练习模式对自己的长时记忆贡献最高。
    /// 【边界条件】：未体验过的模式保留为 0 样本条目，保证图表横轴稳定。
    /// 【副作用说明】：纯函数无副作用。
    public func analyzePracticeModeEfficacy(logs: [ReviewLog]) -> [PracticeModeEfficacyItem] {
        ReviewPracticeMode.allCases.map { mode in
            let bucket = logs.filter { $0.mode == mode }
            let count = bucket.count
            let passes = bucket.filter { $0.rating != .again }.count
            let easyOrGood = bucket.filter { $0.rating.rawValue >= ReviewRating.good.rawValue }.count
            let avgSec = count > 0 ? Double(bucket.reduce(0) { $0 + $1.durationSeconds }) / Double(count) : 0.0
            let avgInterval = count > 0 ? Double(bucket.reduce(0) { $0 + $1.scheduledDaysAfter }) / Double(count) : 0.0

            return PracticeModeEfficacyItem(
                mode: mode,
                totalAttempts: count,
                passRate: count > 0 ? Double(passes) / Double(count) : 0.0,
                strongMasteryRate: count > 0 ? Double(easyOrGood) / Double(count) : 0.0,
                averageDurationSeconds: avgSec,
                averageGrantedIntervalDays: avgInterval
            )
        }
    }
}

/// 【职责说明】：连续复习会话按张数分段的认知状态统计桶。
/// 【设计模式】：只读统计值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SessionPositionBucket: Identifiable, Hashable, Sendable {
    public var id: String { bucketLabel }
    public let bucketLabel: String
    public let sampleCount: Int
    public let recallSuccessRate: Double
    public let averageDurationSeconds: Double
}

/// 【职责说明】：单次复习会话内的认知疲劳曲线检测报告。
/// 【设计模式】：分析报告对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SessionFatigueDriftReport: Hashable, Sendable {
    public let totalSessionsDetected: Int
    public let averageSessionLengthCards: Double
    public let positionBuckets: [SessionPositionBucket]
    public let recommendedOptimalBurstCards: Int
    public let fatigueDropPercent: Double
    public let japaneseFatigueAdvice: String
}

/// 【职责说明】：按主动召回练习模式聚类的记忆巩固效能指标。
/// 【设计模式】：分析对比值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct PracticeModeEfficacyItem: Identifiable, Hashable, Sendable {
    public var id: ReviewPracticeMode { mode }
    public let mode: ReviewPracticeMode
    public let totalAttempts: Int
    public let passRate: Double
    public let strongMasteryRate: Double
    public let averageDurationSeconds: Double
    public let averageGrantedIntervalDays: Double
}
