import CoreText
import Foundation
import PDFKit
import UIKit

/// 【职责说明】：PDF 页面文本索引快照，记录单页页码、自动推断章节标题与归一化日语正文。
/// 【设计模式】：值对象 (Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct PDFPageSnapshot: Identifiable, Sendable, Hashable, Codable {
    public var id: Int { pageNumber }
    /// 从 1 开始的 PDF 物理页码。
    public let pageNumber: Int
    /// 该页关联的章节标签（如 `第1章`）。
    public let chapterLabel: String
    /// 该页提取的原始文本。
    public let rawText: String
    /// 经日语断行修复与空白归一化后的检索文本。
    public let normalizedText: String
    /// 页内检出的小节标题。
    public let detectedHeadings: [String]
    /// 净字符数。
    public let characterCount: Int

    public init(
        pageNumber: Int,
        chapterLabel: String,
        rawText: String,
        normalizedText: String,
        detectedHeadings: [String],
        characterCount: Int
    ) {
        self.pageNumber = max(1, pageNumber)
        self.chapterLabel = chapterLabel
        self.rawText = rawText
        self.normalizedText = normalizedText
        self.detectedHeadings = detectedHeadings
        self.characterCount = max(0, characterCount)
    }
}

/// 【职责说明】：PDF 文档内部章节起止页码锚点。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct PDFChapterAnchor: Identifiable, Sendable, Hashable, Codable {
    public let id: UUID
    public let chapterLabel: String
    public let title: String
    public let startPage: Int
    public let endPage: Int

    public init(
        id: UUID = UUID(),
        chapterLabel: String,
        title: String,
        startPage: Int,
        endPage: Int
    ) {
        self.id = id
        self.chapterLabel = chapterLabel
        self.title = title
        self.startPage = max(1, startPage)
        self.endPage = max(startPage, endPage)
    }
}

/// 【职责说明】：已完成全文与章节索引的 PDF 学习文献模型。
/// 【设计模式】：聚合只读模型 (Indexed Read Model)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约。
public struct PDFIndexedDocument: Identifiable, Sendable, Hashable, Codable {
    public let id: UUID
    public let documentTitle: String
    public let pageCount: Int
    public let chapters: [PDFChapterAnchor]
    public let pages: [PDFPageSnapshot]
    public let totalCharacters: Int
    public let sourceURL: URL?

    public init(
        id: UUID = UUID(),
        documentTitle: String,
        pageCount: Int,
        chapters: [PDFChapterAnchor],
        pages: [PDFPageSnapshot],
        totalCharacters: Int,
        sourceURL: URL? = nil
    ) {
        self.id = id
        self.documentTitle = documentTitle
        self.pageCount = pageCount
        self.chapters = chapters
        self.pages = pages
        self.totalCharacters = totalCharacters
        self.sourceURL = sourceURL
    }

    /// 获取指定 1-based 页码的页面快照。
    ///
    /// 【业务意图】：按物理页码快速检索对应的归一化正文与章节标签。
    /// 【边界条件】：超出文档总页数或小于 1 的页码安全返回 `nil`。
    /// 【副作用说明】：纯函数无副作用。
    public func page(number: Int) -> PDFPageSnapshot? {
        pages.first { $0.pageNumber == number }
    }
}

/// 【职责说明】：PDF 按章/关键词检索命中条目，包含上下文摘要与相关度评分。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct PDFSearchHit: Identifiable, Sendable, Hashable {
    public let id: UUID
    public let documentTitle: String
    public let pageNumber: Int
    public let chapterLabel: String
    public let matchedSnippet: String
    public let relevanceScore: Double
    public let matchedKeywords: [String]

    public init(
        id: UUID = UUID(),
        documentTitle: String,
        pageNumber: Int,
        chapterLabel: String,
        matchedSnippet: String,
        relevanceScore: Double,
        matchedKeywords: [String]
    ) {
        self.id = id
        self.documentTitle = documentTitle
        self.pageNumber = max(1, pageNumber)
        self.chapterLabel = chapterLabel
        self.matchedSnippet = matchedSnippet
        self.relevanceScore = relevanceScore
        self.matchedKeywords = matchedKeywords
    }

    /// 将当前检索命中直接转化为领域层 `SourceExcerpt` 原典摘录实体。
    ///
    /// 【业务意图】：实现“一键检索→原典摘录锚定”，无缝衔接费曼 S1 阶段。
    /// 【边界条件】：未指定边缘批注时自动附带匹配关键词说明（地道日语）。
    /// 【副作用说明】：纯函数无副作用。
    public func toSourceExcerpt(
        marginNote: String = "",
        accentCategory: EdgeRelationType = .causal
    ) -> SourceExcerpt {
        let resolvedNote: String
        if !marginNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            resolvedNote = marginNote
        } else if !matchedKeywords.isEmpty {
            resolvedNote = "キーワード「\(matchedKeywords.joined(separator: "・"))」で抽出"
        } else {
            resolvedNote = "原典より抜粋"
        }
        return SourceExcerpt(
            documentTitle: documentTitle,
            chapterLabel: chapterLabel,
            pageNumber: pageNumber,
            highlightedText: matchedSnippet,
            userMarginNote: resolvedNote,
            accentCategory: accentCategory
        )
    }
}

