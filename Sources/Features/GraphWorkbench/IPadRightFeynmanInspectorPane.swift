import SwiftUI

/// 【职责说明】：iPad 三栏同步工作台右栏（Bear × Feynman 实时写作、三眼照妖镜诊断、一键术语平易替换与苏格拉底 T0–T3 即时问答面板）。
/// 【设计模式】：复合检视器面板 (Inspector Composite View) + 防抖实时诊断流。
/// 【设计原则】：遵循单一职责原则(SRP)、全量 `KataruPalette` 语义令牌及零默认灰白组件红线。
public struct IPadRightFeynmanInspectorPane: View {
    @Environment(\.kataruPalette) private var palette

    private let workspace: KataruWorkspaceViewModel
    private let router: AppRouter
    private let onFocusActiveConceptNode: () -> Void

    @State private var selectedTab: RightInspectorTab = .liveWriting
    @State private var isEditingDraft: Bool = false
    @State private var draftTextBuffer: String = ""
    @State private var boundaryTextBuffer: String = ""
    @State private var socraticAnswerDraft: String = ""
    @State private var isAnalogyComposerOpen: Bool = false
    @State private var analogySourceDraft: String = ""
    @State private var analogyMappingDraft: String = ""
    @State private var analogyBoundaryDraft: String = ""

    @State private var liveEvaluationReport: GapDiagnosticReport?
    @State private var debounceSaveTask: Task<Void, Never>?
    @State private var loadedConceptId: UUID?

    /// 初始化 iPad 三栏工作台右栏（ファインマン執筆＆三眼診断面板）。
    ///
    /// 【业务意图】：在中栏 2D 概念图解盘旁侧提供无干扰 Bear 风实时编辑、三轴评分监控、术语一键替换与苏格拉底即问即答。
    /// 【边界条件】：无活跃概念时展示温和的引导插画；打字过程本地即时评估三眼报告并用 280ms 防抖落盘，确保 120Hz 丝滑输入。
    /// 【副作用说明】：在用户输入、替换术语或回答追问时通过 `KataruWorkspaceViewModel` 同步更新中央图谱节点掌握度与盲点状态。
    public init(
        workspace: KataruWorkspaceViewModel,
        router: AppRouter,
        onFocusActiveConceptNode: @escaping () -> Void
    ) {
        self.workspace = workspace
        self.router = router
        self.onFocusActiveConceptNode = onFocusActiveConceptNode
    }

    private var effectiveReport: GapDiagnosticReport? {
        liveEvaluationReport ?? workspace.activeReport
    }

