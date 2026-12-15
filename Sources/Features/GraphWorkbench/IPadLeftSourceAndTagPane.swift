import SwiftUI

/// 【职责说明】：iPad 三栏同步工作台左栏（Bear 深沉书架质感：专题切换、可折叠 `#タグ` 树、概念清单与点击居中联动原典抜粋面板）。
/// 【设计模式】：边栏复合导航与文献视图 (Sidebar Composite Pane)。
/// 【设计原则】：遵循单一职责原则(SRP)、Bear 高对比深色边栏美学与全量 `KataruPalette` 语义令牌约束。
public struct IPadLeftSourceAndTagPane: View {
    @Environment(\.kataruPalette) private var palette

    private let workspace: KataruWorkspaceViewModel
    private let onSelectConceptAndFocus: (ConceptUnit, SourceExcerpt?) -> Void

    @State private var localSearchText: String = ""
    @State private var isExcerptComposerExpanded: Bool = false
    @State private var draftExcerptDocument: String = ""
    @State private var draftExcerptChapter: String = ""
    @State private var draftExcerptPage: String = "1"
    @State private var draftExcerptQuote: String = ""
    @State private var draftExcerptNote: String = ""
    @State private var draftExcerptRelation: EdgeRelationType = .causal

    /// 初始化 iPad 三栏工作台左栏（原典抜粋＆タグ面板）。
    ///
    /// 【业务意图】：集约呈现专题导航、多层 `#タグ` 树、同专题概念清单及当前选中概念的原典高亮抜粋，实现点击摘录即时聚焦中央图谱节点。
    /// 【边界条件】：兼容空概念、无摘录概念以及深浅双模主题下恒定深沉质感的 `sidebarSurface`。
    /// 【副作用说明】：选择概念或点击原典摘录时回调 `onSelectConceptAndFocus` 驱动中栏画布与右栏诊断同步切换。
    public init(
        workspace: KataruWorkspaceViewModel,
        onSelectConceptAndFocus: @escaping (ConceptUnit, SourceExcerpt?) -> Void
    ) {
        self.workspace = workspace
        self.onSelectConceptAndFocus = onSelectConceptAndFocus
    }

