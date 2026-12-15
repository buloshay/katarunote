import CoreHaptics
import Foundation
import UIKit

/// 【职责说明】：定义应用内五种核心触觉反馈波形事件类型。
/// 【设计模式】：策略键枚举 (Strategy Identifier)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum HapticSignatureKind: String, Sendable, CaseIterable {
    /// 图谱节点吸附、连线锚点对齐：清脆机械棘爪感。
    case nodeSnap
    /// 费曼五阶段（S1→S5）推进：两段式上扬通透确认感。
    case stageAdvance
    /// 三眼照妖镜漏洞警示（用語逃げ・因果断層）：双脉冲轻叩提醒。
    case gapAlert
    /// 达成 L3 达人印章落印：先蓄压沉降后朱印落纸的复合厚重触感。
    case masterySeal
    /// 分段切换、标签展开、按钮轻触：极微细阻尼轻点。
    case softSelection
}

/// 【职责说明】：抽象触觉波形生成策略，为不同语义动作构建 `CHHapticPattern` 事件序列。
/// 【设计模式】：策略模式 (Strategy)。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public protocol HapticWaveformStrategy: Sendable {
    /// 对应的触觉事件语义标识。
    var signatureKind: HapticSignatureKind { get }

    /// 构建用于 CoreHaptics 播放的瞬态与连续触觉事件数组。
    ///
    /// 【业务意图】：定义各交互事件的振动力学包络与时间偏移。
    /// 【边界条件】：事件强度与锐度需归一化在 `0.0...1.0` 范围内。
    /// 【副作用说明】：纯构造返回，不触发硬件调用。
    func buildCoreHapticsEvents() -> [CHHapticEvent]

    /// 构建用于实时调制振幅或锐度的参数曲线集合。
    ///
    /// 【业务意图】：配合连续振动实现蓄压渐强等细腻和纸阻尼手感。
    /// 【边界条件】：无包络变化需求时返回空数组。
    /// 【副作用说明】：纯构造返回。
    func buildParameterCurves() -> [CHHapticParameterCurve]
}

/// 【职责说明】：图谱节点机械吸附触觉策略（高频清脆瞬态＋极短余振）。
/// 【设计模式】：具体策略 (Concrete Strategy)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct NodeSnapWaveformStrategy: HapticWaveformStrategy {
    public let signatureKind: HapticSignatureKind = .nodeSnap

    /// 【业务意图】：构建节点吸附机械双脉冲触觉策略实例，供概念图谱落格磁吸反馈使用。
    /// 【边界条件】：无外部依赖，任意并发域可安全初始化。
    /// 【副作用说明】：纯值类型构造，无硬件资源分配。
    public init() {}

    /// 构建节点吸附机械双脉冲触觉事件。
    ///
    /// 【业务意图】：模拟画布节点落格刹那的清脆棘爪咬合感。
    /// 【边界条件】：主瞬态后间隔 28ms 附加轻度回弹。
    /// 【副作用说明】：纯数据结构构造，无硬件副作用。
    public func buildCoreHapticsEvents() -> [CHHapticEvent] {
        let primaryClick = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.72),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.88)
            ],
            relativeTime: 0.0
        )
        let settleEcho = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.28),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.60)
            ],
            relativeTime: 0.028
        )
        return [primaryClick, settleEcho]
    }

    /// 返回节点吸附波形的附加参数调制曲线（此瞬态策略无需动态包络）。
    ///
    /// 【业务意图】：满足 `HapticWaveformStrategy` 协议曲线扩展点。
    /// 【边界条件】：恒返回空数组。
    /// 【副作用说明】：纯函数无副作用。
    public func buildParameterCurves() -> [CHHapticParameterCurve] { [] }
}

/// 【职责说明】：阶段晋升（S1→S5）双节律上扬触觉策略。
/// 【设计模式】：具体策略 (Concrete Strategy)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct StageAdvanceWaveformStrategy: HapticWaveformStrategy {
    public let signatureKind: HapticSignatureKind = .stageAdvance

    /// 【业务意图】：构建费曼阶段晋升上扬触觉策略实例，用于 Stage 1→5 推进仪式反馈。
    /// 【边界条件】：无外部状态参数要求。
    /// 【副作用说明】：纯值类型构造，无副作用。
    public init() {}

    /// 构建费曼阶段推进的两段式上扬瞬态触觉事件。
    ///
    /// 【业务意图】：先轻点确认，75ms 后再以高锐度脉冲传达进度推进成功感。
    /// 【边界条件】：参数保持在安全归一化区间。
    /// 【副作用说明】：纯数据结构构造。
    public func buildCoreHapticsEvents() -> [CHHapticEvent] {
        let stepOne = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.48),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.52)
            ],
            relativeTime: 0.0
        )
        let stepTwo = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.82),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.84)
            ],
            relativeTime: 0.075
        )
        return [stepOne, stepTwo]
    }

    /// 返回阶段推进波形的附加调制曲线（此策略仅使用瞬态序列）。
    ///
    /// 【业务意图】：满足 `HapticWaveformStrategy` 协议契约。
    /// 【边界条件】：恒返回空数组。
    /// 【副作用说明】：纯函数无副作用。
    public func buildParameterCurves() -> [CHHapticParameterCurve] { [] }
}

