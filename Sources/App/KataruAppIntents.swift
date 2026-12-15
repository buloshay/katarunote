import AppIntents
import Foundation

/// 【职责说明】：AppIntents 与 SwiftUI 主应用导航路由之间的主线程桥接器，支持冷启动待处理路由缓存与热启动实时通知分发。
/// 【设计模式】：中介者模式 (Mediator) + 观察者模式 (Observer)。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)，避免 `AppIntent` 直接耦合视图层状态。
@MainActor
public final class AppIntentRouteBridge {
    /// 全局单例路由桥接器。
    public static let shared = AppIntentRouteBridge()

    /// 快捷指令请求页面跳转时发出的内部通知名。
    public static let routeRequestedNotification = Notification.Name("jp.katarunote.app.intentRouteRequested")

    /// 挂起待消费的目标路由页签。
    public private(set) var pendingDestination: AppDestination?
    /// 挂起待消费的白紙ゼロ再現唤起标记。
    public private(set) var pendingBlankRecall: Bool = false

    private init() {}

    /// 写入来自 AppIntent 的挂起导航请求并广播主线程通知。
    ///
    /// 【业务意图】：确保无论是冷启动挂载前还是热启动运行中触发快捷指令，路由意图都能可靠送达 `AppRouter`。
    /// 【边界条件】：必须在 `@MainActor` 下调用；连续触发时以最新请求覆盖前值。
    /// 【副作用说明】：更新内部挂起状态并向 `NotificationCenter.default` 发送通知。
    public func enqueueRoute(destination: AppDestination, openBlankRecall: Bool) {
        pendingDestination = destination
        pendingBlankRecall = openBlankRecall
        NotificationCenter.default.post(name: Self.routeRequestedNotification, object: nil)
    }

    /// 消费挂起中的快捷指令导航请求并同步应用到 `AppRouter`。
    ///
    /// 【业务意图】：让 `KataruNoteApp` 在挂载完成、切回前台或收到通知时幂等执行真实跳转。
    /// 【边界条件】：无挂起请求时立即返回，不改变现有导航状態。
    /// 【副作用说明】：清空挂起状态并更新 `router.isBlankRecallPresented` 与当前选中页签。
    public func consumePendingRoute(into router: AppRouter) {
        guard let destination = pendingDestination else { return }
        let shouldPresentBlankRecall = pendingBlankRecall
        pendingDestination = nil
        pendingBlankRecall = false
        if shouldPresentBlankRecall {
            router.isBlankRecallPresented = true
        }
        router.navigate(to: destination)
    }
}

/// 【职责说明】：AppIntents 快捷指令“白紙ファインマン講義を起動”入口，供 Spotlight 与 Siri 调用。
/// 【设计模式】：命令外观 (Intent Command)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct StartBlankFeynmanIntent: AppIntent {
    public static let title: LocalizedStringResource = "白紙ファインマン講義を開く"
    public static let description = IntentDescription("語るノートの白紙再現モードを直接起動して概念の因果を点検します。")
    public static let openAppWhenRun: Bool = true

    public init() {}

    /// 执行“白紙ファインマン講義”快捷指令并向主应用派发 `.oral` 路由及白纸再现标记。
    ///
    /// 【业务意图】：让用户通过 Siri 或“ショートカット”一键进入口述白纸练习画面。
    /// 【边界条件】：无论冷启动或后台唤醒，均通过 `AppIntentRouteBridge` 缓冲路由直至视图挂载完成。
    /// 【副作用说明】：更新 `AppIntentRouteBridge.shared` 挂起路由并发布通知。
    @MainActor
    public func perform() async throws -> some IntentResult {
        AppIntentRouteBridge.shared.enqueueRoute(destination: .oral, openBlankRecall: true)
        return .result()
    }
}

/// 【职责说明】：AppIntents 快捷指令“今日の復習件数を確認”入口。
/// 【设计模式】：只读查询 Intent。
/// 【设计原则】：遵循最小知识原则(LoD)，通过 `SharedWidgetStore` 读取统计。
public struct CheckTodayReviewCountIntent: AppIntent {
    public static let title: LocalizedStringResource = "今日の語る復習を確認"
    public static let description = IntentDescription("今日復習が必要な概念数とL3到達数を読み上げます。")

    public init() {}

    /// 读取共享小组件快照并生成今日待复习概念数与推荐主题的 Siri 对话摘要。
    ///
    /// 【业务意图】：无需启动主应用即可向学习者播报今日待复盘件数与焦点概念。
    /// 【边界条件】：若尚未同步过共享快照，则安全回退至 `SharedWidgetSnapshot.fallbackSample`。
    /// 【副作用说明】：只读访问 App Group 共享 `UserDefaults`。
    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let snapshot = SharedWidgetStore.load()
        let message = "今日の復習待ちは\(snapshot.dueReviewCount)件、L3到達済みは\(snapshot.masteredL3Count)件です。今日の問い：\(snapshot.featuredConceptTitle)"
        return .result(dialog: IntentDialog(stringLiteral: message))
    }
}

/// 【职责说明】：注册应用 AppShortcuts 的提供者。
/// 【设计模式】：AppShortcutsProvider。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct KataruAppShortcuts: AppShortcutsProvider {
    public static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartBlankFeynmanIntent(),
            phrases: [
                "\(.applicationName)で白紙講義を始める",
                "\(.applicationName)を開く"
            ],
            shortTitle: "白紙講義",
            systemImageName: "pencil.line"
        )
        AppShortcut(
            intent: CheckTodayReviewCountIntent(),
            phrases: [
                "\(.applicationName)の復習件数を確認",
                "\(.applicationName)の今日の問い"
            ],
            shortTitle: "今日の復習確認",
            systemImageName: "chart.xyaxis.line"
        )
    }
}
