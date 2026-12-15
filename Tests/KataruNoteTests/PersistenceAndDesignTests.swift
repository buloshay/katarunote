import SwiftData
import SwiftUI
import UIKit
import XCTest
@testable import KataruNote

/// 【职责说明】：SwiftData 持久化仓储、Bi-gram 日语全文索引、备份签名验真回滚、命令撤销栈、工作区视图模型及明暗双模式设计组件测试套件。
/// 【设计模式】：内存沙盒测试 (In-Memory Sandbox) + 原子事务校验 + WCAG 2.1 色彩无障碍验证。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 并发安全规范（仓储/VM 测试均标定 `@MainActor` 防死锁）。
final class PersistenceAndDesignTests: XCTestCase {

    // MARK: - 1. SwiftData 种子幂等性（6 卡组、24 概念、72 节点）

    /// 使用 `KataruModelContainerFactory.makeInMemoryContainer()` 验证 `SwiftDataConceptRepository` 的种子引导幂等性（6 卡组、24 概念、72 节点）。
    ///
    /// 【业务意图】：确保冷启动或重复触发初始化时绝不重复写入卡组・概念・图节点，严格保持「6 学科 × 4 概念 = 24 概念、6 × 12 节点 = 72 图节点」。
    /// 【边界条件】：在同一个 `ModelContainer` 上连续三次调用 `bootstrapSeedDataIfNeeded()`，并核对学科分布与每张图节点数。
    /// 【副作用说明】：仅操作内存 `ModelContainer`，隔离于磁盘数据库。
    @MainActor
    func testSwiftDataRepositorySeedBootstrapIdempotency() throws {
        let container = try KataruModelContainerFactory.makeInMemoryContainer()
        let eventBus = DomainEventBus()
        let repository = SwiftDataConceptRepository(container: container, eventBus: eventBus)

        // 连续三次执行引导初始化，验证完全幂等
        try repository.bootstrapSeedDataIfNeeded()
        try repository.bootstrapSeedDataIfNeeded()
        try repository.bootstrapSeedDataIfNeeded()

        let decks = try repository.fetchDecks()
        XCTAssertEqual(decks.count, 6, "首次引导后应恰好存在 6 个专业卡组")
        XCTAssertEqual(Set(decks.map(\.discipline)), Set(StudyDiscipline.allCases))

        let concepts = try repository.fetchConcepts(in: nil)
        XCTAssertEqual(concepts.count, 24, "6 大学科 × 4 核心概念应恰好为 24 条概念")

        var totalGraphNodes = 0
        for deck in decks {
            let deckConcepts = try repository.fetchConcepts(in: deck.id)
            XCTAssertEqual(deckConcepts.count, 4, "卡组「\(deck.title)」应包含 4 条种子概念")

            let graph = try XCTAssertUnwrapOrFail(try repository.fetchGraph(for: deck.id), message: "卡组「\(deck.title)」应伴生概念图谱")
            totalGraphNodes += graph.nodes.count
            XCTAssertEqual(graph.nodes.count, 12, "每学科概念图谱应包含 12 个节点")
            XCTAssertFalse(graph.edges.isEmpty)
        }
        XCTAssertEqual(totalGraphNodes, 72, "全库 6 张概念图谱节点总数必须严格等于 72")

        let reviewCards = try repository.fetchReviewCards()
        XCTAssertEqual(reviewCards.count, 24, "24 条概念应对应 24 张 FSRS 复习卡片")

        let disciplineSummaries = try repository.computeDisciplineSummaries()
        XCTAssertEqual(disciplineSummaries.count, 6)
    }

    // MARK: - 2. Bi-gram 日语与单假名 `"き"` 精准召回 + CRUD 事件驱动

