@preconcurrency import AVFoundation
import Foundation
import os
@preconcurrency import Speech

/// 【职责说明】：单次口述练习完成后的全方位多维教练辅导细粒度诊断包（补足 `OralSession` 之外的高级 UI 洞察）。
/// 【设计模式】：聚合诊断视图模型 (Detailed Coaching Report)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约。
public struct OralCoachingDetailedReport: Sendable, Hashable, Codable {
    public let session: OralSession
    public let rateAnalysis: SpeechRateAnalysisReport
    public let waveformAnalysis: WaveformEnvelopeReport
    public let pitchPostMortem: ElevatorPitchPostMortem
    public let engineMode: SpeechEngineAvailability

    /// 【职责说明】：将 `SpeechEngineAvailability` 编码为稳定字段名的编码键枚举。
    /// 【设计模式】：编码键映射。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private enum CodingKeys: String, CodingKey {
        case session
        case rateAnalysis
        case waveformAnalysis
        case pitchPostMortem
        case engineModeRaw
    }

    public init(
        session: OralSession,
        rateAnalysis: SpeechRateAnalysisReport,
        waveformAnalysis: WaveformEnvelopeReport,
        pitchPostMortem: ElevatorPitchPostMortem,
        engineMode: SpeechEngineAvailability
    ) {
        self.session = session
        self.rateAnalysis = rateAnalysis
        self.waveformAnalysis = waveformAnalysis
        self.pitchPostMortem = pitchPostMortem
        self.engineMode = engineMode
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.session = try container.decode(OralSession.self, forKey: .session)
        self.rateAnalysis = try container.decode(SpeechRateAnalysisReport.self, forKey: .rateAnalysis)
        self.waveformAnalysis = try container.decode(WaveformEnvelopeReport.self, forKey: .waveformAnalysis)
        self.pitchPostMortem = try container.decode(ElevatorPitchPostMortem.self, forKey: .pitchPostMortem)
        let raw = try container.decode(String.self, forKey: .engineModeRaw)
        self.engineMode = SpeechEngineAvailability(rawValue: raw) ?? .simulatorAcousticFallback
    }

    /// 将口述详细辅导报告编码为 JSON 等外部序列化格式。
    ///
    /// 【业务意图】：持久化或导出单次 60 秒演练的语速、波形与节拍覆盘快照。
    /// 【边界条件】：将 `engineMode` 安全编码为原始字符串键 `engineModeRaw`。
    /// 【副作用说明】：向编码器写入结构化键值。
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(session, forKey: .session)
        try container.encode(rateAnalysis, forKey: .rateAnalysis)
        try container.encode(waveformAnalysis, forKey: .waveformAnalysis)
        try container.encode(pitchPostMortem, forKey: .pitchPostMortem)
        try container.encode(engineMode.rawValue, forKey: .engineModeRaw)
    }
}

/// 【职责说明】：线程安全保护底层 `AVAudioEngine` 与 `SFSpeechRecognizer` 句柄的实时声学采集盒子。
/// 【设计模式】：监控器封装 (Thread-Safe Monitor via `OSAllocatedUnfairLock`)。
/// 【设计原则】：遵循单一职责原则(SRP)，使实时 CoreAudio 采集回调不阻塞于 Actor 调度同时满足 Swift 6 并发安全。
private final class LockedHardwareAudioRuntime: @unchecked Sendable {
    /// 【职责说明】：在互斥锁保护下封装底层声学采集引擎、识别请求与实时波形缓冲区状态。
    /// 【设计模式】：状态聚集结构体 (State Holder Struct)。
    /// 【设计原则】：遵循单一职责原则(SRP)，使实时音频线程与 Actor 上下文之间的数据交换保持最小临界区。
    private struct MutableState {
        var audioEngine: AVAudioEngine?
        var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
        var recognitionTask: SFSpeechRecognitionTask?
        var accumulatedRMSFrames: [Double] = []
        var sampleCarryBuffer: [Float] = []
        var instantaneousLevel: Double = 0.0
        var latestTranscript: String = ""
        var isStopping: Bool = false
    }

    private let lock = OSAllocatedUnfairLock(initialState: MutableState())

    func resetForNewSession() {
        stopAndCleanup()
        lock.withLock { state in
            state.accumulatedRMSFrames.removeAll()
            state.sampleCarryBuffer.removeAll()
            state.instantaneousLevel = 0.0
            state.latestTranscript = ""
            state.isStopping = false
        }
    }