    private var displayedConcepts: [ConceptUnit] {
        let base: [ConceptUnit]
        if let deckId = workspace.activeDeck?.id {
            let inDeck = workspace.concepts.filter { $0.deckId == deckId }
            base = inDeck.isEmpty ? workspace.concepts : inDeck
        } else {
            base = workspace.concepts
        }

        let tagFiltered: [ConceptUnit]
        if let tag = workspace.selectedTagPath, !tag.isEmpty {
            let scoped = workspace.concepts.filter { concept in
                concept.tags.contains { $0 == tag || $0.hasPrefix(tag + "/") }
            }
            tagFiltered = scoped
        } else {
            tagFiltered = base
        }

        let trimmed = localSearchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return tagFiltered }
        return tagFiltered.filter { concept in
            concept.title.localizedCaseInsensitiveContains(trimmed)
                || concept.rubyTitle.localizedCaseInsensitiveContains(trimmed)
                || concept.coreThesis.localizedCaseInsensitiveContains(trimmed)
                || concept.excerpts.contains { $0.highlightedText.localizedCaseInsensitiveContains(trimmed) }
        }
    }

    private var scopedTagTreeNodes: [TagTreeNode] {
        if let deckId = workspace.activeDeck?.id {
            let inDeck = workspace.concepts.filter { $0.deckId == deckId }
            if !inDeck.isEmpty {
                return TagHierarchyTreeBuilder.buildTree(from: inDeck)
            }
        }
        return workspace.tagTreeNodes
    }

    public var body: some View {
        VStack(spacing: 0) {
            sidebarHeaderDeckSwitcher
            sidebarSearchWell
                .padding(.horizontal, KataruSpacing.sm)
                .padding(.bottom, KataruSpacing.xs)

            Rectangle()
                .fill(palette.sidebarInkMuted.opacity(0.18))
                .frame(height: 0.8)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: KataruSpacing.sm) {
                    tagHierarchySection
                    conceptDirectorySection
                    sourceExcerptsSection
                }
                .padding(.horizontal, KataruSpacing.xs)
                .padding(.top, KataruSpacing.sm)
                .padding(.bottom, 16)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Color.clear.frame(height: 54)
            }
        }
        .background(palette.sidebarSurface.ignoresSafeArea(.container, edges: .bottom))
    }

    // MARK: - 1. Bear 风格深色专题顶栏

    private var sidebarHeaderDeckSwitcher: some View {
        let activeDeck = workspace.activeDeck
        let inDeckCount = activeDeck.map { deck in
            workspace.concepts.filter { $0.deckId == deck.id }.count
        } ?? workspace.concepts.count

        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                HankoSealCanvasView(
                    character: "籍",
                    tintColor: palette.vermilion,
                    seed: activeDeck?.coverSeed ?? 42,
                    isFilledSeal: true,
                    size: 26
                )

                VStack(alignment: .leading, spacing: 1) {
                    Text("原典書棚・タグ")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(palette.sidebarInkMuted)
                    Menu {
                        ForEach(workspace.decks) { deck in
                            Button {
                                workspace.selectedTagPath = nil
                                workspace.selectDeck(deck)
                                workspace.container.haptics.triggerSoftSelection()
                            } label: {
                                Label {
                                    Text(deck.title)
                                } icon: {
                                    Image(systemName: deck.id == activeDeck?.id ? "checkmark.circle.fill" : deck.discipline.symbolName)
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Text(activeDeck?.title ?? "すべての書斎")
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundStyle(palette.sidebarInk)
                                .lineLimit(1)
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(palette.sidebarInkMuted)
                        }
                    }
                }

                Spacer(minLength: 4)

                Text("\(inDeckCount)件")
                    .font(KataruTypography.monoMetric(size: 11))
                    .foregroundStyle(palette.sidebarInk)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(
                        Capsule(style: .continuous)
                            .fill(palette.sidebarInk.opacity(0.11))
                    )
            }
        }
        .padding(.horizontal, KataruSpacing.sm)
        .padding(.top, KataruSpacing.sm)
        .padding(.bottom, KataruSpacing.xs)
    }

    // MARK: - 2. 边栏内凹检索槽

    private var sidebarSearchWell: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(palette.sidebarInkMuted)

            TextField(
                "",
                text: $localSearchText,
                prompt: Text("概念・原典語句を絞り込み…")
                    .foregroundStyle(palette.sidebarInkMuted.opacity(0.8))
            )
            .font(.system(size: 12.5))
            .foregroundStyle(palette.sidebarInk)
            .autocorrectionDisabled(true)

            if !localSearchText.isEmpty {
                Button {
                    localSearchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(palette.sidebarInkMuted)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                .fill(palette.sidebarInk.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .strokeBorder(palette.sidebarInkMuted.opacity(0.22), lineWidth: 0.8)
                )
        )
    }

    // MARK: - 3. Bear 风格可折叠嵌套 #タグ 树

    private var tagHierarchySection: some View {
        VStack(alignment: .leading, spacing: 4) {
            TagHierarchyTreeView(
                nodes: scopedTagTreeNodes,
                totalConceptCount: workspace.activeDeck.map { deck in
                    workspace.concepts.filter { $0.deckId == deck.id }.count
                } ?? workspace.concepts.count,
                selectedTagPath: workspace.selectedTagPath,
                useSidebarSurface: true
            ) { newPath in
                withAnimation(KataruMotion.snappySpring) {
                    workspace.selectedTagPath = newPath
                }
                workspace.container.haptics.triggerSoftSelection()
            }

            if let selectedTag = workspace.selectedTagPath, !selectedTag.isEmpty {
                HStack(spacing: 5) {
                    Image(systemName: "line.3.horizontal.decrease.circle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(palette.vermilion)
                    Text(selectedTag)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.sidebarInk)
                        .lineLimit(1)
                    Spacer()
                    Button("解除") {
                        withAnimation(KataruMotion.gentleEase) {
                            workspace.selectedTagPath = nil
                        }
                    }
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(palette.vermilion)
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, KataruSpacing.sm)
                .padding(.vertical, 4)
            }
        }
    }

    // MARK: - 4. 同专题概念节点快捷列表

    private var conceptDirectorySection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("テーマ内の概念カード")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.sidebarInkMuted)
                Spacer()
                Text("\(displayedConcepts.count)")
                    .font(KataruTypography.monoMetric(size: 11))
                    .foregroundStyle(palette.sidebarInkMuted)
            }
            .padding(.horizontal, KataruSpacing.xs)

            if displayedConcepts.isEmpty {
                Text("条件に一致する概念カードはありません。")
                    .font(.system(size: 12))
                    .foregroundStyle(palette.sidebarInkMuted)
                    .padding(KataruSpacing.sm)
            } else {
                VStack(spacing: 4) {
                    ForEach(displayedConcepts) { concept in
                        sidebarConceptRow(concept)
                    }
                }
            }
        }
    }

    private func sidebarConceptRow(_ concept: ConceptUnit) -> some View {
        let isActive = (workspace.activeConcept?.id == concept.id)
        let masteryColor = palette.color(for: concept.masteryLevel)
        let gapCount = concept.lastReport?.gaps.count ?? 0

        return Button {
            onSelectConceptAndFocus(concept, nil)
        } label: {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(isActive ? palette.vermilion : masteryColor.opacity(0.85))
                    .frame(width: 3.5, height: 28)

                VStack(alignment: .leading, spacing: 2) {
                    Text(concept.title)
                        .font(.system(size: 12.5, weight: isActive ? .bold : .medium))
                        .foregroundStyle(palette.sidebarInk)
                        .lineLimit(1)

                    HStack(spacing: 5) {
                        Text(concept.masteryLevel.code)
                            .font(KataruTypography.monoMetric(size: 9.5))
                            .foregroundStyle(palette.sidebarInk)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Capsule(style: .continuous).fill(masteryColor.opacity(0.45)))

                        if !concept.excerpts.isEmpty {
                            Label("\(concept.excerpts.count)", systemImage: "quote.opening")
                                .font(.system(size: 9.5, weight: .medium))
                                .foregroundStyle(palette.sidebarInkMuted)
                        }

                        if gapCount > 0 {
                            Text("穴 \(gapCount)")
                                .font(KataruTypography.monoMetric(size: 9.5))
                                .foregroundStyle(palette.ochre)
                        }
                    }
                }

                Spacer(minLength: 2)

                if isActive {
                    Image(systemName: "scope")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.vermilion)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6.5)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                    .fill(isActive ? palette.sidebarInk.opacity(0.14) : palette.sidebarInk.opacity(0.03))
                    .overlay(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .strokeBorder(
                                isActive ? palette.vermilion.opacity(0.55) : palette.sidebarInkMuted.opacity(0.12),
                                lineWidth: isActive ? 1.1 : 0.7
                            )
                    )
            )
        }
        .buttonStyle(TactilePressButtonStyle())
    }

    // MARK: - 5. 选中概念的原典抜粋（MarginNote 划词高亮同步）

    private var sourceExcerptsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Rectangle()
                .fill(palette.sidebarInkMuted.opacity(0.18))
                .frame(height: 0.8)
                .padding(.vertical, 4)

            HStack {
                Label("原典抜粋ハイライト", systemImage: "book.pages.fill")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.sidebarInkMuted)
                Spacer()

                if workspace.activeConcept != nil {
                    Button {
                        withAnimation(KataruMotion.snappySpring) {
                            isExcerptComposerExpanded.toggle()
                        }
                    } label: {
                        Image(systemName: isExcerptComposerExpanded ? "minus.circle.fill" : "plus.circle.fill")
                            .font(.system(size: 15))
                            .foregroundStyle(palette.vermilion)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("原典抜粋を追加")
                }
            }
            .padding(.horizontal, KataruSpacing.xs)

            if isExcerptComposerExpanded {
                sidebarExcerptQuickComposer
            }

            if let activeConcept = workspace.activeConcept {
                if activeConcept.excerpts.isEmpty {
                    Text("この概念にはまだ原典抜粋がありません。「+」から教材や条文の一節を登録できます。")
                        .font(.system(size: 11.5))
                        .foregroundStyle(palette.sidebarInkMuted)
                        .lineSpacing(3)
                        .padding(KataruSpacing.sm)
                        .background(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .fill(palette.sidebarInk.opacity(0.05))
                        )
                } else {
                    ForEach(activeConcept.excerpts) { excerpt in
                        sidebarExcerptCard(excerpt, ownerConcept: activeConcept)
                    }
                }
            }
        }
    }

    private func sidebarExcerptCard(_ excerpt: SourceExcerpt, ownerConcept: ConceptUnit) -> some View {
        let accent = palette.color(for: excerpt.accentCategory)
        return Button {
            onSelectConceptAndFocus(ownerConcept, excerpt)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Text(excerpt.accentCategory.japaneseLabel)
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(palette.sidebarInk)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule(style: .continuous).fill(accent.opacity(0.58)))

                    Text(excerpt.documentTitle)
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(palette.sidebarInkMuted)
                        .lineLimit(1)

                    Spacer(minLength: 2)

                    Text("P.\(excerpt.pageNumber)")
                        .font(KataruTypography.monoMetric(size: 10))
                        .foregroundStyle(palette.sidebarInkMuted)
                }

                if !excerpt.chapterLabel.isEmpty {
                    Text(excerpt.chapterLabel)
                        .font(.system(size: 10))
                        .foregroundStyle(palette.sidebarInkMuted.opacity(0.85))
                        .lineLimit(1)
                }

                Text(RubyTextParser.stripRubyMarkup(excerpt.highlightedText))
                    .font(.system(size: 12.5, weight: .regular, design: .serif))
                    .foregroundStyle(palette.sidebarInk)
                    .lineSpacing(4)
                    .multilineTextAlignment(.leading)

                if !excerpt.userMarginNote.isEmpty {
                    HStack(alignment: .top, spacing: 5) {
                        Image(systemName: "note.text")
                            .font(.system(size: 10))
                            .foregroundStyle(palette.vermilion)
                            .padding(.top, 2)
                        Text(excerpt.userMarginNote)
                            .font(.system(size: 11))
                            .foregroundStyle(palette.sidebarInkMuted)
                            .multilineTextAlignment(.leading)
                    }
                    .padding(.top, 2)
                }

                HStack {
                    Spacer()
                    Label("図解で位置を確認", systemImage: "scope")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(palette.vermilion)
                }
            }
            .padding(KataruSpacing.xs)
            .padding(.leading, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                    .fill(palette.sidebarInk.opacity(0.06))
                    .overlay(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(accent)
                            .frame(width: 3)
                            .padding(.vertical, 7)
                            .padding(.leading, 4)
                    }
                    .overlay(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .strokeBorder(palette.sidebarInkMuted.opacity(0.16), lineWidth: 0.8)
                    )
            )
        }
        .buttonStyle(TactilePressButtonStyle())
    }

    private var sidebarExcerptQuickComposer: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("原典ハイライトを追加")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(palette.sidebarInk)

            TextField(
                "",
                text: $draftExcerptDocument,
                prompt: Text("書籍・条文名").foregroundStyle(palette.sidebarInkMuted)
            )
            .font(.system(size: 12))
            .foregroundStyle(palette.sidebarInk)
            .padding(7)
            .background(RoundedRectangle(cornerRadius: 7).fill(palette.sidebarInk.opacity(0.08)))

            HStack(spacing: 6) {
                TextField(
                    "",
                    text: $draftExcerptChapter,
                    prompt: Text("章・節").foregroundStyle(palette.sidebarInkMuted)
                )
                .font(.system(size: 12))
                .foregroundStyle(palette.sidebarInk)
                .padding(7)
                .background(RoundedRectangle(cornerRadius: 7).fill(palette.sidebarInk.opacity(0.08)))

                TextField(
                    "",
                    text: $draftExcerptPage,
                    prompt: Text("頁").foregroundStyle(palette.sidebarInkMuted)
                )
                .font(KataruTypography.monoMetric(size: 12))
                .foregroundStyle(palette.sidebarInk)
                .frame(width: 52)
                .padding(7)
                .background(RoundedRectangle(cornerRadius: 7).fill(palette.sidebarInk.opacity(0.08)))
            }

            TextEditor(text: $draftExcerptQuote)
                .scrollContentBackground(.hidden)
                .font(.system(size: 12))
                .foregroundStyle(palette.sidebarInk)
                .frame(height: 62)
                .padding(5)
                .background(RoundedRectangle(cornerRadius: 7).fill(palette.sidebarInk.opacity(0.08)))

            TextField(
                "",
                text: $draftExcerptNote,
                prompt: Text("余白メモ（任意）").foregroundStyle(palette.sidebarInkMuted)
            )
            .font(.system(size: 11.5))
            .foregroundStyle(palette.sidebarInk)
            .padding(7)
            .background(RoundedRectangle(cornerRadius: 7).fill(palette.sidebarInk.opacity(0.08)))

            HStack {
                Menu {
                    ForEach(EdgeRelationType.allCases) { rel in
                        Button(rel.japaneseLabel) {
                            draftExcerptRelation = rel
                        }
                    }
                } label: {
                    Text(draftExcerptRelation.japaneseLabel)
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(palette.sidebarInk)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule(style: .continuous).fill(palette.sidebarInk.opacity(0.12)))
                }

                Spacer()

                Button("保存") {
                    commitNewExcerpt()
                }
                .font(.system(size: 11.5, weight: .bold))
                .foregroundStyle(palette.onAccentInk)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(Capsule(style: .continuous).fill(palette.vermilion))
                .disabled(draftExcerptQuote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(KataruSpacing.xs)
        .background(
            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                .fill(palette.sidebarInk.opacity(0.07))
                .overlay(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .strokeBorder(palette.vermilion.opacity(0.35), lineWidth: 0.9)
                )
        )
    }

    private func commitNewExcerpt() {
        let quote = draftExcerptQuote.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !quote.isEmpty else { return }
        let doc = draftExcerptDocument.trimmingCharacters(in: .whitespacesAndNewlines)
        let chapter = draftExcerptChapter.trimmingCharacters(in: .whitespacesAndNewlines)
        let note = draftExcerptNote.trimmingCharacters(in: .whitespacesAndNewlines)
        let page = Int(draftExcerptPage.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 1

        let excerpt = SourceExcerpt(
            documentTitle: doc.isEmpty ? (workspace.activeDeck?.title ?? "自主ノート") : doc,
            chapterLabel: chapter.isEmpty ? "原典抜粋" : chapter,
            pageNumber: max(1, page),
            highlightedText: quote,
            userMarginNote: note,
            accentCategory: draftExcerptRelation
        )
        workspace.appendSourceExcerpt(excerpt)
        draftExcerptDocument = ""
        draftExcerptChapter = ""
        draftExcerptQuote = ""
        draftExcerptNote = ""
        isExcerptComposerExpanded = false
    }
}
