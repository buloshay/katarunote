import AppIntents
import Foundation
import SwiftData
import XCTest
@testable import KataruNote

/// 【职责说明】：App Store 上架合规性、隐私清单、三眼评分量纲一致性、深链与 AppIntent 路由桥接、Widget 快照、备份恢复与数据重置测试套件。
/// 【设计模式】：合规门禁断言 (App Store Compliance Gate) + 内存沙盒往返检验 (In-Memory Round-Trip Verification)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `@MainActor` 严格并发安全契约，零磁盘或网络外部副作用。
final class AppStoreReadinessTests: XCTestCase {

    // MARK: - 1. PrivacyInfo.xcprivacy 隐私清单合规校验

    /// 验证 `PrivacyInfo.xcprivacy` 明确声明不追踪、不收集个人数据，且完整包含 App Group `UserDefaults` 与文件时间戳 API 声明原因。
    ///
    /// 【业务意图】：满足 Apple App Store Review 隐私清单（Required Reason API）审核要求，防止因遗漏 `CA92.1`、`1C8F.1` 或 `C617.1` 被拒审。
    /// 【边界条件】：优先从 `Bundle.main` 读取打包后的清单文件；若宿主测试包未直接挂载资源路径，则回退读取仓库 `Resources/PrivacyInfo.xcprivacy`。
    /// 【副作用说明】：只读解析本地 plist 文件，无状态修改。
    func testPrivacyManifestContainsRequiredAppGroupAndFileTimestampReasons() throws {
        let fallbackPath = "/Users/xia/mobile_project/katarunote/Resources/PrivacyInfo.xcprivacy"
        let manifestURL = Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy")
            ?? URL(fileURLWithPath: fallbackPath)

        XCTAssertTrue(
            FileManager.default.fileExists(atPath: manifestURL.path),
            "必须存在 PrivacyInfo.xcprivacy 文件：\(manifestURL.path)"
        )

        let data = try Data(contentsOf: manifestURL)
        let rawPlist = try PropertyListSerialization.propertyList(from: data, options: [], format: nil)
        let plist = try XCTUnwrap(rawPlist as? [String: Any], "PrivacyInfo.xcprivacy 顶层必须是 Dictionary")

        let tracking = try XCTUnwrap(plist["NSPrivacyTracking"] as? Bool)
        XCTAssertFalse(tracking, "NSPrivacyTracking 必须为 false")

        let collectedTypes = try XCTUnwrap(plist["NSPrivacyCollectedDataTypes"] as? [Any])
        XCTAssertTrue(collectedTypes.isEmpty, "完全离线应用不得收集任何个人数据类型")

        let accessedTypes = try XCTUnwrap(plist["NSPrivacyAccessedAPITypes"] as? [[String: Any]])

        let userDefaultsEntry = try XCTUnwrap(
            accessedTypes.first { ($0["NSPrivacyAccessedAPIType"] as? String) == "NSPrivacyAccessedAPICategoryUserDefaults" },
            "必须声明 NSPrivacyAccessedAPICategoryUserDefaults"
        )
        let userDefaultsReasons = try XCTUnwrap(userDefaultsEntry["NSPrivacyAccessedAPITypeReasons"] as? [String])
        XCTAssertTrue(userDefaultsReasons.contains("CA92.1"), "UserDefaults 必须包含主应用自身读写原因 CA92.1")
        XCTAssertTrue(userDefaultsReasons.contains("1C8F.1"), "UserDefaults 必须包含 App Group 共享读写原因 1C8F.1")

        let fileTimestampEntry = try XCTUnwrap(
            accessedTypes.first { ($0["NSPrivacyAccessedAPIType"] as? String) == "NSPrivacyAccessedAPICategoryFileTimestamp" },
            "必须声明 NSPrivacyAccessedAPICategoryFileTimestamp"
        )
        let fileTimestampReasons = try XCTUnwrap(fileTimestampEntry["NSPrivacyAccessedAPITypeReasons"] as? [String])
        XCTAssertTrue(fileTimestampReasons.contains("C617.1"), "FileTimestamp 必须包含应用沙盒文件时间戳访问原因 C617.1")
    }

    // MARK: - 2. 主应用 Info.plist 上架元数据合规校验

