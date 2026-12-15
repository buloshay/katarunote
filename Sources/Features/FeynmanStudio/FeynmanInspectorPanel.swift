import SwiftUI

/// 【职责说明】：费曼闭环检视面板（集成三眼指标、因果检查点、境界反例填报、Ethan Mollick T0–T3 苏格拉底对话教练、比喻工坊与导出中心）。
/// 【设计模式】：复合检视容器 (Composite Inspector Panel)，支持独立持有或外部注入会话控制器。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP)与依赖倒置原则(DIP)，可供 `FeynmanStudioView` 与 iPad 三栏工作台直接复用。
public struct FeynmanInspectorPanel: View {
    @Environment(\.kataruPalette) private var palette
    private let workspace: KataruWorkspaceViewModel
    private let externalController: FeynmanStudioSessionController?
    private let showSectionFilterBar: Bool
    private let onRequestOpenOralStudio: (() -> Void)?

    @State private var fallbackController = FeynmanStudioSessionController()

    /// 使用外部共享会话控制器初始化闭环检视面板（适用于 `FeynmanStudioView` 双栏联动）。
    ///
    /// 【业务意图】：与主编辑器共用同一个防抖缓冲与弹出窗口状态，避免多处状态割裂。
    /// 【边界条件】：允许关闭顶部分类胶囊栏以便在长列表场景直接展开。
    /// 【副作用说明】：纯视图构造。
    public init(
        workspace: KataruWorkspaceViewModel,
        controller: FeynmanStudioSessionController,
        showSectionFilterBar: Bool = true,
        onRequestOpenOralStudio: (() -> Void)? = nil
    ) {
        self.workspace = workspace
        self.externalController = controller
        self.showSectionFilterBar = showSectionFilterBar
        self.onRequestOpenOralStudio = onRequestOpenOralStudio
    }

    /// 独立便捷初始化器（供 iPad 三栏工作台等外部容器直接挂载）。
    ///
    /// 【业务意图】：调用方仅需传入 `KataruWorkspaceViewModel` 即可直接嵌入完整的三眼、苏格拉底与比喻闭环面板。
    /// 【边界条件】：内部自动维护局部控制器并与 `workspace.activeConcept` 实时同步。
    /// 【副作用说明】：纯视图构造。
    public init(
        workspace: KataruWorkspaceViewModel,
        showSectionFilterBar: Bool = true,
        onRequestOpenOralStudio: (() -> Void)? = nil
    ) {
        self.workspace = workspace
        self.externalController = nil
        self.showSectionFilterBar = showSectionFilterBar
        self.onRequestOpenOralStudio = onRequestOpenOralStudio
    }

    private var activeController: FeynmanStudioSessionController {
        externalController ?? fallbackController
    }

    public var body: some View {
        let controller = activeController
        let concept = workspace.activeConcept
        let report = workspace.activeReport ?? concept?.lastReport

        VStack(alignment: .leading, spacing: KataruSpacing.md) {
            if showSectionFilterBar {
                inspectorFilterRibbon(controller: controller)
            }

            if let concept {
                if controller.inspectorTab == .all || controller.inspectorTab == .diagnostic {
                    diagnosticMetricsSection(concept: concept, report: report, controller: controller)
                }

                if controller.inspectorTab == .all || controller.inspectorTab == .coaching {
                    socraticCoachSection(concept: concept, report: report, controller: controller)
                    analogyWorkshopSection(concept: concept, controller: controller)
                }

                if controller.inspectorTab == .all || controller.inspectorTab == .boundaryAndExport {
                    boundaryChallengeAndEditorSection(concept: concept, controller: controller)
                    exportActionSection(concept: concept, controller: controller)
                }
            } else {
                SumiEmptyStateIllustration(
                    kind: .emptyLibrary,
                    title: "概念がまだ選択されていません",
                    subtitle: "書斎または左側のリストから概念カードを選ぶと、ここに三眼診断と対話コーチが表示されます。"
                )
            }
        }
        .onAppear {
            if externalController == nil {
                fallbackController.syncWithActiveConcept(workspace.activeConcept, workspace: workspace)
            }
        }
        .onChange(of: workspace.activeConcept?.id) { _, _ in
            if externalController == nil {
                fallbackController.syncWithActiveConcept(workspace.activeConcept, workspace: workspace, force: true)
            }
        }
        .sheet(isPresented: Bindable(controller).isAnalogyWorkshopPresented) {
            AnalogyWorkshopSheet(workspace: workspace, controller: controller)
                .presentationDetents([.large])
        }
        .sheet(isPresented: Bindable(controller).isExportSheetPresented) {
            DocumentExportPreviewSheet(workspace: workspace, controller: controller)
                .presentationDetents([.large])
        }
    }

