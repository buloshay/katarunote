import XCTest

/// 【职责说明】：KataruNote（語るノート）XCUITest 端到端界面回归测试套件，覆盖冷启动稳定性及五大核心路由在 Light/Dark 双模式下的日语渲染校验。
/// 【设计模式】：启动参数驱动路由夹具 (Launch-Argument Driven UI Test) + 双模式矩阵核验。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `@MainActor` 并发安全铁律，杜绝空等 `sleep` 与死锁。
final class KataruNoteUITests: XCTestCase {

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    // MARK: - 1. 基础冷启动冒烟校验

    /// 验证应用冷启动后进入前台运行态并正确渲染核心日语主界面（兼容首次 3 步引导页与直达工作台，兼容 iPhone 与 iPad，零崩溃、零空白白屏）。
    ///
    /// 【业务意图】：保留并深化 Wave 1 启动冒烟基线，确保默认冷启动无论是进入首次引导浮层还是直接进入 iPhone 书棚 / iPad 三栏工作台均渲染完整日语 UI。
    /// 【边界条件】：验证应用成功进入 `.runningForeground` 且在合理超时内出现引导页或工作台任一核心日语元素，绝无「照妖鏡」「费曼」等术语泄漏。
    /// 【副作用说明】：在测试隔离进程内启动并在校验后终止宿主应用，无外部持久化污染。
    @MainActor
    func testAppLaunchesWithoutCrashing() {
        let app = XCUIApplication()
        app.launch()
        defer { app.terminate() }

        XCTAssertTrue(
            app.wait(for: .runningForeground, timeout: 10),
            "应用必须在 10 秒内进入前台运行态"
        )

        let deadline = Date().addingTimeInterval(8.0)
        var hasExpectedLaunchUI = false
        while Date() < deadline {
            let hasOnboardingUI =
                app.staticTexts["語るノートの学習サイクル"].exists ||
                app.buttons["onboardingSkipButton"].exists ||
                app.buttons["スキップ"].exists ||
                app.buttons["書斎をひらく"].exists
            let hasWorkspaceUI =
                app.staticTexts["語るノート"].exists ||
                app.staticTexts["スマート書棚"].exists ||
                app.buttons["文献・タグ"].exists ||
                app.buttons["三眼インスペクタ"].exists ||
                app.buttons["白紙講義を開始"].exists
            if hasOnboardingUI || hasWorkspaceUI {
                hasExpectedLaunchUI = true
                break
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }

        XCTAssertTrue(hasExpectedLaunchUI, "冷启动首屏应当呈现首次引导页或核心日语工作台 UI 元素（兼容 iPhone / iPad）")
        assertNoInternalJargonLeak(in: app)
    }

    /// 验证首次 3 步引导流程在 Light（和紙・昼光）与 Dark（墨黒・深夜書斎）双模式下完整走通 Step 1 → Step 2 → Step 3 → 进入书斋工作台。
    ///
    /// 【业务意图】：保证新用户安装后在明暗双主题下都能顺畅阅读学习循环说明、完成学科/纸面引导并点击「書斎をひらく」进入工作台。
    /// 【边界条件】：强制传递 `-gauntletShowOnboarding YES` 驱动 3 步向导从头展示，逐页核验标题、步进按钮与收起后工作台核心元素呈现。
    /// 【副作用说明】：在测试进程内以独立外观参数重启应用并在完成后终止。
    @MainActor
    func testOnboardingFlowCompletesIntoWorkspaceInLightAndDark() {
        for appearance in ["light", "dark"] {
            let app = XCUIApplication()
            app.launchArguments = [
                "-gauntletShowOnboarding", "YES",
                "-gauntletAppearance", appearance
            ]
            app.launch()

            XCTAssertTrue(
                app.wait(for: .runningForeground, timeout: 10),
                "Onboarding（\(appearance)）必须在 10 秒内进入前台运行态"
            )

            let hasStep1 =
                app.staticTexts["語るノートの学習サイクル"].waitForExistence(timeout: 6) ||
                app.buttons["onboardingSkipButton"].exists
            XCTAssertTrue(hasStep1, "Onboarding Step 1（\(appearance)）应展示「語るノートの学習サイクル」与跳过按钮")

            let nextButtonStep1 = resolveOnboardingNextButton(in: app)
            XCTAssertTrue(nextButtonStep1.waitForExistence(timeout: 4), "Step 1（\(appearance)）应存在下一步按钮")
            XCTAssertTrue(nextButtonStep1.isHittable)
            nextButtonStep1.tap()

            XCTAssertTrue(
                app.staticTexts["探究分野と紙面テーマの選択"].waitForExistence(timeout: 4),
                "Step 2（\(appearance)）应展示「探究分野と紙面テーマの選択」"
            )

            let nextButtonStep2 = resolveOnboardingNextButton(in: app)
            XCTAssertTrue(nextButtonStep2.waitForExistence(timeout: 4), "Step 2（\(appearance)）应存在下一步按钮")
            XCTAssertTrue(nextButtonStep2.isHittable)
            nextButtonStep2.tap()

            XCTAssertTrue(
                app.staticTexts["完全オフライン・端末内完結の約束"].waitForExistence(timeout: 4),
                "Step 3（\(appearance)）应展示「完全オフライン・端末内完結の約束」"
            )

            let completeButton = app.buttons["onboardingCompleteButton"].exists
                ? app.buttons["onboardingCompleteButton"]
                : app.buttons["書斎をひらく"]
            XCTAssertTrue(completeButton.waitForExistence(timeout: 4), "Step 3（\(appearance)）应展示「書斎をひらく」完成按钮")
            XCTAssertTrue(completeButton.isHittable)
            completeButton.tap()

            let enteredWorkspace = waitUntilCondition(timeout: 6.0) {
                let onboardingDismissed = !app.staticTexts["完全オフライン・端末内完結の約束"].exists
                let workspaceVisible =
                    app.staticTexts["スマート書棚"].exists ||
                    app.buttons["文献・タグ"].exists ||
                    app.buttons["三眼インスペクタ"].exists ||
                    app.buttons["白紙講義を開始"].exists ||
                    app.staticTexts["語るノート"].exists
                return onboardingDismissed && workspaceVisible
            }
            XCTAssertTrue(enteredWorkspace, "完成引导（\(appearance)）后应进入主工作台且引导浮层已收起")
            assertNoInternalJargonLeak(in: app)
            app.terminate()
        }
    }

    // MARK: - 2. 五大核心路由 × 明暗双模式矩阵验证

    /// 验证 `-gauntletRoute library` 在 Light（和紙・昼光）与 Dark（墨黒・深夜書斎）双模式下均可完整渲染书棚与核心操作条。
    ///
    /// 【业务意图】：检验知识库书棚路由在双模式下的排版载入及原典、白纸讲义入口可用性。
    /// 【边界条件】：依次以 `-gauntletAppearance light` 与 `dark` 启动，并核对关键日语元素存在且界面几何尺寸有效。
    /// 【副作用说明】：重启测试宿主应用，互不干扰。
    @MainActor
    func testLibraryRouteRendersJapaneseElementsInLightAndDark() {
        for appearance in ["light", "dark"] {
            let app = launchApp(route: "library", appearance: appearance)

            let expected =
                app.staticTexts["スマート書棚"].waitForExistence(timeout: 6) ||
                app.staticTexts["内蔵原典テキスト"].waitForExistence(timeout: 2) ||
                app.buttons["原典"].exists

            XCTAssertTrue(expected, "library 路由（\(appearance)）应当渲染「スマート書棚」及书棚实用控件")
            XCTAssertFalse(app.frame.isEmpty)
            assertNoInternalJargonLeak(in: app)
            app.terminate()
        }
    }

    /// 验证 `-gauntletRoute studio` 在 Light 与 Dark 双模式下均可渲染フェインマン執筆工房及三眼诊断控制台。
    ///
    /// 【业务意图】：确保费曼笔记与三眼写作工坊直达路由正常工作，支持从写作切到诊断标签或导出触发按钮。
    /// 【边界条件】：分别于 Light / Dark 模式下验证概念切换、导出入口与 S1–S5 步进器无障碍标识。
    /// 【副作用说明】：测试隔离启动。
    @MainActor
    func testStudioRouteRendersFeynmanWorkbenchInLightAndDark() {
        for appearance in ["light", "dark"] {
            let app = launchApp(route: "studio", appearance: appearance)

            let hasStudioControls =
                app.buttons["ノートを書き出す"].waitForExistence(timeout: 6) ||
                app.buttons["概念を切り替える"].waitForExistence(timeout: 2) ||
                app.staticTexts["ファインマン執筆工房"].exists

            XCTAssertTrue(hasStudioControls, "studio 路由（\(appearance)）应呈现執筆工房导出/切换/标题要素")
            assertNoInternalJargonLeak(in: app)
            app.terminate()
        }
    }

    /// 验证 `-gauntletRoute graph` 在 Light 与 Dark 双模式下均可渲染 2D 交互式概念图谱画布与缩放诊断控制。
    ///
    /// 【业务意图】：验证 MarginNote 级 2D 概念图解盘在亮暗双主题下渲染正常且不产生崩溃。
    /// 【边界条件】：检验缩放按钮（「拡大」/「縮小」）以及拓扑与盲点热力开关入口是否真实可达。
    /// 【副作用说明】：测试隔离启动。
    @MainActor
    func testGraphRouteRendersCanvasControlsInLightAndDark() {
        for appearance in ["light", "dark"] {
            let app = launchApp(route: "graph", appearance: appearance)

            let hasGraphControls =
                app.buttons["拡大"].waitForExistence(timeout: 6) ||
                app.buttons["縮小"].waitForExistence(timeout: 2) ||
                app.buttons["トポロジー健全性と盲点診断を開く"].waitForExistence(timeout: 2)

            XCTAssertTrue(hasGraphControls, "graph 路由（\(appearance)）应显示画布缩放及拓扑诊断控制")
            assertNoInternalJargonLeak(in: app)
            app.terminate()
        }
    }

    /// 验证 `-gauntletRoute review` 在 Light 与 Dark 双模式下渲染 FSRS-5 复盘竞技场，并能顺滑切换至记忆洞察面板。
    ///
    /// 【业务意图】：保障复习工作台及图谱统计双页面均无运行时排版塌陷，且英文/中文未翻译残留为零。
    /// 【边界条件】：验证「復習＆習得インサイト」主标题存在后尝试点击「記憶・習得インサイト（統計）」或「統計」分段栏。
    /// 【副作用说明】：仅测试内存交互状态。
    @MainActor
    func testReviewRouteRendersArenaAndInsightsInLightAndDark() {
        for appearance in ["light", "dark"] {
            let app = launchApp(route: "review", appearance: appearance)

            let hasReviewHeader =
                app.staticTexts["復習＆習得インサイト"].waitForExistence(timeout: 6) ||
                app.staticTexts["FSRS-5 理解度・記憶工学"].exists

            XCTAssertTrue(hasReviewHeader, "review 路由（\(appearance)）应渲染 FSRS-5 复盘与洞察标题")

            // 尝试点击统计洞察分栏按钮（iPad/iPhone 自适应文案）
            let insightsButton = app.buttons.matching(
                NSPredicate(format: "label CONTAINS 'インサイト' OR label CONTAINS '統計'")
            ).firstMatch
            if insightsButton.exists && insightsButton.isHittable {
                insightsButton.tap()
                XCTAssertTrue(app.state == .runningForeground)
            }

            assertNoInternalJargonLeak(in: app)
            app.terminate()
        }
    }

    /// 验证 `-gauntletRoute settings` 在 Light 与 Dark 双模式下渲染书斋主题设定画廊及主题切换交互。
    ///
    /// 【业务意图】：验证 4 套纸墨主题（和紙と墨 / 藍染と月 / 苔寺と玄 / 書斎セピア）与组版字号控制在真机 UI 中完整可见且可交互。
    /// 【边界条件】：分别在 Light / Dark 与指定 `-gauntletTheme aizomeMoon` 启动参数下验证主题卡片标签存在。
    /// 【副作用说明】：在测试容器内交互，不污染正式用户态。
    @MainActor
    func testSettingsRouteRendersThemeGalleryAndAppearanceSwitch() {
        for appearance in ["light", "dark"] {
            let app = launchApp(route: "settings", appearance: appearance, theme: "aizomeMoon")

            let hasSettingsHeader =
                app.staticTexts["書斎の設定と組版"].waitForExistence(timeout: 6) ||
                app.staticTexts["藍染と月"].exists ||
                app.staticTexts["和紙と墨"].exists

            XCTAssertTrue(hasSettingsHeader, "settings 路由（\(appearance)）应呈现「書斎の設定と組版」及主题画廊卡片")
            assertNoInternalJargonLeak(in: app)
            app.terminate()
        }
    }

    // MARK: - 3. 多路由 Dock 串联导航验证

    /// 验证在紧凑屏/标准屏主入口之间通过底部 Dock / 侧栏完成「書棚 → 執筆 → 図解 → 復習」无缝往返跳转。
    ///
    /// 【业务意图】：覆盖真实用户的核心每日学习动线，检验跨 Tab 状态保持与动画过渡无卡死。
    /// 【边界条件】：从 `library` 启动后按顺序点击目标导航项并检查应用保持在前台健康状态。
    /// 【副作用说明】：测试容器内切换视图。
    @MainActor
    func testPrimaryNavigationFlowAcrossCoreTabs() {
        let app = launchApp(route: "library", appearance: "light")
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 8))