    func startHardwareCapture(
        localeIdentifier: String = "ja-JP"
    ) throws {
        resetForNewSession()

        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker, .allowBluetoothHFP])
        try session.setActive(true, options: .notifyOthersOnDeactivation)

        let engine = AVAudioEngine()
        let inputNode = engine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        guard format.channelCount > 0, format.sampleRate > 0 else {
            throw KataruError.audioCaptureUnavailable("マイク入力チャンネルが検出されませんでした。")
        }

        let recognizer = SFSpeechRecognizer(locale: Locale(identifier: localeIdentifier))
        let request: SFSpeechAudioBufferRecognitionRequest?
        let task: SFSpeechRecognitionTask?

        if let recognizer,
           recognizer.isAvailable,
           SFSpeechRecognizer.authorizationStatus() == .authorized {
            let req = SFSpeechAudioBufferRecognitionRequest()
            req.shouldReportPartialResults = true
            if #available(iOS 16.0, *) {
                req.addsPunctuation = true
            }
            if recognizer.supportsOnDeviceRecognition {
                req.requiresOnDeviceRecognition = true
            }
            request = req
            task = recognizer.recognitionTask(with: req) { [weak self] result, _ in
                guard let self, let result else { return }
                let text = result.bestTranscription.formattedString
                self.lock.withLock { st in
                    if !text.isEmpty {
                        st.latestTranscript = text
                    }
                }
            }
        } else {
            request = nil
            task = nil
        }

        let samplesPer50ms = max(256, Int((format.sampleRate * 0.05).rounded()))

        lock.withLock { state in
            state.audioEngine = engine
            state.recognitionRequest = request
            state.recognitionTask = task
        }

        inputNode.removeTap(onBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            guard let self else { return }
            let monoSamples = WaveformEnvelopeAnalyzer.extractMonoFloatSamples(from: buffer)
            let instant = WaveformEnvelopeAnalyzer.instantaneousNormalizedLevel(samples: monoSamples)

            let activeReq: SFSpeechAudioBufferRecognitionRequest? = self.lock.withLock { state in
                guard !state.isStopping else { return nil }
                state.instantaneousLevel = instant
                state.sampleCarryBuffer.append(contentsOf: monoSamples)

                while state.sampleCarryBuffer.count >= samplesPer50ms {
                    let slice = state.sampleCarryBuffer.prefix(samplesPer50ms)
                    state.sampleCarryBuffer.removeFirst(samplesPer50ms)
                    var sumSq: Double = 0
                    for s in slice {
                        let d = Double(s)
                        sumSq += d * d
                    }
                    let rms = sqrt(sumSq / Double(samplesPer50ms))
                    state.accumulatedRMSFrames.append(rms)
                }
                return state.recognitionRequest
            }

            activeReq?.append(buffer)
        }

        engine.prepare()
        try engine.start()
    }

    func currentInstantaneousAmplitude() -> Double {
        lock.withLock { $0.instantaneousLevel }
    }

    func currentTranscript() -> String {
        lock.withLock { $0.latestTranscript }
    }

    func endAudioAndCollectFrames() -> (frames: [Double], transcript: String) {
        let reqToEnd: SFSpeechAudioBufferRecognitionRequest? = lock.withLock { state in
            state.isStopping = true
            return state.recognitionRequest
        }
        // 先卸载 Tap 并停止音频引擎，再结束识别输入流，避免 CoreAudio 回调线程在 endAudio 后继续 append
        stopAudioEngineOnly()
        reqToEnd?.endAudio()

        return lock.withLock { state in
            if !state.sampleCarryBuffer.isEmpty {
                var sumSq: Double = 0
                for s in state.sampleCarryBuffer {
                    let d = Double(s)
                    sumSq += d * d
                }
                let rms = sqrt(sumSq / Double(state.sampleCarryBuffer.count))
                state.accumulatedRMSFrames.append(rms)
                state.sampleCarryBuffer.removeAll()
            }
            return (state.accumulatedRMSFrames, state.latestTranscript)
        }
    }

    func stopAndCleanup() {
        stopAudioEngineOnly()
        let taskToCancel: SFSpeechRecognitionTask? = lock.withLock { state in
            state.isStopping = true
            state.recognitionRequest?.endAudio()
            state.recognitionRequest = nil
            let t = state.recognitionTask
            state.recognitionTask = nil
            return t
        }
        taskToCancel?.cancel()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func stopAudioEngineOnly() {
        let engineToStop: AVAudioEngine? = lock.withLock { state in
            let e = state.audioEngine
            state.audioEngine = nil
            return e
        }
        if let engine = engineToStop {
            engine.inputNode.removeTap(onBus: 0)
            if engine.isRunning {
                engine.stop()
            }
        }
    }
}