    /// 验证 `JapaneseBigramSearchIndex` 与仓储检索对复合日语词与单假名 `"き"` 的精准召回、增删同步更新与学科过滤。
    ///
    /// 【业务意图】：防止日文 Bi-gram 分词引擎在单假名检索（如仅输入 `"き"`）时退化为空结果，并保证新增/修改/删除概念后索引实时一致。
    /// 【边界条件】：单假名 `"き"` 查询、半角/全角词条检索（如 `"ACID"` / `"デッドロック"`）、近似标题推荐以及概念删除后无幽灵命中。
    /// 【副作用说明】：在内存容器中执行概念增改删与全文搜索。
    @MainActor
    func testBigramSearchIndexSingleKanaAndDynamicCRUDSync() throws {
        let container = try KataruModelContainerFactory.makeInMemoryContainer()
        let eventBus = DomainEventBus()
        let repository = SwiftDataConceptRepository(container: container, eventBus: eventBus)
        try repository.bootstrapSeedDataIfNeeded()

        // 1. 单假名「き」精准召回（利用单字回退通道检索包含「き」的概念）
        let singleKanaHits = try repository.searchConcepts(query: "き")
        XCTAssertFalse(singleKanaHits.isEmpty, "单假名「き」检索必须能够召回含有「き」的概念")
        for hit in singleKanaHits {
            let haystack = hit.title + hit.rubyTitle + hit.coreThesis + hit.markdownDraft + hit.tags.joined()
            XCTAssertTrue(haystack.contains("き"), "单假名「き」召回命中项应当确实包含该字符")
        }

        // 2. 注入全新自定义概念（含独特关键词「きつねの記憶法」与跨平台标识），检验实时索引与过滤
        let decks = try repository.fetchDecks()
        let itDeck = decks.first(where: { $0.discipline == .appliedIT })!
        let customConcept = ConceptUnit(
            deckId: itDeck.id,
            title: "きつねの記憶伝達プロトコル",
            rubyTitle: "きつねのきおくでんたつ",
            discipline: .appliedIT,
            tags: ["#応用IT/独自実験"],
            coreThesis: "きつねの伝達のように重要な因果だけを短く引き継ぐ仕組み。",
            markdownDraft: "たとえば伝言ゲームで要点を外さないようにする工夫である。"
        )

        try repository.createConcept(customConcept)

        let detailedHits = try repository.searchConceptsDetailed(
            query: "きつねの記憶伝達",
            discipline: .appliedIT,
            tagPrefix: "#応用IT/独自実験"
        )
        XCTAssertEqual(detailedHits.first?.concept.id, customConcept.id)
        XCTAssertGreaterThan(detailedHits.first?.match.relevanceScore ?? 0.0, 0.0)

        // 3. 拼写轻微偏差时的近似标题纠错建议
        let suggestions = try repository.suggestClosestConceptTitles(for: "きつね記憶伝達", limit: 3)
        XCTAssertTrue(suggestions.contains { $0.conceptId == customConcept.id })

        // 4. 删除概念后，搜索与概念读取彻底清除（零幽灵记录）
        try repository.deleteConcept(id: customConcept.id)
        let afterDelete = try repository.searchConcepts(query: "きつねの記憶伝達")
        XCTAssertFalse(afterDelete.contains { $0.id == customConcept.id })
        let fetchedNil = try repository.fetchConcept(id: customConcept.id)
        XCTAssertNil(fetchedNil)
    }

    // MARK: - 3. JSON 备份篡改单字节校验拦截与事务原子回滚

    /// 验证 JSON 备份封包防篡改校验：修改任意 1 字节即抛出 `KataruError.invalidBackupPayload`，且既有数据库零损伤回滚；合法备份可完整还原。
    ///
    /// 【业务意图】：防止损坏或遭外部篡改的 `.katarunote` 备份 JSON 清空或污染用户本地 SwiftData 学习记录。
    /// 【边界条件】：先插入独特概念并导出 JSON，然后改写 JSON 中单个汉字字节（`checksumFNV64` 失配）尝试还原，验证错误类型与数据无损；最后再删除概念后以合法备份还原。
    /// 【副作用说明】：操作内存数据库并通过 `KataruError` 校验事务回滚。
    @MainActor
    func testBackupJSONSingleByteTamperThrowsErrorAndPreservesExistingStore() throws {
        let container = try KataruModelContainerFactory.makeInMemoryContainer()
        let repository = SwiftDataConceptRepository(container: container)
        try repository.bootstrapSeedDataIfNeeded()

        let decks = try repository.fetchDecks()
        let firstDeck = decks[0]
        let markerTitle = "不可侵のバックアップ基準概念"
        let canaryConcept = ConceptUnit(
            deckId: firstDeck.id,
            title: markerTitle,
            rubyTitle: "ふかしん",
            discipline: firstDeck.discipline,
            coreThesis: "改ざん時にはロールバックされて残るべきデータ。"
        )
        try repository.createConcept(canaryConcept)

        // 导出合法备份 & 验证 inspect 元数据预检
        let validBackupData = try repository.exportBackupJSON()
        let summary = try KataruBackupEnvelope.inspect(data: validBackupData)
        XCTAssertEqual(summary.deckCount, 6)
        XCTAssertEqual(summary.conceptCount, 25)
        XCTAssertFalse(summary.checksumPreview.isEmpty)

        // 篡改有效载荷中的单字节（将核心字符替换为另一字节，使 FNV-1a 64-bit 校验和失配）
        let validString = String(data: validBackupData, encoding: .utf8)!
        XCTAssertTrue(validString.contains(markerTitle))
        let tamperedString = validString.replacingOccurrences(of: markerTitle, with: "不可侵のバックアップ基改概念")
        let tamperedData = tamperedString.data(using: .utf8)!
        XCTAssertEqual(tamperedData.count, validBackupData.count, "单汉字等字节替换保证精准检验校验和而非单纯 JSON 语法破损")

        do {
            try repository.restoreBackupJSON(tamperedData)
            XCTFail("篡改校验和的 JSON 备份必须被拦截并抛出 KataruError.invalidBackupPayload")
        } catch let error as KataruError {
            guard case .invalidBackupPayload = error else {
                XCTFail("期望 KataruError.invalidBackupPayload，实际为 \(error)")
                return
            }
        }

        // 同时验证 inspect 同样拒绝篡改包
        XCTAssertThrowsError(try KataruBackupEnvelope.inspect(data: tamperedData))

        // 验证本地数据完整保留（回滚原子保护未删库）
        let persistedAfterFailedRestore = try repository.fetchConcepts(in: nil)
        XCTAssertEqual(persistedAfterFailedRestore.count, 25, "失败的还原操作绝不能删除或损坏原有数据库")
        XCTAssertTrue(persistedAfterFailedRestore.contains { $0.title == markerTitle })

        // 删除该标记概念并修改主题配置后，使用原始未篡改合法 JSON 执行真实还原
        try repository.deleteConcept(id: canaryConcept.id)
        XCTAssertEqual(try repository.fetchConcepts(in: nil).count, 24)

        try repository.restoreBackupJSON(validBackupData)
        let restoredConcepts = try repository.fetchConcepts(in: nil)
        XCTAssertEqual(restoredConcepts.count, 25, "合法备份还原必须完整复原所有 25 条概念")
        XCTAssertTrue(restoredConcepts.contains { $0.title == markerTitle })
    }