/// 【职责说明】：认知漏洞警示双轻叩触觉策略（区分于完成感，采用紧凑警戒双震）。
/// 【设计模式】：具体策略 (Concrete Strategy)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct GapAlertWaveformStrategy: HapticWaveformStrategy {
    public let signatureKind: HapticSignatureKind = .gapAlert

    /// 【业务意图】：构建认知漏洞警示双震触觉策略实例，用于三眼照妖镜提示逻辑断裂。
    /// 【边界条件】：无外部状态参数要求。
    /// 【副作用说明】：纯值类型构造，无副作用。
    public init() {}

    /// 构建三眼照妖镜漏洞警示的高锐度双脉冲事件序列。
    ///
    /// 【业务意图】：以区别于晋升欢愉的紧凑警戒双震提醒术语逃避或因果跳跃。
    /// 【边界条件】：两脉冲间隔 95ms，高锐度确保清晰可辨。
    /// 【副作用说明】：纯数据结构构造。
    public func buildCoreHapticsEvents() -> [CHHapticEvent] {
        let pulseA = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.68),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.90)
            ],
            relativeTime: 0.0
        )
        let pulseB = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.76),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.94)
            ],
            relativeTime: 0.095
        )
        return [pulseA, pulseB]
    }

    /// 返回漏洞警示波形的附加参数曲线（空数组）。
    ///
    /// 【业务意图】：实现策略协议方法。
    /// 【边界条件】：恒返回空数组。
    /// 【副作用说明】：纯函数无副作用。
    public func buildParameterCurves() -> [CHHapticParameterCurve] { [] }
}

/// 【职责说明】：L3 达人朱印落印触觉策略——模拟印章压实和纸后的厚重落印与余韵收尾。
/// 【设计模式】：具体策略 (Concrete Strategy)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MasterySealWaveformStrategy: HapticWaveformStrategy {
    public let signatureKind: HapticSignatureKind = .masterySeal

    /// 【业务意图】：构建 L3 达人朱印落款触觉策略实例，负责提供蓄压与重印复合手感。
    /// 【边界条件】：无外部状态参数要求。
    /// 【副作用说明】：纯值类型构造，无副作用。
    public init() {}

    /// 构建“揉纸蓄力→重印落下→清脆收尾”复合朱印触觉事件序列。
    ///
    /// 【业务意图】：赋予 L3 达人印章落款极强的仪式感与触觉记忆锚点。
    /// 【边界条件】：总时长约 185ms，连续事件与瞬态脉冲精确衔接。
    /// 【副作用说明】：纯数据结构构造。
    public func buildCoreHapticsEvents() -> [CHHapticEvent] {
        // 1) 0 ~ 85ms 轻压蓄力阶段（持续揉压和纸）。
        let pressHold = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.42),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.22)
            ],
            relativeTime: 0.0,
            duration: 0.095
        )
        // 2) 95ms 印面落印瞬间的厚实钝响。
        let stampImpact = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.96),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.62)
            ],
            relativeTime: 0.095
        )
        // 3) 185ms 清脆认证收尾回弹。
        let sealChime = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.44),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.85)
            ],
            relativeTime: 0.185
        )
        return [pressHold, stampImpact, sealChime]
    }

    /// 构建 L3 朱印落印蓄压阶段的振幅渐强控制曲线。
    ///
    /// 【业务意图】：让 `0...90ms` 蓄压过程由轻到重平滑过渡，放大落印瞬态对比度。
    /// 【边界条件】：控制点时间严格单调递增且幅值位于 `0.0...1.0`。
    /// 【副作用说明】：纯数据结构构造。
    public func buildParameterCurves() -> [CHHapticParameterCurve] {
        let intensityCurve = CHHapticParameterCurve(
            parameterID: .hapticIntensityControl,
            controlPoints: [
                CHHapticParameterCurve.ControlPoint(relativeTime: 0.0, value: 0.25),
                CHHapticParameterCurve.ControlPoint(relativeTime: 0.09, value: 0.85)
            ],
            relativeTime: 0.0
        )
        return [intensityCurve]
    }
}

