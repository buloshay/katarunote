import AVFoundation
import Foundation

/// 【职责说明】：波形包络与静默停顿分析配置参数（支持开闭扩展与阈值微调）。
/// 【设计模式】：配置值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct WaveformAnalysisConfiguration: Sendable, Hashable {
    /// 视窗波形柱状图目标分箱数量（适合 iPhone/iPad Canvas 渲染）。
    public var targetVisualBarCount: Int
    /// 用于能量积分与停顿检测的时间窗时长（秒，默认 50ms）。
    public var analysisFrameSeconds: Double
    /// 自动判定为「説明の詰まり・言い淀み」的最短连续低能量静默阈值（秒，严格 >= 1.2 秒）。
    public var minimumHesitationSilenceSeconds: Double
    /// 允许合并的日语促音/清辅音短瞬微间隙上限（秒），避免把正常吐字间隙误判为卡顿。
    public var microPlosiveBridgeSeconds: Double
    /// 录音起始后的麦克风稳定容忍区间（秒）。
    public var initialWarmupGraceSeconds: Double

    public init(
        targetVisualBarCount: Int = 72,
        analysisFrameSeconds: Double = 0.05,
        minimumHesitationSilenceSeconds: Double = 1.2,
        microPlosiveBridgeSeconds: Double = 0.25,
        initialWarmupGraceSeconds: Double = 0.35
    ) {
        self.targetVisualBarCount = max(16, min(240, targetVisualBarCount))
        self.analysisFrameSeconds = max(0.02, min(0.2, analysisFrameSeconds))
        self.minimumHesitationSilenceSeconds = max(1.2, minimumHesitationSilenceSeconds)
        self.microPlosiveBridgeSeconds = max(0.05, min(0.6, microPlosiveBridgeSeconds))
        self.initialWarmupGraceSeconds = max(0.0, min(1.5, initialWarmupGraceSeconds))
    }
}

/// 【职责说明】：声学包络分箱归一化与静默停顿诊断完整结果。
/// 【设计模式】：分析结果聚合值对象。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约。
public struct WaveformEnvelopeReport: Sendable, Hashable, Codable {
    /// 归一化至 `0.0 ~ 1.0` 的固定长度波形柱振幅序列。
    public let normalizedWaveformSamples: [Double]
    /// 检出的持续 >= 1.2 秒低能量犹豫停顿标记列表。
    public let hesitationMarkers: [OralHesitationMarker]
    /// 音频总时长（秒）。
    public let durationSeconds: Double
    /// 有效发声累计时长（秒）。
    public let activeSpeechSeconds: Double
    /// 发声时间占比（0.0 ~ 1.0）。
    public let activeSpeechRatio: Double
    /// 自适应估测的环境底噪电平（dBFS）。
    public let estimatedNoiseFloorDb: Double
    /// 峰值语音电平（dBFS）。
    public let peakSpeechDb: Double
    /// 发声能量平稳度评分（0 ~ 100）。
    public let prosodicStabilityScore: Double
    /// 综合口述流畅度评分（0 ~ 100，融合有声比、卡顿次数、语速匹配与口癖）。
    public let fluencyScore: Double

    public init(
        normalizedWaveformSamples: [Double],
        hesitationMarkers: [OralHesitationMarker],
        durationSeconds: Double,
        activeSpeechSeconds: Double,
        activeSpeechRatio: Double,
        estimatedNoiseFloorDb: Double,
        peakSpeechDb: Double,
        prosodicStabilityScore: Double,
        fluencyScore: Double
    ) {
        self.normalizedWaveformSamples = normalizedWaveformSamples
        self.hesitationMarkers = hesitationMarkers
        self.durationSeconds = durationSeconds
        self.activeSpeechSeconds = activeSpeechSeconds
        self.activeSpeechRatio = activeSpeechRatio
        self.estimatedNoiseFloorDb = estimatedNoiseFloorDb
        self.peakSpeechDb = peakSpeechDb
        self.prosodicStabilityScore = prosodicStabilityScore
        self.fluencyScore = fluencyScore
    }
}

