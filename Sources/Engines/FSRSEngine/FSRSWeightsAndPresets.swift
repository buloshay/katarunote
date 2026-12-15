import Foundation

/// 【职责说明】：FSRS-5 算法标准 19 维参数向量（`w0...w18`）及各分量的安全边界、语义访问器与合法性校验器。
/// 【设计模式】：值对象 + 领域不变量守护者 (Value Object + Guard)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约。
public struct FSRSParameterVector: Codable, Hashable, Sendable {
    /// FSRS-5 幂律遗忘曲线标准衰减指数 `DECAY = -0.5`。
    public static let decayExponent: Double = -0.5
    /// FSRS-5 归一化尺度常量 `FACTOR = 19 / 81`（保证在 `t == S` 时提取概率严格为 `0.90`）。
    public static let retentionScaleFactor: Double = 19.0 / 81.0
    /// 官方 FSRS-5 基准 19 权重矢量。
    public static let fsrs5DefaultWeights: [Double] = [
        0.40255,  // w0:  Again 初始稳定度 S0(1)
        1.18385,  // w1:  Hard  初始稳定度 S0(2)
        3.17300,  // w2:  Good  初始稳定度 S0(3)
        15.69105, // w3:  Easy  初始稳定度 S0(4)
        7.19490,  // w4:  初始难度基准 D0(1)
        0.53450,  // w5:  初始难度随评分下降的指数斜率
        1.46040,  // w6:  复习评分对难度的修正步长
        0.00460,  // w7:  难度平均回归（Mean Reversion）锚定权重
        1.54575,  // w8:  回忆成功稳定度增益对数基数
        0.11920,  // w9:  高稳定度饱和抑制指数
        1.01925,  // w10: 临近遗忘再回忆的间隔加成灵敏度
        1.93950,  // w11: 遗忘后重学稳定度基础系数
        0.11000,  // w12: 遗忘后难度惩罚指数
        0.29605,  // w13: 遗忘后既有稳定度保留指数
        2.26980,  // w14: 遗忘后低提取率补偿灵敏度
        0.23150,  // w15: Hard 评分稳定度增长衰减乘子
        2.98980,  // w16: Easy 评分稳定度增长奖励乘子
        0.51655,  // w17: 同日/超短期复盘稳定度指数倍率 (FSRS-5 新增)
        0.66210   // w18: 同日/超短期复盘评分偏移量 (FSRS-5 新增)
    ]

    /// 经由边界安全钳位后的 19 维参数数组。
    public let weights: [Double]

    /// 官方 FSRS-5 默认权重实例。
    public static let officialDefault = FSRSParameterVector(rawWeights: fsrs5DefaultWeights)

    /// 各维度物理合法下界与上界表（依照 FSRS-5 论文与开源优化器规范设定）。
    public static let parameterBounds: [(min: Double, max: Double)] = [
        (0.05, 100.0), // w0
        (0.05, 100.0), // w1
        (0.05, 100.0), // w2
        (0.05, 100.0), // w3
        (1.00, 10.0),  // w4
        (0.01, 4.0),   // w5
        (0.01, 5.0),   // w6
        (0.00, 0.75),  // w7
        (0.00, 4.5),   // w8
        (0.00, 0.8),   // w9
        (0.01, 3.5),   // w10
        (0.05, 5.0),   // w11
        (0.01, 1.5),   // w12
        (0.01, 1.0),   // w13
        (0.01, 5.0),   // w14
        (0.05, 1.0),   // w15
        (1.00, 6.0),   // w16
        (0.01, 2.0),   // w17
        (0.00, 2.0)    // w18
    ]

    /// 构造 19 维 FSRS-5 参数矢量；若长度不足或含非有限数，自动补齐官方默认值并钳位，同时保证 `w0 <= w1 <= w2 <= w3` 单调性。
    ///
    /// 【业务意图】：防止外部导入或调参出现非法数值导致稳定度负值、NaN 或评分倒挂。
    /// 【边界条件】：数组少于 19 项由官方默认项补齐，超出则截断至 19 项；任意 `NaN`/`Infinity` 退回默认值。
    /// 【副作用说明】：纯值构造，无副作用。
    public init(rawWeights: [Double]) {
        var normalized = FSRSParameterVector.fsrs5DefaultWeights
        for i in 0..<min(19, rawWeights.count) {
            let val = rawWeights[i]
            let bound = FSRSParameterVector.parameterBounds[i]
            if val.isFinite {
                normalized[i] = min(bound.max, max(bound.min, val))
            }
        }
        // 强制保证首次评分初始稳定度单调非降：S0(Again) <= S0(Hard) <= S0(Good) <= S0(Easy)
        for i in 1...3 {
            if normalized[i] < normalized[i - 1] {
                normalized[i] = normalized[i - 1]
            }
        }
        self.weights = normalized
    }

    public subscript(index: Int) -> Double {
        weights[index]
    }

    // MARK: - 语义化参数访问器

    /// 获取首次学习各评分对应的初始稳定度 `S0(G)`。
    public func initialStability(for rating: ReviewRating) -> Double {
        weights[max(0, min(3, rating.rawValue - 1))]
    }

