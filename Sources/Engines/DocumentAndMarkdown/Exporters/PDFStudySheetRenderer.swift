import CoreText
import Foundation
import UIKit

/// 【职责说明】：多页排版优雅的日语学习与三眼诊断成绩单 PDF 导出策略协议。
/// 【设计模式】：策略模式接口 (Strategy Interface)。
/// 【设计原则】：遵循接口隔离原则(ISP)与依赖倒置原则(DIP)。
public protocol IPDFStudySheetExportStrategy: Sendable {
    /// 生成包含核心命题、费曼草稿、三眼诊断雷达/成绩单、比喻卡与口述波形的 A4 多页 PDF 二进制数据。
    ///
    /// 【业务意图】：导出可打印及共享的书斋级学习诊断成绩单 PDF。
    /// 【边界条件】：缺少诊断报告或草稿为空时仍输出合法结构化 PDF。
    /// 【副作用说明】：纯内存绘制无文件写入。
    func renderStudySheetPDF(
        concept: ConceptUnit,
        report: GapDiagnosticReport?
    ) -> Data
}

/// 【职责说明】：基于 `UIGraphicsPDFRenderer` 与 `CoreGraphics` 的和纸风格日语学习＆三眼诊断成绩单 PDF 渲染器。
/// 【设计模式】：策略模式 + 两阶段分页模板方法 (Strategy + Two-Pass Pagination)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约。
public struct PDFStudySheetRenderer: IPDFStudySheetExportStrategy {
    private let parser: IMarkdownAstParser

    public init(parser: IMarkdownAstParser = JapaneseMarkdownAstParser()) {
        self.parser = parser
    }

    /// 渲染完整日语费曼学习诊断成绩单 PDF。
    ///
    /// 【业务意图】：产出可用于打印复盘、考前冲刺或导师批阅的高密度和纸排版多页 PDF 成绩单。
    /// 【边界条件】：即使用户尚未生成诊断报告或尚未撰写正文，也能稳健输出结构完整且页码准确的 PDF。
    /// 【副作用说明】：纯内存渲染输出 `Data`。
    public func renderStudySheetPDF(
        concept: ConceptUnit,
        report: GapDiagnosticReport?
    ) -> Data {
        let pageRect = CGRect(x: 0, y: 0, width: 595.2, height: 841.8) // A4
        let ast = parser.parse(concept.markdownDraft)
        let effectiveReport = report ?? concept.lastReport

        // 第一阶段：干跑计算精准总页数
        let totalPages = executeRenderPass(
            concept: concept,
            ast: ast,
            report: effectiveReport,
            pageRect: pageRect,
            knownTotalPages: nil
        ).totalPages

        // 第二阶段：携带准确总页数输出正式 PDF Data
        return executeRenderPass(
            concept: concept,
            ast: ast,
            report: effectiveReport,
            pageRect: pageRect,
            knownTotalPages: max(1, totalPages)
        ).data
    }
}

// MARK: - 私有两阶段渲染核心与矢量图表绘制

private extension PDFStudySheetRenderer {
    typealias SheetColors = PDFDrawingSupport.PrintPalette

