import SwiftUI
import Foundation

/// 【职责说明】：桌面小组件专用的和纸（昼光）・墨黑（夜）双模式语义调色板，严格对齐 `DESIGN.md` 色值体系并适配 WidgetKit 独立目标隔离编译约束。
/// 【设计模式】：语义调色板值对象 + 外观工厂 (Semantic Palette Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)，全小组件色值均源自此语义令牌，严禁硬编码 `Color.white` 或系统灰底。
public struct WidgetThemePalette: Sendable, Equatable {
    /// 主背景底色（和纸 `#F6F4EE` / 墨黑 `#11110F`）。
    public let canvas: Color
    /// 卡片纸面底色。
    public let surface: Color
    /// 高亮内嵌卡片纸面底色。
    public let surfaceElevated: Color
    /// 内凹槽与进度条底轨色。
    public let sunken: Color
    /// 1px 发丝描边与分割线色。
    public let hairline: Color
    /// 主要标题与高权重正文墨色。
    public let inkPrimary: Color
    /// 副标题与解释性正文墨色。
    public let inkSecondary: Color
    /// 元信息、更新时间与刻度辅助墨色。
    public let inkTertiary: Color
    /// 实心朱印/蓝染/常磐底纹上的高对比反色文字令牌（WCAG AA 达标）。
    public let onAccentInk: Color
    /// 朱印强调色（主行动按钮、L3 印章、今日提问亮点）。
    public let vermilion: Color
    /// 朱印柔淡衬底色。
    public let vermilionSoft: Color
    /// 蓝染强调色（学问、分析曲线与图表链接）。
    public let indigo: Color
    /// 蓝染柔淡衬底色。
    public let indigoSoft: Color
    /// 常磐强调色（达成进度、连续记录与安定状态）。
    public let evergreen: Color
    /// 常磐柔淡衬底色。
    public let evergreenSoft: Color
    /// 黄土强调色（待巩固提示与火候提醒）。
    public let ochre: Color
    /// 黄土柔淡衬底色。
    public let ochreSoft: Color
    /// 柔和纸面投影色（非纯黑硬影）。
    public let shadowColor: Color
    /// 是否处于深色墨黑模式。
    public let isDark: Bool

