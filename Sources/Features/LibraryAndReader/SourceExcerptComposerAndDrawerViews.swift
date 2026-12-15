import SwiftUI

/// 【职责说明】：原典摘录编辑与语义归类弹窗视图（选择关系类型、补充页边批注并一键保存为当前概念的 `SourceExcerpt`）。
/// 【设计模式】：卡片编排器弹窗 (Composer Modal)。
/// 【设计原则】：遵循单一职责原则(SRP)与 100% 日语文案规范。
public struct SourceExcerptComposerSheet: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    @Bindable private var coordinator: SourceReaderCoordinator
    private let workspace: KataruWorkspaceViewModel

    /// 初始化原典摘录编辑保存弹窗。
    ///
    /// 【业务意图】：在用户于教材正文或 PDF 划词后，完成语义分类、批注补充并落库至当前概念。
    /// 【边界条件】：摘录正文为空时禁用提交按钮；保存成功后自动关闭弹窗。
    /// 【副作用说明】：提交时调用 `workspace.appendSourceExcerpt(...)` 写库并触发触觉。
    public init(coordinator: SourceReaderCoordinator, workspace: KataruWorkspaceViewModel) {
        self.coordinator = coordinator
        self.workspace = workspace
    }

    private var canCommit: Bool {
        !coordinator.draftExcerptText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && workspace.activeConcept != nil
    }

    public var body: some View {
        ZStack {
            Color.clear
                .washiCanvasBackground(showPaperGrain: true, grainSeed: 404, grainIntensity: 0.78)

            VStack(spacing: 0) {
                headerBar

                ScrollView {
                    VStack(alignment: .leading, spacing: KataruSpacing.md) {
                        targetConceptBanner
                        sourceOriginStrip
                        excerptTextEditorSection
                        relationCategoryPicker
                        marginNoteSection
                    }
                    .padding(KataruSpacing.md)
                    .padding(.bottom, KataruSpacing.xl)
                }
            }
        }
    }

    private var headerBar: some View {
        HStack {
            Button("キャンセル") {
                workspace.container.haptics.triggerSoftSelection()
                coordinator.isComposerExpanded = false
                dismiss()
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(palette.inkSecondary)

            Spacer()

            HStack(spacing: 6) {
                HankoSealCanvasView(character: "抜", tintColor: palette.evergreen, seed: 64, isFilledSeal: true, size: 22)
                Text("原典ハイライトを保存")
                    .font(KataruTypography.cardHeadline(scale: 0.95))
                    .foregroundStyle(palette.inkPrimary)
            }

            Spacer()

            Button {
                coordinator.commitDraftExcerpt(to: workspace)
                dismiss()
            } label: {
                Text("概念へ保存")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(canCommit ? palette.onAccentInk : palette.inkTertiary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(
                        Capsule(style: .continuous)
                            .fill(canCommit ? palette.evergreen : palette.sunken)
                    )
            }
            .buttonStyle(TactilePressButtonStyle())
            .disabled(!canCommit)
        }
        .padding(.horizontal, KataruSpacing.md)
        .padding(.vertical, KataruSpacing.sm)
        .background(
            palette.surfaceElevated
                .overlay(alignment: .bottom) {
                    Rectangle().fill(palette.hairline).frame(height: 0.9)
                }
        )
    }

    private var targetConceptBanner: some View {
        HStack(spacing: KataruSpacing.sm) {
            Image(systemName: "link.badge.plus")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(palette.indigo)

            VStack(alignment: .leading, spacing: 2) {
                Text("保存先の概念カード")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(palette.inkTertiary)
                Text(workspace.activeConcept?.title ?? "概念が選択されていません")
                    .font(.system(size: 14.5, weight: .bold))
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(1)
            }

            Spacer()

            if let mastery = workspace.activeConcept?.masteryLevel {
                MasteryStampView(mastery: mastery, style: .compactPill)
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
    }

    private var sourceOriginStrip: some View {
        HStack(spacing: KataruSpacing.xs) {
            Image(systemName: "book.closed.fill")
                .font(.system(size: 12))
                .foregroundStyle(palette.vermilion)

            Text(coordinator.activeDocumentTitle)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)

            if !coordinator.draftChapterLabel.isEmpty {
                Text("・ \(coordinator.draftChapterLabel)")
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)
            }

            Spacer()

            Text("P.\(coordinator.draftPageNumber)")
                .font(KataruTypography.monoMetric(size: 12))
                .foregroundStyle(palette.vermilion)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule(style: .continuous).fill(palette.vermilionSoft))
        }
        .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.sm)
    }

    private var excerptTextEditorSection: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack {
                Text("抜粋する原典テキスト")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                Text("\(coordinator.draftExcerptText.count)文字")
                    .font(KataruTypography.monoMetric(size: 11))
                    .foregroundStyle(palette.inkTertiary)
            }

            TextEditor(text: $coordinator.draftExcerptText)
                .font(.system(size: 15, weight: .regular, design: .serif))
                .foregroundStyle(palette.inkPrimary)
                .scrollContentBackground(.hidden)
                .frame(minHeight: 112)
                .padding(8)
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .fill(palette.sunken)
                        .overlay(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .strokeBorder(palette.hairline, lineWidth: 1)
                        )
                )
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private var relationCategoryPicker: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            Text("ハイライトの役割ラベル")
                .font(KataruTypography.sectionLabel())
                .foregroundStyle(palette.inkSecondary)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: KataruSpacing.xs),
                    GridItem(.flexible(), spacing: KataruSpacing.xs),
                    GridItem(.flexible(), spacing: KataruSpacing.xs)
                ],
                spacing: KataruSpacing.xs
            ) {
                ForEach(EdgeRelationType.allCases) { relation in
                    let isSelected = (coordinator.draftAccentCategory == relation)
                    let tone = palette.color(for: relation)
                    Button {
                        withAnimation(KataruMotion.snappySpring) {
                            coordinator.draftAccentCategory = relation
                        }
                        workspace.container.haptics.triggerSoftSelection()
                    } label: {
                        Text(relation.japaneseLabel)
                            .font(.system(size: 11.5, weight: isSelected ? .bold : .medium))
                            .foregroundStyle(isSelected ? palette.onAccentInk : tone)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                    .fill(isSelected ? tone : tone.opacity(palette.isDark ? 0.16 : 0.09))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                            .strokeBorder(tone.opacity(0.35), lineWidth: 0.9)
                                    )
                            )
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private var marginNoteSection: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            Text("余白メモ・自分の言葉での要点（任意）")
                .font(KataruTypography.sectionLabel())
                .foregroundStyle(palette.inkSecondary)

            TextField(
                "",
                text: $coordinator.draftMarginNote,
                prompt: Text("例：なぜこの前提が欠けると結論が覆るのかを言語化する").foregroundStyle(palette.inkTertiary)
            )
            .font(.system(size: 14))
            .foregroundStyle(palette.inkPrimary)
            .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.sm)
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }
}