/// 【职责说明】：PDF 原典阅读、检索摘录与离线日语教材生成引擎接口。
/// 【设计模式】：策略与门面接口 (Facade Interface)。
/// 【设计原则】：遵循接口隔离原则(ISP)与依赖倒置原则(DIP)。
public protocol IPDFStudyDocumentEngine: Sendable {
    /// 从二进制 PDF 数据读取文本并构建分页与章节索引。
    ///
    /// 【业务意图】：解析内存 PDF 数据建立章节和页面导航索引。
    /// 【边界条件】：无效数据抛出日语ローカル错误描述。
    /// 【副作用说明】：纯内存读取无持久层副作用。
    func indexDocument(data: Data, fallbackTitle: String) throws -> PDFIndexedDocument
    /// 从本地文件 URL 读取 PDF 并构建分页与章节索引。
    ///
    /// 【业务意图】：读取沙盒或导入的外部 PDF 教材建立页级索引。
    /// 【边界条件】：文件不可读取或格式非法时抛出日语错误。
    /// 【副作用说明】：只读访问指定路径。
    func indexDocument(url: URL, fallbackTitle: String?) throws -> PDFIndexedDocument
    /// 按章节过滤与关键词检索命中片段。
    ///
    /// 【业务意图】：在整本 PDF 内高效检索章节要点与关键句子。
    /// 【边界条件】：`limit` 小于 1 时安全钳制为 1。
    /// 【副作用说明】：纯函数无副作用。
    func search(query: String, chapterFilter: String?, in indexed: PDFIndexedDocument, limit: Int) -> [PDFSearchHit]
    /// 将检索结果直接转化为领域 `SourceExcerpt` 列表。
    ///
    /// 【业务意图】：一键将搜索命中转为费曼学习法的原典摘录卡。
    /// 【边界条件】：`limit` 小于 1 时安全钳制为 1。
    /// 【副作用说明】：纯函数无副作用。
    func searchAsSourceExcerpts(query: String, chapterFilter: String?, in indexed: PDFIndexedDocument, accentCategory: EdgeRelationType, limit: Int) -> [SourceExcerpt]
    /// 从用户划词文本生成带页码与章号的 `SourceExcerpt`。
    ///
    /// 【业务意图】：将划词片段归一化后锚定至来源书籍页码。
    /// 【边界条件】：页码自动钳制为 `>= 1`；空标题与空章名填充默认值。
    /// 【副作用说明】：纯函数无副作用。
    func makeSourceExcerpt(documentTitle: String, chapterLabel: String, pageNumber: Int, selectedText: String, marginNote: String, accentCategory: EdgeRelationType) -> SourceExcerpt
    /// 为指定蓝图程序化生成多页精美排版日语教材 PDF 数据。
    ///
    /// 【业务意图】：通过两阶段测量生成带精确目录页码的离线和纸教材 PDF。
    /// 【边界条件】：空章节列表仍安全输出封面与目录页。
    /// 【副作用说明】：纯内存渲染输出 `Data`。
    func generateTextbookPDFData(for blueprint: JapaneseTextbookBlueprint) -> Data
    /// 为指定学习学科生成对应的内置离线日语教材 PDF 数据。
    ///
    /// 【业务意图】：根据学科从内置语料库挑选对应原典教材并渲染 PDF。
    /// 【边界条件】：覆盖全部 6 大领域枚举值。
    /// 【副作用说明】：纯内存渲染输出 `Data`。
    func generateTextbookPDFData(for discipline: StudyDiscipline) -> Data
    /// 生成并缓存指定学科的离线日语教材 PDF 到本地文件系统并返回可被 `PDFKit` 直接加载的 `URL`。
    ///
    /// 【业务意图】：确保模拟器与真机首次进入即可浏览并划词内置原典教材。
    /// 【边界条件】：已有有效缓存文件（>4KB）直接复用不重复生成。
    /// 【副作用说明】：可能创建目标目录并写入 `.pdf` 缓存文件。
    func ensureCachedTextbookPDF(for discipline: StudyDiscipline, cacheDirectory: URL?) throws -> URL
}

/// 【职责说明】：基于 `PDFKit` 与 `UIGraphicsPDFRenderer` 的日语 PDF 文献引擎实现。
/// 【设计模式】：外观模式 + 模板方法渲染器 (Facade + Two-Pass PDF Renderer)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 并发安全契约（无状态 `Sendable`）。
public struct PDFStudyDocumentEngine: IPDFStudyDocumentEngine {
    public init() {}

    /// 从 PDF 二进制数据提取分页文本与章节锚点。
    ///
    /// 【业务意图】：支持读取本地生成教材或用户导入的外部日语专业书 PDF。
    /// 【边界条件】：无法解析 PDF 数据时抛出 `KataruError.exportGenerationFailed`（全量日语错误描述）。
    /// 【副作用说明】：纯内存解析，无持久层写入。
    public func indexDocument(data: Data, fallbackTitle: String = "原典資料") throws -> PDFIndexedDocument {
        guard let pdfDoc = PDFDocument(data: data) else {
            throw KataruError.exportGenerationFailed("PDFデータの読み込みに失敗しました。")
        }
        return extractIndex(from: pdfDoc, sourceURL: nil, fallbackTitle: fallbackTitle)
    }

    /// 从本地 URL 读取 PDF 文件并构建分页索引。
    ///
    /// 【业务意图】：直接对接 `UIDocumentPicker` 或内置离线教材目录的文件路径。
    /// 【边界条件】：文件不可读或损坏时抛出规范日语错误。
    /// 【副作用说明】：只读访问指定文件 URL。
    public func indexDocument(url: URL, fallbackTitle: String? = nil) throws -> PDFIndexedDocument {
        guard let pdfDoc = PDFDocument(url: url) else {
            throw KataruError.exportGenerationFailed("PDFファイル（\(url.lastPathComponent)）を開けませんでした。")
        }
        let defaultTitle = fallbackTitle ?? url.deletingPathExtension().lastPathComponent
        return extractIndex(from: pdfDoc, sourceURL: url, fallbackTitle: defaultTitle)
    }

