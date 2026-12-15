import SwiftUI
import UIKit

/// 【职责说明】：统一管理文档解析与多格式导出共享的评分量纲归一化、HTML/YAML 转义、CJK 汉字区间判定与标签整合工具。
/// 【设计模式】：共享工具命名空间 (Shared Utility Helper)。
/// 【设计原则】：遵循代码复用原则(DRY)与单一职责原则(SRP)，消除导出器、解析器与词法器间的重复实现。
public enum DocumentFormattingSupport {
    /// 将任意输入量纲的评分（`0.0 ~ 1.0` 小数或 `0 ~ 100` 百分制）安全归一化为 `0.0 ~ 100.0` 百分制数值。
    ///
    /// 【业务意图】：统一兼容 `FeynmanTripleFilterEngine` 输出的 `0.0 ~ 1.0` 维度分值与外部百分制输入，避免在 PDF/HTML/Markdown 中渲染为 `1点`。
    /// 【边界条件】：NaN/Inf 保护并钳制于 `[0.0, 100.0]`；若原值 `<= 1.0`（如 `0.78`）自动乘以 100，若原值 `> 1.0` 视为已百分制。
    /// 【副作用说明】：纯函数无副作用。
    public static func normalizedPercent(from score: Double) -> Double {
        guard score.isFinite else { return 0.0 }
        let scaled = score <= 1.0 ? score * 100.0 : score
        return min(100.0, max(0.0, scaled))
    }

    /// 返回四舍五入后的 `0 ~ 100` 整型百分制得分。
    ///
    /// 【业务意图】：供进度条宽度、分数文案与 Markdown 表格整数渲染直接复用。
    /// 【边界条件】：同 `normalizedPercent(from:)`，结果恒在 `0...100`。
    /// 【副作用说明】：纯函数无副作用。
    public static func normalizedPercentInt(from score: Double) -> Int {
        Int(normalizedPercent(from: score).rounded())
    }

    /// 将任意文本执行完整 HTML5 实体转义（包含 `& < > " '`）。
    ///
    /// 【业务意图】：在 `HTMLExporter` 与 `AnkiTSVExporter` 中防止尖括号、引号或单引号破坏标签结构或引起注入风险。
    /// 【边界条件】：空字符串原样返回；按 `&` 优先顺序替换防止二次转义。
    /// 【副作用说明】：纯函数无副作用。
    public static func escapeHTML(_ text: String) -> String {
        text
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&#39;")
    }

    /// 对 YAML Frontmatter 字符串字面量执行安全转义。
    ///
    /// 【业务意图】：保证 `MarkdownExporter` 输出合法可解析的 YAML 元数据头。
    /// 【边界条件】：自动折叠换行符为空格并转义反斜杠与双引号。
    /// 【副作用说明】：纯函数无副作用。
    public static func escapeYAML(_ text: String) -> String {
        text
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\r\n", with: " ")
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\r", with: " ")
    }

    /// 将日语/英文标题归一化为稳定的 URL 与 HTML 锚点标识符（Slug）。
    ///
    /// 【业务意图】：使 AST 目录、Markdown 内链与 HTML `id="concept-..."` 使用完全一致的锚点命名规则。
    /// 【边界条件】：对空白与标点去重折叠；若剥离后为空则回退 `"section"`。
    /// 【副作用说明】：纯函数无副作用。
    public static func slugify(_ text: String) -> String {
        let lowered = text.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        var result = ""
        var prevHyphen = false
        for ch in lowered {
            if ch.isLetter || ch.isNumber {
                result.append(ch)
                prevHyphen = false
            } else if !prevHyphen && !result.isEmpty {
                result.append("-")
                prevHyphen = true
            }
        }
        if result.hasSuffix("-") {
            result.removeLast()
        }
        return result.isEmpty ? "section" : result
    }

    /// 生成双向概念链接目标统一的 HTML 锚点 ID（`concept-<slug>`）。
    ///
    /// 【业务意图】：确保 `[[概念タイトル]]` 跳转链接与文档中目标锚点完全一一对应。
    /// 【边界条件】：空标题生成 `"concept-section"`。
    /// 【副作用说明】：纯函数无副作用。
    public static func conceptAnchorID(for title: String) -> String {
        "concept-\(slugify(title))"
    }