/// 【职责说明】：音频波形分箱 RMS 归一化与停顿卡顿检测服务接口。
/// 【设计模式】：策略模式接口 (Strategy Interface)。
/// 【设计原则】：遵循接口隔离原则(ISP)与依赖倒置原则(DIP)。
public protocol IWaveformEnvelopeAnalyzer: Sendable {
    /// 直接对原始 PCM Float32 采样数组执行去直流、分帧均方根计算、归一化及 >= 1.2s 卡顿检测。
    ///
    /// 【业务意图】：将原始时域音频转换为可视化波形条并定位 1.2 秒以上静默犹豫停顿。
    /// 【边界条件】：采样数组为空或采样率非法时返回安全基准报告。
    /// 【副作用说明】：纯函数无副作用。
    func analyzeRawPCM(
        samples: [Float],
        sampleRate: Double,
        moraePerMinute: Double?,
        fillerCount: Int,
        configuration: WaveformAnalysisConfiguration
    ) -> WaveformEnvelopeReport

    /// 对流式收集到的逐帧线性 RMS 值执行自适应底噪校准、分箱归一化与 >= 1.2s 停顿标记生成。
    ///
    /// 【业务意图】：让真机实时 Tap 流与模拟器合成帧共享完全一致的声学判决算法。
    /// 【边界条件】：空帧序列安全回退默认零振幅波形，不产生 NaN。
    /// 【副作用说明】：纯函数无副作用。
    func analyzeRMSFrames(
        linearRMSFrames: [Double],
        frameDurationSeconds: Double,
        moraePerMinute: Double?,
        fillerCount: Int,
        configuration: WaveformAnalysisConfiguration
    ) -> WaveformEnvelopeReport

    /// 在无头模拟器或预览回放模式下，根据口述文本与时长确定性合成逼真声学包络帧序列。
    ///
    /// 【业务意图】：基于文本标点与口癖生成带日语音节起伏的确定性模拟音频帧。
    /// 【边界条件】：`durationSeconds <= 0` 时安全钳制为至少 1 秒基准帧列。
    /// 【副作用说明】：纯函数无副作用。
    func synthesizeDeterministicSpeechRMSFrames(
        durationSeconds: Double,
        transcript: String,
        frameDurationSeconds: Double,
        seed: UInt64
    ) -> [Double]
}

/// 【职责说明】：基于数字信号处理（去直流偏移、对数分贝压缩、双门限滞回语音活动检测 VAD）的声学波形分析器。
/// 【设计模式】：管道处理器 (Signal Processing Pipeline)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约。
public struct WaveformEnvelopeAnalyzer: IWaveformEnvelopeAnalyzer {
    public init() {}

    /// 从 CoreAudio `AVAudioPCMBuffer` 中无锁安全提取标准化单声道 Float32 采样数组。
    ///
    /// 【业务意图】：在音频采集回调线程内迅速抽取纯值 `[Float]`，避免跨越 Swift 并发边界传递非 Sendable 缓冲区。
    /// 【边界条件】：多声道输入自动做等权平均混音为单声道；空缓冲区返回空数组。
    /// 【副作用说明】：纯读取缓冲区内存。
    public static func extractMonoFloatSamples(from buffer: AVAudioPCMBuffer) -> [Float] {
        let frameCount = Int(buffer.frameLength)
        guard frameCount > 0 else { return [] }
        let channelCount = max(1, Int(buffer.format.channelCount))

        if let floatChannelData = buffer.floatChannelData {
            if channelCount == 1 {
                let ptr = floatChannelData[0]
                return Array(UnsafeBufferPointer(start: ptr, count: frameCount))
            } else {
                var mono = [Float](repeating: 0, count: frameCount)
                let invChannels = 1.0 / Float(channelCount)
                for ch in 0..<channelCount {
                    let chPtr = floatChannelData[ch]
                    for i in 0..<frameCount {
                        mono[i] += chPtr[i] * invChannels
                    }
                }
                return mono
            }
        }

        if let int16Data = buffer.int16ChannelData {
            let scale: Float = 1.0 / Float(Int16.max)
            var mono = [Float](repeating: 0, count: frameCount)
            let invChannels = 1.0 / Float(channelCount)
            for ch in 0..<channelCount {
                let chPtr = int16Data[ch]
                for i in 0..<frameCount {
                    mono[i] += Float(chPtr[i]) * scale * invChannels
                }
            }
            return mono
        }

        return []
    }

