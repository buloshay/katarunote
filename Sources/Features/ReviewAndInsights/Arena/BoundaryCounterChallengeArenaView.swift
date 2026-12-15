import SwiftUI

/// 【职责说明】：「境界・反例テスト」极端条件与成立边界挑战视图（要求学习者先推演概念失效边界，再对照 `concept.boundaryCounterexample` 评估得分与 FSRS 评级）。
/// 【设计模式】：双段式主动测试视图 (Hypothesis-Then-Reveal Challenge View)。
/// 【设计原则】：遵循单一职责原则(SRP)与防伪理解原则，坚决阻止不经思考直接偷看反例。
public struct BoundaryCounterChallengeArenaView: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Bindable private var viewModel: ReviewArenaViewModel

    private let boundaryStarters: [(label: String, phrase: String)] = [
        ("ただし〜例外", "ただし、〜の条件を満たさない例外では、"),
        ("前提が崩れると", "前提となっている〜が崩れると、"),
        ("極端な場合", "極端なケースとして〜が過大（またはゼロ）になると、"),
        ("トレードオフ", "一方で〜を優先すると、逆効果として〜が生じる。")
    ]

    private let verificationChecklist: [String] = [
        "法則や仕組みが「成り立たなくなる極端条件」を言語化できた",
        "なぜその境界で結論が反転するのか（因果の変化）を説明できた",
        "日常のたとえ話の限界や紛らわしい類似論点との違いを示せた"
    ]

    /// 初始化境界与反例测试视图。
    ///
    /// 【业务意图】：用边界条件压力测试鉴别“真迁移大师（L3）”与“套公式背书（L1/L2）”。
    /// 【边界条件】：无选中概念时安全降级显示完成态水墨插画。
    /// 【副作用说明】：交互评估结果驱动 `FSRSRatingActionBar` 推荐评级。
    public init(viewModel: ReviewArenaViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        if let concept = viewModel.activeConcept {
            VStack(alignment: .leading, spacing: KataruSpacing.md) {
                premiseChallengeHeader(for: concept)

                if horizontalSizeClass == .regular {
                    HStack(alignment: .top, spacing: KataruSpacing.md) {
                        hypothesisEditorSection(for: concept)
                            .frame(maxWidth: .infinity)

                        boundaryRevealAndAuditSection(for: concept)
                            .frame(maxWidth: .infinity)
                    }
                } else {
                    hypothesisEditorSection(for: concept)
                    boundaryRevealAndAuditSection(for: concept)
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

    // MARK: - 中心命题与前提挑战头卡

    private func premiseChallengeHeader(for concept: ConceptUnit) -> some View {
        let disciplineTone = palette.color(for: concept.discipline)

        return VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack(spacing: 6) {
                Label("境界・反例ストレステスト", systemImage: "bolt.shield.fill")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.vermilion)

                Spacer()

                Text(concept.discipline.shortJapaneseTitle)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(disciplineTone)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule(style: .continuous).fill(disciplineTone.opacity(palette.isDark ? 0.22 : 0.12)))

                MasteryStampView(mastery: concept.masteryLevel, style: .compactPill)
            }

            RubyJapaneseTextView(
                viewModel.showRubyAnnotations ? concept.rubyTitle : concept.title,
                showRuby: viewModel.showRubyAnnotations,
                fontSize: 21,
                fontDesign: .serif,
                baseWeight: .bold,
                textColor: palette.inkPrimary,
                lineSpacing: 4
            )

            VStack(alignment: .leading, spacing: 4) {
                Text("前提となる中心命題")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(palette.inkSecondary)

                RubyJapaneseTextView(
                    concept.coreThesis.isEmpty ? concept.discipline.diagnosticFocusHint : concept.coreThesis,
                    showRuby: viewModel.showRubyAnnotations,
                    fontSize: 14.5,
                    baseWeight: .semibold,
                    textColor: palette.inkPrimary,
                    lineSpacing: 5
                )
            }
            .editorialCallout(accentColor: palette.vermilion)

            if let primaryAnalogy = concept.analogies.first {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "arrow.triangle.branch")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(palette.indigo)
                        .padding(.top, 2)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("比喩の限界チャレンジ：『\(primaryAnalogy.sourceDomainThing)』")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundStyle(palette.indigo)
                        Text("このたとえや原則が「通用しなくなる極端な条件・例外」を自分の言葉で挙げてみてください。")
                            .font(.system(size: 11.5))
                            .foregroundStyle(palette.inkSecondary)
                    }
                }
                .padding(KataruSpacing.xs)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .fill(palette.indigoSoft)
                )
            } else {
                Text("出題：この仕組みが「破綻する・逆転する・適用外になる」境界条件は何ですか？")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(palette.indigo)
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    // MARK: - 边界推演输入区

    private func hypothesisEditorSection(for concept: ConceptUnit) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Label("あなたの境界・例外仮説", systemImage: "text.badge.checkmark")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                Text("答えを見る前にまず記述")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(palette.inkTertiary)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(boundaryStarters, id: \.label) { item in
                        Button {
                            viewModel.insertBoundaryStarter(item.phrase)
                        } label: {
                            Text("+ \(item.label)")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(palette.vermilion)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule(style: .continuous).fill(palette.vermilionSoft))
                        }
                        .buttonStyle(TactilePressButtonStyle())
                    }
                }
            }

            ZStack(alignment: .topLeading) {
                if viewModel.boundaryHypothesisDraft.isEmpty {
                    Text("例：どのような前提条件が崩れたときにこの原理が成り立たなくなるか、例外ケースや副作用を1〜3文で書いてみましょう。")
                        .font(KataruTypography.bodyJapanese(baseSize: 14.5))
                        .foregroundStyle(palette.inkTertiary)
                        .lineSpacing(5.5)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .allowsHitTesting(false)
                }

                TextEditor(text: $viewModel.boundaryHypothesisDraft)
                    .font(KataruTypography.bodyJapanese(baseSize: 15))
                    .foregroundStyle(palette.inkPrimary)
                    .scrollContentBackground(.hidden)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .frame(minHeight: 150, maxHeight: 220)
            }
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                    .fill(palette.sunken)
                    .overlay(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .strokeBorder(palette.hairline, lineWidth: 1.0)
                    )
            )

            HStack(spacing: KataruSpacing.sm) {
                Button {
                    withAnimation(KataruMotion.snappySpring) {
                        viewModel.evaluateAndRevealBoundaryChallenge()
                    }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "bolt.badge.checkmark.fill")
                            .font(.system(size: 14, weight: .bold))
                        Text("境界推論を照合・反例を検証")
                            .font(.system(size: 13.5, weight: .bold))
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

                Button {
                    withAnimation(KataruMotion.gentleEase) {
                        viewModel.isBoundaryTruthRevealed.toggle()
                    }
                } label: {
                    Image(systemName: viewModel.isBoundaryTruthRevealed ? "eye.slash" : "eye")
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
                .accessibilityLabel("模範反例の表示切替")
            }

            if let verification = viewModel.boundaryVerification {
                verificationFeedbackCard(verification)
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func verificationFeedbackCard(_ result: BoundaryVerificationResult) -> some View {
        let tone: KataruSemanticTone = result.score >= 80 ? .evergreen : (result.score >= 55 ? .indigo : .ochre)

        return VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack(spacing: KataruSpacing.sm) {
                KataruProgressRing(
                    progress: result.score / 100.0,
                    centerLabel: "\(Int(result.score.rounded()))",
                    subtitleLabel: "境界度",
                    size: 54,
                    lineWidth: 5,
                    tone: tone
                )

                VStack(alignment: .leading, spacing: 3) {
                    Text(result.japaneseEvaluationSummary)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(palette.inkPrimary)
                        .lineSpacing(3)

                    Text(result.actionableTip)
                        .font(.system(size: 11.5))
                        .foregroundStyle(palette.inkSecondary)
                        .lineSpacing(3)
                }
            }

            if !result.detectedBoundaryConnectors.isEmpty || !result.matchedReferenceTerms.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        ForEach(result.detectedBoundaryConnectors, id: \.self) { marker in
                            Text("条件語: \(marker)")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(palette.indigo)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Capsule(style: .continuous).fill(palette.indigoSoft))
                        }
                        ForEach(result.matchedReferenceTerms, id: \.self) { term in
                            Text("✓ \(term)")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(palette.evergreen)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Capsule(style: .continuous).fill(palette.evergreenSoft))
                        }
                    }
                }
            }
        }
        .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.sm)
    }

    // MARK: - 原典反例揭晓与自检核对栏

    private func boundaryRevealAndAuditSection(for concept: ConceptUnit) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            Label("例外条件・反例リファレンス", systemImage: "exclamationmark.triangle.fill")
                .font(KataruTypography.sectionLabel())
                .foregroundStyle(palette.vermilion)

            if viewModel.isBoundaryTruthRevealed {
                let boundaryText = concept.boundaryCounterexample.isEmpty
                    ? "この概念の例外条件はまだ執筆されていません。「執筆工房」で反例条件を1つ定義すると L3 認定へ近づきます。"
                    : concept.boundaryCounterexample

                RubyJapaneseTextView(
                    boundaryText,
                    showRuby: viewModel.showRubyAnnotations,
                    fontSize: 14.5,
                    baseWeight: .regular,
                    textColor: palette.inkPrimary,
                    lineSpacing: 6
                )
                .editorialCallout(accentColor: palette.vermilion)

                if !concept.analogies.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("比喩カードに記録された破綻境界")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(palette.ochre)

                        ForEach(concept.analogies) { analogy in
                            VStack(alignment: .leading, spacing: 3) {
                                Text("たとえ：\(analogy.sourceDomainThing)")
                                    .font(.system(size: 11.5, weight: .bold))
                                    .foregroundStyle(palette.inkPrimary)
                                Text(analogy.breakingBoundary)
                                    .font(.system(size: 12))
                                    .foregroundStyle(palette.inkSecondary)
                                    .lineSpacing(3)
                            }
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                                    .fill(palette.ochreSoft)
                            )
                        }
                    }
                }

                // 境界セルフチェック項目
                VStack(alignment: .leading, spacing: 6) {
                    Text("口述・記述前のセルフチェック")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.inkSecondary)

                    ForEach(Array(verificationChecklist.enumerated()), id: \.offset) { idx, item in
                        let isChecked = viewModel.checkedBoundaryCriteria.contains(idx)
                        Button {
                            viewModel.toggleBoundaryCriterion(index: idx)
                        } label: {
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: isChecked ? "checkmark.square.fill" : "square")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(isChecked ? palette.evergreen : palette.inkTertiary)
                                    .padding(.top, 1)
                                Text(item)
                                    .font(.system(size: 12))
                                    .foregroundStyle(palette.inkPrimary)
                                    .multilineTextAlignment(.leading)
                                Spacer()
                            }
                            .padding(7)
                            .background(
                                RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                                    .fill(isChecked ? palette.evergreenSoft : palette.sunken)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                if concept.boundaryCounterexample.isEmpty {
                    Button {
                        viewModel.jumpToStudio(for: concept)
                    } label: {
                        Label("執筆工房で境界条件を追記する", systemImage: "pencil.line")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(palette.indigo)
                    }
                    .buttonStyle(.plain)
                }
            } else {
                VStack(alignment: .leading, spacing: KataruSpacing.xs) {
                    HStack(spacing: 8) {
                        Image(systemName: "lock.fill")
                            .foregroundStyle(palette.inkTertiary)
                        Text("境界条件・反例の解説はロックされています")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(palette.inkPrimary)
                    }

                    Text("左のフォームにあなたの仮説を書き、「境界推論を照合・反例を検証」を押すと、公式の例外条件と照合チェックリストが開きます。")
                        .font(.system(size: 12.5))
                        .foregroundStyle(palette.inkSecondary)
                        .lineSpacing(4)
                }
                .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.md)
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }
}
