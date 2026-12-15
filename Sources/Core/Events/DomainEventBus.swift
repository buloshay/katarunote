import Foundation

/// 【职责说明】：应用内领域事件类型定义，解耦编辑器、三眼诊断、图谱画布、FSRS 复盘与小组件刷新。
/// 【设计模式】：观察者模式事件载荷 (Observer Event)。
/// 【设计原则】：遵循迪米特法则(LoD)与单一职责原则(SRP)。
public enum DomainEvent: Sendable, Hashable {
    case conceptUpdated(conceptId: UUID)
    case diagnosticCompleted(conceptId: UUID, mastery: MasteryLevel, score: Double)
    case masteryPromoted(conceptId: UUID, from: MasteryLevel, to: MasteryLevel)
    case graphModified(deckId: UUID)
    case reviewSubmitted(conceptId: UUID, rating: ReviewRating)
    case oralSessionRecorded(conceptId: UUID, durationSeconds: Double)
    case themePreferenceChanged(flavor: ThemeFlavor, appearance: AppearancePreference)
    case navigationRequested(destination: AppDestination, conceptId: UUID?)
}

/// 【职责说明】：主线程安全的轻量级领域事件发布订阅总线。
/// 【设计模式】：观察者模式 / 发布订阅 (Observer / Mediator)。
/// 【设计原则】：遵循依赖倒置原则(DIP)与迪米特法则(LoD)。
@MainActor
public final class DomainEventBus: IDomainEventBus {
    private var subscribers: [UUID: @MainActor (DomainEvent) -> Void] = [:]

    public init() {}

    /// 广播领域事件给所有当前订阅者。
    ///
    /// 【业务意图】：在跨模块状态变化时以零耦合方式通知下游视图与统计引擎更新。
    /// 【边界条件】：遍历快照副本，避免回调内增删订阅导致字典变异崩溃。
    /// 【副作用说明】：在主队列同步触发各订阅回调。
    public func publish(_ event: DomainEvent) {
        let handlers = Array(subscribers.values)
        for handler in handlers {
            handler(event)
        }
    }

    /// 注册事件监听器并返回取消令牌。
    public func subscribe(_ handler: @escaping @MainActor (DomainEvent) -> Void) -> UUID {
        let token = UUID()
        subscribers[token] = handler
        return token
    }

    /// 移除指定令牌的事件监听器。
    public func unsubscribe(_ token: UUID) {
        subscribers.removeValue(forKey: token)
    }
}
