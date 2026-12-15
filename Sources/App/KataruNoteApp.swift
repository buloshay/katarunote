import SwiftUI
import SwiftData

/// 【职责说明】：KataruNote（語るノート）应用唯一入口与依赖注入总装根，绑定 SwiftData 容器、主题环境、深链路由与 Gauntlet 测试指令。
/// 【设计模式】：应用组合根 (Application Composition Root)。
/// 【设计原则】：遵循依赖倒置原则(DIP)与单一职责原则(SRP)。
@main
struct KataruNoteApp: App {
    @State private var themeManager: ThemeManager
    @State private var container: KataruAppContainer
    @State private var workspace: KataruWorkspaceViewModel
    @State private var router: AppRouter
    private let directive: LaunchDirective

    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let parsedDirective = LaunchDirective.parseFromProcessArguments()
        self.directive = parsedDirective

        let resolvedTheme = ThemeManager(
            flavor: parsedDirective.forcedTheme ?? .wasiSumi,
            appearancePreference: parsedDirective.forcedAppearance ?? .system
        )
        let appContainer = KataruAppContainer(inMemory: false)
        let vm = KataruWorkspaceViewModel(container: appContainer)
        let appRouter = AppRouter(initialDestination: parsedDirective.initialDestination ?? .library)

        self._themeManager = State(initialValue: resolvedTheme)
        self._container = State(initialValue: appContainer)
        self._workspace = State(initialValue: vm)
        self._router = State(initialValue: appRouter)
    }

    var body: some Scene {
        WindowGroup {
            RootShellView(
                workspace: workspace,
                router: router,
                themeManager: themeManager,
                directive: directive
            )
            .environment(\.kataruPalette, themeManager.resolvedPalette(systemScheme: systemScheme))
            .preferredColorScheme(themeManager.preferredColorSchemeOverride)
            .modelContainer(container.modelContainer)
            .onOpenURL { url in
                router.handleDeepLink(url)
            }
            .onAppear {
                AppIntentRouteBridge.shared.consumePendingRoute(into: router)
                if let recoveryNotice = container.storageRecoveryNotice {
                    workspace.showToast(recoveryNotice)
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    AppIntentRouteBridge.shared.consumePendingRoute(into: router)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: AppIntentRouteBridge.routeRequestedNotification)) { _ in
                AppIntentRouteBridge.shared.consumePendingRoute(into: router)
            }
        }
    }
}