    public var w4InitialDifficultyBaseline: Double { weights[4] }
    public var w5InitialDifficultyDecay: Double { weights[5] }
    public var w6DifficultyDelta: Double { weights[6] }
    public var w7MeanReversionWeight: Double { weights[7] }
    public var w8RecallGrowthBase: Double { weights[8] }
    public var w9StabilitySaturationExponent: Double { weights[9] }
    public var w10RetentionGainSensitivity: Double { weights[10] }
    public var w11ForgetBaseStability: Double { weights[11] }
    public var w12ForgetDifficultyExponent: Double { weights[12] }
    public var w13ForgetStabilityExponent: Double { weights[13] }
    public var w14ForgetRetentionSensitivity: Double { weights[14] }
    public var w15HardFactor: Double { weights[15] }
    public var w16EasyFactor: Double { weights[16] }
    public var w17ShortTermScale: Double { weights[17] }
    public var w18ShortTermOffset: Double { weights[18] }

    /// 对原始未校验数组执行完整性检查并给出日语诊断条目。
    public static func validate(rawWeights: [Double]) -> FSRSValidationResult {
        var issues: [FSRSValidationIssue] = []
        if rawWeights.count != 19 {
            issues.append(
                FSRSValidationIssue(
                    parameterIndex: nil,
                    japaneseMessage: "FSRS-5の重み配列は19個必要ですが、現在は\(rawWeights.count)個です。"
                )
            )
        }
        for i in 0..<min(19, rawWeights.count) {
            let val = rawWeights[i]
            let bound = parameterBounds[i]
            if !val.isFinite {
                issues.append(
                    FSRSValidationIssue(
                        parameterIndex: i,
                        japaneseMessage: "パラメータ w\(i) に数値エラー（NaN/無限大）が含まれています。"
                    )
                )
            } else if val < bound.min || val > bound.max {
                issues.append(
                    FSRSValidationIssue(
                        parameterIndex: i,
                        japaneseMessage: "パラメータ w\(i)（\(String(format: "%.3f", val))）が安全範囲 [\(bound.min), \(bound.max)] を外れています。"
                    )
                )
            }
        }
        if rawWeights.count >= 4 {
            for i in 1...3 where rawWeights[i].isFinite && rawWeights[i - 1].isFinite {
                if rawWeights[i] < rawWeights[i - 1] {
                    issues.append(
                        FSRSValidationIssue(
                            parameterIndex: i,
                            japaneseMessage: "初回安定度 w\(i) は w\(i - 1) 以上である必要があります（評価順序の整合性）。"
                        )
                    )
                }
            }
        }
        return FSRSValidationResult(isValid: issues.isEmpty, issues: issues)
    }
}

/// 【职责说明】：参数校验发现的具体异常项。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FSRSValidationIssue: Hashable, Sendable {
    public let parameterIndex: Int?
    public let japaneseMessage: String
}

/// 【职责说明】：参数数组合法性诊断汇总结果。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FSRSValidationResult: Hashable, Sendable {
    public let isValid: Bool
    public let issues: [FSRSValidationIssue]
}