    private func inspectorFilterRibbon(controller: FeynmanStudioSessionController) -> some View {
        KataruSegmentedControl(
            options: InspectorSectionTab.allCases,
            selection: Bindable(controller).inspectorTab,
            titleProvider: { $0.japaneseTitle },
            iconProvider: { $0.symbolName },
            accentTone: .vermilion,
            onChanged: { _ in
                workspace.container.haptics.triggerSoftSelection()
            }
        )
    }

    // MARK: - 1. 三眼雷达 + 可读性标尺 + 因果检查点

    @ViewBuilder
    private func diagnosticMetricsSection(
        concept: ConceptUnit,
        report: GapDiagnosticReport?,
        controller: FeynmanStudioSessionController
    ) -> some View {
        let audience = concept.targetAudience
        let effectiveReadability = report?.readability ?? controller.liveReadability

        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            if let report {
                KataruTripleAxisCard(
                    clarityScore: report.clarityScore * 100.0,
                    causalScore: report.causalClosureScore * 100.0,
                    boundaryScore: report.boundaryCompletenessScore * 100.0,
                    overallScore: report.overallFeynmanScore
                )
            } else {
                KataruTripleAxisCard(
                    clarityScore: controller.liveReadability.plainJapaneseScore,
                    causalScore: 0,
                    boundaryScore: 0,
                    overallScore: controller.liveReadability.plainJapaneseScore * 0.4
                )
            }

            VStack(alignment: .leading, spacing: KataruSpacing.xs) {
                HStack {
                    Label("可読性と構成バランス", systemImage: "ruler")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.inkSecondary)
                    Spacer()
                    Text(audience.japaneseTitle)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.indigo)
                }

                KataruReadabilityGaugeBar(
                    title: "漢字率（ひらがな優位ほど平易）",
                    actualValue: effectiveReadability.kanjiRatio * 100.0,
                    recommendedMax: audience.maxRecommendedKanjiRatio * 100.0,
                    upperScaleBound: 70.0,
                    valueFormatter: { "\(Int($0.rounded()))%" }
                )

