import PDFKit
import SwiftUI
import UIKit
import WebKit

/// 【职责说明】：多格式学习档案导出预览弹窗（支持 Markdown、和紙/墨黒 HTML、A4 PDF 三眼成绩单、Anki TSV 与 JSON 预览及分享）。
/// 【设计模式】：策略预览面板 (Strategy Preview Modal) + 系统原生视图桥接 (`PDFView` / `WKWebView`)。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)与和纸/墨黑双模式视觉一致红线。
public struct DocumentExportPreviewSheet: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let workspace: KataruWorkspaceViewModel
    @Bindable private var controller: FeynmanStudioSessionController

    @State private var showRawHTMLSource: Bool = false

    /// 初始化多格式导出预览弹窗。
    ///
    /// 【业务意图】：调用 `container.documentExporter` 真实产出各类导出文件，提供所见即所得的预览与系统分享能力。
    /// 【边界条件】：在 PDF/HTML 生成失败或无选中概念时安全呈现日语错误占位说明。
    /// 【副作用说明】：写入沙盒临时目录供 `ShareLink` 使用或写入系统剪贴板。
    public init(
        workspace: KataruWorkspaceViewModel,
        controller: FeynmanStudioSessionController
    ) {
        self.workspace = workspace
        self.controller = controller
    }

    public var body: some View {
        let concept = workspace.activeConcept

        VStack(spacing: KataruSpacing.sm) {
            headerRow(concept: concept)

            formatSelectorRibbon

            if let errorMsg = controller.exportErrorMessage {
                errorBanner(errorMsg)
            } else {
                previewContentArea
            }

            footerActionsBar(concept: concept)
        }
        .padding(KataruSpacing.md)
        .washiCanvasBackground(showPaperGrain: true, grainSeed: 707, grainIntensity: 0.72)
        .onAppear {
            controller.regenerateExportPreview(workspace: workspace)
        }
        .onChange(of: controller.selectedExportFormat) { _, _ in
            showRawHTMLSource = false
            controller.regenerateExportPreview(workspace: workspace)
            workspace.container.haptics.triggerSoftSelection()
        }
    }

    private func headerRow(concept: ConceptUnit?) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 3) {
                Text("学習アーカイブ書き出し・プレビュー")
                    .font(KataruTypography.editorialTitle(scale: 0.86))
                    .foregroundStyle(palette.inkPrimary)

                if let artifact = controller.exportArtifact {
                    HStack(spacing: 8) {
                        Text(artifact.suggestedFilename)
                            .font(KataruTypography.monoMetric(size: 11.5))
                            .foregroundStyle(palette.indigo)
                            .lineLimit(1)
                        Text(ByteCountFormatter.string(fromByteCount: Int64(artifact.byteCount), countStyle: .file))
                            .font(KataruTypography.monoMetric(size: 11))
                            .foregroundStyle(palette.inkTertiary)
                    }
                } else if let concept {
                    Text(concept.title)
                        .font(.system(size: 12))
                        .foregroundStyle(palette.inkSecondary)
                }
            }

            Spacer()

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(palette.inkTertiary)
            }
            .buttonStyle(.plain)
        }
    }

    private var formatSelectorRibbon: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(DocumentExportFormat.allCases) { format in
                    let isSelected = (controller.selectedExportFormat == format)
                    Button {
                        withAnimation(KataruMotion.snappySpring) {
                            controller.selectedExportFormat = format
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: iconForFormat(format))
                                .font(.system(size: 11, weight: .semibold))
                            Text(format.japaneseTitle)
                                .font(.system(size: 11.5, weight: isSelected ? .bold : .medium))
                        }
                        .foregroundStyle(isSelected ? palette.onAccentInk : palette.inkSecondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6.5)
                        .background(
                            Capsule(style: .continuous)
                                .fill(isSelected ? palette.vermilion : palette.sunken)
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(isSelected ? palette.vermilion : palette.hairline, lineWidth: 0.9)
                                )
                        )
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }
            }
            .padding(.vertical, 2)
        }
    }

    @ViewBuilder
    private var previewContentArea: some View {
        switch controller.selectedExportFormat {
        case .pdfStudySheet:
            if let data = controller.exportArtifact?.data, !data.isEmpty {
                PDFKitPreviewRepresentable(pdfData: data)
                    .clipShape(RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                            .strokeBorder(palette.hairline, lineWidth: 1)
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                emptyPreviewCard("PDF データを生成しています…")
            }

        case .htmlLight, .htmlDark:
            VStack(spacing: KataruSpacing.xs) {
                HStack {
                    Text(showRawHTMLSource ? "HTML5 ソースコード" : "レンダリングプレビュー（<ruby>振り仮名対応）")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.inkSecondary)
                    Spacer()
                    Button {
                        showRawHTMLSource.toggle()
                    } label: {
                        Text(showRawHTMLSource ? "デザイン表示へ" : "ソース表示へ")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(palette.indigo)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(palette.indigoSoft))
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }

                if showRawHTMLSource {
                    sourceTextPreview(controller.exportPreviewString)
                } else {
                    HTMLWebViewPreviewRepresentable(htmlContent: controller.exportPreviewString)
                        .clipShape(RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                                .strokeBorder(palette.hairline, lineWidth: 1)
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }

        case .ankiTSV:
            ankiTSVPreview(controller.exportPreviewString)

        case .markdown, .jsonArchive:
            sourceTextPreview(controller.exportPreviewString)
        }
    }

    private func sourceTextPreview(_ content: String) -> some View {
        ScrollView {
            Text(content)
                .font(.system(size: 12.5, weight: .regular, design: .monospaced))
                .foregroundStyle(palette.inkPrimary)
                .textSelection(.enabled)
                .lineSpacing(4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(KataruSpacing.md)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                .fill(palette.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 1)
                )
        )
    }

    private func ankiTSVPreview(_ tsv: String) -> some View {
        let rows = tsv.components(separatedBy: "\n").filter {
            let t = $0.trimmingCharacters(in: .whitespacesAndNewlines)
            return !t.isEmpty && !t.hasPrefix("#")
        }

        return ScrollView {
            VStack(alignment: .leading, spacing: KataruSpacing.sm) {
                HStack {
                    Label("Anki インポート対応カード（\(rows.count)枚）", systemImage: "rectangle.stack.fill")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.indigo)
                    Spacer()
                }

                ForEach(Array(rows.enumerated()), id: \.offset) { idx, row in
                    let columns = row.components(separatedBy: "\t")
                    VStack(alignment: .leading, spacing: 6) {
                        Text("カード #\(idx + 1)")
                            .font(KataruTypography.monoMetric(size: 10.5))
                            .foregroundStyle(palette.vermilion)
                        Text("表（問い）：\(stripHTMLTags(columns.first ?? ""))")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(palette.inkPrimary)
                        if columns.count > 1 {
                            Text("裏（解説）：\(stripHTMLTags(columns[1]))")
                                .font(.system(size: 12.5))
                                .foregroundStyle(palette.inkSecondary)
                                .lineLimit(5)
                        }
                    }
                    .sumiCard(elevation: .standard, cornerRadius: KataruRadius.well, padding: KataruSpacing.sm)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("生 TSV データ")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(palette.inkTertiary)
                    Text(tsv)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(palette.inkSecondary)
                        .textSelection(.enabled)
                }
                .padding(KataruSpacing.sm)
                .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.xs)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func footerActionsBar(concept: ConceptUnit?) -> some View {
        VStack(spacing: KataruSpacing.xs) {
            if let deck = workspace.activeDeck {
                Button {
                    controller.generateDeckBookExport(workspace: workspace)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "books.vertical.fill")
                            .font(.system(size: 12))
                        Text("「\(deck.title)」の全概念を1冊のMarkdown講義録にまとめる")
                            .font(.system(size: 11.5, weight: .semibold))
                            .lineLimit(1)
                        Spacer()
                        Image(systemName: "arrow.right")
                            .font(.system(size: 11))
                    }
                    .foregroundStyle(palette.indigo)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: KataruRadius.well).fill(palette.indigoSoft))
                }
                .buttonStyle(TactilePressButtonStyle())
            }

            HStack(spacing: KataruSpacing.sm) {
                if !controller.exportPreviewString.isEmpty {
                    Button {
                        UIPasteboard.general.string = controller.exportPreviewString
                        workspace.container.haptics.triggerNodeSnap()
                        workspace.showToast("\(controller.selectedExportFormat.japaneseTitle)をコピーしました")
                    } label: {
                        Label("テキストをコピー", systemImage: "doc.on.doc")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(palette.inkPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(
                                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                    .fill(palette.sunken)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                            .strokeBorder(palette.hairline, lineWidth: 1)
                                    )
                            )
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }

                if let fileURL = controller.exportTemporaryFileURL {
                    ShareLink(
                        item: fileURL,
                        subject: Text(concept?.title ?? "語るノート資料"),
                        message: Text("KataruNote で作成したファインマン学習アーカイブです。")
                    ) {
                        Label("ファイルとして共有", systemImage: "square.and.arrow.up")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(palette.onAccentInk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(
                                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                    .fill(palette.vermilion)
                            )
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }
            }
        }
    }

    private func errorBanner(_ message: String) -> some View {
        VStack(spacing: KataruSpacing.sm) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 28))
                .foregroundStyle(palette.crimson)
            Text(message)
                .font(.system(size: 13.5))
                .foregroundStyle(palette.inkPrimary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.lg)
    }

    private func emptyPreviewCard(_ text: String) -> some View {
        VStack {
            Text(text)
                .font(.system(size: 13))
                .foregroundStyle(palette.inkSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.lg)
    }

    private func iconForFormat(_ format: DocumentExportFormat) -> String {
        switch format {
        case .markdown: return "doc.plaintext"
        case .htmlLight: return "sun.max"
        case .htmlDark: return "moon.stars"
        case .pdfStudySheet: return "doc.richtext"
        case .ankiTSV: return "rectangle.on.rectangle"
        case .jsonArchive: return "curlybraces"
        }
    }

    private func stripHTMLTags(_ raw: String) -> String {
        raw.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&amp;", with: "&")
    }
}

/// 【职责说明】：使用系统 `PDFKit` `PDFView` 实时渲染生成的 A4 多页三眼诊断 PDF 学习单。
/// 【设计模式】：视图适配器 (`UIViewRepresentable`)。
/// 【设计原则】：遵循单一职责原则(SRP)。
private struct PDFKitPreviewRepresentable: UIViewRepresentable {
    let pdfData: Data

    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displayDirection = .vertical
        pdfView.backgroundColor = .clear
        pdfView.document = PDFDocument(data: pdfData)
        return pdfView
    }

    func updateUIView(_ uiView: PDFView, context: Context) {
        uiView.document = PDFDocument(data: pdfData)
    }
}

/// 【职责说明】：使用 `WebKit` `WKWebView` 实时预览支持 `<ruby>` 与双模式配色的独立 HTML5 导出文件。
/// 【设计模式】：视图适配器 (`UIViewRepresentable`)。
/// 【设计原则】：遵循单一职责原则(SRP)与静态沙盒 HTML 加载安全。
private struct HTMLWebViewPreviewRepresentable: UIViewRepresentable {
    let htmlContent: String

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.loadHTMLString(htmlContent, baseURL: nil)
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        uiView.loadHTMLString(htmlContent, baseURL: nil)
    }
}
