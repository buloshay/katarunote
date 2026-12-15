import SwiftUI

/// 【职责说明】：全局设计与排版度量令牌（间距、圆角、线宽、动效时序与日语文字层级）。
/// 【设计模式】：设计令牌命名空间 (Design Tokens)。
/// 【设计原则】：遵循单一职责原则(SRP)与代码复用原则(DRY)，保证 iPhone 与 iPad 全应用网格精准对齐。
public enum KataruSpacing {
    public static let xxs: CGFloat = 4
    public static let xs: CGFloat = 8
    public static let sm: CGFloat = 12
    public static let md: CGFloat = 16
    public static let lg: CGFloat = 20
    public static let xl: CGFloat = 24
    public static let xxl: CGFloat = 32
    public static let sectionGap: CGFloat = 28
}

/// 【职责说明】：全局圆角半径令牌。
/// 【设计模式】：设计令牌。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum KataruRadius {
    public static let pill: CGFloat = 999
    public static let micro: CGFloat = 6
    public static let well: CGFloat = 12
    public static let card: CGFloat = 16
    public static let sheet: CGFloat = 22
    public static let node: CGFloat = 14
}

/// 【职责说明】：日语组版字体令牌工厂（结合衬线权威感、无衬线可读性与等宽数值稳定度）。
/// 【设计模式】：静态字体工厂 (Typography Scale)。
/// 【设计原则】：遵循单一职责原则(SRP)，支持用户动态调整字号倍数。
public enum KataruTypography {
    /// 生成主屏衬线大标题字体。
    ///
    /// 【业务意图】：赋予书斋首屏及概念主标题如和纸出版物般的视觉权威感。
    /// 【边界条件】：`scale` 建议处于 `0.85...1.4`，越界值按原比例应用。
    /// 【副作用说明】：纯函数无副作用。
    public static func editorialHero(scale: Double = 1.0) -> Font {
        .system(size: 30 * scale, weight: .bold, design: .serif)
    }

    /// 生成次级专题与章节衬线标题字体。
    ///
    /// 【业务意图】：区分文献原典标题、卡片大纲名与正文内容层次。
    /// 【边界条件】：`scale` 为正数倍率，默认 `1.0`。
    /// 【副作用说明】：纯函数无副作用。
    public static func editorialTitle(scale: Double = 1.0) -> Font {
        .system(size: 21 * scale, weight: .semibold, design: .serif)
    }

    /// 生成信息卡片正文标题字体。
    ///
    /// 【业务意图】：为概念列表、图谱节点及诊断面板标题提供高辨识度无衬线排版。
    /// 【边界条件】：`scale` 为正数倍率，默认 `1.0`。
    /// 【副作用说明】：纯函数无副作用。
    public static func cardHeadline(scale: Double = 1.0) -> Font {
        .system(size: 16.5 * scale, weight: .semibold, design: .default)
    }

    /// 生成费曼口语化阐述及长文阅读日语正文字体。
    ///
    /// 【业务意图】：响应用户在设置中调节的正文字号（默认 `16pt`），确保长时间阅读护眼舒适。
    /// 【边界条件】：`baseSize` 推荐范围 `13...22`。
    /// 【副作用说明】：纯函数无副作用。
    public static func bodyJapanese(baseSize: Double = 16.0) -> Font {
        .system(size: baseSize, weight: .regular, design: .default)
    }

    /// 生成加粗强调日语子标题与交互标签字体。
    ///
    /// 【业务意图】：高亮核心概念陈述、检查点提问与操作引导语。
    /// 【边界条件】：`baseSize` 默认 `15.0`。
    /// 【副作用说明】：纯函数无副作用。
    public static func bodyStrong(baseSize: Double = 15.0) -> Font {
        .system(size: baseSize, weight: .semibold, design: .default)
    }

    /// 生成汉字顶部振假名（ルビ）微缩字体。
    ///
    /// 【业务意图】：与正文基线形成恰当比例落差，避免跨行碰撞。
    /// 【边界条件】：固定 `10pt` 中等字重。
    /// 【副作用说明】：纯函数无副作用。
    public static func rubyAnnotation() -> Font {
        .system(size: 10, weight: .medium, design: .default)
    }

    /// 生成区块眉题大写/紧凑标签字体。
    ///
    /// 【业务意图】：分隔三眼诊断分栏、侧栏分组与统计小节。
    /// 【边界条件】：固定 `11.5pt` 粗体。
    /// 【副作用说明】：纯函数无副作用。
    public static func sectionLabel() -> Font {
        .system(size: 11.5, weight: .bold, design: .default)
    }

    /// 生成带等宽数字的指标与评分读数字体。
    ///
    /// 【业务意图】：防止倒计时、汉字率与 FSRS 间隔天数变动时触发水平像素抖动。
    /// 【边界条件】：`size` 默认 `15`。
    /// 【副作用说明】：纯函数无副作用。
    public static func monoMetric(size: CGFloat = 15) -> Font {
        .system(size: size, weight: .semibold, design: .rounded).monospacedDigit()
    }

    /// 生成 60 秒口述演练大号等宽计时字体。
    ///
    /// 【业务意图】：在电梯讲演倒计时期间提供极高远距可读性与零横向抖动。
    /// 【边界条件】：`size` 默认 `30`。
    /// 【副作用说明】：纯函数无副作用。
    public static func monoTimer(size: CGFloat = 30) -> Font {
        .system(size: size, weight: .bold, design: .rounded).monospacedDigit()
    }

    /// 生成 Bear 风格嵌套 `#タグ` 与状态胶囊字体。
    ///
    /// 【业务意图】：保持高信息密度面板中胶囊标签的精致圆润外观。
    /// 【边界条件】：固定 `11.5pt`。
    /// 【副作用说明】：纯函数无副作用。
    public static func tagBadge() -> Font {
        .system(size: 11.5, weight: .medium, design: .rounded)
    }
}

/// 【职责说明】：微交互弹簧动效令牌。
/// 【设计模式】：动效配置常量。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum KataruMotion {
    public static let snappySpring = Animation.spring(response: 0.28, dampingFraction: 0.82)
    public static let gentleEase = Animation.easeInOut(duration: 0.22)
    public static let sealPulse = Animation.spring(response: 0.36, dampingFraction: 0.65)
}