    /// 拼接专业术语与可选的读音假名（假名为空时不输出冗余空括号 `（）`）。
    ///
    /// 【业务意图】：对如 `SQL`、`HTTP` 等未登录假名读音的术语安全排版，防止导出出现 `SQL（）`。
    /// 【边界条件】：对空白字符进行修剪，修剪后为空则直接返回术语原文。
    /// 【副作用说明】：纯函数无副作用。
    public static func formatTermWithOptionalReading(_ term: String, readingKana: String) -> String {
        let trimmedKana = readingKana.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKana.isEmpty else { return term }
        return "\(term)（\(trimmedKana)）"
    }

    /// 合并学科默认根标签、概念实体标签与正文解析出的 Bear 嵌套标签并去重保序。
    ///
    /// 【业务意图】：统一供 `MarkdownExporter`、`HTMLExporter` 与 `AnkiTSVExporter` 生成规范标签集。
    /// 【边界条件】：自动补全前导 `#` 并过滤空白项。
    /// 【副作用说明】：纯函数无副作用。
    public static func mergedTags(
        conceptTags: [String],
        astTags: [String],
        disciplineTag: String
    ) -> [String] {
        var seen: Set<String> = []
        var ordered: [String] = []
        for raw in [disciplineTag] + conceptTags + astTags {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            let normalized = trimmed.hasPrefix("#") ? trimmed : "#\(trimmed)"
            if !seen.contains(normalized) {
                seen.insert(normalized)
                ordered.append(normalized)
            }
        }
        return ordered
    }

    /// 判定 Unicode 标量是否属于中日韩统一表意文字（含基本区、Ext A–H 及兼容汉字区）。
    ///
    /// 【业务意图】：为隐式ルビ汉字提取与原稿汉字字数统计提供覆盖非 BMP 扩展汉字的权威判定。
    /// 【边界条件】：覆盖 Unicode `0x3400...0x4DBF`、`0x4E00...0x9FFF`、`0xF900...0xFAFF` 及 Ext B–H (`0x20000...0x323AF`)。
    /// 【副作用说明】：纯函数无副作用。
    public static func isCJKUnifiedKanjiScalar(_ scalar: UnicodeScalar) -> Bool {
        let v = scalar.value
        if (0x4E00...0x9FFF).contains(v) { return true }
        if (0x3400...0x4DBF).contains(v) { return true }
        if (0xF900...0xFAFF).contains(v) { return true }
        if (0x20000...0x2A6DF).contains(v) { return true } // Ext B
        if (0x2A700...0x2B73F).contains(v) { return true } // Ext C
        if (0x2B740...0x2B81F).contains(v) { return true } // Ext D
        if (0x2B820...0x2CEAF).contains(v) { return true } // Ext E
        if (0x2CEB0...0x2EBEF).contains(v) { return true } // Ext F
        if (0x2F800...0x2FA1F).contains(v) { return true } // CJK Compatibility Supplement
        if (0x30000...0x3134F).contains(v) { return true } // Ext G
        if (0x31350...0x323AF).contains(v) { return true } // Ext H
        return false
    }

    /// 判定字符是否为汉字或日语汉字重复/计数符号（々、ヶ、ヵ、〆、〇）。
    ///
    /// 【业务意图】：供 `JapaneseMarkdownLexer` 向前回溯隐式ルビ基底词与 AST 汉字统计共用。
    /// 【边界条件】：兼容单标量非 BMP 扩展汉字（`scalarCount == 1`）。
    /// 【副作用说明】：纯函数无副作用。
    public static func isKanjiOrJapaneseIterationMark(_ ch: Character) -> Bool {
        guard let scalar = ch.unicodeScalars.first, ch.unicodeScalars.count == 1 else {
            return false
        }
        if isCJKUnifiedKanjiScalar(scalar) { return true }
        let v = scalar.value
        return v == 0x3005 || v == 0x30F6 || v == 0x30F5 || v == 0x3006 || v == 0x3007
    }

    /// 判定字符是否为日语全角宽字符（假名、全角符号或 CJK 汉字）。
    ///
    /// 【业务意图】：供 PDF 文本提取判断换行合并时是否省略空格。
    /// 【边界条件】：涵盖全角标点、平假名、片假名与扩展汉字。
    /// 【副作用说明】：纯函数无副作用。
    public static func isJapaneseWideCharacter(_ ch: Character) -> Bool {
        guard let scalar = ch.unicodeScalars.first else { return false }
        let v = scalar.value
        if (0x3000...0x30FF).contains(v) { return true }
        if (0xFF00...0xFFEF).contains(v) { return true }
        return isCJKUnifiedKanjiScalar(scalar)
    }