    // MARK: - 4. 命令栈撤销/重做与领域事件总线 + ViewModel 集成流

    /// 验证 `UndoableCommandStack` 的撤销/重做、上限淘汰、`DomainEventBus` 发布订阅及 `KataruWorkspaceViewModel` 核心联动。
    ///
    /// 【业务意图】：验证草稿编辑与概念图拖拽移动支持多步 Undo/Redo，同时验证事件总线精准通知及退订清理无内存泄漏。
    /// 【边界条件】：验证空栈不崩溃、新操作入栈清空 Redo 历史、超过 `maxHistoryCount` 自动裁剪最旧命令以及 `KataruAppContainer(inMemory: true)` 全链路集成。
    /// 【副作用说明】：全部运行于内存容器与 `@MainActor`。
    @MainActor
    func testCommandStackUndoRedoEventBusAndWorkspaceViewModelLifecycle() throws {
        // 1. 命令栈边界与历史淘汰（验证默认及自定义上限淘汰、Undo/Redo 与分支截断）
        let stack = UndoableCommandStack(maxHistoryCount: 5)
        XCTAssertFalse(stack.canUndo)
        XCTAssertFalse(stack.canRedo)
        stack.undo()
        stack.redo()

        var stateValue = "初期下書き"
        for step in 1...6 {
            let prev = stateValue
            let next = "第\(step)版下書き"
            let cmd = SnapshotMutationCommand<String>(
                title: "草稿更新\(step)",
                before: prev,
                after: next
            ) { stateValue = $0 }
            stack.perform(cmd)
        }
        // maxHistoryCount = 5 保留最近 5 条命令（2..6），连续 Undo 5 次后回退到第 1 版且栈空
        XCTAssertEqual(stateValue, "第6版下書き")
        XCTAssertTrue(stack.canUndo)
        for expected in stride(from: 5, through: 1, by: -1) {
            stack.undo()
            XCTAssertEqual(stateValue, "第\(expected)版下書き")
        }
        XCTAssertFalse(stack.canUndo, "超过 maxHistoryCount=5 的最早命令应已被淘汰")
        XCTAssertTrue(stack.canRedo)
        stack.redo(); XCTAssertEqual(stateValue, "第2版下書き")

        // 新操作入栈必须截断 Redo 分支
        stack.perform(SnapshotMutationCommand(title: "分岐編集", before: stateValue, after: "分岐後") { stateValue = $0 })
        XCTAssertFalse(stack.canRedo)
        XCTAssertEqual(stateValue, "分岐後")

        // 2. DomainEventBus 订阅与取消订阅
        let bus = DomainEventBus()
        var received: [DomainEvent] = []
        let token = bus.subscribe { event in
            received.append(event)
        }
        bus.publish(.themePreferenceChanged(flavor: .aizomeMoon, appearance: .dark))
        XCTAssertEqual(received.count, 1)
        bus.unsubscribe(token)
        bus.publish(.themePreferenceChanged(flavor: .wasiSumi, appearance: .light))
        XCTAssertEqual(received.count, 1, "退订后不得再收到事件")

        // 3. KataruWorkspaceViewModel 全内存闭环联动（加载 -> 改稿诊断 -> 术语一键平易化 -> 图谱拖拽与 Undo/Redo -> 复习提交）
        let appContainer = KataruAppContainer(inMemory: true)
        let themeManager = ThemeManager()
        let vm = KataruWorkspaceViewModel(container: appContainer)

        let directive = LaunchDirective(
            initialDestination: .studio,
            forcedAppearance: .dark,
            forcedTheme: .aizomeMoon,
            targetConceptIndex: 0
        )
        vm.loadInitialWorkspace(directive: directive, themeManager: themeManager)

        XCTAssertTrue(vm.isLoaded)
        XCTAssertEqual(vm.decks.count, 6)
        XCTAssertEqual(vm.concepts.count, 24)
        XCTAssertEqual(themeManager.flavor, .aizomeMoon)
        XCTAssertEqual(themeManager.appearancePreference, .dark)
        XCTAssertNotNil(vm.activeConcept)

        // 图谱拖拽 + Undo/Redo 恢复节点坐标
        let deckId = vm.decks[0].id
        vm.loadGraph(for: deckId)
        let targetNode = try XCTAssertUnwrapOrFail(vm.activeGraph?.nodes.first, message: "活动卡组应存在图节点")
        let oldPoint = CGPoint(x: targetNode.positionX, y: targetNode.positionY)
        let movedPoint = CGPoint(x: oldPoint.x + 140.0, y: oldPoint.y + 85.0)
        vm.moveGraphNode(nodeId: targetNode.id, to: movedPoint)
        XCTAssertEqual(vm.activeGraph?.nodes.first(where: { $0.id == targetNode.id })?.positionX ?? 0.0, movedPoint.x, accuracy: 0.5)

        vm.undoGraphOrEdit()
        XCTAssertEqual(vm.activeGraph?.nodes.first(where: { $0.id == targetNode.id })?.positionX ?? 0.0, oldPoint.x, accuracy: 0.5)
        vm.redoGraphOrEdit()
        XCTAssertEqual(vm.activeGraph?.nodes.first(where: { $0.id == targetNode.id })?.positionX ?? 0.0, movedPoint.x, accuracy: 0.5)

        // 搜索调用
        vm.performSearch("き")
        XCTAssertFalse(vm.searchResults.isEmpty)

        // 复习评分持久化联动
        if let firstPair = vm.dueReviewPairs.first ?? vm.concepts.first.flatMap({ c in vm.reviewCards.first(where: { $0.conceptId == c.id }).map { (c, $0) } }) {
            let oldLogsCount = vm.reviewLogs.count
            vm.submitReview(concept: firstPair.0, card: firstPair.1, rating: .good, mode: .blankSheetRecall, durationSeconds: 45)
            XCTAssertEqual(vm.reviewLogs.count, oldLogsCount + 1)
        }
    }