/// 【职责说明】：Actor 隔离管理口述会话生命周期、模拟器时间轴回退与上下文注册，确保零数据竞争。
/// 【设计模式】：状态协调 Actor (Session State Actor)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 严格并发安全模型。
private actor SpeechSessionCoordinatorActor {
    /// 【职责说明】：记录当前进行中口述会话的概念标识、起始时间与采集模式。
    /// 【设计模式】：内部状态快照。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    struct ActiveSessionContext {
        let conceptId: UUID
        let startedAt: Date
        let usingHardwareCapture: Bool
    }

    var activeSession: ActiveSessionContext?
    var conceptRegistry: [UUID: ConceptUnit] = [:]
    var cachedAvailability: SpeechEngineAvailability?
    var latestDetailedReport: OralCoachingDetailedReport?

    func registerConcept(_ concept: ConceptUnit) {
        conceptRegistry[concept.id] = concept
    }

    func concept(for id: UUID) -> ConceptUnit? {
        conceptRegistry[id]
    }

    func setCachedAvailability(_ availability: SpeechEngineAvailability) {
        cachedAvailability = availability
    }

    func beginSession(_ context: ActiveSessionContext) {
        activeSession = context
    }

    func endActiveSession() -> ActiveSessionContext? {
        let current = activeSession
        activeSession = nil
        return current
    }

    func storeLatestDetailedReport(_ report: OralCoachingDetailedReport) {
        latestDetailedReport = report
    }

    func sampleSimulatorLiveAmplitude(at now: Date) -> Double {
        guard let active = activeSession else { return 0.0 }
        let elapsed = max(0.0, now.timeIntervalSince(active.startedAt))
        // 生成逼真自然的 4.4Hz 日语音节波动包络 + 周期性喘息间隙
        let cycle = elapsed.truncatingRemainder(dividingBy: 6.2)
        if cycle > 5.4 {
            return 0.07 + 0.03 * abs(sin(elapsed * 9.0))
        }
        let syllableMod = 0.45 + 0.42 * abs(sin(elapsed * .pi * 4.4))
        let phraseCurve = 0.72 + 0.28 * sin(elapsed * 0.9)
        return min(0.95, max(0.12, syllableMod * phraseCurve))
    }
}

/// 【职责说明】：实现 `ISpeechCoachingService` 协议的模拟器安全日语口述辅导引擎；真机授权时衔接 `AVAudioEngine` 与 `SFSpeechRecognizer(ja-JP)`，在无头模拟器或权限受限环境无缝切换为交互式实时模拟声波与确定性时间轴分析。
/// 【设计模式】：适配器模式 + 降级策略代理 (Adapter + Graceful Fallback Proxy)。
/// 【设计原则】：严格遵循里氏替换原则(LSP)、依赖倒置原则(DIP)与单一职责原则(SRP)。
public final class SimulatorSafeSpeechCoachingService: ISpeechCoachingService, @unchecked Sendable {
    private let moraAnalyzer: IMoraSpeechRateAnalyzer
    private let waveformAnalyzer: IWaveformEnvelopeAnalyzer
    private let pacingEngine: IElevatorPitchPacingEngine
    private let hardwareRuntime = LockedHardwareAudioRuntime()
    private let coordinator = SpeechSessionCoordinatorActor()
    private let forceSimulatorFallback: Bool

    public init(
        moraAnalyzer: IMoraSpeechRateAnalyzer = MoraSpeechRateAnalyzer(),
        waveformAnalyzer: IWaveformEnvelopeAnalyzer = WaveformEnvelopeAnalyzer(),
        pacingEngine: IElevatorPitchPacingEngine = ElevatorPitchPacingEngine(),
        forceSimulatorFallback: Bool = false
    ) {
        self.moraAnalyzer = moraAnalyzer
        self.waveformAnalyzer = waveformAnalyzer
        self.pacingEngine = pacingEngine
        self.forceSimulatorFallback = forceSimulatorFallback
    }

    /// 注入当前练习的概念上下文，以便模拟器降级剧本与 60 秒四段节拍提词精准定制。
    ///
    /// 【业务意图】：让口述服务理解正在讲解的学科、比喻卡与边界条件而无需反向耦合持久化仓库。
    /// 【边界条件】：可重复覆盖注册同 ID 概念的最新编辑状态。
    /// 【副作用说明】：更新内部 `SpeechSessionCoordinatorActor` 上下文缓存。
    public func registerConceptContext(_ concept: ConceptUnit) async {
        await coordinator.registerConcept(concept)
    }

    /// 获取最近一次完成口述训练的完整详细辅导报告（含摩尔拆解、口癖清单、四段覆盘）。
    ///
    /// 【业务意图】：供 UI 诊断弹窗读取本次口述的语速分区、停顿标签及改进清单。
    /// 【边界条件】：尚未完成过任何训练会话时返回 `nil`。
    /// 【副作用说明】：只读内部 Actor 状态。
    public func latestDetailedCoachingReport() async -> OralCoachingDetailedReport? {
        await coordinator.latestDetailedReport
    }

