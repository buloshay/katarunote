import SwiftUI

/// 【职责说明】：執筆工房顶部状态栏，聚合概念切换、Ruby 标题、L0–L3 印章、S1–S5 可点击步进条与听众切换胶囊。
/// 【设计模式】：复合头部状态栏组件 (Header Composite View)。
/// 【设计原则】：遵循单一职责原则(SRP)与双模式和纸排版美学，所有色值读自 `KataruPalette`。
public struct FeynmanStudioHeaderBar: View {
    @Environment(\.kataruPalette) private var palette
    private let workspace: KataruWorkspaceViewModel
    private let router: AppRouter
    @Bindable private var controller: FeynmanStudioSessionController
    private let isWideSplitLayout: Bool
    private let onTapInspector: (() -> Void)?

    @State private var showMasteryRubricSheet = false

    /// 初始化執筆工房顶部状态栏。
    ///
    /// 【业务意图】：把概念身份、费曼五阶段位置、当前听众要求与全局动作入口紧凑而优雅地汇聚于顶栏。
    /// 【边界条件】：未加载完成或概念列表为空时优雅降级占位；iPhone 窄屏下自动换行或横向滚动防截断。
    /// 【副作用说明】：交互触发工作区阶段推进、听众切换、导出预览或导航至口述模块。
    public init(
        workspace: KataruWorkspaceViewModel,
        router: AppRouter,
        controller: FeynmanStudioSessionController,
        isWideSplitLayout: Bool,
        onTapInspector: (() -> Void)? = nil
    ) {
        self.workspace = workspace
        self.router = router
        self.controller = controller
        self.isWideSplitLayout = isWideSplitLayout
        self.onTapInspector = onTapInspector
    }

