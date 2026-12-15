import SwiftUI

/// 【职责说明】：日语组版调节（字号 13–22pt、行距倍率 1.3–1.9×、Ruby 振假名开关）及实时同步渲染和纸样张预览卡片。
/// 【设计模式】：受控排版预览组件 (Live Typography Specimen Panel)。
/// 【设计原则】：遵循单一职责原则(SRP)与 100% 日语组版规范，绝不使用系统灰色 `Form`。
public struct TypographyAndSpecimenSection: View {
    @Environment(\.kataruPalette) private var palette
    @Binding private var bodyFontSize: Double
    @Binding private var lineSpacingMultiplier: Double
    @Binding private var showRubyAnnotations: Bool
    private let textAnalyzer: IJapaneseTextAnalyzer
    private let preferredAudience: AudienceLevel
    private let onCommitChange: () -> Void

    @State private var selectedSpecimen: TypographySpecimenPreset = .appliedIT

    /// 初始化日语组版设置与实时样张预览面板。
    ///
    /// 【业务意图】：调节文字大小、行间密度及注音显隐时，在下方同一视口内立刻反映至 `RubyJapaneseTextView` 与 `KataruMarkdownArticleView`。
    /// 【边界条件】：字号严格限制 `13...22 pt`，行距严格限制 `1.3...1.9`。
    /// 【副作用说明】：调整任意控件时通过双向绑定及 `onCommitChange` 同步主题管理器和持久化存档。
    public init(
        bodyFontSize: Binding<Double>,
        lineSpacingMultiplier: Binding<Double>,
        showRubyAnnotations: Binding<Bool>,
        textAnalyzer: IJapaneseTextAnalyzer,
        preferredAudience: AudienceLevel,
        onCommitChange: @escaping () -> Void
    ) {
        self._bodyFontSize = bodyFontSize
        self._lineSpacingMultiplier = lineSpacingMultiplier
        self._showRubyAnnotations = showRubyAnnotations
        self.textAnalyzer = textAnalyzer
        self.preferredAudience = preferredAudience
        self.onCommitChange = onCommitChange
    }

    private var computedLineSpacingPoints: CGFloat {
        CGFloat(bodyFontSize * max(0.25, lineSpacingMultiplier - 1.0))
    }