    // MARK: - 5. 四套明暗双模式主题 WCAG 2.1 对比度 & ThemeManager 解析

    /// 验证四套明暗双模式主题（和紙と墨・藍染と月・苔寺と玄・書斎セピア）在 Light/Dark 下的视觉差异及 WCAG 2.1 对比度底线。
    ///
    /// 【业务意图】：保障阅读型硬核学习应用在白天和深夜护眼模式下均不发糊，所有正文与辅助文本对背景达到 AA 级别易读性。
    /// 【边界条件】：遍历 4 × 2 = 8 套实装调色盘，计算 WCAG 相对亮度比 `(L1 + 0.05) / (L2 + 0.05)` 检验正文、次文及印章白字对比度。
    /// 【副作用说明】：纯颜色光学计算，无副作用。
    @MainActor
    func testAllFourThemesLightAndDarkWCAGContrastAndManagerResolution() {
        for flavor in ThemeFlavor.allCases {
            let factory = ThemeFactoryRegistry.factory(for: flavor)
            let light = factory.makePalette(isDark: false)
            let dark = factory.makePalette(isDark: true)

            XCTAssertFalse(light.isDark)
            XCTAssertTrue(dark.isDark)
            XCTAssertNotEqual(light.canvas, dark.canvas)
            XCTAssertNotEqual(light.inkPrimary, dark.inkPrimary)

            for palette in [light, dark] {
                let primaryRatio = wcagContrastRatio(palette.inkPrimary, palette.canvas)
                let secondaryRatio = wcagContrastRatio(palette.inkSecondary, palette.canvas)
                let tertiaryRatio = wcagContrastRatio(palette.inkTertiary, palette.canvas)
                let onSurfaceRatio = wcagContrastRatio(palette.inkPrimary, palette.surface)
                let sidebarRatio = wcagContrastRatio(palette.sidebarInk, palette.sidebarSurface)

                XCTAssertGreaterThanOrEqual(
                    primaryRatio,
                    7.0,
                    "\(flavor.japaneseTitle)（dark=\(palette.isDark)）主文字对比度 \(primaryRatio) 应满足 AAA (>=7.0)"
                )
                XCTAssertGreaterThanOrEqual(
                    secondaryRatio,
                    4.5,
                    "\(flavor.japaneseTitle)（dark=\(palette.isDark)）次文字对比度 \(secondaryRatio) 应满足 AA (>=4.5)"
                )
                XCTAssertGreaterThanOrEqual(
                    tertiaryRatio,
                    4.0,
                    "\(flavor.japaneseTitle)（dark=\(palette.isDark)）辅助文字对比度 \(tertiaryRatio) 应显著高于 UI 大字 3.0 底线"
                )
                XCTAssertGreaterThanOrEqual(onSurfaceRatio, 7.0)
                XCTAssertGreaterThanOrEqual(sidebarRatio, 4.5)
            }
        }

        // ThemeManager 系统跟随/显式强制覆盖分支
        let manager = ThemeManager(flavor: .mossObsidian, appearancePreference: .system)
        XCTAssertNil(manager.preferredColorSchemeOverride)
        XCTAssertFalse(manager.resolvedPalette(systemScheme: .light).isDark)
        XCTAssertTrue(manager.resolvedPalette(systemScheme: .dark).isDark)

        manager.appearancePreference = .dark
        XCTAssertEqual(manager.preferredColorSchemeOverride, .dark)
        XCTAssertTrue(manager.resolvedPalette(systemScheme: .light).isDark, "显式暗色偏好必须覆盖系统亮色环境")
    }