    public var body: some View {
        let concept = workspace.activeConcept
        let report = workspace.activeReport ?? concept?.lastReport

        VStack(alignment: .leading, spacing: isWideSplitLayout ? 10 : 8) {
            topUtilityBar(concept: concept)

            if let concept {
                RubyJapaneseTextView(
                    concept.rubyTitle.isEmpty ? concept.title : concept.rubyTitle,
                    showRuby: workspace.profile.showRubyAnnotations,
                    fontSize: isWideSplitLayout ? 25 : 22,
                    fontDesign: .serif,
                    baseWeight: .bold,
                    textColor: palette.inkPrimary,
                    lineSpacing: 4
                )

                // Bear スタイル単一メタ行（ステージ・聴衆・習熟印を境界線なしで静かに配置）
                HStack(spacing: 10) {
                    Menu {
                        ForEach(FeynmanStage.allCases) { stage in
                            Button {
                                navigateToStage(stage, concept: concept)
                            } label: {
                                Label(
                                    "\(stage.code) \(stage.japaneseTitle)",
                                    systemImage: stage == concept.currentStage ? "checkmark" : "circle"
                                )
                            }
                        }
                    } label: {
                        HStack(spacing: 3) {
                            Text("\(concept.currentStage.code) \(concept.currentStage.japaneseTitle)")
                                .font(.system(size: 12, weight: .semibold))
                            Image(systemName: "chevron.down")
                                .font(.system(size: 8.5, weight: .bold))
                        }
                        .foregroundStyle(palette.vermilionReadable)
                    }

                    Text("・")
                        .foregroundStyle(palette.inkTertiary)

                    Menu {
                        ForEach(AudienceLevel.allCases) { level in
                            Button {
                                controller.switchAudience(level, workspace: workspace)
                            } label: {
                                Label(
                                    "\(level.audienceNoun)（漢字上限 \(Int((level.maxRecommendedKanjiRatio * 100).rounded()))%）",
                                    systemImage: level == concept.targetAudience ? "checkmark" : iconForAudience(level)
                                )
                            }
                        }
                    } label: {
                        HStack(spacing: 3) {
                            Text("\(concept.targetAudience.audienceNoun)向け")
                                .font(.system(size: 12, weight: .medium))
                            Image(systemName: "chevron.down")
                                .font(.system(size: 8.5, weight: .bold))
                        }
                        .foregroundStyle(palette.indigoReadable)
                    }

                    Spacer(minLength: 4)

                    Button {
                        showMasteryRubricSheet = true
                        workspace.container.haptics.triggerSoftSelection()
                    } label: {
                        MasteryStampView(
                            mastery: report?.recommendedMastery ?? concept.masteryLevel,
                            style: .compactPill
                        )
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }
            }
        }
        .padding(.horizontal, 2)
        .padding(.vertical, 2)
        .sheet(isPresented: $showMasteryRubricSheet) {
            if let concept {
                MasteryRubricDetailSheet(concept: concept, report: report)
                    .presentationDetents([.medium, .large])
            }
        }
    }

    private func navigateToStage(_ targetStage: FeynmanStage, concept: ConceptUnit) {
        workspace.advanceActiveStage(to: targetStage)
        if targetStage == .s3TripleAudit {
            withAnimation(KataruMotion.snappySpring) {
                controller.activeEditorTab = .tripleAudit
            }
        } else if targetStage == .s2NaiveDraft {
            withAnimation(KataruMotion.snappySpring) {
                controller.activeEditorTab = .writing
            }
        } else if targetStage == .s4SocraticRepair {
            withAnimation(KataruMotion.snappySpring) {
                controller.inspectorTab = .coaching
                controller.isInspectorExpanded = true
            }
        } else if targetStage == .s5OralRetention {
            router.navigate(to: .oral, conceptId: concept.id)
        }
    }

    private func topUtilityBar(concept: ConceptUnit?) -> some View {
        HStack(spacing: KataruSpacing.xs) {
            if let concept {
                Menu {
                    ForEach(workspace.concepts) { candidate in
                        Button {
                            workspace.selectConcept(candidate)
                            controller.syncWithActiveConcept(candidate, workspace: workspace, force: true)
                        } label: {
                            HStack {
                                Text("\(candidate.masteryLevel.code)｜\(candidate.title)")
                                if candidate.id == concept.id {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: concept.discipline.symbolName)
                            .font(.system(size: 11, weight: .bold))
                        Text(concept.discipline.shortJapaneseTitle)
                            .font(.system(size: 12, weight: .semibold))
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 9.5, weight: .semibold))
                    }
                    .foregroundStyle(palette.readableColor(for: concept.discipline))
                }
                .accessibilityLabel("概念を切り替える")
            }

            Spacer(minLength: 4)

            if let concept {
                Button {
                    router.navigate(to: .graph, conceptId: concept.id)
                } label: {
                    Image(systemName: "point.3.connected.trianglepath.dotted")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(palette.indigoReadable)
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("図解盤を開く")

                if isWideSplitLayout {
                    Button {
                        router.navigate(to: .oral, conceptId: concept.id)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "waveform.and.mic")
                                .font(.system(size: 10.5, weight: .semibold))
                            Text("口述")
                                .font(.system(size: 11.5, weight: .bold))
                        }
                        .foregroundStyle(palette.onAccentInk)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4.5)
                        .background(Capsule(style: .continuous).fill(palette.vermilion))
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }
            }

            Button {
                controller.openExportPreview(workspace: workspace)
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(palette.inkSecondary)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("ノートを書き出す")

            if isWideSplitLayout {
                Button {
                    withAnimation(KataruMotion.snappySpring) {
                        controller.isInspectorExpanded.toggle()
                    }
                    workspace.container.haptics.triggerSoftSelection()
                } label: {
                    Image(systemName: controller.isInspectorExpanded ? "info.circle.fill" : "info.circle")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(controller.isInspectorExpanded ? palette.vermilionReadable : palette.inkSecondary)
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(controller.isInspectorExpanded ? "診断パネルを閉じる" : "診断パネルを開く")
            } else if let onTapInspector {
                Button {
                    onTapInspector()
                } label: {
                    Image(systemName: "info.circle")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(palette.inkSecondary)
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("診断パネルを開く")
            }
        }
    }

    private func titleAndMasteryRow(concept: ConceptUnit, report: GapDiagnosticReport?) -> some View {
        HStack(alignment: .top, spacing: KataruSpacing.sm) {
            VStack(alignment: .leading, spacing: 4) {
                RubyJapaneseTextView(
                    concept.rubyTitle.isEmpty ? concept.title : concept.rubyTitle,
                    showRuby: workspace.profile.showRubyAnnotations,
                    fontSize: 21,
                    fontDesign: .serif,
                    baseWeight: .bold,
                    textColor: palette.inkPrimary,
                    lineSpacing: 5
                )

                if !concept.tags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(concept.tags, id: \.self) { tag in
                                Text(tag)
                                    .rubyTagChip(toneColor: palette.color(for: concept.discipline), isSelected: false)
                            }
                        }
                    }
                }
            }

            Spacer(minLength: 8)

            Button {
                showMasteryRubricSheet = true
                workspace.container.haptics.triggerSoftSelection()
            } label: {
                MasteryStampView(
                    mastery: report?.recommendedMastery ?? concept.masteryLevel,
                    style: .cardBadge,
                    showDescriptionHint: true
                )
            }
            .buttonStyle(TactilePressButtonStyle())
        }
    }

    private func stageChecklistStrip(snapshot: FeynmanWorkflowSnapshot) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(snapshot.stageChecklist) { item in
                    HStack(spacing: 5) {
                        Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle.dashed")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(item.isCompleted ? palette.evergreen : palette.inkTertiary)
                        Text(item.title)
                            .font(.system(size: 11, weight: item.isCompleted ? .semibold : .regular))
                            .foregroundStyle(item.isCompleted ? palette.inkPrimary : palette.inkSecondary)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4.5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(item.isCompleted ? palette.evergreenSoft : palette.sunken)
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(item.isCompleted ? palette.evergreen.opacity(0.32) : palette.hairline, lineWidth: 0.8)
                            )
                    )
                }
            }
        }
    }

    private func audienceSelectorStrip(currentAudience: AudienceLevel) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text("説明する相手（漢字率・難語許容度を自動調整）")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(palette.inkTertiary)
                Spacer()
                Text("推奨漢字上限 \(Int((currentAudience.maxRecommendedKanjiRatio * 100).rounded()))%・\(currentAudience.maxRecommendedSentenceLength)字/文")
                    .font(KataruTypography.monoMetric(size: 10.5))
                    .foregroundStyle(palette.indigo)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(AudienceLevel.allCases) { level in
                        let isSelected = (level == currentAudience)
                        Button {
                            controller.switchAudience(level, workspace: workspace)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: iconForAudience(level))
                                    .font(.system(size: 10, weight: .semibold))
                                Text(level.audienceNoun)
                                    .font(.system(size: 11.5, weight: isSelected ? .bold : .medium))
                            }
                            .foregroundStyle(isSelected ? palette.onAccentInk : palette.inkSecondary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5.5)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(isSelected ? palette.indigo : palette.sunken)
                                    .overlay(
                                        Capsule(style: .continuous)
                                            .strokeBorder(isSelected ? palette.indigo : palette.hairline, lineWidth: 0.9)
                                    )
                            )
                        }
                        .buttonStyle(TactilePressButtonStyle())
                    }
                }
            }
        }
    }

    private func iconForAudience(_ level: AudienceLevel) -> String {
        switch level {
        case .elementaryChild: return "figure.child"
        case .highSchoolPeer: return "backpack"
        case .domainNovice: return "person.2"
        case .interviewPanel: return "person.badge.shield.checkmark"
        }
    }
}

