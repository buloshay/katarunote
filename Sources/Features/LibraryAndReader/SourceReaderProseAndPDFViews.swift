import PDFKit
import SwiftUI
import UIKit

/// 【职责说明】：「本文抜粋ビュー」结构化日语原典阅读画布（渲染内置 6 大学科原典教材与外部导入 PDF 分页正文，支持检索高亮与单句一键抜粋）。
/// 【设计模式】：复合排版阅读画布 (Structured Prose Reader View)。
/// 【设计原则】：遵循单一职责原则(SRP)、Bear 克制排版美学及全语义明暗双模式适配。
public struct TextbookProseReaderPane: View {
    @Environment(\.kataruPalette) private var palette
    private let blueprint: JapaneseTextbookBlueprint?
    private let indexedDocument: PDFIndexedDocument?
    private let chapterFilter: String?
    private let searchQuery: String
    private let fontSize: Double
    private let lineSpacingMultiplier: Double
    private let onTapExtractSentence: (String, String, EdgeRelationType) -> Void

    /// 初始化结构化本文阅读视图。
    ///
    /// 【业务意图】：将教材章节、条文引文、段落与边界提示框排版为易读和纸书籍，并令每一句都可轻点抜粋。
    /// 【边界条件】：优先呈现内置学科蓝图；外部导入 PDF 自动降级为分页归一化正文列表。
    /// 【副作用说明】：纯视图渲染，点选句子通过回调通知外层协调器打开抜粋编排栏。
    public init(
        blueprint: JapaneseTextbookBlueprint?,
        indexedDocument: PDFIndexedDocument?,
        chapterFilter: String?,
        searchQuery: String,
        fontSize: Double,
        lineSpacingMultiplier: Double,
        onTapExtractSentence: @escaping (String, String, EdgeRelationType) -> Void
    ) {
        self.blueprint = blueprint
        self.indexedDocument = indexedDocument
        self.chapterFilter = chapterFilter
        self.searchQuery = searchQuery
        self.fontSize = min(22, max(13, fontSize))
        self.lineSpacingMultiplier = min(1.9, max(1.3, lineSpacingMultiplier))
        self.onTapExtractSentence = onTapExtractSentence
    }