    // MARK: - 6. RubyTextParser、TagHierarchyTreeBuilder 与 TripleFilterSpanSegmenter 组件逻辑

    /// 验证 UI 文本组件底层解析器：`RubyTextParser` 分段注音、`TagHierarchyTreeBuilder` 层级聚树与 `TripleFilterSpanSegmenter` 重叠Span裁剪。
    ///
    /// 【业务意图】：保障 `RubyJapaneseTextView` 粗体/行内代码/注音切分无遗漏、侧栏嵌套标签正确统计计数、以及编辑器高亮片段绝不发生区间冲突或漏字。
    /// 【边界条件】：空字符串、多段换行含 Ruby/粗体/代码块混排、多级 `#学科/子领域/主题` 标签去重折叠、以及交错碰撞的三眼标注片段重构回原文。
    /// 【副作用说明】：纯函数无副作用。
    func testRubyTextParserTagHierarchyTreeAndTripleFilterSpanSegmenter() {
        // 1. RubyTextParser 解析多段与格式混排
        let rubyInput = "**｜公開鍵《こうかいかぎ》**で`SQL`を守り、｜排他制御《はいたせいぎょ》を行う。\n第二段落《だいにだんらく》の解説。"
        let paragraphs = RubyTextParser.parseParagraphs(rubyInput)
        XCTAssertEqual(paragraphs.count, 2)
        let firstLineTokens = paragraphs[0]
        XCTAssertTrue(firstLineTokens.contains {
            if case let .ruby(_, base, reading, isBold) = $0 {
                return base == "公開鍵" && reading == "こうかいかぎ" && isBold
            }
            return false
        })
        XCTAssertTrue(firstLineTokens.contains {
            if case let .plain(_, text, _, isCode) = $0 {
                return text == "SQL" && isCode
            }
            return false
        })
        XCTAssertEqual(RubyTextParser.stripRubyMarkup("漢字《かんじ》と｜言葉《ことば》"), "漢字と言葉")

        // 2. TagHierarchyTreeBuilder 构建分层树并统计去重后的概念数
        let dId = UUID()
        let taggedConcepts = [
            ConceptUnit(deckId: dId, title: "排他制御", rubyTitle: "はいた", discipline: .appliedIT, tags: ["#応用IT/DB/ロック", "#応用IT/重要"]),
            ConceptUnit(deckId: dId, title: "索引構造", rubyTitle: "さくいん", discipline: .appliedIT, tags: ["#応用IT/DB/BTree"]),
            ConceptUnit(deckId: dId, title: "取消訴訟", rubyTitle: "とりけし", discipline: .civilAdminLaw, tags: ["#民法・行政法/行政訴訟"])
        ]
        let tree = TagHierarchyTreeBuilder.buildTree(from: taggedConcepts)
        XCTAssertEqual(tree.count, 2, "顶级应聚合为 応用IT 与 民法・行政法 两个根标签节点")
        let itNode = tree.first(where: { $0.segmentName == "応用IT" })
        XCTAssertEqual(itNode?.conceptCount, 2, "同概念即使挂两个 #応用IT/* 子标签，根目录汇总计数也应去重为 2")
        let dbChild = itNode?.children.first(where: { $0.segmentName == "DB" })
        XCTAssertEqual(dbChild?.conceptCount, 2)
        XCTAssertEqual(dbChild?.children.count, 2)

        // 3. TripleFilterSpanSegmenter 拼接所有高亮片断后必须 100% 严格还原原始草稿字符序列
        let draft = "排他制御がデッドロックを防ぎ、絶対に安全とは限らない。"
        let analyzer = JapaneseTextAnalyzer()
        let jargonHits = analyzer.detectJargonTerms(in: draft, discipline: .appliedIT)
        let gaps = [
            DetectedGap(
                category: .boundaryFragility,
                severity: 3,
                title: "絶対断定の疑い",
                explanation: "例外を整理しましょう",
                actionablePrompt: "例外を挙げてください",
                highlightedSnippet: "絶対に安全"
            )
        ]

        for filter in [Optional<GapCategory>.none, .jargonCopOut, .boundaryFragility, .causalLeap] {
            let spans = TripleFilterSpanSegmenter.segment(
                draft: draft,
                jargonSuggestions: jargonHits,
                gaps: gaps,
                activeFilter: filter
            )
            let reconstructed = spans.map(\.text).joined()
            XCTAssertEqual(reconstructed, draft, "不论筛选条件如何（filter=\(String(describing: filter))），Span 拼接必须 100% 还原原稿一字不落")
        }
    }