/// 【职责说明】：写作模式主工作区（`書く（素描）`），集成本概念 S1 原典抜粋折叠卡、Bear 纸墨编辑器与阶段推进脚手架。
/// 【设计模式】：复合子页面视图 (Workspace Pane)。
/// 【设计原则】：遵循单一职责原则(SRP)与呼吸感布局规范。
public struct FeynmanWritingWorkspacePane: View {
    @Environment(\.kataruPalette) private var palette
    private let workspace: KataruWorkspaceViewModel
    @Bindable private var controller: FeynmanStudioSessionController
    private let onRequestOralNavigate: () -> Void

    /// 初始化執筆工房写作模式面板。
    ///
    /// 【业务意图】：提供从原典抜粋回顾到平易素描编写的顺畅衔接环境。
    /// 【边界条件】：概念无原典摘录时显示“追加原典”引导卡片。
    /// 【副作用说明】：通过 `controller` 与 `workspace` 写入草稿与历史修订。
    public init(
        workspace: KataruWorkspaceViewModel,
        controller: FeynmanStudioSessionController,
        onRequestOralNavigate: @escaping () -> Void
    ) {
        self.workspace = workspace
        self.controller = controller
        self.onRequestOralNavigate = onRequestOralNavigate
    }

    public var body: some View {
        BearEditorialMarkdownComposer(
            workspace: workspace,
            controller: controller
        )
    }
}

/// 【职责说明】：原典抜粋・核心命題回顾卡片（S1 阶段锚点容器，收纳入检视面板中以维持主纸面的零干扰专注写作氛围）。
/// 【设计模式】：复合检视子面板 (Collapsible Source Excerpt Card)。
/// 【设计原则】：遵循单一职责原则(SRP)与高对比 `*Readable` 语义配色原则。
public struct FeynmanSourceExcerptsCard: View {
    @Environment(\.kataruPalette) private var palette
    private let workspace: KataruWorkspaceViewModel
    @Bindable private var controller: FeynmanStudioSessionController
    private let concept: ConceptUnit

    /// 初始化原典抜粋与核心命題卡片。
    ///
    /// 【业务意图】：在需要回溯原典时按需展开查看 S1 问题意识与高亮摘录。
    /// 【边界条件】：无摘录时显示追加原典入口并弹出新增弹窗。
    /// 【副作用说明】：修改 `controller.isExcerptDrawerExpanded` 与 `isAddExcerptSheetPresented`。
    public init(
        workspace: KataruWorkspaceViewModel,
        controller: FeynmanStudioSessionController,
        concept: ConceptUnit
    ) {
        self.workspace = workspace
        self.controller = controller
        self.concept = concept
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            Button {
                withAnimation(KataruMotion.gentleEase) {
                    controller.isExcerptDrawerExpanded.toggle()
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "book.pages.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.indigoReadable)
                    Text("原典抜粋・問題意識の核（S1）")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.inkSecondary)
                    Text("\(concept.excerpts.count)件")
                        .font(KataruTypography.monoMetric(size: 11))
                        .foregroundStyle(palette.indigoReadable)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(palette.indigoSoft))
                    Spacer()
                    Image(systemName: controller.isExcerptDrawerExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.inkTertiary)
                }
            }
            .buttonStyle(.plain)

            if controller.isExcerptDrawerExpanded {
                if !concept.coreThesis.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("結局なにを解決する知恵か（核心命題）")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(palette.vermilionReadable)
                        RubyJapaneseTextView(
                            concept.coreThesis,
                            showRuby: workspace.profile.showRubyAnnotations,
                            fontSize: 13.5,
                            baseWeight: .semibold,
                            textColor: palette.inkPrimary,
                            lineSpacing: 5
                        )
                    }
                    .editorialCallout(accentColor: palette.vermilionReadable)
                }

                if concept.excerpts.isEmpty {
                    HStack {
                        Text("まだ原典からの抜粋がありません。")
                            .font(.system(size: 12.5))
                            .foregroundStyle(palette.inkTertiary)
                        Spacer()
                        Button {
                            controller.isAddExcerptSheetPresented = true
                        } label: {
                            Label("原典を抜粋追加", systemImage: "plus.circle.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(palette.indigoReadable)
                        }
                        .buttonStyle(TactilePressButtonStyle())
                    }
                    .padding(KataruSpacing.xs)
                    .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.xs)
                } else {
                    VStack(spacing: KataruSpacing.xs) {
                        ForEach(concept.excerpts) { excerpt in
                            RubyExcerptQuoteCard(
                                excerpt: excerpt,
                                showRuby: workspace.profile.showRubyAnnotations
                            )
                        }
                        HStack {
                            Spacer()
                            Button {
                                controller.isAddExcerptSheetPresented = true
                            } label: {
                                Label("原典ハイライトを追加", systemImage: "plus")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(palette.indigoReadable)
                            }
                            .buttonStyle(TactilePressButtonStyle())
                        }
                    }
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
        .wahonBindingSpine(accentColor: palette.indigoReadable)
        .sheet(isPresented: $controller.isAddExcerptSheetPresented) {
            AddSourceExcerptSheet(workspace: workspace, controller: controller)
                .presentationDetents([.medium, .large])
        }
    }
}

