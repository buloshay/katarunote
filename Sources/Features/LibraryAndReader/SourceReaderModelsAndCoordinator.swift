import Foundation
import PDFKit
import SwiftUI

/// 【职责说明】：原典阅读器双视图切换模式枚举（结构化本文抜粋ビュー / 真实 PDFKit 原典ビュー）。
/// 【设计模式】：视图模式枚举 (Display Mode Strategy Key)。
/// 【设计原则】：遵循单一职责原则(SRP)与日语体验红线。
public enum ReaderDisplayMode: String, CaseIterable, Identifiable, Sendable {
    case proseExcerpt
    case pdfOriginal

    public var id: String { rawValue }

    /// 地道日语页签标题。
    public var japaneseTitle: String {
        switch self {
        case .proseExcerpt: return "本文抜粋ビュー"
        case .pdfOriginal: return "PDF原典ビュー"
        }
    }

    /// SF Symbols 图标名。
    public var symbolName: String {
        switch self {
        case .proseExcerpt: return "text.quote"
        case .pdfOriginal: return "doc.richtext.fill"
        }
    }
}

/// 【职责说明】：日语文献段落拆句与检索词高亮富文本构建工具，支撑「本文抜粋ビュー」的一键按句摘录与检索标红。
/// 【设计模式】：无状态文本处理器 (Stateless Text Utility)。
/// 【设计原则】：遵循单一职责原则(SRP)与全半角宽容检索原则。
public enum JapaneseProseHighlightSupport {
    /// 将日语长段落切分为独立完整句子，保留末尾句号、感叹号与闭合引号。
    ///
    /// 【业务意图】：让学习者在阅读原典长段时无需繁琐拖动选区，轻点任意一句即可摘录为 `SourceExcerpt`。
    /// 【边界条件】：空段落返回空数组；末尾无句号文本作为独立完整句保留。
    /// 【副作用说明】：纯函数无副作用。
    public static func splitClickableSentences(in paragraph: String) -> [String] {
        let trimmed = paragraph.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        var sentences: [String] = []
        var buffer = ""
        let chars = Array(trimmed)
        var idx = 0

        while idx < chars.count {
            let ch = chars[idx]
            buffer.append(ch)

            if ch == "。" || ch == "！" || ch == "？" {
                // 吸收紧随句号后的闭合引号（如 `。」` 或 `。）`），保持句尾完整。
                while idx + 1 < chars.count, isClosingQuoteOrParen(chars[idx + 1]) {
                    idx += 1
                    buffer.append(chars[idx])
                }
                let cleaned = buffer.trimmingCharacters(in: .whitespacesAndNewlines)
                if !cleaned.isEmpty {
                    sentences.append(cleaned)
                }
                buffer.removeAll(keepingCapacity: true)
            }
            idx += 1
        }

        let remainder = buffer.trimmingCharacters(in: .whitespacesAndNewlines)
        if !remainder.isEmpty {
            sentences.append(remainder)
        }
        return sentences
    }

    /// 根据当前检索关键词生成带朱印高亮着色的 `AttributedString`。
    ///
    /// 【业务意图】：在「本文抜粋ビュー」正文、条文引文与提示框内同步高亮全部匹配的日文或英文词汇。
    /// 【边界条件】：支持多关键词（空格分隔）；大小写与全半角不敏感；空查询直接返回纯文本 `AttributedString`。
    /// 【副作用说明】：纯函数无副作用。
    public static func highlightedAttributedText(
        _ source: String,
        query: String,
        baseColor: Color,
        highlightInk: Color,
        highlightFill: Color
    ) -> AttributedString {
        var attributed = AttributedString(source)
        attributed.foregroundColor = baseColor

        let tokens = query
            .replacingOccurrences(of: "　", with: " ")
            .split(separator: " ")
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        guard !tokens.isEmpty else { return attributed }

        let options: String.CompareOptions = [.caseInsensitive, .widthInsensitive, .diacriticInsensitive]
        for token in tokens {
            var searchRange = source.startIndex..<source.endIndex
            while let matchRange = source.range(of: token, options: options, range: searchRange) {
                if let attrLower = AttributedString.Index(matchRange.lowerBound, within: attributed),
                   let attrUpper = AttributedString.Index(matchRange.upperBound, within: attributed) {
                    attributed[attrLower..<attrUpper].foregroundColor = highlightInk
                    attributed[attrLower..<attrUpper].backgroundColor = highlightFill
                }
                if matchRange.upperBound >= source.endIndex { break }
                searchRange = matchRange.upperBound..<source.endIndex
            }
        }

        return attributed
    }