    /// 计算单块采样切片的瞬时归一化对数响度（0.0 ~ 1.0），用于实时驱动 UI 声波条跃动。
    ///
    /// 【业务意图】：保证微弱人声与标准说话声均在视觉组件上呈现灵动、无剧烈闪烁的反馈。
    /// 【边界条件】：空切片返回 0.0；静音不产生 NaN。
    /// 【副作用说明】：纯函数无副作用。
    public static func instantaneousNormalizedLevel(samples: [Float]) -> Double {
        guard !samples.isEmpty else { return 0.0 }
        var sumSquares: Double = 0.0
        for s in samples {
            let d = Double(s)
            sumSquares += d * d
        }
        let rms = sqrt(sumSquares / Double(samples.count))
        return linearRMSToNormalizedUnit(rms, noiseFloorDb: -54.0, ceilingDb: -8.0)
    }

    /// 对完整 PCM 采样流执行去直流、分帧均方根计算、分箱压缩及 `>= 1.2s` 停顿卡顿检测。
    ///
    /// 【业务意图】：将原始音频转化为高可读性波形序列与精准标注口述犹豫时间点的 `OralHesitationMarker`。
    /// 【边界条件】：采样率为 0 或样本为空时安全返回全零基准报告；极短录音不会误报假停顿。
    /// 【副作用说明】：纯函数无副作用。
    public func analyzeRawPCM(
        samples: [Float],
        sampleRate: Double,
        moraePerMinute: Double? = nil,
        fillerCount: Int = 0,
        configuration: WaveformAnalysisConfiguration = WaveformAnalysisConfiguration()
    ) -> WaveformEnvelopeReport {
        guard !samples.isEmpty, sampleRate > 1.0 else {
            return WaveformEnvelopeReport(
                normalizedWaveformSamples: Array(repeating: 0.04, count: configuration.targetVisualBarCount),
                hesitationMarkers: [],
                durationSeconds: 0,
                activeSpeechSeconds: 0,
                activeSpeechRatio: 0,
                estimatedNoiseFloorDb: -60.0,
                peakSpeechDb: -60.0,
                prosodicStabilityScore: 0,
                fluencyScore: 0
            )
        }

        // 1. 计算并剔除直流偏置 (DC Offset Removal)
        var mean: Double = 0.0
        for s in samples { mean += Double(s) }
        mean /= Double(samples.count)

        // 2. 按 `analysisFrameSeconds` 划分帧并计算每帧均方根 (RMS)
        let samplesPerFrame = max(64, Int((sampleRate * configuration.analysisFrameSeconds).rounded()))
        var linearFrames: [Double] = []
        linearFrames.reserveCapacity((samples.count / samplesPerFrame) + 1)

        var idx = 0
        while idx < samples.count {
            let end = min(samples.count, idx + samplesPerFrame)
            let count = end - idx
            var sumSq: Double = 0.0
            for i in idx..<end {
                let centered = Double(samples[i]) - mean
                sumSq += centered * centered
            }
            let rms = sqrt(sumSq / Double(max(1, count)))
            linearFrames.append(rms)
            idx = end
        }

        let effectiveFrameDuration = Double(samplesPerFrame) / sampleRate
        return analyzeRMSFrames(
            linearRMSFrames: linearFrames,
            frameDurationSeconds: effectiveFrameDuration,
            moraePerMinute: moraePerMinute,
            fillerCount: fillerCount,
            configuration: configuration
        )
    }