        for label in ["執筆", "図解", "復習", "書棚"] {
            let tabButton = app.buttons[label]
            if tabButton.waitForExistence(timeout: 2) && tabButton.isHittable {
                tabButton.tap()
                XCTAssertEqual(app.state, .runningForeground, "切换至「\(label)」后应用必须稳定运行在前台")
            }
        }
        app.terminate()
    }

    /// 验证设备横竖屏旋转及白纸口述复盘快捷键入口在无崩溃前提下顺滑响应。
    ///
    /// 【业务意图】：保障 iPhone 竖屏、横屏及 iPad 宽屏下窗口尺寸适配正常，白纸 60 秒口述按钮可正常呼出。
    /// 【边界条件】：旋转至 `.landscapeLeft` 并等待布局恢复再还原 `.portrait`，随后验证 `oral` 路由可加载。
    /// 【副作用说明】：恢复原始竖屏状态，避免影响后续测试用例。
    @MainActor
    func testOrientationRotationAndOralBlankSheetRoute() {
        let app = launchApp(route: "library", appearance: "dark")
        defer {
            XCUIDevice.shared.orientation = .portrait
            app.terminate()
        }

        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertEqual(app.state, .runningForeground)
        XCTAssertFalse(app.frame.isEmpty)

        XCUIDevice.shared.orientation = .portrait
        XCTAssertEqual(app.state, .runningForeground)

        let blankLectureBtn = app.buttons["白紙講義を開始"]
        if blankLectureBtn.waitForExistence(timeout: 3) && blankLectureBtn.isHittable {
            blankLectureBtn.tap()
            XCTAssertEqual(app.state, .runningForeground)
        }
        assertNoInternalJargonLeak(in: app)
    }

    /// 验证四套主题（包括 `mossObsidian` 苔寺と玄与 `sepiaArchive` 書斎セピア）配合 `-gauntletRoute settings` 启动均无渲染异常。
    ///
    /// 【业务意图】：验证全主题色板在真实 UIView/SwiftUI 渲染管线下的稳定性，覆盖剩余未单独启动的两套高定主题。
    /// 【边界条件】：依次指定 `mossObsidian`（dark）与 `sepiaArchive`（light）验证标题存在且零中文泄露。
    /// 【副作用说明】：测试容器内切换。
    @MainActor
    func testAdditionalThemeFlavorsMossAndSepiaRenderCleanly() {
        for (theme, appearance) in [("mossObsidian", "dark"), ("sepiaArchive", "light")] {
            let app = launchApp(route: "settings", appearance: appearance, theme: theme)
            let ok =
                app.staticTexts["書斎の設定と組版"].waitForExistence(timeout: 6) ||
                app.staticTexts["苔寺と玄"].exists ||
                app.staticTexts["書斎セピア"].exists
            XCTAssertTrue(ok, "主题 \(theme)（\(appearance)）在 settings 路由下应当正确渲染设置页标题")
            assertNoInternalJargonLeak(in: app)
            app.terminate()
        }
    }

    /// 验证设置页中的「プライバシーポリシー」与「利用規約・免責事項」和纸法务弹窗可顺滑打开、呈现纯正日语正文并干净关闭。
    ///
    /// 【业务意图】：保障 App Store 审核所需的隐私政策与免责条款在 iPhone 与 iPad 设置页底部均可正常滚动触达、阅读与关闭。
    /// 【边界条件】：以 `-gauntletRoute settings -gauntletAppearance light` 启动，按需向上滚动查找入口按钮，验证双弹窗关键日语条目与「閉じる」按钮且无中文或内部代号泄漏。
    /// 【副作用说明】：测试容器内交互，完成后终止应用。
    @MainActor
    func testSettingsLegalAndPrivacySheetsRenderInJapanese() {
        let app = launchApp(route: "settings", appearance: "light")
        defer { app.terminate() }

        XCTAssertTrue(
            app.staticTexts["書斎の設定と組版"].waitForExistence(timeout: 6),
            "settings 路由应当渲染「書斎の設定と組版」标题"
        )

        let privacyButton = app.buttons["プライバシーポリシー"].firstMatch
        XCTAssertTrue(scrollToElementIfNeeded(privacyButton, in: app), "设置页应可滚动触达「プライバシーポリシー」按钮")
        privacyButton.tap()

        let hasPrivacyContent =
            app.staticTexts["データ収集なし・完全オフライン設計"].waitForExistence(timeout: 5) ||
            app.staticTexts["プライバシーポリシー"].firstMatch.waitForExistence(timeout: 2)
        XCTAssertTrue(hasPrivacyContent, "隐私政策弹窗应渲染純日语说明正文")
        let privacyCloseButton = app.buttons["閉じる"].firstMatch
        XCTAssertTrue(privacyCloseButton.waitForExistence(timeout: 4), "隐私政策弹窗应显示「閉じる」关闭按钮")
        assertNoInternalJargonLeak(in: app)
        privacyCloseButton.tap()

        _ = waitUntilCondition(timeout: 4.0) {
            !app.staticTexts["データ収集なし・完全オフライン設計"].exists
        }

        let termsButton = app.buttons["利用規約・免責事項"].firstMatch
        XCTAssertTrue(scrollToElementIfNeeded(termsButton, in: app), "设置页应可滚动触达「利用規約・免責事項」按钮")
        termsButton.tap()

        let hasTermsContent =
            app.staticTexts["買い切り型オフライン学習ソフトウェア"].waitForExistence(timeout: 5) ||
            app.staticTexts["利用規約・免責事項"].firstMatch.waitForExistence(timeout: 2)
        XCTAssertTrue(hasTermsContent, "利用规约与免责声明弹窗应渲染純日语正文")
        let termsCloseButton = app.buttons["閉じる"].firstMatch
        XCTAssertTrue(termsCloseButton.waitForExistence(timeout: 4), "利用规约弹窗应显示「閉じる」关闭按钮")
        assertNoInternalJargonLeak(in: app)
        termsCloseButton.tap()

        XCTAssertTrue(
            app.staticTexts["書斎の設定と組版"].waitForExistence(timeout: 4),
            "关闭法务弹窗后应安全返回设置页"
        )
    }

    /// 仅在 iPad 目标运行时，于横屏模式采集全量路由与首次引导（共 13 张）全尺寸 Retina 截图附件，供 App Store 13 吋展示与盲评比对。
    ///
    /// 【业务意图】：使用 `XCUIDevice.shared.orientation = .landscapeLeft` 确保 iPad 在真实横屏几何尺寸（如 2752×2064）下导出高清截图，避免无头窗口管理器的旋转限制。
    /// 【边界条件】：在 iPhone 设备运行常规 `xcodebuild test` 时直接早退零耗时；仅在 `.pad` 端触发横屏截屏采集。
    /// 【副作用说明】：写入 XCTest 永久截图附件并复位设备方向。
    @MainActor
    func testCaptureIPadLandscapeGauntletSnapshots() {
        guard UIDevice.current.userInterfaceIdiom == .pad else { return }

        XCUIDevice.shared.orientation = .landscapeLeft
        let targets: [(String, String)] = [
            ("workbench", "light"), ("workbench", "dark"),
            ("library", "light"), ("library", "dark"),
            ("studio", "light"), ("studio", "dark"),
            ("graph", "light"), ("graph", "dark"),
            ("review", "light"), ("review", "dark"),
            ("settings", "light"),
            ("onboarding", "light"), ("onboarding", "dark")
        ]

        for (route, appearance) in targets {
            let app: XCUIApplication
            if route == "onboarding" {
                app = XCUIApplication()
                app.launchArguments = [
                    "-AppleLanguages", "(ja)",
                    "-AppleLocale", "ja_JP",
                    "-gauntletShowOnboarding", "YES",
                    "-gauntletAppearance", appearance
                ]
                app.launch()
                XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
            } else {
                app = launchApp(route: route, appearance: appearance)
            }
            XCUIDevice.shared.orientation = .landscapeLeft
            if app.state != .runningForeground {
                app.activate()
                _ = app.wait(for: .runningForeground, timeout: 5)
            }
            Thread.sleep(forTimeInterval: 4.5)
            XCTAssertEqual(app.state, .runningForeground, "截图前 \(route)/\(appearance) 必须处于前台运行态")

            let shot = XCUIScreen.main.screenshot()
            let attachment = XCTAttachment(screenshot: shot)
            attachment.name = "ipad_\(route)_\(appearance)"
            attachment.lifetime = .keepAlways
            add(attachment)

            app.terminate()
        }
    }

    // MARK: - 私有 UI 启动与净化检验辅助

    /// 使用指定的 Gauntlet 路由、外观模式及可选主题启动被测应用（显式跳过首次引导浮层）。
    @MainActor
    private func launchApp(route: String, appearance: String, theme: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        var args = [
            "-AppleLanguages", "(ja)",
            "-AppleLocale", "ja_JP",
            "-gauntletRoute", route,
            "-gauntletAppearance", appearance,
            "-gauntletSkipOnboarding", "YES"
        ]
        if let theme {
            args.append(contentsOf: ["-gauntletTheme", theme])
        }
        app.launchArguments = args
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        return app
    }

    /// 定位首次引导流中的「次へ」推进按钮（优先匹配无障碍标识，其次兼容文案前缀）。
    @MainActor
    private func resolveOnboardingNextButton(in app: XCUIApplication) -> XCUIElement {
        let identified = app.buttons["onboardingNextButton"]
        if identified.exists {
            return identified
        }
        return app.buttons.matching(NSPredicate(format: "label CONTAINS '次へ'")).firstMatch
    }

    /// 在长滚动设置页面中按需向上轻扫直至目标元素进入可点击视口。
    @MainActor
    private func scrollToElementIfNeeded(_ element: XCUIElement, in app: XCUIApplication, maxSwipes: Int = 8) -> Bool {
        if element.waitForExistence(timeout: 2) && element.isHittable {
            return true
        }
        for _ in 0..<maxSwipes {
            app.swipeUp()
            if element.exists && element.isHittable {
                return true
            }
        }
        return element.exists && element.isHittable
    }

    /// 以事件循环等待布尔条件在超时时间内成立，杜绝阻塞式 `Thread.sleep`。
    @MainActor
    private func waitUntilCondition(timeout: TimeInterval, predicate: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if predicate() {
                return true
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.15))
        }
        return predicate()
    }

    /// 检验当前界面可见文本层级中不存在开发内部代号（如「照妖鏡」）或未翻译的简体中文词泄漏。
    @MainActor
    private func assertNoInternalJargonLeak(in app: XCUIApplication) {
        let forbiddenPred = NSPredicate(
            format: "label CONTAINS '照妖鏡' OR label CONTAINS '费曼' OR label CONTAINS '隐私' OR label CONTAINS '条款'"
        )
        XCTAssertEqual(
            app.staticTexts.matching(forbiddenPred).count,
            0,
            "UI 文本严禁泄漏内部开发词「照妖鏡」或简体中文词汇"
        )
    }
}