    /// 将当前句子所在的章节标签模糊匹配到 `PDFIndexedDocument` 中最准确的物理页码。
    ///
    /// 【业务意图】：使用户在「本文抜粋ビュー」点选教材中的某一句时，能锚定到真实生成 PDF 的对应物理页码。
    /// 【边界条件】：若暂未找到精确子串匹配，回退至章节锚点起始页码或第 1 页。
    /// 【副作用说明】：纯只读查找，无副作用。
    public static func resolvePageNumber(
        forSentence snippet: String,
        chapterLabel: String,
        in indexed: PDFIndexedDocument?
    ) -> Int {
        guard let indexed else { return 1 }
        let probe = String(snippet.prefix(18))
            .replacingOccurrences(of: "　", with: "")
            .replacingOccurrences(of: " ", with: "")
        if !probe.isEmpty,
           let matchedPage = indexed.pages.first(where: { page in
               let clean = page.normalizedText
                   .replacingOccurrences(of: "　", with: "")
                   .replacingOccurrences(of: " ", with: "")
               return clean.contains(probe)
           }) {
            return matchedPage.pageNumber
        }

        if let chapterAnchor = indexed.chapters.first(where: {
            $0.chapterLabel == chapterLabel || chapterLabel.contains($0.chapterLabel)
        }) {
            return chapterAnchor.startPage
        }
        return 1
    }

    private static func isClosingQuoteOrParen(_ ch: Character) -> Bool {
        ch == "」" || ch == "』" || ch == "）" || ch == ")" || ch == "】"
    }
}

/// 【职责说明】：原典文献与 PDF 阅读器工作台协调器，统一管理 6 大学科教材 PDF 生成缓存、外部 PDF 导入、全文检索高亮与 `SourceExcerpt` 摘录提交。
/// 【设计模式】：外观协调器 (Coordinator / ViewModel)。
/// 【设计原则】：遵循单一职责原则(SRP)、迪米特法则(LoD)与 `@MainActor` 并发安全契约。
@Observable
@MainActor
public final class SourceReaderCoordinator {
    public var displayMode: ReaderDisplayMode = .proseExcerpt
    public var selectedDiscipline: StudyDiscipline = .appliedIT
    public var isUsingImportedDocument: Bool = false
    public var importedTitle: String = ""

    public var currentPageNumber: Int = 1
    public var scrollTriggerPage: Int?
    public var scrollTriggerToken: Int = 0
    public var zoomActionDelta: Int = 0
    public var zoomActionToken: Int = 0
    public var isDarkPaperFilterEnabled: Bool = false

    public var selectedChapterFilter: String?
    public var searchQuery: String = ""
    public var searchHits: [PDFSearchHit] = []
    public var highlightedPDFSelections: [PDFSelection] = []

    public var activeSelectionSnippet: String = ""
    public var activeSelectionPage: Int = 1

    public var draftExcerptText: String = ""
    public var draftChapterLabel: String = ""
    public var draftPageNumber: Int = 1
    public var draftMarginNote: String = ""
    public var draftAccentCategory: EdgeRelationType = .causal
    public var isComposerExpanded: Bool = false

