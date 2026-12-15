import SwiftUI
import WidgetKit

/// 【职责说明】：`systemSmall` 小尺寸和纸墨黑小组件视图（展示今日待复盘大号等宽数字、L3 进度环与连续学习天数）。
/// 【设计模式】：展示组件 (Small Family Widget View)。
/// 【设计原则】：遵循单一职责原则(SRP)与高对比度双模式语义设计。
public struct SmallPromptWidgetView: View {
    @Environment(\.colorScheme) private var colorScheme
    private let snapshot: SharedWidgetSnapshot

    /// 初始化 Small 尺寸小组件视图。
    ///
    /// 【业务意图】：在有限的 2×2 桌面空间内以零杂讯传递「今日还剩几张要讲透」与「当前 L3 达成率」。
    /// 【边界条件】：当 `dueReviewCount == 0` 时显示常磐绿完成态徽标而非红色催促态。
    /// 【副作用说明】：纯声明式视图渲染。
    public init(snapshot: SharedWidgetSnapshot) {
        self.snapshot = snapshot
    }

    public var body: some View {
        let palette = WidgetThemePalette.resolve(for: colorScheme)
        let dueCount = snapshot.dueReviewCount
        let isCompleted = (dueCount == 0)

        VStack(alignment: .leading, spacing: 0) {
            // 顶部：微型朱印 + 连续天数胶囊
            HStack(spacing: 4) {
                WidgetHankoSealView(
                    character: "語",
                    palette: palette,
                    tintColor: palette.vermilion,
                    isFilled: true,
                    size: 20,
                    seed: 41
                )

                Spacer(minLength: 2)

                WidgetStreakBadge(streakDays: snapshot.streakDays, palette: palette, compact: true)
            }

            Spacer(minLength: 4)

            // 中央核心焦点：今日待复盘大号等宽数字
            VStack(alignment: .leading, spacing: 1) {
                Text(WidgetJapaneseFormatter.dueStatusCaption(count: dueCount))
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(isCompleted ? palette.evergreen : palette.inkSecondary)
                    .lineLimit(1)

                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    if isCompleted {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(palette.evergreen)
                        Text("達成")
                            .font(.system(size: 20, weight: .bold, design: .serif))
                            .foregroundStyle(palette.inkPrimary)
                    } else {
                        Text("\(dueCount)")
                            .font(.system(size: 38, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(palette.vermilion)
                            .minimumScaleFactor(0.75)
                            .lineLimit(1)
                        Text("件")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(palette.inkSecondary)
                    }
                }
            }

            Spacer(minLength: 4)

            // 底部：L3 进度环 + 掌握概念比与学科短标签
            HStack(spacing: 8) {
                WidgetMasteryRing(
                    progress: snapshot.masteryRatio,
                    palette: palette,
                    accentColor: palette.evergreen,
                    size: 40,
                    lineWidth: 4.5,
                    subtitle: "L3"
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text("L3 \(snapshot.masteredL3Count)/\(snapshot.totalConceptCount)")
                        .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(palette.inkPrimary)
                        .lineLimit(1)

                    Text(snapshot.featuredConceptTitle)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(palette.inkSecondary)
                        .lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(14)
        .containerBackground(for: .widget) {
            WidgetWashiBackgroundView(palette: palette, seed: 101)
        }
        .widgetURL(WidgetDeepLink.recall)
    }
}