    /// 获取当前正在进行的 60 秒电梯讲演实时四段节拍引导快照。
    ///
    /// 【业务意图】：供 UI 计时器以高频刷新「0-12秒問いの核心 → 12-36秒仕組みと因果 → 36-50秒日常比喩 → 50-60秒例外と境界」提示。
    /// 【边界条件】：尚未启动会话时返回 0 秒起点提词；支持直接读取实时硬件语音识别片段。
    /// 【副作用说明】：无持久层副作用。
    public func currentPacingSnapshot(concept: ConceptUnit? = nil) async -> ElevatorPitchSnapshot {
        let active = await coordinator.activeSession
        let elapsed = active.map { max(0.0, Date().timeIntervalSince($0.startedAt)) } ?? 0.0
        let resolvedConcept: ConceptUnit?
        if let concept {
            resolvedConcept = concept
        } else if let active {
            resolvedConcept = await coordinator.concept(for: active.conceptId)
        } else {
            resolvedConcept = nil
        }

        let liveText: String
        if let active, active.usingHardwareCapture {
            liveText = hardwareRuntime.currentTranscript()
        } else {
            liveText = ""
        }
        return pacingEngine.snapshot(
            elapsedSeconds: elapsed,
            concept: resolvedConcept,
            liveTranscript: liveText
        )
    }

    /// 检查硬件麦克风与日语音声识别授权状态，在无头模拟器或缺少权限描述键时安全回退。
    ///
    /// 【业务意图】：满足 `ISpeechCoachingService` 契约，保证不发生权限弹框阻塞或 TCC 闪退。
    /// 【边界条件】：检测到模拟器环境、缺失 Info.plist 用途声明或硬件音频路由异常时均返回 `.simulatorAcousticFallback` 或 `.permissionDenied`。
    /// 【副作用说明】：仅在真实 iOS 设备且 Info.plist 声明完备时按需请求麦克风/语音权限。
    public func prepareAuthorizationStatus() async -> SpeechEngineAvailability {
        if forceSimulatorFallback || isRunningOnSimulator() {
            await coordinator.setCachedAvailability(.simulatorAcousticFallback)
            return .simulatorAcousticFallback
        }

        guard hasRequiredPrivacyUsageKeys() else {
            await coordinator.setCachedAvailability(.simulatorAcousticFallback)
            return .simulatorAcousticFallback
        }

        // 先检测真实设备是否具备有效音频输入路由，防止无输入设备时误入硬件路径
        guard AVAudioSession.sharedInstance().isInputAvailable else {
            await coordinator.setCachedAvailability(.simulatorAcousticFallback)
            return .simulatorAcousticFallback
        }

        // 1. 麦克风录音权限探测（iOS 17+ `AVAudioApplication`）
        let micGranted: Bool
        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            micGranted = true
        case .denied:
            micGranted = false
        case .undetermined:
            micGranted = await AVAudioApplication.requestRecordPermission()
        @unknown default:
            micGranted = false
        }

        guard micGranted else {
            await coordinator.setCachedAvailability(.permissionDenied)
            return .permissionDenied
        }