    /// 验证宿主应用 `KataruNote.app` 的 `Info.plist` 在加密豁免、纯日语本地化、权限说明及 URL Scheme 上符合 App Store 规范。
    ///
    /// 【业务意图】：借助 `TEST_HOST` 直接检验真机打包产物的 `Bundle.main.infoDictionary`，阻断多语言误暴露、空白权限描述或深链缺失。
    /// 【边界条件】：验证 `ITSAppUsesNonExemptEncryption == false`、`CFBundleLocalizations` 仅含 `"ja"` 不含 `"en"`、麦克风与语音识别权限均提及终端/离线解析，以及注册 `"katarunote"` Scheme。
    /// 【副作用说明】：只读访问 `Bundle.main.infoDictionary`。
    func testMainAppBundleInfoPlistAppStoreCompliance() throws {
        let info = try XCTUnwrap(Bundle.main.infoDictionary, "Bundle.main.infoDictionary 不应为空")

        let usesNonExemptEncryption = try XCTUnwrap(info["ITSAppUsesNonExemptEncryption"] as? Bool)
        XCTAssertFalse(usesNonExemptEncryption, "ITSAppUsesNonExemptEncryption 必须设为 false")

        let localizations = try XCTUnwrap(info["CFBundleLocalizations"] as? [String])
        XCTAssertTrue(localizations.contains("ja"), "CFBundleLocalizations 必须包含 ja")
        XCTAssertFalse(localizations.contains("en"), "纯日语应用不应在 CFBundleLocalizations 暴露 en")

        let micDescription = try XCTUnwrap(info["NSMicrophoneUsageDescription"] as? String)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        XCTAssertFalse(micDescription.isEmpty, "NSMicrophoneUsageDescription 不能为空")
        XCTAssertTrue(
            micDescription.contains("端末") || micDescription.contains("解析") || micDescription.contains("オフライン"),
            "NSMicrophoneUsageDescription 必须用日语阐明端末内解析或离线处理承诺：\(micDescription)"
        )

        let speechDescription = try XCTUnwrap(info["NSSpeechRecognitionUsageDescription"] as? String)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        XCTAssertFalse(speechDescription.isEmpty, "NSSpeechRecognitionUsageDescription 不能为空")
        XCTAssertTrue(
            speechDescription.contains("端末") || speechDescription.contains("解析") || speechDescription.contains("オフライン"),
            "NSSpeechRecognitionUsageDescription 必须用日语阐明端末内识别或离线处理承诺：\(speechDescription)"
        )

        let urlTypes = try XCTUnwrap(info["CFBundleURLTypes"] as? [[String: Any]])
        let registeredSchemes = urlTypes.flatMap { ($0["CFBundleURLSchemes"] as? [String]) ?? [] }
        XCTAssertTrue(
            registeredSchemes.contains("katarunote"),
            "CFBundleURLTypes 必须注册 katarunote URL Scheme"
        )
    }

    // MARK: - 3. 三眼诊断分值域与百分制缩放一致性校验