/// 【职责说明】：轻触分段控件与标签的细腻滴答感触觉策略。
/// 【设计模式】：具体策略 (Concrete Strategy)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SoftSelectionWaveformStrategy: HapticWaveformStrategy {
    public let signatureKind: HapticSignatureKind = .softSelection

    /// 【业务意图】：构建轻触分段控件与标签的柔和滴答触觉策略实例。
    /// 【边界条件】：无外部状态参数要求。
    /// 【副作用说明】：纯值类型构造，无副作用。
    public init() {}

    /// 构建轻量点选与分段切换的单脉冲触觉事件。
    ///
    /// 【业务意图】：为非标按钮、标签展开与筛选切换提供克制的物理阻力回馈。
    /// 【边界条件】：强度控制在 0.36 以防高频操作疲劳。
    /// 【副作用说明】：纯数据结构构造。
    public func buildCoreHapticsEvents() -> [CHHapticEvent] {
        [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.36),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.54)
                ],
                relativeTime: 0.0
            )
        ]
    }

    /// 返回微选触觉波形的附加参数曲线（空数组）。
    ///
    /// 【业务意图】：满足 `HapticWaveformStrategy` 协议契约。
    /// 【边界条件】：恒返回空数组。
    /// 【副作用说明】：纯函数无副作用。
    public func buildParameterCurves() -> [CHHapticParameterCurve] { [] }
}

/// 【职责说明】：触觉驱动抽象端口，使 CoreHaptics 真机驱动与模拟器静默降级驱动完全可互换。
/// 【设计模式】：里氏替换底层驱动接口 (Driver Port)。
/// 【设计原则】：遵循里氏替换原则(LSP)与依赖倒置原则(DIP)。
@MainActor
public protocol HapticHardwareDriverProtocol: AnyObject {
    /// 指示当前驱动是否支持高保真复合波形播放。
    var supportsRichHaptics: Bool { get }

    /// 按策略定义播放对应触觉模式。
    ///
    /// 【业务意图】：向具体硬件驱动下发抽象触觉波形。
    /// 【边界条件】：模拟器或不支持硬件环境不得抛出崩溃或阻塞主线程。
    /// 【副作用说明】：在真机上激发马达振动。
    func play(strategy: any HapticWaveformStrategy)

    /// 预热底层触觉引擎以降低首帧触发延迟。
    ///
    /// 【业务意图】：在交互页面出现前完成硬件资源建连。
    /// 【边界条件】：无硬件支持时应安全空返回。
    /// 【副作用说明】：在真机上启动 `CHHapticEngine`。
    func prepare()
}

/// 【职责说明】：基于 `CoreHaptics` 的真机高保真触觉驱动（自动处理后台挂起恢复与引擎重启）。
/// 【设计模式】：适配器模式 (Adapter)。
/// 【设计原则】：遵循里氏替换原则(LSP)，硬件出错时安全静默降级而不向 UI 抛出未处理异常。
@MainActor
public final class CoreHapticsHardwareDriver: HapticHardwareDriverProtocol {
    private var engine: CHHapticEngine?
    private var isEngineRunning: Bool = false
    private let fallbackDriver: UIKitFallbackHapticDriver

    public var supportsRichHaptics: Bool {
        CHHapticEngine.capabilitiesForHardware().supportsHaptics
    }

    /// 【业务意图】：构建 CoreHaptics 硬件驱动实例，并注入低版本或模拟器的 UIKit 降级驱动。
    /// 【边界条件】：默认自动构造 `UIKitFallbackHapticDriver`；主线程访问受 `@MainActor` 保护。
    /// 【副作用说明】：采用惰性引擎启动策略，构造时不立即申请音频/触觉硬件会话。
    public init(fallbackDriver: UIKitFallbackHapticDriver = UIKitFallbackHapticDriver()) {
        self.fallbackDriver = fallbackDriver
    }

    /// 预热 CoreHaptics 引擎实例并注册停止/重置恢复回调。
    ///
    /// 【业务意图】：减少首次触觉触发冷启动延迟。
    /// 【边界条件】：在不支持 Taptic Engine 的设备或模拟器上立即返回而不尝试启动引擎。
    /// 【副作用说明】：可能创建并启动 `CHHapticEngine`。
    public func prepare() {
        guard supportsRichHaptics else { return }
        if engine == nil {
            do {
                let created = try CHHapticEngine()
                created.isAutoShutdownEnabled = true
                created.stoppedHandler = { [weak self] _ in
                    Task { @MainActor [weak self] in
                        self?.isEngineRunning = false
                    }
                }
                created.resetHandler = { [weak self] in
                    Task { @MainActor [weak self] in
                        self?.restartEngineSafely()
                    }
                }
                self.engine = created
            } catch {
                KataruLogger.ui.debug("CoreHaptics 初始化回退至系统触觉: \(error.localizedDescription)")
                return
            }
        }
        restartEngineSafely()
    }