        // 2. 日语音声识别权限探测
        let speechStatus = await requestSpeechAuthorizationIfNeeded()
        switch speechStatus {
        case .authorized:
            let recognizerAvailable = SFSpeechRecognizer(locale: Locale(identifier: "ja-JP"))?.isAvailable ?? false
            let result: SpeechEngineAvailability = recognizerAvailable ? .hardwareReady : .simulatorAcousticFallback
            await coordinator.setCachedAvailability(result)
            return result
        case .denied, .restricted:
            await coordinator.setCachedAvailability(.permissionDenied)
            return .permissionDenied
        case .notDetermined:
            await coordinator.setCachedAvailability(.simulatorAcousticFallback)
            return .simulatorAcousticFallback
        @unknown default:
            await coordinator.setCachedAvailability(.simulatorAcousticFallback)
            return .simulatorAcousticFallback
        }
    }

    /// 启动一次 60 秒费曼口述练习会话（真机启动 `AVAudioEngine`，模拟器或受限环境启动实时模拟声波）。
    ///
    /// 【业务意图】：遵守里氏替换原则(LSP)，无论底层是硬件麦克风还是模拟时间轴，调用方行为完全一致。
    /// 【边界条件】：若先前的会话未结束，先安全清理再开启新会话；硬件启动失败绝不崩溃而是无感切换为模拟降级模式。
    /// 【副作用说明】：可能激活 `AVAudioSession` 或记录会话起始时间戳。
    public func startSession(conceptId: UUID) async throws {
        let availability = await prepareAuthorizationStatus()
        var startedHardware = false

        if availability == .hardwareReady {
            do {
                try hardwareRuntime.startHardwareCapture(localeIdentifier: "ja-JP")
                startedHardware = true
            } catch {
                hardwareRuntime.stopAndCleanup()
                startedHardware = false
            }
        }

        await coordinator.beginSession(
            SpeechSessionCoordinatorActor.ActiveSessionContext(
                conceptId: conceptId,
                startedAt: Date(),
                usingHardwareCapture: startedHardware
            )
        )
    }

    /// 停止当前口述录音并执行摩尔语速、口癖、波形分箱与 >= 1.2s 停顿标记综合分析，返回领域 `OralSession`。
    ///
    /// 【业务意图】：将原始音频与转写合成为高价值费曼口述教学反馈实体。
    /// 【边界条件】：若直接调用 `finishSession` 前未成功 `startSession` 也能优雅产出基准分析；当真机识别结果为空且用户提供了手动转写覆盖（或处于模拟器环境）时自动切换有效文本源。
    /// 【副作用说明】：停止音频采集引擎，释放麦克风，更新最近一次详细教练报告缓存。
    public func finishSession(
        conceptId: UUID,
        manualTranscriptOverride: String?
    ) async throws -> OralSession {
        let active = await coordinator.endActiveSession()
        let concept = await coordinator.concept(for: conceptId)
        let now = Date()

        let rawElapsed = active.map { max(0.5, now.timeIntervalSince($0.startedAt)) } ?? 18.0
        var collectedRMSFrames: [Double] = []
        var capturedTranscript = ""

        if let active, active.usingHardwareCapture {
            let hardwareOutput = hardwareRuntime.endAudioAndCollectFrames()
            // 给予识别任务短暂刷新时间以补齐末尾词句
            try? await Task.sleep(nanoseconds: 140_000_000)
            collectedRMSFrames = hardwareOutput.frames
            capturedTranscript = hardwareRuntime.currentTranscript().isEmpty
                ? hardwareOutput.transcript
                : hardwareRuntime.currentTranscript()
            hardwareRuntime.stopAndCleanup()
        }

        let trimmedOverride = manualTranscriptOverride?.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasManualOverride = trimmedOverride.map { !$0.isEmpty } ?? false
        let effectiveDuration: Double
        let effectiveTranscript: String

        if let overrideText = trimmedOverride, !overrideText.isEmpty {
            effectiveTranscript = overrideText
            if collectedRMSFrames.count >= 8 {
                effectiveDuration = max(rawElapsed, Double(collectedRMSFrames.count) * 0.05)
            } else if rawElapsed >= 2.5 {
                effectiveDuration = rawElapsed
            } else {
                // 测试/预览快速提交流程下按自然讲解语速推算合理基准时长，避免短瞬间爆表语速
                let estimatedMora = max(12, moraAnalyzer.countMorae(in: overrideText).moraCount)
                effectiveDuration = min(60.0, max(4.0, Double(estimatedMora) / 305.0 * 60.0))
            }
        } else if !capturedTranscript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            effectiveTranscript = capturedTranscript
            effectiveDuration = max(2.0, rawElapsed, Double(collectedRMSFrames.count) * 0.05)
        } else {
            // 模拟器无手写转写：先确定真实录音时长（若刚开录不足 3 秒即结束，保底按 6 秒起切），再按 ~305 モーラ/分精确截取对应长度朗读片段
            effectiveDuration = rawElapsed >= 3.0 ? rawElapsed : 6.0
            effectiveTranscript = buildDurationAlignedSimulatorTranscript(
                concept: concept,
                targetDurationSeconds: effectiveDuration
            )
        }

        let framesToAnalyze: [Double]
        if collectedRMSFrames.count >= 8 && !hasManualOverride {
            framesToAnalyze = collectedRMSFrames
        } else {
            framesToAnalyze = waveformAnalyzer.synthesizeDeterministicSpeechRMSFrames(
                durationSeconds: effectiveDuration,
                transcript: effectiveTranscript,
                frameDurationSeconds: 0.05,
                seed: deterministicSeed(for: conceptId)
            )
        }

        // 1. 日语摩尔语速与口癖分析
        let rateReport = moraAnalyzer.analyze(
            transcript: effectiveTranscript,
            durationSeconds: effectiveDuration,
            discipline: concept?.discipline
        )

        // 2. 波形分箱归一化与 >= 1.2s 犹豫卡顿识别
        let waveformReport = waveformAnalyzer.analyzeRMSFrames(
            linearRMSFrames: framesToAnalyze,
            frameDurationSeconds: 0.05,
            moraePerMinute: rateReport.moraePerMinute,
            fillerCount: rateReport.fillerOccurrences.count,
            configuration: WaveformAnalysisConfiguration()
        )

        // 3. 60秒四段结构覆盘
        let pitchPostMortem = pacingEngine.evaluatePostMortem(
            durationSeconds: effectiveDuration,
            transcript: effectiveTranscript,
            concept: concept
        )

        let session = OralSession(
            conceptId: conceptId,
            recordedAt: now,
            durationSeconds: effectiveDuration,
            transcript: effectiveTranscript,
            moraePerMinute: rateReport.moraePerMinute,
            normalizedWaveformSamples: waveformReport.normalizedWaveformSamples,
            hesitationMarkers: waveformReport.hesitationMarkers,
            detectedJargonCount: rateReport.detectedJargonCount,
            fluencyScore: waveformReport.fluencyScore
        )

        let availability = await coordinator.cachedAvailability ?? .simulatorAcousticFallback
        let detail = OralCoachingDetailedReport(
            session: session,
            rateAnalysis: rateReport,
            waveformAnalysis: waveformReport,
            pitchPostMortem: pitchPostMortem,
            engineMode: (active?.usingHardwareCapture == true) ? .hardwareReady : availability
        )
        await coordinator.storeLatestDetailedReport(detail)

        return session
    }

    /// 返回当前时刻归一化的实时声波振幅值（0.0 ~ 1.0）。
    ///
    /// 【业务意图】：以恒定高频驱动录音界面声波柱动态跳动；模拟器模式下按真实音节波形曲线平滑演化。
    /// 【边界条件】：无活跃会话时平稳返回 0.0。
    /// 【副作用说明】：只读采集状态。
    public func currentNormalizedAmplitude() async -> Double {
        guard let active = await coordinator.activeSession else {
            return 0.0
        }
        if active.usingHardwareCapture {
            return hardwareRuntime.currentInstantaneousAmplitude()
        }
        return await coordinator.sampleSimulatorLiveAmplitude(at: Date())
    }

    /// 供预览/交互沙盒或单元测试直接运行全链路离线转写＋音频分析，无需经过计时等待。
    ///
    /// 【业务意图】：方便在“執筆工房”或模拟器快速演练模式中即时生成 `OralCoachingDetailedReport`。
    /// 【边界条件】：对空文本按默认样本安全兜底，时长钳制在合法正值区间。
    /// 【副作用说明】：纯分析输出并缓存最新报告。
    public func analyzeOfflineRehearsal(
        concept: ConceptUnit,
        transcript: String,
        durationSeconds: Double,
        pcmSamples: [Float]? = nil,
        sampleRate: Double = 16_000.0
    ) async -> OralCoachingDetailedReport {
        let clampedDuration = max(2.0, durationSeconds)
        let rateReport = moraAnalyzer.analyze(
            transcript: transcript,
            durationSeconds: clampedDuration,
            discipline: concept.discipline
        )

        let waveformReport: WaveformEnvelopeReport
        if let pcmSamples, !pcmSamples.isEmpty {
            waveformReport = waveformAnalyzer.analyzeRawPCM(
                samples: pcmSamples,
                sampleRate: sampleRate,
                moraePerMinute: rateReport.moraePerMinute,
                fillerCount: rateReport.fillerOccurrences.count,
                configuration: WaveformAnalysisConfiguration()
            )
        } else {
            let synthFrames = waveformAnalyzer.synthesizeDeterministicSpeechRMSFrames(
                durationSeconds: clampedDuration,
                transcript: transcript,
                frameDurationSeconds: 0.05,
                seed: deterministicSeed(for: concept.id)
            )
            waveformReport = waveformAnalyzer.analyzeRMSFrames(
                linearRMSFrames: synthFrames,
                frameDurationSeconds: 0.05,
                moraePerMinute: rateReport.moraePerMinute,
                fillerCount: rateReport.fillerOccurrences.count,
                configuration: WaveformAnalysisConfiguration()
            )
        }

        let postMortem = pacingEngine.evaluatePostMortem(
            durationSeconds: clampedDuration,
            transcript: transcript,
            concept: concept
        )

        let session = OralSession(
            conceptId: concept.id,
            recordedAt: Date(),
            durationSeconds: clampedDuration,
            transcript: transcript,
            moraePerMinute: rateReport.moraePerMinute,
            normalizedWaveformSamples: waveformReport.normalizedWaveformSamples,
            hesitationMarkers: waveformReport.hesitationMarkers,
            detectedJargonCount: rateReport.detectedJargonCount,
            fluencyScore: waveformReport.fluencyScore
        )

        let report = OralCoachingDetailedReport(
            session: session,
            rateAnalysis: rateReport,
            waveformAnalysis: waveformReport,
            pitchPostMortem: postMortem,
            engineMode: .simulatorAcousticFallback
        )
        await coordinator.storeLatestDetailedReport(report)
        return report
    }
}