    func executeRenderPass(
        concept: ConceptUnit,
        ast: MarkdownDocumentAST,
        report: GapDiagnosticReport?,
        pageRect: CGRect,
        knownTotalPages: Int?
    ) -> (data: Data, totalPages: Int) {
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextTitle as String: "\(concept.title) — 語るノート 学習診断シート",
            kCGPDFContextAuthor as String: "語るノート（KataruNote）",
            kCGPDFContextSubject as String: concept.discipline.japaneseTitle
        ]
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)
        var pageCount = 0

        let pdfData = renderer.pdfData { ctx in
            let colors = SheetColors()
            let marginX: CGFloat = 46
            let topContentY: CGFloat = 62
            let bottomContentY: CGFloat = pageRect.height - 58
            let contentWidth: CGFloat = pageRect.width - marginX * 2

            let titleFont = PDFDrawingSupport.serifFont(size: 21, weight: .bold)
            let h1Font = PDFDrawingSupport.serifFont(size: 16, weight: .bold)
            let h2Font = PDFDrawingSupport.serifFont(size: 13.5, weight: .semibold)
            let bodyFont = UIFont.systemFont(ofSize: 10.4, weight: .regular)
            let boldBodyFont = UIFont.systemFont(ofSize: 10.4, weight: .bold)
            let smallFont = UIFont.systemFont(ofSize: 8.8, weight: .regular)
            let labelFont = UIFont.systemFont(ofSize: 9.2, weight: .bold)
            let monoFont = UIFont.monospacedSystemFont(ofSize: 9.2, weight: .regular)

            let bodyPara = NSMutableParagraphStyle()
            bodyPara.lineHeightMultiple = 1.54

            var cursorY: CGFloat = topContentY
            let dateStr = JapaneseFormatters.fullDateWithWeekday(concept.updatedAt)

            @discardableResult
            func beginNewPage() -> CGFloat {
                ctx.beginPage()
                pageCount += 1
                PDFDrawingSupport.drawPageChrome(
                    pageRect: pageRect,
                    marginX: marginX,
                    palette: colors,
                    headerLeft: "語るノート ｜ ファインマン概念解体＆三眼診断シート",
                    headerRight: concept.discipline.japaneseTitle,
                    footerLeft: "出力日：\(dateStr) ・ 対象：\(concept.targetAudience.audienceNoun)",
                    pageNumber: pageCount,
                    totalPages: knownTotalPages,
                    drawHeaderAndFooter: true
                )
                return topContentY
            }

            func ensureSpace(_ height: CGFloat) {
                if cursorY + height > bottomContentY {
                    cursorY = beginNewPage()
                }
            }

            func drawSectionHeading(_ title: String) {
                ensureSpace(38)
                cursorY += 6
                colors.vermilion.setFill()
                UIRectFill(CGRect(x: marginX, y: cursorY + 3, width: 3.5, height: 14))
                (title as NSString).draw(
                    in: CGRect(x: marginX + 10, y: cursorY, width: contentWidth - 10, height: 22),
                    withAttributes: [.font: h2Font, .foregroundColor: colors.inkPrimary]
                )
                cursorY += 22
                colors.hairline.setStroke()
                let rule = UIBezierPath()
                rule.move(to: CGPoint(x: marginX, y: cursorY))
                rule.addLine(to: CGPoint(x: pageRect.width - marginX, y: cursorY))
                rule.lineWidth = 0.6
                rule.stroke()
                cursorY += 10
            }

            // 开始第1页
            cursorY = beginNewPage()

            // 1. 概念抬头卡 + 矢量朱印掌握度印章
            let sealSize: CGFloat = 58
            let titleWidth = contentWidth - sealSize - 16
            let titleHeight = measureHeight(concept.title, font: titleFont, style: bodyPara, width: titleWidth)
            let headerHeight = max(sealSize + 24, titleHeight + 52)
            let headerRect = CGRect(x: marginX, y: cursorY, width: contentWidth, height: headerHeight)

            colors.cardSurface.setFill()
            UIBezierPath(roundedRect: headerRect, cornerRadius: 10).fill()
            colors.hairline.setStroke()
            let headerBorder = UIBezierPath(roundedRect: headerRect, cornerRadius: 10)
            headerBorder.lineWidth = 0.8
            headerBorder.stroke()

            let metaTop = "\(concept.discipline.rootTagPath)  ・  \(concept.currentStage.code) \(concept.currentStage.japaneseTitle)  ・  \(ast.manuscriptMetrics.japaneseSummaryLabel)"
            (metaTop as NSString).draw(
                in: CGRect(x: marginX + 14, y: cursorY + 12, width: titleWidth, height: 15),
                withAttributes: [.font: labelFont, .foregroundColor: colors.indigo]
            )
            (concept.title as NSString).draw(
                in: CGRect(x: marginX + 14, y: cursorY + 30, width: titleWidth, height: titleHeight + 4),
                withAttributes: [.font: titleFont, .foregroundColor: colors.inkPrimary, .paragraphStyle: bodyPara]
            )
            if !concept.rubyTitle.isEmpty {
                ("読み：\(concept.rubyTitle)" as NSString).draw(
                    in: CGRect(x: marginX + 14, y: cursorY + 32 + titleHeight, width: titleWidth, height: 16),
                    withAttributes: [.font: smallFont, .foregroundColor: colors.inkSecondary]
                )
            }

            // 右侧矢量掌握度印章
            drawMasteryHankoSeal(
                in: ctx.cgContext,
                rect: CGRect(
                    x: headerRect.maxX - sealSize - 14,
                    y: cursorY + (headerHeight - sealSize) / 2,
                    width: sealSize,
                    height: sealSize
                ),
                mastery: concept.masteryLevel,
                colors: colors
            )

            cursorY += headerHeight + 14

            // 2. 核心命题横幅
            let thesis = concept.coreThesis.trimmingCharacters(in: .whitespacesAndNewlines)
            if !thesis.isEmpty {
                let tHeight = measureHeight(thesis, font: boldBodyFont, style: bodyPara, width: contentWidth - 28)
                let boxH = tHeight + 32
                ensureSpace(boxH + 10)
                let boxRect = CGRect(x: marginX, y: cursorY, width: contentWidth, height: boxH)
                colors.vermilionSoft.setFill()
                UIBezierPath(roundedRect: boxRect, cornerRadius: 8).fill()
                colors.vermilion.setFill()
                UIBezierPath(rect: CGRect(x: marginX, y: cursorY, width: 4, height: boxH)).fill()

                ("核心命題（ひとことで言うと）" as NSString).draw(
                    in: CGRect(x: marginX + 14, y: cursorY + 8, width: contentWidth - 28, height: 14),
                    withAttributes: [.font: labelFont, .foregroundColor: colors.vermilion]
                )
                (thesis as NSString).draw(
                    in: CGRect(x: marginX + 14, y: cursorY + 24, width: contentWidth - 28, height: tHeight + 4),
                    withAttributes: [.font: boldBodyFont, .foregroundColor: colors.inkPrimary, .paragraphStyle: bodyPara]
                )
                cursorY += boxH + 14
            }

            // 3. 三眼診断雷达图与成绩条卡
            if let report {
                ensureSpace(168)
                drawDiagnosticScorecard(
                    in: ctx.cgContext,
                    rect: CGRect(x: marginX, y: cursorY, width: contentWidth, height: 152),
                    report: report,
                    colors: colors
                )
                cursorY += 164
            }

            // 4. 费曼解释正文（AST 遍历排版）
            drawSectionHeading("自分の言葉による解体ノート（ファインマン素描）")
            if ast.blocks.isEmpty {
                let emptyMsg = "本文がまだ記述されていません。"
                ensureSpace(24)
                (emptyMsg as NSString).draw(
                    in: CGRect(x: marginX, y: cursorY, width: contentWidth, height: 20),
                    withAttributes: [.font: bodyFont, .foregroundColor: colors.inkTertiary]
                )
                cursorY += 26
            } else {
                for block in ast.blocks {
                    drawASTBlock(
                        block,
                        colors: colors,
                        marginX: marginX,
                        contentWidth: contentWidth,
                        h1Font: h1Font,
                        h2Font: h2Font,
                        bodyFont: bodyFont,
                        boldBodyFont: boldBodyFont,
                        smallFont: smallFont,
                        monoFont: monoFont,
                        bodyPara: bodyPara,
                        cursorY: &cursorY,
                        ensureSpace: { needed, y in
                            if y + needed > bottomContentY {
                                y = beginNewPage()
                            }
                        }
                    )
                }
            }

            // 5. 适用境界与反例
            let boundary = concept.boundaryCounterexample.trimmingCharacters(in: .whitespacesAndNewlines)
            if !boundary.isEmpty {
                drawSectionHeading("適用境界・反例条件")
                let bHeight = measureHeight(boundary, font: bodyFont, style: bodyPara, width: contentWidth - 24)
                let boxH = bHeight + 20
                ensureSpace(boxH + 10)
                let rect = CGRect(x: marginX, y: cursorY, width: contentWidth, height: boxH)
                colors.vermilionSoft.setFill()
                UIBezierPath(roundedRect: rect, cornerRadius: 8).fill()
                colors.vermilion.setFill()
                UIBezierPath(rect: CGRect(x: marginX, y: cursorY, width: 3.5, height: boxH)).fill()
                (boundary as NSString).draw(
                    in: CGRect(x: marginX + 12, y: cursorY + 10, width: contentWidth - 24, height: bHeight + 4),
                    withAttributes: [.font: bodyFont, .foregroundColor: colors.inkPrimary, .paragraphStyle: bodyPara]
                )
                cursorY += boxH + 12
            }

            // 6. 术语平易化建议与诊断漏洞表
            if let report, (!report.jargonSuggestions.isEmpty || !report.gaps.isEmpty) {
                drawSectionHeading("三眼診断 詳細フィードバック")
                for sug in report.jargonSuggestions {
                    let termHeader = DocumentFormattingSupport.formatTermWithOptionalReading(sug.term, readingKana: sug.readingKana)
                    let rowText = "・\(termHeader) → 言い換え：\(sug.plainReplacements.joined(separator: "・")) ／ 比喩：\(sug.everydayAnalogyHint)"
                    let rH = measureHeight(rowText, font: bodyFont, style: bodyPara, width: contentWidth - 16)
                    ensureSpace(rH + 10)
                    colors.ochreSoft.setFill()
                    UIBezierPath(roundedRect: CGRect(x: marginX, y: cursorY, width: contentWidth, height: rH + 8), cornerRadius: 5).fill()
                    (rowText as NSString).draw(
                        in: CGRect(x: marginX + 8, y: cursorY + 4, width: contentWidth - 16, height: rH + 2),
                        withAttributes: [.font: bodyFont, .foregroundColor: colors.inkPrimary, .paragraphStyle: bodyPara]
                    )
                    cursorY += rH + 12
                }
                for gap in report.gaps {
                    let gText = "[\(gap.category.japaneseTitle)] \(gap.title)：\(gap.explanation)（対策：\(gap.actionablePrompt)）"
                    let gH = measureHeight(gText, font: smallFont, style: bodyPara, width: contentWidth - 14)
                    ensureSpace(gH + 10)
                    (gText as NSString).draw(
                        in: CGRect(x: marginX + 8, y: cursorY, width: contentWidth - 14, height: gH + 4),
                        withAttributes: [.font: smallFont, .foregroundColor: colors.crimson, .paragraphStyle: bodyPara]
                    )
                    cursorY += gH + 8
                }
            }

            // 7. 因果检查点清单
            if !concept.checkpoints.isEmpty {
                drawSectionHeading("因果チェックポイント達成状況")
                for cp in concept.checkpoints {
                    let statusText = cp.isSatisfied ? "達成" : "未確認"
                    let line = "\(cp.title) — \(cp.causalQuestion)"
                    let h = measureHeight(line, font: bodyFont, style: bodyPara, width: contentWidth - 64)
                    ensureSpace(h + 12)

                    let badgeRect = CGRect(x: marginX, y: cursorY + 2, width: 46, height: 16)
                    let badgeBg = cp.isSatisfied ? colors.evergreenSoft : colors.ochreSoft
                    let badgeFg = cp.isSatisfied ? colors.evergreen : colors.ochre
                    badgeBg.setFill()
                    UIBezierPath(roundedRect: badgeRect, cornerRadius: 8).fill()
                    let centerPara = NSMutableParagraphStyle()
                    centerPara.alignment = .center
                    (statusText as NSString).draw(
                        in: badgeRect.offsetBy(dx: 0, dy: 2),
                        withAttributes: [.font: UIFont.systemFont(ofSize: 8.2, weight: .bold), .foregroundColor: badgeFg, .paragraphStyle: centerPara]
                    )

                    (line as NSString).draw(
                        in: CGRect(x: marginX + 56, y: cursorY, width: contentWidth - 56, height: h + 4),
                        withAttributes: [.font: bodyFont, .foregroundColor: colors.inkPrimary, .paragraphStyle: bodyPara]
                    )
                    cursorY += max(20, h + 8)
                }
            }

            // 8. 原典摘录与日常比喻
            if !concept.analogies.isEmpty {
                drawSectionHeading("日常比喩ラボ")
                for card in concept.analogies {
                    let text = "【\(card.sourceDomainThing)】\(card.mappingExplanation)（境界：\(card.breakingBoundary)）"
                    let h = measureHeight(text, font: bodyFont, style: bodyPara, width: contentWidth - 16)
                    ensureSpace(h + 14)
                    let r = CGRect(x: marginX, y: cursorY, width: contentWidth, height: h + 10)
                    colors.evergreenSoft.setFill()
                    UIBezierPath(roundedRect: r, cornerRadius: 6).fill()
                    (text as NSString).draw(
                        in: CGRect(x: marginX + 8, y: cursorY + 5, width: contentWidth - 16, height: h + 2),
                        withAttributes: [.font: bodyFont, .foregroundColor: colors.inkPrimary, .paragraphStyle: bodyPara]
                    )
                    cursorY += h + 15
                }
            }

            if !concept.excerpts.isEmpty {
                drawSectionHeading("原典抜粋アンカー")
                for ex in concept.excerpts {
                    let head = "\(ex.documentTitle) ・ \(ex.chapterLabel) ・ p.\(ex.pageNumber)"
                    let h1 = measureHeight(head, font: labelFont, style: bodyPara, width: contentWidth - 18)
                    let h2 = measureHeight(ex.highlightedText, font: smallFont, style: bodyPara, width: contentWidth - 18)
                    let totalH = h1 + h2 + 16
                    ensureSpace(totalH + 8)
                    colors.indigo.setFill()
                    UIRectFill(CGRect(x: marginX, y: cursorY, width: 3, height: totalH))
                    (head as NSString).draw(
                        in: CGRect(x: marginX + 10, y: cursorY + 2, width: contentWidth - 18, height: h1 + 2),
                        withAttributes: [.font: labelFont, .foregroundColor: colors.indigo]
                    )
                    (ex.highlightedText as NSString).draw(
                        in: CGRect(x: marginX + 10, y: cursorY + 6 + h1, width: contentWidth - 18, height: h2 + 4),
                        withAttributes: [.font: smallFont, .foregroundColor: colors.inkSecondary, .paragraphStyle: bodyPara]
                    )
                    cursorY += totalH + 10
                }
            }

            // 9. 最新口述讲演记录与矢量声波图
            if let oral = concept.oralSessions.last {
                drawSectionHeading("60秒口述講義レコーディング記録")
                ensureSpace(92)
                drawOralWaveformStrip(
                    in: ctx.cgContext,
                    rect: CGRect(x: marginX, y: cursorY, width: contentWidth, height: 76),
                    session: oral,
                    colors: colors
                )
                cursorY += 86
            }
        }

        return (pdfData, pageCount)
    }

    func drawMasteryHankoSeal(
        in cg: CGContext,
        rect: CGRect,
        mastery: MasteryLevel,
        colors: SheetColors
    ) {
        let accent: UIColor
        switch mastery {
        case .l0Unstarted: accent = colors.inkTertiary
        case .l1JargonEcho: accent = colors.ochre
        case .l2CausalClosure: accent = colors.evergreen
        case .l3TransferMastery: accent = colors.vermilion
        }

        cg.saveGState()
        accent.withAlphaComponent(0.08).setFill()
        let outer = UIBezierPath(roundedRect: rect, cornerRadius: 8)
        outer.fill()
        accent.setStroke()
        outer.lineWidth = 2.0
        outer.stroke()

        let inner = UIBezierPath(roundedRect: rect.insetBy(dx: 4, dy: 4), cornerRadius: 5)
        inner.lineWidth = 0.7
        inner.stroke()

        let para = NSMutableParagraphStyle()
        para.alignment = .center
        (mastery.code as NSString).draw(
            in: CGRect(x: rect.minX, y: rect.minY + 10, width: rect.width, height: 22),
            withAttributes: [
                .font: PDFDrawingSupport.serifFont(size: 17, weight: .bold),
                .foregroundColor: accent,
                .paragraphStyle: para
            ]
        )
        let shortDesc: String
        switch mastery {
        case .l0Unstarted: shortDesc = "未着手"
        case .l1JargonEcho: shortDesc = "暗記段階"
        case .l2CausalClosure: shortDesc = "因果閉環"
        case .l3TransferMastery: shortDesc = "自由自在"
        }
        (shortDesc as NSString).draw(
            in: CGRect(x: rect.minX, y: rect.minY + 34, width: rect.width, height: 14),
            withAttributes: [
                .font: UIFont.systemFont(ofSize: 8.5, weight: .bold),
                .foregroundColor: accent,
                .paragraphStyle: para
            ]
        )
        cg.restoreGState()
    }

    func drawDiagnosticScorecard(
        in cg: CGContext,
        rect: CGRect,
        report: GapDiagnosticReport,
        colors: SheetColors
    ) {
        cg.saveGState()
        colors.cardSurface.setFill()
        UIBezierPath(roundedRect: rect, cornerRadius: 10).fill()
        colors.hairline.setStroke()
        let border = UIBezierPath(roundedRect: rect, cornerRadius: 10)
        border.lineWidth = 0.8
        border.stroke()

        // 左侧三轴雷达图（将 0.0~1.0 或 0~100 分值统一归一化后再映射到雷达半径）
        let clarityPct = DocumentFormattingSupport.normalizedPercent(from: report.clarityScore)
        let causalPct = DocumentFormattingSupport.normalizedPercent(from: report.causalClosureScore)
        let boundaryPct = DocumentFormattingSupport.normalizedPercent(from: report.boundaryCompletenessScore)
        let overallInt = Int(min(100.0, max(0.0, report.overallFeynmanScore)).rounded())

        let radarCenter = CGPoint(x: rect.minX + 76, y: rect.minY + 80)
        let radius: CGFloat = 46
        let ratios = [
            min(1.0, max(0.08, clarityPct / 100.0)),
            min(1.0, max(0.08, causalPct / 100.0)),
            min(1.0, max(0.08, boundaryPct / 100.0))
        ]
        let angles: [CGFloat] = [-.pi / 2, .pi / 6, 5 * .pi / 6]

        // 同心基准网格三角形
        for scale in [0.35, 0.68, 1.0] {
            let tri = UIBezierPath()
            for (idx, angle) in angles.enumerated() {
                let p = CGPoint(
                    x: radarCenter.x + cos(angle) * radius * scale,
                    y: radarCenter.y + sin(angle) * radius * scale
                )
                if idx == 0 { tri.move(to: p) } else { tri.addLine(to: p) }
            }
            tri.close()
            colors.hairline.setStroke()
            tri.lineWidth = 0.7
            tri.stroke()
        }

        // 实际诊断多边形
        let dataPoly = UIBezierPath()
        for (idx, angle) in angles.enumerated() {
            let r = radius * CGFloat(ratios[idx])
            let p = CGPoint(x: radarCenter.x + cos(angle) * r, y: radarCenter.y + sin(angle) * r)
            if idx == 0 { dataPoly.move(to: p) } else { dataPoly.addLine(to: p) }
        }
        dataPoly.close()
        colors.indigoSoft.setFill()
        dataPoly.fill()
        colors.indigo.setStroke()
        dataPoly.lineWidth = 1.6
        dataPoly.stroke()

        let axisLabels = ["明瞭", "因果", "境界"]
        let labelStyle = NSMutableParagraphStyle()
        labelStyle.alignment = .center
        for (idx, angle) in angles.enumerated() {
            let lx = radarCenter.x + cos(angle) * (radius + 14) - 16
            let ly = radarCenter.y + sin(angle) * (radius + 12) - 7
            (axisLabels[idx] as NSString).draw(
                in: CGRect(x: lx, y: ly, width: 32, height: 14),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 8.2, weight: .bold),
                    .foregroundColor: colors.inkSecondary,
                    .paragraphStyle: labelStyle
                ]
            )
        }

        // 右侧三维进度条与总评
        let rightX = rect.minX + 158
        let rightW = rect.width - 174
        let headline = "三眼診断 総合スコア：\(overallInt) / 100点（推奨：\(report.recommendedMastery.japaneseTitle)）"
        (headline as NSString).draw(
            in: CGRect(x: rightX, y: rect.minY + 14, width: rightW, height: 18),
            withAttributes: [.font: UIFont.systemFont(ofSize: 10.5, weight: .bold), .foregroundColor: colors.inkPrimary]
        )

        let metrics: [(String, Double, UIColor)] = [
            ("平易さ・明瞭性（用語逃げ回避）", clarityPct, colors.evergreen),
            ("因果閉環の密度（論理接続）", causalPct, colors.indigo),
            ("境界・反例の堅牢性", boundaryPct, colors.vermilion)
        ]

        var barY = rect.minY + 40
        for (label, value, color) in metrics {
            (label as NSString).draw(
                in: CGRect(x: rightX, y: barY, width: rightW - 44, height: 14),
                withAttributes: [.font: UIFont.systemFont(ofSize: 8.6, weight: .medium), .foregroundColor: colors.inkSecondary]
            )
            let rightP = NSMutableParagraphStyle()
            rightP.alignment = .right
            ("\(Int(value.rounded()))点" as NSString).draw(
                in: CGRect(x: rightX, y: barY, width: rightW, height: 14),
                withAttributes: [
                    .font: UIFont.monospacedDigitSystemFont(ofSize: 8.8, weight: .bold),
                    .foregroundColor: color,
                    .paragraphStyle: rightP
                ]
            )
            let track = CGRect(x: rightX, y: barY + 14, width: rightW, height: 6)
            colors.sunken.setFill()
            UIBezierPath(roundedRect: track, cornerRadius: 3).fill()
            let fillW = max(4, track.width * CGFloat(min(100, max(0, value)) / 100.0))
            color.setFill()
            UIBezierPath(roundedRect: CGRect(x: track.minX, y: track.minY, width: fillW, height: 6), cornerRadius: 3).fill()
            barY += 25
        }

        let summaryPara = NSMutableParagraphStyle()
        summaryPara.lineHeightMultiple = 1.35
        (report.summaryFeedback as NSString).draw(
            in: CGRect(x: rightX, y: rect.minY + 116, width: rightW, height: 30),
            withAttributes: [
                .font: UIFont.systemFont(ofSize: 8.6, weight: .regular),
                .foregroundColor: colors.inkPrimary,
                .paragraphStyle: summaryPara
            ]
        )
        cg.restoreGState()
    }

    func drawOralWaveformStrip(
        in cg: CGContext,
        rect: CGRect,
        session: OralSession,
        colors: SheetColors
    ) {
        cg.saveGState()
        colors.cardSurface.setFill()
        UIBezierPath(roundedRect: rect, cornerRadius: 8).fill()
        colors.hairline.setStroke()
        let border = UIBezierPath(roundedRect: rect, cornerRadius: 8)
        border.lineWidth = 0.7
        border.stroke()

        let stats = "録音時間：\(Int(session.durationSeconds.rounded()))秒  ｜  話速：\(Int(session.moraePerMinute.rounded())) モーラ/分  ｜  流暢度：\(Int(session.fluencyScore.rounded()))点  ｜  詰まり検知：\(session.hesitationMarkers.count)回"
        (stats as NSString).draw(
            in: CGRect(x: rect.minX + 12, y: rect.minY + 8, width: rect.width - 24, height: 16),
            withAttributes: [.font: UIFont.monospacedDigitSystemFont(ofSize: 9.0, weight: .semibold), .foregroundColor: colors.indigo]
        )

        let waveRect = CGRect(x: rect.minX + 12, y: rect.minY + 30, width: rect.width - 24, height: 36)
        let samples = session.normalizedWaveformSamples.isEmpty ? [0.2, 0.5, 0.7, 0.4, 0.8, 0.3] : session.normalizedWaveformSamples
        let barCount = min(72, samples.count)
        let step = max(1, samples.count / max(1, barCount))
        let slotW = waveRect.width / CGFloat(max(1, barCount))
        let barW = max(1.8, slotW * 0.58)

        var idx = 0
        var bar = 0
        while idx < samples.count && bar < barCount {
            let amp = CGFloat(min(1.0, max(0.08, samples[idx])))
            let barH = waveRect.height * amp
            let x = waveRect.minX + CGFloat(bar) * slotW
            let y = waveRect.midY - barH / 2
            colors.indigo.withAlphaComponent(amp < 0.16 ? 0.35 : 0.88).setFill()
            UIBezierPath(roundedRect: CGRect(x: x, y: y, width: barW, height: barH), cornerRadius: barW / 2).fill()
            bar += 1
            idx += step
        }
        cg.restoreGState()
    }

    func drawASTBlock(
        _ block: MarkdownBlockNode,
        colors: SheetColors,
        marginX: CGFloat,
        contentWidth: CGFloat,
        h1Font: UIFont,
        h2Font: UIFont,
        bodyFont: UIFont,
        boldBodyFont: UIFont,
        smallFont: UIFont,
        monoFont: UIFont,
        bodyPara: NSMutableParagraphStyle,
        cursorY: inout CGFloat,
        ensureSpace: (CGFloat, inout CGFloat) -> Void
    ) {
        switch block {
        case .heading(_, let level, _, _, let inlines, _):
            let text = renderPlainWithJapaneseRuby(inlines)
            let font = level <= 1 ? h1Font : (level == 2 ? h2Font : boldBodyFont)
            let h = measureHeight(text, font: font, style: bodyPara, width: contentWidth)
            ensureSpace(h + 20, &cursorY)
            cursorY += 4
            (text as NSString).draw(
                in: CGRect(x: marginX, y: cursorY, width: contentWidth, height: h + 4),
                withAttributes: [.font: font, .foregroundColor: level <= 2 ? colors.inkPrimary : colors.indigo, .paragraphStyle: bodyPara]
            )
            cursorY += h + 8

        case .paragraph(_, let inlines, _):
            let text = renderPlainWithJapaneseRuby(inlines)
            guard !text.isEmpty else { return }
            let h = measureHeight(text, font: bodyFont, style: bodyPara, width: contentWidth)
            ensureSpace(h + 8, &cursorY)
            (text as NSString).draw(
                in: CGRect(x: marginX, y: cursorY, width: contentWidth, height: h + 4),
                withAttributes: [.font: bodyFont, .foregroundColor: colors.inkPrimary, .paragraphStyle: bodyPara]
            )
            cursorY += h + 9

        case .callout(_, let kind, let title, let children, _):
            let bodyText = children.map { renderBlockPlainText($0) }.joined(separator: "\n")
            let headerText = "[\(kind.japaneseDefaultTitle)] \(title)"
            let h1 = measureHeight(headerText, font: boldBodyFont, style: bodyPara, width: contentWidth - 24)
            let h2 = bodyText.isEmpty ? 0 : measureHeight(bodyText, font: bodyFont, style: bodyPara, width: contentWidth - 24)
            let totalH = h1 + h2 + 20
            ensureSpace(totalH + 10, &cursorY)

            let accent: UIColor
            let bg: UIColor
            switch kind {
            case .point: accent = colors.indigo; bg = colors.indigoSoft
            case .boundary: accent = colors.vermilion; bg = colors.vermilionSoft
            case .causal: accent = colors.evergreen; bg = colors.evergreenSoft
            case .analogy: accent = colors.ochre; bg = colors.ochreSoft
            case .warning: accent = colors.crimson; bg = colors.crimsonSoft
            case .note: accent = colors.inkSecondary; bg = colors.cardSurface
            }

            bg.setFill()
            UIBezierPath(roundedRect: CGRect(x: marginX, y: cursorY, width: contentWidth, height: totalH), cornerRadius: 7).fill()
            accent.setFill()
            UIBezierPath(rect: CGRect(x: marginX, y: cursorY, width: 3.5, height: totalH)).fill()

            (headerText as NSString).draw(
                in: CGRect(x: marginX + 12, y: cursorY + 7, width: contentWidth - 24, height: h1 + 2),
                withAttributes: [.font: boldBodyFont, .foregroundColor: accent, .paragraphStyle: bodyPara]
            )
            if !bodyText.isEmpty {
                (bodyText as NSString).draw(
                    in: CGRect(x: marginX + 12, y: cursorY + 11 + h1, width: contentWidth - 24, height: h2 + 4),
                    withAttributes: [.font: bodyFont, .foregroundColor: colors.inkPrimary, .paragraphStyle: bodyPara]
                )
            }
            cursorY += totalH + 11

        case .blockquote(_, _, let children, _):
            let text = children.map { renderBlockPlainText($0) }.joined(separator: "\n")
            let h = measureHeight(text, font: bodyFont, style: bodyPara, width: contentWidth - 20)
            ensureSpace(h + 10, &cursorY)
            colors.indigo.setFill()
            UIRectFill(CGRect(x: marginX + 4, y: cursorY, width: 2.5, height: h + 6))
            (text as NSString).draw(
                in: CGRect(x: marginX + 16, y: cursorY + 2, width: contentWidth - 20, height: h + 4),
                withAttributes: [.font: bodyFont, .foregroundColor: colors.inkSecondary, .paragraphStyle: bodyPara]
            )
            cursorY += h + 10

        case .list(_, _, let items, _):
            for item in items {
                let bullet = item.isTask ? (item.isChecked ? "☑ " : "☐ ") : (item.orderNumber.map { "\($0). " } ?? "・ ")
                let text = bullet + renderPlainWithJapaneseRuby(item.inlines)
                let indentPx = CGFloat(min(48, item.indent * 6))
                let h = measureHeight(text, font: bodyFont, style: bodyPara, width: contentWidth - indentPx)
                ensureSpace(h + 6, &cursorY)
                (text as NSString).draw(
                    in: CGRect(x: marginX + indentPx, y: cursorY, width: contentWidth - indentPx, height: h + 3),
                    withAttributes: [.font: bodyFont, .foregroundColor: colors.inkPrimary, .paragraphStyle: bodyPara]
                )
                cursorY += h + 5
            }
            cursorY += 5

        case .codeBlock(_, _, let code, _):
            let h = measureHeight(code, font: monoFont, style: bodyPara, width: contentWidth - 20)
            let boxH = h + 16
            ensureSpace(boxH + 8, &cursorY)
            colors.sunken.setFill()
            UIBezierPath(roundedRect: CGRect(x: marginX, y: cursorY, width: contentWidth, height: boxH), cornerRadius: 6).fill()
            (code as NSString).draw(
                in: CGRect(x: marginX + 10, y: cursorY + 8, width: contentWidth - 20, height: h + 4),
                withAttributes: [.font: monoFont, .foregroundColor: colors.inkPrimary, .paragraphStyle: bodyPara]
            )
            cursorY += boxH + 10

        case .table(_, let headers, _, let rows, _):
            let headerStr = headers.map { renderPlainWithJapaneseRuby($0.inlines) }.joined(separator: " ｜ ")
            let hH = measureHeight(headerStr, font: boldBodyFont, style: bodyPara, width: contentWidth - 16)
            ensureSpace(hH + 24, &cursorY)
            colors.sunken.setFill()
            UIRectFill(CGRect(x: marginX, y: cursorY, width: contentWidth, height: hH + 8))
            (headerStr as NSString).draw(
                in: CGRect(x: marginX + 8, y: cursorY + 4, width: contentWidth - 16, height: hH + 2),
                withAttributes: [.font: boldBodyFont, .foregroundColor: colors.inkPrimary]
            )
            cursorY += hH + 10

            for row in rows {
                let rowStr = row.map { renderPlainWithJapaneseRuby($0.inlines) }.joined(separator: " ｜ ")
                let rH = measureHeight(rowStr, font: smallFont, style: bodyPara, width: contentWidth - 16)
                ensureSpace(rH + 8, &cursorY)
                (rowStr as NSString).draw(
                    in: CGRect(x: marginX + 8, y: cursorY + 2, width: contentWidth - 16, height: rH + 2),
                    withAttributes: [.font: smallFont, .foregroundColor: colors.inkSecondary]
                )
                cursorY += rH + 7
            }
            cursorY += 6

        case .thematicBreak:
            ensureSpace(14, &cursorY)
            colors.hairline.setStroke()
            let line = UIBezierPath()
            line.move(to: CGPoint(x: marginX, y: cursorY + 6))
            line.addLine(to: CGPoint(x: marginX + contentWidth, y: cursorY + 6))
            line.lineWidth = 0.7
            line.stroke()
            cursorY += 14

        case .footnoteDefinition(_, let id, let inlines, _):
            let text = "[\(id)] " + renderPlainWithJapaneseRuby(inlines)
            let h = measureHeight(text, font: smallFont, style: bodyPara, width: contentWidth)
            ensureSpace(h + 8, &cursorY)
            (text as NSString).draw(
                in: CGRect(x: marginX, y: cursorY, width: contentWidth, height: h + 3),
                withAttributes: [.font: smallFont, .foregroundColor: colors.inkSecondary, .paragraphStyle: bodyPara]
            )
            cursorY += h + 6
        }
    }

    func renderBlockPlainText(_ block: MarkdownBlockNode) -> String {
        switch block {
        case .paragraph(_, let inlines, _): return renderPlainWithJapaneseRuby(inlines)
        case .heading(_, _, _, _, let inlines, _): return renderPlainWithJapaneseRuby(inlines)
        default: return block.plainVisibleText
        }
    }

    func renderPlainWithJapaneseRuby(_ inlines: [MarkdownInlineNode]) -> String {
        inlines.map { node -> String in
            switch node {
            case .text(let s, _): return s
            case .strong(let c, _), .emphasis(let c, _), .strongEmphasis(let c, _), .strikethrough(let c, _), .highlight(let c, _):
                return renderPlainWithJapaneseRuby(c)
            case .inlineCode(let code, _): return code
            case .ruby(let base, let reading, _, _): return "\(base)（\(reading)）"
            case .conceptLink(let title, let anchor, let aliasText, _):
                return aliasText ?? anchor.map { "\(title)#\($0)" } ?? title
            case .excerptAnchor(_, let chapter, let page, _, _):
                return page.map { "[\(chapter)・p.\($0)]" } ?? "[\(chapter)]"
            case .nestedTag(let tag, _, _): return tag
            case .link(let label, _, _, _): return label
            case .footnoteReference(let id, _): return "[\(id)]"
            case .softBreak: return " "
            case .hardBreak: return "\n"
            }
        }.joined()
    }

    func measureHeight(_ text: String, font: UIFont, style: NSParagraphStyle, width: CGFloat) -> CGFloat {
        PDFDrawingSupport.measureHeight(text, font: font, style: style, width: width)
    }
}