/// 【职责说明】：原典关键词检索命中列表卡片区，支持点击跳转页面与一键保存为 `SourceExcerpt`。
/// 【设计模式】：检索命中面板组件 (Search Hits Panel)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SourceReaderSearchHitsPanel: View {
    @Environment(\.kataruPalette) private var palette
    private let query: String
    private let hits: [PDFSearchHit]
    private let onJumpToHit: (PDFSearchHit) -> Void
    private let onQuickSaveHit: (PDFSearchHit) -> Void

    /// 初始化教材关键词检索结果列表面板。
    ///
    /// 【业务意图】：展示原典文档中的匹配句上下文、页码、章节以及一键入库操作。
    /// 【边界条件】：搜索命中为空时显示柔和日语引导。
    /// 【副作用说明】：纯视图渲染，按钮触发外层跳页或保存。
    public init(
        query: String,
        hits: [PDFSearchHit],
        onJumpToHit: @escaping (PDFSearchHit) -> Void,
        onQuickSaveHit: @escaping (PDFSearchHit) -> Void
    ) {
        self.query = query
        self.hits = hits
        self.onJumpToHit = onJumpToHit
        self.onQuickSaveHit = onQuickSaveHit
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack {
                Label("原典内検索ヒット", systemImage: "magnifyingglass.circle.fill")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.vermilion)
                Spacer()
                Text("\(hits.count)件")
                    .font(KataruTypography.monoMetric(size: 11.5))
                    .foregroundStyle(hits.isEmpty ? palette.crimson : palette.evergreen)
            }

            if hits.isEmpty {
                Text("「\(query)」に一致する文が原典内に見つかりませんでした。章フィルタを解除するか別の表記をお試しください。")
                    .font(.system(size: 12.5))
                    .foregroundStyle(palette.inkTertiary)
                    .padding(KataruSpacing.sm)
                    .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.xs)
            } else {
                ForEach(hits) { hit in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(hit.chapterLabel)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(palette.indigo)
                                .lineLimit(1)
                            Spacer()
                            Text("P.\(hit.pageNumber)")
                                .font(KataruTypography.monoMetric(size: 11))
                                .foregroundStyle(palette.vermilion)
                        }

                        Text(
                            JapaneseProseHighlightSupport.highlightedAttributedText(
                                hit.matchedSnippet,
                                query: query,
                                baseColor: palette.inkPrimary,
                                highlightInk: palette.vermilion,
                                highlightFill: palette.vermilionSoft
                            )
                        )
                        .font(.system(size: 13))
                        .lineSpacing(4)
                        .frame(maxWidth: .infinity, alignment: .leading)

                        HStack(spacing: KataruSpacing.xs) {
                            Button {
                                onJumpToHit(hit)
                            } label: {
                                Label("P.\(hit.pageNumber) へ移動", systemImage: "arrow.turn.down.right")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(palette.indigo)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(palette.indigoSoft))
                            }
                            .buttonStyle(TactilePressButtonStyle())

                            Spacer()

                            Button {
                                onQuickSaveHit(hit)
                            } label: {
                                Label("この文を抜粋保存", systemImage: "bookmark.fill")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(palette.onAccentInk)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(palette.vermilion))
                            }
                            .buttonStyle(TactilePressButtonStyle())
                        }
                    }
                    .sumiCard(elevation: .standard, cornerRadius: KataruRadius.well, padding: KataruSpacing.sm)
                }
            }
        }
    }
}

