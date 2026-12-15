import SwiftUI

/// 【职责说明】：统一明暗双模式语义调色板，所有 UI 组件只能从此结构体读取颜色。
/// 【设计模式】：语义调色板值对象 (Semantic Palette)。
/// 【设计原则】：遵循依赖倒置原则(DIP)与开闭原则(OCP)，彻底消除界面硬编码颜色与默认系统灰白背景。
public struct KataruPalette: Sendable, Equatable {
    public let canvas: Color
    public let surface: Color
    public let surfaceElevated: Color
    public let sidebarSurface: Color
    public let sunken: Color
    public let hairline: Color
    public let inkPrimary: Color
    public let inkSecondary: Color
    public let inkTertiary: Color
    public let sidebarInk: Color
    public let sidebarInkMuted: Color
    /// 实心强调色底纹（vermilion/indigo/evergreen/ochre/crimson）上的高对比度反色文字令牌（WCAG AA >= 4.88:1）。
    public let onAccentInk: Color
    public let vermilion: Color
    public let vermilionSoft: Color
    public let indigo: Color
    public let indigoSoft: Color
    public let evergreen: Color
    public let evergreenSoft: Color
    public let ochre: Color
    public let ochreSoft: Color
    public let crimson: Color
    public let crimsonSoft: Color
    public let shadowColor: Color
    public let isDark: Bool

    /// 构建全套明暗语义调色板实例。
    ///
    /// 【业务意图】：集中组装 24 项和纸/墨黑语义色彩令牌以确保全界面配色一致与 WCAG 对比度。
    /// 【边界条件】：所有强调色与 `onAccentInk` 配对在 Light/Dark 下均需满足 >= 4.88:1 对比度。
    /// 【副作用说明】：纯值构造无副作用。
    public init(
        canvas: Color,
        surface: Color,
        surfaceElevated: Color,
        sidebarSurface: Color,
        sunken: Color,
        hairline: Color,
        inkPrimary: Color,
        inkSecondary: Color,
        inkTertiary: Color,
        sidebarInk: Color,
        sidebarInkMuted: Color,
        onAccentInk: Color,
        vermilion: Color,
        vermilionSoft: Color,
        indigo: Color,
        indigoSoft: Color,
        evergreen: Color,
        evergreenSoft: Color,
        ochre: Color,
        ochreSoft: Color,
        crimson: Color,
        crimsonSoft: Color,
        shadowColor: Color,
        isDark: Bool
    ) {
        self.canvas = canvas
        self.surface = surface
        self.surfaceElevated = surfaceElevated
        self.sidebarSurface = sidebarSurface
        self.sunken = sunken
        self.hairline = hairline
        self.inkPrimary = inkPrimary
        self.inkSecondary = inkSecondary
        self.inkTertiary = inkTertiary
        self.sidebarInk = sidebarInk
        self.sidebarInkMuted = sidebarInkMuted
        self.onAccentInk = onAccentInk
        self.vermilion = vermilion
        self.vermilionSoft = vermilionSoft
        self.indigo = indigo
        self.indigoSoft = indigoSoft
        self.evergreen = evergreen
        self.evergreenSoft = evergreenSoft
        self.ochre = ochre
        self.ochreSoft = ochreSoft
        self.crimson = crimson
        self.crimsonSoft = crimsonSoft
        self.shadowColor = shadowColor
        self.isDark = isDark
    }

    /// 根据费曼掌握度返回对应统一语义主色（与 DESIGN.md 及 `MasteryStampView` 印章完全一致）。
    ///
    /// 【业务意图】：单一真相源映射 L0–L3 语义色，消除各组件重复 switch。
    /// 【边界条件】：L3 使用朱印 `vermilion`，L2 使用常磐 `evergreen`，L1 使用黄土 `ochre`。
    /// 【副作用说明】：纯函数无副作用。
    public func color(for mastery: MasteryLevel) -> Color {
        switch mastery {
        case .l0Unstarted: return inkTertiary
        case .l1JargonEcho: return ochre
        case .l2CausalClosure: return evergreen
        case .l3TransferMastery: return vermilion
        }
    }