    /// 从 `PDFView` 用户的划词选区 `PDFSelection` 直接构建 `SourceExcerpt`。
    ///
    /// 【业务意图】：还原 MarginNote 级“在 PDF 中划词即生成概念摘录卡”体验。
    /// 【边界条件】：选区为空文本时返回 `nil`；多页跨页选区取起始页码并自动修复日语换行断字。
    /// 【副作用说明】：纯函数无副作用。
    @MainActor
    public func extractSelectionExcerpt(
        from pdfDocument: PDFDocument,
        selection: PDFSelection,
        indexedDocument: PDFIndexedDocument?,
        marginNote: String = "",
        accentCategory: EdgeRelationType = .causal
    ) -> SourceExcerpt? {
        guard let rawText = selection.string else { return nil }
        let cleaned = normalizeJapanesePDFProse(rawText)
        guard !cleaned.isEmpty else { return nil }

        let firstPage = selection.pages.first
        let pageIndex = firstPage.map { pdfDocument.index(for: $0) } ?? 0
        let oneBasedPage = max(1, pageIndex + 1)

        let titleFromAttributes = (pdfDocument.documentAttributes?[PDFDocumentAttribute.titleAttribute] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedTitle = indexedDocument?.documentTitle
            ?? (titleFromAttributes?.isEmpty == false ? titleFromAttributes! : "原典資料")

        let resolvedChapter: String
        if let snap = indexedDocument?.page(number: oneBasedPage) {
            resolvedChapter = snap.chapterLabel
        } else if let pageText = firstPage?.string,
                  let detected = detectFirstChapterHeading(in: pageText) {
            resolvedChapter = detected
        } else {
            resolvedChapter = "p.\(oneBasedPage) 付近"
        }

        return makeSourceExcerpt(
            documentTitle: resolvedTitle,
            chapterLabel: resolvedChapter,
            pageNumber: oneBasedPage,
            selectedText: cleaned,
            marginNote: marginNote,
            accentCategory: accentCategory
        )
    }

    /// 在索引后的 PDF 中按章节与关键词检索相关句子与片段。
    ///
    /// 【业务意图】：快速定位教材中的定义、原因链与例外境界描述。
    /// 【边界条件】：忽略全角/半角差异及多余空白；空查询时优先返回各章节开篇要点摘录。
    /// 【副作用说明】：纯函数无副作用。
    public func search(
        query: String,
        chapterFilter: String? = nil,
        in indexed: PDFIndexedDocument,
        limit: Int = 12
    ) -> [PDFSearchHit] {
        let effectiveLimit = max(1, limit)
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let filteredPages: [PDFPageSnapshot]
        if let filter = chapterFilter?.trimmingCharacters(in: .whitespacesAndNewlines), !filter.isEmpty {
            let normFilter = normalizeForSearch(filter)
            filteredPages = indexed.pages.filter {
                normalizeForSearch($0.chapterLabel).contains(normFilter)
                    || $0.detectedHeadings.contains(where: { normalizeForSearch($0).contains(normFilter) })
            }
        } else {
            filteredPages = indexed.pages
        }

        guard !trimmedQuery.isEmpty else {
            return filteredPages.prefix(effectiveLimit).compactMap { page in
                let snippet = extractLeadSentence(from: page.normalizedText, maxChars: 140)
                guard !snippet.isEmpty else { return nil }
                return PDFSearchHit(
                    documentTitle: indexed.documentTitle,
                    pageNumber: page.pageNumber,
                    chapterLabel: page.chapterLabel,
                    matchedSnippet: snippet,
                    relevanceScore: 1.0,
                    matchedKeywords: []
                )
            }
        }

        let queryTokens = splitJapaneseQueryTokens(trimmedQuery)
        let normFullQuery = normalizeForSearch(trimmedQuery)
        var hits: [PDFSearchHit] = []

        for page in filteredPages {
            let sentences = splitJapaneseSentences(page.normalizedText)
            for sentence in sentences {
                let normSentence = normalizeForSearch(sentence)
                guard !normSentence.isEmpty else { continue }

                var score = 0.0
                var matched: [String] = []

                if normSentence.contains(normFullQuery) {
                    score += 5.0
                }
                for token in queryTokens {
                    let normTok = normalizeForSearch(token)
                    guard !normTok.isEmpty else { continue }
                    if normSentence.contains(normTok) {
                        score += 2.0 + min(2.0, Double(normTok.count) * 0.25)
                        matched.append(token)
                    }
                }
                if normalizeForSearch(page.chapterLabel).contains(normFullQuery) {
                    score += 1.2
                }
                if sentence.contains("【") || sentence.contains("原則") || sentence.contains("定義") || sentence.contains("境界") {
                    score += 0.6
                }

                if score > 0 {
                    let trimmedSnippet = clampSnippet(sentence, maxChars: 220)
                    hits.append(PDFSearchHit(
                        documentTitle: indexed.documentTitle,
                        pageNumber: page.pageNumber,
                        chapterLabel: page.chapterLabel,
                        matchedSnippet: trimmedSnippet,
                        relevanceScore: score,
                        matchedKeywords: Array(Set(matched)).sorted()
                    ))
                }
            }
        }

        return hits
            .sorted {
                if abs($0.relevanceScore - $1.relevanceScore) > 0.001 {
                    return $0.relevanceScore > $1.relevanceScore
                }
                return $0.pageNumber < $1.pageNumber
            }
            .prefix(effectiveLimit)
            .map { $0 }
    }

    /// 按章节与关键词检索并直接输出 `[SourceExcerpt]`。
    ///
    /// 【业务意图】：将搜索结果直接包装为可用于费曼 S1 阶段的原典摘录卡片数组。
    /// 【边界条件】：自动钳制 `limit >= 1`；无匹配时返回空数组。
    /// 【副作用说明】：纯函数无副作用。
    public func searchAsSourceExcerpts(
        query: String,
        chapterFilter: String? = nil,
        in indexed: PDFIndexedDocument,
        accentCategory: EdgeRelationType = .causal,
        limit: Int = 8
    ) -> [SourceExcerpt] {
        search(query: query, chapterFilter: chapterFilter, in: indexed, limit: limit)
            .map { $0.toSourceExcerpt(accentCategory: accentCategory) }
    }

    /// 构造标准规范的 `SourceExcerpt` 实体。
    ///
    /// 【业务意图】：统一归一化划词正文空白及页码下界后生成领域实体。
    /// 【边界条件】：`pageNumber < 1` 强制修正为 `1`；空书名或空章名提供日语回退标签。
    /// 【副作用说明】：纯函数无副作用。
    public func makeSourceExcerpt(
        documentTitle: String,
        chapterLabel: String,
        pageNumber: Int,
        selectedText: String,
        marginNote: String = "",
        accentCategory: EdgeRelationType = .causal
    ) -> SourceExcerpt {
        let cleaned = normalizeJapanesePDFProse(selectedText)
        return SourceExcerpt(
            documentTitle: documentTitle.isEmpty ? "原典資料" : documentTitle,
            chapterLabel: chapterLabel.isEmpty ? "本文抜粋" : chapterLabel,
            pageNumber: max(1, pageNumber),
            highlightedText: cleaned,
            userMarginNote: marginNote.trimmingCharacters(in: .whitespacesAndNewlines),
            accentCategory: accentCategory
        )
    }

    /// 使用 `UIGraphicsPDFRenderer` 为指定学科离线生成排版精致的多页日语教材 PDF。
    ///
    /// 【业务意图】：在离线或无外置文档场景下实时生成对应学科的原典学习教材。
    /// 【边界条件】：支持全部 6 大学科领域，绝不返回空数据。
    /// 【副作用说明】：纯内存渲染输出 `Data`。
    public func generateTextbookPDFData(for discipline: StudyDiscipline) -> Data {
        let blueprint = JapaneseStudyTextbookCorpus.blueprint(for: discipline)
        return generateTextbookPDFData(for: blueprint)
    }

    /// 将教材 PDF 写入本地缓存目录，便于模拟器与真机直接通过 `PDFKit` 阅览与划词。
    ///
    /// 【业务意图】：免去首次打开无文件空状态，保证 6 大学科均有立即可用的本地 PDF 原典教材。
    /// 【边界条件】：若文件已存在且大小有效（> 4KB）直接复用，避免重复渲染开销。
    /// 【副作用说明】：在缓存目录创建并写入 `.pdf` 文件。
    public func ensureCachedTextbookPDF(
        for discipline: StudyDiscipline,
        cacheDirectory: URL? = nil
    ) throws -> URL {
        let baseDir: URL
        if let cacheDirectory {
            baseDir = cacheDirectory
        } else {
            let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            baseDir = caches.appendingPathComponent("KataruTextbooks", isDirectory: true)
        }

        try FileManager.default.createDirectory(at: baseDir, withIntermediateDirectories: true)
        let blueprint = JapaneseStudyTextbookCorpus.blueprint(for: discipline)
        let fileURL = baseDir.appendingPathComponent("\(blueprint.id).pdf")

        if FileManager.default.fileExists(atPath: fileURL.path),
           let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path),
           let size = attrs[.size] as? NSNumber,
           size.intValue > 4096 {
            return fileURL
        }

        let pdfData = generateTextbookPDFData(for: blueprint)
        try pdfData.write(to: fileURL, options: [.atomic])
        return fileURL
    }