    /// 对线性 RMS 能量帧序列执行自适应底噪校准、滞回语音检测及分箱归一化。
    ///
    /// 【业务意图】：兼容真机实时 Tap 流与模拟器合成包络流，确保两套路径共用同一套声学判决数学（里氏替换原则）。
    /// 【边界条件】：全静默音频不抛出越界错误，将标记过长起始沉默并返回合理低流畅度分值。
    /// 【副作用说明】：纯函数无副作用。
    public func analyzeRMSFrames(
        linearRMSFrames: [Double],
        frameDurationSeconds: Double,
        moraePerMinute: Double? = nil,
        fillerCount: Int = 0,
        configuration: WaveformAnalysisConfiguration = WaveformAnalysisConfiguration()
    ) -> WaveformEnvelopeReport {
        guard !linearRMSFrames.isEmpty, frameDurationSeconds > 0 else {
            return WaveformEnvelopeReport(
                normalizedWaveformSamples: Array(repeating: 0.04, count: configuration.targetVisualBarCount),
                hesitationMarkers: [],
                durationSeconds: 0,
                activeSpeechSeconds: 0,
                activeSpeechRatio: 0,
                estimatedNoiseFloorDb: -60.0,
                peakSpeechDb: -60.0,
                prosodicStabilityScore: 0,
                fluencyScore: 0
            )
        }

        let totalDuration = Double(linearRMSFrames.count) * frameDurationSeconds
        let dbFrames = linearRMSFrames.map { Self.rmsToDecibels($0) }

        // 1. 自适应底噪与峰值电平估测（15 分位底噪，防止偶发噪音污染）
        let sortedDb = dbFrames.sorted()
        let p15Idx = min(sortedDb.count - 1, max(0, Int(Double(sortedDb.count) * 0.15)))
        let p95Idx = min(sortedDb.count - 1, max(0, Int(Double(sortedDb.count) * 0.95)))
        let rawNoiseFloor = sortedDb[p15Idx]
        let rawPeak = sortedDb[p95Idx]

        let estimatedNoiseFloorDb = min(-32.0, max(-68.0, rawNoiseFloor))
        let ceilingDb = max(estimatedNoiseFloorDb + 18.0, min(-3.0, rawPeak + 2.0))

        // 2. 将每帧压缩映射至 [0.0, 1.0] 并重采样至目标柱数
        let normalizedFineFrames = dbFrames.map { db in
            Self.decibelsToNormalizedUnit(db, noiseFloorDb: estimatedNoiseFloorDb, ceilingDb: ceilingDb)
        }
        let visualSamples = resampleToVisualBins(
            normalizedFineFrames,
            targetCount: configuration.targetVisualBarCount
        )

        // 3. 双门限滞回语音活动检测 (Hysteresis VAD)
        let onsetThresholdDb = estimatedNoiseFloorDb + 10.5
        let sustainThresholdDb = estimatedNoiseFloorDb + 6.0
        var rawSpeechMask = [Bool](repeating: false, count: dbFrames.count)
        var currentlySpeaking = false

        for i in 0..<dbFrames.count {
            let db = dbFrames[i]
            if !currentlySpeaking {
                if db >= onsetThresholdDb {
                    currentlySpeaking = true
                }
            } else {
                if db < sustainThresholdDb {
                    currentlySpeaking = false
                }
            }
            rawSpeechMask[i] = currentlySpeaking
        }

        // 4. 桥接极短的促音/清辅音间隙（<= microPlosiveBridgeSeconds），保留真正的停顿
        let maxBridgeFrames = max(1, Int((configuration.microPlosiveBridgeSeconds / frameDurationSeconds).rounded()))
        let smoothedSpeechMask = bridgeShortSilences(in: rawSpeechMask, maxGapFrames: maxBridgeFrames)

        // 5. 统计有效发声与生成 `>= 1.2s` 犹豫停顿标记
        let activeFrameCount = smoothedSpeechMask.filter { $0 }.count
        let activeSpeechSeconds = Double(activeFrameCount) * frameDurationSeconds
        let activeSpeechRatio = totalDuration > 0 ? min(1.0, activeSpeechSeconds / totalDuration) : 0.0

        let hesitations = extractHesitationMarkers(
            speechMask: smoothedSpeechMask,
            frameDurationSeconds: frameDurationSeconds,
            configuration: configuration
        )

        // 6. 计算音量能量平稳度与综合口述流畅度
        let speechMagnitudes = zip(normalizedFineFrames, smoothedSpeechMask)
            .filter { $0.1 }
            .map { $0.0 }
        let stabilityScore = computeProsodicStabilityScore(speechMagnitudes: speechMagnitudes)
        let fluencyScore = computeOverallFluencyScore(
            durationSeconds: totalDuration,
            activeRatio: activeSpeechRatio,
            hesitations: hesitations,
            moraePerMinute: moraePerMinute,
            fillerCount: fillerCount,
            prosodicStability: stabilityScore
        )

        return WaveformEnvelopeReport(
            normalizedWaveformSamples: visualSamples,
            hesitationMarkers: hesitations,
            durationSeconds: totalDuration,
            activeSpeechSeconds: activeSpeechSeconds,
            activeSpeechRatio: activeSpeechRatio,
            estimatedNoiseFloorDb: estimatedNoiseFloorDb,
            peakSpeechDb: rawPeak,
            prosodicStabilityScore: stabilityScore,
            fluencyScore: fluencyScore
        )
    }