/// 【职责说明】：三眼照妖镜诊断专属工作区视图（`三眼診断ビュー`），实时高亮术语逃避/因果断层/境界脆弱并支持一键替换改写。
/// 【设计模式】：诊断透视子视图 (Diagnostic Perspective Pane)。
/// 【设计原则】：遵循单一职责原则(SRP)与复用设计系统组件 (`TripleFilterAnnotatedDraftView`) 原则。
public struct FeynmanTripleAuditWorkspacePane: View {
    @Environment(\.kataruPalette) private var palette
    private let workspace: KataruWorkspaceViewModel
    @Bindable private var controller: FeynmanStudioSessionController
    private let onRequestOralNavigate: () -> Void

    /// 初始化三眼诊断视图面板。
    ///
    /// 【业务意图】：将原始素描的日语文本缺陷直接标注上色，结合三维分数和汉字率刻度引导精准推敲。
    /// 【边界条件】：在报告尚未产出时自动兜底取 `draftBuffer` 现场评估或提示补充草稿。
    /// 【副作用说明】：点击术语替换建议触发 Undoable 改写；点击“填补漏洞”自动转入苏格拉底追问。
    public init(
        workspace: KataruWorkspaceViewModel,
        controller: FeynmanStudioSessionController,
        onRequestOralNavigate: @escaping () -> Void
    ) {
        self.workspace = workspace
        self.controller = controller
        self.onRequestOralNavigate = onRequestOralNavigate
    }

    public var body: some View {
        let concept = workspace.activeConcept
        let report = workspace.activeReport ?? concept?.lastReport
        let audience = concept?.targetAudience ?? workspace.profile.preferredAudience

        VStack(alignment: .leading, spacing: KataruSpacing.md) {
            if let report {
                KataruTripleAxisCard(
                    clarityScore: report.clarityScore * 100.0,
                    causalScore: report.causalClosureScore * 100.0,
                    boundaryScore: report.boundaryCompletenessScore * 100.0,
                    overallScore: report.overallFeynmanScore
                )

                readabilityGaugePanel(report: report, audience: audience)

                if !report.summaryFeedback.isEmpty {
                    HStack(alignment: .top, spacing: KataruSpacing.sm) {
                        MasteryStampView(mastery: report.recommendedMastery, style: .compactPill)
                        Text(report.summaryFeedback)
                            .font(.system(size: 13))
                            .foregroundStyle(palette.inkPrimary)
                            .lineSpacing(4.5)
                    }
                    .editorialCallout(accentColor: palette.color(for: report.recommendedMastery))
                }
            }

            TripleFilterAnnotatedDraftView(
                draft: controller.draftBuffer,
                report: report,
                showRuby: workspace.profile.showRubyAnnotations,
                onApplyReplacement: { suggestion, replacement in
                    controller.applyJargonReplacement(suggestion, replacement: replacement, workspace: workspace)
                },
                onEscalateSocratic: { gap in
                    controller.escalateGapToSocratic(gap, workspace: workspace)
                }
            )
            .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)

            if let report, report.gaps.isEmpty && report.jargonSuggestions.isEmpty && report.recommendedMastery >= .l2CausalClosure {
                auditPassedCallout(mastery: report.recommendedMastery)
            }
        }
    }

    private func readabilityGaugePanel(report: GapDiagnosticReport, audience: AudienceLevel) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Label("日本語の平易さ指標（\(audience.audienceNoun)基準）", systemImage: "textformat.size.ja")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                Text("因果接続 \(report.readability.causalConnectorCount)個")
                    .font(KataruTypography.monoMetric(size: 11))
                    .foregroundStyle(palette.evergreen)
            }

            KataruReadabilityGaugeBar(
                title: "漢字の含有率",
                actualValue: report.readability.kanjiRatio * 100.0,
                recommendedMax: audience.maxRecommendedKanjiRatio * 100.0,
                upperScaleBound: 70.0,
                valueFormatter: { "\(Int($0.rounded()))%" }
            )

            KataruReadabilityGaugeBar(
                title: "1文の平均長さ",
                actualValue: report.readability.averageSentenceLength,
                recommendedMax: Double(audience.maxRecommendedSentenceLength),
                upperScaleBound: 110.0,
                valueFormatter: { "\(Int($0.rounded()))字" }
            )
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func auditPassedCallout(mastery: MasteryLevel) -> some View {
        HStack(spacing: KataruSpacing.sm) {
            HankoSealCanvasView(character: mastery == .l3TransferMastery ? "達" : "理", tintColor: palette.evergreen, isFilledSeal: true, size: 36)
            VStack(alignment: .leading, spacing: 3) {
                Text("三眼チェックを通過しました（\(mastery.japaneseTitle)）")
                    .font(KataruTypography.cardHeadline(scale: 0.92))
                    .foregroundStyle(palette.evergreen)
                Text("用語逃げゼロ・因果閉環を確認済みです。仕上げに60秒口述テストで定着させましょう。")
                    .font(.system(size: 12))
                    .foregroundStyle(palette.inkSecondary)
            }
            Spacer()
            Button(action: onRequestOralNavigate) {
                Text("口述へ")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(palette.onAccentInk)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(palette.vermilion))
            }
            .buttonStyle(TactilePressButtonStyle())
        }
        .sumiCard(elevation: .accented(palette.evergreen), cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }
}