    /// 验证 `tripleFilter.evaluate(...)` 对真实种子概念输出的三轴分数处于 `0.0...1.0`、总分处于 `0.0...100.0`，且百分制缩放与加权校准一致。
    ///
    /// 【业务意图】：彻底防止三轴评分因百分制与小数归一化混用导致 UI 出现 `0 / 0 / 1` 坍缩退化回归。
    /// 【边界条件】：在内存容器上引导全量 24 条种子概念并逐条核验三轴域、百分制放大值、加权校准公式与 L2/L3 实质下限。
    /// 【副作用说明】：仅使用纯内存 `KataruAppContainer(inMemory: true)`，无磁盘写入。
    @MainActor
    func testTripleAxisScoreDomainAndPercentageConsistency() throws {
        let container = KataruAppContainer(inMemory: true)
        try container.concreteRepository.bootstrapSeedDataIfNeeded()
        let concepts = try container.concreteRepository.fetchConcepts(in: nil)
        XCTAssertEqual(concepts.count, 24)

        var nonCollapsedSeedCount = 0

        for concept in concepts {
            let report = container.tripleFilter.evaluate(
                concept: concept,
                draftText: concept.markdownDraft,
                audience: concept.targetAudience
            )

            XCTAssertTrue((0.0...1.0).contains(report.clarityScore), "clarityScore 必须归一化在 0.0...1.0：\(concept.title)")
            XCTAssertTrue((0.0...1.0).contains(report.causalClosureScore), "causalClosureScore 必须归一化在 0.0...1.0：\(concept.title)")
            XCTAssertTrue((0.0...1.0).contains(report.boundaryCompletenessScore), "boundaryCompletenessScore 必须归一化在 0.0...1.0：\(concept.title)")
            XCTAssertTrue((0.0...100.0).contains(report.overallFeynmanScore), "overallFeynmanScore 必须处于 0.0...100.0：\(concept.title)")

            let clarityPercent = report.clarityScore * 100.0
            let causalPercent = report.causalClosureScore * 100.0
            let boundaryPercent = report.boundaryCompletenessScore * 100.0

            XCTAssertTrue((0.0...100.0).contains(clarityPercent))
            XCTAssertTrue((0.0...100.0).contains(causalPercent))
            XCTAssertTrue((0.0...100.0).contains(boundaryPercent))

            let expectedOverall = Self.expectedCalibratedOverallScore(
                clarityScore: report.clarityScore,
                causalScore: report.causalClosureScore,
                boundaryScore: report.boundaryCompletenessScore,
                mastery: report.recommendedMastery
            )

            XCTAssertEqual(
                report.overallFeynmanScore,
                expectedOverall,
                accuracy: 1e-4,
                "三轴百分制加权校准期望应与 overallFeynmanScore 严格一致：\(concept.title)"
            )

            // 统计并校验非 L1 刻意劣质草稿的种子概念均获得真实非坍缩百分制评分（拦截 0/0/1 缩放退化）
            if clarityPercent > 15.0 && causalPercent > 15.0 && boundaryPercent > 15.0 {
                nonCollapsedSeedCount += 1
            }
        }

        XCTAssertGreaterThanOrEqual(
            nonCollapsedSeedCount,
            10,
            "种子库中绝大多数实质概念的三轴百分比均应显著高于 15%，严禁退化为 0/0/1"
        )

        // 选取一条真实 L3 种子概念并验证其三轴分值远超 0/0/1 下限，且以纯平易因果反例稿评估可稳定达标 L2+
        let realL3Concept = try XCTUnwrap(
            concepts.first(where: { $0.masteryLevel == .l3TransferMastery }) ?? concepts.first
        )
        let realReport = container.tripleFilter.evaluate(
            concept: realL3Concept,
            draftText: realL3Concept.markdownDraft,
            audience: realL3Concept.targetAudience
        )
        XCTAssertGreaterThan(realReport.clarityScore * 100.0, 20.0)
        XCTAssertGreaterThan(realReport.causalClosureScore * 100.0, 20.0)
        XCTAssertGreaterThan(realReport.boundaryCompletenessScore * 100.0, 20.0)

        var plainITConcept = try XCTUnwrap(
            concepts.first(where: { $0.discipline == .appliedIT }) ?? concepts.first
        )
        plainITConcept.checkpoints = []
        let plainCausalDraft = """
        たとえばノートを1冊だけ置いた部屋で、2人が同じページに同時に文字を書くと文章がごちゃごちゃに混ざってしまう。
        そのため、誰か1人が書いている間は扉に札を掛けて次の人を待たせる仕組みがある。
        つまりこの順番待ちのおかげで、途中の書き損じが消えて記録が壊れるのを防げるからだ。
        ただし、見るだけの人同士であれば中身を書き換えないため、例外として待たせずにそのまま読める。
        一方で互いに待ち合って全員が動けなくなる限界が起きたときは、一方をやり直すことで全体を守る。
        """
        let highMasteryReport = container.tripleFilter.evaluate(
            concept: plainITConcept,
            draftText: plainCausalDraft,
            audience: .highSchoolPeer
        )
        XCTAssertTrue((0.0...1.0).contains(highMasteryReport.clarityScore))
        XCTAssertTrue((0.0...1.0).contains(highMasteryReport.causalClosureScore))
        XCTAssertTrue((0.0...1.0).contains(highMasteryReport.boundaryCompletenessScore))
        XCTAssertGreaterThan(highMasteryReport.clarityScore * 100.0, 60.0)
        XCTAssertGreaterThan(highMasteryReport.causalClosureScore * 100.0, 60.0)
        XCTAssertGreaterThan(highMasteryReport.boundaryCompletenessScore * 100.0, 60.0)
        XCTAssertGreaterThanOrEqual(highMasteryReport.overallFeynmanScore, 60.0)
        XCTAssertEqual(
            highMasteryReport.overallFeynmanScore,
            Self.expectedCalibratedOverallScore(
                clarityScore: highMasteryReport.clarityScore,
                causalScore: highMasteryReport.causalClosureScore,
                boundaryScore: highMasteryReport.boundaryCompletenessScore,
                mastery: highMasteryReport.recommendedMastery
            ),
            accuracy: 1e-4
        )
    }