/// 【职责说明】：面向日本资格考试与深度表达学习者预设的四大 FSRS-5 调度策略模式。
/// 【设计模式】：策略预设工厂枚举 (Preset Strategy Catalog)。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public enum FSRSStudyPreset: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    /// 短期集中・直前期（試験 2〜4 週間前：高い記憶保持率 94% と短間隔反復を優先）。
    case shortTermExamSprint
    /// 長期資格・合格定着（応用情報・民法・日商簿記などの標準合格バランス 90%）。
    case longTermQualification
    /// 口述・記述熟達（60秒口述講義や論文・面接に耐える素早い想起と境界補強 92%）。
    case oralMasteryFluency
    /// 教養・知識維持（毎日の復習負荷を抑えつつ主要概念を維持 85%）。
    case gentleMaintenance

    public var id: String { rawValue }

    /// 地道日语预设名称。
    public var japaneseTitle: String {
        switch self {
        case .shortTermExamSprint: return "短期集中・直前期"
        case .longTermQualification: return "長期資格・合格定着"
        case .oralMasteryFluency: return "口述・記述熟達"
        case .gentleMaintenance: return "教養・知識維持"
        }
    }

    /// 适用人群与策略说明（日语）。
    public var japaneseDescription: String {
        switch self {
        case .shortTermExamSprint:
            return "試験直前の2〜4週間向け。目標記憶率94%・最大間隔21日に抑え、取りこぼしを徹底防止します。"
        case .longTermQualification:
            return "数ヶ月〜1年かけた難関資格・専門書向け。標準FSRS-5（保持率90%）で忘却直前を効率よく狙います。"
        case .oralMasteryFluency:
            return "口述試験や60秒白紙講義で淀みなく引き出す方向け。保持率92%かつ境界・反例チェックの定着を重んじます。"
        case .gentleMaintenance:
            return "負荷を軽く保ちたい教養・復習維持向け。保持率85%に設定し、日々の復習件数を最小化します。"
        }
    }

    /// 根据当前选定预设构建完整的 `FSRSConfiguration` 配置对象。
    ///
    /// 【业务意图】：把面向资格考试策略的日语选择直接映射为经过科学调校的 FSRS-5 权重及调度约束。
    /// 【边界条件】：无外部状态依赖，纯映射构造。
    /// 【副作用说明】：纯函数无副作用。
    public func makeConfiguration(enableDeterministicFuzzing: Bool = true) -> FSRSConfiguration {
        switch self {
        case .shortTermExamSprint:
            // 直前期：压低初始间隔与长期跨度，对 Hard/Again 更敏锐
            let sprintWeights = [
                0.32, 0.85, 2.25, 8.80,
                7.35, 0.56, 1.55, 0.012,
                1.42, 0.14, 1.08,
                1.65, 0.12, 0.25, 2.35,
                0.28, 2.45,
                0.56, 0.58
            ]
            return FSRSConfiguration(
                preset: self,
                parameters: FSRSParameterVector(rawWeights: sprintWeights),
                requestedRetention: 0.94,
                maximumIntervalDays: 21,
                feynmanModulationStrength: 1.15,
                enableFuzzing: enableDeterministicFuzzing,
                minutesPerOralReview: 2.2,
                minutesPerGraphFillReview: 1.7,
                minutesPerCounterChallenge: 2.0
            )

        case .longTermQualification:
            return FSRSConfiguration(
                preset: self,
                parameters: .officialDefault,
                requestedRetention: 0.90,
                maximumIntervalDays: 180,
                feynmanModulationStrength: 1.00,
                enableFuzzing: enableDeterministicFuzzing,
                minutesPerOralReview: 2.0,
                minutesPerGraphFillReview: 1.5,
                minutesPerCounterChallenge: 1.8
            )

        case .oralMasteryFluency:
            // 口述熟达：强调提取流畅度与 L2/L3 调制区分，防止 L1 靠死记拉长间隔
            let oralWeights = [
                0.38, 1.05, 2.85, 12.60,
                7.10, 0.52, 1.48, 0.008,
                1.50, 0.13, 1.04,
                1.82, 0.11, 0.28, 2.30,
                0.25, 2.78,
                0.54, 0.64
            ]
            return FSRSConfiguration(
                preset: self,
                parameters: FSRSParameterVector(rawWeights: oralWeights),
                requestedRetention: 0.92,
                maximumIntervalDays: 90,
                feynmanModulationStrength: 1.25,
                enableFuzzing: enableDeterministicFuzzing,
                minutesPerOralReview: 2.3,
                minutesPerGraphFillReview: 1.6,
                minutesPerCounterChallenge: 2.1
            )

        case .gentleMaintenance:
            let gentleWeights = [
                0.52, 1.48, 3.85, 18.20,
                6.85, 0.50, 1.38, 0.004,
                1.62, 0.10, 0.98,
                2.10, 0.10, 0.34, 2.12,
                0.22, 3.25,
                0.48, 0.70
            ]
            return FSRSConfiguration(
                preset: self,
                parameters: FSRSParameterVector(rawWeights: gentleWeights),
                requestedRetention: 0.85,
                maximumIntervalDays: 365,
                feynmanModulationStrength: 0.85,
                enableFuzzing: enableDeterministicFuzzing,
                minutesPerOralReview: 1.7,
                minutesPerGraphFillReview: 1.3,
                minutesPerCounterChallenge: 1.5
            )
        }
    }
}

/// 【职责说明】：FSRS-5 完整运行配置（整合 19 权重参数、目标记忆保持率、间隔封顶、费曼调制系数及模式耗时估算基准）。
/// 【设计模式】：配置聚合值对象。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)。
public struct FSRSConfiguration: Codable, Hashable, Sendable {
    public let preset: FSRSStudyPreset
    public var parameters: FSRSParameterVector
    /// 目标提取概率 `R_target ∈ [0.75, 0.97]`。
    public var requestedRetention: Double
    /// 单次调度允许的最大复习间隔天数。
    public var maximumIntervalDays: Int
    /// 费曼掌握度调制指数增益（`1.0` 表示直接使用 `mastery.fsrsStabilityMultiplier`；`0.0` 表示关闭费曼调制）。
    public var feynmanModulationStrength: Double
    /// 是否对 `> 7` 天间隔施加确定性平滑分散，避免复盘集中在同一日扎堆爆发。
    public var enableFuzzing: Bool
    /// 预估每次「白紙ゼロ再現」平均用时（分钟）。
    public var minutesPerOralReview: Double
    /// 预估每次「欠損図解の補完」平均用时（分钟）。
    public var minutesPerGraphFillReview: Double
    /// 预估每次「境界・反例テスト」平均用时（分钟）。
    public var minutesPerCounterChallenge: Double

    public static let standard = FSRSStudyPreset.longTermQualification.makeConfiguration()

    public init(
        preset: FSRSStudyPreset = .longTermQualification,
        parameters: FSRSParameterVector = .officialDefault,
        requestedRetention: Double = 0.90,
        maximumIntervalDays: Int = 180,
        feynmanModulationStrength: Double = 1.0,
        enableFuzzing: Bool = true,
        minutesPerOralReview: Double = 2.0,
        minutesPerGraphFillReview: Double = 1.5,
        minutesPerCounterChallenge: Double = 1.8
    ) {
        self.preset = preset
        self.parameters = parameters
        self.requestedRetention = min(0.97, max(0.75, requestedRetention.isFinite ? requestedRetention : 0.90))
        self.maximumIntervalDays = max(7, min(730, maximumIntervalDays))
        self.feynmanModulationStrength = min(1.5, max(0.0, feynmanModulationStrength.isFinite ? feynmanModulationStrength : 1.0))
        self.enableFuzzing = enableFuzzing
        self.minutesPerOralReview = max(0.5, minutesPerOralReview)
        self.minutesPerGraphFillReview = max(0.5, minutesPerGraphFillReview)
        self.minutesPerCounterChallenge = max(0.5, minutesPerCounterChallenge)
    }