    /// 两阶段分页算法生成多页日语原典教材 PDF（第一阶段测量章节页码，第二阶段生成精确目录与正文页）。
    ///
    /// 【业务意图】：生成带封面、精确目次、条文框、学术提示块与页脚页码的可选中日语文字 PDF。
    /// 【边界条件】：自动处理超长段落换页与孤行控制，防止标题孤零零留在页尾。
    /// 【副作用说明】：纯内存渲染输出 `Data`。
    public func generateTextbookPDFData(for blueprint: JapaneseTextbookBlueprint) -> Data {
        let pageRect = CGRect(x: 0, y: 0, width: 595.2, height: 841.8) // A4 縦

        // 第一阶段：先计算目次所占页数，再使用空目录测量各章节与小节落位的物理页码
        let availableTocHeightPerPage = (pageRect.height - 62) - 68
        var simulatedTocY: CGFloat = 40
        var computedTocPages = 1
        for chapter in blueprint.chapters {
            if simulatedTocY + 26 > availableTocHeightPerPage {
                computedTocPages += 1
                simulatedTocY = 0
            }
            simulatedTocY += 26
            for _ in chapter.sections {
                if simulatedTocY + 21 > availableTocHeightPerPage {
                    computedTocPages += 1
                    simulatedTocY = 0
                }
                simulatedTocY += 21
            }
        }
        let tocEntryStartOffset = 1 + computedTocPages
        let dryRunResult = renderAllPages(
            blueprint: blueprint,
            pageRect: pageRect,
            tocEntries: [],
            tocPageCount: computedTocPages,
            startingContentPageNumber: tocEntryStartOffset + 1,
            dryRunMeasureOnly: true
        )

        // 第二阶段：携带真实页码与真实总页数重新生成完整 PDF
        let finalData = renderAllPagesWithData(
            blueprint: blueprint,
            pageRect: pageRect,
            tocEntries: dryRunResult.entries,
            totalPages: dryRunResult.totalPages,
            tocPageCount: computedTocPages,
            startingContentPageNumber: tocEntryStartOffset + 1
        )
        return finalData
    }
}

// MARK: - 私有 PDFKit 提取与日语文本归一化