                KataruReadabilityGaugeBar(
                    title: "平均文長（1文の短さ）",
                    actualValue: effectiveReadability.averageSentenceLength,
                    recommendedMax: Double(audience.maxRecommendedSentenceLength),
                    upperScaleBound: 110.0,
                    valueFormatter: { "\(Int($0.rounded()))文字" }
                )
            }
            .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)

            if !concept.checkpoints.isEmpty {
                VStack(alignment: .leading, spacing: KataruSpacing.xs) {
                    CausalCheckpointChecklistCard(
                        checkpoints: concept.checkpoints,
                        satisfiedIds: Set(report?.satisfiedCheckpointIds ?? []),
                        onToggleCheckpoint: { checkpoint in
                            controller.insertCheckpointScaffold(checkpoint, workspace: workspace)
                        }
                    )

                    if let firstUnsatisfied = concept.checkpoints.first(where: { cp in
                        !(cp.isSatisfied || (report?.satisfiedCheckpointIds.contains(cp.id) ?? false))
                    }) {
                        let cleanCpTitle = firstUnsatisfied.title.trimmingCharacters(in: .whitespacesAndNewlines)
                        let formattedCpTitle = cleanCpTitle.hasPrefix("「") ? cleanCpTitle : "「\(cleanCpTitle)」"
                        Button {
                            controller.insertCheckpointScaffold(firstUnsatisfied, workspace: workspace)
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "plus.bubble.fill")
                                    .font(.system(size: 11.5))
                                Text("未達の\(formattedCpTitle)の書き出しを素描へ追加")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer()
                            }
                            .foregroundStyle(palette.indigo)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                    .fill(palette.indigoSoft)
                            )
                        }
                        .buttonStyle(TactilePressButtonStyle())
                    }
                }
            }
        }
    }

    // MARK: - 2. Ethan Mollick T0–T3 苏格拉底追问与即时释惑区

    private func socraticCoachSection(
        concept: ConceptUnit,
        report: GapDiagnosticReport?,
        controller: FeynmanStudioSessionController
    ) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Label("ソクラテス段階コーチ（T0〜T3）", systemImage: "bubble.left.and.exclamationmark.bubble.right.fill")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.vermilion)
                Spacer()
                if let focused = controller.focusedGapContext {
                    Text(focused.category.japaneseTitle)
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(palette.color(for: focused.category))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(palette.color(for: focused.category).opacity(0.14)))
                }
            }

            // T0 ~ T3 阶梯切换胶囊条（自适应单行防裁切）
            HStack(spacing: 5) {
                ForEach(ScaffoldingTier.allCases) { tier in
                    let isActive = (workspace.currentScaffoldingTier == tier)
                    Button {
                        controller.switchSocraticTier(to: tier, workspace: workspace)
                    } label: {
                        Text(compactSocraticChipTitle(for: tier))
                            .font(.system(size: 11, weight: isActive ? .bold : .medium))
                            .foregroundStyle(isActive ? palette.onAccentInk : palette.inkSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5.5)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(isActive ? palette.indigo : palette.sunken)
                                    .overlay(
                                        Capsule(style: .continuous)
                                            .strokeBorder(isActive ? palette.indigo : palette.hairline, lineWidth: 0.8)
                                    )
                            )
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }
            }

            if let prompt = workspace.currentPrompt {
                SocraticScaffoldingCoachCard(
                    prompt: prompt,
                    hasNextTier: workspace.currentScaffoldingTier < .t3Reductio,
                    showRuby: workspace.profile.showRubyAnnotations,
                    onSelectBinaryChoice: { chosen in
                        workspace.submitSocraticAnswer(chosen)
                    },
                    onEscalateTier: {
                        if let next = ScaffoldingTier(rawValue: workspace.currentScaffoldingTier.rawValue + 1) {
                            controller.switchSocraticTier(to: next, workspace: workspace)
                        }
                    },
                    onSubmitVerification: { verificationText in
                        workspace.submitSocraticAnswer(verificationText)
                    }
                )

                // 直接作答输入框 + 「わからない・答えと仕組みを見る」即时释惑按钮
                VStack(alignment: .leading, spacing: KataruSpacing.xs) {
                    Text("自分の言葉で答えてみる")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(palette.inkSecondary)

                    TextField("例：なぜなら、〇〇の働きがあるからです…", text: Bindable(controller).socraticReplyBuffer, axis: .vertical)
                        .lineLimit(2...4)
                        .font(.system(size: 13.5))
                        .foregroundStyle(palette.inkPrimary)
                        .padding(10)
                        .sunkenWell(cornerRadius: KataruRadius.well, padding: 0)

                    HStack(spacing: KataruSpacing.xs) {
                        Button {
                            workspace.requestInstantSocraticReveal()
                            workspace.container.haptics.triggerSoftSelection()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "lifepreserver.fill")
                                    .font(.system(size: 11.5))
                                Text("わからない・答えと仕組みを見る")
                                    .font(.system(size: 11.5, weight: .bold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                            }
                            .foregroundStyle(palette.indigo)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                    .fill(palette.indigoSoft)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                            .strokeBorder(palette.indigo.opacity(0.35), lineWidth: 0.9)
                                    )
                            )
                        }
                        .buttonStyle(TactilePressButtonStyle())

                        Spacer(minLength: 4)

                        Button {
                            controller.submitSocraticReply(workspace: workspace)
                        } label: {
                            HStack(spacing: 4) {
                                Text("回答を送信")
                                    .font(.system(size: 12, weight: .bold))
                                Image(systemName: "paperplane.fill")
                                    .font(.system(size: 11))
                            }
                            .foregroundStyle(palette.onAccentInk)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                    .fill(palette.vermilion)
                            )
                        }
                        .buttonStyle(TactilePressButtonStyle())
                    }
                }
                .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
            }

            if !workspace.socraticTurns.isEmpty {
                socraticDialogueHistoryCard
            }
        }
    }

    private func compactSocraticChipTitle(for tier: ScaffoldingTier) -> String {
        switch tier {
        case .t0Initial: return "T0 核心"
        case .t1MicroClue: return "T1 比喩"
        case .t2StructureChoice: return "T2 二択"
        case .t3Reductio: return "T3 境界"
        }
    }

    private var socraticDialogueHistoryCard: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            Text("対話の記録（直近\(workspace.socraticTurns.count)往復）")
                .font(KataruTypography.sectionLabel())
                .foregroundStyle(palette.inkSecondary)

            ForEach(workspace.socraticTurns.reversed()) { turn in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        SocraticTierBadgeView(tier: turn.prompt.tier)
                        Spacer()
                        if turn.didRequestInstantReveal {
                            Text("即時解説モード")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(palette.indigo)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(palette.indigoSoft))
                        } else if turn.resolvedMasteryDelta > 0 {
                            Text("理解が前進")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(palette.evergreen)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(palette.evergreenSoft))
                        }
                    }

                    Text("あなた：\(turn.userResponse)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.inkPrimary)

                    RubyJapaneseTextView(
                        turn.coachEvaluation,
                        showRuby: workspace.profile.showRubyAnnotations,
                        fontSize: 12.5,
                        baseWeight: .regular,
                        textColor: palette.inkSecondary,
                        lineSpacing: 5
                    )
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                            .fill(palette.sunken)
                    )
                }
                .padding(KataruSpacing.xs)
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .fill(palette.surfaceElevated)
                        .overlay(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .strokeBorder(palette.hairline, lineWidth: 0.9)
                        )
                )
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
    }

    // MARK: - 3. 比喻卡工坊 (Analogy Lab)

    private func analogyWorkshopSection(
        concept: ConceptUnit,
        controller: FeynmanStudioSessionController
    ) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack {
                Label("比喩ラボ（日常のものへ翻訳）", systemImage: "arrow.triangle.branch")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.indigo)
                Spacer()
                Button {
                    controller.openAnalogyWorkshop(for: concept, workspace: workspace)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 12))
                        Text("新しい比喩を作る")
                            .font(.system(size: 11.5, weight: .bold))
                    }
                    .foregroundStyle(palette.onAccentInk)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(palette.indigo))
                }
                .buttonStyle(TactilePressButtonStyle())
            }

            if concept.analogies.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("まだ比喩カードがありません。")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.inkPrimary)
                    Text("専門概念を台所・交通・郵便など身近なモノの構造に写像し、さらに「どこから先はその例えが壊れるか」まで言語化すると記憶が定着します。")
                        .font(.system(size: 12))
                        .foregroundStyle(palette.inkSecondary)
                        .lineSpacing(4)
                }
                .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
            } else {
                ForEach(concept.analogies) { analogy in
                    AnalogyBridgeComparisonCard(
                        analogy: analogy,
                        showRuby: workspace.profile.showRubyAnnotations
                    )
                }
            }
        }
    }

    // MARK: - 4. 极限条件与反例填报保存 + 导出卡片

    private func boundaryChallengeAndEditorSection(
        concept: ConceptUnit,
        controller: FeynmanStudioSessionController
    ) -> some View {
        let hints = DisciplineScaffoldCatalog.boundaryPromptChips(for: concept.discipline)

        return VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            BoundaryCounterexampleChallengeCard(
                discipline: concept.discipline,
                coreThesis: concept.coreThesis.isEmpty ? concept.title : concept.coreThesis,
                boundaryCounterexample: controller.boundaryBuffer.isEmpty
                    ? (concept.boundaryCounterexample.isEmpty ? "まだ例外・極端条件が記録されていません。下の欄から入力して保存してみましょう。" : concept.boundaryCounterexample)
                    : controller.boundaryBuffer,
                showRuby: workspace.profile.showRubyAnnotations,
                onConfirmMastered: onRequestOpenOralStudio
            )

            VStack(alignment: .leading, spacing: KataruSpacing.xs) {
                HStack {
                    Label("例外・壊れる境界を記録・編集（L3要件）", systemImage: "exclamationmark.shield.fill")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.vermilion)
                    Spacer()
                }

                Text("「ただし〇〇という極端条件になると、この仕組みは成り立たなくなる」という反例を書き留めましょう。")
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.inkSecondary)

                TextEditor(text: Bindable(controller).boundaryBuffer)
                    .font(KataruTypography.bodyJapanese(baseSize: 13.5))
                    .foregroundStyle(palette.inkPrimary)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 84, maxHeight: 140)
                    .padding(8)
                    .sunkenWell(cornerRadius: KataruRadius.well, padding: 0)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(hints, id: \.self) { hint in
                            Button {
                                if controller.boundaryBuffer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    controller.boundaryBuffer = hint
                                } else {
                                    controller.boundaryBuffer += "\n" + hint
                                }
                                workspace.container.haptics.triggerSoftSelection()
                            } label: {
                                Text("ヒント挿入: \(String(hint.prefix(16)))…")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(palette.vermilion)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(palette.vermilionSoft))
                            }
                            .buttonStyle(TactilePressButtonStyle())
                        }
                    }
                }

                HStack {
                    Spacer()
                    Button {
                        controller.saveBoundaryCounterexample(workspace: workspace)
                    } label: {
                        Label("境界・反例を保存", systemImage: "checkmark.shield.fill")
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundStyle(palette.onAccentInk)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(palette.vermilion))
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }
            }
            .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
        }
    }

    private func exportActionSection(
        concept: ConceptUnit,
        controller: FeynmanStudioSessionController
    ) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Label("ノート出力・外部連携", systemImage: "doc.richtext")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.indigo)
                    Text("Markdown・和紙/墨黒HTML・PDF成績票・Anki単語束へ一括変換")
                        .font(.system(size: 11.5))
                        .foregroundStyle(palette.inkSecondary)
                }
                Spacer()
                Button {
                    controller.openExportPreview(workspace: workspace)
                } label: {
                    Text("書き出し")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(palette.onAccentInk)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(palette.indigo))
                }
                .buttonStyle(TactilePressButtonStyle())
            }

            HStack(spacing: 6) {
                ForEach([DocumentExportFormat.markdown, .pdfStudySheet, .htmlLight, .ankiTSV]) { fmt in
                    Button {
                        controller.selectedExportFormat = fmt
                        controller.openExportPreview(workspace: workspace)
                    } label: {
                        Text(shortFormatLabel(fmt))
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(palette.inkSecondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .frame(maxWidth: .infinity)
                            .background(
                                RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                                    .fill(palette.sunken)
                            )
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
    }

    private func shortFormatLabel(_ format: DocumentExportFormat) -> String {
        switch format {
        case .markdown: return "Markdown"
        case .htmlLight: return "和紙HTML"
        case .htmlDark: return "墨黒HTML"
        case .pdfStudySheet: return "PDF"
        case .ankiTSV: return "Anki TSV"
        case .jsonArchive: return "JSON"
        }
    }
}

/// 【职责说明】：比喻卡工坊创建弹窗（提供日常事物・因果结构一致・失效边界三栏录入与实时 `AnalogyQualityEvaluator` 三维评分试算）。
/// 【设计模式】：工坊弹窗视图 (Interactive Workshop Modal)。
/// 【设计原则】：遵循单一职责原则(SRP)与即时反馈教学心理学原则。
public struct AnalogyWorkshopSheet: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let workspace: KataruWorkspaceViewModel
    @Bindable private var controller: FeynmanStudioSessionController

    /// 初始化比喻工坊创建弹窗。
    ///
    /// 【业务意图】：引导学生从“日常熟悉具象事物”出发搭建精确同构类比，并自觉补充比喻失效边界防止误解。
    /// 【边界条件】：实时评估结果安全钳位到 `0% ~ 100%`；空字段不崩溃。
    /// 【副作用说明】：保存后调用 `workspace.addAnalogyCard` 写入数据库。
    public init(
        workspace: KataruWorkspaceViewModel,
        controller: FeynmanStudioSessionController
    ) {
        self.workspace = workspace
        self.controller = controller
    }

    public var body: some View {
        let concept = workspace.activeConcept
        let eval = controller.analogyPreviewEvaluation

        ScrollView {
            VStack(alignment: .leading, spacing: KataruSpacing.md) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("比喩ラボ・構造アナロジー工房")
                            .font(KataruTypography.editorialTitle(scale: 0.88))
                            .foregroundStyle(palette.inkPrimary)
                        if let concept {
                            Text("対象概念：\(concept.title)")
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

                Button {
                    controller.fillStarterAnalogyTemplate(workspace: workspace)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "wand.and.stars")
                            .font(.system(size: 12))
                        Text("ヒントとなる出発テンプレートを読み込む")
                            .font(.system(size: 12, weight: .bold))
                        Spacer()
                    }
                    .foregroundStyle(palette.indigo)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .fill(palette.indigoSoft)
                    )
                }
                .buttonStyle(TactilePressButtonStyle())

                analogyInputBlock(
                    title: "① 身近なたとえ（源ドメイン）",
                    subtitle: "専門語を使わず、台所・交通・学校など誰でも映像が浮かぶモノを選びます",
                    placeholder: "例：南京錠と専用の合鍵／高速道路の料金所と合流車線",
                    text: $controller.analogySourceBuffer,
                    isMultiline: false,
                    concept: concept
                )

                analogyInputBlock(
                    title: "② 構造の一致点（なぜ同じ仕組みと言えるのか）",
                    subtitle: "「どの部品が何に対応し、なぜその問題を防げるのか」を繋いで書きます",
                    placeholder: "例：南京錠は誰でも閉じられるが、開ける鍵を持つ本人だけが中身を取り出せる点が同じです。",
                    text: $controller.analogyMappingBuffer,
                    isMultiline: true,
                    concept: concept
                )

                analogyInputBlock(
                    title: "③ たとえが壊れる境界（現実との違い・限界）",
                    subtitle: "安易な例えで誤解しないよう、「ここから先は当てはまらない」線を引きます",
                    placeholder: "例：ただし現実の暗号では、誰がその南京錠を配ったかという本人確認までは錠前だけでは保証できません。",
                    text: $controller.analogyBoundaryBuffer,
                    isMultiline: true,
                    concept: concept
                )

                if let eval {
                    liveEvaluationCard(eval)
                }

                Button {
                    controller.commitNewAnalogyCard(workspace: workspace)
                } label: {
                    Text("比喩カードを保存して定着させる")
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
        .washiCanvasBackground(showPaperGrain: true, grainSeed: 604, grainIntensity: 0.7)
    }

    @ViewBuilder
    private func analogyInputBlock(
        title: String,
        subtitle: String,
        placeholder: String,
        text: Binding<String>,
        isMultiline: Bool,
        concept: ConceptUnit?
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(KataruTypography.sectionLabel())
                .foregroundStyle(palette.inkPrimary)
            Text(subtitle)
                .font(.system(size: 11.5))
                .foregroundStyle(palette.inkSecondary)

            if isMultiline {
                TextEditor(text: text)
                    .font(KataruTypography.bodyJapanese(baseSize: 13.5))
                    .foregroundStyle(palette.inkPrimary)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 74)
                    .padding(8)
                    .sunkenWell(cornerRadius: KataruRadius.well, padding: 0)
                    .onChange(of: text.wrappedValue) { _, _ in
                        controller.recomputeAnalogyPreview(for: concept, workspace: workspace)
                    }
            } else {
                TextField(placeholder, text: text)
                    .font(.system(size: 14))
                    .foregroundStyle(palette.inkPrimary)
                    .padding(10)
                    .sunkenWell(cornerRadius: KataruRadius.well, padding: 0)
                    .onChange(of: text.wrappedValue) { _, _ in
                        controller.recomputeAnalogyPreview(for: concept, workspace: workspace)
                    }
            }
        }
    }

    private func liveEvaluationCard(_ eval: AnalogyEvaluationResult) -> some View {
        let pct = Int((eval.resonanceScore * 100.0).rounded())
        return VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack {
                Label("リアルタイム構造共鳴診断", systemImage: "waveform.path.ecg")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.indigo)
                Spacer()
                Text("\(eval.strengthLabel) \(pct)%")
                    .font(KataruTypography.monoMetric(size: 12))
                    .foregroundStyle(pct >= 75 ? palette.evergreen : palette.indigo)
            }

            HStack(spacing: KataruSpacing.sm) {
                miniScoreBar(label: "日常の親しみやすさ", score: eval.sourceEverydaynessScore, color: palette.indigo)
                miniScoreBar(label: "因果の構造一致", score: eval.causalMappingScore, color: palette.evergreen)
                miniScoreBar(label: "破綻境界の明確さ", score: eval.breakingBoundaryScore, color: palette.vermilion)
            }

            Text(eval.coachingFeedback)
                .font(.system(size: 12))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(4)
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
    }

    private func miniScoreBar(label: String, score: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(palette.inkTertiary)
                .lineLimit(1)
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(palette.sunken)
                    Capsule().fill(color)
                        .frame(width: max(4, proxy.size.width * min(1.0, max(0.0, score))))
                }
            }
            .frame(height: 5)
            Text("\(Int((score * 100).rounded()))%")
                .font(KataruTypography.monoMetric(size: 10.5))
                .foregroundStyle(palette.inkPrimary)
        }
        .frame(maxWidth: .infinity)
    }
}
