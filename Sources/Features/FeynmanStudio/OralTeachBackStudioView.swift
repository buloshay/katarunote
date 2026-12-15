import SwiftUI

/// 【职责说明】：KataruNote「60秒口述講義スタジオ」主视图，融合白纸电梯讲演 4 段节拍器、实时声波采集、日语摩尔语速仪表与口癖诊断时间轴。
/// 【设计模式】：复合演播室视图容器 (Studio Presentation Shell)，兼容真机语音识别与模拟器安全降级模式。
/// 【设计原则】：遵循单一职责原则(SRP)、里氏替换原则(LSP)、迪米特法则(LoD)与双模式和纸美学规范。
public struct OralTeachBackStudioView: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let workspace: KataruWorkspaceViewModel

    @State private var controller = OralStudioSessionController()
    @State private var showTranscriptInputPanel: Bool = true
    @State private var showCoreThesisHint: Bool = false
    @State private var toastDismissTask: Task<Void, Never>?

    /// 初始化 60 秒白纸口述讲义工作室视图。
    ///
    /// 【业务意图】：接收工作区门面状态容器，驱动概念切换、60 秒定时采样、离线文稿解析与 L3 口述达人印章授与。
    /// 【边界条件】：在无麦克风硬件的无头模拟器或无权限环境下自动提示并无缝运行安全声学模拟模式，绝不阻塞交互。
    /// 【副作用说明】：页面销毁时自动停止采样协程以释放硬件与定时器资源。
    public init(workspace: KataruWorkspaceViewModel) {
        self.workspace = workspace
    }

    public var body: some View {
        GeometryReader { proxy in
            let isWideLayout = (horizontalSizeClass == .regular && proxy.size.width >= 900)

            ZStack(alignment: .top) {
                if let concept = workspace.activeConcept {
                    if isWideLayout {
                        iPadWideOralStudio(concept: concept)
                    } else {
                        iPhoneCompactOralStudio(concept: concept)
                    }
                } else {
                    emptyConceptStandby
                }

                if let toast = workspace.toastMessage, !toast.isEmpty {
                    floatingToastBanner(message: toast)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .zIndex(20)
                }
            }
            .washiCanvasBackground(showPaperGrain: true, grainSeed: 309, grainIntensity: 0.85)
        }
        .task(id: workspace.activeConcept?.id) {
            await controller.prepare(for: workspace.activeConcept, workspace: workspace)
        }
        .onDisappear {
            controller.teardown()
        }
        .onChange(of: workspace.toastMessage) { _, newValue in
            scheduleToastAutoDismiss(newValue)
        }
    }

    // MARK: - iPad 横屏双栏演播室

    private func iPadWideOralStudio(concept: ConceptUnit) -> some View {
        HStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: KataruSpacing.md) {
                    oralStudioHeader(concept: concept)

                    countdownAndWaveformDeck(concept: concept)

                    ElevatorPitchBeatTrackView(
                        snapshot: controller.pacingSnapshot,
                        concept: concept,
                        isBlankSheetMode: controller.isBlankSheetChallengeMode,
                        showRuby: workspace.profile.showRubyAnnotations
                    )

                    transcriptTuningCard(concept: concept)
                }
                .padding(KataruSpacing.lg)
                .padding(.bottom, 32)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Rectangle()
                .fill(palette.hairline)
                .frame(width: 1)
                .ignoresSafeArea(.container, edges: .vertical)

            ScrollView {
                VStack(alignment: .leading, spacing: KataruSpacing.md) {
                    postSessionAnalysisColumn(concept: concept)
                }
                .padding(KataruSpacing.lg)
                .padding(.bottom, 32)
            }
            .frame(width: 430)
            .background(palette.surfaceElevated.opacity(0.45))
        }
    }

    // MARK: - iPhone 单栏流式演播室

    private func iPhoneCompactOralStudio(concept: ConceptUnit) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KataruSpacing.md) {
                oralStudioHeader(concept: concept)

                countdownAndWaveformDeck(concept: concept)

                ElevatorPitchBeatTrackView(
                    snapshot: controller.pacingSnapshot,
                    concept: concept,
                    isBlankSheetMode: controller.isBlankSheetChallengeMode,
                    showRuby: workspace.profile.showRubyAnnotations
                )

                transcriptTuningCard(concept: concept)

                WashiKeisenDivider(accentDot: true)

                postSessionAnalysisColumn(concept: concept)
            }
            .padding(.horizontal, KataruSpacing.md)
            .padding(.top, KataruSpacing.sm)
            .padding(.bottom, 112)
        }
    }

    // MARK: - 顶部控制与概念标题条

    private func oralStudioHeader(concept: ConceptUnit) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack(spacing: KataruSpacing.xs) {
                Menu {
                    ForEach(workspace.concepts) { item in
                        Button {
                            workspace.selectConcept(item)
                        } label: {
                            HStack {
                                Text("\(item.masteryLevel.code)｜\(item.title)")
                                if item.id == concept.id {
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
                            .font(.system(size: 11.5, weight: .bold))
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 9.5))
                    }
                    .foregroundStyle(palette.color(for: concept.discipline))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(palette.color(for: concept.discipline).opacity(palette.isDark ? 0.20 : 0.11))
                    )
                }

                Spacer(minLength: 4)

                // 白纸挑战 vs 引导开关
                Button {
                    withAnimation(KataruMotion.snappySpring) {
                        controller.isBlankSheetChallengeMode.toggle()
                    }
                    workspace.container.haptics.triggerSoftSelection()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: controller.isBlankSheetChallengeMode ? "eye.slash.fill" : "text.quote")
                            .font(.system(size: 11, weight: .bold))
                        Text(controller.isBlankSheetChallengeMode ? "白紙チャレンジ（カンペなし）" : "構成ガイド表示")
                            .font(.system(size: 11.5, weight: .bold))
                    }
                    .foregroundStyle(controller.isBlankSheetChallengeMode ? palette.onAccentInk : palette.indigo)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5.5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(controller.isBlankSheetChallengeMode ? palette.vermilion : palette.indigoSoft)
                    )
                }
                .buttonStyle(TactilePressButtonStyle())
            }

            HStack(alignment: .top, spacing: KataruSpacing.sm) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("60秒・白紙口述スタジオ")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(palette.vermilion)

                    RubyJapaneseTextView(
                        concept.rubyTitle.isEmpty ? concept.title : concept.rubyTitle,
                        showRuby: workspace.profile.showRubyAnnotations,
                        fontSize: 20,
                        fontDesign: .serif,
                        baseWeight: .bold,
                        textColor: palette.inkPrimary,
                        lineSpacing: 4
                    )
                }

                Spacer(minLength: 6)

                MasteryStampView(mastery: concept.masteryLevel, style: .cardBadge, showDescriptionHint: false)
            }

            if !controller.isBlankSheetChallengeMode && !concept.coreThesis.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Button {
                        withAnimation(KataruMotion.gentleEase) {
                            showCoreThesisHint.toggle()
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: showCoreThesisHint ? "eye.slash" : "lightbulb")
                                .font(.system(size: 11, weight: .semibold))
                            Text(showCoreThesisHint ? "核心ヒントを隠す" : "定義を見ずに話す（タップで核心ヒント）")
                                .font(.system(size: 11.5, weight: .semibold))
                        }
                        .foregroundStyle(palette.indigo)
                    }
                    .buttonStyle(.plain)

                    if showCoreThesisHint {
                        Text(concept.coreThesis)
                            .font(.system(size: 12))
                            .foregroundStyle(palette.inkSecondary)
                            .lineSpacing(3)
                    }
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    // MARK: - 居中大号计时环 + 实时波形 + 录音控制台

    private func countdownAndWaveformDeck(concept: ConceptUnit) -> some View {
        let displayedSamples: [Double] = {
            if controller.isRecording {
                return controller.liveWaveformBars
            }
            if let latest = controller.latestDetailedReport {
                return latest.session.normalizedWaveformSamples
            }
            return controller.liveWaveformBars
        }()

        let displayedMarkers = controller.isRecording
            ? []
            : (controller.latestDetailedReport?.session.hesitationMarkers ?? [])

        let displayedDuration = controller.isRecording
            ? max(60.0, controller.elapsedSeconds)
            : max(1.0, controller.latestDetailedReport?.session.durationSeconds ?? 60.0)

        return VStack(spacing: KataruSpacing.md) {
            OralCountdownMetronomeRing(
                snapshot: controller.pacingSnapshot,
                isRecording: controller.isRecording,
                liveAmplitude: controller.liveAmplitude,
                availability: controller.engineAvailability
            )
            .frame(maxWidth: .infinity)

            WashiAcousticWaveformCanvas(
                samples: displayedSamples,
                hesitationMarkers: displayedMarkers,
                durationSeconds: displayedDuration,
                playbackProgress: nil
            )

            controlActionRow(concept: concept)
        }
        .sumiCard(elevation: .elevated, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func controlActionRow(concept: ConceptUnit) -> some View {
        HStack(spacing: KataruSpacing.sm) {
            Button {
                controller.resetSession(for: concept, workspace: workspace)
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 12.5, weight: .bold))
                    Text("やり直し")
                        .font(.system(size: 12.5, weight: .semibold))
                }
                .foregroundStyle(palette.inkSecondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .fill(palette.sunken)
                        .overlay(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .strokeBorder(palette.hairline, lineWidth: 0.9)
                        )
                )
            }
            .buttonStyle(TactilePressButtonStyle())

            if controller.isRecording {
                Button {
                    Task {
                        await controller.stopAndAnalyze(for: concept, workspace: workspace)
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "stop.circle.fill")
                            .font(.system(size: 16, weight: .bold))
                        Text("録音を終了してモーラ解析")
                            .font(.system(size: 14, weight: .bold))
                    }
                    .foregroundStyle(palette.onAccentInk)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .fill(palette.evergreen)
                    )
                }
                .buttonStyle(TactilePressButtonStyle())
            } else {
                Button {
                    Task {
                        await controller.startRecording(for: concept, workspace: workspace)
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "mic.fill")
                            .font(.system(size: 15, weight: .bold))
                        Text(controller.isProcessingResult ? "解析中…" : "60秒口述を開始")
                            .font(.system(size: 14, weight: .bold))
                    }
                    .foregroundStyle(palette.onAccentInk)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .fill(palette.vermilion)
                    )
                }
                .buttonStyle(TactilePressButtonStyle())
                .disabled(controller.isProcessingResult)
            }
        }
    }

    // MARK: - 模拟器辅助转写微调与即时离线模拟解析区

    private func transcriptTuningCard(concept: ConceptUnit) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            Button {
                withAnimation(KataruMotion.gentleEase) {
                    showTranscriptInputPanel.toggle()
                }
            } label: {
                HStack {
                    Label("口述文字起こし微調整・シミュレータ手動解析", systemImage: "text.bubble")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.indigo)
                    Spacer()
                    Image(systemName: showTranscriptInputPanel ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11))
                        .foregroundStyle(palette.inkTertiary)
                }
            }
            .buttonStyle(.plain)

            if showTranscriptInputPanel {
                Text("音声入力を使えない静かな場所やシミュレータ環境では、話した通りの口語テキスト（「えーと」等の口癖も含めて可）を入力し、そのままモーラ話速・フィラー・4拍子診断を試せます。")
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.inkSecondary)
                    .lineSpacing(4)

                TextEditor(text: $controller.manualTranscriptDraft)
                    .font(KataruTypography.bodyJapanese(baseSize: 13.5))
                    .foregroundStyle(palette.inkPrimary)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 88, maxHeight: 150)
                    .padding(8)
                    .sunkenWell(cornerRadius: KataruRadius.well, padding: 0)

                HStack(spacing: KataruSpacing.xs) {
                    Button {
                        controller.manualTranscriptDraft = JapaneseMoraPhonologyLexicon.sampleSimulatorTranscript(
                            for: concept.discipline,
                            conceptTitle: concept.title
                        )
                        workspace.container.haptics.triggerSoftSelection()
                    } label: {
                        Text("例文セット")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(palette.indigo)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(RoundedRectangle(cornerRadius: KataruRadius.well).fill(palette.indigoSoft))
                    }
                    .buttonStyle(TactilePressButtonStyle())

                    Spacer(minLength: 4)

                    Button {
                        Task {
                            await controller.runOfflineTextSimulation(
                                for: concept,
                                estimatedSeconds: 42.0,
                                workspace: workspace,
                                saveToHistory: true
                            )
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "waveform.and.magnifyingglass")
                                .font(.system(size: 11.5))
                            Text("テキストから話速・口癖を解析して保存")
                                .font(.system(size: 12, weight: .bold))
                        }
                        .foregroundStyle(palette.onAccentInk)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7.5)
                        .background(RoundedRectangle(cornerRadius: KataruRadius.well).fill(palette.indigo))
                    }
                    .buttonStyle(TactilePressButtonStyle())
                    .disabled(controller.isRecording || controller.isProcessingResult)
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
    }

    // MARK: - 右栏/下方完整声学、语速、口癖与历史时间轴

    @ViewBuilder
    private func postSessionAnalysisColumn(concept: ConceptUnit) -> some View {
        if let detail = controller.latestDetailedReport {
            MoraSpeechRateGaugeCard(report: detail.rateAnalysis)

            OralFillerAndJargonHighlightView(report: detail.rateAnalysis)

            ElevatorPitchPostMortemCard(postMortem: detail.pitchPostMortem)
        } else if let latestSession = concept.oralSessions.first {
            // 尚未在当前窗口录制过时，用最近一次历史录音离线合成实时语速卡保持反馈密度
            let rate = MoraSpeechRateAnalyzer().analyze(
                transcript: latestSession.transcript,
                durationSeconds: latestSession.durationSeconds,
                discipline: concept.discipline
            )
            MoraSpeechRateGaugeCard(report: rate)
            OralFillerAndJargonHighlightView(report: rate)
        }

        OralSessionHistoryTimelineView(
            concept: concept,
            showRuby: workspace.profile.showRubyAnnotations,
            controller: controller,
            workspace: workspace
        )
    }

    private var emptyConceptStandby: some View {
        VStack(spacing: KataruSpacing.md) {
            Spacer()
            SumiEmptyStateIllustration(
                kind: .oralStandby,
                title: "口述する概念を選びましょう",
                subtitle: "書斎または執筆工房で学習中の概念を選択してから60秒講義スタジオをお試しください。"
            )
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func floatingToastBanner(message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "waveform.badge.checkmark")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(palette.vermilion)
            Text(message)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(2)
            Spacer(minLength: 4)
            Button {
                withAnimation(KataruMotion.gentleEase) {
                    workspace.toastMessage = nil
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(palette.inkTertiary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            Capsule(style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    Capsule(style: .continuous)
                        .fill(palette.surfaceElevated.opacity(palette.isDark ? 0.85 : 0.90))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(palette.vermilion.opacity(0.35), lineWidth: 1)
                )
        )
        .shadow(color: palette.shadowColor, radius: 12, x: 0, y: 4)
        .padding(.horizontal, KataruSpacing.lg)
        .padding(.top, KataruSpacing.xs)
    }

    private func scheduleToastAutoDismiss(_ message: String?) {
        toastDismissTask?.cancel()
        guard let message, !message.isEmpty else { return }
        toastDismissTask = Task {
            try? await Task.sleep(nanoseconds: 2_800_000_000)
            guard !Task.isCancelled else { return }
            if workspace.toastMessage == message {
                withAnimation(KataruMotion.gentleEase) {
                    workspace.toastMessage = nil
                }
            }
        }
    }
}