/// 【职责说明】：展示当前概念已积累的所有原典抜粋卡片叠层（MarginNote 风格和本装帧引文栈）。
/// 【设计模式】：卡片集合展示组件 (Excerpt Stack View)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ConceptSavedExcerptsTrayView: View {
    @Environment(\.kataruPalette) private var palette
    private let concept: ConceptUnit?
    private let showRuby: Bool
    private let onJumpToExcerptPage: (SourceExcerpt) -> Void

    /// 初始化当前概念的原典抜粋卡叠层。
    ///
    /// 【业务意图】：让学习者在阅读原典或 PDF 时实时查看已摘录保存至当前概念的卡片记录，点击可直接定位回原页。
    /// 【边界条件】：概念为空或摘录为空时展示引导说明，不出现空白死区。
    /// 【副作用说明】：纯视图渲染。
    public init(
        concept: ConceptUnit?,
        showRuby: Bool,
        onJumpToExcerptPage: @escaping (SourceExcerpt) -> Void
    ) {
        self.concept = concept
        self.showRuby = showRuby
        self.onJumpToExcerptPage = onJumpToExcerptPage
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Label("保存済みの原典抜粋", systemImage: "books.vertical.fill")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.evergreen)

                Spacer()

                Text("\(concept?.excerpts.count ?? 0)件")
                    .font(KataruTypography.monoMetric(size: 12))
                    .foregroundStyle(palette.inkSecondary)
            }

            if let concept {
                Text("対象概念：\(concept.title)")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.inkSecondary)

                if concept.excerpts.isEmpty {
                    Text("まだ原典抜粋がありません。本文の気になる一文をタップするか、PDF上でテキストを選択して追加してください。")
                        .font(.system(size: 12.5))
                        .foregroundStyle(palette.inkTertiary)
                        .lineSpacing(4)
                        .padding(KataruSpacing.sm)
                        .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.xs)
                } else {
                    VStack(spacing: KataruSpacing.xs) {
                        ForEach(concept.excerpts) { excerpt in
                            RubyExcerptQuoteCard(excerpt: excerpt, showRuby: showRuby) {
                                onJumpToExcerptPage(excerpt)
                            }
                            .wahonBindingSpine(accentColor: palette.color(for: excerpt.accentCategory))
                        }
                    }
                }
            } else {
                Text("抜粋先の概念が選択されていません。")
                    .font(.system(size: 12.5))
                    .foregroundStyle(palette.inkTertiary)
            }
        }
    }
}