    private static func expectedCalibratedOverallScore(
        clarityScore: Double,
        causalScore: Double,
        boundaryScore: Double,
        mastery: MasteryLevel
    ) -> Double {
        let rawWeighted = min(
            100.0,
            max(0.0, (clarityScore * 0.35 + causalScore * 0.40 + boundaryScore * 0.25) * 100.0)
        )
        let adjusted: Double
        switch mastery {
        case .l0Unstarted:
            adjusted = min(24.0, rawWeighted)
        case .l1JargonEcho:
            adjusted = min(58.0, max(20.0, rawWeighted))
        case .l2CausalClosure:
            adjusted = min(84.0, max(60.0, rawWeighted))
        case .l3TransferMastery:
            adjusted = min(100.0, max(82.0, rawWeighted))
        }
        return (adjusted * 10.0).rounded() / 10.0
    }

    // MARK: - 4. LaunchDirective 引导控制与路由默认值解析

    /// 验证 `LaunchDirective` 对 `-gauntletSkipOnboarding`、`-gauntletShowOnboarding`、`-gauntletRoute` 隐式跳过及纯净冷启动默认值的解析精度。
    ///
    /// 【业务意图】：保障常规用户首次冷启动展示 3 步引导页，同时确保指定路由的自动化验证不会被引导浮层遮挡。
    /// 【边界条件】：覆盖空参数冷启动、显式跳过、显式强制展示、仅指定 `-gauntletRoute` 隐式跳过，以及路由与 `-gauntletShowOnboarding YES` 叠加优先级。
    /// 【副作用说明】：纯无状态命令行参数数组解析。
    func testLaunchDirectiveOnboardingFlagsAndRouteDefaults() {
        let cleanLaunch = LaunchDirective.parseFromProcessArguments(["KataruNote"])
        XCTAssertFalse(cleanLaunch.skipOnboarding, "纯净冷启动默认不应跳过首次引导")
        XCTAssertFalse(cleanLaunch.forceShowOnboarding)
        XCTAssertNil(cleanLaunch.initialDestination)

        let explicitSkip = LaunchDirective.parseFromProcessArguments([
            "KataruNote", "-gauntletSkipOnboarding", "YES"
        ])
        XCTAssertTrue(explicitSkip.skipOnboarding)
        XCTAssertFalse(explicitSkip.forceShowOnboarding)

        let explicitShow = LaunchDirective.parseFromProcessArguments([
            "KataruNote", "-gauntletShowOnboarding", "YES"
        ])
        XCTAssertTrue(explicitShow.forceShowOnboarding)
        XCTAssertFalse(explicitShow.skipOnboarding)

        let routeOnly = LaunchDirective.parseFromProcessArguments([
            "KataruNote", "-gauntletRoute", "settings"
        ])
        XCTAssertEqual(routeOnly.initialDestination, .settings)
        XCTAssertTrue(routeOnly.skipOnboarding, "指定 -gauntletRoute 且未强制显示引导时应隐式 skipOnboarding = true")
        XCTAssertFalse(routeOnly.forceShowOnboarding)

        let routeWithForcedShow = LaunchDirective.parseFromProcessArguments([
            "KataruNote", "-gauntletRoute", "library", "-gauntletShowOnboarding", "YES"
        ])
        XCTAssertEqual(routeWithForcedShow.initialDestination, .library)
        XCTAssertTrue(routeWithForcedShow.forceShowOnboarding)
        XCTAssertFalse(routeWithForcedShow.skipOnboarding, "显式 -gauntletShowOnboarding YES 时不应再隐式置位 skipOnboarding")
    }

    // MARK: - 5. AppRouter 全深链与 AppIntentRouteBridge 调度验证