    private var cachedBuiltInPDFs: [StudyDiscipline: PDFDocument] = [:]
    private var cachedBuiltInIndexes: [StudyDiscipline: PDFIndexedDocument] = [:]
    private var importedPDFDocument: PDFDocument?
    private var importedIndexedDocument: PDFIndexedDocument?
    private var currentSelectionRef: PDFSelection?

    /// 初始化原典阅读器状态协调器。
    ///
    /// 【业务意图】：构建轻量可观测状态容器，延迟加载 PDF 渲染缓存直到视图首次需要。
    /// 【边界条件】：默认展示「本文抜粋ビュー」与 `.appliedIT` 学科教材。
    /// 【副作用说明】：无副作用。
    public init() {}

    /// 当前活跃教材蓝图（内置 6 大学科返回对应蓝图；外部导入 PDF 返回 `nil`）。
    public var activeBlueprint: JapaneseTextbookBlueprint? {
        guard !isUsingImportedDocument else { return nil }
        return JapaneseStudyTextbookCorpus.blueprint(for: selectedDiscipline)
    }

    /// 当前活跃 `PDFKit.PDFDocument` 实例。
    public var activePDFDocument: PDFDocument? {
        if isUsingImportedDocument {
            return importedPDFDocument
        }
        return cachedBuiltInPDFs[selectedDiscipline]
    }

    /// 当前活跃的页级与章节检索索引。
    public var activeIndexedDocument: PDFIndexedDocument? {
        if isUsingImportedDocument {
            return importedIndexedDocument
        }
        return cachedBuiltInIndexes[selectedDiscipline]
    }

    /// 当前教材或外部 PDF 书名。
    public var activeDocumentTitle: String {
        if isUsingImportedDocument {
            return importedTitle.isEmpty ? "外部原典PDF" : importedTitle
        }
        return JapaneseStudyTextbookCorpus.blueprint(for: selectedDiscipline).documentTitle
    }

    /// 总页数（至少返回 `1` 防除以零）。
    public var totalPageCount: Int {
        max(1, activePDFDocument?.pageCount ?? activeIndexedDocument?.pageCount ?? 1)
    }

    /// 首次进入阅读器时按当前活跃概念学科自动加载内置 PDF 与索引。
    ///
    /// 【业务意图】：确保用户在进入原典阅读器瞬间即可阅读、检索并翻页 6 大学科离线日语教材。
    /// 【边界条件】：若目标学科已存在缓存，直接复用而不重复生成 PDF 数据。
    /// 【副作用说明】：可能调用 `PDFStudyDocumentEngine.generateTextbookPDFData(for:)` 生成内存 PDF。
    public func ensureLoaded(
        engine: PDFStudyDocumentEngine,
        preferredDiscipline: StudyDiscipline?
    ) {
        if let preferredDiscipline, !isUsingImportedDocument {
            selectedDiscipline = preferredDiscipline
        }
        if !isUsingImportedDocument {
            loadBuiltInTextbook(selectedDiscipline, engine: engine)
        }
    }

