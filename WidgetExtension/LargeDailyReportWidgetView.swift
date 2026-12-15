import SwiftUI
import WidgetKit

/// 【职责说明】：`systemLarge` 大尺寸完整日语日报卡片小组件（聚合今日問い、全体 L3 达成进度条、连续日数印章、待复盘指标与多深链直达按钮）。
/// 【设计模式】：日报版面编排视图 (Large Editorial Report Widget View)。
/// 【设计原则】：遵循单一职责原则(SRP)、Bear × MarginNote 呼吸感排版与双模式高对比规范。
public struct LargeDailyReportWidgetView: View {
    @Environment(\.colorScheme) private var colorScheme
    private let snapshot: SharedWidgetSnapshot
    private let referenceDate: Date

    /// 初始化 Large 尺寸日报小组件视图。
    ///
    /// 【业务意图】：在桌面大卡片呈现每日一问、整体掌握度曲线位置与一键进入「白紙ゼロ再現」或「忘却曲線・分析」的清晰入口。
    /// 【边界条件】：针对不同屏幕缩放限制文本行数防止底部深链按钮被挤压截断。
    /// 【副作用说明】：纯声明式视图渲染。
    public init(snapshot: SharedWidgetSnapshot, referenceDate: Date = Date()) {
        self.snapshot = snapshot
        self.referenceDate = referenceDate
    }

    public var body: some View {
        let palette = WidgetThemePalette.resolve(for: colorScheme)
        let masteryAccent = palette.masteryAccent(for: snapshot.featuredMasteryLabel)
        let masterySoft = palette.masterySoftBackground(for: snapshot.featuredMasteryLabel)

        VStack(alignment: .leading, spacing: 10) {
            // 1. 顶部报纸题头（日期、品牌朱印、连续日数与待复盘计数）
            HStack(alignment: .center, spacing: 8) {
                WidgetHankoSealView(
                    character: "語",
                    palette: palette,
                    tintColor: palette.vermilion,
                    isFilled: true,
                    size: 28,
                    seed: 303
                )

                VStack(alignment: .leading, spacing: 1) {
                    Text("語るノート・本日の日報")
                        .font(.system(size: 13.5, weight: .bold, design: .serif))
                        .foregroundStyle(palette.inkPrimary)
                    Text(WidgetJapaneseFormatter.monthDayWeekday(referenceDate))
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(palette.inkSecondary)
                }

                Spacer(minLength: 4)

                WidgetStreakBadge(streakDays: snapshot.streakDays, palette: palette, compact: false)
            }

            WidgetWashiDivider(palette: palette, showCenterDot: true)

            // 2. 今日「白紙で語る」焦点提问主卡
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 6) {
                    Label("本日の「白紙で語る」問い", systemImage: "sparkles")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(palette.vermilion)

                    Spacer()

                    Text(snapshot.featuredDisciplineTitle)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(palette.indigo)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2.5)
                        .background(Capsule(style: .continuous).fill(palette.indigoSoft))

                    Text(snapshot.featuredMasteryLabel)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(masteryAccent)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2.5)
                        .background(Capsule(style: .continuous).fill(masterySoft))
                }

                Text(snapshot.featuredConceptTitle)
                    .font(.system(size: 18, weight: .bold, design: .serif))
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(2)

                HStack(alignment: .top, spacing: 8) {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(palette.vermilion)
                        .frame(width: 3)
                        .padding(.vertical, 2)

                    Text(snapshot.featuredPromptQuestion)
                        .font(.system(size: 12.5, weight: .regular))
                        .foregroundStyle(palette.inkSecondary)
                        .lineSpacing(3.5)
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                }
                .padding(9)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(palette.sunken.opacity(palette.isDark ? 0.85 : 0.72))
                )
            }
            .padding(11)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(palette.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .strokeBorder(palette.hairline, lineWidth: 1.0)
                    )
            )

            // 3. 中部双指标小磁贴（待复盘数 + 连续印章）＋ 全体 L3 达成进度条
            HStack(spacing: 8) {
                metricBox(
                    palette: palette,
                    title: "本日の復習待ち",
                    value: snapshot.dueReviewCount == 0 ? "完了" : "\(snapshot.dueReviewCount)件",
                    accent: snapshot.dueReviewCount == 0 ? palette.evergreen : palette.vermilion
                )

                metricBox(
                    palette: palette,
                    title: "L3 達人認定",
                    value: "\(snapshot.masteredL3Count)概念",
                    accent: palette.evergreen
                )

                metricBox(
                    palette: palette,
                    title: "連続思考記録",
                    value: "\(snapshot.streakDays)日",
                    accent: palette.ochre
                )
            }

            WidgetSegmentedMasteryBar(
                masteredL3Count: snapshot.masteredL3Count,
                totalCount: snapshot.totalConceptCount,
                palette: palette
            )
            .padding(.horizontal, 2)

            Spacer(minLength: 2)

            // 4. 底部深链行动按钮（直达 katarunote://recall 与 katarunote://review）
            HStack(spacing: 8) {
                Link(destination: WidgetDeepLink.recall) {
                    HStack(spacing: 6) {
                        Image(systemName: "pencil.and.outline")
                            .font(.system(size: 12, weight: .bold))
                        Text(snapshot.dueReviewCount > 0
                            ? "白紙で講義を始める（\(snapshot.dueReviewCount)件）"
                            : "白紙ゼロ再現で磨く")
                            .font(.system(size: 12, weight: .bold))
                            .lineLimit(1)
                    }
                    .foregroundStyle(palette.onAccentInk)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(palette.vermilion)
                    )
                }

                Link(destination: WidgetDeepLink.review) {
                    HStack(spacing: 4) {
                        Image(systemName: "chart.xyaxis.line")
                            .font(.system(size: 11.5, weight: .semibold))
                        Text("分析")
                            .font(.system(size: 11.5, weight: .bold))
                    }
                    .foregroundStyle(palette.indigo)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(palette.indigoSoft)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(palette.indigo.opacity(0.35), lineWidth: 0.9)
                            )
                    )
                }
            }

            HStack {
                Text("タップして白紙再現アリーナへ直行")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(palette.inkTertiary)
                Spacer()
                Text("同期 \(WidgetJapaneseFormatter.hourMinute(snapshot.updatedAt))")
                    .font(.system(size: 9.5, weight: .medium, design: .rounded).monospacedDigit())
                    .foregroundStyle(palette.inkTertiary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(15)
        .containerBackground(for: .widget) {
            WidgetWashiBackgroundView(palette: palette, seed: 309)
        }
        .widgetURL(WidgetDeepLink.recall)
    }

    private func metricBox(
        palette: WidgetThemePalette,
        title: String,
        value: String,
        accent: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(palette.inkSecondary)
                .lineLimit(1)

            Text(value)
                .font(.system(size: 14.5, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(accent)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(palette.surfaceElevated)
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 0.8)
                )
        )
    }
}