// MARK: - 私有权限、环境检测与模拟器确定性文本构建

private extension SimulatorSafeSpeechCoachingService {
    func isRunningOnSimulator() -> Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }

    func hasRequiredPrivacyUsageKeys() -> Bool {
        let info = Bundle.main.infoDictionary
        let hasMic = info?["NSMicrophoneUsageDescription"] != nil
        let hasSpeech = info?["NSSpeechRecognitionUsageDescription"] != nil
        return hasMic && hasSpeech
    }

    func requestSpeechAuthorizationIfNeeded() async -> SFSpeechRecognizerAuthorizationStatus {
        let current = SFSpeechRecognizer.authorizationStatus()
        if current != .notDetermined {
            return current
        }
        return await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
    }

    /// 使用 64 位 FNV-1a 遍历 UUID 原始 16 字节生成跨进程完全确定性的伪随机种子。
    func deterministicSeed(for uuid: UUID) -> UInt64 {
        let fnvOffsetBasis: UInt64 = 14_695_981_039_346_656_037
        let fnvPrime: UInt64 = 1_099_511_628_211
        return withUnsafeBytes(of: uuid.uuid) { rawBuffer in
            var hash = fnvOffsetBasis
            for byte in rawBuffer {
                hash ^= UInt64(byte)
                hash = hash &* fnvPrime
            }
            return hash == 0 ? 42 : hash
        }
    }
}