    /// 获取特定主动复盘练习模式对应的预计分钟数。
    public func estimatedMinutes(for mode: ReviewPracticeMode, mastery: MasteryLevel = .l1JargonEcho) -> Double {
        let base: Double
        switch mode {
        case .blankSheetRecall: base = minutesPerOralReview
        case .brokenGraphFill: base = minutesPerGraphFillReview
        case .boundaryCounterChallenge: base = minutesPerCounterChallenge
        }
        // 尚处于 L0/L1 的概念往往耗费更多琢磨时间
        let masteryFactor = mastery <= .l1JargonEcho ? 1.2 : 0.95
        return base * masteryFactor
    }
}

/// 【职责说明】：用于个性化参数拟合的单个记忆观测样本（上一次状态、间隔天数与本次真实回忆成败）。
/// 【设计模式】：机器学习观测值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FSRSCalibrationSample: Hashable, Sendable {
    public let cardId: UUID
    public let priorStability: Double
    public let priorDifficulty: Double
    public let elapsedDays: Double
    public let rating: ReviewRating
    public let isFirstReview: Bool
    /// 真实记忆标签：`again` 为 `0.0`，`hard/good/easy` 为 `1.0`。
    public var binaryRecallOutcome: Double {
        rating == .again ? 0.0 : 1.0
    }

    public init(
        cardId: UUID = UUID(),
        priorStability: Double,
        priorDifficulty: Double,
        elapsedDays: Double,
        rating: ReviewRating,
        isFirstReview: Bool
    ) {
        self.cardId = cardId
        self.priorStability = max(0.05, priorStability)
        self.priorDifficulty = min(10.0, max(1.0, priorDifficulty))
        self.elapsedDays = max(0.0, elapsedDays)
        self.rating = rating
        self.isFirstReview = isFirstReview
    }
}

/// 【职责说明】：个性化权重优化器的输出诊断报告（含优化前后 Log-Loss 对比、RMSE 与日语解读）。
/// 【设计模式】：结果值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FSRSCalibrationOutcome: Hashable, Sendable {
    public let optimizedParameters: FSRSParameterVector
    public let sampleCount: Int
    public let initialLogLoss: Double
    public let finalLogLoss: Double
    public let brierScore: Double
    public let calibratedBinnedRMSE: Double
    public let didApplyOptimization: Bool
    public let japaneseCalibrationNote: String
}

/// 【职责说明】：基于正则化坐标下降的 FSRS-5 个性化参数离线校准器，在积累足够真实复习日志后微调记忆模型以贴合个人遗忘速率。
/// 【设计模式】：数学优化器引擎 (Parameter Optimizer)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约。
public struct FSRSParameterCalibrator: Sendable {
    private let minSamplesRequired: Int
    private let l2PriorStrength: Double

    public init(minSamplesRequired: Int = 24, l2PriorStrength: Double = 0.015) {
        self.minSamplesRequired = max(8, minSamplesRequired)
        self.l2PriorStrength = max(0.001, l2PriorStrength)
    }

    /// 评估某组 FSRS-5 参数在历史观测序列上的二元对数损失（Log-Loss）、Brier 分数与分箱校准误差（RMSE）。
    ///
    /// 【业务意图】：沿着每张卡片的完整时间轨迹动态演算 FSRS-5 状态，客观衡量记忆曲线拟合精度。
    /// 【边界条件】：空样本集返回零误差指标。
    /// 【副作用说明】：纯数学计算，无副作用。
    public func evaluateMetrics(
        parameters: FSRSParameterVector,
        samples: [FSRSCalibrationSample]
    ) -> (logLoss: Double, brier: Double, binnedRMSE: Double) {
        guard !samples.isEmpty else { return (0.0, 0.0, 0.0) }

        let predictions = replaySamplePredictions(parameters: parameters, samples: samples)
        var logLossSum = 0.0
        var brierSum = 0.0
        var binPredSum = Array(repeating: 0.0, count: 10)
        var binTrueSum = Array(repeating: 0.0, count: 10)
        var binCount = Array(repeating: 0, count: 10)

        for (index, sample) in samples.enumerated() {
            let p = predictions[index]
            let y = sample.binaryRecallOutcome
            logLossSum += -(y * log(p) + (1.0 - y) * log(1.0 - p))
            brierSum += (p - y) * (p - y)

            let binIdx = min(9, max(0, Int(p * 10.0)))
            binPredSum[binIdx] += p
            binTrueSum[binIdx] += y
            binCount[binIdx] += 1
        }

        let n = Double(samples.count)
        var weightedBinError = 0.0
        for b in 0..<10 where binCount[b] > 0 {
            let count = Double(binCount[b])
            let meanP = binPredSum[b] / count
            let meanY = binTrueSum[b] / count
            weightedBinError += count * (meanP - meanY) * (meanP - meanY)
        }

        return (
            logLoss: logLossSum / n,
            brier: brierSum / n,
            binnedRMSE: sqrt(weightedBinError / n)
        )
    }