/// 【职责说明】：推敲前后演化与标准范文对比工作区（`推敲Diff・比較`），集成 `textAnalyzer.compareRevisions`、`DraftRevisionEvolutionCard` 与双向行内高亮 Diff。
/// 【设计模式】：比较对比工作区视图 (Diff & Evolution Pane)。
/// 【设计原则】：遵循单一职责原则(SRP)与等宽数字定量对照原则。
public struct FeynmanRevisionDiffWorkspacePane: View {
    @Environment(\.kataruPalette) private var palette
    private let workspace: KataruWorkspaceViewModel
    @Bindable private var controller: FeynmanStudioSessionController

    @State private var showModelArticleExpanded: Bool = true

    /// 初始化推敲对比与 Diff 视图。
    ///
    /// 【业务意图】：让学习者看见“硬邦邦的学术初稿”是如何一步步被自己打磨成“平易通透的费曼讲解稿”的。
    /// 【边界条件】：修订历史为空时依然能够安全对比「初稿ベースライン vs 現在の推敲稿 vs お手本平易解説」。
    /// 【副作用说明】：选择任意两个对比槽位实时重新运算 Diff 与术语改善量。
    public init(
        workspace: KataruWorkspaceViewModel,
        controller: FeynmanStudioSessionController
    ) {
        self.workspace = workspace
        self.controller = controller
    }

    public var body: some View {
        let concept = workspace.activeConcept

        VStack(alignment: .leading, spacing: KataruSpacing.md) {
            if let concept {
                presetAndSlotSelectorCard(concept: concept)

                if let comparison = controller.cachedComparisonResult {
                    comparisonDeltaMetricsCard(comparison: comparison, diff: controller.cachedDiffReport)
                }

                if let evolutionPair = resolveEvolutionCardPair(for: concept) {
                    DraftRevisionEvolutionCard(
                        initialRevision: evolutionPair.initial,
                        refinedRevision: evolutionPair.refined,
                        showRuby: workspace.profile.showRubyAnnotations
                    )
                }

                diffStreamCard(concept: concept)

                modelPlainDraftCard(concept: concept)
            }
        }
    }

    private func presetAndSlotSelectorCard(concept: ConceptUnit) -> some View {
        let slots = availableSlots(for: concept)

        return VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Label("比較する2つの原稿を選択", systemImage: "rectangle.2.swap")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                Button {
                    controller.saveMilestoneRevision(workspace: workspace)
                } label: {
                    Label("今の稿を保存", systemImage: "bookmark.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.vermilion)
                }
                .buttonStyle(TactilePressButtonStyle())
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    presetCompareButton(
                        title: "自分の初稿 vs 現在の推敲稿",
                        left: slots.first ?? .earliestDraft,
                        right: .currentDraft,
                        concept: concept
                    )
                    presetCompareButton(
                        title: "現在の推敲稿 vs お手本平易解説",
                        left: .currentDraft,
                        right: .modelPlainDraft,
                        concept: concept
                    )
                    presetCompareButton(
                        title: "自分の初稿 vs お手本平易解説",
                        left: slots.first ?? .earliestDraft,
                        right: .modelPlainDraft,
                        concept: concept
                    )
                }
            }