    /// 构建桌面小组件双模式语义调色板实例。
    ///
    /// 【业务意图】：将和纸昼光与松烟墨黑的所有语义色彩集中封装，保证 Small/Medium/Large 三尺寸视觉语言一致。
    /// 【边界条件】：所有前景色与背景色配比满足高可读性，避免深色模式下卡片糊成一团。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public init(
        canvas: Color,
        surface: Color,
        surfaceElevated: Color,
        sunken: Color,
        hairline: Color,
        inkPrimary: Color,
        inkSecondary: Color,
        inkTertiary: Color,
        onAccentInk: Color,
        vermilion: Color,
        vermilionSoft: Color,
        indigo: Color,
        indigoSoft: Color,
        evergreen: Color,
        evergreenSoft: Color,
        ochre: Color,
        ochreSoft: Color,
        shadowColor: Color,
        isDark: Bool
    ) {
        self.canvas = canvas
        self.surface = surface
        self.surfaceElevated = surfaceElevated
        self.sunken = sunken
        self.hairline = hairline
        self.inkPrimary = inkPrimary
        self.inkSecondary = inkSecondary
        self.inkTertiary = inkTertiary
        self.onAccentInk = onAccentInk
        self.vermilion = vermilion
        self.vermilionSoft = vermilionSoft
        self.indigo = indigo
        self.indigoSoft = indigoSoft
        self.evergreen = evergreen
        self.evergreenSoft = evergreenSoft
        self.ochre = ochre
        self.ochreSoft = ochreSoft
        self.shadowColor = shadowColor
        self.isDark = isDark
    }

    /// 昼光和纸模式调色板（`#F6F4EE` 越前和纸基调）。
    public static let washiLight = WidgetThemePalette(
        canvas: Color(widgetHex: 0xF6F4EE),
        surface: Color(widgetHex: 0xFFFFFF),
        surfaceElevated: Color(widgetHex: 0xFCFBF8),
        sunken: Color(widgetHex: 0xECE7DD),
        hairline: Color(widgetHex: 0xDDD6C9),
        inkPrimary: Color(widgetHex: 0x1C1B19),
        inkSecondary: Color(widgetHex: 0x5C574E),
        inkTertiary: Color(widgetHex: 0x736D63),
        onAccentInk: Color(widgetHex: 0xFAF8F3),
        vermilion: Color(widgetHex: 0xC83A2A),
        vermilionSoft: Color(widgetHex: 0xC83A2A, alpha: 0.11),
        indigo: Color(widgetHex: 0x224C7A),
        indigoSoft: Color(widgetHex: 0x224C7A, alpha: 0.11),
        evergreen: Color(widgetHex: 0x2C6E4D),
        evergreenSoft: Color(widgetHex: 0x2C6E4D, alpha: 0.11),
        ochre: Color(widgetHex: 0x995B0A),
        ochreSoft: Color(widgetHex: 0x995B0A, alpha: 0.12),
        shadowColor: Color(widgetHex: 0x1A1815, alpha: 0.08),
        isDark: false
    )

    /// 深夜墨黑书斋模式调色板（`#11110F` 松烟墨黑基调）。
    public static let sumiDark = WidgetThemePalette(
        canvas: Color(widgetHex: 0x11110F),
        surface: Color(widgetHex: 0x1A1916),
        surfaceElevated: Color(widgetHex: 0x24221E),
        sunken: Color(widgetHex: 0x282520),
        hairline: Color(widgetHex: 0x35312A),
        inkPrimary: Color(widgetHex: 0xF2EEE6),
        inkSecondary: Color(widgetHex: 0xB4AC9F),
        inkTertiary: Color(widgetHex: 0x8A8276),
        onAccentInk: Color(widgetHex: 0x11110F),
        vermilion: Color(widgetHex: 0xEC5E4C),
        vermilionSoft: Color(widgetHex: 0xEC5E4C, alpha: 0.18),
        indigo: Color(widgetHex: 0x629FE0),
        indigoSoft: Color(widgetHex: 0x629FE0, alpha: 0.18),
        evergreen: Color(widgetHex: 0x52B07E),
        evergreenSoft: Color(widgetHex: 0x52B07E, alpha: 0.18),
        ochre: Color(widgetHex: 0xE5A040),
        ochreSoft: Color(widgetHex: 0xE5A040, alpha: 0.18),
        shadowColor: Color(widgetHex: 0x050504, alpha: 0.45),
        isDark: true
    )

    /// 根据系统当前 `ColorScheme` 解析对应小组件调色板。
    ///
    /// 【业务意图】：跟随 iOS 桌面昼夜外观自动切换和纸与墨黑两套调色盘。
    /// 【边界条件】：未识别情况安全回退至 `washiLight`。
    /// 【副作用说明】：纯函数无副作用。
    public static func resolve(for colorScheme: ColorScheme) -> WidgetThemePalette {
        colorScheme == .dark ? .sumiDark : .washiLight
    }

    /// 根据快照掌握度标签前缀匹配语义颜色（L3 朱印 / L2 常磐 / L1 黄土 / L0 次要墨）。
    ///
    /// 【业务意图】：无需引入主工程 Domain 模块即可与主应用保持完全一致的 L0–L3 语义色彩映射。
    /// 【边界条件】：标签格式异常或为空时回退蓝染 `indigo`。
    /// 【副作用说明】：纯字符串前缀匹配，无副作用。
    public func masteryAccent(for label: String) -> Color {
        if label.hasPrefix("L3") { return vermilion }
        if label.hasPrefix("L2") { return evergreen }
        if label.hasPrefix("L1") { return ochre }
        if label.hasPrefix("L0") { return inkTertiary }
        return indigo
    }

    /// 根据快照掌握度标签前缀匹配柔和衬底色。
    ///
    /// 【业务意图】：为小组件内的掌握度胶囊徽章提供不刺眼的和纸/墨黑衬底。
    /// 【边界条件】：未知标签安全回退 `indigoSoft`。
    /// 【副作用说明】：纯函数无副作用。
    public func masterySoftBackground(for label: String) -> Color {
        if label.hasPrefix("L3") { return vermilionSoft }
        if label.hasPrefix("L2") { return evergreenSoft }
        if label.hasPrefix("L1") { return ochreSoft }
        if label.hasPrefix("L0") { return sunken }
        return indigoSoft
    }
}