    /// 验证 `AppRouter` 全部 8 条 `katarunote://` 深链路由解析及 `AppIntentRouteBridge` + `StartBlankFeynmanIntent` 的队列消费闭环。
    ///
    /// 【业务意图】：确保小组件点击、Siri 捷径与系统快捷键均可准确无误地唤起对应子工作台与白纸 60 秒复盘流程。
    /// 【边界条件】：逐一检验 `recall`/`review`/`oral`/`studio`/`graph`/`workbench`/`settings`/`library`，并在 `@MainActor` 下异步触发 `StartBlankFeynmanIntent().perform()` 验证消费幂等清空。
    /// 【副作用说明】：消费完成后会清空 `AppIntentRouteBridge.shared` 挂起状态，不残留污染。
    @MainActor
    func testAppRouterDeepLinksAndIntentBridge() async throws {
        // 清理可能残余的桥接状态，保证测试独立性
        let drainRouter = AppRouter(initialDestination: .library)
        AppIntentRouteBridge.shared.consumePendingRoute(into: drainRouter)

        let router = AppRouter(initialDestination: .library)

        // 1. katarunote://recall -> 唤起白纸再现并切换至 review
        router.handleDeepLink(try XCTUnwrap(URL(string: "katarunote://recall")))
        XCTAssertTrue(router.isBlankRecallPresented)
        XCTAssertEqual(router.selectedDestination, .review)

        // 2. 其余全部合法路由映射校验
        let expectedRoutes: [(String, AppDestination)] = [
            ("review", .review),
            ("oral", .oral),
            ("studio", .studio),
            ("graph", .graph),
            ("workbench", .workbench),
            ("settings", .settings),
            ("library", .library)
        ]
        for (path, expectedDestination) in expectedRoutes {
            let url = try XCTUnwrap(URL(string: "katarunote://\(path)"))
            router.handleDeepLink(url)
            XCTAssertEqual(router.selectedDestination, expectedDestination, "深链 \(url.absoluteString) 应路由至 \(expectedDestination)")
        }
        XCTAssertTrue(router.isThreePaneWorkbenchActive, "进入 workbench 后应激活三栏工作台标记")

        // 3. 验证路径携带概念 UUID 时可锚定 selectedConceptId
        let targetConceptId = UUID()
        let conceptDeepLink = try XCTUnwrap(URL(string: "katarunote://studio/\(targetConceptId.uuidString)"))
        router.handleDeepLink(conceptDeepLink)
        XCTAssertEqual(router.selectedDestination, .studio)
        XCTAssertEqual(router.selectedConceptId, targetConceptId)

        // 4. AppIntentRouteBridge 入队、通知分发与消费校验
        // 在 TEST_HOST=KataruNote.app 运行环境中，KataruNoteApp 的 .onReceive 监听会在通知发出时立即消费 pending 状态；
        // 因此通过 XCTNSNotificationExpectation 核验通知派发，同时在仍挂起时主动消费或在已消费后核验桥接清空幂等性。
        let enqueueNotificationExpectation = XCTNSNotificationExpectation(
            name: AppIntentRouteBridge.routeRequestedNotification,
            object: nil
        )
        AppIntentRouteBridge.shared.enqueueRoute(destination: .oral, openBlankRecall: true)
        await fulfillment(of: [enqueueNotificationExpectation], timeout: 2.0)

        let bridgeConsumerRouter = AppRouter(initialDestination: .library)
        if AppIntentRouteBridge.shared.pendingDestination != nil {
            XCTAssertEqual(AppIntentRouteBridge.shared.pendingDestination, .oral)
            XCTAssertTrue(AppIntentRouteBridge.shared.pendingBlankRecall)
            AppIntentRouteBridge.shared.consumePendingRoute(into: bridgeConsumerRouter)
            XCTAssertEqual(bridgeConsumerRouter.selectedDestination, .oral)
            XCTAssertTrue(bridgeConsumerRouter.isBlankRecallPresented)
        } else {
            AppIntentRouteBridge.shared.consumePendingRoute(into: bridgeConsumerRouter)
            XCTAssertEqual(bridgeConsumerRouter.selectedDestination, .library, "空挂起态下 consumePendingRoute 应保持原路由不变")
        }
        XCTAssertNil(AppIntentRouteBridge.shared.pendingDestination, "消费完成后必须清空挂起路由")
        XCTAssertFalse(AppIntentRouteBridge.shared.pendingBlankRecall)

        // 5. StartBlankFeynmanIntent().perform() 集成测试
        let intentNotificationExpectation = XCTNSNotificationExpectation(
            name: AppIntentRouteBridge.routeRequestedNotification,
            object: nil
        )
        _ = try await StartBlankFeynmanIntent().perform()
        await fulfillment(of: [intentNotificationExpectation], timeout: 2.0)

        let intentRouter = AppRouter(initialDestination: .library)
        if AppIntentRouteBridge.shared.pendingDestination != nil {
            XCTAssertEqual(AppIntentRouteBridge.shared.pendingDestination, .oral)
            XCTAssertTrue(AppIntentRouteBridge.shared.pendingBlankRecall)
            AppIntentRouteBridge.shared.consumePendingRoute(into: intentRouter)
            XCTAssertEqual(intentRouter.selectedDestination, .oral)
            XCTAssertTrue(intentRouter.isBlankRecallPresented)
        }
        XCTAssertNil(AppIntentRouteBridge.shared.pendingDestination)
        XCTAssertFalse(AppIntentRouteBridge.shared.pendingBlankRecall)
    }