            HStack(spacing: KataruSpacing.sm) {
                slotPickerMenu(
                    label: "比較元 (Before)",
                    selectedSlot: controller.leftDiffSlot,
                    slots: slots,
                    tone: palette.ochre
                ) { chosen in
                    controller.leftDiffSlot = chosen
                    controller.recomputeRevisionDiff(for: concept, workspace: workspace)
                }

                Image(systemName: "arrow.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(palette.inkTertiary)

                slotPickerMenu(
                    label: "比較先 (After)",
                    selectedSlot: controller.rightDiffSlot,
                    slots: slots,
                    tone: palette.evergreen
                ) { chosen in
                    controller.rightDiffSlot = chosen
                    controller.recomputeRevisionDiff(for: concept, workspace: workspace)
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func presetCompareButton(
        title: String,
        left: RevisionSourceSlot,
        right: RevisionSourceSlot,
        concept: ConceptUnit
    ) -> some View {
        let isActive = (controller.leftDiffSlot.id == left.id && controller.rightDiffSlot.id == right.id)
        return Button {
            withAnimation(KataruMotion.snappySpring) {
                controller.leftDiffSlot = left
                controller.rightDiffSlot = right
                controller.recomputeRevisionDiff(for: concept, workspace: workspace)
            }
            workspace.container.haptics.triggerSoftSelection()
        } label: {
            Text(title)
                .font(.system(size: 11.5, weight: isActive ? .bold : .medium))
                .foregroundStyle(isActive ? palette.onAccentInk : palette.inkSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    Capsule(style: .continuous)
                        .fill(isActive ? palette.indigo : palette.sunken)
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(isActive ? palette.indigo : palette.hairline, lineWidth: 0.9)
                        )
                )
        }
        .buttonStyle(TactilePressButtonStyle())
    }

    private func slotPickerMenu(
        label: String,
        selectedSlot: RevisionSourceSlot,
        slots: [RevisionSourceSlot],
        tone: Color,
        onSelect: @escaping (RevisionSourceSlot) -> Void
    ) -> some View {
        Menu {
            ForEach(slots) { slot in
                Button {
                    onSelect(slot)
                } label: {
                    HStack {
                        Text(slot.japaneseLabel)
                        if slot.id == selectedSlot.id {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(tone)
                HStack {
                    Text(selectedSlot.japaneseLabel)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(palette.inkPrimary)
                        .lineLimit(1)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 10))
                        .foregroundStyle(palette.inkTertiary)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .sunkenWell(cornerRadius: KataruRadius.well, padding: 0)
        }
    }

    private func comparisonDeltaMetricsCard(
        comparison: RevisionComparisonResult,
        diff: JapaneseDiffDocumentReport
    ) -> some View {
        let deltaRounded = Int(comparison.clarityDelta.rounded())
        let deltaSign = deltaRounded >= 0 ? "+\(deltaRounded)" : "\(deltaRounded)"

        return VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: KataruSpacing.xs) {
                    KataruComparisonDeltaPill(
                        metricTitle: "専門語残数",
                        beforeValue: "\(comparison.olderJargonCount)個",
                        afterValue: "\(comparison.newerJargonCount)個",
                        isImprovement: comparison.newerJargonCount <= comparison.olderJargonCount
                    )
                    KataruComparisonDeltaPill(
                        metricTitle: "平易さ変化",
                        beforeValue: "基準",
                        afterValue: "\(deltaSign)pt",
                        isImprovement: comparison.clarityDelta >= 0
                    )
                    KataruMetricPill(
                        label: "加筆・刷新",
                        valueText: "+\(diff.addedCharacterCount)字 / -\(diff.removedCharacterCount)字",
                        tone: .indigo,
                        compact: true
                    )
                }
            }

            if !comparison.resolvedTerms.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("平易化・解消された専門用語")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.evergreen)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(comparison.resolvedTerms, id: \.self) { term in
                                HStack(spacing: 4) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 10))
                                    Text(term)
                                        .font(.system(size: 11.5, weight: .semibold))
                                }
                                .foregroundStyle(palette.evergreen)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(palette.evergreenSoft))
                            }
                        }
                    }
                }
            }

            if !comparison.introducedConnectors.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("新しく加わった因果・比喩・境界のつなぎ語")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.indigo)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(comparison.introducedConnectors, id: \.self) { connector in
                                Text("「\(connector)」")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(palette.indigo)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(palette.indigoSoft))
                            }
                        }
                    }
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func diffStreamCard(concept: ConceptUnit) -> some View {
        let diff = controller.cachedDiffReport
        let leftMeta = controller.leftDiffSlot.resolveText(for: concept, liveDraft: controller.draftBuffer)
        let rightMeta = controller.rightDiffSlot.resolveText(for: concept, liveDraft: controller.draftBuffer)

        return VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Label("文単位の推敲 Diff（行内差分ハイライト）", systemImage: "text.alignleft")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                Text("\(leftMeta.badge) → \(rightMeta.badge)")
                    .font(KataruTypography.monoMetric(size: 10.5))
                    .foregroundStyle(palette.inkTertiary)
            }

            if diff.isIdentical {
                Text("選択中の2つの原稿は同じ内容です。別の比較元（例：自分の初稿 や お手本平易解説）を選ぶと推敲の変化が表示されます。")
                    .font(.system(size: 13))
                    .foregroundStyle(palette.inkSecondary)
                    .padding(KataruSpacing.sm)
                    .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.sm)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(diff.operations) { op in
                        diffOperationRow(op)
                    }
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    @ViewBuilder
    private func diffOperationRow(_ op: JapaneseDiffOperation) -> some View {
        switch op.kind {
        case .unchanged:
            Text(op.newSentence)
                .font(KataruTypography.bodyJapanese(baseSize: 13.5))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(5)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, alignment: .leading)

        case .deleted:
            HStack(alignment: .top, spacing: 6) {
                Text("削除")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(palette.crimson)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(palette.crimsonSoft))
                    .padding(.top, 2)
                Text(op.oldSentence)
                    .font(KataruTypography.bodyJapanese(baseSize: 13.5))
                    .strikethrough(true, color: palette.crimson)
                    .foregroundStyle(palette.crimson)
                    .lineSpacing(5)
            }
            .padding(9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                    .fill(palette.crimsonSoft.opacity(0.65))
            )

        case .inserted:
            HStack(alignment: .top, spacing: 6) {
                Text("加筆")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(palette.evergreen)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(palette.evergreenSoft))
                    .padding(.top, 2)
                Text(op.newSentence)
                    .font(KataruTypography.bodyJapanese(baseSize: 13.5))
                    .foregroundStyle(palette.inkPrimary)
                    .lineSpacing(5)
            }
            .padding(9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                    .fill(palette.evergreenSoft.opacity(0.75))
            )

        case .modified:
            VStack(alignment: .leading, spacing: 4) {
                Text("言い換え・推敲")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(palette.indigo)
                Text(buildInlineDiffAttributedString(spans: op.inlineSpans))
                    .font(KataruTypography.bodyJapanese(baseSize: 13.5))
                    .lineSpacing(6)
            }
            .padding(9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                    .fill(palette.sunken)
                    .overlay(
                        RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                            .strokeBorder(palette.indigo.opacity(0.28), lineWidth: 0.9)
                    )
            )
        }
    }

    private func buildInlineDiffAttributedString(spans: [JapaneseDiffInlineSpan]) -> AttributedString {
        var result = AttributedString()
        for span in spans {
            var seg = AttributedString(span.text)
            switch span.kind {
            case .unchanged:
                seg.foregroundColor = palette.inkPrimary
            case .removed:
                seg.foregroundColor = palette.crimson
                seg.backgroundColor = palette.crimsonSoft
                seg.strikethroughStyle = Text.LineStyle(pattern: .solid, color: palette.crimson)
            case .added:
                seg.foregroundColor = palette.evergreen
                seg.backgroundColor = palette.evergreenSoft
                seg.underlineStyle = Text.LineStyle(pattern: .solid, color: palette.evergreen.opacity(0.6))
            }
            result.append(seg)
        }
        return result
    }

    private func modelPlainDraftCard(concept: ConceptUnit) -> some View {
        let modelText = RevisionSourceSlot.modelPlainDraft.resolveText(for: concept, liveDraft: controller.draftBuffer).text

        return VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            Button {
                withAnimation(KataruMotion.gentleEase) {
                    showModelArticleExpanded.toggle()
                }
            } label: {
                HStack {
                    Label("お手本平易解説（L3到達リファレンス）", systemImage: "sparkles.rectangle.stack")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.indigo)
                    Spacer()
                    Image(systemName: showModelArticleExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.inkTertiary)
                }
            }
            .buttonStyle(.plain)

            if showModelArticleExpanded {
                KataruMarkdownArticleView(
                    markdown: modelText,
                    showRuby: workspace.profile.showRubyAnnotations,
                    baseFontSize: 14.5
                )
                .padding(KataruSpacing.sm)
                .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.xs)
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func availableSlots(for concept: ConceptUnit) -> [RevisionSourceSlot] {
        var slots: [RevisionSourceSlot] = [.earliestDraft]
        for rev in concept.revisions.sorted(by: { $0.versionNumber < $1.versionNumber }) {
            slots.append(.savedRevision(rev))
        }
        slots.append(.currentDraft)
        slots.append(.modelPlainDraft)
        return slots
    }

    private func resolveEvolutionCardPair(for concept: ConceptUnit) -> (initial: DraftRevision, refined: DraftRevision)? {
        let sorted = concept.revisions.sorted { $0.versionNumber < $1.versionNumber }
        let report = workspace.activeReport ?? concept.lastReport
        let currentRevision = DraftRevision(
            versionNumber: max(2, (sorted.last?.versionNumber ?? 1) + 1),
            content: controller.draftBuffer.isEmpty ? concept.markdownDraft : controller.draftBuffer,
            audience: concept.targetAudience,
            jargonCount: report?.jargonSuggestions.count ?? 0,
            readabilityScore: report?.overallFeynmanScore ?? controller.liveReadability.plainJapaneseScore
        )
        if let first = sorted.first {
            return (first, currentRevision)
        }
        return nil
    }
}