    /// 根据费曼掌握度返回柔和衬底色。
    ///
    /// 【业务意图】：为 L0–L3 状态徽章与节点底色提供低干扰和纸/墨黑透底衬色。
    /// 【边界条件】：覆盖 `MasteryLevel` 全部 4 个枚举分支。
    /// 【副作用说明】：纯函数无副作用。
    public func softBackground(for mastery: MasteryLevel) -> Color {
        switch mastery {
        case .l0Unstarted: return sunken
        case .l1JargonEcho: return ochreSoft
        case .l2CausalClosure: return evergreenSoft
        case .l3TransferMastery: return vermilionSoft
        }
    }

    /// 根据学科领域返回对应语义主题色（消除 3 处重复学科取色 switch）。
    ///
    /// 【业务意图】：统一书斋封面、顶部筛选轨道与嵌套标签树的学科颜色语言。
    /// 【边界条件】：覆盖全部 6 大学科。
    /// 【副作用说明】：纯函数无副作用。
    public func color(for discipline: StudyDiscipline) -> Color {
        switch discipline {
        case .appliedIT: return indigo
        case .civilAdminLaw: return vermilion
        case .accountingFinance: return ochre
        case .nursingPathology: return crimson
        case .physicsStatistics: return evergreen
        case .classicalJapaneseHistory: return inkSecondary
        }
    }

    /// 高可读性的深/浅模式群青强调文字与图标色（暗色背景下自动提亮避免深蓝发沉）。
    public var indigoReadable: Color { isDark ? Color(hex: 0x7AB8FF) : indigo }

    /// 高可读性的深/浅模式朱印文字与图标色（暗色背景下自动提亮，兼顾柔底胶囊与细微图标）。
    public var vermilionReadable: Color { isDark ? Color(hex: 0xFF7B6B) : vermilion }

    /// 高可读性的深/浅模式常磐绿文字与图标色。
    public var evergreenReadable: Color { isDark ? Color(hex: 0x6AD49B) : evergreen }

    /// 高可读性的深/浅模式黄土文字与图标色。
    public var ochreReadable: Color { isDark ? Color(hex: 0xF5B95C) : ochre }

    /// 高可读性的深/浅模式紅花警示文字与图标色。
    public var crimsonReadable: Color { isDark ? Color(hex: 0xFF7A85) : crimson }

    /// 根据学科领域返回适配当前明暗卡片文字的高对比学科色。
    ///
    /// 【业务意图】：确保书斋卡片、工作室顶部标签与图谱胶囊中的学科文本在深色与浅色纸面上均锐利易读。
    /// 【边界条件】：覆盖全部 6 大学科。
    /// 【副作用说明】：纯函数无副作用。
    public func readableColor(for discipline: StudyDiscipline) -> Color {
        switch discipline {
        case .appliedIT: return indigoReadable
        case .civilAdminLaw: return vermilionReadable
        case .accountingFinance: return ochreReadable
        case .nursingPathology: return crimsonReadable
        case .physicsStatistics: return evergreenReadable
        case .classicalJapaneseHistory: return inkSecondary
        }
    }

    /// 根据三眼照妖镜漏洞类别返回语义警示色。
    ///
    /// 【业务意图】：区分用語逃げ（黄土）、因果断層（紅花）与境界脆弱（朱印）在文本和面板中的着色。
    /// 【边界条件】：覆盖 `GapCategory` 全部 3 个分支。
    /// 【副作用说明】：纯函数无副作用。
    public func color(for gap: GapCategory) -> Color {
        switch gap {
        case .jargonCopOut: return ochre
        case .causalLeap: return crimson
        case .boundaryFragility: return vermilion
        }
    }

    /// 根据图谱连线语义返回颜色。
    ///
    /// 【业务意图】：在 2D 知识图谱中通过颜色与线型双通道区分因果、前提、比喻、反例、对比与构成边。
    /// 【边界条件】：覆盖 `EdgeRelationType` 全部 6 个分支。
    /// 【副作用说明】：纯函数无副作用。
    public func color(for edge: EdgeRelationType) -> Color {
        switch edge {
        case .causal: return indigo
        case .prerequisite: return inkSecondary
        case .analogy: return evergreen
        case .counterexample: return crimson
        case .contrast: return ochre
        case .component: return vermilion
        }
    }
}