    /// 根据用户复习日志执行正则化坐标下降，向个体记忆曲线微调最关键参数（`w0..w3, w8, w11`）。
    ///
    /// 【业务意图】：若某日本考生长期表现明显高于或低于模型预测，自动温和校准稳定度缩放，防止过度轰炸或间隔过长。
    /// 【边界条件】：
    /// 1. 样本少于 `minSamplesRequired`（默认 24 条）时拒绝盲目过拟合，原样保留先验参数。
    /// 2. 所有调整带 L2 先验正则锚定，保证单次校准后权重仍保持合法安全单调区间。
    /// 【副作用说明】：纯函数无副作用。
    public func calibrate(
        priorParameters: FSRSParameterVector,
        samples: [FSRSCalibrationSample],
        maxEpochs: Int = 6
    ) -> FSRSCalibrationOutcome {
        let initialMetrics = evaluateMetrics(parameters: priorParameters, samples: samples)
        guard samples.count >= minSamplesRequired else {
            return FSRSCalibrationOutcome(
                optimizedParameters: priorParameters,
                sampleCount: samples.count,
                initialLogLoss: initialMetrics.logLoss,
                finalLogLoss: initialMetrics.logLoss,
                brierScore: initialMetrics.brier,
                calibratedBinnedRMSE: initialMetrics.binnedRMSE,
                didApplyOptimization: false,
                japaneseCalibrationNote: "現在\(samples.count)件の復習ログを収集済みです。\(minSamplesRequired)件以上に達すると記憶パラメータの自動最適化が始まります。"
            )
        }

        // 先基于先验参数回放更新每条历史的状态，在连续轨迹上优化关键参数
        var working = priorParameters.weights
        let tunableIndices = [0, 1, 2, 3, 4, 8, 11, 14]
        let prior = priorParameters.weights

        func regularizedLoss(weights candidateRaw: [Double]) -> Double {
            let vec = FSRSParameterVector(rawWeights: candidateRaw)
            let seqLoss = simulateTrajectoryLogLoss(parameters: vec, samples: samples)
            var l2Penalty = 0.0
            for idx in tunableIndices {
                let diff = (vec[idx] - prior[idx]) / max(0.5, abs(prior[idx]))
                l2Penalty += diff * diff
            }
            return seqLoss + l2PriorStrength * l2Penalty
        }

        var currentLoss = regularizedLoss(weights: working)

        for epoch in 0..<max(1, maxEpochs) {
            let stepScale = 0.14 / Double(epoch + 1)
            for idx in tunableIndices {
                let bound = FSRSParameterVector.parameterBounds[idx]
                let step = max(0.02, abs(working[idx]) * stepScale)

                for sign in [1.0, -1.0] {
                    var trial = working
                    trial[idx] = min(bound.max, max(bound.min, working[idx] + sign * step))
                    let trialVec = FSRSParameterVector(rawWeights: trial)
                    let trialLoss = regularizedLoss(weights: trialVec.weights)
                    if trialLoss < currentLoss - 1e-6 {
                        working = trialVec.weights
                        currentLoss = trialLoss
                    }
                }
            }
        }

        let finalVec = FSRSParameterVector(rawWeights: working)
        let finalMetrics = evaluateMetrics(parameters: finalVec, samples: samples)
        let improved = finalMetrics.logLoss <= initialMetrics.logLoss + 1e-5
        let chosenVec = improved ? finalVec : priorParameters
        let chosenMetrics = improved ? finalMetrics : initialMetrics

        let pctReduction = initialMetrics.logLoss > 1e-6
            ? max(0.0, (initialMetrics.logLoss - chosenMetrics.logLoss) / initialMetrics.logLoss * 100.0)
            : 0.0
        let note = improved && pctReduction >= 0.5
            ? "\(samples.count)件の学習履歴から記憶パラメータを最適化し、予測誤差を\(String(format: "%.1f", pctReduction))%改善しました。"
            : "\(samples.count)件の履歴を検証した結果、現在のプリセットパラメータが最も高精度に適合しています。"

        return FSRSCalibrationOutcome(
            optimizedParameters: chosenVec,
            sampleCount: samples.count,
            initialLogLoss: initialMetrics.logLoss,
            finalLogLoss: chosenMetrics.logLoss,
            brierScore: chosenMetrics.brier,
            calibratedBinnedRMSE: chosenMetrics.binnedRMSE,
            didApplyOptimization: improved && pctReduction >= 0.5,
            japaneseCalibrationNote: note
        )
    }

    /// 从领域层的按概念聚合 `[ReviewLog]` 重构近似 FSRS 观测轨迹，供离线自校准调用。
    public func buildSamples(from logs: [ReviewLog]) -> [FSRSCalibrationSample] {
        let grouped = Dictionary(grouping: logs, by: \.cardId)
        var samples: [FSRSCalibrationSample] = []

        for (_, cardLogs) in grouped {
            let sorted = cardLogs.sorted { $0.reviewedAt < $1.reviewedAt }
            var runningStability = 2.0
            var runningDifficulty = 5.0

            for (index, log) in sorted.enumerated() {
                let elapsed: Double
                if index == 0 {
                    elapsed = 0.0
                } else {
                    let prevDate = sorted[index - 1].reviewedAt
                    elapsed = max(0.0, log.reviewedAt.timeIntervalSince(prevDate) / 86400.0)
                }

                samples.append(
                    FSRSCalibrationSample(
                        cardId: log.cardId,
                        priorStability: runningStability,
                        priorDifficulty: runningDifficulty,
                        elapsedDays: elapsed,
                        rating: log.rating,
                        isFirstReview: index == 0
                    )
                )

                // 用标准间隔估算推进下一状态的先验稳定度近似值
                runningStability = max(0.2, Double(max(1, log.scheduledDaysAfter)))
                let dDelta = -1.46 * Double(log.rating.rawValue - 3)
                runningDifficulty = min(10.0, max(1.0, runningDifficulty + dDelta * 0.35))
            }
        }
        return samples
    }

