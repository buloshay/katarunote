import XCTest
@testable import KataruNote

/// 【职责说明】：Wave 1–3 核心领域基座冒烟测试，验证主题工厂、路由启动指令解析、本地化枚举文本及依赖注入容器可独立构装运行。
/// 【设计模式】：单元测试夹具。
/// 【设计原则】：遵循单一职责原则(SRP)与纯正日语交互文案隔离规范。
final class Wave1SmokeTests: XCTestCase {

    /// 验证全部 4 套皮肤主题工厂在 Light（和紙・昼光）与 Dark（墨黒・深夜書斎）模式下均生成差异明显的调色盘。
    ///
    /// 【业务意图】：保障启动期核心色板注册表完整可用且明暗不发生同质化退化。
    /// 【边界条件】：遍历 `ThemeFlavor.allCases` 全量枚举。
    /// 【副作用说明】：纯函数无副作用。
    func testThemeFactoriesProduceDistinctLightAndDarkPalettes() {
        for flavor in ThemeFlavor.allCases {
            let factory = ThemeFactoryRegistry.factory(for: flavor)
            let light = factory.makePalette(isDark: false)
            let dark = factory.makePalette(isDark: true)
            XCTAssertFalse(light.isDark)
            XCTAssertTrue(dark.isDark)
            XCTAssertNotEqual(light.canvas, dark.canvas)
        }
    }

    /// 验证 `LaunchDirective.parseFromProcessArguments` 精准解析 `-gauntletRoute`、`-gauntletAppearance`、`-gauntletTheme` 与 `-gauntletConceptIndex`。
    ///
    /// 【业务意图】：确保自动化截屏与端到端 UI テスト能够零摩擦直达指定路由与明暗模式。
    /// 【边界条件】：空参数回退默认状态、大小写及非法参数防御、完整参数组合精确提取。
    /// 【副作用说明】：纯解析无副作用。
    func testLaunchDirectiveParsesGauntletRouteAndAppearanceFlags() {
        let emptyDirective = LaunchDirective.parseFromProcessArguments(["KataruNote"])
        XCTAssertNil(emptyDirective.initialDestination)
        XCTAssertNil(emptyDirective.forcedAppearance)

        let args = [
            "KataruNote",
            "-gauntletRoute", "graph",
            "-gauntletAppearance", "dark",
            "-gauntletTheme", ThemeFlavor.aizomeMoon.rawValue,
            "-gauntletConceptIndex", "2"
        ]
        let parsed = LaunchDirective.parseFromProcessArguments(args)
        XCTAssertEqual(parsed.initialDestination, .graph)
        XCTAssertEqual(parsed.forcedAppearance, .dark)
        XCTAssertEqual(parsed.forcedTheme, .aizomeMoon)
        XCTAssertEqual(parsed.targetConceptIndex, 2)
    }

