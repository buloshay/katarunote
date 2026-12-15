import CoreTransferable
import Foundation
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// 【职责说明】：依据 WCAG 2.1 sRGB 相对亮度公式实时测算双模式调色板文字与强调色对比度。
/// 【设计模式】：无状态数学计算器 (Stateless Contrast Analyzer)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约，保证昼夜四套主题均通过客观可读性校验。
public enum WCAGContrastAnalyzer {
    /// 计算两个 SwiftUI `Color` 在 sRGB 色彩空间中的 WCAG 对比度（范围 `1.0 ... 21.0`）。
    ///
    /// 【业务意图】：用实时数值验证主题工厂生成的纸面底色、正文墨色与 `onAccentInk` 均符合无障碍阅读标准。
    /// 【边界条件】：若颜色提取 RGBA 分量失败则安全回退 `1.0`；忽略透明度叠算假设不透明前景/背景。
    /// 【副作用说明】：纯只读数学运算，无副作用。
    public static func contrastRatio(foreground: Color, background: Color) -> Double {
        let l1 = relativeLuminance(of: foreground)
        let l2 = relativeLuminance(of: background)
        let lighter = max(l1, l2)
        let darker = min(l1, l2)
        return (lighter + 0.05) / (darker + 0.05)
    }

    /// 计算单个颜色的 WCAG 2.1 相对亮度 `L`（`0.0 ... 1.0`）。
    ///
    /// 【业务意图】：执行 IEC 61966-2-1 分段伽马反变换以精确求得人眼感知亮度。
    /// 【边界条件】：通道分量钳位在 `0.0 ... 1.0`。
    /// 【副作用说明】：纯函数无副作用。
    public static func relativeLuminance(of color: Color) -> Double {
        let uiColor = UIColor(color)
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        guard uiColor.getRed(&r, green: &g, blue: &b, alpha: &a) else {
            return 0.5
        }
        let linR = linearizeChannel(Double(min(1, max(0, r))))
        let linG = linearizeChannel(Double(min(1, max(0, g))))
        let linB = linearizeChannel(Double(min(1, max(0, b))))
        return 0.2126 * linR + 0.7152 * linG + 0.0722 * linB
    }

    /// 格式化对比度评级标签（日语友好的 `AAA` / `AA` 标尺）。
    ///
    /// 【业务意图】：在主题卡片上直观显示昼夜双模式的最低保证对比度。
    /// 【边界条件】：低于 `4.5` 返回紧凑比值标签以免误标。
    /// 【副作用说明】：纯函数无副作用。
    public static func formattedRatingBadge(ratio: Double) -> String {
        let formatted = String(format: "%.1f:1", ratio)
        if ratio >= 7.0 {
            return "AAA \(formatted)"
        } else if ratio >= 4.5 {
            return "AA \(formatted)"
        }
        return formatted
    }

    private static func linearizeChannel(_ value: Double) -> Double {
        if value <= 0.03928 {
            return value / 12.92
        }
        return pow((value + 0.055) / 1.055, 2.4)
    }
}

/// 【职责说明】：单套主题风味在 Light 与 Dark 双模式下的实时调色板与对比度审计模型。
/// 【设计模式】：值对象 (Theme Dual-Mode Audit DTO)。
/// 【设计原则】：遵循单一职责原则(SRP)与抽象工厂调用规范。
public struct ThemeFlavorDualAudit: Sendable {
    public let flavor: ThemeFlavor
    public let lightPalette: KataruPalette
    public let darkPalette: KataruPalette
    public let lightBodyContrast: Double
    public let darkBodyContrast: Double
    public let minimumAccentContrast: Double

    /// 使用 `ThemeFactoryRegistry` 构建指定主题风味的明暗双色样本与 WCAG 审计摘要。
    ///
    /// 【业务意图】：确保画廊卡片与实机渲染共用同一套 `ThemeFactoryProtocol` 单一真相源。
    /// 【边界条件】：覆盖全部 `ThemeFlavor` 枚举分支。
    /// 【副作用说明】：纯构造无副作用。
    public init(flavor: ThemeFlavor) {
        self.flavor = flavor
        let factory = ThemeFactoryRegistry.factory(for: flavor)
        let light = factory.makePalette(isDark: false)
        let dark = factory.makePalette(isDark: true)
        self.lightPalette = light
        self.darkPalette = dark

        self.lightBodyContrast = WCAGContrastAnalyzer.contrastRatio(
            foreground: light.inkPrimary,
            background: light.surface
        )
        self.darkBodyContrast = WCAGContrastAnalyzer.contrastRatio(
            foreground: dark.inkPrimary,
            background: dark.surface
        )

        let accentPairs: [(Color, Color)] = [
            (light.onAccentInk, light.vermilion),
            (light.onAccentInk, light.indigo),
            (dark.onAccentInk, dark.vermilion),
            (dark.onAccentInk, dark.indigo)
        ]
        self.minimumAccentContrast = accentPairs
            .map { WCAGContrastAnalyzer.contrastRatio(foreground: $0.0, background: $0.1) }
            .min() ?? 4.8
    }
}

/// 【职责说明】：排版实时样张的学科示例预设（同时提供带振假名段落与 Markdown 结构化讲义）。
/// 【设计模式】：策略预设枚举 (Specimen Preset)。
/// 【设计原则】：遵循单一职责原则(SRP)与 100% 日语原典质量红线。
public enum TypographySpecimenPreset: String, CaseIterable, Identifiable, Sendable {
    case appliedIT
    case civilLaw
    case nursingPathology