    private func computeRetrievability(stability: Double, elapsedDays: Double) -> Double {
        let safeS = max(0.05, stability)
        let safeT = max(0.0, elapsedDays)
        return pow(
            1.0 + FSRSParameterVector.retentionScaleFactor * (safeT / safeS),
            FSRSParameterVector.decayExponent
        )
    }

    /// 沿每张卡片完整时间序列真正按给定 `parameters` 动态推演 `stability` 与 `difficulty`，使 `w0..w18` 全部切实参与损失计算与梯度/坐标下降。
    private func simulateTrajectoryLogLoss(parameters: FSRSParameterVector, samples: [FSRSCalibrationSample]) -> Double {
        guard !samples.isEmpty else { return 0.0 }
        let predictions = replaySamplePredictions(parameters: parameters, samples: samples)
        var total = 0.0
        for (idx, sample) in samples.enumerated() {
            let p = predictions[idx]
            let y = sample.binaryRecallOutcome
            total += -(y * log(p) + (1.0 - y) * log(1.0 - p))
        }
        return total / Double(samples.count)
    }

    private func replaySamplePredictions(
        parameters: FSRSParameterVector,
        samples: [FSRSCalibrationSample]
    ) -> [Double] {
        var cardStates: [UUID: (stability: Double, difficulty: Double)] = [:]
        var predictions: [Double] = []
        predictions.reserveCapacity(samples.count)

        let anchorD0Easy = clampDifficulty(
            parameters.w4InitialDifficultyBaseline - exp(parameters.w5InitialDifficultyDecay * 3.0) + 1.0
        )

        for sample in samples {
            if sample.isFirstReview {
                // 首评前采用基准初值评估先验可提取概率
                let baselineS0 = parameters.initialStability(for: .good)
                let predictedR = computeRetrievability(
                    stability: baselineS0,
                    elapsedDays: max(1.0, sample.elapsedDays)
                )
                predictions.append(min(1.0 - 1e-6, max(1e-6, predictedR)))

                // 然后依实际首评更新 S0(G) 与 D0(G)，使 w0..w5 影响后续所有序列
                let g = Double(sample.rating.rawValue)
                let initS = parameters.initialStability(for: sample.rating)
                let initD = clampDifficulty(
                    parameters.w4InitialDifficultyBaseline - exp(parameters.w5InitialDifficultyDecay * (g - 1.0)) + 1.0
                )
                cardStates[sample.cardId] = (stability: initS, difficulty: initD)
            } else {
                let state = cardStates[sample.cardId] ?? (
                    stability: sample.priorStability,
                    difficulty: sample.priorDifficulty
                )
                let predictedR = computeRetrievability(stability: state.stability, elapsedDays: sample.elapsedDays)
                predictions.append(min(1.0 - 1e-6, max(1e-6, predictedR)))

                // 按 FSRS-5 公式推演本步评分后的新稳定度与新难度
                let g = Double(sample.rating.rawValue)
                let deltaD = -parameters.w6DifficultyDelta * (g - 3.0)
                let linearD = state.difficulty + deltaD * ((10.0 - state.difficulty) / 9.0)
                let nextD = clampDifficulty(
                    parameters.w7MeanReversionWeight * anchorD0Easy + (1.0 - parameters.w7MeanReversionWeight) * linearD
                )

                let nextS: Double
                if sample.elapsedDays < 1.0 {
                    let exponent = parameters.w17ShortTermScale * (g - 3.0 + parameters.w18ShortTermOffset)
                    var shortS = state.stability * exp(exponent)
                    if sample.rating == .again {
                        shortS = min(state.stability * 0.85, shortS)
                    }
                    nextS = max(0.05, min(3650.0, shortS))
                } else if sample.rating == .again {
                    let rawForget = parameters.w11ForgetBaseStability
                        * pow(max(1.0, state.difficulty), -parameters.w12ForgetDifficultyExponent)
                        * (pow(max(0.05, state.stability) + 1.0, parameters.w13ForgetStabilityExponent) - 1.0)
                        * exp(parameters.w14ForgetRetentionSensitivity * (1.0 - predictedR))
                    nextS = max(0.05, min(state.stability, rawForget))
                } else {
                    let hardFactor = (sample.rating == .hard) ? parameters.w15HardFactor : 1.0
                    let easyFactor = (sample.rating == .easy) ? parameters.w16EasyFactor : 1.0
                    let growth = exp(parameters.w8RecallGrowthBase)
                        * (11.0 - state.difficulty)
                        * pow(max(0.05, state.stability), -parameters.w9StabilitySaturationExponent)
                        * (exp(parameters.w10RetentionGainSensitivity * (1.0 - predictedR)) - 1.0)
                        * hardFactor
                        * easyFactor
                    nextS = max(state.stability, min(3650.0, state.stability * (1.0 + max(0.0, growth))))
                }

                cardStates[sample.cardId] = (stability: nextS, difficulty: nextD)
            }
        }
        return predictions
    }