/// 【职责说明】：点击顶部 L0–L3 印章后弹出的掌握度判定阶梯与当前达标详情说明页。
/// 【设计模式】：详情弹窗视图 (Rubric Sheet)。
/// 【设计原则】：遵循单一职责原则(SRP)与日语教学透明性原则。
public struct MasteryRubricDetailSheet: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let concept: ConceptUnit
    private let report: GapDiagnosticReport?

    /// 初始化掌握度 Rubric 详情弹窗。
    ///
    /// 【业务意图】：清楚解释为什么目前处于 L1 或 L2，以及升至 L3 自由自在所需补齐的具体条件。
    /// 【边界条件】：无外部修改权限，纯粹透明呈现教学标尺。
    /// 【副作用说明】：纯视图渲染。
    public init(concept: ConceptUnit, report: GapDiagnosticReport?) {
        self.concept = concept
        self.report = report
    }

    public var body: some View {
        let resolvedMastery = report?.recommendedMastery ?? concept.masteryLevel
        ScrollView {
            VStack(alignment: .leading, spacing: KataruSpacing.md) {
                HStack {
                    Text("習得度ルブリック（L0〜L3）")
                        .font(KataruTypography.editorialTitle(scale: 0.88))
                        .foregroundStyle(palette.inkPrimary)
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

                HStack {
                    Spacer()
                    MasteryStampView(mastery: resolvedMastery, style: .sealMedallion, showDescriptionHint: true)
                    Spacer()
                }

                MasteryLadderProgressView(currentMastery: resolvedMastery)

                if concept.masteryLevel != resolvedMastery {
                    MasteryTransitionBadge(from: concept.masteryLevel, to: resolvedMastery)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("L3「自由自在」への達成要件")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.vermilion)
                    Text("1. 未置換の専門用語がゼロであること\n2. 因果チェックポイントと接続語による因果閉環が成立していること\n3. 例外条件・反例（境界）を明記し、20秒以上の口述テストを通過すること")
                        .font(.system(size: 13))
                        .foregroundStyle(palette.inkSecondary)
                        .lineSpacing(5)
                }
                .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
            }
            .padding(KataruSpacing.md)
        }
        .washiCanvasBackground(showPaperGrain: true, grainSeed: 108, grainIntensity: 0.7)
    }
}