    private var specimenReadability: ReadabilityMetrics {
        let plainText = RubyTextParser.stripRubyMarkup(selectedSpecimen.rubySampleParagraph)
        return textAnalyzer.analyzeReadability(text: plainText, audience: preferredAudience)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.md) {
            // 1. 组版参数控制卡
            VStack(alignment: .leading, spacing: KataruSpacing.md) {
                HStack {
                    Label("日本語組版・読みやすさ設定", systemImage: "textformat.size.ja")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.vermilion)

                    Spacer()

                    Button("標準へ戻す") {
                        withAnimation(KataruMotion.snappySpring) {
                            bodyFontSize = 16.0
                            lineSpacingMultiplier = 1.62
                            showRubyAnnotations = true
                        }
                        onCommitChange()
                    }
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(palette.indigo)
                    .buttonStyle(.plain)
                }

                // 文字サイズ (13 - 22pt)
                fontSizeControlRow

                WashiKeisenDivider(accentDot: false)

                // 行間倍率 (1.3 - 1.9)
                lineSpacingControlRow

                WashiKeisenDivider(accentDot: false)

                // ふりがな（ルビ）表示开关
                rubyAnnotationToggleRow
            }
            .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)

            // 2. 实时渲染和纸样张预览卡片
            liveWashiSpecimenCard
        }
    }

    private var fontSizeControlRow: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack {
                Text("本文の文字サイズ")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(palette.inkPrimary)

                Spacer()

                Text("\(String(format: "%.1f", bodyFontSize)) pt")
                    .font(KataruTypography.monoMetric(size: 14))
                    .foregroundStyle(palette.vermilion)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule(style: .continuous).fill(palette.vermilionSoft))
            }

            WashiVernierSlider(
                value: $bodyFontSize,
                in: 13.0...22.0,
                step: 0.5,
                leadingLabel: "小 13pt",
                trailingLabel: "大 22pt",
                accentTone: .vermilion,
                accessibilityLabel: "本文の文字サイズ",
                formattedValue: { "\(String(format: "%.1f", $0)) pt" },
                onEditingChanged: { editing in
                    if !editing {
                        onCommitChange()
                    }
                }
            )
            .onChange(of: bodyFontSize) { _, _ in
                onCommitChange()
            }

            HStack(spacing: 6) {
                ForEach([14.0, 16.0, 18.0, 20.5], id: \.self) { preset in
                    let isActive = abs(bodyFontSize - preset) < 0.25
                    Button {
                        withAnimation(KataruMotion.snappySpring) {
                            bodyFontSize = preset
                        }
                        onCommitChange()
                    } label: {
                        Text("\(Int(preset))pt")
                            .font(KataruTypography.monoMetric(size: 11))
                            .foregroundStyle(isActive ? palette.onAccentInk : palette.inkSecondary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(isActive ? palette.vermilion : palette.sunken)
                            )
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }
            }
        }
    }

    private var lineSpacingControlRow: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack {
                Text("行間リズム倍率")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(palette.inkPrimary)

                Spacer()

                Text("\(String(format: "%.2f", lineSpacingMultiplier))×（+\(Int(computedLineSpacingPoints.rounded()))pt）")
                    .font(KataruTypography.monoMetric(size: 13))
                    .foregroundStyle(palette.indigo)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule(style: .continuous).fill(palette.indigoSoft))
            }

            WashiVernierSlider(
                value: $lineSpacingMultiplier,
                in: 1.30...1.90,
                step: 0.04,
                leadingLabel: "密 1.30×",
                trailingLabel: "ゆとり 1.90×",
                accentTone: .indigo,
                accessibilityLabel: "行間リズム倍率",
                formattedValue: { "\(String(format: "%.2f", $0))倍" },
                onEditingChanged: { editing in
                    if !editing {
                        onCommitChange()
                    }
                }
            )
            .onChange(of: lineSpacingMultiplier) { _, _ in
                onCommitChange()
            }
        }
    }

    private var rubyAnnotationToggleRow: some View {
        Button {
            withAnimation(KataruMotion.snappySpring) {
                showRubyAnnotations.toggle()
            }
            onCommitChange()
        } label: {
            HStack(spacing: KataruSpacing.sm) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("ふりがな（ルビ）表示")
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundStyle(palette.inkPrimary)

                        Text(showRubyAnnotations ? "漢字《かんじ》 ON" : "漢字のみ OFF")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(showRubyAnnotations ? palette.evergreen : palette.inkTertiary)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(showRubyAnnotations ? palette.evergreenSoft : palette.sunken)
                            )
                    }

                    Text("難読漢字や専門用語の頭上に振られる読み仮名の表示を切り替えます。")
                        .font(.system(size: 11.5))
                        .foregroundStyle(palette.inkSecondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                // 自绘和纸拨动开关
                ZStack(alignment: showRubyAnnotations ? .trailing : .leading) {
                    Capsule(style: .continuous)
                        .fill(showRubyAnnotations ? palette.evergreen : palette.sunken)
                        .frame(width: 48, height: 28)
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(showRubyAnnotations ? palette.evergreen : palette.hairline, lineWidth: 1)
                        )

                    Circle()
                        .fill(palette.surfaceElevated)
                        .frame(width: 22, height: 22)
                        .padding(3)
                        .shadow(color: palette.shadowColor, radius: 2, x: 0, y: 1)
                }
            }
        }
        .buttonStyle(TactilePressButtonStyle())
    }

    private var liveWashiSpecimenCard: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack(spacing: KataruSpacing.xs) {
                HankoSealCanvasView(character: "組", tintColor: palette.indigo, seed: 55, isFilledSeal: true, size: 24)

                VStack(alignment: .leading, spacing: 1) {
                    Text("リアルタイム和紙組版プレビュー")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.indigo)
                    Text("下の紙面はスライダー操作に合わせて即座に再描画されます")
                        .font(.system(size: 11))
                        .foregroundStyle(palette.inkTertiary)
                }

                Spacer()
            }

            KataruSegmentedControl(
                options: TypographySpecimenPreset.allCases,
                selection: $selectedSpecimen,
                titleProvider: { $0.japaneseTitle },
                accentTone: .indigo
            )

            // 1. 本文組版リアルタイムサンプル
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("ルビ付き日本語本文プレビュー")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(palette.vermilion)
                    Spacer()
                    Text("漢字率 \(JapaneseFormatters.percentageString(specimenReadability.kanjiRatio))")
                        .font(KataruTypography.monoMetric(size: 10.5))
                        .foregroundStyle(palette.inkSecondary)
                }

                RubyJapaneseTextView(
                    selectedSpecimen.rubySampleParagraph,
                    showRuby: showRubyAnnotations,
                    fontSize: CGFloat(bodyFontSize),
                    fontDesign: .default,
                    baseWeight: .regular,
                    textColor: palette.inkPrimary,
                    lineSpacing: computedLineSpacingPoints
                )
            }
            .padding(KataruSpacing.md)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .fill(palette.surfaceElevated)
                    WashiFiberCanvas(seed: 333, intensity: 0.9)
                        .clipShape(RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous))
                }
                .overlay(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 1)
                )
            )

            // 2. KataruMarkdownArticleView 实时样本
            VStack(alignment: .leading, spacing: 6) {
                Text("Markdown 講義ノート組版")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(palette.evergreen)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                KataruMarkdownArticleView(
                    markdown: selectedSpecimen.markdownSampleArticle,
                    showRuby: showRubyAnnotations,
                    baseFontSize: CGFloat(bodyFontSize)
                )
            }
            .padding(KataruSpacing.md)
            .wahonBindingSpine(accentColor: palette.indigo)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                    .fill(palette.surfaceElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .strokeBorder(palette.hairline, lineWidth: 1)
                    )
            )
        }
        .sumiCard(elevation: .elevated, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }
}