    /// 按策略波形播放高保真复合触觉；若硬件异常则透明降级。
    ///
    /// 【业务意图】：精准还原节点吸附、印章落印与漏洞提醒手感。
    /// 【边界条件】：未启动成功或模拟器环境下安全转发至降级驱动。
    /// 【副作用说明】：激发设备 Taptic Engine 马达。
    public func play(strategy: any HapticWaveformStrategy) {
        guard supportsRichHaptics else {
            fallbackDriver.play(strategy: strategy)
            return
        }

        if engine == nil || !isEngineRunning {
            prepare()
        }

        guard let engine else {
            fallbackDriver.play(strategy: strategy)
            return
        }

        do {
            let events = strategy.buildCoreHapticsEvents()
            let curves = strategy.buildParameterCurves()
            let pattern = try CHHapticPattern(events: events, parameterCurves: curves)
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            isEngineRunning = false
            fallbackDriver.play(strategy: strategy)
        }
    }

    private func restartEngineSafely() {
        guard let engine else { return }
        do {
            try engine.start()
            isEngineRunning = true
        } catch {
            isEngineRunning = false
        }
    }
}

/// 【职责说明】：UIKit 轻量降级触觉驱动（用于不具备 CoreHaptics 或模拟器安全空转场景）。
/// 【设计模式】：空对象/降级策略 (Fallback Driver)。
/// 【设计原则】：遵循里氏替换原则(LSP)，保证任何环境调用零崩溃、零异常日志污染。
@MainActor
public final class UIKitFallbackHapticDriver: HapticHardwareDriverProtocol {
    public let supportsRichHaptics: Bool = false

    private let isSimulatorEnvironment: Bool = {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }()

    /// 【业务意图】：构建基于 UIKit 触觉反馈生成器的降级驱动实例，适配无 CoreHaptics 设备。
    /// 【边界条件】：构造时已完成静态模拟器环境标志判定，不访问硬件马达。
    /// 【副作用说明】：纯引用实例初始化，无硬件或系统副作用。
    public init() {}

    /// 降级驱动无需预先分配硬件引擎，直接空操作返回。
    ///
    /// 【业务意图】：保持与 `CoreHapticsHardwareDriver` 一致的里氏替换调用契约。
    /// 【边界条件】：无条件安全返回。
    /// 【副作用说明】：无副作用。
    public func prepare() {}

    /// 使用 UIKit 轻量反馈生成器播放降级触感；模拟器环境安全静默返回。
    ///
    /// 【业务意图】：确保不支持 CoreHaptics 的老款设备仍有对应手感的物理反馈。
    /// 【边界条件】：检测到 `targetEnvironment(simulator)` 时立即跳过 UIKit 震动调用。
    /// 【副作用说明】：真机非模拟器环境下触发 `UIImpactFeedbackGenerator` 等系统反馈。
    public func play(strategy: any HapticWaveformStrategy) {
        // 模拟器环境无物理 Taptic 马达，直接安全无操作返回，防止系统打印冗余 IPC 警告。
        guard !isSimulatorEnvironment else { return }

        switch strategy.signatureKind {
        case .nodeSnap:
            let generator = UIImpactFeedbackGenerator(style: .rigid)
            generator.prepare()
            generator.impactOccurred(intensity: 0.75)
        case .stageAdvance:
            let generator = UINotificationFeedbackGenerator()
            generator.prepare()
            generator.notificationOccurred(.success)
        case .gapAlert:
            let generator = UINotificationFeedbackGenerator()
            generator.prepare()
            generator.notificationOccurred(.warning)
        case .masterySeal:
            let generator = UIImpactFeedbackGenerator(style: .heavy)
            generator.prepare()
            generator.impactOccurred(intensity: 0.95)
        case .softSelection:
            let generator = UISelectionFeedbackGenerator()
            generator.prepare()
            generator.selectionChanged()
        }
    }
}

