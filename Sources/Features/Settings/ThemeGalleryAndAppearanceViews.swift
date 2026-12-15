import SwiftUI

/// 【职责说明】：4 套明暗双模式主题（和紙と墨 / 藍染と月 / 苔寺と玄 / 書斎セピア）双色缩略卡片画廊。
/// 【设计模式】：抽象工厂可视化选择器 (Abstract Factory Gallery View)。
/// 【设计原则】：遵循开闭原则(OCP)与依赖倒置原则(DIP)，所有缩略色值直接实时取自 `ThemeFactoryRegistry`。
public struct ThemePreviewGallerySection: View {
    @Environment(\.kataruPalette) private var palette
    private let selectedFlavor: ThemeFlavor
    private let onSelectFlavor: (ThemeFlavor) -> Void

    /// 初始化双色主题画廊视图。
    ///
    /// 【业务意图】：在同一卡片上直观并列呈现每套主题在「昼光（ライト）」与「深夜書斎（ダーク）」下的真实纸墨效果。
    /// 【边界条件】：遍历全部 `ThemeFlavor.allCases`，自动适应单列与双列布局。
    /// 【副作用说明】：纯视图渲染，点选某主题时触发外部状态更新。
    public init(
        selectedFlavor: ThemeFlavor,
        onSelectFlavor: @escaping (ThemeFlavor) -> Void
    ) {
        self.selectedFlavor = selectedFlavor
        self.onSelectFlavor = onSelectFlavor
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Label("和紙・墨黒 4テーマギャラリー", systemImage: "paintpalette.fill")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.vermilion)

                Spacer()

                Text("明暗デュアル対応")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(palette.inkTertiary)
            }

            Text("各テーマの「昼光（左）」と「深夜書斎（右）」の紙面サンプルを並べて比較し、タップ一つで書斎全体を切り替えられます。")
                .font(.system(size: 12))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(3.5)
                .fixedSize(horizontal: false, vertical: true)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: KataruSpacing.sm),
                    GridItem(.flexible(), spacing: KataruSpacing.sm)
                ],
                spacing: KataruSpacing.sm
            ) {
                ForEach(ThemeFlavor.allCases) { flavor in
                    ThemeDualModeThumbnailCard(
                        audit: ThemeFlavorDualAudit(flavor: flavor),
                        isSelected: selectedFlavor == flavor
                    ) {
                        onSelectFlavor(flavor)
                    }
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }
}

/// 【职责说明】：单套主题的双模式微缩纸墨样张卡片，实时展示 Light 与 Dark 纸面对比、五色墨点与 WCAG 对比度徽章。
/// 【设计模式】：微缩标本卡片 (Dual Specimen Card)。
/// 【设计原则】：遵循单一职责原则(SRP)，严格使用该主题工厂生成的真实色值而非硬编码常量。
private struct ThemeDualModeThumbnailCard: View {
    @Environment(\.kataruPalette) private var activePalette
    let audit: ThemeFlavorDualAudit
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        let light = audit.lightPalette
        let dark = audit.darkPalette