    // MARK: - 7. ViewModel 完整费曼创作流、Widget 共享快照与日语格式化器

    /// 验证 `KataruWorkspaceViewModel` 端到端完整学习路径：新建概念 → 改稿触发三眼诊断 → 一键平易化替换术语 → 增添比喻 → 苏格拉底问答/秒透 → 备份导出与还原。
    ///
    /// 【业务意图】：模拟真实用户从新建空白概念卡片到多轮费曼交互的全程状态推进与 SwiftData 持久化一致。
    /// 【边界条件】：在内存工作区内执行完整动作链路并校验状态、计数与备份/恢复一致。
    /// 【副作用说明】：全部运行于 `@MainActor` 内存容器。
    @MainActor
    func testWorkspaceViewModelFullFeynmanLoopAndBackupRestoreFlow() throws {
        let appContainer = KataruAppContainer(inMemory: true)
        let themeManager = ThemeManager()
        let vm = KataruWorkspaceViewModel(container: appContainer)
        vm.loadInitialWorkspace(directive: LaunchDirective(), themeManager: themeManager)

        let initialCount = vm.concepts.count
        vm.createNewConcept(
            title: "キャッシュコヒーレンシ",
            rubyTitle: "きゃっしゅこひーれんし",
            discipline: .appliedIT,
            coreThesis: "複数コアのメモを常に一致させる仕組み。",
            excerptText: "マルチコアCPUでは各キャッシュの一貫性維持プロトコルが不可欠である。"
        )
        XCTAssertEqual(vm.concepts.count, initialCount + 1)
        let created = try XCTAssertUnwrapOrFail(vm.activeConcept, message: "新建概念后应自动设为 activeConcept")
        XCTAssertEqual(created.title, "キャッシュコヒーレンシ")

        // 写入含专业术语的草稿并校验产生三眼报告与替换建议
        vm.updateActiveDraft(
            markdownText: "排他制御とスループットを考慮した制御を行う。",
            audience: .highSchoolPeer,
            boundaryText: "ただし書き込みがない時は揃える必要がない。",
            recordRevision: true
        )
        XCTAssertNotNil(vm.activeReport)
        XCTAssertEqual(vm.activeConcept?.revisions.count, 1)

        if let firstJargon = vm.activeReport?.jargonSuggestions.first,
           let replacement = firstJargon.plainReplacements.first {
            vm.applyJargonReplacement(firstJargon, with: replacement)
            XCTAssertTrue(vm.activeConcept?.markdownDraft.contains(replacement) == true)
        }

        // 添加生活比喻并推进至 S3/S4 并触发秒透与问答
        vm.addAnalogyCard(
            sourceThing: "支店ごとの黒板メモ",
            mapping: "本店で数字が書き換わったら各支店の古いメモに無効シールを貼るからだ。",
            breakingBoundary: "どの支店も見るだけで書き換えない場合は連絡が不要。"
        )
        XCTAssertEqual(vm.activeConcept?.analogies.count, 1)

        vm.advanceActiveStage(to: .s3TripleAudit)
        XCTAssertEqual(vm.activeConcept?.currentStage, .s3TripleAudit)

        vm.requestInstantSocraticReveal()
        XCTAssertFalse(vm.socraticTurns.isEmpty)
        XCTAssertTrue(vm.socraticTurns.last?.didRequestInstantReveal == true)

        // 导出备份 JSON 并在新建概念删除或状态变换后验证可还原
        let backup = try XCTAssertUnwrapOrFail(vm.exportBackupPayload(), message: "工作区备份 JSON 导出不应为空")
        XCTAssertGreaterThan(backup.count, 500)
        vm.restoreBackupPayload(backup, themeManager: themeManager)
        XCTAssertEqual(vm.concepts.count, initialCount + 1)
    }