private extension PDFStudyDocumentEngine {
    func extractIndex(from pdfDoc: PDFDocument, sourceURL: URL?, fallbackTitle: String) -> PDFIndexedDocument {
        let attrTitle = (pdfDoc.documentAttributes?[PDFDocumentAttribute.titleAttribute] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedTitle = (attrTitle?.isEmpty == false) ? attrTitle! : fallbackTitle

        let pageCount = pdfDoc.pageCount
        var snapshots: [PDFPageSnapshot] = []
        var activeChapter = "序章・概要"
        var totalChars = 0

        var chapterTracker: [(label: String, title: String, startPage: Int, endPage: Int)] = []

        for zeroIdx in 0..<pageCount {
            let pageNum = zeroIdx + 1
            guard let pdfPage = pdfDoc.page(at: zeroIdx) else { continue }
            let rawText = pdfPage.string ?? ""
            let normalized = normalizeJapanesePDFProse(rawText)
            let headings = detectAllHeadings(in: rawText)

            if let chapterInfo = detectChapterHeadingInfo(in: rawText) {
                activeChapter = chapterInfo.fullLabel
                if var last = chapterTracker.last {
                    last.endPage = max(last.startPage, pageNum - 1)
                    chapterTracker[chapterTracker.count - 1] = last
                }
                chapterTracker.append((
                    label: chapterInfo.label,
                    title: chapterInfo.title,
                    startPage: pageNum,
                    endPage: pageNum
                ))
            } else if !chapterTracker.isEmpty {
                var last = chapterTracker[chapterTracker.count - 1]
                last.endPage = pageNum
                chapterTracker[chapterTracker.count - 1] = last
            }

            let charCount = normalized.filter { !$0.isWhitespace && !$0.isNewline }.count
            totalChars += charCount

            snapshots.append(PDFPageSnapshot(
                pageNumber: pageNum,
                chapterLabel: activeChapter,
                rawText: rawText,
                normalizedText: normalized,
                detectedHeadings: headings,
                characterCount: charCount
            ))
        }

        // 若 PDF 内部带有大纲目录（PDFOutline），合并补充章节锚点
        if chapterTracker.isEmpty, let rootOutline = pdfDoc.outlineRoot {
            extractChaptersFromOutline(rootOutline, in: pdfDoc, totalPageCount: pageCount, into: &chapterTracker)
        }

        let chapters = chapterTracker.map {
            PDFChapterAnchor(
                chapterLabel: $0.label,
                title: $0.title,
                startPage: $0.startPage,
                endPage: $0.endPage
            )
        }

        return PDFIndexedDocument(
            documentTitle: resolvedTitle,
            pageCount: pageCount,
            chapters: chapters,
            pages: snapshots,
            totalCharacters: totalChars,
            sourceURL: sourceURL
        )
    }

    func extractChaptersFromOutline(
        _ outline: PDFOutline,
        in pdfDoc: PDFDocument,
        totalPageCount: Int,
        into list: inout [(label: String, title: String, startPage: Int, endPage: Int)]
    ) {
        for i in 0..<outline.numberOfChildren {
            guard let child = outline.child(at: i) else { continue }
            if let label = child.label,
               let destPage = child.destination?.page {
                let idx = pdfDoc.index(for: destPage) + 1
                list.append((label: label, title: label, startPage: idx, endPage: max(idx, totalPageCount)))
            }
        }
        if list.count > 1 {
            for i in 0..<(list.count - 1) {
                list[i].endPage = max(list[i].startPage, list[i + 1].startPage - 1)
            }
        }
    }

    /// 修复 PDF 提取文本中常见的日语全角字符间意外换行断行，保留段落空行与英文单词间隔。
    func normalizeJapanesePDFProse(_ raw: String) -> String {
        let unified = raw
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        let lines = unified.components(separatedBy: "\n")
        var mergedParagraphs: [String] = []
        var buffer = ""

        for rawLine in lines {
            let trimmed = rawLine.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty {
                if !buffer.isEmpty {
                    mergedParagraphs.append(buffer)
                    buffer = ""
                }
                continue
            }
            // 排除页眉页脚页码噪音行（如 `第 3 頁 / 全 8 頁`）
            if trimmed.range(of: #"^第\s*\d+\s*頁\s*/\s*全\s*\d+\s*頁$"#, options: .regularExpression) != nil {
                continue
            }
            if isLikelyHeadingLine(trimmed) {
                if !buffer.isEmpty {
                    mergedParagraphs.append(buffer)
                    buffer = ""
                }
                mergedParagraphs.append(trimmed)
                continue
            }
            if buffer.isEmpty {
                buffer = trimmed
            } else if shouldJoinWithoutSpace(previous: buffer, next: trimmed) {
                buffer += trimmed
            } else {
                buffer += " " + trimmed
            }
        }
        if !buffer.isEmpty {
            mergedParagraphs.append(buffer)
        }
        return mergedParagraphs.joined(separator: "\n")
    }

    func shouldJoinWithoutSpace(previous: String, next: String) -> Bool {
        guard let lastChar = previous.last, let firstChar = next.first else { return false }
        return isJapaneseWideChar(lastChar) || isJapaneseWideChar(firstChar)
    }

    func isJapaneseWideChar(_ ch: Character) -> Bool {
        DocumentFormattingSupport.isJapaneseWideCharacter(ch)
    }

    func isLikelyHeadingLine(_ line: String) -> Bool {
        let patterns = [
            #"^第\s*[0-9０-９一二三四五六七八九十]+\s*[章節条項編]"#,
            #"^\d+\.\d+[\s　]+"#,
            #"^【.+】"#
        ]
        return patterns.contains { line.range(of: $0, options: .regularExpression) != nil }
    }

    func detectFirstChapterHeading(in text: String) -> String? {
        detectChapterHeadingInfo(in: text)?.fullLabel
    }

    func detectChapterHeadingInfo(in text: String) -> (label: String, title: String, fullLabel: String)? {
        let lines = text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        // 跳过目次页及以 `p.<数字>` 结尾的目录跳转行，避免目录误判为章节起始页
        let isTOCPage = lines.prefix(2).contains { $0.hasPrefix("目次") || $0.contains("｜ 目次") }
        guard !isTOCPage else { return nil }

        guard let regex = try? NSRegularExpression(
            pattern: #"^(第\s*[0-9０-９一二三四五六七八九十]+\s*章)[\s　]*(.*)$"#
        ) else {
            return nil
        }

        for (index, line) in lines.enumerated() {
            if line.range(of: #"[\s　]+p\.\s*\d+$"#, options: .regularExpression) != nil {
                continue
            }
            let nsRange = NSRange(line.startIndex..., in: line)
            if let match = regex.firstMatch(in: line, range: nsRange),
               let labelRange = Range(match.range(at: 1), in: line) {
                let rawLabel = String(line[labelRange])
                let cleanLabel = rawLabel.replacingOccurrences(of: #"[\s　]+"#, with: "", options: .regularExpression)
                var titleText = ""
                if let titleRange = Range(match.range(at: 2), in: line) {
                    titleText = String(line[titleRange]).trimmingCharacters(in: .whitespacesAndNewlines)
                }
                if titleText.isEmpty, index + 1 < lines.count {
                    let nextLine = lines[index + 1]
                    if !nextLine.hasPrefix("到達目標") && !isLikelyHeadingLine(nextLine) {
                        titleText = nextLine
                    }
                }
                let finalTitle = titleText.isEmpty ? cleanLabel : titleText
                let fullLabel = titleText.isEmpty ? cleanLabel : "\(cleanLabel) \(finalTitle)"
                return (cleanLabel, finalTitle, fullLabel)
            }
        }
        return nil
    }

    func detectAllHeadings(in text: String) -> [String] {
        text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && $0.count <= 60 && isLikelyHeadingLine($0) }
    }

    func normalizeForSearch(_ text: String) -> String {
        let mutable = NSMutableString(string: text)
        CFStringTransform(mutable, nil, kCFStringTransformFullwidthHalfwidth, false)
        return (mutable as String).lowercased().replacingOccurrences(of: "\\s+", with: "", options: .regularExpression)
    }

    func splitJapaneseQueryTokens(_ query: String) -> [String] {
        query.components(separatedBy: CharacterSet(charactersIn: " 　、,・"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    func splitJapaneseSentences(_ text: String) -> [String] {
        var sentences: [String] = []
        var buffer = ""
        for ch in text {
            buffer.append(ch)
            if ch == "。" || ch == "！" || ch == "？" || ch == "\n" {
                let trimmed = buffer.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.count >= 6 {
                    sentences.append(trimmed)
                }
                buffer = ""
            }
        }
        let remainder = buffer.trimmingCharacters(in: .whitespacesAndNewlines)
        if remainder.count >= 6 {
            sentences.append(remainder)
        }
        return sentences
    }

    func extractLeadSentence(from text: String, maxChars: Int) -> String {
        let sentences = splitJapaneseSentences(text)
        let target = sentences.first(where: { $0.count >= 18 }) ?? sentences.first ?? text
        return clampSnippet(target, maxChars: maxChars)
    }

    func clampSnippet(_ text: String, maxChars: Int) -> String {
        let single = text.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        guard single.count > maxChars else { return single }
        let idx = single.index(single.startIndex, offsetBy: maxChars)
        return String(single[..<idx]) + "…"
    }
}

// MARK: - 私有 UIGraphicsPDFRenderer 日语教材多页排版器

private extension PDFStudyDocumentEngine {
    /// 【职责说明】：第一阶段干跑测算得到的精确章节目录页码记录。
    /// 【设计模式】：内部值对象。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    struct MeasuredTOCEntry {
        let label: String
        let title: String
        let pageNumber: Int
        let isChapterLevel: Bool
    }

    func renderAllPages(
        blueprint: JapaneseTextbookBlueprint,
        pageRect: CGRect,
        tocEntries: [MeasuredTOCEntry],
        tocPageCount: Int,
        startingContentPageNumber: Int,
        dryRunMeasureOnly: Bool
    ) -> (entries: [MeasuredTOCEntry], totalPages: Int) {
        var measured: (entries: [MeasuredTOCEntry], totalPages: Int) = ([], startingContentPageNumber)
        let dummyRenderer = UIGraphicsPDFRenderer(bounds: pageRect)
        _ = dummyRenderer.pdfData { ctx in
            measured = drawTextbookBody(
                in: ctx,
                blueprint: blueprint,
                pageRect: pageRect,
                tocEntries: tocEntries,
                tocPageCount: tocPageCount,
                startingContentPageNumber: startingContentPageNumber,
                drawCoverAndTOC: !dryRunMeasureOnly
            )
        }
        return measured
    }

    func renderAllPagesWithData(
        blueprint: JapaneseTextbookBlueprint,
        pageRect: CGRect,
        tocEntries: [MeasuredTOCEntry],
        totalPages: Int,
        tocPageCount: Int,
        startingContentPageNumber: Int
    ) -> Data {
        let metadata: [String: Any] = [
            kCGPDFContextTitle as String: blueprint.documentTitle,
            kCGPDFContextAuthor as String: blueprint.authorCredit,
            kCGPDFContextCreator as String: "KataruNote 語るノート PDFStudyDocumentEngine",
            kCGPDFContextSubject as String: blueprint.discipline.japaneseTitle
        ]
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = metadata
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)

        let data = renderer.pdfData { ctx in
            _ = drawTextbookBody(
                in: ctx,
                blueprint: blueprint,
                pageRect: pageRect,
                tocEntries: tocEntries,
                tocPageCount: tocPageCount,
                startingContentPageNumber: startingContentPageNumber,
                drawCoverAndTOC: true,
                estimatedTotalPages: max(startingContentPageNumber, totalPages)
            )
        }
        return data
    }

    func drawTextbookBody(
        in context: UIGraphicsPDFRendererContext,
        blueprint: JapaneseTextbookBlueprint,
        pageRect: CGRect,
        tocEntries: [MeasuredTOCEntry],
        tocPageCount: Int,
        startingContentPageNumber: Int,
        drawCoverAndTOC: Bool,
        estimatedTotalPages: Int? = nil
    ) -> (entries: [MeasuredTOCEntry], totalPages: Int) {
        let colors = PDFDrawingSupport.PrintPalette()
        let marginX: CGFloat = 52
        let contentTopY: CGFloat = 68
        let contentBottomY: CGFloat = pageRect.height - 62
        let contentWidth: CGFloat = pageRect.width - marginX * 2

        var measuredEntries: [MeasuredTOCEntry] = []
        var currentPageNumber = 0

        let serifBold24 = PDFDrawingSupport.serifFont(size: 24, weight: .bold)
        let serifBold17 = PDFDrawingSupport.serifFont(size: 17, weight: .bold)
        let serifBold13 = PDFDrawingSupport.serifFont(size: 13.5, weight: .semibold)
        let bodyFont = UIFont.systemFont(ofSize: 10.6, weight: .regular)
        let smallFont = UIFont.systemFont(ofSize: 9.0, weight: .regular)
        let boldLabelFont = UIFont.systemFont(ofSize: 9.5, weight: .bold)

        let bodyParagraphStyle = NSMutableParagraphStyle()
        bodyParagraphStyle.lineHeightMultiple = 1.56
        bodyParagraphStyle.alignment = .left

        let finalTotalPages = max(startingContentPageNumber, (estimatedTotalPages ?? 6))

        func beginNewPage(chapterHeader: String) {
            context.beginPage()
            currentPageNumber += 1
            PDFDrawingSupport.drawPageChrome(
                pageRect: pageRect,
                marginX: marginX,
                palette: colors,
                headerLeft: "\(blueprint.documentTitle)  ｜  \(chapterHeader)",
                headerRight: "",
                footerLeft: "語るノート 原典精読資料 ・ \(blueprint.discipline.japaneseTitle)",
                pageNumber: currentPageNumber,
                totalPages: estimatedTotalPages != nil ? finalTotalPages : nil,
                drawHeaderAndFooter: currentPageNumber > 1
            )
        }

        // 第1页：封面页 + 第2页：精确目次页
        if drawCoverAndTOC {
            // Cover Page
            beginNewPage(chapterHeader: "表紙")

            // 封面左上朱印印章
            let sealRect = CGRect(x: marginX, y: 92, width: 58, height: 58)
            colors.vermilion.setStroke()
            let sealBorder = UIBezierPath(roundedRect: sealRect, cornerRadius: 6)
            sealBorder.lineWidth = 2.0
            sealBorder.stroke()
            let sealPara = NSMutableParagraphStyle()
            sealPara.alignment = .center
            ("語る\n原典" as NSString).draw(
                in: CGRect(x: sealRect.minX, y: sealRect.minY + 10, width: sealRect.width, height: 42),
                withAttributes: [
                    .font: PDFDrawingSupport.serifFont(size: 14, weight: .bold),
                    .foregroundColor: colors.vermilion,
                    .paragraphStyle: sealPara
                ]
            )

            // 学科徽章
            (blueprint.discipline.rootTagPath + "  ・  " + blueprint.editionLabel as NSString).draw(
                in: CGRect(x: marginX, y: 174, width: contentWidth, height: 22),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 10.5, weight: .semibold),
                    .foregroundColor: colors.indigo
                ]
            )

            // 主标题
            let titleAttr = NSAttributedString(
                string: blueprint.documentTitle,
                attributes: [
                    .font: serifBold24,
                    .foregroundColor: colors.inkPrimary,
                    .paragraphStyle: bodyParagraphStyle
                ]
            )
            titleAttr.draw(in: CGRect(x: marginX, y: 210, width: contentWidth, height: 95))

            // 副标题
            let subtitleAttr = NSAttributedString(
                string: blueprint.subtitle,
                attributes: [
                    .font: UIFont.systemFont(ofSize: 13, weight: .regular),
                    .foregroundColor: colors.inkSecondary,
                    .paragraphStyle: bodyParagraphStyle
                ]
            )
            subtitleAttr.draw(in: CGRect(x: marginX, y: 312, width: contentWidth, height: 60))

            // 封面结构说明卡片
            let guideBox = CGRect(x: marginX, y: 410, width: contentWidth, height: 170)
            colors.cardSurface.setFill()
            UIBezierPath(roundedRect: guideBox, cornerRadius: 10).fill()
            colors.hairline.setStroke()
            let guideBorder = UIBezierPath(roundedRect: guideBox, cornerRadius: 10)
            guideBorder.lineWidth = 1.0
            guideBorder.stroke()

            ("この原典テキストの活用法（ファインマン精読プロトコル）" as NSString).draw(
                in: CGRect(x: guideBox.minX + 18, y: guideBox.minY + 18, width: guideBox.width - 36, height: 22),
                withAttributes: [.font: boldLabelFont, .foregroundColor: colors.vermilion]
            )
            let usageText = "1. 本文や条文・定義原文を直接選択（ハイライト）して「原典抜粋カード」を生成します。\n2. 【重要要点・因果の核】と【適用境界・例外条件】を自分の平易な日本語へ翻訳します。\n3. 専門用語を残したままにしていないか、執筆工房の三眼診断で即座に検証します。"
            (usageText as NSString).draw(
                in: CGRect(x: guideBox.minX + 18, y: guideBox.minY + 48, width: guideBox.width - 36, height: 110),
                withAttributes: [
                    .font: bodyFont,
                    .foregroundColor: colors.inkPrimary,
                    .paragraphStyle: bodyParagraphStyle
                ]
            )

            // 编者签名
            ("編著：\(blueprint.authorCredit)\n収録章数：全 \(blueprint.chapters.count) 章" as NSString).draw(
                in: CGRect(x: marginX, y: 710, width: contentWidth, height: 48),
                withAttributes: [
                    .font: smallFont,
                    .foregroundColor: colors.inkSecondary,
                    .paragraphStyle: bodyParagraphStyle
                ]
            )

            // TOC Page
            beginNewPage(chapterHeader: "目次")
            var tocY = contentTopY
            ("目次  —  構成と因果の地図" as NSString).draw(
                in: CGRect(x: marginX, y: tocY, width: contentWidth, height: 30),
                withAttributes: [.font: serifBold17, .foregroundColor: colors.inkPrimary]
            )
            tocY += 40

            for entry in tocEntries {
                let rowStep: CGFloat = entry.isChapterLevel ? 26 : 21
                if tocY + rowStep > contentBottomY {
                    beginNewPage(chapterHeader: "目次（続き）")
                    tocY = contentTopY
                }
                let indent: CGFloat = entry.isChapterLevel ? 0 : 18
                let font = entry.isChapterLevel ? UIFont.systemFont(ofSize: 11.2, weight: .bold) : bodyFont
                let color = entry.isChapterLevel ? colors.inkPrimary : colors.inkSecondary

                let labelText = "\(entry.label)  \(entry.title)"
                (labelText as NSString).draw(
                    in: CGRect(x: marginX + indent, y: tocY, width: contentWidth - indent - 54, height: 20),
                    withAttributes: [.font: font, .foregroundColor: color]
                )
                let pStyle = NSMutableParagraphStyle()
                pStyle.alignment = .right
                ("p.\(entry.pageNumber)" as NSString).draw(
                    in: CGRect(x: pageRect.width - marginX - 50, y: tocY, width: 50, height: 20),
                    withAttributes: [
                        .font: UIFont.monospacedDigitSystemFont(ofSize: 10.5, weight: .semibold),
                        .foregroundColor: colors.indigo,
                        .paragraphStyle: pStyle
                    ]
                )
                tocY += entry.isChapterLevel ? 26 : 21
            }
        } else {
            // 干跑测量模式仅占固定封面+目录页码偏移
            currentPageNumber = 1 + tocPageCount
        }

        // 正文页渲染或干跑测量
        var cursorY = contentBottomY + 1 // 强制第1章立即分页开启第3页
        var isFirstContentPage = true

        func ensureSpace(_ neededHeight: CGFloat, chapterHeader: String) {
            if isFirstContentPage || cursorY + neededHeight > contentBottomY {
                beginNewPage(chapterHeader: chapterHeader)
                cursorY = contentTopY
                isFirstContentPage = false
            }
        }

        for chapter in blueprint.chapters {
            let chapterFullHeader = "\(chapter.chapterLabel)  \(chapter.title)"
            // 每一新章从新页顶部或充裕空间起始，确保排版尊严感
            ensureSpace(140, chapterHeader: chapterFullHeader)

            // 章节起始彩条与标题
            let bannerHeight: CGFloat = 64
            let bannerRect = CGRect(x: marginX, y: cursorY, width: contentWidth, height: bannerHeight)
            colors.cardSurface.setFill()
            UIBezierPath(roundedRect: bannerRect, cornerRadius: 8).fill()
            colors.vermilion.setFill()
            UIBezierPath(rect: CGRect(x: marginX, y: cursorY, width: 4.5, height: bannerHeight)).fill()

            (chapter.chapterLabel as NSString).draw(
                in: CGRect(x: marginX + 14, y: cursorY + 8, width: contentWidth - 28, height: 16),
                withAttributes: [.font: boldLabelFont, .foregroundColor: colors.vermilion]
            )
            (chapter.title as NSString).draw(
                in: CGRect(x: marginX + 14, y: cursorY + 26, width: contentWidth - 28, height: 30),
                withAttributes: [.font: serifBold17, .foregroundColor: colors.inkPrimary]
            )

            measuredEntries.append(MeasuredTOCEntry(
                label: chapter.chapterLabel,
                title: chapter.title,
                pageNumber: currentPageNumber,
                isChapterLevel: true
            ))
            cursorY += bannerHeight + 10

            // 学习目标一行引导
            let objHeight = PDFDrawingSupport.measureHeight(
                "到達目標：\(chapter.learningObjective)",
                font: smallFont,
                style: bodyParagraphStyle,
                width: contentWidth
            )
            ensureSpace(objHeight + 8, chapterHeader: chapterFullHeader)
            ("到達目標：\(chapter.learningObjective)" as NSString).draw(
                in: CGRect(x: marginX, y: cursorY, width: contentWidth, height: objHeight + 4),
                withAttributes: [.font: smallFont, .foregroundColor: colors.inkSecondary, .paragraphStyle: bodyParagraphStyle]
            )
            cursorY += objHeight + 14

            for section in chapter.sections {
                let sectionTitleLine = "\(section.sectionNumber)  \(section.heading)"
                let headingHeight = PDFDrawingSupport.measureHeight(
                    sectionTitleLine,
                    font: serifBold13,
                    style: bodyParagraphStyle,
                    width: contentWidth
                )
                ensureSpace(headingHeight + 50, chapterHeader: chapterFullHeader)

                (sectionTitleLine as NSString).draw(
                    in: CGRect(x: marginX, y: cursorY, width: contentWidth, height: headingHeight + 4),
                    withAttributes: [.font: serifBold13, .foregroundColor: colors.indigo]
                )
                measuredEntries.append(MeasuredTOCEntry(
                    label: section.sectionNumber,
                    title: section.heading,
                    pageNumber: currentPageNumber,
                    isChapterLevel: false
                ))
                cursorY += headingHeight + 8

                // 原典条文/定义框
                if let quote = section.primarySourceQuote, !quote.isEmpty {
                    let qHeight = PDFDrawingSupport.measureHeight(
                        quote,
                        font: UIFont.systemFont(ofSize: 10.0, weight: .medium),
                        style: bodyParagraphStyle,
                        width: contentWidth - 28
                    )
                    let boxHeight = qHeight + 20
                    ensureSpace(boxHeight + 8, chapterHeader: chapterFullHeader)

                    let boxRect = CGRect(x: marginX, y: cursorY, width: contentWidth, height: boxHeight)
                    colors.indigoSoft.setFill()
                    UIBezierPath(roundedRect: boxRect, cornerRadius: 6).fill()
                    colors.indigo.setFill()
                    UIBezierPath(rect: CGRect(x: marginX, y: cursorY, width: 3.5, height: boxHeight)).fill()

                    (quote as NSString).draw(
                        in: CGRect(x: marginX + 14, y: cursorY + 10, width: contentWidth - 26, height: qHeight + 4),
                        withAttributes: [
                            .font: UIFont.systemFont(ofSize: 10.0, weight: .medium),
                            .foregroundColor: colors.inkPrimary,
                            .paragraphStyle: bodyParagraphStyle
                        ]
                    )
                    cursorY += boxHeight + 10
                }

                // 正文段落
                for para in section.paragraphs {
                    let pHeight = PDFDrawingSupport.measureHeight(
                        para,
                        font: bodyFont,
                        style: bodyParagraphStyle,
                        width: contentWidth
                    )
                    ensureSpace(pHeight + 8, chapterHeader: chapterFullHeader)
                    (para as NSString).draw(
                        in: CGRect(x: marginX, y: cursorY, width: contentWidth, height: pHeight + 4),
                        withAttributes: [
                            .font: bodyFont,
                            .foregroundColor: colors.inkPrimary,
                            .paragraphStyle: bodyParagraphStyle
                        ]
                    )
                    cursorY += pHeight + 9
                }

                // 学术要点/境界例外框
                for callout in section.callouts {
                    let headerStr = "\(callout.style.japaneseHeader) \(callout.title)"
                    let hHeight = PDFDrawingSupport.measureHeight(headerStr, font: boldLabelFont, style: bodyParagraphStyle, width: contentWidth - 26)
                    let bHeight = PDFDrawingSupport.measureHeight(callout.body, font: UIFont.systemFont(ofSize: 9.8, weight: .regular), style: bodyParagraphStyle, width: contentWidth - 26)
                    let totalCalloutHeight = hHeight + bHeight + 22
                    ensureSpace(totalCalloutHeight + 10, chapterHeader: chapterFullHeader)

                    let fillColor: UIColor
                    let accentColor: UIColor
                    switch callout.style {
                    case .keyPoint:
                        fillColor = colors.indigoSoft
                        accentColor = colors.indigo
                    case .boundaryRule:
                        fillColor = colors.vermilionSoft
                        accentColor = colors.vermilion
                    case .inquiryQuestion:
                        fillColor = colors.ochreSoft
                        accentColor = colors.ochre
                    }

                    let cRect = CGRect(x: marginX, y: cursorY, width: contentWidth, height: totalCalloutHeight)
                    fillColor.setFill()
                    UIBezierPath(roundedRect: cRect, cornerRadius: 7).fill()
                    accentColor.withAlphaComponent(0.35).setStroke()
                    let border = UIBezierPath(roundedRect: cRect, cornerRadius: 7)
                    border.lineWidth = 0.8
                    border.stroke()

                    (headerStr as NSString).draw(
                        in: CGRect(x: marginX + 13, y: cursorY + 8, width: contentWidth - 26, height: hHeight + 2),
                        withAttributes: [.font: boldLabelFont, .foregroundColor: accentColor, .paragraphStyle: bodyParagraphStyle]
                    )
                    (callout.body as NSString).draw(
                        in: CGRect(x: marginX + 13, y: cursorY + 12 + hHeight, width: contentWidth - 26, height: bHeight + 4),
                        withAttributes: [.font: UIFont.systemFont(ofSize: 9.8, weight: .regular), .foregroundColor: colors.inkPrimary, .paragraphStyle: bodyParagraphStyle]
                    )
                    cursorY += totalCalloutHeight + 12
                }

                // 本节关键词脚注条
                if !section.keywords.isEmpty {
                    let kwLine = "重要語彙： " + section.keywords.joined(separator: " ・ ")
                    let kwHeight = PDFDrawingSupport.measureHeight(kwLine, font: smallFont, style: bodyParagraphStyle, width: contentWidth)
                    ensureSpace(kwHeight + 10, chapterHeader: chapterFullHeader)
                    (kwLine as NSString).draw(
                        in: CGRect(x: marginX, y: cursorY, width: contentWidth, height: kwHeight + 4),
                        withAttributes: [.font: smallFont, .foregroundColor: colors.evergreen, .paragraphStyle: bodyParagraphStyle]
                    )
                    cursorY += kwHeight + 14
                }
            }
        }

        return (measuredEntries, currentPageNumber)
    }
}