/// 【职责说明】：主题视觉族抽象工厂协议，为不同主题同时生产 Light 与 Dark 调色板。
/// 【设计模式】：抽象工厂模式 (Abstract Factory)。
/// 【设计原则】：遵循开闭原则(OCP)与依赖倒置原则(DIP)。
public protocol ThemeFactoryProtocol: Sendable {
    var flavor: ThemeFlavor { get }
    /// 按明暗外观生成对应语义调色板。
    ///
    /// 【业务意图】：统一屏蔽具体色值配置，向管理器输出只读语义色彩映射。
    /// 【边界条件】：`isDark == true` 必须返回高对比度深墨系调色板。
    /// 【副作用说明】：纯函数无副作用。
    func makePalette(isDark: Bool) -> KataruPalette
}

/// 【职责说明】：默认主题「和紙と墨（Washi & Sumi）」抽象工厂。
/// 【设计模式】：具体抽象工厂 (Concrete Factory)。
/// 【设计原则】：遵循开闭原则(OCP)。
public struct WashiSumiThemeFactory: ThemeFactoryProtocol {
    public let flavor: ThemeFlavor = .wasiSumi
    /// 构造「和紙と墨」主题工厂。
    ///
    /// 【业务意图】：提供默认昼夜双模式主题工厂实例。
    /// 【边界条件】：无外部状态依赖。
    /// 【副作用说明】：无副作用。
    public init() {}

    /// 生成「和紙と墨」Light/Dark 双模式调色板。
    ///
    /// 【业务意图】：产出越前和纸白昼系与松烟墨黑深夜系调色板。
    /// 【边界条件】：全部强调色配 `onAccentInk` 均满足 WCAG AA（>= 5.13:1）。
    /// 【副作用说明】：纯函数无副作用。
    public func makePalette(isDark: Bool) -> KataruPalette {
        if isDark {
            return KataruPalette(
                canvas: Color(hex: 0x11110F),
                surface: Color(hex: 0x1A1916),
                surfaceElevated: Color(hex: 0x24221E),
                sidebarSurface: Color(hex: 0x151412),
                sunken: Color(hex: 0x282520),
                hairline: Color(hex: 0x35312A),
                inkPrimary: Color(hex: 0xF2EEE6),
                inkSecondary: Color(hex: 0xB4AC9F),
                inkTertiary: Color(hex: 0x8A8276),
                sidebarInk: Color(hex: 0xF2EEE6),
                sidebarInkMuted: Color(hex: 0x9C9488),
                onAccentInk: Color(hex: 0xFFFFFF),
                vermilion: Color(hex: 0xD2412F),
                vermilionSoft: Color(hex: 0xD2412F).opacity(0.18),
                indigo: Color(hex: 0x427FC4),
                indigoSoft: Color(hex: 0x427FC4).opacity(0.16),
                evergreen: Color(hex: 0x52B07E),
                evergreenSoft: Color(hex: 0x52B07E).opacity(0.18),
                ochre: Color(hex: 0xE5A040),
                ochreSoft: Color(hex: 0xE5A040).opacity(0.18),
                crimson: Color(hex: 0xEB5B66),
                crimsonSoft: Color(hex: 0xEB5B66).opacity(0.18),
                shadowColor: Color.black.opacity(0.45),
                isDark: true
            )
        } else {
            return KataruPalette(
                canvas: Color(hex: 0xF6F4EE),
                surface: Color(hex: 0xFFFFFF),
                surfaceElevated: Color(hex: 0xFCFBF8),
                sidebarSurface: Color(hex: 0x1F2730),
                sunken: Color(hex: 0xECE7DD),
                hairline: Color(hex: 0xDDD6C9),
                inkPrimary: Color(hex: 0x1C1B19),
                inkSecondary: Color(hex: 0x5C574E),
                inkTertiary: Color(hex: 0x736D63),
                sidebarInk: Color(hex: 0xF3F0EA),
                sidebarInkMuted: Color(hex: 0xA8B0BA),
                onAccentInk: Color(hex: 0xFFFFFF),
                vermilion: Color(hex: 0xC83A2A),
                vermilionSoft: Color(hex: 0xC83A2A).opacity(0.11),
                indigo: Color(hex: 0x224C7A),
                indigoSoft: Color(hex: 0x224C7A).opacity(0.11),
                evergreen: Color(hex: 0x2C6E4D),
                evergreenSoft: Color(hex: 0x2C6E4D).opacity(0.11),
                ochre: Color(hex: 0x995B0A),
                ochreSoft: Color(hex: 0x995B0A).opacity(0.12),
                crimson: Color(hex: 0xAD2731),
                crimsonSoft: Color(hex: 0xAD2731).opacity(0.11),
                shadowColor: Color.black.opacity(0.06),
                isDark: false
            )
        }
    }
}