    /// 验证 `SharedWidgetStore`、`JapaneseFormatters` 及 `KataruPalette` 多语义色值映射（Mastery / Discipline / Gap / Edge）正确性。
    ///
    /// 【业务意图】：保障桌⾯小组件快照持久化、日语星期格式、倒计时文本和各维度高亮色彼此区分不冲突。
    /// 【边界条件】：验证时间格式化 `"01:05"` / `"00:00"`、相对天数（今日/明日/n日後）与各枚举维度色调。
    /// 【副作用说明】：向 UserDefaults 标准容器写入单条测试快照并立即读回校验。
    func testSharedWidgetStoreJapaneseFormattersAndPaletteSemantics() {
        let snapshot = SharedWidgetSnapshot(
            dueReviewCount: 5,
            masteredL3Count: 8,
            totalConceptCount: 24,
            streakDays: 12,
            featuredConceptTitle: "排他制御とデッドロック回避",
            featuredDisciplineTitle: "応用IT・情報",
            featuredPromptQuestion: "なぜ同時に書き換えるとデータが壊れるのでしょうか？",
            featuredMasteryLabel: "L2 因果理解"
        )
        SharedWidgetStore.save(snapshot)
        let loaded = SharedWidgetStore.load()
        XCTAssertEqual(loaded.dueReviewCount, 5)
        XCTAssertEqual(loaded.masteredL3Count, 8)
        XCTAssertEqual(loaded.featuredConceptTitle, snapshot.featuredConceptTitle)
        XCTAssertEqual(snapshot.masteryRatio, 8.0 / 24.0, accuracy: 1e-6)

        XCTAssertEqual(JapaneseFormatters.timerString(seconds: 65), "01:05")
        XCTAssertEqual(JapaneseFormatters.timerString(seconds: 0), "00:00")
        XCTAssertFalse(JapaneseFormatters.relativeIntervalDays(0).isEmpty)
        XCTAssertFalse(JapaneseFormatters.relativeIntervalDays(7).isEmpty)
        XCTAssertTrue(JapaneseFormatters.percentageString(0.86).contains("86"))

        let palette = ThemeFactoryRegistry.factory(for: .wasiSumi).makePalette(isDark: false)
        XCTAssertNotEqual(palette.color(for: MasteryLevel.l0Unstarted), palette.color(for: MasteryLevel.l3TransferMastery))
        XCTAssertNotEqual(palette.color(for: GapCategory.jargonCopOut), palette.color(for: GapCategory.causalLeap))
        XCTAssertNotEqual(palette.color(for: EdgeRelationType.causal), palette.color(for: EdgeRelationType.counterexample))
    }

    /// 验证 `SwiftDataConceptRepository` 的 `ReviewCard`/`ReviewLog` 往返持久化、到期队列按紧急度排序及印章/高亮主色配字 `onAccentInk` 对比度。
    ///
    /// 【业务意图】：保障复习日志持久落库且按时间/limit 准确回查，同时确保印章与徽章上的反白文字 (`onAccentInk`) 在朱印/群青/常磐色底上清晰可读。
    /// 【边界条件】：验证 limit=2 截取、过期卡排在未来卡之前、以及 4 套主题 Light/Dark 的主色对比度。
    /// 【副作用说明】：操作内存容器。
    @MainActor
    func testRepositoryReviewLogsQueueOrderAndAccentInkContrast() throws {
        let container = try KataruModelContainerFactory.makeInMemoryContainer()
        let repo = SwiftDataConceptRepository(container: container)
        try repo.bootstrapSeedDataIfNeeded()

        let concepts = try repo.fetchConcepts(in: nil)
        let c1 = concepts[0]
        let cards = try repo.fetchReviewCards()
        var targetCard = cards.first(where: { $0.conceptId == c1.id })!
        targetCard.dueDate = Date().addingTimeInterval(-5 * 86_400)
        try repo.saveReviewCard(targetCard)

        for idx in 0..<4 {
            let log = ReviewLog(
                cardId: targetCard.id,
                conceptId: c1.id,
                rating: idx == 0 ? .again : .good,
                mode: .blankSheetRecall,
                masteryAtReview: c1.masteryLevel,
                reviewedAt: Date().addingTimeInterval(Double(-idx) * 3_600),
                durationSeconds: 40 + idx * 10,
                scheduledDaysAfter: idx + 1
            )
            try repo.appendReviewLog(log)
        }

        let limitedLogs = try repo.fetchReviewLogs(limit: 2)
        XCTAssertEqual(limitedLogs.count, 2, "fetchReviewLogs(limit: 2) 应严格限制返回最近 2 条日志")
        XCTAssertGreaterThanOrEqual(limitedLogs[0].reviewedAt, limitedLogs[1].reviewedAt)

        let dueQueue = try repo.fetchDueReviewQueue(asOf: Date())
        XCTAssertFalse(dueQueue.isEmpty)
        XCTAssertTrue(dueQueue.contains { $0.card.id == targetCard.id }, "已过期 5 天的卡片必须出现在今日待复盘队列中")

        // 验证 4 套双模式主题中「朱印・群青・常磐」印章白字 (`onAccentInk`) 的光学可读性
        for flavor in ThemeFlavor.allCases {
            let factory = ThemeFactoryRegistry.factory(for: flavor)
            for isDark in [false, true] {
                let pal = factory.makePalette(isDark: isDark)
                let vermilionRatio = wcagContrastRatio(pal.onAccentInk, pal.vermilion)
                let indigoRatio = wcagContrastRatio(pal.onAccentInk, pal.indigo)
                XCTAssertGreaterThanOrEqual(vermilionRatio, 3.0, "\(flavor.japaneseTitle) vermilion 印章色与反白文字对比度应满足 UI 大字标准")
                XCTAssertGreaterThanOrEqual(indigoRatio, 3.0, "\(flavor.japaneseTitle) indigo 主题色与反白文字对比度应满足 UI 大字标准")
            }
        }
    }

