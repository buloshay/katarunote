import WidgetKit
import SwiftUI

/// 【职责说明】：桌面 Widget 时间线条目模型，携带渲染日期与共享容器内的最新日语学习快照。
/// 【设计模式】：WidgetKit TimelineEntry 值对象。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 并发安全契约(`Sendable`)。
struct KataruWidgetEntry: TimelineEntry, Sendable {
    /// 该时间线条目生效的目标时间戳。
    let date: Date
    /// 来自主应用共享容器的日语学习快照。
    let snapshot: SharedWidgetSnapshot
}

/// 【职责说明】：桌面 Widget 时间线提供器，负责加载共享快照并规划日间周期刷新与跨零点刷新策略。
/// 【设计模式】：适配器模式 (Adapter) + 调度策略。
/// 【设计原则】：遵循依赖倒置原则(DIP)与里氏替换原则(LSP)，在无共享容器权限的模拟器环境中稳健回退展示样本。
struct KataruTimelineProvider: TimelineProvider {
    /// 提供小组件占位符视图所需的瞬时日语条目。
    ///
    /// 【业务意图】：在用户添加小组件或系统首次预渲染时呈现美观完整的「和紙と墨」示例。
    /// 【边界条件】：不触碰磁盘或复杂计算，毫秒级返回固定采样数据。
    /// 【副作用说明】：无副作用。
    func placeholder(in context: Context) -> KataruWidgetEntry {
        KataruWidgetEntry(date: Date(), snapshot: .fallbackSample)
    }

    /// 提供 Widget 预览画廊及瞬时快照所需条目。
    ///
    /// 【业务意图】：预览阶段使用示例快照保证展示质感，桌面运行态读取真实 `SharedWidgetStore`。
    /// 【边界条件】：`context.isPreview` 为真且存储尚无数据时安全回退至 `fallbackSample`。
    /// 【副作用说明】：只读访问 `SharedWidgetStore`。
    func getSnapshot(in context: Context, completion: @escaping (KataruWidgetEntry) -> Void) {
        let snapshot = context.isPreview ? .fallbackSample : SharedWidgetStore.load()
        completion(KataruWidgetEntry(date: Date(), snapshot: snapshot))
    }

    /// 生成包含当前时刻与下一个跨日零点的时间线刷新计划。
    ///
    /// 【业务意图】：保证每日复盘计数与「本日の日報」日期标题在凌晨准时换日并每 30 分钟同步一次。
    /// 【边界条件】：若日历计算异常则回退固定 30 分钟间隔。
    /// 【副作用说明】：只读访问 `SharedWidgetStore`。
    func getTimeline(in context: Context, completion: @escaping (Timeline<KataruWidgetEntry>) -> Void) {
        let now = Date()
        let snapshot = SharedWidgetStore.load()
        let calendar = Calendar(identifier: .gregorian)

        var entries: [KataruWidgetEntry] = [
            KataruWidgetEntry(date: now, snapshot: snapshot)
        ]

        // 预设次日零点 00:05 的时间线条目，确保日本日期星期标签跨日自动切换
        if let tomorrowStart = calendar.nextDate(
            after: now,
            matching: DateComponents(hour: 0, minute: 5),
            matchingPolicy: .nextTime
        ) {
            entries.append(KataruWidgetEntry(date: tomorrowStart, snapshot: snapshot))
        }

        let thirtyMinLater = calendar.date(byAdding: .minute, value: 30, to: now) ?? now.addingTimeInterval(1800)
        completion(Timeline(entries: entries, policy: .after(thirtyMinLater)))
    }
}

/// 【职责说明】：根据桌面小组件当前分配尺寸（Small / Medium / Large）自适应分派对应和纸墨黑专版排版视图。
/// 【设计模式】：策略路由容器 (Adaptive Family Router View)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)。
struct KataruAdaptiveWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: KataruWidgetEntry

    var body: some View {
        switch family {
        case .systemSmall:
            SmallPromptWidgetView(snapshot: entry.snapshot)
        case .systemMedium:
            MediumPromptWidgetView(snapshot: entry.snapshot)
        case .systemLarge:
            LargeDailyReportWidgetView(snapshot: entry.snapshot, referenceDate: entry.date)
        default:
            MediumPromptWidgetView(snapshot: entry.snapshot)
        }
    }
}

/// 【职责说明】：KataruNote（語るノート）WidgetExtension 唯一入口 Bundle。
/// 【设计模式】：WidgetKit 组合根 (WidgetBundle Entry)。
/// 【设计原则】：遵循单一职责原则(SRP)。
@main
struct KataruNoteWidgetsBundle: WidgetBundle {
    var body: some Widget {
        KataruDailyPromptWidget()
    }
}

/// 【职责说明】：支持 Small / Medium / Large 三尺寸自适应和纸・墨黑双模式的每日费曼问答与日报桌面小组件。
/// 【设计模式】：Widget 声明器 (Widget Configuration)。
/// 【设计原则】：遵循单一职责原则(SRP)与 100% 日语原生文案红线。
struct KataruDailyPromptWidget: Widget {
    let kind: String = "KataruDailyPromptWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: KataruTimelineProvider()) { entry in
            KataruAdaptiveWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("語るノート・今日の問い")
        .description("白紙で説明すべき概念・本日の復習件数・L3達成進捗を和紙と墨のデザインで表示します。")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}