/// 【职责说明】：学习目标分钟数、默认听众层级与学习者名牌配置卡片。
/// 【设计模式】：目标与档案配置面板 (Goal & Profile Panel)。
/// 【设计原则】：遵循单一职责原则(SRP)与 100% 日语反馈规范。
public struct LearnerProfileAndGoalSection: View {
    @Environment(\.kataruPalette) private var palette
    @Binding private var displayName: String
    @Binding private var dailyTargetMinutes: Int
    @Binding private var preferredAudience: AudienceLevel
    private let streakDays: Int
    private let totalReviewsCount: Int
    private let masteredL3Count: Int
    private let totalConceptCount: Int
    private let onCommitProfile: () -> Void

    /// 初始化学习者档案与每日目标设定面板。
    ///
    /// 【业务意图】：允许定制「1日の学習目標時間」、假想听众严格度与书斋署名人名称，并展示当前成就印鉴票。
    /// 【边界条件】：每日目标分钟数钳位在 `5...180` 分钟区间。
    /// 【副作用说明】：任何设定变更立即通过 `onCommitProfile` 落库。
    public init(
        displayName: Binding<String>,
        dailyTargetMinutes: Binding<Int>,
        preferredAudience: Binding<AudienceLevel>,
        streakDays: Int,
        totalReviewsCount: Int,
        masteredL3Count: Int,
        totalConceptCount: Int,
        onCommitProfile: @escaping () -> Void
    ) {
        self._displayName = displayName
        self._dailyTargetMinutes = dailyTargetMinutes
        self._preferredAudience = preferredAudience
        self.streakDays = streakDays
        self.totalReviewsCount = totalReviewsCount
        self.masteredL3Count = masteredL3Count
        self.totalConceptCount = totalConceptCount
        self.onCommitProfile = onCommitProfile
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.md) {
            WashiWeeklySealCertificateCard(
                learnerName: displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "知の探究者" : displayName,
                streakDays: streakDays,
                totalReviewsCount: totalReviewsCount,
                masteredL3Count: masteredL3Count,
                totalConceptCount: totalConceptCount
            )

            VStack(alignment: .leading, spacing: KataruSpacing.md) {
                Label("探究者プロフィールと学習目標", systemImage: "person.text.rectangle.fill")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.indigo)

                // 学习者署名
                VStack(alignment: .leading, spacing: 5) {
                    Text("書斎名義（鑑定票・エクスポートに印字）")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.inkSecondary)

                    TextField(
                        "",
                        text: $displayName,
                        prompt: Text("例：知の探究者").foregroundStyle(palette.inkTertiary)
                    )
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(palette.inkPrimary)
                    .onSubmit {
                        onCommitProfile()
                    }
                    .onChange(of: displayName) { _, _ in
                        onCommitProfile()
                    }
                    .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.sm)
                }

                WashiKeisenDivider(accentDot: false)

                // 每日目标学习分钟数
                VStack(alignment: .leading, spacing: KataruSpacing.xs) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("1日の学習目標時間")
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundStyle(palette.inkPrimary)
                            Text("FSRS 復習と60秒口述の合計目安")
                                .font(.system(size: 11.5))
                                .foregroundStyle(palette.inkTertiary)
                        }

                        Spacer()

                        HStack(spacing: 8) {
                            Button {
                                adjustTargetMinutes(by: -5)
                            } label: {
                                Image(systemName: "minus.circle.fill")
                                    .font(.system(size: 20))
                                    .foregroundStyle(dailyTargetMinutes > 5 ? palette.inkSecondary : palette.inkTertiary)
                            }
                            .buttonStyle(.plain)
                            .disabled(dailyTargetMinutes <= 5)

                            Text("\(dailyTargetMinutes)分")
                                .font(KataruTypography.monoMetric(size: 16))
                                .foregroundStyle(palette.vermilion)
                                .frame(minWidth: 50)

                            Button {
                                adjustTargetMinutes(by: 5)
                            } label: {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 20))
                                    .foregroundStyle(dailyTargetMinutes < 180 ? palette.vermilion : palette.inkTertiary)
                            }
                            .buttonStyle(.plain)
                            .disabled(dailyTargetMinutes >= 180)
                        }
                    }

                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 66), spacing: 6)],
                        spacing: 6
                    ) {
                        ForEach([15, 25, 35, 45, 60], id: \.self) { minutes in
                            let isChosen = (dailyTargetMinutes == minutes)
                            Button {
                                withAnimation(KataruMotion.snappySpring) {
                                    dailyTargetMinutes = minutes
                                }
                                onCommitProfile()
                            } label: {
                                Text("\(minutes)分/日")
                                    .font(KataruTypography.monoMetric(size: 11))
                                    .foregroundStyle(isChosen ? palette.onAccentInk : palette.inkSecondary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule(style: .continuous)
                                            .fill(isChosen ? palette.vermilion : palette.sunken)
                                    )
                            }
                            .buttonStyle(TactilePressButtonStyle())
                        }
                    }
                }

                WashiKeisenDivider(accentDot: false)

                // 默认假想听众层级
                VStack(alignment: .leading, spacing: KataruSpacing.xs) {
                    Text("新規ノート作成時の想定聴衆（三眼診断基準）")
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(palette.inkPrimary)

                    LazyVGrid(
                        columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)],
                        spacing: 8
                    ) {
                        ForEach(AudienceLevel.allCases) { level in
                            let isSelected = (preferredAudience == level)
                            Button {
                                withAnimation(KataruMotion.snappySpring) {
                                    preferredAudience = level
                                }
                                onCommitProfile()
                            } label: {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(level.japaneseTitle)
                                        .font(.system(size: 12.5, weight: .bold))
                                        .foregroundStyle(isSelected ? palette.onAccentInk : palette.inkPrimary)
                                    Text("漢字上限 \(Int((level.maxRecommendedKanjiRatio * 100).rounded()))%・\(level.maxRecommendedSentenceLength)字以内")
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(isSelected ? palette.onAccentInk.opacity(0.9) : palette.inkTertiary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(10)
                                .background(
                                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                        .fill(isSelected ? palette.indigo : palette.sunken)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                                .strokeBorder(isSelected ? palette.indigo : palette.hairline, lineWidth: 1)
                                        )
                                )
                            }
                            .buttonStyle(TactilePressButtonStyle())
                        }
                    }
                }
            }
            .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
        }
    }

    private func adjustTargetMinutes(by delta: Int) {
        let next = min(180, max(5, dailyTargetMinutes + delta))
        guard next != dailyTargetMinutes else { return }
        withAnimation(KataruMotion.snappySpring) {
            dailyTargetMinutes = next
        }
        onCommitProfile()
    }
}