    /// 验证 `SwiftDataConceptRepository` 的概念图连线持久化、多学科切换及 `KataruWorkspaceViewModel` 学科与标签筛选精度。
    ///
    /// 【业务意图】：保障用户新增图谱连线或切换学科过滤条件时，图边数据、过滤结果及学习档案持久化均严丝合缝。
    /// 【边界条件】：在内存工作区内执行 `addGraphEdge`、`selectedDisciplineFilter` 筛选与 `updateProfile` 并重新装载校验落库。
    /// 【副作用说明】：全部操作隔离在内存 `ModelContainer` 与 `@MainActor`。
    @MainActor
    func testGraphEdgePersistenceAndWorkspaceFilteringProfileUpdate() throws {
        let container = KataruAppContainer(inMemory: true)
        let themeManager = ThemeManager()
        let vm = KataruWorkspaceViewModel(container: container)
        vm.loadInitialWorkspace(directive: LaunchDirective(), themeManager: themeManager)

        // 1. 学科过滤精确性
        vm.selectedDisciplineFilter = .physicsStatistics
        let physicsOnly = vm.filteredConcepts
        XCTAssertEqual(physicsOnly.count, 4)
        XCTAssertTrue(physicsOnly.allSatisfy { $0.discipline == .physicsStatistics })

        vm.selectedDisciplineFilter = nil
        XCTAssertEqual(vm.filteredConcepts.count, 24)

        // 2. 新增图谱有向边并检验持久化回查
        let itDeck = vm.decks.first(where: { $0.discipline == .appliedIT })!
        vm.loadGraph(for: itDeck.id)
        let graphBefore = try XCTAssertUnwrapOrFail(vm.activeGraph, message: "必须存在应用IT卡组图谱")
        let initialEdgesCount = graphBefore.edges.count
        XCTAssertGreaterThanOrEqual(graphBefore.nodes.count, 2)

        vm.addGraphEdge(
            from: graphBefore.nodes[0].id,
            to: graphBefore.nodes[1].id,
            relation: .counterexample,
            annotation: "反例検証リンク"
        )
        XCTAssertEqual(vm.activeGraph?.edges.count, initialEdgesCount + 1)
        let persistedGraph = try XCTAssertUnwrapOrFail(try container.concreteRepository.fetchGraph(for: itDeck.id), message: "持久层图谱不应为空")
        XCTAssertEqual(persistedGraph.edges.count, initialEdgesCount + 1)

        // 3. 更新个人偏好档案并同步主题切换与落库
        var updatedProfile = vm.profile
        updatedProfile.themeFlavor = .sepiaArchive
        updatedProfile.dailyTargetMinutes = 40
        vm.updateProfile(updatedProfile, themeManager: themeManager)
        XCTAssertEqual(themeManager.flavor, .sepiaArchive)
        let loadedProfile = try container.concreteRepository.fetchProfile()
        XCTAssertEqual(loadedProfile.themeFlavor, .sepiaArchive)
        XCTAssertEqual(loadedProfile.dailyTargetMinutes, 40)
    }

    // MARK: - 私有光学与解包辅助

    /// 根据 W3C WCAG 2.1 规范计算两种 SwiftUI 颜色之间的相对亮度比（1.0 ~ 21.0）。
    private func wcagContrastRatio(_ foreground: Color, _ background: Color) -> Double {
        let l1 = relativeLuminance(foreground)
        let l2 = relativeLuminance(background)
        let lighter = max(l1, l2)
        let darker = min(l1, l2)
        return (lighter + 0.05) / (darker + 0.05)
    }

    private func relativeLuminance(_ color: Color) -> Double {
        let uiColor = UIColor(color)
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)

        func linearize(_ c: CGFloat) -> Double {
            let d = Double(c)
            return d <= 0.03928 ? (d / 12.92) : pow((d + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linearize(r) + 0.7152 * linearize(g) + 0.0722 * linearize(b)
    }

    private func XCTAssertUnwrapOrFail<T>(_ value: T?, message: String) throws -> T {
        guard let unwrapped = value else {
            XCTFail(message)
            throw NSError(domain: "KataruNoteTests", code: 1)
        }
        return unwrapped
    }
}
