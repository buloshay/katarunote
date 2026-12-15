import SwiftUI
import WidgetKit

/// 【职责说明】：`systemMedium` 中尺寸桌面小组件视图（展示今日「白紙で語る」概念标题、核心提问、L3 进度环与朱印直达复习按钮）。
/// 【设计模式】：双栏卡片小组件 (Medium Family Widget View)。
/// 【设计原则】：遵循单一职责原则(SRP)、双模式色彩隔离与和纸质感。
public struct MediumPromptWidgetView: View {
    @Environment(\.colorScheme) private var colorScheme
    private let snapshot: SharedWidgetSnapshot

    /// 初始化 Medium 尺寸小组件视图。
    ///
    /// 【业务意图】：无需打开 App 即可在桌面思考今日费曼核心一问，一键点击朱印 CTA 直达「白紙ゼロ再現」。
    /// 【边界条件】：提问文本超长时安全截断至 3 行并保留阅读呼吸边距；深色模式下强化卡片边界线条。
    /// 【副作用说明】：纯声明式视图渲染。
    public init(snapshot: SharedWidgetSnapshot) {
        self.snapshot = snapshot
    }

    public var body: some View {
        let palette = WidgetThemePalette.resolve(for: colorScheme)
        let masteryAccent = palette.masteryAccent(for: snapshot.featuredMasteryLabel)
        let masterySoft = palette.masterySoftBackground(for: snapshot.featuredMasteryLabel)

        HStack(spacing: 12) {
            // 左侧主内容区：学科标签 + 概念标题 + 核心提问卡片
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Text(snapshot.featuredDisciplineTitle)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(palette.indigo)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2.5)
                        .background(
                            Capsule(style: .continuous)
                                .fill(palette.indigoSoft)
                        )
                        .lineLimit(1)

                    Text(snapshot.featuredMasteryLabel)
                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                        .foregroundStyle(masteryAccent)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2.5)
                        .background(
                            Capsule(style: .continuous)
                                .fill(masterySoft)
                        )
                        .lineLimit(1)

                    Spacer(minLength: 0)
                }

                Text(snapshot.featuredConceptTitle)
                    .font(.system(size: 15.5, weight: .bold, design: .serif))
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(1)

                // 带左侧朱印竖线的核心問い引文槽
                HStack(alignment: .top, spacing: 6) {
                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                        .fill(palette.vermilion)
                        .frame(width: 2.5)
                        .padding(.vertical, 2)

                    Text(snapshot.featuredPromptQuestion)
                        .font(.system(size: 11.5, weight: .regular))
                        .foregroundStyle(palette.inkSecondary)
                        .lineSpacing(2.5)
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(palette.surface.opacity(palette.isDark ? 0.85 : 0.92))
                        .overlay(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .strokeBorder(palette.hairline, lineWidth: 0.8)
                        )
                )
            }

            // 右侧仪表与朱印复习直达列
            VStack(spacing: 7) {
                WidgetStreakBadge(streakDays: snapshot.streakDays, palette: palette, compact: true)

                WidgetMasteryRing(
                    progress: snapshot.masteryRatio,
                    palette: palette,
                    accentColor: palette.evergreen,
                    size: 50,
                    lineWidth: 5,
                    subtitle: "L3"
                )

                Spacer(minLength: 0)

                Link(destination: WidgetDeepLink.recall) {
                    VStack(spacing: 1) {
                        HStack(spacing: 3) {
                            Image(systemName: "pencil.and.outline")
                                .font(.system(size: 10, weight: .bold))
                            Text("白紙復習")
                                .font(.system(size: 11, weight: .bold))
                        }
                        if snapshot.dueReviewCount > 0 {
                            Text("あと \(snapshot.dueReviewCount)件")
                                .font(.system(size: 9.5, weight: .semibold, design: .rounded).monospacedDigit())
                                .opacity(0.92)
                        } else {
                            Text("任意演習")
                                .font(.system(size: 9.5, weight: .semibold))
                                .opacity(0.92)
                        }
                    }
                    .foregroundStyle(palette.onAccentInk)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6.5)
                    .padding(.horizontal, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(palette.vermilion)
                    )
                }
            }
            .frame(width: 96)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(14)
        .containerBackground(for: .widget) {
            WidgetWashiBackgroundView(palette: palette, seed: 202)
        }
        .widgetURL(WidgetDeepLink.recall)
    }
}