    private var effectiveLineSpacing: CGFloat {
        CGFloat(fontSize * max(0.25, lineSpacingMultiplier - 1.0))
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KataruSpacing.md) {
                if let blueprint {
                    textbookCoverHeader(blueprint: blueprint)

                    let visibleChapters = blueprint.chapters.filter { chapter in
                        guard let chapterFilter, !chapterFilter.isEmpty else { return true }
                        return chapterFilter.contains(chapter.chapterLabel) || chapter.chapterLabel == chapterFilter
                    }

                    ForEach(visibleChapters, id: \.chapterLabel) { chapter in
                        chapterCard(chapter: chapter, discipline: blueprint.discipline)
                    }
                } else if let indexedDocument {
                    importedPDFCoverHeader(indexed: indexedDocument)

                    let visiblePages = indexedDocument.pages.filter { page in
                        guard let chapterFilter, !chapterFilter.isEmpty else { return true }
                        return page.chapterLabel == chapterFilter || page.chapterLabel.contains(chapterFilter)
                    }

                    ForEach(visiblePages) { page in
                        importedPageProseCard(page: page)
                    }
                } else {
                    SumiEmptyStateIllustration(
                        kind: .emptyLibrary,
                        title: "原典テキストを読み込み中です",
                        subtitle: "左上の分野切替またはPDF取り込みから教材を選択してください。"
                    )
                    .frame(maxWidth: .infinity)
                    .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
                }
            }
            .padding(KataruSpacing.md)
            .padding(.bottom, 120)
        }
    }

    private func textbookCoverHeader(blueprint: JapaneseTextbookBlueprint) -> some View {
        let accent = palette.color(for: blueprint.discipline)

        return ZStack(alignment: .bottomLeading) {
            DisciplineGeometricCoverView(discipline: blueprint.discipline, coverSeed: 303)
                .frame(height: 132)
                .clipped()

            LinearGradient(
                colors: [
                    palette.surface.opacity(0.08),
                    palette.surface.opacity(0.88),
                    palette.surface
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Label(blueprint.discipline.japaneseTitle, systemImage: blueprint.discipline.symbolName)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(
                            Capsule(style: .continuous)
                                .fill(accent.opacity(palette.isDark ? 0.22 : 0.12))
                        )

                    Text(blueprint.editionLabel)
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(palette.inkTertiary)

                    Spacer()

                    if let indexed = indexedDocument {
                        Text("全\(indexed.pageCount)頁")
                            .font(KataruTypography.monoMetric(size: 11))
                            .foregroundStyle(palette.inkSecondary)
                    }
                }

                Text(blueprint.documentTitle)
                    .font(KataruTypography.editorialTitle(scale: 0.94))
                    .foregroundStyle(palette.inkPrimary)

                Text(blueprint.subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(2)

                Text("各文をタップするとワンタップで概念カードへ「原典抜粋」として保存できます。")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(palette.vermilion)
                    .padding(.top, 2)
            }
            .padding(KataruSpacing.md)
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: nil)
    }

    private func chapterCard(chapter: JapaneseTextbookChapter, discipline: StudyDiscipline) -> some View {
        let accent = palette.color(for: discipline)

        return VStack(alignment: .leading, spacing: KataruSpacing.md) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text(chapter.chapterLabel)
                        .font(KataruTypography.monoMetric(size: 12))
                        .foregroundStyle(palette.onAccentInk)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule(style: .continuous).fill(accent))

                    Text(chapter.title)
                        .font(KataruTypography.editorialTitle(scale: 0.88))
                        .foregroundStyle(palette.inkPrimary)
                }

                Text("到達目標：\(chapter.learningObjective)")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(palette.inkSecondary)
                    .lineSpacing(3.5)
            }

            WashiKeisenDivider(accentDot: true)

            ForEach(chapter.sections, id: \.sectionNumber) { section in
                sectionBlock(section: section, chapterLabel: "\(chapter.chapterLabel) \(chapter.title)", accent: accent)
            }
        }
        .wahonBindingSpine(accentColor: accent)
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func sectionBlock(
        section: JapaneseTextbookSection,
        chapterLabel: String,
        accent: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(section.sectionNumber)
                    .font(KataruTypography.monoMetric(size: 13))
                    .foregroundStyle(accent)

                Text(highlightedText(section.heading, baseColor: palette.inkPrimary))
                    .font(KataruTypography.cardHeadline(scale: 1.0))
            }

            // 一次条文・原典定義引用枠
            if let quote = section.primarySourceQuote, !quote.isEmpty {
                Button {
                    onTapExtractSentence(quote, chapterLabel, .prerequisite)
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Label("一次条文・原典定義（タップで抜粋）", systemImage: "bookmark.fill")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(palette.indigo)
                            Spacer()
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 13))
                                .foregroundStyle(palette.indigo)
                        }

                        Text(highlightedText(quote, baseColor: palette.inkPrimary))
                            .font(.system(size: fontSize * 0.94, weight: .medium, design: .serif))
                            .lineSpacing(effectiveLineSpacing)
                            .multilineTextAlignment(.leading)
                    }
                    .editorialCallout(accentColor: palette.indigo)
                }
                .buttonStyle(TactilePressButtonStyle())
            }

            // 本文段落：クリック可能な文単位で和紙インタラクションを提供
            ForEach(Array(section.paragraphs.enumerated()), id: \.offset) { _, paragraph in
                let sentences = JapaneseProseHighlightSupport.splitClickableSentences(in: paragraph)
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(sentences.enumerated()), id: \.offset) { _, sentence in
                        Button {
                            onTapExtractSentence(sentence, chapterLabel, .causal)
                        } label: {
                            HStack(alignment: .top, spacing: 8) {
                                Text(highlightedText(sentence, baseColor: palette.inkPrimary))
                                    .font(.system(size: fontSize, weight: .regular))
                                    .lineSpacing(effectiveLineSpacing)
                                    .multilineTextAlignment(.leading)
                                    .frame(maxWidth: .infinity, alignment: .leading)

                                Image(systemName: "quote.badge.plus")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(palette.inkTertiary)
                                    .padding(.top, 4)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                                    .fill(isSentenceMatchedBySearch(sentence) ? palette.vermilionSoft : palette.surfaceElevated.opacity(0.65))
                            )
                        }
                        .buttonStyle(TactilePressButtonStyle(pressedScale: 0.985))
                    }
                }
            }

            // 重点・境界条件・ファインマン確認の問いボックス
            ForEach(Array(section.callouts.enumerated()), id: \.offset) { _, callout in
                let calloutTone: Color = switch callout.style {
                case .keyPoint: palette.evergreen
                case .boundaryRule: palette.vermilion
                case .inquiryQuestion: palette.ochre
                }
                let mappedRelation: EdgeRelationType = switch callout.style {
                case .keyPoint: .causal
                case .boundaryRule: .counterexample
                case .inquiryQuestion: .contrast
                }

                Button {
                    onTapExtractSentence("\(callout.title)：\(callout.body)", chapterLabel, mappedRelation)
                } label: {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(callout.style.japaneseHeader)
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(calloutTone)
                            Spacer()
                            Label("抜粋へ", systemImage: "plus.circle")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(calloutTone)
                        }

                        Text(highlightedText(callout.title, baseColor: palette.inkPrimary))
                            .font(.system(size: 13.5, weight: .bold))
                            .multilineTextAlignment(.leading)

                        Text(highlightedText(callout.body, baseColor: palette.inkSecondary))
                            .font(.system(size: fontSize * 0.90))
                            .lineSpacing(effectiveLineSpacing * 0.85)
                            .multilineTextAlignment(.leading)
                    }
                    .editorialCallout(accentColor: calloutTone)
                }
                .buttonStyle(TactilePressButtonStyle())
            }

            if !section.keywords.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(section.keywords, id: \.self) { kw in
                            Text(kw)
                                .font(KataruTypography.tagBadge())
                                .foregroundStyle(palette.inkSecondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3.5)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(palette.sunken)
                                )
                        }
                    }
                }
            }
        }
        .padding(.vertical, KataruSpacing.xs)
    }

    private func importedPDFCoverHeader(indexed: PDFIndexedDocument) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("取り込み済みPDF原典", systemImage: "doc.fill")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.indigo)
                Spacer()
                Text("全\(indexed.pageCount)頁・\(indexed.totalCharacters)字")
                    .font(KataruTypography.monoMetric(size: 11.5))
                    .foregroundStyle(palette.inkSecondary)
            }

            Text(indexed.documentTitle)
                .font(KataruTypography.editorialTitle(scale: 0.92))
                .foregroundStyle(palette.inkPrimary)

            Text("抽出された各文をタップするとページ番号付きで「原典抜粋」カード化できます。")
                .font(.system(size: 12))
                .foregroundStyle(palette.inkSecondary)
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func importedPageProseCard(page: PDFPageSnapshot) -> some View {
        let sentences = JapaneseProseHighlightSupport.splitClickableSentences(in: page.normalizedText)

        return VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack {
                Text(page.chapterLabel)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(palette.indigo)
                Spacer()
                Text("P.\(page.pageNumber)")
                    .font(KataruTypography.monoMetric(size: 11.5))
                    .foregroundStyle(palette.inkTertiary)
            }

            WashiKeisenDivider(accentDot: false)

            ForEach(Array(sentences.enumerated()), id: \.offset) { _, sentence in
                Button {
                    onTapExtractSentence(sentence, page.chapterLabel, .causal)
                } label: {
                    Text(highlightedText(sentence, baseColor: palette.inkPrimary))
                        .font(.system(size: fontSize))
                        .lineSpacing(effectiveLineSpacing)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .multilineTextAlignment(.leading)
                        .padding(8)
                        .background(
                            RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                                .fill(isSentenceMatchedBySearch(sentence) ? palette.vermilionSoft : palette.sunken.opacity(0.65))
                        )
                }
                .buttonStyle(TactilePressButtonStyle(pressedScale: 0.985))
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func highlightedText(_ source: String, baseColor: Color) -> AttributedString {
        JapaneseProseHighlightSupport.highlightedAttributedText(
            source,
            query: searchQuery,
            baseColor: baseColor,
            highlightInk: palette.vermilion,
            highlightFill: palette.vermilionSoft
        )
    }

    private func isSentenceMatchedBySearch(_ sentence: String) -> Bool {
        let trimmed = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        return sentence.localizedCaseInsensitiveContains(trimmed)
    }
}

/// 【职责说明】：基于 `PDFKit.PDFView` 封装的原生日语 PDF 原典渲染与划词选区桥接组件。
/// 【设计模式】：适配器模式 (`UIViewRepresentable` Adapter)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `@MainActor` 并发安全规范。
public struct PDFKitDocumentCanvasRepresentable: UIViewRepresentable {
    @Environment(\.kataruPalette) private var palette
    private let pdfDocument: PDFDocument?
    private let highlightedSelections: [PDFSelection]
    private let scrollTriggerPage: Int?
    private let scrollTriggerToken: Int
    private let zoomActionDelta: Int
    private let zoomActionToken: Int
    private let onPageChanged: @MainActor (Int) -> Void
    private let onSelectionChanged: @MainActor (PDFSelection?) -> Void

    /// 初始化 `PDFKit` 原生页面阅读画布。
    ///
    /// 【业务意图】：提供真实连续翻页、双指缩放、检索高亮矩形与划词复制选择能力。
    /// 【边界条件】：`pdfDocument == nil` 时安全显示空白纸面；页码跳转与缩放均通过增量令牌防重复触发。
    /// 【副作用说明】：在底层 `PDFView` 注册通知监听并在 `dismantleUIView` 时安全注销。
    public init(
        pdfDocument: PDFDocument?,
        highlightedSelections: [PDFSelection],
        scrollTriggerPage: Int?,
        scrollTriggerToken: Int,
        zoomActionDelta: Int,
        zoomActionToken: Int,
        onPageChanged: @escaping @MainActor (Int) -> Void,
        onSelectionChanged: @escaping @MainActor (PDFSelection?) -> Void
    ) {
        self.pdfDocument = pdfDocument
        self.highlightedSelections = highlightedSelections
        self.scrollTriggerPage = scrollTriggerPage
        self.scrollTriggerToken = scrollTriggerToken
        self.zoomActionDelta = zoomActionDelta
        self.zoomActionToken = zoomActionToken
        self.onPageChanged = onPageChanged
        self.onSelectionChanged = onSelectionChanged
    }

    /// 【业务意图】：构建协调器持有增量令牌对比与 NotificationCenter 监听句柄。
    /// 【边界条件】：无外部状态副作用。
    /// 【副作用说明】：创建 `@MainActor` 协调器对象。
    public func makeCoordinator() -> Coordinator {
        Coordinator(onPageChanged: onPageChanged, onSelectionChanged: onSelectionChanged)
    }

    /// 【业务意图】：初始化并配置原生 `PDFView` 外观、连续滚动模式与通知监听。
    /// 【边界条件】：禁用默认生硬阴影并同步 `palette.sunken` 纸槽底色。
    /// 【副作用说明】：挂载通知中心观察者。
    public func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displayDirection = .vertical
        pdfView.displaysPageBreaks = true
        pdfView.pageBreakMargins = UIEdgeInsets(top: 12, left: 10, bottom: 14, right: 10)
        pdfView.backgroundColor = UIColor(palette.sunken)
        pdfView.document = pdfDocument
        pdfView.highlightedSelections = highlightedSelections

        context.coordinator.attachObservers(to: pdfView)
        return pdfView
    }

    /// 【业务意图】：增量同步文档切换、搜索高亮、外部跳页请求、缩放调节及昼夜背景色。
    /// 【边界条件】：仅在 `document` 或令牌变化时执行操作，防止频繁重新排版干扰用户划词。
    /// 【副作用说明】：可能改变 `PDFView` 的当前页或缩放比。
    public func updateUIView(_ uiView: PDFView, context: Context) {
        uiView.backgroundColor = UIColor(palette.sunken)

        if uiView.document !== pdfDocument {
            uiView.document = pdfDocument
            uiView.autoScales = true
        }

        uiView.highlightedSelections = highlightedSelections

        if context.coordinator.lastHandledScrollToken != scrollTriggerToken {
            context.coordinator.lastHandledScrollToken = scrollTriggerToken
            if let targetPageNumber = scrollTriggerPage,
               let doc = uiView.document,
               targetPageNumber >= 1,
               targetPageNumber <= doc.pageCount,
               let targetPage = doc.page(at: targetPageNumber - 1) {
                uiView.go(to: targetPage)
            }
        }

        if context.coordinator.lastHandledZoomToken != zoomActionToken {
            context.coordinator.lastHandledZoomToken = zoomActionToken
            let factor: CGFloat = zoomActionDelta >= 0 ? 1.16 : 0.86
            let current = uiView.scaleFactor
            let minScale = max(0.35, uiView.minScaleFactor)
            let maxScale = min(4.0, max(1.5, uiView.maxScaleFactor))
            uiView.scaleFactor = min(maxScale, max(minScale, current * factor))
        }
    }

    /// 【业务意图】：视图销毁时清理 NotificationCenter 观察者防止悬空回调。
    /// 【边界条件】：可安全多次调用。
    /// 【副作用说明】：解除通知绑定。
    public static func dismantleUIView(_ uiView: PDFView, coordinator: Coordinator) {
        coordinator.detachObservers()
    }

    /// 【职责说明】：`PDFKitDocumentCanvasRepresentable` 内部通知桥接协调器，负责将 `PDFView` 翻页与划词事件转发至 SwiftUI 状态。
    /// 【设计模式】：事件桥接协调器 (Observer Coordinator)。
    /// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 主线程隔离契约。
    @MainActor
    public final class Coordinator {
        var lastHandledScrollToken: Int = 0
        var lastHandledZoomToken: Int = 0

        private let onPageChanged: @MainActor (Int) -> Void
        private let onSelectionChanged: @MainActor (PDFSelection?) -> Void
        private var observerTokens: [NSObjectProtocol] = []

        init(
            onPageChanged: @escaping @MainActor (Int) -> Void,
            onSelectionChanged: @escaping @MainActor (PDFSelection?) -> Void
        ) {
            self.onPageChanged = onPageChanged
            self.onSelectionChanged = onSelectionChanged
        }

        func attachObservers(to pdfView: PDFView) {
            detachObservers()

            let pageToken = NotificationCenter.default.addObserver(
                forName: .PDFViewPageChanged,
                object: pdfView,
                queue: .main
            ) { [weak self, weak pdfView] _ in
                Task { @MainActor in
                    guard let self, let pdfView, let doc = pdfView.document, let current = pdfView.currentPage else { return }
                    let idx = doc.index(for: current)
                    if idx != NSNotFound {
                        self.onPageChanged(idx + 1)
                    }
                }
            }

            let selToken = NotificationCenter.default.addObserver(
                forName: .PDFViewSelectionChanged,
                object: pdfView,
                queue: .main
            ) { [weak self, weak pdfView] _ in
                Task { @MainActor in
                    guard let self, let pdfView else { return }
                    self.onSelectionChanged(pdfView.currentSelection)
                }
            }

            observerTokens = [pageToken, selToken]
        }

        func detachObservers() {
            for token in observerTokens {
                NotificationCenter.default.removeObserver(token)
            }
            observerTokens.removeAll()
        }
    }
}