/// 【职责说明】：在執筆工房中直接录入新原典抜粋（S1 ハイライト）的模态表单弹窗。
/// 【设计模式】：表单弹窗视图 (Modal Composer Sheet)。
/// 【设计原则】：遵循单一职责原则(SRP)与禁止默认系统灰底 `Form` 规范。
public struct AddSourceExcerptSheet: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let workspace: KataruWorkspaceViewModel
    @Bindable private var controller: FeynmanStudioSessionController

    /// 初始化原典抜粋新增弹窗。
    ///
    /// 【业务意图】：方便在執筆工房现场补全文献标题、章节页码、高亮类别与原句摘录。
    /// 【边界条件】：未填引文时禁止提交并给出自然日语提醒。
    /// 【副作用说明】：写入 `SourceExcerpt` 并同步状态机快照。
    public init(
        workspace: KataruWorkspaceViewModel,
        controller: FeynmanStudioSessionController
    ) {
        self.workspace = workspace
        self.controller = controller
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KataruSpacing.md) {
                HStack {
                    Text("原典ハイライトを抜粋追加")
                        .font(KataruTypography.editorialTitle(scale: 0.88))
                        .foregroundStyle(palette.inkPrimary)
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

                VStack(alignment: .leading, spacing: 6) {
                    Text("出典資料・書籍名")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.inkSecondary)
                    TextField("例：基本情報・応用情報テキスト／民法総則", text: $controller.newExcerptSourceTitle)
                        .font(.system(size: 14))
                        .foregroundStyle(palette.inkPrimary)
                        .padding(10)
                        .sunkenWell(cornerRadius: KataruRadius.well, padding: 0)
                }

                HStack(spacing: KataruSpacing.sm) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("章・項目名")
                            .font(KataruTypography.sectionLabel())
                            .foregroundStyle(palette.inkSecondary)
                        TextField("例：第4章・条文", text: $controller.newExcerptChapter)
                            .font(.system(size: 14))
                            .foregroundStyle(palette.inkPrimary)
                            .padding(10)
                            .sunkenWell(cornerRadius: KataruRadius.well, padding: 0)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("ページ")
                            .font(KataruTypography.sectionLabel())
                            .foregroundStyle(palette.inkSecondary)
                        TextField("1", text: $controller.newExcerptPage)
                            .keyboardType(.numberPad)
                            .font(KataruTypography.monoMetric(size: 14))
                            .foregroundStyle(palette.inkPrimary)
                            .padding(10)
                            .frame(width: 84)
                            .sunkenWell(cornerRadius: KataruRadius.well, padding: 0)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("抜粋の種類（色分けラベル）")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.inkSecondary)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(EdgeRelationType.allCases) { kind in
                                let isChosen = (controller.newExcerptCategory == kind)
                                let tone = palette.color(for: kind)
                                Button {
                                    controller.newExcerptCategory = kind
                                } label: {
                                    Text(kind.japaneseLabel)
                                        .font(.system(size: 11.5, weight: isChosen ? .bold : .medium))
                                        .foregroundStyle(isChosen ? palette.onAccentInk : palette.inkSecondary)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(
                                            Capsule().fill(isChosen ? tone : palette.sunken)
                                        )
                                }
                                .buttonStyle(TactilePressButtonStyle())
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("抜粋した一節（そのまま引用）")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.inkSecondary)
                    TextEditor(text: $controller.newExcerptQuote)
                        .font(KataruTypography.bodyJapanese(baseSize: 14.5))
                        .foregroundStyle(palette.inkPrimary)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 110)
                        .padding(8)
                        .sunkenWell(cornerRadius: KataruRadius.well, padding: 0)
                }

                Button {
                    controller.submitNewSourceExcerpt(workspace: workspace)
                } label: {
                    Text("この抜粋を概念カードへ保存")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(palette.onAccentInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: KataruRadius.well).fill(palette.vermilion))
                }
                .buttonStyle(TactilePressButtonStyle())
            }
            .padding(KataruSpacing.md)
        }
        .washiCanvasBackground(showPaperGrain: true, grainSeed: 404, grainIntensity: 0.7)
    }
}