    // MARK: - 6. SharedWidgetSnapshot 与 KataruBackupEnvelope 往返校验

    /// 验证 `SharedWidgetSnapshot` 的 JSON 编解码保真度以及基于内存 `SwiftDataConceptRepository` 的备份导出、摘要预检与还原闭环。
    ///
    /// 【业务意图】：保障小组件共享快照数据与用户全量 JSON 备份在导出、校验和还原链路中零失真、零遗漏。
    /// 【边界条件】：验证 ISO-8601 日期精度、`masteryRatio` 边界计算、`KataruBackupEnvelope.inspect(data:)` 统计汇总与删除后完整还原。
    /// 【副作用说明】：全部运行于内存容器与纯值编解码，不污染本地正式数据库或 UserDefaults。
    @MainActor
    func testSharedWidgetSnapshotAndBackupEnvelopeRoundTrip() throws {
        // 1. SharedWidgetSnapshot Codable 往返
        let referenceTime = Date(timeIntervalSince1970: 1_760_000_000)
        let originalSnapshot = SharedWidgetSnapshot(
            dueReviewCount: 5,
            masteredL3Count: 9,
            totalConceptCount: 24,
            streakDays: 14,
            featuredConceptTitle: "排他制御とデッドロック回避",
            featuredDisciplineTitle: "応用情報・IT設計",
            featuredPromptQuestion: "なぜ待機グラフに閉路ができると処理が進まなくなるのですか？",
            featuredMasteryLabel: "L2 因果閉環",
            updatedAt: referenceTime
        )

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let snapshotData = try encoder.encode(originalSnapshot)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decodedSnapshot = try decoder.decode(SharedWidgetSnapshot.self, from: snapshotData)

        XCTAssertEqual(decodedSnapshot, originalSnapshot)
        XCTAssertEqual(decodedSnapshot.masteryRatio, 9.0 / 24.0, accuracy: 1e-6)
        XCTAssertFalse(SharedWidgetSnapshot.fallbackSample.featuredConceptTitle.isEmpty)

        // 2. 内存仓库备份导出 -> inspect -> 变更库后完整恢复
        let modelContainer = try KataruModelContainerFactory.makeInMemoryContainer()
        let repository = SwiftDataConceptRepository(container: modelContainer)
        try repository.bootstrapSeedDataIfNeeded()

        let decks = try repository.fetchDecks()
        let firstDeck = try XCTUnwrap(decks.first)
        let customConcept = ConceptUnit(
            deckId: firstDeck.id,
            title: "バックアップ往復検証概念",
            rubyTitle: "ばっくあっぷおうふく",
            discipline: firstDeck.discipline,
            coreThesis: "JSON 書き出し後に削除しても復元で完全に戻ることを確認する。",
            markdownDraft: "元の手順から結果まで自分の言葉でつなげるため、復元後も同じ内容が保たれる。"
        )
        try repository.createConcept(customConcept)

        var customizedProfile = try repository.fetchProfile()
        customizedProfile.themeFlavor = .mossObsidian
        customizedProfile.hasCompletedOnboarding = true
        customizedProfile.dailyTargetMinutes = 45
        try repository.saveProfile(customizedProfile)

        let exportedData = try repository.exportBackupJSON()
        let inspection = try KataruBackupEnvelope.inspect(data: exportedData)
        XCTAssertEqual(inspection.schemaVersion, KataruBackupEnvelope.currentSchemaVersion)
        XCTAssertEqual(inspection.deckCount, 6)
        XCTAssertEqual(inspection.conceptCount, 25)
        XCTAssertEqual(inspection.graphCount, 6)
        XCTAssertGreaterThan(inspection.reviewLogCount, 0)
        XCTAssertFalse(inspection.checksumPreview.isEmpty)

        // 删除新增概念并改写配置，随后用导出包执行还原
        try repository.deleteConcept(id: customConcept.id)
        XCTAssertEqual(try repository.fetchConcepts(in: nil).count, 24)

        var alteredProfile = try repository.fetchProfile()
        alteredProfile.themeFlavor = .wasiSumi
        alteredProfile.dailyTargetMinutes = 10
        try repository.saveProfile(alteredProfile)

        try repository.restoreBackupJSON(exportedData)

        let restoredConcepts = try repository.fetchConcepts(in: nil)
        XCTAssertEqual(restoredConcepts.count, 25)
        XCTAssertTrue(restoredConcepts.contains { $0.id == customConcept.id && $0.title == "バックアップ往復検証概念" })

        let restoredProfile = try repository.fetchProfile()
        XCTAssertEqual(restoredProfile.themeFlavor, .mossObsidian)
        XCTAssertEqual(restoredProfile.dailyTargetMinutes, 45)
        XCTAssertTrue(restoredProfile.hasCompletedOnboarding)
    }