    public var body: some View {
        VStack(spacing: 0) {
            if let concept = workspace.activeConcept {
                inspectorTopHeader(for: concept)

                Rectangle()
                    .fill(palette.hairline)
                    .frame(height: 0.9)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: KataruSpacing.sm) {
                        if let report = effectiveReport {
                            KataruTripleAxisCard(
                                clarityScore: report.clarityScore * 100.0,
                                causalScore: report.causalClosureScore * 100.0,
                                boundaryScore: report.boundaryCompletenessScore * 100.0,
                                overallScore: report.overallFeynmanScore
                            )
                        }

                        KataruSegmentedControl(
                            options: RightInspectorTab.allCases,
                            selection: $selectedTab,
                            titleProvider: \.japaneseTitle,
                            iconProvider: \.symbolName,
                            accentTone: .vermilion
                        )

                        switch selectedTab {
                        case .liveWriting:
                            liveWritingTabContent(for: concept)
                        case .tripleAudit:
                            tripleAuditTabContent(for: concept)
                        case .socraticAndBoundary:
                            socraticAndBoundaryTabContent(for: concept)
                        }
                    }
                    .padding(KataruSpacing.sm)
                }
            } else {
                Spacer()
                SumiEmptyStateIllustration(
                    kind: .emptyLibrary,
                    title: "概念カードを選択してください",
                    subtitle: "中央の図解盤または左側の書棚から概念を選ぶと、ここでリアルタイムの執筆と三眼診断を行えます。"
                )
                Spacer()
            }
        }
        .background(palette.surface.ignoresSafeArea(.container, edges: .bottom))
        .onAppear {
            syncBuffersWithActiveConcept(force: true)
        }
        .onChange(of: workspace.activeConceptId) { _, _ in
            syncBuffersWithActiveConcept(force: true)
        }
        .onChange(of: workspace.activeConcept?.markdownDraft) { _, newDraft in
            if let newDraft, newDraft != draftTextBuffer, loadedConceptId == workspace.activeConcept?.id {
                draftTextBuffer = newDraft
                recomputeInstantEvaluation()
            }
        }
        .onDisappear {
            flushPendingDraftIfNeeded()
        }
    }

    // MARK: - 顶部标题、掌握印章与听众选择器

    private func inspectorTopHeader(for concept: ConceptUnit) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack(alignment: .center, spacing: 8) {
                RubyJapaneseTextView(
                    concept.rubyTitle.isEmpty ? concept.title : concept.rubyTitle,
                    showRuby: workspace.profile.showRubyAnnotations,
                    fontSize: 17.5,
                    fontDesign: .serif,
                    baseWeight: .bold,
                    textColor: palette.inkPrimary,
                    lineSpacing: 3
                )

                Spacer(minLength: 4)

                MasteryStampView(
                    mastery: effectiveReport?.recommendedMastery ?? concept.masteryLevel,
                    style: .compactPill
                )
            }

            HStack(spacing: 8) {
                StageStepperBar(
                    currentStage: concept.currentStage,
                    layoutMode: .compact
                )

                Spacer(minLength: 4)

                Button(action: onFocusActiveConceptNode) {
                    HStack(spacing: 3) {
                        Image(systemName: "scope")
                            .font(.system(size: 10, weight: .bold))
                        Text("図解へ")
                            .font(.system(size: 10.5, weight: .bold))
                    }
                    .foregroundStyle(palette.indigo)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule(style: .continuous).fill(palette.indigoSoft))
                }
                .buttonStyle(TactilePressButtonStyle())

                Button {
                    flushPendingDraftIfNeeded()
                    router.navigate(to: .studio, conceptId: concept.id)
                } label: {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.inkSecondary)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(palette.sunken))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("執筆工房をフル画面で開く")
            }

            // 目标听众快速切换轨
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    ForEach(AudienceLevel.allCases) { level in
                        let isSelected = (concept.targetAudience == level)
                        Button {
                            workspace.updateActiveDraft(
                                markdownText: draftTextBuffer,
                                audience: level,
                                recordRevision: false
                            )
                            recomputeInstantEvaluation()
                            workspace.container.haptics.triggerSoftSelection()
                        } label: {
                            Text(level.audienceNoun)
                                .font(.system(size: 10.5, weight: isSelected ? .bold : .medium))
                                .foregroundStyle(isSelected ? palette.onAccentInk : palette.inkSecondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(isSelected ? palette.indigo : palette.sunken)
                                )
                        }
                        .buttonStyle(TactilePressButtonStyle())
                    }
                }
            }
        }
        .padding(.horizontal, KataruSpacing.sm)
        .padding(.vertical, KataruSpacing.xs)
        .background(palette.surfaceElevated)
    }

    // MARK: - Tab 1: 实时费曼素描写作 + 一键术语平易替换

    private func liveWritingTabContent(for concept: ConceptUnit) -> some View {
        let report = effectiveReport
        let charCount = JapaneseScriptClassifier.analyzeHistogram(in: draftTextBuffer).contentCharacters

        return VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            // Bear 风格无干扰素描编辑纸框
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Label("ファインマン素描メモ", systemImage: "pencil.and.outline")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.inkSecondary)
                    Spacer()
                    Text("\(charCount)文字")
                        .font(KataruTypography.monoMetric(size: 11))
                        .foregroundStyle(palette.inkTertiary)

                    Button {
                        withAnimation(KataruMotion.snappySpring) {
                            isEditingDraft.toggle()
                        }
                        workspace.container.haptics.triggerSoftSelection()
                    } label: {
                        Text(isEditingDraft ? "完了" : "編集")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(isEditingDraft ? palette.indigoReadable : palette.inkSecondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(isEditingDraft ? palette.indigoSoft : palette.sunken)
                            )
                    }
                    .buttonStyle(.plain)
                }

                if isEditingDraft {
                    TextEditor(text: $draftTextBuffer)
                        .scrollContentBackground(.hidden)
                        .font(KataruTypography.bodyJapanese(baseSize: max(14, workspace.profile.bodyFontSize * 0.90)))
                        .foregroundStyle(palette.inkPrimary)
                        .lineSpacing(CGFloat((workspace.profile.lineSpacingMultiplier - 1.0) * 8.0))
                        .frame(minHeight: 224, maxHeight: 290)
                        .padding(KataruSpacing.xs)
                        .background(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .fill(palette.canvas)
                                .overlay(
                                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                        .strokeBorder(palette.hairline, lineWidth: 1.0)
                                )
                        )
                        .onChange(of: draftTextBuffer) { _, newValue in
                            handleDraftEdited(newValue)
                        }
                } else {
                    BearComposedMarkdownView(
                        markdown: draftTextBuffer,
                        highlighter: workspace.container.markdownHighlighter,
                        fontSize: max(14, workspace.profile.bodyFontSize * 0.88),
                        lineSpacingMultiplier: workspace.profile.lineSpacingMultiplier,
                        showRubyReadings: workspace.profile.showRubyAnnotations,
                        onTapConceptLink: { targetTitle in
                            if let linked = workspace.concepts.first(where: { $0.title == targetTitle }) {
                                workspace.selectConcept(linked)
                                onFocusActiveConceptNode()
                            }
                        },
                        onRequestEdit: {
                            withAnimation(KataruMotion.snappySpring) {
                                isEditingDraft = true
                            }
                            workspace.container.haptics.triggerSoftSelection()
                        }
                    )
                    .padding(KataruSpacing.sm)
                    .frame(maxWidth: .infinity, minHeight: 160, alignment: .topLeading)
                    .background(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .fill(palette.canvas)
                            .overlay(
                                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                    .strokeBorder(palette.hairline.opacity(0.85), lineWidth: 0.9)
                            )
                    )
                }

                HStack(spacing: KataruSpacing.xs) {
                    Button {
                        debounceSaveTask?.cancel()
                        workspace.updateActiveDraft(
                            markdownText: draftTextBuffer,
                            recordRevision: true
                        )
                        recomputeInstantEvaluation()
                        workspace.container.haptics.triggerStageAdvance()
                        workspace.showToast("推敲版を履歴に保存しました")
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 11.5))
                            Text("推敲版を記録")
                                .font(.system(size: 11.5, weight: .bold))
                        }
                        .foregroundStyle(palette.onAccentInk)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(Capsule(style: .continuous).fill(palette.vermilion))
                    }
                    .buttonStyle(TactilePressButtonStyle())

                    Spacer()

                    Button {
                        selectedTab = .tripleAudit
                    } label: {
                        Label("診断ハイライトを見る", systemImage: "eye")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(palette.indigo)
                    }
                    .buttonStyle(.plain)
                }
            }
            .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)

            // 汉字率与平均句长即时标尺
            if let readability = report?.readability {
                VStack(alignment: .leading, spacing: KataruSpacing.xs) {
                    Text("日本語の平易さ・可読性ゲージ")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.inkSecondary)

                    KataruReadabilityGaugeBar(
                        title: "漢字の割合",
                        actualValue: readability.kanjiRatio * 100.0,
                        recommendedMax: concept.targetAudience.maxRecommendedKanjiRatio * 100.0,
                        upperScaleBound: 65.0
                    ) { val in
                        "\(Int(val.rounded()))%"
                    }

                    KataruReadabilityGaugeBar(
                        title: "1文あたりの長さ",
                        actualValue: readability.averageSentenceLength,
                        recommendedMax: Double(concept.targetAudience.maxRecommendedSentenceLength),
                        upperScaleBound: 100.0
                    ) { val in
                        "\(Int(val.rounded()))字"
                    }
                }
                .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
            }

            // 术语一键平易替换卡（用語逃げワンタップ置換）
            if let suggestions = report?.jargonSuggestions, !suggestions.isEmpty {
                VStack(alignment: .leading, spacing: KataruSpacing.xs) {
                    HStack {
                        Label("用語逃げ・ワンタップ置換", systemImage: "wand.and.stars")
                            .font(KataruTypography.sectionLabel())
                            .foregroundStyle(palette.ochre)
                        Spacer()
                        Text("\(suggestions.count)件")
                            .font(KataruTypography.monoMetric(size: 11))
                            .foregroundStyle(palette.ochre)
                    }

                    ForEach(suggestions) { suggestion in
                        JargonRewriteComparisonCard(
                            suggestion: suggestion,
                            isExpanded: true,
                            showRuby: workspace.profile.showRubyAnnotations,
                            onSelectReplacement: { replacement in
                                workspace.applyJargonReplacement(suggestion, with: replacement)
                                draftTextBuffer = workspace.activeConcept?.markdownDraft ?? draftTextBuffer
                                recomputeInstantEvaluation()
                            }
                        )
                    }
                }
            } else {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 13))
                        .foregroundStyle(palette.evergreen)
                    Text("専門用語の言い換え漏れは見当たりません。日常の言葉で語れています。")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(palette.evergreen)
                }
                .padding(KataruSpacing.sm)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .fill(palette.evergreenSoft)
                )
            }
        }
    }

    // MARK: - Tab 2: 三眼诊断高精度全文标注与因果检查点

    private func tripleAuditTabContent(for concept: ConceptUnit) -> some View {
        let report = effectiveReport

        return VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            if let summaryFeedback = report?.summaryFeedback, !summaryFeedback.isEmpty {
                Text(summaryFeedback)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(palette.inkPrimary)
                    .lineSpacing(4)
                    .editorialCallout(accentColor: palette.indigo)
            }

            TripleFilterAnnotatedDraftView(
                draft: draftTextBuffer,
                report: report,
                showRuby: workspace.profile.showRubyAnnotations,
                onApplyReplacement: { suggestion, replacement in
                    workspace.applyJargonReplacement(suggestion, with: replacement)
                    draftTextBuffer = workspace.activeConcept?.markdownDraft ?? draftTextBuffer
                    recomputeInstantEvaluation()
                },
                onEscalateSocratic: { _ in
                    selectedTab = .socraticAndBoundary
                    workspace.container.haptics.triggerSoftSelection()
                }
            )

            CausalCheckpointChecklistCard(
                checkpoints: concept.checkpoints,
                satisfiedIds: Set(report?.satisfiedCheckpointIds ?? [])
            )
        }
    }

    // MARK: - Tab 3: 苏格拉底 T0–T3 即时一问一答 + 比喻与反例边界

    private func socraticAndBoundaryTabContent(for concept: ConceptUnit) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            if let prompt = workspace.currentPrompt {
                SocraticScaffoldingCoachCard(
                    prompt: prompt,
                    hasNextTier: workspace.currentScaffoldingTier < .t3Reductio,
                    showRuby: workspace.profile.showRubyAnnotations,
                    onSelectBinaryChoice: { chosen in
                        workspace.submitSocraticAnswer(chosen)
                        recomputeInstantEvaluation()
                    },
                    onEscalateTier: {
                        escalateSocraticTier(for: concept)
                    },
                    onSubmitVerification: { text in
                        workspace.submitSocraticAnswer(text)
                        recomputeInstantEvaluation()
                    }
                )

                // 快速直答输入栏（支持一键“不知道，立刻讲透机制”）
                VStack(alignment: .leading, spacing: 6) {
                    Text("自分の言葉で1〜2文答える")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.inkSecondary)

                    HStack(spacing: 6) {
                        TextField(
                            "",
                            text: $socraticAnswerDraft,
                            prompt: Text("例：なぜなら〜が起きるため…")
                                .foregroundStyle(palette.inkTertiary)
                        )
                        .font(.system(size: 13))
                        .foregroundStyle(palette.inkPrimary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .fill(palette.canvas)
                                .overlay(
                                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                        .strokeBorder(palette.hairline, lineWidth: 0.9)
                                )
                        )
                        .onSubmit {
                            submitSocraticInput()
                        }

                        Button {
                            submitSocraticInput()
                        } label: {
                            Text("送信")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(palette.onAccentInk)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(RoundedRectangle(cornerRadius: KataruRadius.well).fill(palette.vermilion))
                        }
                        .buttonStyle(TactilePressButtonStyle())
                    }

                    Button {
                        workspace.requestInstantSocraticReveal()
                        recomputeInstantEvaluation()
                    } label: {
                        Label("わからないので仕組みと答えをすぐ確認する", systemImage: "lightbulb.fill")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(palette.indigo)
                    }
                    .buttonStyle(.plain)
                }
                .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
            }

            // 对话历史反馈气泡
            if !workspace.socraticTurns.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("対話の記録")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.inkSecondary)

                    ForEach(workspace.socraticTurns.suffix(4)) { turn in
                        VStack(alignment: .leading, spacing: 4) {
                            Text("あなた：\(turn.userResponse)")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(palette.inkPrimary)
                            Text(turn.coachEvaluation)
                                .font(.system(size: 12))
                                .foregroundStyle(palette.inkSecondary)
                                .lineSpacing(3.5)
                        }
                        .editorialCallout(accentColor: turn.resolvedMasteryDelta > 0 ? palette.evergreen : palette.ochre)
                    }
                }
            }

            // 境界・反例ストレステスト + 编辑
            if !concept.boundaryCounterexample.isEmpty {
                BoundaryCounterexampleChallengeCard(
                    discipline: concept.discipline,
                    coreThesis: concept.coreThesis,
                    boundaryCounterexample: concept.boundaryCounterexample,
                    showRuby: workspace.profile.showRubyAnnotations
                )
            }

            // 成立境界・反例をその場で追記・更新
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Label("境界条件・反例の追記", systemImage: "exclamationmark.shield")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.vermilion)
                    Spacer()
                }

                TextEditor(text: $boundaryTextBuffer)
                    .scrollContentBackground(.hidden)
                    .font(.system(size: 12.5))
                    .foregroundStyle(palette.inkPrimary)
                    .frame(height: 76)
                    .padding(6)
                    .background(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .fill(palette.canvas)
                            .overlay(
                                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                    .strokeBorder(palette.hairline, lineWidth: 0.9)
                            )
                    )

                HStack {
                    Spacer()
                    Button("境界条件を更新") {
                        workspace.updateActiveDraft(
                            markdownText: draftTextBuffer,
                            boundaryText: boundaryTextBuffer,
                            recordRevision: false
                        )
                        recomputeInstantEvaluation()
                        workspace.container.haptics.triggerNodeSnap()
                        workspace.showToast("境界・反例を更新しました")
                    }
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(palette.onAccentInk)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule(style: .continuous).fill(palette.vermilion))
                }
            }
            .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)

            // 比喻卡快速浏览与添加
            analogySection(for: concept)
        }
    }

    private func analogySection(for concept: ConceptUnit) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack {
                Label("日常比喩ラボ", systemImage: "arrow.triangle.branch")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.indigo)
                Spacer()
                Button {
                    withAnimation(KataruMotion.snappySpring) {
                        isAnalogyComposerOpen.toggle()
                    }
                } label: {
                    Label(isAnalogyComposerOpen ? "閉じる" : "追加", systemImage: isAnalogyComposerOpen ? "xmark" : "plus")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.indigo)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule(style: .continuous).fill(palette.indigoSoft))
                }
                .buttonStyle(TactilePressButtonStyle())
            }

            if isAnalogyComposerOpen {
                VStack(alignment: .leading, spacing: 6) {
                    TextField("", text: $analogySourceDraft, prompt: Text("例える日常のもの（例：高速道路の料金所）").foregroundStyle(palette.inkTertiary))
                        .font(.system(size: 12.5))
                        .padding(8)
                        .sunkenWell(cornerRadius: KataruRadius.micro, padding: 2)

                    TextField("", text: $analogyMappingDraft, prompt: Text("どこが構造的に同じか").foregroundStyle(palette.inkTertiary))
                        .font(.system(size: 12.5))
                        .padding(8)
                        .sunkenWell(cornerRadius: KataruRadius.micro, padding: 2)

                    TextField("", text: $analogyBoundaryDraft, prompt: Text("この例えが壊れる限界点").foregroundStyle(palette.inkTertiary))
                        .font(.system(size: 12.5))
                        .padding(8)
                        .sunkenWell(cornerRadius: KataruRadius.micro, padding: 2)

                    HStack {
                        Spacer()
                        Button("比喩カードを評価して保存") {
                            let src = analogySourceDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                            let map = analogyMappingDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                            let brk = analogyBoundaryDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !src.isEmpty, !map.isEmpty else { return }
                            workspace.addAnalogyCard(
                                sourceThing: src,
                                mapping: map,
                                breakingBoundary: brk.isEmpty ? "極端な入力条件では挙動が異なります。" : brk
                            )
                            analogySourceDraft = ""
                            analogyMappingDraft = ""
                            analogyBoundaryDraft = ""
                            isAnalogyComposerOpen = false
                        }
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(palette.onAccentInk)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(Capsule(style: .continuous).fill(palette.vermilion))
                    }
                }
                .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
            }

            ForEach(concept.analogies) { analogy in
                AnalogyBridgeComparisonCard(
                    analogy: analogy,
                    showRuby: workspace.profile.showRubyAnnotations
                )
            }
        }
    }

    // MARK: - 本地防抖实时诊断与状态同步

    private func syncBuffersWithActiveConcept(force: Bool) {
        guard let concept = workspace.activeConcept else {
            loadedConceptId = nil
            draftTextBuffer = ""
            boundaryTextBuffer = ""
            liveEvaluationReport = nil
            return
        }
        if force || loadedConceptId != concept.id {
            debounceSaveTask?.cancel()
            loadedConceptId = concept.id
            draftTextBuffer = concept.markdownDraft
            boundaryTextBuffer = concept.boundaryCounterexample
            liveEvaluationReport = workspace.activeReport
        }
    }

    private func handleDraftEdited(_ newText: String) {
        recomputeInstantEvaluation()
        debounceSaveTask?.cancel()
        let capturedText = newText
        debounceSaveTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(280))
            guard !Task.isCancelled else { return }
            workspace.updateActiveDraft(markdownText: capturedText, recordRevision: false)
        }
    }

    private func flushPendingDraftIfNeeded() {
        debounceSaveTask?.cancel()
        if let concept = workspace.activeConcept,
           concept.id == loadedConceptId,
           draftTextBuffer != concept.markdownDraft {
            workspace.updateActiveDraft(markdownText: draftTextBuffer, recordRevision: false)
        }
    }

    private func recomputeInstantEvaluation() {
        guard let concept = workspace.activeConcept else { return }
        liveEvaluationReport = workspace.container.tripleFilter.evaluate(
            concept: concept,
            draftText: draftTextBuffer,
            audience: concept.targetAudience
        )
    }

    private func escalateSocraticTier(for concept: ConceptUnit) {
        let nextRaw = min(ScaffoldingTier.t3Reductio.rawValue, workspace.currentScaffoldingTier.rawValue + 1)
        if let nextTier = ScaffoldingTier(rawValue: nextRaw),
           let report = effectiveReport {
            workspace.currentScaffoldingTier = nextTier
            workspace.currentPrompt = workspace.container.socraticCoach.nextPrompt(
                for: concept,
                report: report,
                tier: nextTier
            )
            workspace.container.haptics.triggerSoftSelection()
        }
    }

    private func submitSocraticInput() {
        let trimmed = socraticAnswerDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        workspace.submitSocraticAnswer(trimmed)
        socraticAnswerDraft = ""
        recomputeInstantEvaluation()
        workspace.container.haptics.triggerNodeSnap()
    }
}