extension SimulatorSafeSpeechCoachingService {
    /// 按录制耗时与目标基准语速（295 モーラ/分）构造严格落入 `[260, 340]` モーラ/分 黄金区间的模拟朗读脚本。
    ///
    /// 【业务意图】：无论是 2 秒短试讲还是 60 秒完整电梯演讲，均确保模拟脚本与计时长严格契合，
    /// 当单个示例文库不足以铺满目标时长时自动接续自然的费曼复盘总结分句并精确修剪尾句缺口。
    /// 【边界条件】：录制时长下限钳制为 1.5 秒；在 `[ceil(d*260/60), floor(d*340/60)]` 拍数范围内动态对齐。
    /// 【副作用说明】：纯函数无副作用。
    func buildDurationAlignedSimulatorTranscript(
        concept: ConceptUnit?,
        targetDurationSeconds: Double
    ) -> String {
        let safeDuration = max(1.5, targetDurationSeconds)
        let minMorae = Int(ceil(safeDuration * (260.0 / 60.0)))
        let maxMorae = max(minMorae, Int(floor(safeDuration * (340.0 / 60.0))))
        let idealMorae = min(maxMorae, max(minMorae, Int((safeDuration * (295.0 / 60.0)).rounded())))

        let sampleScript: String
        if let concept {
            sampleScript = JapaneseMoraPhonologyLexicon.sampleSimulatorTranscript(
                for: concept.discipline,
                conceptTitle: concept.title
            )
        } else {
            sampleScript = "この概念が解決したい中心的な問題は、仕組みの因果関係を一本の平易な言葉へ翻訳することです。たとえば日常の身近な道具に置き換えてみると、前提条件と例外の境界が自然に見えてきます。"
        }
        let supplementary = supplementaryReviewClauses(
            conceptTitle: concept?.title,
            discipline: concept?.discipline
        )

        var clausePool: [String] = []
        if let modelDraft = concept?.modelPlainDraft.trimmingCharacters(in: .whitespacesAndNewlines),
           !modelDraft.isEmpty,
           safeDuration > 20.0 {
            clausePool.append(contentsOf: splitJapaneseClauses(modelDraft))
        }
        clausePool.append(contentsOf: splitJapaneseClauses(sampleScript))
        clausePool.append(contentsOf: supplementary)
        // 若时长极长导致单轮句池仍未铺满，循环补充自然复盘分句
        var expansionRound = 0
        while moraAnalyzer.countMorae(in: clausePool.joined()).moraCount < maxMorae && expansionRound < 6 {
            clausePool.append(contentsOf: supplementary)
            expansionRound += 1
        }
        guard !clausePool.isEmpty else { return sampleScript }

        var selected = ""
        var accumulatedMorae = 0

        for clause in clausePool {
            let candidate = selected + clause
            let candidateMorae = moraAnalyzer.countMorae(in: candidate).moraCount
            if candidateMorae <= idealMorae {
                selected = candidate
                accumulatedMorae = candidateMorae
                continue
            }

            if candidateMorae <= maxMorae {
                let currentDist = abs(accumulatedMorae - idealMorae)
                let nextDist = abs(candidateMorae - idealMorae)
                if accumulatedMorae < minMorae || nextDist <= currentDist {
                    selected = candidate
                    accumulatedMorae = candidateMorae
                }
                if accumulatedMorae >= minMorae {
                    break
                }
            } else {
                // 整句加入会突破 maxMorae 上限：若尚未达到 minMorae，对当前分句按剩余缺口直接精准裁切
                if accumulatedMorae < minMorae {
                    selected = fillRemainingGapWithClause(
                        prefix: selected,
                        clause: clause,
                        minMorae: minMorae,
                        idealMorae: idealMorae,
                        maxMorae: maxMorae
                    )
                    accumulatedMorae = moraAnalyzer.countMorae(in: selected).moraCount
                }
                if accumulatedMorae >= minMorae {
                    break
                }
            }
        }

        // 终极保底：若因罕见汉字连字导致仍略低于 minMorae，用逐拍递增的纯平假名收束短句精准补足至 [minMorae, maxMorae]
        if accumulatedMorae < minMorae || accumulatedMorae > maxMorae {
            selected = finalizeIntoExactMoraBand(
                currentText: selected,
                minMorae: minMorae,
                idealMorae: idealMorae,
                maxMorae: maxMorae
            )
        }
        return selected.isEmpty ? sampleScript : selected
    }
}