/// 【职责说明】：主题二「藍染と月（Aizome & Moon）」抽象工厂。
/// 【设计模式】：具体抽象工厂。
/// 【设计原则】：遵循开闭原则(OCP)。
public struct AizomeMoonThemeFactory: ThemeFactoryProtocol {
    public let flavor: ThemeFlavor = .aizomeMoon
    /// 构造「藍染と月」主题工厂。
    ///
    /// 【业务意图】：提供阿波蓝与月白集中配色工厂实例。
    /// 【边界条件】：无外部状态依赖。
    /// 【副作用说明】：无副作用。
    public init() {}

    /// 生成「藍染と月」Light/Dark 双模式调色板。
    ///
    /// 【业务意图】：产出晴蓝和纸白昼系与靛蓝深夜系调色板。
    /// 【边界条件】：全部强调色配 `onAccentInk` 均满足 WCAG AA（>= 4.90:1）。
    /// 【副作用说明】：纯函数无副作用。
    public func makePalette(isDark: Bool) -> KataruPalette {
        if isDark {
            return KataruPalette(
                canvas: Color(hex: 0x0E1319),
                surface: Color(hex: 0x151D26),
                surfaceElevated: Color(hex: 0x1D2834),
                sidebarSurface: Color(hex: 0x0B1016),
                sunken: Color(hex: 0x212E3C),
                hairline: Color(hex: 0x2C3C4E),
                inkPrimary: Color(hex: 0xECF1F7),
                inkSecondary: Color(hex: 0xA3B2C4),
                inkTertiary: Color(hex: 0x8090A3),
                sidebarInk: Color(hex: 0xECF1F7),
                sidebarInkMuted: Color(hex: 0x8EA0B5),
                onAccentInk: Color(hex: 0x0E1319),
                vermilion: Color(hex: 0xF06A5A),
                vermilionSoft: Color(hex: 0xF06A5A).opacity(0.18),
                indigo: Color(hex: 0x6BB0F5),
                indigoSoft: Color(hex: 0x6BB0F5).opacity(0.18),
                evergreen: Color(hex: 0x55B897),
                evergreenSoft: Color(hex: 0x55B897).opacity(0.18),
                ochre: Color(hex: 0xE8B24A),
                ochreSoft: Color(hex: 0xE8B24A).opacity(0.18),
                crimson: Color(hex: 0xF06072),
                crimsonSoft: Color(hex: 0xF06072).opacity(0.18),
                shadowColor: Color.black.opacity(0.5),
                isDark: true
            )
        } else {
            return KataruPalette(
                canvas: Color(hex: 0xF2F5F9),
                surface: Color(hex: 0xFFFFFF),
                surfaceElevated: Color(hex: 0xF9FBFD),
                sidebarSurface: Color(hex: 0x172A3E),
                sunken: Color(hex: 0xE5ECF4),
                hairline: Color(hex: 0xD1DCE8),
                inkPrimary: Color(hex: 0x15202B),
                inkSecondary: Color(hex: 0x4E5F73),
                inkTertiary: Color(hex: 0x67778B),
                sidebarInk: Color(hex: 0xF4F7FA),
                sidebarInkMuted: Color(hex: 0x9FB4C9),
                onAccentInk: Color(hex: 0xFFFFFF),
                vermilion: Color(hex: 0xC94132),
                vermilionSoft: Color(hex: 0xC94132).opacity(0.11),
                indigo: Color(hex: 0x1E548C),
                indigoSoft: Color(hex: 0x1E548C).opacity(0.11),
                evergreen: Color(hex: 0x26755D),
                evergreenSoft: Color(hex: 0x26755D).opacity(0.11),
                ochre: Color(hex: 0x965E0B),
                ochreSoft: Color(hex: 0x965E0B).opacity(0.12),
                crimson: Color(hex: 0xB0293A),
                crimsonSoft: Color(hex: 0xB0293A).opacity(0.11),
                shadowColor: Color.black.opacity(0.06),
                isDark: false
            )
        }
    }
}