    private func clampDifficulty(_ d: Double) -> Double {
        min(10.0, max(1.0, d))
    }
}

/// 【职责说明】：四大日本备考策略预设在连续「因果を説明できた（Good）」路径下的間隔演进对比行。
/// 【设计模式】：只读对比模型。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FSRSPresetComparisonRow: Identifiable, Hashable, Sendable {
    public var id: FSRSStudyPreset { preset }
    public let preset: FSRSStudyPreset
    public let requestedRetention: Double
    public let maximumIntervalDays: Int
    /// 连续 6 次 Good 复盘后的每次推算间隔天数序列。
    public let intervalProgressionDays: [Int]
    /// 6 次后覆盖的总复习天跨度。
    public let cumulativeSpanDays: Int
    public let japaneseHighlightNote: String
}

/// 【职责说明】：在设置界面展示四大备考策略直观间隔对比的基准模拟器。
/// 【设计模式】：策略比较工具 (Preset Comparator)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FSRSPresetComparator: Sendable {
    public init() {}

    /// 对所有预设模式模拟连续 `steps` 次（默认 6 次）「因果を説明できた（Good）」复盘，对比间隔与强度差异。
    ///
    /// 【业务意图】：让学习者在切换「短期集中・直前期」与「長期資格・合格定着」前看清具体的复习天数节奏变化。
    /// 【边界条件】：使用统一基准概念（L2 掌握度），关闭模糊扰动以便纯数学比较。
    /// 【副作用说明】：纯函数无副作用。
    public func compareAllPresets(
        steps: Int = 6,
        mastery: MasteryLevel = .l2CausalClosure
    ) -> [FSRSPresetComparisonRow] {
        let clampedSteps = max(1, min(12, steps))
        let anchorDate = Date(timeIntervalSince1970: 1_765_000_000)

        return FSRSStudyPreset.allCases.map { preset in
            let config = preset.makeConfiguration(enableDeterministicFuzzing: false)
            let scheduler = FSRS5SchedulerEngine(configuration: config)
            var card = ReviewCard(conceptId: UUID())
            var currentDate = anchorDate
            var intervals: [Int] = []
            intervals.reserveCapacity(clampedSteps)

            for _ in 0..<clampedSteps {
                card = scheduler.schedule(card: card, rating: .good, mastery: mastery, at: currentDate)
                intervals.append(card.scheduledDays)
                currentDate = currentDate.addingTimeInterval(Double(max(1, card.scheduledDays)) * 86400.0)
            }

            let span = intervals.reduce(0, +)
            let textChain = intervals.map { "\($0)日" }.joined(separator: " → ")
            let note = "設定間隔の推移：\(textChain)（累計 \(span)日間カバー）"

            return FSRSPresetComparisonRow(
                preset: preset,
                requestedRetention: config.requestedRetention,
                maximumIntervalDays: config.maximumIntervalDays,
                intervalProgressionDays: intervals,
                cumulativeSpanDays: span,
                japaneseHighlightNote: note
            )
        }
    }
}

/// 【职责说明】：个性化 FSRS 配置的安全导入与导出编解码器（附完整边界校验与日语提示）。
/// 【设计模式】：编解码外观 (Codec Facade)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FSRSConfigurationCodec: Sendable {
    public init() {}

    /// 导出配置为格式化的 JSON 字节流。
    public func encodeJSON(_ configuration: FSRSConfiguration) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(configuration)
    }

    /// 从 JSON 数据解码并强制校验 19 维权重参数合法性，返回配置与诊断报告。
    ///
    /// 【业务意图】：保证备份恢复或同步导入的 FSRS 参数绝不会注入非法数值破坏调度公式。
    /// 【边界条件】：遇到残缺或越界参数自动回落至安全边界并在 `validation.issues` 给出日语提示。
    /// 【副作用说明】：纯函数无副作用。
    public func decodeAndValidateJSON(_ data: Data) -> (configuration: FSRSConfiguration?, validation: FSRSValidationResult) {
        let decoder = JSONDecoder()
        guard let decoded = try? decoder.decode(FSRSConfiguration.self, from: data) else {
            let issue = FSRSValidationIssue(
                parameterIndex: nil,
                japaneseMessage: "FSRS設定JSONの形式を読み取れませんでした。データをご確認ください。"
            )
            return (nil, FSRSValidationResult(isValid: false, issues: [issue]))
        }

        let validation = FSRSParameterVector.validate(rawWeights: decoded.parameters.weights)
        let sanitizedConfig = FSRSConfiguration(
            preset: decoded.preset,
            parameters: FSRSParameterVector(rawWeights: decoded.parameters.weights),
            requestedRetention: decoded.requestedRetention,
            maximumIntervalDays: decoded.maximumIntervalDays,
            feynmanModulationStrength: decoded.feynmanModulationStrength,
            enableFuzzing: decoded.enableFuzzing,
            minutesPerOralReview: decoded.minutesPerOralReview,
            minutesPerGraphFillReview: decoded.minutesPerGraphFillReview,
            minutesPerCounterChallenge: decoded.minutesPerCounterChallenge
        )
        return (sanitizedConfig, validation)
    }
}