    /// 将 SwiftUI `Color` 转换为标准 CSS `rgba(...)` 或十六进制颜色字符串。
    ///
    /// 【业务意图】：将 `ThemeFactoryRegistry` 生产的 4 套主题 `KataruPalette` 动态映射为 HTML5 CSS 变量，保持与 App UI 完全一致。
    /// 【边界条件】：基于 sRGB 解析通道值并钳制于 `[0, 255]`。
    /// 【副作用说明】：纯函数无副作用。
    public static func cssColorString(from color: Color) -> String {
        let uiColor = UIColor(color)
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        if !uiColor.getRed(&r, green: &g, blue: &b, alpha: &a) {
            // 灰度色空间兜底
            var white: CGFloat = 0
            if uiColor.getWhite(&white, alpha: &a) {
                r = white; g = white; b = white
            }
        }
        let ri = min(255, max(0, Int((r * 255.0).rounded())))
        let gi = min(255, max(0, Int((g * 255.0).rounded())))
        let bi = min(255, max(0, Int((b * 255.0).rounded())))
        if a >= 0.995 {
            return String(format: "#%02X%02X%02X", ri, gi, bi)
        }
        return String(format: "rgba(%d, %d, %d, %.3f)", ri, gi, bi, min(1.0, max(0.0, Double(a))))
    }
}

/// 【职责说明】：为 PDF 原典生成器与诊断成绩单渲染器提供统一的纸墨打印色板、日语字体工厂、排版测高与页眉页脚绘制支持。
/// 【设计模式】：外观辅助模块 (PDF Graphics Support Helper)。
/// 【设计原则】：遵循代码复用原则(DRY)与单一职责原则(SRP)，色彩派生自 `ThemeFactoryRegistry`。
public enum PDFDrawingSupport {
    /// 【职责说明】：基于浅色和纸主题派生的高对比度印刷色板。
    /// 【设计模式】：不可变值对象。
    /// 【设计原则】：遵循依赖倒置原则(DIP)，复用主题工厂调色板而非硬编码魔数。
    public struct PrintPalette: Sendable {
        public let paper: UIColor
        public let cardSurface: UIColor
        public let sunken: UIColor
        public let hairline: UIColor
        public let inkPrimary: UIColor
        public let inkSecondary: UIColor
        public let inkTertiary: UIColor
        public let onAccentInk: UIColor
        public let vermilion: UIColor
        public let vermilionSoft: UIColor
        public let indigo: UIColor
        public let indigoSoft: UIColor
        public let evergreen: UIColor
        public let evergreenSoft: UIColor
        public let ochre: UIColor
        public let ochreSoft: UIColor
        public let crimson: UIColor
        public let crimsonSoft: UIColor

        public init(flavor: ThemeFlavor = .wasiSumi) {
            let lightPalette = ThemeFactoryRegistry.factory(for: flavor).makePalette(isDark: false)
            self.paper = UIColor(lightPalette.surfaceElevated)
            self.cardSurface = UIColor(lightPalette.canvas)
            self.sunken = UIColor(lightPalette.sunken)
            self.hairline = UIColor(lightPalette.hairline)
            self.inkPrimary = UIColor(lightPalette.inkPrimary)
            self.inkSecondary = UIColor(lightPalette.inkSecondary)
            self.inkTertiary = UIColor(lightPalette.inkTertiary)
            self.onAccentInk = UIColor(lightPalette.onAccentInk)
            self.vermilion = UIColor(lightPalette.vermilion)
            self.vermilionSoft = UIColor(lightPalette.vermilionSoft)
            self.indigo = UIColor(lightPalette.indigo)
            self.indigoSoft = UIColor(lightPalette.indigoSoft)
            self.evergreen = UIColor(lightPalette.evergreen)
            self.evergreenSoft = UIColor(lightPalette.evergreenSoft)
            self.ochre = UIColor(lightPalette.ochre)
            self.ochreSoft = UIColor(lightPalette.ochreSoft)
            self.crimson = UIColor(lightPalette.crimson)
            self.crimsonSoft = UIColor(lightPalette.crimsonSoft)
        }
    }