/// 【职责说明】：小组件专用深度链接地址常量，精准对应主应用 `AppRouter.handleDeepLink` 路由表。
/// 【设计模式】：导航路由常量命名空间。
/// 【设计原则】：遵循单一职责原则(SRP)与最小知识原则(LoD)。
public enum WidgetDeepLink {
    /// 直达「白紙ゼロ再現」主动复盘页面。
    public static let recall = URL(string: "katarunote://recall")!
    /// 直达「復習＆習得インサイト」统计与忘却曲线面板。
    public static let review = URL(string: "katarunote://review")!
    /// 直达「執筆工房」编辑当前重点概念。
    public static let studio = URL(string: "katarunote://studio")!
    /// 直达「書斎」总览页面。
    public static let library = URL(string: "katarunote://library")!
}

/// 【职责说明】：小组件专属日语日期、时间与达成率格式化器。
/// 【设计模式】：无状态工具命名空间。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum WidgetJapaneseFormatter {
    private static let japaneseLocale = Locale(identifier: "ja_JP")

    /// 将日期格式化为带日语星期的完整日报日期（例：`12月8日(火)`）。
    ///
    /// 【业务意图】：在 Large 尺寸日报小组件顶栏展示标准日语手帐日期格式。
    /// 【边界条件】：始终锁定 `ja_JP` 区域避免系统英文星期泄漏。
    /// 【副作用说明】：纯格式化计算，无副作用。
    public static func monthDayWeekday(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = japaneseLocale
        formatter.dateFormat = "M月d日(E)"
        return formatter.string(from: date)
    }

    /// 将时间格式化为 24 小时制刷新印记（例：`15:22`）。
    ///
    /// 【业务意图】：标注小组件快照的最近更新时刻。
    /// 【边界条件】：固定 24 小时制补零格式。
    /// 【副作用说明】：纯格式化计算，无副作用。
    public static func hourMinute(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = japaneseLocale
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    /// 将 0.0~1.0 比例转化为四舍五入整数百分比文本（例：`39%`）。
    ///
    /// 【业务意图】：在进度环与进度条右侧显示稳定无小数抖动的日语百分比。
    /// 【边界条件】：输入钳制于 `[0.0, 1.0]`。
    /// 【副作用说明】：纯数值格式化，无副作用。
    public static func integerPercent(_ ratio: Double) -> String {
        let clamped = min(1.0, max(0.0, ratio.isFinite ? ratio : 0.0))
        return "\(Int((clamped * 100.0).rounded()))%"
    }

    /// 根据待复盘数量生成紧凑自然的日语状态副标题。
    ///
    /// 【业务意图】：当待复盘清零时给予鼓励而非生硬显示 `0件待ち`。
    /// 【边界条件】：负数安全钳位至 `0`。
    /// 【副作用说明】：纯函数无副作用。
    public static func dueStatusCaption(count: Int) -> String {
        let safe = max(0, count)
        if safe == 0 {
            return "本日の復習完了"
        } else if safe == 1 {
            return "あと1件で完了"
        } else {
            return "復習待ち概念"
        }
    }
}

public extension Color {
    /// 通过 24 位十六进制色值构建小组件 sRGB 颜色。
    ///
    /// 【业务意图】：确保 Widget 与主工程的 `DESIGN.md` 纸墨色值像素级一致。
    /// 【边界条件】：`alpha` 自动限制在 `0.0...1.0`。
    /// 【副作用说明】：纯值构造，无副作用。
    init(widgetHex: UInt32, alpha: Double = 1.0) {
        let r = Double((widgetHex >> 16) & 0xFF) / 255.0
        let g = Double((widgetHex >> 8) & 0xFF) / 255.0
        let b = Double(widgetHex & 0xFF) / 255.0
        let a = min(1.0, max(0.0, alpha))
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}