    // MARK: - 7. 初期种子重置与 Onboarding 状态保留校验

    /// 验证 `resetAllDataToInitialSeed()` 能在篡改和删除概念后原子重建 6 学科・24 概念，同时保持 `hasCompletedOnboarding == true`。
    ///
    /// 【业务意图】：保证用户在设置界面主动重置体验数据时，教材数据恢复出厂完整态且不会倒退弹出首次引导页。
    /// 【边界条件】：先完成引导并修改其中 1 条概念标题且删除另 1 条概念（降至 23 条），随后触发重置并逐项核验恢复结果。
    /// 【副作用说明】：全部操作隔离于内存 `KataruAppContainer(inMemory: true)`。
    @MainActor
    func testResetAllDataToInitialSeedRestores24ConceptsAndPreservesOnboardingTrue() throws {
        let container = KataruAppContainer(inMemory: true)
        let repository = container.concreteRepository
        try repository.bootstrapSeedDataIfNeeded()

        var profile = try repository.fetchProfile()
        profile.hasCompletedOnboarding = true
        try repository.saveProfile(profile)

        let initialConcepts = try repository.fetchConcepts(in: nil)
        XCTAssertEqual(initialConcepts.count, 24)

        var mutatedConcept = try XCTUnwrap(initialConcepts.first)
        let originalTitle = mutatedConcept.title
        let customMutatedTitle = "上書きされたテスト概念タイトル"
        mutatedConcept.title = customMutatedTitle
        mutatedConcept.markdownDraft = "変更後の一時ドラフト内容。"
        try repository.saveConcept(mutatedConcept)

        let deletedConcept = try XCTUnwrap(initialConcepts.last)
        try repository.deleteConcept(id: deletedConcept.id)
        XCTAssertEqual(try repository.fetchConcepts(in: nil).count, 23)

        try repository.resetAllDataToInitialSeed()

        let restoredDecks = try repository.fetchDecks()
        XCTAssertEqual(restoredDecks.count, 6, "重置后必须完整恢复 6 大学科卡组")

        let restoredConcepts = try repository.fetchConcepts(in: nil)
        XCTAssertEqual(restoredConcepts.count, 24, "重置后必须完整恢复 24 条初始种子概念")
        XCTAssertFalse(restoredConcepts.contains { $0.title == customMutatedTitle }, "篡改的概念标题应被重置清除")
        XCTAssertTrue(restoredConcepts.contains { $0.title == originalTitle }, "原始概念标题应当恢复")
        XCTAssertTrue(restoredConcepts.contains { $0.id == deletedConcept.id }, "被删除的种子概念应当恢复")

        let restoredCards = try repository.fetchReviewCards()
        XCTAssertEqual(restoredCards.count, 24, "重置后必须恢复 24 张 FSRS 复习卡片")

        let profileAfterReset = try repository.fetchProfile()
        XCTAssertTrue(profileAfterReset.hasCompletedOnboarding, "重置学习数据后必须保留 hasCompletedOnboarding == true")
    }
}