    /// 根据口述剧本（标点、省略号、填充词）在无硬件麦克风时确定性合成真实的日语语音 RMS 包络帧。
    ///
    /// 【业务意图】：保证无头模拟器中实时与回放波形都能真实反映日语音节起伏与停顿位置，而非机械随机噪点。
    /// 【边界条件】：任意 `durationSeconds <= 0` 安全回退至至少 1 秒（20 帧）稳态包络。
    /// 【副作用说明】：纯函数无副作用（确定性伪随机生成器）。
    public func synthesizeDeterministicSpeechRMSFrames(
        durationSeconds: Double,
        transcript: String,
        frameDurationSeconds: Double = 0.05,
        seed: UInt64 = 42
    ) -> [Double] {
        let clampedDuration = max(1.0, durationSeconds)
        let frameDt = max(0.02, frameDurationSeconds)
        let totalFrames = max(20, Int((clampedDuration / frameDt).rounded()))

        // 识别文本中显式停顿线索（`...` / `……` / `えーと` / `あのー`）作为停顿区间中心
        var silenceWindows: [(startRatio: Double, durationSeconds: Double)] = []
        let lowered = transcript
        let ellipsisMarkers = ["……", "...", "えーと", "あのー", "えっと", "そのー"]
        let totalUTF16 = max(1, lowered.utf16.count)
        for marker in ellipsisMarkers {
            var searchStart = lowered.startIndex
            while searchStart < lowered.endIndex,
                  let found = lowered.range(of: marker, range: searchStart..<lowered.endIndex) {
                let offset = lowered.utf16.distance(from: lowered.startIndex, to: found.lowerBound)
                let ratio = Double(offset) / Double(totalUTF16)
                silenceWindows.append((startRatio: ratio, durationSeconds: 1.55))
                searchStart = found.upperBound
            }
        }

        // 若是较长练习（>= 12秒）且文本内无显式省略号，则在换段思考处加入一处自然停顿以演练节律检测
        if silenceWindows.isEmpty && clampedDuration >= 12.0 {
            silenceWindows.append((startRatio: 0.48, durationSeconds: 1.45))
        }

        var rngState = seed &+ UInt64(totalUTF16) &* 6364136223846793005
        func nextUnitFloat() -> Double {
            rngState = rngState &* 6364136223846793005 &+ 1442695040888963407
            let shifted = (rngState >> 33) & 0xFFFFFFFF
            return Double(shifted) / Double(UInt32.max)
        }

        var frames: [Double] = []
        frames.reserveCapacity(totalFrames)

        for i in 0..<totalFrames {
            let t = Double(i) * frameDt
            let progress = Double(i) / Double(totalFrames)

            // 模拟句间短呼吸（约 0.45s，不触发 1.2s 卡顿）
            let cyclePos = t.truncatingRemainder(dividingBy: 5.5)
            let isShortBreath = cyclePos > 5.05

            // 检查是否落入 1.2s+ 停顿窗口
            let inHesitation = silenceWindows.contains { win in
                let rawCenter = win.startRatio * clampedDuration
                let boundedStart = clampedDuration >= 4.0
                    ? min(clampedDuration - win.durationSeconds - 0.5, max(0.6, rawCenter))
                    : rawCenter
                return t >= boundedStart && t <= (boundedStart + win.durationSeconds)
            }

            if inHesitation || t < 0.25 {
                let ambientNoise = 0.002 + nextUnitFloat() * 0.0025
                frames.append(ambientNoise)
            } else if isShortBreath {
                let breathNoise = 0.003 + nextUnitFloat() * 0.003
                frames.append(breathNoise)
            } else {
                // 4.4Hz 日语音节包络调制 + 演讲尾段自然收尾语势衰减
                let syllabicWave = 0.55 + 0.45 * sin(2.0 * .pi * 4.4 * t + nextUnitFloat() * 0.4)
                let phraseEnvelope = 0.72 + 0.28 * sin(.pi * (cyclePos / 5.05))
                let cadenceDecay = progress > 0.90 ? max(0.76, 1.0 - (progress - 0.90) * 2.0) : 1.0
                let jitter = 0.85 + 0.30 * nextUnitFloat()
                let linearRMS = min(0.32, max(0.025, 0.13 * syllabicWave * phraseEnvelope * cadenceDecay * jitter))
                frames.append(linearRMS)
            }
        }
        return frames
    }
}