    public var id: String { rawValue }

    /// 地道日语样张标题。
    public var japaneseTitle: String {
        switch self {
        case .appliedIT: return "IT設計（暗号鍵）"
        case .civilLaw: return "民法（第三者）"
        case .nursingPathology: return "病態（循環不全）"
        }
    }

    /// 带 `漢字《ふりがな》` 振假名标注的示例段落，用于实时响应字号、行距与注音开关。
    public var rubySampleParagraph: String {
        switch self {
        case .appliedIT:
            return "秘密《ひみつ》を守りたい送信者《そうしんしゃ》は、相手が配っている公開鍵《こうかいかぎ》という南京錠《なんきんじょう》で箱を閉じます。一度閉じた箱は、対になる本人だけの秘密鍵《ひみつかぎ》でしか開けられません。"
        case .civilLaw:
            return "詐欺《さぎ》に気づく前に土地を買った第三者《だいさんしゃ》が保護《ほご》されるのは、騙された側にも相手を信じた軽率《けいそつ》さがあるため、取引の安全《あんぜん》を優先《ゆうせん》するからです。"
        case .nursingPathology:
            return "血圧《けつあつ》が下がる前段階《まえだんかい》でも、交感神経《こうかんしんけい》が血管を絞って脳と心臓を守ろうとするため、皮膚の冷汗《れいかん》や頻脈《ひんみゃく》といった代償《だいしょう》サインが先に現れます。"
        }
    }

    /// 供 `KataruMarkdownArticleView` 实时渲染的结构化 Markdown 样本。
    public var markdownSampleArticle: String {
        switch self {
        case .appliedIT:
            return """
            ### なぜ電子署名《でんししょめい》は鍵の向きが逆になるのか
            - 自分の秘密鍵《ひみつかぎ》で要約値《ようやくち》に印を押すから、本人にしか作れない
            - 検証者《けんしょうしゃ》全員が同じ公開鍵《こうかいかぎ》で照合できる
            > もし公開鍵で署名を作れたら、誰でも本人になりすませてしまいます。
            """
        case .civilLaw:
            return """
            ### 取消《とりけ》し後の第三者と登記《とうき》のルール
            - 取消した瞬間に所有権《しょゆうけん》が戻るため、二重譲渡《にじゅうじょうと》に似た対抗関係《たいこうかんけい》になる
            - 善意無過失《ぜんいむかしつ》でも、先に登記を備えた側が勝つ
            > ただし嫌がらせ目的の背信的悪意者《はいしんてきあくいしゃ》には、登記なしでも主張できます。
            """
        case .nursingPathology:
            return """
            ### 左心不全《さしんふぜん》で息苦しさが起きる因果鎖《いんがさ》
            - 送り出すポンプが弱ると、ひとつ手前の肺《はい》に血液が渋滞《じゅうたい》する
            - 横になると足の血液が肺へ戻るため、起座呼吸《きざこきゅう》で楽になる
            > 敗血症《はいけつしょう》の初期では手足が温かく見える例外境界《れいがいきょうかい》に注意が必要です。
            """
        }
    }
}

/// 【职责说明】：支持 SwiftUI `ShareLink` 导出的 JSON 全量备份轻量传输文档。
/// 【设计模式】：值类型传输适配器 (`Transferable` DTO)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约。
public struct KataruBackupTransferDocument: Transferable, Sendable {
    public let filename: String
    public let jsonData: Data

    /// 初始化可分享 JSON 备份传输文档。
    ///
    /// 【业务意图】：将二进制备份包封装为带推荐日语文件名的系统分享载荷。
    /// 【边界条件】：默认采用带日期的文件名，空数据由系统安全写出空文件而不崩溃。
    /// 【副作用说明】：纯内存值封装，无文件写盘副作用。
    public init(filename: String, jsonData: Data) {
        self.filename = filename
        self.jsonData = jsonData
    }

    public static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { document in
            document.jsonData
        }
    }
}

/// 【职责说明】：适配 SwiftUI `.fileExporter` 的完整 JSON 备份文档结构。
/// 【设计模式】：文件文档适配器 (`FileDocument`)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 并发安全规范。
public struct KataruJSONArchiveFileDocument: FileDocument, Sendable {
    public static var readableContentTypes: [UTType] { [.json] }
    public let data: Data

    /// 使用既有 JSON 二进制数据创建待导出文档。
    ///
    /// 【业务意图】：桥接 `workspace.exportBackupPayload()` 输出与系统文件保存选择器。
    /// 【边界条件】：支持任意长度二进制载荷。
    /// 【副作用说明】：无副作用。
    public init(data: Data) {
        self.data = data
    }

    /// 从系统文件读取配置还原文档实例。
    ///
    /// 【业务意图】：满足 `FileDocument` 只读/读写协议要求。
    /// 【边界条件】：若系统读取不到常规文件内容则返回空 `Data` 交由校验层拦截。
    /// 【副作用说明】：无副作用。
    public init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    /// 将当前 JSON 数据封装为 `FileWrapper` 供系统写入磁盘。
    ///
    /// 【业务意图】：执行导出写盘动作。
    /// 【边界条件】：常规文件字节流直出。
    /// 【副作用说明】：供 SwiftUI `.fileExporter` 调用写出文件。
    public func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
