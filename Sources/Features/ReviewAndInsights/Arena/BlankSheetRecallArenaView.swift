import SwiftUI

/// 【职责说明】：「白紙ゼロ再現」主动回忆竞技场视图（隐去原典要求从零口语化写清因果，实时运行三眼照妖镜检查并提交 FSRS-5 评分）。
/// 【设计模式】：复合交互竞技场视图 (Blank-Sheet Recall View)。
/// 【设计原则】：遵循单一职责原则(SRP)、防伪掌握教学原则（隐藏原文）与全双模式语义着色规范。
public struct BlankSheetRecallArenaView: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Bindable private var viewModel: ReviewArenaViewModel

    private let causalStarters: [(label: String, phrase: String)] = [
        ("なぜなら", "なぜなら、"),
        ("〜によって", "によって、"),
        ("その結果", "その結果として、"),
        ("言い換えると", "言い換えると、"),
        ("ただし〜例外", "ただし、〜という条件のときは例外となり、")
    ]

    /// 初始化白纸零再现竞技场视图。
    ///
    /// 【业务意图】：把“看似看懂”转化成真正脱离教材的平易日语输出检验，即时捕捉黑话逃避与因果断层。
    /// 【边界条件】：无选中概念时安全渲染空态水墨引导。
    /// 【副作用说明】：通过 `ReviewArenaViewModel` 协调诊断引擎与数据库持久化。
    public init(viewModel: ReviewArenaViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        if let concept = viewModel.activeConcept {
            VStack(alignment: .leading, spacing: KataruSpacing.md) {
                conceptPromptHeader(for: concept)

                if horizontalSizeClass == .regular {
                    HStack(alignment: .top, spacing: KataruSpacing.md) {
                        editorColumn(for: concept)
                            .frame(maxWidth: .infinity)

                        diagnosticColumn(for: concept)
                            .frame(maxWidth: .infinity)
                    }
                } else {
                    editorColumn(for: concept)

                    if viewModel.blankDiagnosticReport != nil {
                        diagnosticColumn(for: concept)
                    }

                    postRecallComparisonSection(for: concept)
                }

                FSRSRatingActionBar(
                    previews: viewModel.ratingPreviews,
                    recommendedRating: viewModel.recommendedRatingHighlight,
                    inspectedBreakdown: viewModel.inspectedBreakdown,
                    onSubmitRating: { rating in
                        viewModel.submitRating(rating)
                    },
                    onInspectBreakdown: { rating in
                        viewModel.inspectFormulaBreakdown(for: rating)
                    }
                )
            }
        } else {
            SumiEmptyStateIllustration(kind: .reviewsCompleted)
                .frame(maxWidth: .infinity)
                .sumiCard(elevation: .standard)
        }
    }

    // MARK: - 题目提示头（彻底遮蔽原典文本）

    private func conceptPromptHeader(for concept: ConceptUnit) -> some View {
        let disciplineTone = palette.color(for: concept.discipline)

        return VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack(alignment: .top, spacing: KataruSpacing.sm) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Label(concept.discipline.japaneseTitle, systemImage: concept.discipline.symbolName)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(disciplineTone)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(Capsule(style: .continuous).fill(disciplineTone.opacity(palette.isDark ? 0.22 : 0.11)))

                        MasteryStampView(mastery: concept.masteryLevel, style: .compactPill)

                        Spacer(minLength: 4)

                        // 原典遮蔽安全标识
                        Label("原典非表示・白紙モード", systemImage: "eye.slash.fill")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(palette.vermilion)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(Capsule(style: .continuous).fill(palette.vermilionSoft))
                    }

                    RubyJapaneseTextView(
                        viewModel.showRubyAnnotations ? concept.rubyTitle : concept.title,
                        showRuby: viewModel.showRubyAnnotations,
                        fontSize: 22,
                        fontDesign: .serif,
                        baseWeight: .bold,
                        textColor: palette.inkPrimary,
                        lineSpacing: 4
                    )
                }
            }

            if let primaryCheckpoint = concept.checkpoints.first {
                VStack(alignment: .leading, spacing: 4) {
                    Text("この概念で説明すべき核心の問い")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(palette.indigo)

                    RubyJapaneseTextView(
                        primaryCheckpoint.causalQuestion,
                        showRuby: viewModel.showRubyAnnotations,
                        fontSize: 14.5,
                        baseWeight: .semibold,
                        textColor: palette.inkPrimary,
                        lineSpacing: 5
                    )
                }
                .editorialCallout(accentColor: palette.indigo)
            } else {
                Text("テキストを見ずに、「なぜその仕組みになるのか」を日常の例えを交えて説明してください。")
                    .font(.system(size: 13))
                    .foregroundStyle(palette.inkSecondary)
            }

            // 目标听众切换栏 + 问题检查点提示开关
            HStack(spacing: KataruSpacing.xs) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        Text("想定相手:")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(palette.inkTertiary)

                        ForEach(AudienceLevel.allCases) { level in
                            let isChosen = (viewModel.targetAudience == level)
                            Button {
                                withAnimation(KataruMotion.snappySpring) {
                                    viewModel.targetAudience = level
                                }
                            } label: {
                                Text(level.audienceNoun)
                                    .font(.system(size: 11, weight: isChosen ? .bold : .medium))
                                    .foregroundStyle(isChosen ? palette.onAccentInk : palette.inkSecondary)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4.5)
                                    .background(
                                        Capsule(style: .continuous)
                                            .fill(isChosen ? palette.indigo : palette.sunken)
                                    )
                            }
                            .buttonStyle(TactilePressButtonStyle())
                        }
                    }
                }
            }

            if !concept.checkpoints.isEmpty {
                DisclosureGroup(isExpanded: $viewModel.showCheckpointPrompts) {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(Array(concept.checkpoints.enumerated()), id: \.element.id) { index, cp in
                            let isHit = viewModel.blankDiagnosticReport?.satisfiedCheckpointIds.contains(cp.id) == true
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: isHit ? "checkmark.seal.fill" : "questionmark.circle")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(isHit ? palette.evergreen : palette.inkTertiary)
                                    .padding(.top, 2)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("論点 \(index + 1)：\(cp.title)")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(isHit ? palette.evergreen : palette.inkPrimary)
                                    Text(cp.causalQuestion)
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(palette.inkSecondary)
                                }
                            }
                        }
                    }
                    .padding(.top, 6)
                } label: {
                    Label("必ず押さえるべき因果の論点（\(concept.checkpoints.count)問・ヒントのみ）", systemImage: "list.bullet.rectangle")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(palette.inkSecondary)
                }
                .tint(palette.indigo)
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    // MARK: - 白纸写作区

    private func editorColumn(for concept: ConceptUnit) -> some View {
        let charCount = viewModel.blankDraftText.filter { !$0.isWhitespace && !$0.isNewline }.count

        return VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Label("白紙ゼロ再現シート", systemImage: "square.and.pencil")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)

                Spacer()

                KataruMetricPill(
                    label: "文字数",
                    valueText: "\(charCount)字",
                    tone: charCount >= 40 ? .evergreen : .neutral,
                    compact: true
                )
            }

            // 逻辑连结引导胶囊条
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    Text("書き出し補助:")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(palette.inkTertiary)

                    ForEach(causalStarters, id: \.label) { item in
                        Button {
                            viewModel.insertCausalStarter(item.phrase)
                        } label: {
                            Text("+ \(item.label)")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(palette.indigo)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(palette.indigoSoft)
                                )
                        }
                        .buttonStyle(TactilePressButtonStyle())
                    }
                }
            }

            ZStack(alignment: .topLeading) {
                if viewModel.blankDraftText.isEmpty {
                    Text("専門用語をいったん封じ、\(viewModel.targetAudience.speakingRolePhrase)つもりで「なぜそうなるのか・何がきっかけで変化するのか・破綻する例外」を平易な日本語で書き出してみましょう。")
                        .font(KataruTypography.bodyJapanese(baseSize: 15))
                        .foregroundStyle(palette.inkTertiary)
                        .lineSpacing(6)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .allowsHitTesting(false)
                }

                TextEditor(text: $viewModel.blankDraftText)
                    .font(KataruTypography.bodyJapanese(baseSize: 15.5))
                    .foregroundStyle(palette.inkPrimary)
                    .scrollContentBackground(.hidden)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .frame(minHeight: 196, maxHeight: 280)
            }
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                    .fill(palette.sunken)
                    .overlay(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .strokeBorder(palette.hairline, lineWidth: 1.0)
                    )
            )

            // 主行动区：「三眼チェックを実行」
            HStack(spacing: KataruSpacing.sm) {
                Button {
                    viewModel.runBlankSheetTripleFilter(triggerHaptics: true)
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "eye.trianglebadge.exclamationmark.fill")
                            .font(.system(size: 14, weight: .bold))
                        Text("三眼チェックを実行")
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

                if !viewModel.blankDraftText.isEmpty {
                    Button {
                        withAnimation(KataruMotion.gentleEase) {
                            viewModel.blankDraftText = ""
                            viewModel.blankDiagnosticReport = nil
                        }
                    } label: {
                        Image(systemName: "eraser.line.dashed")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(palette.inkSecondary)
                            .padding(12)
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
                    .accessibilityLabel("白紙をリセット")
                }
            }

            if horizontalSizeClass == .regular {
                postRecallComparisonSection(for: concept)
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    // MARK: - 实时三眼照妖镜诊断结果栏

    @ViewBuilder
    private func diagnosticColumn(for concept: ConceptUnit) -> some View {
        if let report = viewModel.blankDiagnosticReport {
            VStack(alignment: .leading, spacing: KataruSpacing.sm) {
                HStack {
                    Label("三眼リアルタイム診断", systemImage: "waveform.path.ecg")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.vermilion)
                    Spacer()
                    MasteryTransitionBadge(from: concept.masteryLevel, to: report.recommendedMastery)
                }

                KataruTripleAxisCard(
                    clarityScore: report.clarityScore * 100.0,
                    causalScore: report.causalClosureScore * 100.0,
                    boundaryScore: report.boundaryCompletenessScore * 100.0,
                    overallScore: report.overallFeynmanScore
                )

                // 日语可读性阈值标尺
                VStack(spacing: KataruSpacing.xs) {
                    KataruReadabilityGaugeBar(
                        title: "漢字率（\(viewModel.targetAudience.audienceNoun)向け）",
                        actualValue: report.readability.kanjiRatio * 100.0,
                        recommendedMax: viewModel.targetAudience.maxRecommendedKanjiRatio * 100.0,
                        upperScaleBound: 70.0,
                        valueFormatter: { "\(Int($0.rounded()))%" }
                    )

                    KataruReadabilityGaugeBar(
                        title: "平均一文の長さ",
                        actualValue: report.readability.averageSentenceLength,
                        recommendedMax: Double(viewModel.targetAudience.maxRecommendedSentenceLength),
                        upperScaleBound: 110.0,
                        valueFormatter: { "\(Int($0.rounded()))字" }
                    )
                }
                .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)

                Text(report.summaryFeedback)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(palette.inkPrimary)
                    .lineSpacing(4)
                    .editorialCallout(accentColor: palette.color(for: report.recommendedMastery))

                // 语义划线高光与一键平易替换卡
                TripleFilterAnnotatedDraftView(
                    draft: viewModel.blankDraftText,
                    report: report,
                    showRuby: viewModel.showRubyAnnotations,
                    onApplyReplacement: { suggestion, replacement in
                        viewModel.applyBlankDraftJargonReplacement(suggestion, with: replacement)
                    }
                )

                // 保存到写作工房 / 前往写作工房精雕按钮
                HStack(spacing: KataruSpacing.xs) {
                    Button {
                        viewModel.saveBlankDraftAsRevision()
                    } label: {
                        Label(
                            viewModel.didSyncBlankDraftToLibrary ? "執筆工房へ保存済み" : "執筆工房の草稿へ保存",
                            systemImage: viewModel.didSyncBlankDraftToLibrary ? "checkmark.circle.fill" : "square.and.arrow.down"
                        )
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(viewModel.didSyncBlankDraftToLibrary ? palette.evergreen : palette.indigo)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 8)
                        .background(
                            Capsule(style: .continuous)
                                .fill(viewModel.didSyncBlankDraftToLibrary ? palette.evergreenSoft : palette.indigoSoft)
                        )
                    }
                    .buttonStyle(TactilePressButtonStyle())

                    Spacer()

                    Button {
                        viewModel.jumpToStudio(for: concept)
                    } label: {
                        Label("執筆工房で磨く", systemImage: "pencil.line")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(palette.inkSecondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
        } else {
            VStack(alignment: .leading, spacing: KataruSpacing.sm) {
                Label("三眼チェック待機中", systemImage: "eye")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)

                Text("左のシートに自分の言葉で書き出してから「三眼チェックを実行」を押すと、専門用語の逃げ・因果の飛躍・境界の抜けを即座に判定します。")
                    .font(.system(size: 13))
                    .foregroundStyle(palette.inkSecondary)
                    .lineSpacing(4)

                VStack(alignment: .leading, spacing: 6) {
                    auditGuideRow(title: "第一の眼：用語逃げ", detail: "カタカナ略語や難解漢語を日常語に置き換えられているか", color: palette.ochre)
                    auditGuideRow(title: "第二の眼：因果鎖", detail: "「なぜなら」「その結果」で機構がつながっているか", color: palette.crimson)
                    auditGuideRow(title: "第三の眼：境界反例", detail: "成り立たない条件や限界まで押さえられているか", color: palette.vermilion)
                }
            }
            .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
        }
    }

    private func auditGuideRow(title: String, detail: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
                .padding(.top, 5)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(palette.inkPrimary)
                Text(detail)
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.inkSecondary)
            }
        }
    }

    // MARK: - 检验后照合原本区域（默认折叠隐藏）

    private func postRecallComparisonSection(for concept: ConceptUnit) -> some View {
        let canFreelyCompare = (viewModel.blankDiagnosticReport != nil)

        return VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            Button {
                withAnimation(KataruMotion.gentleEase) {
                    viewModel.showOriginalComparison.toggle()
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: viewModel.showOriginalComparison ? "eye.slash" : "book.closed.fill")
                        .font(.system(size: 13, weight: .semibold))
                    Text(viewModel.showOriginalComparison
                         ? "原典抜粋・模範解説を再び隠す"
                         : (canFreelyCompare ? "原典抜粋・模範平易解説と答え合わせする" : "先に白紙テストを実行してから答え合わせ（強制表示も可）"))
                        .font(.system(size: 12.5, weight: .bold))
                    Spacer()
                    Image(systemName: viewModel.showOriginalComparison ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11))
                }
                .foregroundStyle(canFreelyCompare ? palette.indigo : palette.inkSecondary)
                .padding(KataruSpacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .fill(canFreelyCompare ? palette.indigoSoft : palette.sunken)
                        .overlay(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .strokeBorder(canFreelyCompare ? palette.indigo.opacity(0.35) : palette.hairline, lineWidth: 0.9)
                        )
                )
            }
            .buttonStyle(TactilePressButtonStyle())

            if viewModel.showOriginalComparison {
                VStack(alignment: .leading, spacing: KataruSpacing.sm) {
                    if !concept.modelPlainDraft.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("模範・平易なファインマン解説")
                                .font(KataruTypography.sectionLabel())
                                .foregroundStyle(palette.evergreen)

                            RubyJapaneseTextView(
                                concept.modelPlainDraft,
                                showRuby: viewModel.showRubyAnnotations,
                                fontSize: 14,
                                baseWeight: .regular,
                                textColor: palette.inkPrimary,
                                lineSpacing: 6
                            )
                            .editorialCallout(accentColor: palette.evergreen)
                        }
                    }

                    if !concept.excerpts.isEmpty {
                        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
                            Text("原典・条文抜粋（\(concept.excerpts.count)件）")
                                .font(KataruTypography.sectionLabel())
                                .foregroundStyle(palette.inkSecondary)

                            ForEach(concept.excerpts) { excerpt in
                                RubyExcerptQuoteCard(excerpt: excerpt, showRuby: viewModel.showRubyAnnotations)
                            }
                        }
                    }
                }
                .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
            }
        }
    }
}