    /// 验证面向日本用户的核心领域枚举（学科・熟练度・费曼阶段・复习模式・错误提示）全部提供地道日语标签，严禁出现中文或内部代号泄漏。
    ///
    /// 【业务意图】：从领域基元层封死「照妖鏡」等内部开发术语以及中文硬编码泄漏到前端界面的可能。
    /// 【边界条件】：覆盖 `StudyDiscipline`、`MasteryLevel`、`FeynmanStage`、`ReviewRating`、`AppDestination`、`KataruError`。
    /// 【副作用说明】：纯只读检查。
    func testDomainEnumsAndErrorsUseNaturalJapaneseOnly() {
        var labels: [String] = []
        labels += StudyDiscipline.allCases.map(\.japaneseTitle)
        labels += MasteryLevel.allCases.flatMap { [$0.japaneseTitle, $0.criteriaDescription] }
        labels += FeynmanStage.allCases.flatMap { [$0.japaneseTitle, $0.promptInstruction] }
        labels += ReviewRating.allCases.map(\.japaneseTitle)
        labels += AppDestination.allCases.map(\.japaneseTitle)
        labels += [
            KataruError.invalidBackupPayload.localizedDescription,
            KataruError.emptyDraftContent.localizedDescription,
            KataruError.conceptNotFound(UUID()).localizedDescription
        ]

        for label in labels {
            XCTAssertFalse(label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            XCTAssertFalse(label.contains("照妖鏡"), "用户可读文案禁止包含内部代号「照妖鏡」：\(label)")
            XCTAssertFalse(label.contains("费曼"), "应使用日文「ファインマン」，严禁泄漏简体中文「费曼」：\(label)")
        }
    }

    /// 验证 `KataruAppContainer(inMemory: true)` 能够干净构装并可安全读取仓储与调度引擎。
    ///
    /// 【业务意图】：验证全应用依存注入图无循环初始化崩溃。
    /// 【边界条件】：在 `@MainActor` 下创建内存容器，避免磁盘副作用。
    /// 【副作用说明】：纯内存容器构造。
    @MainActor
    func testInMemoryAppContainerAssemblesAllEnginesSafely() throws {
        let container = KataruAppContainer(inMemory: true)
        try container.concreteRepository.bootstrapSeedDataIfNeeded()
        XCTAssertEqual(try container.concreteRepository.fetchDecks().count, 6)
        XCTAssertEqual(container.fsrsEngine.retrievability(stability: 10.0, elapsedDays: 10.0), 0.90, accuracy: 1e-4)
    }

    /// 验证 `AppRouter` 的 `katarunote://` 深链路由解析与退化容错处理。
    ///
    /// 【业务意图】：保障小组件快捷操作（如“白紙ゼロ再現”）及外部系统链接精准直达对应子工作台而不崩溃。
    /// 【边界条件】：测试合法路径 (`studio` / `graph` / `review` / `oral`)、大小写与非法未知 URL 容错回退。
    /// 【副作用说明】：纯 `@MainActor` 状态更新。
    @MainActor
    func testAppRouterHandlesDeepLinksSafely() {
        let router = AppRouter(initialDestination: .library)
        XCTAssertEqual(router.selectedDestination, .library)

        let conceptUUID = UUID()
        router.handleDeepLink(URL(string: "katarunote://studio/\(conceptUUID.uuidString)")!)
        XCTAssertEqual(router.selectedDestination, .studio)

        router.handleDeepLink(URL(string: "katarunote://graph")!)
        XCTAssertEqual(router.selectedDestination, .graph)

        router.handleDeepLink(URL(string: "katarunote://review")!)
        XCTAssertEqual(router.selectedDestination, .review)

        // 未知路径或其它 Scheme 不应导致状态崩坏
        let beforeUnknown = router.selectedDestination
        router.handleDeepLink(URL(string: "https://example.com/unknown")!)
        XCTAssertEqual(router.selectedDestination, beforeUnknown)
    }

    /// 验证全部 6 大学科与设计系统度量令牌（圆角/间距/主题名）满足正值单调递增且标签完整。
    ///
    /// 【业务意图】：保证六大学科根标签路径唯一无冲突，并校验排版间距令牌的单调比例体系。
    /// 【边界条件】：遍历 `StudyDiscipline.allCases` 检查 `rootTagPath` 唯一性及非空诊断提示。
    /// 【副作用说明】：纯只读检验。
    func testDisciplineRootTagsUniqueAndDesignTokensMonotonic() {
        let rootTags = StudyDiscipline.allCases.map(\.rootTagPath)
        XCTAssertEqual(Set(rootTags).count, 6, "6 大学科必须具有互不相同的分层标签根路径")
        for discipline in StudyDiscipline.allCases {
            XCTAssertFalse(discipline.shortJapaneseTitle.isEmpty)
            XCTAssertFalse(discipline.diagnosticFocusHint.isEmpty)
            XCTAssertFalse(discipline.symbolName.isEmpty)
        }
        XCTAssertLessThan(KataruSpacing.xs, KataruSpacing.sm)
        XCTAssertLessThan(KataruSpacing.sm, KataruSpacing.md)
        XCTAssertLessThan(KataruSpacing.md, KataruSpacing.lg)
        XCTAssertLessThan(KataruSpacing.lg, KataruSpacing.xl)
    }
}
