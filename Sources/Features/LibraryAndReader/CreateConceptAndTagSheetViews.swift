import SwiftUI

/// 【职责说明】：点击「新しい概念を彫る」后弹出的非标和纸概念雕琢弹窗（支持振假名实时预览、学科选择与日语可读性即检）。
/// 【设计模式】：表单协调弹窗视图 (Guided Creation Sheet)。
/// 【设计原则】：遵循单一职责原则(SRP)、反默认系统灰白 `Form` 红线及 100% 日语文案原则。
public struct CreateConceptSheetView: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let workspace: KataruWorkspaceViewModel
    private let themeManager: ThemeManager
    private let onCreatedAndOpenStudio: (() -> Void)?

    @State private var title: String = ""
    @State private var rubyTitle: String = ""
    @State private var discipline: StudyDiscipline
    @State private var coreThesis: String = ""
    @State private var excerptText: String = ""
    @State private var openStudioAfterSave: Bool = true

    /// 初始化「新しい概念を彫る」新建概念弹窗。
    ///
    /// 【业务意图】：引导学习者先以一两句平易日语凝练核心命题并锚定学科，随即落盘并加入 2D 概念图谱。
    /// 【边界条件】：默认学科继承当前书斋筛选学科或活跃概念所属学科；禁止空标题或空核心命题提交。
    /// 【副作用说明】：确认创建时调用 `workspace.createNewConcept(...)` 写入数据库与图谱。
    public init(
        workspace: KataruWorkspaceViewModel,
        themeManager: ThemeManager,
        initialDiscipline: StudyDiscipline? = nil,
        onCreatedAndOpenStudio: (() -> Void)? = nil
    ) {
        self.workspace = workspace
        self.themeManager = themeManager
        let defaultDiscipline = initialDiscipline
            ?? workspace.selectedDisciplineFilter
            ?? workspace.activeConcept?.discipline
            ?? .appliedIT
        self._discipline = State(initialValue: defaultDiscipline)
        self.onCreatedAndOpenStudio = onCreatedAndOpenStudio
    }

    private var draftFeedback: ConceptCreationDraftFeedback {
        let analyzer = ConceptDraftCreationAnalyzer(textAnalyzer: workspace.container.textAnalyzer)
        return analyzer.evaluateDraft(
            title: title,
            discipline: discipline,
            audience: workspace.profile.preferredAudience,
            coreThesis: coreThesis,
            excerptText: excerptText,
            existingConcepts: workspace.concepts
        )
    }

    public var body: some View {
        let feedback = draftFeedback

        ZStack {
            Color.clear
                .washiCanvasBackground(showPaperGrain: true, grainSeed: 312, grainIntensity: 0.75)

            VStack(spacing: 0) {
                modalHeaderBar(feedback: feedback)

                ScrollView {
                    VStack(alignment: .leading, spacing: KataruSpacing.md) {
                        disciplinePickerSection
                        titleAndRubySection
                        coreThesisSection(feedback: feedback)
                        sourceExcerptSection
                        liveAnalysisCard(feedback: feedback)
                        postCreateBehaviorToggle
                    }
                    .padding(KataruSpacing.md)
                    .padding(.bottom, KataruSpacing.xl)
                }
            }
        }
    }

    private func modalHeaderBar(feedback: ConceptCreationDraftFeedback) -> some View {
        HStack(spacing: KataruSpacing.sm) {
            Button {
                workspace.container.haptics.triggerSoftSelection()
                dismiss()
            } label: {
                Text("キャンセル")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(palette.inkSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.plain)

            Spacer()

            HStack(spacing: 6) {
                HankoSealCanvasView(character: "彫", tintColor: palette.vermilion, seed: 88, isFilledSeal: true, size: 22)
                Text("新しい概念を彫る")
                    .font(KataruTypography.cardHeadline(scale: 0.96))
                    .foregroundStyle(palette.inkPrimary)
            }

            Spacer()

            Button {
                commitCreation()
            } label: {
                Text("書斎へ彫り込む")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(feedback.isReadyToCreate ? palette.onAccentInk : palette.inkTertiary)
                    .padding(.horizontal, 13)
                    .padding(.vertical, 7)
                    .background(
                        Capsule(style: .continuous)
                            .fill(feedback.isReadyToCreate ? palette.vermilion : palette.sunken)
                    )
            }
            .buttonStyle(TactilePressButtonStyle())
            .disabled(!feedback.isReadyToCreate)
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

    private var disciplinePickerSection: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            Text("専門分野を選択")
                .font(KataruTypography.sectionLabel())
                .foregroundStyle(palette.inkSecondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: KataruSpacing.xs) {
                    ForEach(StudyDiscipline.allCases) { item in
                        let isSelected = (discipline == item)
                        let tone = palette.color(for: item)
                        Button {
                            withAnimation(KataruMotion.snappySpring) {
                                discipline = item
                            }
                            workspace.container.haptics.triggerSoftSelection()
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: item.symbolName)
                                    .font(.system(size: 12.5, weight: .bold))
                                    .foregroundStyle(isSelected ? palette.onAccentInk : tone)
                                Text(item.shortJapaneseTitle)
                                    .font(.system(size: 12.5, weight: isSelected ? .bold : .semibold))
                                    .foregroundStyle(isSelected ? palette.onAccentInk : palette.inkPrimary)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(isSelected ? tone : palette.surface)
                                    .overlay(
                                        Capsule(style: .continuous)
                                            .strokeBorder(isSelected ? tone : palette.hairline, lineWidth: 1)
                                    )
                            )
                        }
                        .buttonStyle(TactilePressButtonStyle())
                    }
                }
            }

            Text(discipline.diagnosticFocusHint)
                .font(.system(size: 12))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(3)
                .editorialCallout(accentColor: palette.color(for: discipline))
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private var titleAndRubySection: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            Text("概念タイトルとふりがな表記")
                .font(KataruTypography.sectionLabel())
                .foregroundStyle(palette.inkSecondary)

            VStack(alignment: .leading, spacing: 6) {
                Text("概念名（例：公開鍵暗号、債務不履行、圧受容器反射）")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(palette.inkTertiary)

                TextField(
                    "",
                    text: $title,
                    prompt: Text("例：CAP定理と結果整合性").foregroundStyle(palette.inkTertiary)
                )
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(palette.inkPrimary)
                .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.sm)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("ルビ付き表記（任意：`漢字《ふりがな》` 形式）")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(palette.inkTertiary)
                    Spacer()
                    if !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && rubyTitle.isEmpty {
                        Button {
                            rubyTitle = "\(title)《》"
                        } label: {
                            Text("《》を挿入")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(palette.indigo)
                        }
                        .buttonStyle(.plain)
                    }
                }

                TextField(
                    "",
                    text: $rubyTitle,
                    prompt: Text("例：結果整合性《けっかせいごうせい》").foregroundStyle(palette.inkTertiary)
                )
                .font(.system(size: 14.5))
                .foregroundStyle(palette.inkPrimary)
                .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.sm)

                let previewSource = rubyTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? title : rubyTitle
                if !previewSource.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("書斎カード表示プレビュー")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(palette.inkTertiary)
                        RubyJapaneseTextView(
                            previewSource,
                            showRuby: themeManager.showRubyAnnotations,
                            fontSize: 17,
                            fontDesign: .serif,
                            baseWeight: .bold,
                            textColor: palette.inkPrimary,
                            lineSpacing: 5
                        )
                    }
                    .padding(KataruSpacing.xs)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                            .fill(palette.surfaceElevated)
                            .overlay(
                                RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                                    .strokeBorder(palette.hairline, lineWidth: 0.8)
                            )
                    )
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func coreThesisSection(feedback: ConceptCreationDraftFeedback) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack {
                Text("一言でいう核心命題（必須）")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                Text("\(coreThesis.count)文字")
                    .font(KataruTypography.monoMetric(size: 11))
                    .foregroundStyle(palette.inkTertiary)
            }

            Text("「なぜその仕組みが必要で、何が起きるのか」を日常の言葉で1〜2文にまとめます。")
                .font(.system(size: 12))
                .foregroundStyle(palette.inkTertiary)

            ZStack(alignment: .topLeading) {
                if coreThesis.isEmpty {
                    Text("例：ネットワークが分断された瞬間だけは、最新の一致を守るか応答を止めないかの二択になる。")
                        .font(KataruTypography.bodyJapanese(baseSize: 14.5))
                        .foregroundStyle(palette.inkTertiary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .allowsHitTesting(false)
                }
                TextEditor(text: $coreThesis)
                    .font(KataruTypography.bodyJapanese(baseSize: 14.5))
                    .foregroundStyle(palette.inkPrimary)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 88)
                    .padding(6)
            }
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                    .fill(palette.sunken)
                    .overlay(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .strokeBorder(palette.hairline, lineWidth: 0.9)
                    )
            )

            if let message = feedback.validationMessage {
                HStack(spacing: 6) {
                    Image(systemName: feedback.hasDuplicateTitle ? "exclamationmark.triangle.fill" : "info.circle.fill")
                        .font(.system(size: 11.5))
                    Text(message)
                        .font(.system(size: 11.5, weight: .medium))
                }
                .foregroundStyle(feedback.hasDuplicateTitle ? palette.ochre : palette.crimson)
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private var sourceExcerptSection: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack {
                Text("原典・条文からの初期抜粋（任意）")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                Text("後からPDFリーダーで追加可能")
                    .font(.system(size: 10.5))
                    .foregroundStyle(palette.inkTertiary)
            }

            ZStack(alignment: .topLeading) {
                if excerptText.isEmpty {
                    Text("教科書の定義や条文の抜き書きがあれば貼り付けられます。空欄のまま白紙から書き始めることもできます。")
                        .font(KataruTypography.bodyJapanese(baseSize: 13.5))
                        .foregroundStyle(palette.inkTertiary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .allowsHitTesting(false)
                }
                TextEditor(text: $excerptText)
                    .font(KataruTypography.bodyJapanese(baseSize: 13.5))
                    .foregroundStyle(palette.inkPrimary)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 74)
                    .padding(6)
            }
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                    .fill(palette.sunken)
                    .overlay(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .strokeBorder(palette.hairline, lineWidth: 0.9)
                    )
            )
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func liveAnalysisCard(feedback: ConceptCreationDraftFeedback) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack {
                Label("言語平易さ・初期タグ解析", systemImage: "wand.and.stars")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.indigo)
                Spacer()
                Text("漢字率 \(JapaneseFormatters.percentageString(feedback.readability.kanjiRatio))")
                    .font(KataruTypography.monoMetric(size: 11.5))
                    .foregroundStyle(
                        feedback.readability.kanjiRatio > workspace.profile.preferredAudience.maxRecommendedKanjiRatio
                            ? palette.ochre
                            : palette.evergreen
                    )
            }

            if !feedback.detectedJargonTerms.isEmpty {
                Text("初期命題に含まれる専門語（執筆工房で言い換え候補が出ます）：\(feedback.detectedJargonTerms.joined(separator: "・"))")
                    .font(.system(size: 12))
                    .foregroundStyle(palette.ochre)
                    .lineSpacing(3)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(feedback.suggestedTags, id: \.self) { tag in
                        Text(tag)
                            .rubyTagChip(toneColor: palette.color(for: discipline), isSelected: true)
                    }
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private var postCreateBehaviorToggle: some View {
        Button {
            withAnimation(KataruMotion.snappySpring) {
                openStudioAfterSave.toggle()
            }
            workspace.container.haptics.triggerSoftSelection()
        } label: {
            HStack(spacing: KataruSpacing.sm) {
                Image(systemName: openStudioAfterSave ? "checkmark.square.fill" : "square")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(openStudioAfterSave ? palette.vermilion : palette.inkTertiary)

                VStack(alignment: .leading, spacing: 2) {
                    Text("作成後すぐに「執筆工房」を開いて素描を始める")
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(palette.inkPrimary)
                    Text("OFFにすると書斎の一覧に留まります。")
                        .font(.system(size: 11.5))
                        .foregroundStyle(palette.inkTertiary)
                }

                Spacer()
            }
            .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
        }
        .buttonStyle(TactilePressButtonStyle())
    }

    private func commitCreation() {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanRuby = rubyTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanThesis = coreThesis.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanExcerpt = excerptText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty, !cleanThesis.isEmpty else { return }

        workspace.createNewConcept(
            title: cleanTitle,
            rubyTitle: cleanRuby.isEmpty ? cleanTitle : cleanRuby,
            discipline: discipline,
            coreThesis: cleanThesis,
            excerptText: cleanExcerpt
        )
        dismiss()
        if openStudioAfterSave {
            onCreatedAndOpenStudio?()
        }
    }
}