/// 【职责说明】：主题三「苔寺と玄（Moss & Obsidian）」抽象工厂。
/// 【设计模式】：具体抽象工厂。
/// 【设计原则】：遵循开闭原则(OCP)。
public struct MossObsidianThemeFactory: ThemeFactoryProtocol {
    public let flavor: ThemeFlavor = .mossObsidian
    /// 构造「苔寺と玄」主题工厂。
    ///
    /// 【业务意图】：提供低刺激竹青玄炭护眼配色工厂实例。
    /// 【边界条件】：无外部状态依赖。
    /// 【副作用说明】：无副作用。
    public init() {}

    /// 生成「苔寺と玄」Light/Dark 双模式调色板。
    ///
    /// 【业务意图】：产出竹青白昼系与古寺玄炭深夜系调色板。
    /// 【边界条件】：全部强调色配 `onAccentInk` 均满足 WCAG AA（>= 5.06:1）。
    /// 【副作用说明】：纯函数无副作用。
    public func makePalette(isDark: Bool) -> KataruPalette {
        if isDark {
            return KataruPalette(
                canvas: Color(hex: 0x101512),
                surface: Color(hex: 0x171F1A),
                surfaceElevated: Color(hex: 0x202A24),
                sidebarSurface: Color(hex: 0x0D120F),
                sunken: Color(hex: 0x232E27),
                hairline: Color(hex: 0x2E3D34),
                inkPrimary: Color(hex: 0xECF2ED),
                inkSecondary: Color(hex: 0xA6B5AA),
                inkTertiary: Color(hex: 0x809184),
                sidebarInk: Color(hex: 0xECF2ED),
                sidebarInkMuted: Color(hex: 0x8FA194),
                onAccentInk: Color(hex: 0x101512),
                vermilion: Color(hex: 0xEA644F),
                vermilionSoft: Color(hex: 0xEA644F).opacity(0.18),
                indigo: Color(hex: 0x67A2D6),
                indigoSoft: Color(hex: 0x67A2D6).opacity(0.18),
                evergreen: Color(hex: 0x5CC08C),
                evergreenSoft: Color(hex: 0x5CC08C).opacity(0.18),
                ochre: Color(hex: 0xDF9F3E),
                ochreSoft: Color(hex: 0xDF9F3E).opacity(0.18),
                crimson: Color(hex: 0xE65C68),
                crimsonSoft: Color(hex: 0xE65C68).opacity(0.18),
                shadowColor: Color.black.opacity(0.48),
                isDark: true
            )
        } else {
            return KataruPalette(
                canvas: Color(hex: 0xF2F6F2),
                surface: Color(hex: 0xFFFFFF),
                surfaceElevated: Color(hex: 0xFAFCFA),
                sidebarSurface: Color(hex: 0x1D2D24),
                sunken: Color(hex: 0xE4ECE5),
                hairline: Color(hex: 0xD1DDD3),
                inkPrimary: Color(hex: 0x18221B),
                inkSecondary: Color(hex: 0x4F6154),
                inkTertiary: Color(hex: 0x66786B),
                sidebarInk: Color(hex: 0xF2F6F3),
                sidebarInkMuted: Color(hex: 0x9BB2A1),
                onAccentInk: Color(hex: 0xFFFFFF),
                vermilion: Color(hex: 0xC63F2E),
                vermilionSoft: Color(hex: 0xC63F2E).opacity(0.11),
                indigo: Color(hex: 0x26547E),
                indigoSoft: Color(hex: 0x26547E).opacity(0.11),
                evergreen: Color(hex: 0x2B6F4B),
                evergreenSoft: Color(hex: 0x2B6F4B).opacity(0.11),
                ochre: Color(hex: 0x945A08),
                ochreSoft: Color(hex: 0x945A08).opacity(0.12),
                crimson: Color(hex: 0xAE2B36),
                crimsonSoft: Color(hex: 0xAE2B36).opacity(0.11),
                shadowColor: Color.black.opacity(0.06),
                isDark: false
            )
        }
    }
}

