import Foundation
import SwiftUI

/// 【职责说明】：解析 `katarunote://` 深链与 Gauntlet 自动化截屏启动参数（`-gauntletRoute` / `-gauntletAppearance`）。
/// 【设计模式】：策略解析器 + 路由器协调器 (Router Coordinator)。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)。
public struct LaunchDirective: Sendable, Equatable {
    public var initialDestination: AppDestination?
    public var forcedAppearance: AppearancePreference?
    public var forcedTheme: ThemeFlavor?
    public var targetConceptIndex: Int?
    public var showThreePaneWorkbench: Bool
    public var skipOnboarding: Bool
    public var forceShowOnboarding: Bool

    public init(
        initialDestination: AppDestination? = nil,
        forcedAppearance: AppearancePreference? = nil,
        forcedTheme: ThemeFlavor? = nil,
        targetConceptIndex: Int? = nil,
        showThreePaneWorkbench: Bool = false,
        skipOnboarding: Bool = false,
        forceShowOnboarding: Bool = false
    ) {
        self.initialDestination = initialDestination
        self.forcedAppearance = forcedAppearance
        self.forcedTheme = forcedTheme
        self.targetConceptIndex = targetConceptIndex
        self.showThreePaneWorkbench = showThreePaneWorkbench
        self.skipOnboarding = skipOnboarding
        self.forceShowOnboarding = forceShowOnboarding
    }

    /// 从进程命令行参数提取测试与截图指令。
    ///
    /// 【业务意图】：使 XCUITest 与模拟器脚本能够以确定性状态直达 iPhone/iPad 各页面并强制切换暗黑/浅色主题或控制引导页显示。
    /// 【边界条件】：缺少或畸形参数一律安全忽略；当显式传入 `-gauntletRoute` 且未同时传入 `-gauntletShowOnboarding YES` 时自动置位 `skipOnboarding = true`，保持既有直达路由路径不受引导页遮挡。
    /// 【副作用说明】：只读访问 `ProcessInfo.processInfo.arguments`。
    public static func parseFromProcessArguments(_ args: [String] = ProcessInfo.processInfo.arguments) -> LaunchDirective {
        var directive = LaunchDirective()
        var hasExplicitRoute = false
        var idx = 0
        while idx < args.count {
            let arg = args[idx]
            if arg == "-gauntletRoute", idx + 1 < args.count {
                hasExplicitRoute = true
                directive.initialDestination = AppDestination(rawValue: args[idx + 1])
                if directive.initialDestination == .workbench {
                    directive.showThreePaneWorkbench = true
                }
                idx += 2
                continue
            }
            if arg == "-gauntletAppearance", idx + 1 < args.count {
                directive.forcedAppearance = AppearancePreference(rawValue: args[idx + 1])
                idx += 2
                continue
            }
            if arg == "-gauntletTheme", idx + 1 < args.count {
                directive.forcedTheme = ThemeFlavor(rawValue: args[idx + 1])
                idx += 2
                continue
            }
            if arg == "-gauntletConceptIndex", idx + 1 < args.count {
                directive.targetConceptIndex = Int(args[idx + 1])
                idx += 2
                continue
            }
            if arg == "-gauntletSkipOnboarding", idx + 1 < args.count {
                let normalized = args[idx + 1].uppercased()
                if normalized == "YES" || normalized == "TRUE" || normalized == "1" {
                    directive.skipOnboarding = true
                } else if normalized == "NO" || normalized == "FALSE" || normalized == "0" {
                    directive.skipOnboarding = false
                }
                idx += 2
                continue
            }
            if arg == "-gauntletShowOnboarding", idx + 1 < args.count {
                let normalized = args[idx + 1].uppercased()
                if normalized == "YES" || normalized == "TRUE" || normalized == "1" {
                    directive.forceShowOnboarding = true
                } else if normalized == "NO" || normalized == "FALSE" || normalized == "0" {
                    directive.forceShowOnboarding = false
                }
                idx += 2
                continue
            }
            idx += 1
        }
        if hasExplicitRoute && !directive.forceShowOnboarding {
            directive.skipOnboarding = true
        }
        return directive
    }
}

/// 【职责说明】：全局导航协调器，统一驱动 iPhone 悬浮底栏与 iPad 多栏联动选中态。
/// 【设计模式】：协调器模式 (Coordinator)。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)。
@Observable
@MainActor
public final class AppRouter {
    public var selectedDestination: AppDestination
    public var selectedDeckId: UUID?
    public var selectedConceptId: UUID?
    public var isBlankRecallPresented: Bool = false
    public var isThreePaneWorkbenchActive: Bool = false
    public var searchQuery: String = ""

    public init(initialDestination: AppDestination = .library) {
        self.selectedDestination = initialDestination
        if initialDestination == .workbench {
            self.isThreePaneWorkbenchActive = true
        }
    }

    /// 导航到目标页签并可选锚定指定概念。
    public func navigate(to destination: AppDestination, conceptId: UUID? = nil) {
        selectedDestination = destination
        if let conceptId {
            selectedConceptId = conceptId
        }
        if destination == .workbench {
            isThreePaneWorkbenchActive = true
        }
    }

    /// 解析并处理 `katarunote://` URL 深链（例如 Widget 点击跳转与系统捷径入口）。
    ///
    /// 【业务意图】：将外部深链（`recall`、`review`、`oral`、`studio`、`graph`、`workbench`、`settings`、`library`）精确映射为应用内目标页面与概念上下文。
    /// 【边界条件】：非 `katarunote` Scheme 或未知路由安全忽略；若路径段附带合法概念 `UUID` 则同步锚定 `selectedConceptId`。
    /// 【副作用说明】：更新 `selectedDestination`、`isBlankRecallPresented`、`isThreePaneWorkbenchActive` 及可选的 `selectedConceptId`。
    public func handleDeepLink(_ url: URL) {
        guard url.scheme?.lowercased() == AppBuildConfiguration.deepLinkScheme else { return }
        let rawHost = url.host?.lowercased() ?? ""
        let pathSegments = Array(url.pathComponents.dropFirst())
        let routeKey = !rawHost.isEmpty ? rawHost : (pathSegments.first?.lowercased() ?? "")
        let idCandidate = !rawHost.isEmpty ? pathSegments.first : pathSegments.dropFirst().first
        if let rawId = idCandidate, let conceptId = UUID(uuidString: rawId) {
            selectedConceptId = conceptId
        }
        if routeKey == "recall" {
            isBlankRecallPresented = true
            selectedDestination = .review
            return
        }
        if let destination = AppDestination(rawValue: routeKey) {
            selectedDestination = destination
            if destination == .workbench {
                isThreePaneWorkbenchActive = true
            }
        }
    }
}