    /// 精确测量带段落样式的日语文本在给定宽度下的渲染高度。
    ///
    /// 【业务意图】：供多页 PDF 分页防截断与孤行控制统一调用。
    /// 【边界条件】：空字符串返回 0；向上取整避免末尾行被微像素裁切。
    /// 【副作用说明】：纯计算无副作用。
    public static func measureHeight(
        _ text: String,
        font: UIFont,
        style: NSParagraphStyle,
        width: CGFloat
    ) -> CGFloat {
        guard !text.isEmpty, width > 0 else { return 0 }
        let rect = (text as NSString).boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: font, .paragraphStyle: style],
            context: nil
        )
        return ceil(rect.height)
    }

    /// 创建适合日语书籍/报告排版的系统衬线字体。
    ///
    /// 【业务意图】：统一生成和纸印刷风格的标题与章节衬线字形。
    /// 【边界条件】：若系统不支持 `.serif` 描述符则回退标准系统字体。
    /// 【副作用说明】：纯函数无副作用。
    public static func serifFont(size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        if let descriptor = base.fontDescriptor.withDesign(.serif) {
            return UIFont(descriptor: descriptor, size: size)
        }
        return base
    }

    /// 统一绘制和纸页面底色、左侧装订线及带页码的页眉页脚。
    ///
    /// 【业务意图】：保证原典教材 PDF 与三眼诊断成绩单 PDF 具有统一的书斋出版级视觉规范。
    /// 【边界条件】：支持已知总页数或测量阶段占位总页数显示。
    /// 【副作用说明】：向当前 `UIGraphics` PDF 上下文绘制矢量路径与文字。
    public static func drawPageChrome(
        pageRect: CGRect,
        marginX: CGFloat,
        palette: PrintPalette,
        headerLeft: String,
        headerRight: String,
        footerLeft: String,
        pageNumber: Int,
        totalPages: Int?,
        drawHeaderAndFooter: Bool = true
    ) {
        palette.paper.setFill()
        UIRectFill(pageRect)

        // 左侧和纸装订细线
        palette.hairline.setStroke()
        let spine = UIBezierPath()
        spine.move(to: CGPoint(x: 26, y: 26))
        spine.addLine(to: CGPoint(x: 26, y: pageRect.height - 26))
        spine.lineWidth = 0.75
        spine.stroke()

        guard drawHeaderAndFooter else { return }

        let contentWidth = pageRect.width - marginX * 2
        let smallFont = UIFont.systemFont(ofSize: 8.8, weight: .regular)
        let rightBoldFont = UIFont.systemFont(ofSize: 9.0, weight: .semibold)
        let rightPara = NSMutableParagraphStyle()
        rightPara.alignment = .right

        // 页眉
        (headerLeft as NSString).draw(
            in: CGRect(x: marginX, y: 28, width: contentWidth * 0.72, height: 16),
            withAttributes: [.font: smallFont, .foregroundColor: palette.inkTertiary]
        )
        if !headerRight.isEmpty {
            (headerRight as NSString).draw(
                in: CGRect(x: marginX, y: 28, width: contentWidth, height: 16),
                withAttributes: [.font: rightBoldFont, .foregroundColor: palette.indigo, .paragraphStyle: rightPara]
            )
        }

        palette.hairline.setStroke()
        let topRule = UIBezierPath()
        topRule.move(to: CGPoint(x: marginX, y: 47))
        topRule.addLine(to: CGPoint(x: pageRect.width - marginX, y: 47))
        topRule.lineWidth = 0.65
        topRule.stroke()

        // 页脚
        let footerRuleY = pageRect.height - 44
        let bottomRule = UIBezierPath()
        bottomRule.move(to: CGPoint(x: marginX, y: footerRuleY))
        bottomRule.addLine(to: CGPoint(x: pageRect.width - marginX, y: footerRuleY))
        bottomRule.lineWidth = 0.6
        bottomRule.stroke()

        (footerLeft as NSString).draw(
            in: CGRect(x: marginX, y: footerRuleY + 7, width: contentWidth * 0.68, height: 16),
            withAttributes: [.font: smallFont, .foregroundColor: palette.inkTertiary]
        )

        let pageLabel = totalPages.map { "第 \(pageNumber) 頁 / 全 \($0) 頁" } ?? "第 \(pageNumber) 頁"
        (pageLabel as NSString).draw(
            in: CGRect(x: marginX, y: footerRuleY + 7, width: contentWidth, height: 16),
            withAttributes: [
                .font: UIFont.monospacedDigitSystemFont(ofSize: 8.8, weight: .semibold),
                .foregroundColor: palette.inkSecondary,
                .paragraphStyle: rightPara
            ]
        )
    }
}
