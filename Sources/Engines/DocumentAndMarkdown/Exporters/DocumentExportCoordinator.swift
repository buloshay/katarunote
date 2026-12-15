import Foundation
import UniformTypeIdentifiers

/// 【职责说明】：应用支持的所有学习文档导出格式枚举。
/// 【设计模式】：策略选择键。
/// 【设计原则】：遵循开闭原则(OCP)。
public enum DocumentExportFormat: String, CaseIterable, Sendable, Hashable, Identifiable {
    case markdown
    case htmlLight
    case htmlDark
    case pdfStudySheet
    case ankiTSV
    case jsonArchive

    public var id: String { rawValue }

    /// 地道日语格式名称。
    public var japaneseTitle: String {
        switch self {
        case .markdown: return "標準 Markdown（YAML付）"
        case .htmlLight: return "和紙 HTML（ライト）"
        case .htmlDark: return "墨黒 HTML（ダーク）"
        case .pdfStudySheet: return "三眼診断シート PDF"
        case .ankiTSV: return "Anki カード束（TSV）"
        case .jsonArchive: return "構造化データ（JSON）"
        }
    }

    /// 文件扩展名。
    public var fileExtension: String {
        switch self {
        case .markdown: return "md"
        case .htmlLight, .htmlDark: return "html"
        case .pdfStudySheet: return "pdf"
        case .ankiTSV: return "tsv"
        case .jsonArchive: return "json"
        }
    }

    /// 对应系统 `UTType`。
    public var contentType: UTType {
        switch self {
        case .markdown: return .plainText
        case .htmlLight, .htmlDark: return .html
        case .pdfStudySheet: return .pdf
        case .ankiTSV: return .tabSeparatedText
        case .jsonArchive: return .json
        }
    }
}

/// 【职责说明】：封装一次导出生成的二进制载荷、推荐日语文件名与统计信息。
/// 【设计模式】：数据传输对象 (Export Artifact DTO)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约。
public struct DocumentExportArtifact: Sendable, Hashable {
    public let format: DocumentExportFormat
    public let suggestedFilename: String
    public let data: Data
    public let byteCount: Int
    public let generatedAt: Date

    public init(
        format: DocumentExportFormat,
        suggestedFilename: String,
        data: Data,
        generatedAt: Date = Date()
    ) {
        self.format = format
        self.suggestedFilename = suggestedFilename
        self.data = data
        self.byteCount = data.count
        self.generatedAt = generatedAt
    }
}

/// 【职责说明】：实现 `IDocumentExporter` 协议的统一多格式导出门面协调器，按策略模式调度各专业导出器。
/// 【设计模式】：外观模式 + 策略组合器 (Facade + Strategy Registry)。
/// 【设计原则】：遵循开闭原则(OCP)、依赖倒置原则(DIP)与迪米特法则(LoD)。
public struct DocumentExportCoordinator: IDocumentExporter {
    private let markdownStrategy: IMarkdownExportStrategy
    private let htmlStrategy: IHTMLExportStrategy
    private let pdfStrategy: IPDFStudySheetExportStrategy
    private let ankiStrategy: IAnkiTSVExportStrategy

    public init(
        markdownStrategy: IMarkdownExportStrategy = MarkdownExporter(),
        htmlStrategy: IHTMLExportStrategy = HTMLExporter(),
        pdfStrategy: IPDFStudySheetExportStrategy = PDFStudySheetRenderer(),
        ankiStrategy: IAnkiTSVExportStrategy = AnkiTSVExporter()
    ) {
        self.markdownStrategy = markdownStrategy
        self.htmlStrategy = htmlStrategy
        self.pdfStrategy = pdfStrategy
        self.ankiStrategy = ankiStrategy
    }

    /// 导出标准 Markdown + YAML Frontmatter 字符串。
    ///
    /// 【业务意图】：满足 `IDocumentExporter` 协议契约，为 Obsidian・GitHub・Bear 提供跨平台文本归档。
    /// 【边界条件】：无外部状态修改，始终输出合法 UTF-8 Markdown。
    /// 【副作用说明】：纯函数无副作用。
    public func exportMarkdown(concept: ConceptUnit, report: GapDiagnosticReport?) -> String {
        markdownStrategy.export(
            concept: concept,
            report: report,
            options: MarkdownExportOptions()
        )
    }

    /// 导出明暗自适应（和紙/墨黒）且支持 `<ruby>` 标签的独立 HTML5 字符串。
    ///
    /// 【业务意图】：满足 `IDocumentExporter` 协议契约，供系统浏览器浏览与打印。
    /// 【边界条件】：根据 `darkAppearance` 设定默认呈现外观，同时保留系统色彩偏好媒体查询。
    /// 【副作用说明】：纯函数无副作用。
    public func exportHTML(concept: ConceptUnit, report: GapDiagnosticReport?, darkAppearance: Bool) -> String {
        htmlStrategy.export(concept: concept, report: report, darkAppearance: darkAppearance)
    }

    /// 导出多页排版优雅的日语学习与三眼诊断成绩单 PDF 二进制数据。
    ///
    /// 【业务意图】：满足 `IDocumentExporter` 协议契约，用于打印与分享。
    /// 【边界条件】：即使缺少诊断报告也能生成完整研究型笔记 PDF。
    /// 【副作用说明】：纯函数无副作用。
    public func exportPDFData(concept: ConceptUnit, report: GapDiagnosticReport?) -> Data {
        pdfStrategy.renderStudySheetPDF(concept: concept, report: report)
    }