/// 【职责说明】：实现 `IHapticFeedbackEngine` 的应用统一触觉调度引擎，整合 CoreHaptics 复合波形与模拟器安全降级策略。
/// 【设计模式】：策略模式 + 外观门面 (Strategy + Facade)。
/// 【设计原则】：遵循单一职责原则(SRP)、里氏替换原则(LSP)与依赖倒置原则(DIP)。
@MainActor
public final class KataruHapticEngine: IHapticFeedbackEngine {
    private let driver: HapticHardwareDriverProtocol
    private let strategies: [HapticSignatureKind: any HapticWaveformStrategy]

    /// 控制是否允许播放触觉反馈（可在设置面板由用户动态关闭）。
    public var isEnabled: Bool = true

    /// 初始化触觉反馈引擎。
    ///
    /// 【业务意图】：默认自动按设备能力选择 CoreHaptics 驱动，并在单元测试或无硬件设备可注入替身驱动。
    /// 【边界条件】：模拟器下所有触觉调用均零异常安全降级。
    /// 【副作用说明】：无立即硬件开启操作；首次触发或显式调用 `warmUp()` 时再准备引擎。
    public init(
        driver: HapticHardwareDriverProtocol? = nil,
        strategies: [any HapticWaveformStrategy]? = nil
    ) {
        if let driver {
            self.driver = driver
        } else if CHHapticEngine.capabilitiesForHardware().supportsHaptics {
            self.driver = CoreHapticsHardwareDriver()
        } else {
            self.driver = UIKitFallbackHapticDriver()
        }

        let resolvedStrategies: [any HapticWaveformStrategy] = strategies ?? [
            NodeSnapWaveformStrategy(),
            StageAdvanceWaveformStrategy(),
            GapAlertWaveformStrategy(),
            MasterySealWaveformStrategy(),
            SoftSelectionWaveformStrategy()
        ]
        var table: [HapticSignatureKind: any HapticWaveformStrategy] = [:]
        for strategy in resolvedStrategies {
            table[strategy.signatureKind] = strategy
        }
        self.strategies = table
    }

    /// 预热触觉硬件引擎（可在关键交互页出现时调用）。
    ///
    /// 【业务意图】：提前启动触觉通道，确保首次节点吸附或印章点击零延迟响应。
    /// 【边界条件】：当 `isEnabled == false` 或处于模拟器环境时安全跳过。
    /// 【副作用说明】：委托驱动准备底层硬件状态。
    public func warmUp() {
        guard isEnabled else { return }
        driver.prepare()
    }

    /// 触发图谱节点吸附或格栅对齐的机械棘爪触感。
    ///
    /// 【业务意图】：强化図解盤拖拽吸附与自动连线落点的机械精确感。
    /// 【边界条件】：若触觉开关关闭则静默忽略。
    /// 【副作用说明】：触发底层触觉驱动播放 `.nodeSnap` 策略。
    public func triggerNodeSnap() {
        dispatch(.nodeSnap)
    }

    /// 触发费曼阶段跃迁（S1→S5）的双阶上扬确认触感。
    ///
    /// 【业务意图】：为「執筆工房」阶段推进提供清晰正向节律确认。
    /// 【边界条件】：若触觉开关关闭则静默忽略。
    /// 【副作用说明】：触发底层触觉驱动播放 `.stageAdvance` 策略。
    public func triggerStageAdvance() {
        dispatch(.stageAdvance)
    }

    /// 触发三眼照妖镜检出术语逃避或因果断层的警戒双叩触感。
    ///
    /// 【业务意图】：提示学习者草稿存在未翻译术语或逻辑跳跃。
    /// 【边界条件】：若触觉开关关闭则静默忽略。
    /// 【副作用说明】：触发底层触觉驱动播放 `.gapAlert` 策略。
    public func triggerGapAlert() {
        dispatch(.gapAlert)
    }

    /// 触发达成 L3 达人印章落印的复合朱印触感。
    ///
    /// 【业务意图】：巩固 L3 达人认证落章瞬间的成就感与触觉印象。
    /// 【边界条件】：若触觉开关关闭则静默忽略。
    /// 【副作用说明】：触发底层触觉驱动播放 `.masterySeal` 策略。
    public func triggerMasterySeal() {
        dispatch(.masterySeal)
    }

    /// 触发界面控件切换与标签点选的细腻微振触感。
    ///
    /// 【业务意图】：为非标分段器、树形标签展开与 Dock 切换提供物理手势阻尼。
    /// 【边界条件】：若触觉开关关闭则静默忽略。
    /// 【副作用说明】：触发底层触觉驱动播放 `.softSelection` 策略。
    public func triggerSoftSelection() {
        dispatch(.softSelection)
    }

    private func dispatch(_ kind: HapticSignatureKind) {
        guard isEnabled, let strategy = strategies[kind] else { return }
        driver.play(strategy: strategy)
    }
}