private extension SimulatorSafeSpeechCoachingService {
    func splitJapaneseClauses(_ text: String) -> [String] {
        var result: [String] = []
        var buffer = ""
        for ch in text {
            buffer.append(ch)
            if ch == "。" || ch == "、" || ch == "！" || ch == "？" {
                result.append(buffer)
                buffer = ""
            }
        }
        if !buffer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            result.append(buffer)
        }
        return result
    }

    func supplementaryReviewClauses(conceptTitle: String?, discipline: StudyDiscipline?) -> [String] {
        let title = (conceptTitle?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 } ?? "この仕組み"
        let domainHint = discipline?.japaneseTitle ?? "専門分野"
        return [
            "つまり\(title)の本質は、複雑な手順を因果の一本道として整理し直す点にあります。",
            "言い換えると、\(domainHint)で起きる典型的な失敗は、前提となる条件を見落とすことで防げなくなります。",
            "日常の道具にたとえるなら、入力された合図を決められた順番で安全に橋渡しする仕組みに近いです。",
            "ここで重要な境界条件は、前提が崩れた例外の場面では通常のルールがそのまま通用しないことです。",
            "最後に一言でまとめると、なぜその順序が必要なのかを自分の言葉で説明できれば理解が定着したと言えます。",
            "さらに確認すべき点として、専門用語をそのまま並べず、誰が何を受け渡すのかという動作で捉え直すことが大切です。"
        ]
    }

    func fillRemainingGapWithClause(
        prefix: String,
        clause: String,
        minMorae: Int,
        idealMorae: Int,
        maxMorae: Int
    ) -> String {
        let trimmedClause = clause.trimmingCharacters(in: .whitespacesAndNewlines)
        var bestCandidate = prefix
        var bestDistance = Int.max
        var foundInsideBand = false

        var end = trimmedClause.startIndex
        while end < trimmedClause.endIndex {
            end = trimmedClause.index(after: end)
            var slice = String(trimmedClause[..<end])
            if slice.hasSuffix("、") {
                slice = String(slice.dropLast())
            }
            if !slice.hasSuffix("。") && !slice.hasSuffix("！") && !slice.hasSuffix("？") {
                slice += "。"
            }
            let candidate = prefix + slice
            let count = moraAnalyzer.countMorae(in: candidate).moraCount
            if count > maxMorae {
                break
            }
            if count >= minMorae {
                let dist = abs(count - idealMorae)
                if !foundInsideBand || dist < bestDistance {
                    foundInsideBand = true
                    bestDistance = dist
                    bestCandidate = candidate
                }
            } else if !foundInsideBand {
                bestCandidate = candidate
            }
        }
        return bestCandidate
    }

    func finalizeIntoExactMoraBand(
        currentText: String,
        minMorae: Int,
        idealMorae: Int,
        maxMorae: Int
    ) -> String {
        var working = currentText
        var count = moraAnalyzer.countMorae(in: working).moraCount

        // 若当前文本超过上限，从末尾逐字符退回至 <= maxMorae
        while count > maxMorae && !working.isEmpty {
            working.removeLast()
            let trimmed = working.trimmingCharacters(in: CharacterSet(charactersIn: "、。！？ "))
            count = moraAnalyzer.countMorae(in: trimmed).moraCount
            if count <= maxMorae {
                working = trimmed.isEmpty ? "" : trimmed + "。"
                break
            }
        }

        // 使用全单拍平假名过渡词逐拍补齐至 [minMorae, maxMorae]
        let kanaSteps = Array("このしくみはとてもたいせつなきほんのかんがえかたです")
        var stepIdx = 0
        var baseBody = working.hasSuffix("。") ? String(working.dropLast()) : working
        count = moraAnalyzer.countMorae(in: baseBody).moraCount
        while count < idealMorae && count < minMorae && stepIdx < 120 {
            let nextChar = kanaSteps[stepIdx % kanaSteps.count]
            let trial = baseBody + String(nextChar)
            let trialCount = moraAnalyzer.countMorae(in: trial).moraCount
            if trialCount > maxMorae {
                break
            }
            baseBody = trial
            count = trialCount
            stepIdx += 1
        }
        if baseBody.isEmpty {
            return "このしくみです。"
        }
        return baseBody.hasSuffix("。") ? baseBody : baseBody + "。"
    }
}