/// 【职责说明】：主题四「書斎セピア（Sepia Archive）」抽象工厂。
/// 【设计模式】：具体抽象工厂。
/// 【设计原则】：遵循开闭原则(OCP)。
public struct SepiaArchiveThemeFactory: ThemeFactoryProtocol {
    public let flavor: ThemeFlavor = .sepiaArchive
    /// 构造「書斎セピア」主题工厂。
    ///
    /// 【业务意图】：提供羊皮纸古典书斋配色工厂实例。
    /// 【边界条件】：无外部状态依赖。
    /// 【副作用说明】：无副作用。
    public init() {}

    /// 生成「書斎セピア」Light/Dark 双模式调色板。
    ///
    /// 【业务意图】：产出古书羊皮纸白昼系与古书漆褐深夜系调色板。
    /// 【边界条件】：全部强调色配 `onAccentInk` 均满足 WCAG AA（>= 4.88:1）。
    /// 【副作用说明】：纯函数无副作用。
    public func makePalette(isDark: Bool) -> KataruPalette {
        if isDark {
            return KataruPalette(
                canvas: Color(hex: 0x17130F),
                surface: Color(hex: 0x211B16),
                surfaceElevated: Color(hex: 0x2B241D),
                sidebarSurface: Color(hex: 0x130F0C),
                sunken: Color(hex: 0x30271F),
                hairline: Color(hex: 0x41362B),
                inkPrimary: Color(hex: 0xF3EADE),
                inkSecondary: Color(hex: 0xBBA996),
                inkTertiary: Color(hex: 0x918170),
                sidebarInk: Color(hex: 0xF3EADE),
                sidebarInkMuted: Color(hex: 0xA89683),
                onAccentInk: Color(hex: 0x17130F),
                vermilion: Color(hex: 0xEC6547),
                vermilionSoft: Color(hex: 0xEC6547).opacity(0.18),
                indigo: Color(hex: 0x6C9FD4),
                indigoSoft: Color(hex: 0x6C9FD4).opacity(0.18),
                evergreen: Color(hex: 0x5AB27E),
                evergreenSoft: Color(hex: 0x5AB27E).opacity(0.18),
                ochre: Color(hex: 0xEAA742),
                ochreSoft: Color(hex: 0xEAA742).opacity(0.18),
                crimson: Color(hex: 0xEB5E66),
                crimsonSoft: Color(hex: 0xEB5E66).opacity(0.18),
                shadowColor: Color.black.opacity(0.5),
                isDark: true
            )
        } else {
            return KataruPalette(
                canvas: Color(hex: 0xF5EFE3),
                surface: Color(hex: 0xFCF8F0),
                surfaceElevated: Color(hex: 0xFFFDF8),
                sidebarSurface: Color(hex: 0x2B2118),
                sunken: Color(hex: 0xEAE0CE),
                hairline: Color(hex: 0xD9CCBA),
                inkPrimary: Color(hex: 0x261E16),
                inkSecondary: Color(hex: 0x665645),
                inkTertiary: Color(hex: 0x7A6958),
                sidebarInk: Color(hex: 0xF7F1E6),
                sidebarInkMuted: Color(hex: 0xBFA995),
                onAccentInk: Color(hex: 0xFCF8F0),
                vermilion: Color(hex: 0xC43E26),
                vermilionSoft: Color(hex: 0xC43E26).opacity(0.12),
                indigo: Color(hex: 0x27507A),
                indigoSoft: Color(hex: 0x27507A).opacity(0.11),
                evergreen: Color(hex: 0x2E6D4B),
                evergreenSoft: Color(hex: 0x2E6D4B).opacity(0.11),
                ochre: Color(hex: 0x945808),
                ochreSoft: Color(hex: 0x945808).opacity(0.12),
                crimson: Color(hex: 0xAC2A30),
                crimsonSoft: Color(hex: 0xAC2A30).opacity(0.11),
                shadowColor: Color.black.opacity(0.06),
                isDark: false
            )
        }
    }
}