/// 【职责说明】：Bear 风格可折叠 `#タグ階層` 筛选抽屉弹窗（适配窄屏 iPhone）。
/// 【设计模式】：筛选树弹窗组件 (Tag Tree Modal)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Bear 原生克制层级美感。
public struct TagHierarchyDrawerSheet: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let nodes: [TagTreeNode]
    private let totalConceptCount: Int
    private let selectedTagPath: String?
    private let onSelectTagPath: (String?) -> Void

    /// 初始化 Bear 风格嵌套标签树弹窗。
    ///
    /// 【业务意图】：在窄屏设备上提供完整的 `#親/子` 层级浏览与一键清空筛选能力。
    /// 【边界条件】：选中标签后自动收起弹窗以立即呈现过滤后的书斋卡片。
    /// 【副作用说明】：纯视图展示与回调通知。
    public init(
        nodes: [TagTreeNode],
        totalConceptCount: Int,
        selectedTagPath: String?,
        onSelectTagPath: @escaping (String?) -> Void
    ) {
        self.nodes = nodes
        self.totalConceptCount = totalConceptCount
        self.selectedTagPath = selectedTagPath
        self.onSelectTagPath = onSelectTagPath
    }

    public var body: some View {
        ZStack {
            Color.clear
                .washiCanvasBackground(showPaperGrain: true, grainSeed: 204, grainIntensity: 0.75)

            VStack(spacing: 0) {
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "tag.fill")
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundStyle(palette.vermilion)
                        Text("階層タグで絞り込む")
                            .font(KataruTypography.cardHeadline())
                            .foregroundStyle(palette.inkPrimary)
                    }

                    Spacer()

                    if selectedTagPath != nil {
                        Button("解除") {
                            onSelectTagPath(nil)
                            dismiss()
                        }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(palette.vermilion)
                        .padding(.trailing, KataruSpacing.sm)
                    }

                    Button("閉じる") {
                        dismiss()
                    }
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(palette.inkSecondary)
                }
                .padding(.horizontal, KataruSpacing.md)
                .padding(.vertical, KataruSpacing.sm)
                .background(
                    palette.surfaceElevated
                        .overlay(alignment: .bottom) {
                            Rectangle().fill(palette.hairline).frame(height: 0.9)
                        }
                )

                ScrollView {
                    VStack(alignment: .leading, spacing: KataruSpacing.md) {
                        TagHierarchyTreeView(
                            nodes: nodes,
                            totalConceptCount: totalConceptCount,
                            selectedTagPath: selectedTagPath,
                            useSidebarSurface: false
                        ) { path in
                            onSelectTagPath(path)
                            dismiss()
                        }
                        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
                    }
                    .padding(KataruSpacing.md)
                }
            }
        }
    }
}