// MARK: - 私有声学数学与 VAD 状态机辅助

private extension WaveformEnvelopeAnalyzer {
    static func rmsToDecibels(_ rms: Double) -> Double {
        let safeRMS = max(1e-6, rms)
        return 20.0 * log10(safeRMS)
    }

    static func decibelsToNormalizedUnit(_ db: Double, noiseFloorDb: Double, ceilingDb: Double) -> Double {
        let span = max(6.0, ceilingDb - noiseFloorDb)
        let ratio = (db - noiseFloorDb) / span
        let clamped = min(1.0, max(0.0, ratio))
        // 轻微开方整形，使中低声量人声在 UI 声波条中仍有良好可视化层次
        return pow(clamped, 0.82)
    }

    static func linearRMSToNormalizedUnit(_ rms: Double, noiseFloorDb: Double, ceilingDb: Double) -> Double {
        let db = rmsToDecibels(rms)
        return decibelsToNormalizedUnit(db, noiseFloorDb: noiseFloorDb, ceilingDb: ceilingDb)
    }

    /// 桥接短暂清辅音微隙（<= maxGapFrames）为连续语音。
    func bridgeShortSilences(in mask: [Bool], maxGapFrames: Int) -> [Bool] {
        var result = mask
        var i = 0
        while i < result.count {
            if !result[i] {
                let gapStart = i
                while i < result.count && !result[i] {
                    i += 1
                }
                let gapLen = i - gapStart
                let hasSpeechBefore = gapStart > 0 && result[gapStart - 1]
                let hasSpeechAfter = i < result.count && result[i]
                if hasSpeechBefore && hasSpeechAfter && gapLen <= maxGapFrames {
                    for k in gapStart..<i {
                        result[k] = true
                    }
                }
            } else {
                i += 1
            }
        }
        return result
    }

    /// 扫描连续静默区间，仅当持续 >= `minimumHesitationSilenceSeconds`（1.2 秒）时生成 `OralHesitationMarker`。
    func extractHesitationMarkers(
        speechMask: [Bool],
        frameDurationSeconds: Double,
        configuration: WaveformAnalysisConfiguration
    ) -> [OralHesitationMarker] {
        var markers: [OralHesitationMarker] = []
        let hasAnySpeech = speechMask.contains(true)
        let firstSpeechIdx = speechMask.firstIndex(of: true) ?? speechMask.count

        var i = 0
        while i < speechMask.count {
            if !speechMask[i] {
                let startIdx = i
                while i < speechMask.count && !speechMask[i] {
                    i += 1
                }
                let endIdx = i
                let startSecond = Double(startIdx) * frameDurationSeconds
                let rawDuration = Double(endIdx - startIdx) * frameDurationSeconds

                // 录音末尾彻底讲完结束后的尾部静默（超过最后发声点之后且未再开口）不作为中途卡顿计入，除非全片几乎未发言
                let isTrailingPostSpeechSilence = hasAnySpeech && endIdx == speechMask.count && startIdx > firstSpeechIdx
                if isTrailingPostSpeechSilence && rawDuration < 4.5 {
                    continue
                }

                // 开场麦克风准备期忽略 < 1.8s；其余语音中段严格按 >= 1.2s 判定
                let isInitialSilence = startIdx == 0
                let effectiveThreshold: Double = isInitialSilence
                    ? max(configuration.minimumHesitationSilenceSeconds + 0.6, configuration.initialWarmupGraceSeconds + 1.4)
                    : configuration.minimumHesitationSilenceSeconds

                if rawDuration >= effectiveThreshold {
                    let reason = classifyHesitationReason(
                        secondOffset: startSecond,
                        durationSeconds: rawDuration,
                        isInitialSilence: isInitialSilence
                    )
                    markers.append(OralHesitationMarker(
                        secondOffset: startSecond,
                        durationSeconds: rawDuration,
                        reasonLabel: reason
                    ))
                }
            } else {
                i += 1
            }
        }
        return markers
    }