    /// 切换到指定学科的内置日语教材 PDF。
    ///
    /// 【业务意图】：在 6 大专业学科之间无延迟切换原典教材并重建章节列表与检索高亮。
    /// 【边界条件】：缓存命中时毫秒级切换；自动重置页码至第 1 页并重新执行当前检索词匹配。
    /// 【副作用说明】：更新内部 `PDFDocument` 缓存与当前检索高亮列表。
    public func selectDiscipline(_ discipline: StudyDiscipline, engine: PDFStudyDocumentEngine) {
        isUsingImportedDocument = false
        selectedDiscipline = discipline
        selectedChapterFilter = nil
        currentPageNumber = 1
        clearSelectionState()
        loadBuiltInTextbook(discipline, engine: engine)
        if !searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            performSearch(searchQuery, engine: engine)
        } else {
            highlightedPDFSelections = []
            searchHits = []
        }
    }

    /// 导入外部本地 PDF 文件（例如用户自己的日语专业书或讲义）并构建页级检索索引。
    ///
    /// 【业务意图】：支持真实文件导入并在统一界面内划词摘录。
    /// 【边界条件】：安全处理安全作用域资源访问（`startAccessingSecurityScopedResource`）；损坏 PDF 抛出日语本地化错误。
    /// 【副作用说明】：读取指定文件并切换当前活跃文档为外部 PDF。
    public func importExternalPDF(url: URL, engine: PDFStudyDocumentEngine) throws {
        let didStart = url.startAccessingSecurityScopedResource()
        defer {
            if didStart {
                url.stopAccessingSecurityScopedResource()
            }
        }
        let data = try Data(contentsOf: url)
        guard let doc = PDFDocument(data: data) else {
            throw KataruError.exportGenerationFailed("選択されたPDFファイルを読み込めませんでした。")
        }
        let indexed = try engine.indexDocument(data: data, fallbackTitle: url.deletingPathExtension().lastPathComponent)
        importedPDFDocument = doc
        importedIndexedDocument = indexed
        importedTitle = indexed.documentTitle
        isUsingImportedDocument = true
        selectedChapterFilter = nil
        currentPageNumber = 1
        clearSelectionState()
        displayMode = .pdfOriginal
        if !searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            performSearch(searchQuery, engine: engine)
        }
    }

    /// 在当前原典文档内执行全文关键词搜索，同时更新「本文抜粋ビュー」命中卡片与「PDF原典ビュー」高亮选区。
    ///
    /// 【业务意图】：双向同步检索结果——本文模式高亮文字，PDF 模式高亮页面矩形并支持点击直跳。
    /// 【边界条件】：空查询时清空全部检索结果和高亮选区。
    /// 【副作用说明】：更新 `searchHits` 与 `highlightedPDFSelections`。
    public func performSearch(_ query: String, engine: PDFStudyDocumentEngine) {
        searchQuery = query
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let indexed = activeIndexedDocument else {
            searchHits = []
            highlightedPDFSelections = []
            return
        }

        searchHits = engine.search(
            query: trimmed,
            chapterFilter: selectedChapterFilter,
            in: indexed,
            limit: 18
        )

        if let pdfDoc = activePDFDocument {
            let tokens = trimmed
                .replacingOccurrences(of: "　", with: " ")
                .split(separator: " ")
                .map(String.init)
                .filter { !$0.isEmpty }
            var selections: [PDFSelection] = []
            for token in tokens.prefix(3) {
                let found = pdfDoc.findString(token, withOptions: [.caseInsensitive])
                selections.append(contentsOf: found.prefix(24))
            }
            highlightedPDFSelections = selections
        } else {
            highlightedPDFSelections = []
        }
    }

    /// 切换章节筛选并重新运行当前搜索（若存在）。
    ///
    /// 【业务意图】：支持按章聚焦阅读与章内关键词检索。
    /// 【边界条件】：点击已选中的章节时自动清除过滤。
    /// 【副作用说明】：更新 `selectedChapterFilter` 并触发检索刷新或跳页。
    public func toggleChapterAnchor(_ anchor: PDFChapterAnchor, engine: PDFStudyDocumentEngine) {
        if selectedChapterFilter == anchor.chapterLabel {
            selectedChapterFilter = nil
        } else {
            selectedChapterFilter = anchor.chapterLabel
            requestScrollToPage(anchor.startPage)
        }
        if !searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            performSearch(searchQuery, engine: engine)
        }
    }

    /// 请求 `PDFView` 跳转到指定 1-based 页码。
    ///
    /// 【业务意图】：将目次锚点、前后翻页按钮及检索命中条目与 `PDFView` 同步联动。
    /// 【边界条件】：页码安全钳制在 `1 ... totalPageCount`。
    /// 【副作用说明】：递增 `scrollTriggerToken` 通知 `UIViewRepresentable` 滚动至目标页。
    public func requestScrollToPage(_ pageNumber: Int) {
        let clamped = min(totalPageCount, max(1, pageNumber))
        currentPageNumber = clamped
        scrollTriggerPage = clamped
        scrollTriggerToken += 1
    }

    /// 跳转到指定检索命中页，同时准备高亮模式展示。
    ///
    /// 【业务意图】：在 PDF 与本文视图中定位最匹配的原典语句所在页面。
    /// 【边界条件】：命中页码越界时安全钳位。
    /// 【副作用说明】：更新当前页码与滚动令牌。
    public func jumpToSearchHit(_ hit: PDFSearchHit) {
        requestScrollToPage(hit.pageNumber)
    }

    /// 触发 PDF 放大或缩小指令。
    ///
    /// 【业务意图】：在真机与模拟器无双指捏合场景下提供精准缩放调节按钮。
    /// 【边界条件】：步进标记通过 `zoomActionToken` 传递给 `PDFView`。
    /// 【副作用说明】：更新放大/缩小控制令牌。
    public func triggerZoom(delta: Int) {
        zoomActionDelta = delta
        zoomActionToken += 1
    }

    /// 处理 `PDFView` 实时发出的划词选区变更事件。
    ///
    /// 【业务意图】：在用户在原生 PDF 上拖选文字时立即提取预览片段与页码，激活底部浮动摘录栏。
    /// 【边界条件】：空选区时重置预览文字；跨页选区自动识别起始页。
    /// 【副作用说明】：更新选中文本与页码预览状态。
    public func handlePDFSelectionChanged(_ selection: PDFSelection?, engine: PDFStudyDocumentEngine) {
        currentSelectionRef = selection
        guard let selection,
              let doc = activePDFDocument,
              let extracted = engine.extractSelectionExcerpt(
                  from: doc,
                  selection: selection,
                  indexedDocument: activeIndexedDocument
              ) else {
            activeSelectionSnippet = ""
            return
        }
        activeSelectionSnippet = extracted.highlightedText
        activeSelectionPage = extracted.pageNumber
    }

    /// 将「本文抜粋ビュー」点选的句子、引文或提示框填入摘录编辑托盘。
    ///
    /// 【业务意图】：提供零阻尼一键摘录与可选边注添加流程。
    /// 【边界条件】：自动反查该句在 `PDFIndexedDocument` 中的实际物理页码。
    /// 【副作用说明】：弹出底部摘录编辑器。
    public func prepareExcerptFromProse(
        text: String,
        chapterLabel: String,
        defaultCategory: EdgeRelationType = .causal
    ) {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }
        let resolvedPage = JapaneseProseHighlightSupport.resolvePageNumber(
            forSentence: cleaned,
            chapterLabel: chapterLabel,
            in: activeIndexedDocument
        )
        draftExcerptText = cleaned
        draftChapterLabel = chapterLabel
        draftPageNumber = resolvedPage
        draftAccentCategory = defaultCategory
        draftMarginNote = ""
        isComposerExpanded = true
    }

    /// 将当前 `PDFView` 中拖拽选中的选区预装载到摘录编辑托盘。
    ///
    /// 【业务意图】：无缝承接 PDFKit 原生划词选区生成结构化 `SourceExcerpt`。
    /// 【边界条件】：若当前无合法 PDF 选区，自动回退截取当前页第一条核心语句。
    /// 【副作用说明】：打开底部摘录编辑器。
    public func prepareExcerptFromPDFSelection(engine: PDFStudyDocumentEngine) {
        if let doc = activePDFDocument,
           let sel = currentSelectionRef,
           let extracted = engine.extractSelectionExcerpt(
               from: doc,
               selection: sel,
               indexedDocument: activeIndexedDocument
           ) {
            draftExcerptText = extracted.highlightedText
            draftChapterLabel = extracted.chapterLabel
            draftPageNumber = extracted.pageNumber
            draftAccentCategory = .causal
            draftMarginNote = ""
            isComposerExpanded = true
            return
        }
        prepareCurrentPageQuickExcerpt(engine: engine)
    }

    /// 截取当前物理页的核心代表句装载进摘录编辑托盘（便于单手轻触或模拟器快速摘录）。
    ///
    /// 【业务意图】：即使不方便拖动微小文本手柄，也能单指从当前阅读页提取要点句子。
    /// 【边界条件】：当前页文本为空时提示安全兜底正文。
    /// 【副作用说明】：预填充摘录托盘并展开。
    public func prepareCurrentPageQuickExcerpt(engine: PDFStudyDocumentEngine) {
        guard let page = activeIndexedDocument?.page(number: currentPageNumber)
                ?? activeIndexedDocument?.pages.first else {
            return
        }
        let sentences = JapaneseProseHighlightSupport.splitClickableSentences(in: page.normalizedText)
        let candidate = sentences.first(where: { $0.count >= 20 && !$0.hasPrefix("第") })
            ?? sentences.first
            ?? page.normalizedText
        draftExcerptText = String(candidate.prefix(240))
        draftChapterLabel = page.chapterLabel
        draftPageNumber = page.pageNumber
        draftAccentCategory = .causal
        draftMarginNote = ""
        isComposerExpanded = true
    }

    /// 一键将当前编辑托盘的内容持久化保存为当前活跃概念的 `SourceExcerpt`。
    ///
    /// 【业务意图】：调用 `workspace.appendSourceExcerpt(_:)` 完成数据写库、S1 锚定与触觉反馈。
    /// 【边界条件】：正文为空时安全拦截不写入脏数据。
    /// 【副作用说明】：向当前概念追加 `SourceExcerpt` 并清空草稿状态。
    public func commitDraftExcerpt(to workspace: KataruWorkspaceViewModel) {
        let trimmed = draftExcerptText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let excerpt = workspace.container.pdfDocumentEngine.makeSourceExcerpt(
            documentTitle: activeDocumentTitle,
            chapterLabel: draftChapterLabel,
            pageNumber: draftPageNumber,
            selectedText: trimmed,
            marginNote: draftMarginNote,
            accentCategory: draftAccentCategory
        )
        workspace.appendSourceExcerpt(excerpt)
        draftMarginNote = ""
        draftExcerptText = ""
        isComposerExpanded = false
    }

    /// 一键将检索命中条目直接转化为 `SourceExcerpt` 并保存到当前概念。
    ///
    /// 【业务意图】：让用户在搜到关键句的瞬间 1 次点击即可完成摘录入库。
    /// 【边界条件】：自动携带检索关键词生成自然日语页边批注。
    /// 【副作用说明】：向 `workspace.activeConcept` 写入 `SourceExcerpt`。
    public func quickSaveSearchHit(_ hit: PDFSearchHit, to workspace: KataruWorkspaceViewModel) {
        let excerpt = hit.toSourceExcerpt(accentCategory: .causal)
        workspace.appendSourceExcerpt(excerpt)
    }

    private func loadBuiltInTextbook(_ discipline: StudyDiscipline, engine: PDFStudyDocumentEngine) {
        if cachedBuiltInPDFs[discipline] == nil || cachedBuiltInIndexes[discipline] == nil {
            let data = engine.generateTextbookPDFData(for: discipline)
            let blueprint = JapaneseStudyTextbookCorpus.blueprint(for: discipline)
            if let pdfDoc = PDFDocument(data: data) {
                cachedBuiltInPDFs[discipline] = pdfDoc
            }
            if let indexed = try? engine.indexDocument(data: data, fallbackTitle: blueprint.documentTitle) {
                cachedBuiltInIndexes[discipline] = indexed
            }
        }
    }

    private func clearSelectionState() {
        currentSelectionRef = nil
        activeSelectionSnippet = ""
        activeSelectionPage = 1
    }
}