        Button(action: onTap) {
            VStack(alignment: .leading, spacing: KataruSpacing.xs) {
                // 双模式微缩纸面预览：左半昼光和纸 + 右半深夜墨纸
                HStack(spacing: 0) {
                    miniaturePaperHalf(
                        palette: light,
                        modeLabel: "昼",
                        kanjiGlyph: "語",
                        isLeft: true
                    )

                    Rectangle()
                        .fill(activePalette.hairline)
                        .frame(width: 1)

                    miniaturePaperHalf(
                        palette: dark,
                        modeLabel: "夜",
                        kanjiGlyph: "墨",
                        isLeft: false
                    )
                }
                .frame(height: 88)
                .clipShape(RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .strokeBorder(
                            isSelected ? activePalette.vermilion : activePalette.hairline,
                            lineWidth: isSelected ? 1.6 : 0.9
                        )
                )

                // 标题与选中印章
                HStack(alignment: .center, spacing: 6) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(audit.flavor.japaneseTitle)
                            .font(.system(size: 13.5, weight: .bold, design: .serif))
                            .foregroundStyle(activePalette.inkPrimary)
                            .lineLimit(1)

                        Text(audit.flavor.japaneseSubtitle)
                            .font(.system(size: 10.5))
                            .foregroundStyle(activePalette.inkSecondary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }

                    Spacer(minLength: 2)

                    if isSelected {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(activePalette.vermilion)
                    }
                }

                // 五大日本传统色彩圆点 + WCAG 实测对比度
                HStack(spacing: 5) {
                    swatchDot(light.vermilion)
                    swatchDot(light.indigo)
                    swatchDot(light.evergreen)
                    swatchDot(light.ochre)
                    swatchDot(light.crimson)

                    Spacer(minLength: 4)

                    Text(WCAGContrastAnalyzer.formattedRatingBadge(ratio: min(audit.lightBodyContrast, audit.darkBodyContrast)))
                        .font(KataruTypography.monoMetric(size: 9.5))
                        .foregroundStyle(activePalette.evergreen)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule(style: .continuous)
                                .fill(activePalette.evergreenSoft)
                        )
                }
            }
            .padding(KataruSpacing.xs)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                    .fill(isSelected ? activePalette.vermilionSoft.opacity(0.45) : activePalette.surfaceElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                            .strokeBorder(isSelected ? activePalette.vermilion : activePalette.hairline, lineWidth: isSelected ? 1.5 : 0.9)
                    )
            )
        }
        .buttonStyle(TactilePressButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(audit.flavor.japaneseTitle)テーマ、\(isSelected ? "選択中" : "未選択")")
    }

    private func miniaturePaperHalf(
        palette specimenPalette: KataruPalette,
        modeLabel: String,
        kanjiGlyph: String,
        isLeft: Bool
    ) -> some View {
        ZStack {
            specimenPalette.canvas

            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(modeLabel)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(specimenPalette.onAccentInk)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(
                            Capsule(style: .continuous)
                                .fill(isLeft ? specimenPalette.indigo : specimenPalette.vermilion)
                        )

                    Spacer()

                    Circle()
                        .fill(specimenPalette.vermilion)
                        .frame(width: 6, height: 6)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 4) {
                        Text(kanjiGlyph)
                            .font(.system(size: 13, weight: .bold, design: .serif))
                            .foregroundStyle(specimenPalette.inkPrimary)

                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(specimenPalette.inkPrimary.opacity(0.75))
                            .frame(width: 28, height: 3.5)
                    }

                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(specimenPalette.inkSecondary.opacity(0.55))
                        .frame(height: 2.5)

                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(specimenPalette.indigo.opacity(0.65))
                        .frame(width: 34, height: 2.5)
                }
                .padding(6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(specimenPalette.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(specimenPalette.hairline, lineWidth: 0.7)
                        )
                )
            }
            .padding(7)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func swatchDot(_ color: Color) -> some View {
        Circle()
            .fill(color)
            .frame(width: 9, height: 9)
            .overlay(
                Circle()
                    .strokeBorder(activePalette.hairline, lineWidth: 0.5)
            )
    }
}

/// 【职责说明】：外观明暗切换控制区块（使用定制滑动游标分段器切换「システム連動」「ライト」「ダーク」）。
/// 【设计模式】：受控策略切换视图 (Appearance Mode Switcher)。
/// 【设计原则】：遵循单一职责原则(SRP)与反系统灰色分段控件红线。
public struct AppearancePreferenceSection: View {
    @Environment(\.kataruPalette) private var palette
    @Binding private var appearancePreference: AppearancePreference
    private let activeFlavor: ThemeFlavor
    private let onChanged: (AppearancePreference) -> Void

    /// 初始化外观明暗模式切换区块。
    ///
    /// 【业务意图】：提供「システム連動 / ライト / ダーク」即时切换并向用户说明当前生效状态。
    /// 【边界条件】：切换时立即反馈触觉并通知上层持久化。
    /// 【副作用说明】：变更 `appearancePreference` 绑定状态。
    public init(
        appearancePreference: Binding<AppearancePreference>,
        activeFlavor: ThemeFlavor,
        onChanged: @escaping (AppearancePreference) -> Void
    ) {
        self._appearancePreference = appearancePreference
        self.activeFlavor = activeFlavor
        self.onChanged = onChanged
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Label("外観モード（昼光 / 深夜書斎）", systemImage: palette.isDark ? "moon.stars.fill" : "sun.max.fill")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.indigo)

                Spacer()

                Text(palette.isDark ? "現在：墨黒モード" : "現在：和紙モード")
                    .font(KataruTypography.tagBadge())
                    .foregroundStyle(palette.vermilion)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule(style: .continuous).fill(palette.vermilionSoft))
            }

            KataruSegmentedControl(
                options: AppearancePreference.allCases,
                selection: $appearancePreference,
                titleProvider: { preferenceShortLabel($0) },
                iconProvider: { preferenceSymbol($0) },
                accentTone: .vermilion,
                onChanged: onChanged
            )

            Text(appearanceExplanation)
                .font(.system(size: 12))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(3)
                .editorialCallout(accentColor: palette.indigo)
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func preferenceShortLabel(_ pref: AppearancePreference) -> String {
        switch pref {
        case .system: return "システム連動"
        case .light: return "ライト"
        case .dark: return "ダーク"
        }
    }

    private func preferenceSymbol(_ pref: AppearancePreference) -> String {
        switch pref {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }

    private var appearanceExplanation: String {
        switch appearancePreference {
        case .system:
            return "端末の昼夜設定に合わせて「\(activeFlavor.japaneseTitle)」の和紙（昼）と墨黒（夜）を自動切り替えします。"
        case .light:
            return "「\(activeFlavor.japaneseTitle)」の昼光和紙パレットを常に固定表示します。日中の読書や精読に最適です。"
        case .dark:
            return "「\(activeFlavor.japaneseTitle)」の深夜書斎パレットを常に固定表示します。暗所でも眩しさを抑えつつ高い判読性を保ちます。"
        }
    }
}