    func classifyHesitationReason(
        secondOffset: Double,
        durationSeconds: Double,
        isInitialSilence: Bool
    ) -> String {
        if isInitialSilence || secondOffset < 3.0 {
            return "冒頭の言い出しの詰まり"
        }
        if durationSeconds >= 4.0 {
            return "長時間の停滞（前提・因果の再整理）"
        }
        if durationSeconds >= 2.2 {
            return "構成の組み立て・言い淀み"
        }
        return "説明の詰まり・言い淀み"
    }

    /// 将高密度能量帧分箱重采样到固定数量 UI 柱状高度（采用 70% 均方根 + 30% 峰值混合以保留节奏轮廓）。
    func resampleToVisualBins(_ frames: [Double], targetCount: Int) -> [Double] {
        guard !frames.isEmpty, targetCount > 0 else { return [] }
        if frames.count == targetCount {
            return frames.map { max(0.05, $0) }
        }
        var bins: [Double] = []
        bins.reserveCapacity(targetCount)

        for binIdx in 0..<targetCount {
            let startFrac = Double(binIdx) / Double(targetCount)
            let endFrac = Double(binIdx + 1) / Double(targetCount)
            let startIndex = min(frames.count - 1, Int(floor(startFrac * Double(frames.count))))
            let endIndex = min(frames.count, max(startIndex + 1, Int(ceil(endFrac * Double(frames.count)))))

            var sumSq: Double = 0
            var peak: Double = 0
            for j in startIndex..<endIndex {
                let v = frames[j]
                sumSq += v * v
                if v > peak { peak = v }
            }
            let rms = sqrt(sumSq / Double(max(1, endIndex - startIndex)))
            let blended = 0.68 * rms + 0.32 * peak
            bins.append(min(1.0, max(0.05, blended)))
        }
        return bins
    }

    func computeProsodicStabilityScore(speechMagnitudes: [Double]) -> Double {
        guard speechMagnitudes.count >= 3 else { return speechMagnitudes.isEmpty ? 0.0 : 65.0 }
        let mean = speechMagnitudes.reduce(0, +) / Double(speechMagnitudes.count)
        guard mean > 0.01 else { return 30.0 }
        let variance = speechMagnitudes.reduce(0) { acc, val in
            let diff = val - mean
            return acc + diff * diff
        } / Double(speechMagnitudes.count)
        let cv = sqrt(variance) / mean
        // 日语自然抑扬顿挫变异系数通常在 0.20 ~ 0.45；过小单调棒读，过大则断断续续
        if cv >= 0.18 && cv <= 0.46 {
            return 92.0
        } else if cv < 0.18 {
            return max(62.0, 92.0 - (0.18 - cv) * 140.0)
        } else {
            return max(35.0, 92.0 - (cv - 0.46) * 110.0)
        }
    }

    func computeOverallFluencyScore(
        durationSeconds: Double,
        activeRatio: Double,
        hesitations: [OralHesitationMarker],
        moraePerMinute: Double?,
        fillerCount: Int,
        prosodicStability: Double
    ) -> Double {
        guard durationSeconds > 0.5 else { return 0.0 }

        var score = 100.0

        // 1. 有声占比惩罚（优秀演讲有效发声占 62% ~ 88%）
        if activeRatio < 0.50 {
            score -= min(35.0, (0.50 - activeRatio) * 85.0)
        }

        // 2. 1.2s+ 卡顿停顿次数与总停顿时长惩罚
        let totalHesitationSec = hesitations.reduce(0.0) { $0 + $1.durationSeconds }
        score -= Double(hesitations.count) * 7.5
        score -= max(0.0, totalHesitationSec - 1.2) * 2.5

        // 3. 语速偏离日语最佳讲解节奏（280 ~ 360 モーラ/分）的惩罚
        if let mpm = moraePerMinute, mpm > 0 {
            if mpm < SpeechRateBand.optimalLowerBound {
                score -= min(22.0, (SpeechRateBand.optimalLowerBound - mpm) * 0.14)
            } else if mpm > SpeechRateBand.optimalUpperBound {
                score -= min(18.0, (mpm - SpeechRateBand.optimalUpperBound) * 0.11)
            }
        }

        // 4. 口癖罚分
        score -= min(20.0, Double(fillerCount) * 3.5)

        // 5. 微调声学抑扬稳定性
        let stabilityWeight = (prosodicStability - 75.0) * 0.15
        score += stabilityWeight

        return min(100.0, max(0.0, score))
    }
}