    /// 导出带 `<ruby>` 与因果提问卡片的正反面 Anki TSV 文本。
    ///
    /// 【业务意图】：满足 `IDocumentExporter` 协议契约，支持一键导入 Anki。
    /// 【边界条件】：对空概念数组返回仅带 Anki 头指令的文本。
    /// 【副作用说明】：纯函数无副作用。
    public func exportAnkiTSV(concepts: [ConceptUnit]) -> String {
        ankiStrategy.export(concepts: concepts, options: AnkiTSVExportOptions())
    }

    /// 使用统一格式枚举生成完整的 `DocumentExportArtifact`（含安全文件名与 UTF-8/PDF 二进制体）。
    ///
    /// 【业务意图】：供 UI 分享面板（`ShareLink` / `UIActivityViewController`）直接按格式一键产出文件。
    /// 【边界条件】：对概念标题中的路径保留字符自动消毒，避免临时文件写入失败。
    /// 【副作用说明】：纯内存构建。
    public func generateArtifact(
        format: DocumentExportFormat,
        concept: ConceptUnit,
        report: GapDiagnosticReport?
    ) throws -> DocumentExportArtifact {
        let baseName = sanitizeFilenameComponent(concept.title)
        let data: Data

        switch format {
        case .markdown:
            let md = exportMarkdown(concept: concept, report: report)
            data = Data(md.utf8)
        case .htmlLight:
            let html = exportHTML(concept: concept, report: report, darkAppearance: false)
            data = Data(html.utf8)
        case .htmlDark:
            let html = exportHTML(concept: concept, report: report, darkAppearance: true)
            data = Data(html.utf8)
        case .pdfStudySheet:
            data = exportPDFData(concept: concept, report: report)
        case .ankiTSV:
            let tsv = exportAnkiTSV(concepts: [concept])
            data = Data(tsv.utf8)
        case .jsonArchive:
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            data = try encoder.encode(concept)
        }

        guard !data.isEmpty else {
            throw KataruError.exportGenerationFailed("出力データが空になりました。")
        }

        let suffixLabel: String
        switch format {
        case .markdown: suffixLabel = "ノート"
        case .htmlLight: suffixLabel = "和紙HTML"
        case .htmlDark: suffixLabel = "墨黒HTML"
        case .pdfStudySheet: suffixLabel = "三眼診断シート"
        case .ankiTSV: suffixLabel = "Ankiカード"
        case .jsonArchive: suffixLabel = "アーカイブ"
        }

        let filename = "\(baseName)_\(suffixLabel).\(format.fileExtension)"
        return DocumentExportArtifact(
            format: format,
            suggestedFilename: filename,
            data: data
        )
    }

    /// 将整组专题概念导出为合订本 Markdown 讲义。
    ///
    /// 【业务意图】：方便资格考试冲刺前将一整个专题（Deck）的费曼笔记合订为一册讲义。
    /// 【边界条件】：空数组时抛出 `KataruError.emptyDraftContent`。
    /// 【副作用说明】：纯函数无副作用。
    public func exportStudyDeckMarkdownBook(deck: StudyDeck, concepts: [ConceptUnit]) throws -> String {
        guard !concepts.isEmpty else {
            throw KataruError.emptyDraftContent
        }
        var parts: [String] = [
            "# \(deck.title) — ファインマン統合講義録",
            "> 分野：\(deck.discipline.japaneseTitle) ／ 収録概念数：\(concepts.count)件 ／ 出力日：\(JapaneseFormatters.fullDateWithWeekday(Date()))",
            "---"
        ]
        for concept in concepts {
            let single = markdownStrategy.export(
                concept: concept,
                report: concept.lastReport,
                options: MarkdownExportOptions(
                    includeYAMLFrontmatter: false,
                    rubyMode: .parentheticalKana,
                    convertWikiLinksToStandardLinks: false,
                    includeDiagnosticSummary: true,
                    includeOralHistory: false
                )
            )
            parts.append(single)
            parts.append("---")
        }
        return parts.joined(separator: "\n\n")
    }

    /// 将导出的产物写入临时沙盒文件以供系统分享面板调用。
    ///
    /// 【业务意图】：配合 `ShareLink` 或文件导出器提供稳定的临时文件 `URL`。
    /// 【边界条件】：使用专属导出子目录避免覆盖其他缓存文件。
    /// 【副作用说明】：写入应用临时目录。
    public func writeToTemporaryFile(_ artifact: DocumentExportArtifact) throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("KataruExports", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let targetURL = dir.appendingPathComponent(artifact.suggestedFilename)
        try artifact.data.write(to: targetURL, options: [.atomic])
        return targetURL
    }
}

private extension DocumentExportCoordinator {
    func sanitizeFilenameComponent(_ raw: String) -> String {
        let invalid = CharacterSet(charactersIn: "/:\\?%*|\"<>")
        let parts = raw.components(separatedBy: invalid)
        let joined = parts.joined(separator: "_").trimmingCharacters(in: .whitespacesAndNewlines)
        return joined.isEmpty ? "語るノート資料" : joined
    }
}