/// 【职责说明】：点击概念卡片正文后呈现的快速检视抽屉（展示原典抜粋栈、掌握度阶梯、标签增删及全工作台跳转入口）。
/// 【设计模式】：详情检视协调弹窗 (Inspector Modal)。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)。
public struct LibraryConceptInspectorSheet: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let workspace: KataruWorkspaceViewModel
    private let conceptId: UUID
    private let showRuby: Bool
    private let onNavigateStudio: () -> Void
    private let onNavigateGraph: () -> Void
    private let onOpenReader: () -> Void
    private let onStartBlankOral: () -> Void

    /// 初始化概念快速检视抽屉。
    ///
    /// 【业务意图】：在书斋内无需切换页签即可速览概念的原典抜粋、反例边界、因果检查点及动态编辑 `#タグ`。
    /// 【边界条件】：若概念被外部删除或找不到时优雅回退关闭提示。
    /// 【副作用说明】：增删标签时通过仓库持久化最新概念状态。
    public init(
        workspace: KataruWorkspaceViewModel,
        conceptId: UUID,
        showRuby: Bool,
        onNavigateStudio: @escaping () -> Void,
        onNavigateGraph: @escaping () -> Void,
        onOpenReader: @escaping () -> Void,
        onStartBlankOral: @escaping () -> Void
    ) {
        self.workspace = workspace
        self.conceptId = conceptId
        self.showRuby = showRuby
        self.onNavigateStudio = onNavigateStudio
        self.onNavigateGraph = onNavigateGraph
        self.onOpenReader = onOpenReader
        self.onStartBlankOral = onStartBlankOral
    }

    private var concept: ConceptUnit? {
        workspace.concepts.first(where: { $0.id == conceptId })
    }

    public var body: some View {
        ZStack {
            Color.clear
                .washiCanvasBackground(showPaperGrain: true, grainSeed: 144, grainIntensity: 0.78)

            if let concept {
                VStack(spacing: 0) {
                    inspectorTopBar(concept)

                    ScrollView {
                        VStack(alignment: .leading, spacing: KataruSpacing.md) {
                            conceptOverviewCard(concept)
                            actionGridStrip
                            MasteryLadderProgressView(currentMastery: concept.masteryLevel)

                            tagEditorSection(concept)

                            excerptsSection(concept)

                            if !concept.boundaryCounterexample.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                boundaryCard(concept)
                            }
                        }
                        .padding(KataruSpacing.md)
                        .padding(.bottom, KataruSpacing.xl)
                    }
                }
            } else {
                SumiEmptyStateIllustration(
                    kind: .emptyLibrary,
                    title: "概念データが見つかりません",
                    subtitle: "書斎へ戻って最新の概念リストをご確認ください。"
                )
            }
        }
    }

    private func inspectorTopBar(_ concept: ConceptUnit) -> some View {
        HStack {
            Label(concept.discipline.japaneseTitle, systemImage: concept.discipline.symbolName)
                .font(.system(size: 12.5, weight: .bold))
                .foregroundStyle(palette.color(for: concept.discipline))

            Spacer()

            Button("閉じる") {
                dismiss()
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(palette.inkSecondary)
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

    private func conceptOverviewCard(_ concept: ConceptUnit) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                MasteryStampView(mastery: concept.masteryLevel, style: .cardBadge, showDescriptionHint: true)
                Spacer()
                FeynmanCycleRingIndicator(currentStage: concept.currentStage, size: 34)
            }

            RubyJapaneseTextView(
                concept.rubyTitle,
                showRuby: showRuby,
                fontSize: 22,
                fontDesign: .serif,
                baseWeight: .bold,
                textColor: palette.inkPrimary,
                lineSpacing: 6
            )

            RubyJapaneseTextView(
                concept.coreThesis,
                showRuby: showRuby,
                fontSize: 15,
                baseWeight: .regular,
                textColor: palette.inkSecondary,
                lineSpacing: 6
            )
            .editorialCallout(accentColor: palette.color(for: concept.discipline))
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private var actionGridStrip: some View {
        LazyVGrid(
            columns: [GridItem(.flexible(), spacing: KataruSpacing.xs), GridItem(.flexible(), spacing: KataruSpacing.xs)],
            spacing: KataruSpacing.xs
        ) {
            quickActionTile(title: "執筆工房で書く", symbol: "pencil.line", tone: palette.vermilion) {
                dismiss()
                onNavigateStudio()
            }
            quickActionTile(title: "図解盤で繋ぐ", symbol: "point.3.connected.trianglepath.dotted", tone: palette.indigo) {
                dismiss()
                onNavigateGraph()
            }
            quickActionTile(title: "原典・PDFから抜粋", symbol: "book.pages.fill", tone: palette.evergreen) {
                dismiss()
                onOpenReader()
            }
            quickActionTile(title: "60秒白紙講義", symbol: "mic.fill", tone: palette.ochre) {
                dismiss()
                onStartBlankOral()
            }
        }
    }

    private func quickActionTile(title: String, symbol: String, tone: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: symbol)
                    .font(.system(size: 13.5, weight: .bold))
                Text(title)
                    .font(.system(size: 12.5, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 0)
            }
            .foregroundStyle(tone)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                    .fill(tone.opacity(palette.isDark ? 0.17 : 0.10))
                    .overlay(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .strokeBorder(tone.opacity(0.32), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(TactilePressButtonStyle())
    }

    private func tagEditorSection(_ concept: ConceptUnit) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            Text("階層タグ管理")
                .font(KataruTypography.sectionLabel())
                .foregroundStyle(palette.inkSecondary)

            TagEditableChipCloud(
                tags: concept.tags,
                disciplineTone: palette.color(for: concept.discipline),
                onSelectTag: { tag in
                    workspace.selectedTagPath = tag
                    dismiss()
                },
                onRemoveTag: { tag in
                    mutateConceptTags(for: concept) { tags in
                        tags.removeAll { $0 == tag }
                    }
                },
                onAddTag: { newTag in
                    mutateConceptTags(for: concept) { tags in
                        if !tags.contains(newTag) {
                            tags.append(newTag)
                        }
                    }
                }
            )
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func excerptsSection(_ concept: ConceptUnit) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack {
                Label("原典抜粋カード（S1）", systemImage: "quote.opening")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.indigo)
                Spacer()
                Text("\(concept.excerpts.count)件")
                    .font(KataruTypography.monoMetric(size: 12))
                    .foregroundStyle(palette.inkTertiary)
            }

            if concept.excerpts.isEmpty {
                Text("まだ原典抜粋が登録されていません。上の「原典・PDFから抜粋」から一文をピン留めできます。")
                    .font(.system(size: 13))
                    .foregroundStyle(palette.inkTertiary)
                    .padding(KataruSpacing.sm)
                    .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.xs)
            } else {
                VStack(spacing: KataruSpacing.xs) {
                    ForEach(concept.excerpts) { excerpt in
                        RubyExcerptQuoteCard(excerpt: excerpt, showRuby: showRuby)
                            .wahonBindingSpine(accentColor: palette.color(for: excerpt.accentCategory))
                    }
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func boundaryCard(_ concept: ConceptUnit) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            Label("限界・反例条件", systemImage: "exclamationmark.shield.fill")
                .font(KataruTypography.sectionLabel())
                .foregroundStyle(palette.crimson)
            RubyJapaneseTextView(
                concept.boundaryCounterexample,
                showRuby: showRuby,
                fontSize: 13.5,
                textColor: palette.inkPrimary,
                lineSpacing: 5
            )
            .editorialCallout(accentColor: palette.crimson)
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func mutateConceptTags(for concept: ConceptUnit, transform: (inout [String]) -> Void) {
        var updated = concept
        transform(&updated.tags)
        updated.updatedAt = Date()
        do {
            try workspace.container.repository.saveConcept(updated)
            if let idx = workspace.concepts.firstIndex(where: { $0.id == updated.id }) {
                workspace.concepts[idx] = updated
            }
            workspace.container.haptics.triggerSoftSelection()
        } catch {
            workspace.showToast(error.localizedDescription)
        }
    }
}