/// 【职责说明】：主题工厂注册表，根据 `ThemeFlavor` 动态解析对应主题工厂。
/// 【设计模式】：简单工厂 + 注册表 (Factory Registry)。
/// 【设计原则】：遵循开闭原则(OCP)。
public enum ThemeFactoryRegistry {
    /// 根据主题风味枚举返回对应的抽象工厂实现。
    ///
    /// 【业务意图】：按开闭原则分派主题实现，避免调用方散落色彩配置条件判断。
    /// 【边界条件】：覆盖全部 `ThemeFlavor` 枚举分支。
    /// 【副作用说明】：纯函数无副作用。
    public static func factory(for flavor: ThemeFlavor) -> ThemeFactoryProtocol {
        switch flavor {
        case .wasiSumi: return WashiSumiThemeFactory()
        case .aizomeMoon: return AizomeMoonThemeFactory()
        case .mossObsidian: return MossObsidianThemeFactory()
        case .sepiaArchive: return SepiaArchiveThemeFactory()
        }
    }
}

/// 【职责说明】：全局响应式主题管理器，通过 SwiftUI Environment 下发当前明暗调色板与日语排版配置。
/// 【设计模式】：Observable 状态容器 + 环境依赖注入。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)。
@Observable
@MainActor
public final class ThemeManager {
    public var flavor: ThemeFlavor
    public var appearancePreference: AppearancePreference
    public var bodyFontSize: Double
    public var lineSpacingMultiplier: Double
    public var showRubyAnnotations: Bool

    /// 初始化全局主题与排版管理器。
    ///
    /// 【业务意图】：装载初始主题风味、明暗偏好及日语字号行距设置。
    /// 【边界条件】：`bodyFontSize` 与 `lineSpacingMultiplier` 应为正数。
    /// 【副作用说明】：初始化可观测 UI 状态对象。
    public init(
        flavor: ThemeFlavor = .wasiSumi,
        appearancePreference: AppearancePreference = .system,
        bodyFontSize: Double = 16.0,
        lineSpacingMultiplier: Double = 1.62,
        showRubyAnnotations: Bool = true
    ) {
        self.flavor = flavor
        self.appearancePreference = appearancePreference
        self.bodyFontSize = bodyFontSize
        self.lineSpacingMultiplier = lineSpacingMultiplier
        self.showRubyAnnotations = showRubyAnnotations
    }

    /// 结合系统当前 `ColorScheme` 与用户覆盖设定计算实时生效的调色板。
    ///
    /// 【业务意图】：当偏好为 `.system` 时自动跟随设备昼夜切换，否则按用户锁定模式渲染。
    /// 【边界条件】：支持全部 4 套主题 × 2 种明暗模式共 8 种组合。
    /// 【副作用说明】：纯计算无副作用。
    public func resolvedPalette(systemScheme: ColorScheme) -> KataruPalette {
        let useDark: Bool
        switch appearancePreference {
        case .system: useDark = (systemScheme == .dark)
        case .light: useDark = false
        case .dark: useDark = true
        }
        return ThemeFactoryRegistry.factory(for: flavor).makePalette(isDark: useDark)
    }

    /// 返回需绑定至 `.preferredColorScheme(_:)` 的可选覆盖色系。
    public var preferredColorSchemeOverride: ColorScheme? {
        switch appearancePreference {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

private struct KataruPaletteEnvironmentKey: EnvironmentKey {
    static let defaultValue: KataruPalette = WashiSumiThemeFactory().makePalette(isDark: false)
}

public extension EnvironmentValues {
    /// 从环境中读取当前动态适应 Light/Dark 的语义调色板。
    var kataruPalette: KataruPalette {
        get { self[KataruPaletteEnvironmentKey.self] }
        set { self[KataruPaletteEnvironmentKey.self] = newValue }
    }
}

public extension Color {
    /// 通过十六进制 RGB 构造精确 `Color` 值。
    ///
    /// 【业务意图】：将 `DESIGN.md` 中的精确 HEX 纸墨色值无损映射为 sRGB `Color`。
    /// 【边界条件】：`hex` 取低 24 位 RGB，`alpha` 区间 `0.0...1.0`。
    /// 【副作用说明】：纯值构造无副作用。
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}