/// 【职责说明】：不同专业学科的记忆难度先验偏置及遗忘曲线置信区间估值（区分条文精密性与直觉模型）。
/// 【设计模式】：策略映射 + 统计不确定性估计器 (Prior Policy + Uncertainty Estimator)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)。
public struct FSRSDisciplinePrior: Hashable, Sendable {
    public let discipline: StudyDiscipline
    /// 学科先验难度偏置（加减到新卡默认难度参考中，例如法学条文精确性要求高 `+0.35`，古文日本史因果联想丰富 `-0.15`）。
    public let initialDifficultyOffset: Double
    /// 推荐的目标记忆保持率微调建议。
    public let recommendedTargetRetention: Double
    /// 日语学科记忆特征说明。
    public let japaneseMemoryProfileNote: String

    /// 为 KataruNote 六大日语高价值领域返回记忆科学先验特性。
    ///
    /// 【业务意图】：反映“民法条文精确要件”与“物理直觉推演”在复习间隔需求上的客观差异。
    /// 【边界条件】：无外部状态依赖，覆盖 `StudyDiscipline.allCases` 全部枚举值。
    /// 【副作用说明】：纯函数无副作用。
    public static func profile(for discipline: StudyDiscipline) -> FSRSDisciplinePrior {
        switch discipline {
        case .appliedIT:
            return FSRSDisciplinePrior(
                discipline: discipline,
                initialDifficultyOffset: 0.15,
                recommendedTargetRetention: 0.90,
                japaneseMemoryProfileNote: "略語と手順の丸暗記になりやすいため、障害境界とデータフローの口述確認が有効です。"
            )
        case .civilAdminLaw:
            return FSRSDisciplinePrior(
                discipline: discipline,
                initialDifficultyOffset: 0.45,
                recommendedTargetRetention: 0.92,
                japaneseMemoryProfileNote: "要件・効果の1文字違いで結論が変わるため、高い保持率（92%前後）と反例確認を推奨します。"
            )
        case .accountingFinance:
            return FSRSDisciplinePrior(
                discipline: discipline,
                initialDifficultyOffset: 0.25,
                recommendedTargetRetention: 0.91,
                japaneseMemoryProfileNote: "勘定科目の連動構造を一度図解で掴むと、中期以降の定着が急速に安定します。"
            )
        case .nursingPathology:
            return FSRSDisciplinePrior(
                discipline: discipline,
                initialDifficultyOffset: 0.30,
                recommendedTargetRetention: 0.92,
                japaneseMemoryProfileNote: "一次原因と代償反応の因果鎖が抜け落ちやすいため、口述による連想チェックが効果的です。"
            )
        case .physicsStatistics:
            return FSRSDisciplinePrior(
                discipline: discipline,
                initialDifficultyOffset: 0.05,
                recommendedTargetRetention: 0.89,
                japaneseMemoryProfileNote: "式変形の暗記より直感的極限挙動を言語化できると、長期安定度が大きく伸びます。"
            )
        case .classicalJapaneseHistory:
            return FSRSDisciplinePrior(
                discipline: discipline,
                initialDifficultyOffset: -0.10,
                recommendedTargetRetention: 0.88,
                japaneseMemoryProfileNote: "人物の利害や時代背景を物語として語れるようになると、少ない反復でも忘却しにくくなります。"
            )
        }
    }

    /// 在特定先验与累计样本量下估算当前 FSRS 保持率预测的 ±95% 置信上下界（用于绘制置信阴影带）。
    ///
    /// 【业务意图】：当卡片刚经历 1~2 次复习时诚实展示较宽的不确定性带；随着次数增加，置信带自动收窄。
    /// 【边界条件】：`sampleReps` 非负，`elapsedDays >= 0`，`stability >= 0.05`。
    /// 【副作用说明】：纯函数无副作用。
    public static func estimateRetentionConfidenceBand(
        stability: Double,
        elapsedDays: Double,
        sampleReps: Int
    ) -> RetentionConfidenceBand {
        let safeS = max(0.05, stability)
        let safeT = max(0.0, elapsedDays)
        let baseR = pow(
            1.0 + FSRSParameterVector.retentionScaleFactor * (safeT / safeS),
            FSRSParameterVector.decayExponent
        )

        // 样本复习越多（reps 增加），对稳定度估计的不确定度按 1/sqrt(reps + 1) 收缩
        let relativeSigma = 0.28 / sqrt(Double(max(0, sampleReps)) + 1.0)
        let lowS = max(0.05, safeS * (1.0 - 1.96 * relativeSigma * 0.55))
        let highS = safeS * (1.0 + 1.96 * relativeSigma * 0.55)

        let lowerR = pow(
            1.0 + FSRSParameterVector.retentionScaleFactor * (safeT / lowS),
            FSRSParameterVector.decayExponent
        )
        let upperR = pow(
            1.0 + FSRSParameterVector.retentionScaleFactor * (safeT / highS),
            FSRSParameterVector.decayExponent
        )

        return RetentionConfidenceBand(
            pointEstimate: min(1.0, max(0.0, baseR)),
            lowerBound95: min(1.0, max(0.0, lowerR)),
            upperBound95: min(1.0, max(0.0, upperR)),
            uncertaintyWidth: max(0.0, upperR - lowerR)
        )
    }
}

/// 【职责说明】：记忆保持率点估计及其 95% 置信区间边界（供遗忘曲线置信阴影帯绘制）。
/// 【设计模式】：数值区间值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RetentionConfidenceBand: Hashable, Sendable {
    public let pointEstimate: Double
    public let lowerBound95: Double
    public let upperBound95: Double
    public let uncertaintyWidth: Double
}
