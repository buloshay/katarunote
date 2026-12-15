import Foundation

/// 【职责说明】：Markdown 导出时对日语ルビ注音的转换策略。
/// 【设计模式】：策略配置枚举。
/// 【设计原则】：遵循开闭原则(OCP)。
public enum MarkdownRubyExportMode: String, Sendable, Hashable, Codable {
    /// 保留 HTML `<ruby>漢字<rt>ふりがな</rt></ruby>` 标签（兼容 Obsidian・GitHub・Typora）。
    case htmlRubyTag
    /// 转为常规日语括号注音 `漢字（ふりがな）`（纯文本阅读最友好）。
    case parentheticalKana
    /// 保留 KataruNote 原生注音記法 `漢字《ふりがな》`。
    case preserveKataruSyntax
}

/// 【职责说明】：Markdown 导出可定制选项。
/// 【设计模式】：配置值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MarkdownExportOptions: Sendable, Hashable {
    public var includeYAMLFrontmatter: Bool
    public var rubyMode: MarkdownRubyExportMode
    public var convertWikiLinksToStandardLinks: Bool
    public var includeDiagnosticSummary: Bool
    public var includeOralHistory: Bool

    public init(
        includeYAMLFrontmatter: Bool = true,
        rubyMode: MarkdownRubyExportMode = .htmlRubyTag,
        convertWikiLinksToStandardLinks: Bool = false,
        includeDiagnosticSummary: Bool = true,
        includeOralHistory: Bool = true
    ) {
        self.includeYAMLFrontmatter = includeYAMLFrontmatter
        self.rubyMode = rubyMode
        self.convertWikiLinksToStandardLinks = convertWikiLinksToStandardLinks
        self.includeDiagnosticSummary = includeDiagnosticSummary
        self.includeOralHistory = includeOralHistory
    }
}

/// 【职责说明】：标准化 Markdown 导出策略协议。
/// 【设计模式】：策略模式接口 (Strategy Interface)。
/// 【设计原则】：遵循接口隔离原则(ISP)与依赖倒置原则(DIP)。
public protocol IMarkdownExportStrategy: Sendable {
    /// 将 `ConceptUnit` 与诊断报告导出为含 Frontmatter 的干净标准日语 Markdown。
    ///
    /// 【业务意图】：输出适配 Obsidian/Bear/GitHub 的结构化日语学习笔记。
    /// 【边界条件】：对 YAML 元数据转义；空草稿时仍保留核心命题、原典及检查点框架。
    /// 【副作用说明】：纯函数无副作用。
    func export(
        concept: ConceptUnit,
        report: GapDiagnosticReport?,
        options: MarkdownExportOptions
    ) -> String
}

/// 【职责说明】：干净标准 Markdown + YAML Frontmatter 导出器实现，通过 AST 遍历精准归一化四大日语扩展语法。
/// 【设计模式】：策略模式 + AST 访问者模式 (Strategy + Visitor)。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)。
public struct MarkdownExporter: IMarkdownExportStrategy {
    private let parser: IMarkdownAstParser

    public init(parser: IMarkdownAstParser = JapaneseMarkdownAstParser()) {
        self.parser = parser
    }

    /// 执行概念单元的干净标准 Markdown + Frontmatter 导出。
    ///
    /// 【业务意图】：产出兼具 Obsidian/Bear/GitHub 兼容性的日语知识归档文档，保留核心结构、原典引用、比喻及诊断记录。
    /// 【边界条件】：对 YAML 值中的引号和冒号执行转义；当草稿为空时仍输出核心命题与原典结构框架。
    /// 【副作用说明】：纯函数无副作用。
    public func export(
        concept: ConceptUnit,
        report: GapDiagnosticReport?,
        options: MarkdownExportOptions = MarkdownExportOptions()
    ) -> String {
        let ast = parser.parse(concept.markdownDraft)
        var sections: [String] = []

        if options.includeYAMLFrontmatter {
            sections.append(buildFrontmatter(concept: concept, ast: ast, report: report))
        }

        // 文档主标题（附带假名副标）
        var titleBlock = "# \(concept.title)"
        if !concept.rubyTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            titleBlock += "\n\n> 読み・副題：\(concept.rubyTitle)"
        }
        sections.append(titleBlock)

        // 元信息摘要栏
        let combinedTags = mergedTags(conceptTags: concept.tags, astTags: ast.flatTags, disciplineTag: concept.discipline.rootTagPath)
        var metaLines: [String] = [
            "- 分野：\(concept.discipline.japaneseTitle)",
            "- 段階・習熟度：\(concept.currentStage.code) \(concept.currentStage.japaneseTitle) ／ \(concept.masteryLevel.japaneseTitle)",
            "- 想定読者：\(concept.targetAudience.audienceNoun)",
            "- 分量換算：\(ast.manuscriptMetrics.japaneseSummaryLabel)"
        ]
        if !combinedTags.isEmpty {
            metaLines.append("- タグ：\(combinedTags.joined(separator: " "))")
        }
        sections.append(metaLines.joined(separator: "\n"))

        // 核心命题
        let thesis = concept.coreThesis.trimmingCharacters(in: .whitespacesAndNewlines)
        if !thesis.isEmpty {
            sections.append("## 核心命題（ひとことで言うと）\n\n> [!IMPORTANT] 結論の核\n> \(thesis)")
        }

        // 平易解释正文（基于 AST 干净转换）
        let normalizedDraft = renderBlocksToStandardMarkdown(ast.blocks, options: options)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !normalizedDraft.isEmpty {
            sections.append("## 自分の言葉による説明（ファインマン素描）\n\n\(normalizedDraft)")
        }

        // 边界与反例
        let boundary = concept.boundaryCounterexample.trimmingCharacters(in: .whitespacesAndNewlines)
        if !boundary.isEmpty {
            sections.append("## 適用境界・反例（成り立たない条件）\n\n> [!WARNING] 例外条件\n> \(boundary)")
        }

        // 跨学科比喻卡
        if !concept.analogies.isEmpty {
            let cards = concept.analogies.map { card -> String in
                var lines = [
                    "### 日常比喩：\(card.sourceDomainThing)",
                    "- 対応づけ：\(card.mappingExplanation)"
                ]
                if !card.breakingBoundary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    lines.append("- 比喩が壊れる境界：\(card.breakingBoundary)")
                }
                return lines.joined(separator: "\n")
            }
            sections.append("## 日常比喩ラボ\n\n" + cards.joined(separator: "\n\n"))
        }

        // 因果检查点清单
        if !concept.checkpoints.isEmpty {
            let rows = concept.checkpoints.map { cp -> String in
                let check = cp.isSatisfied ? "x" : " "
                let keywords = cp.expectedKeywords.joined(separator: "・")
                return "- [\(check)] **\(cp.title)** — \(cp.causalQuestion)（鍵語：\(keywords)）"
            }
            sections.append("## 因果チェックポイント\n\n" + rows.joined(separator: "\n"))
        }

        // 原典摘录列表
        if !concept.excerpts.isEmpty {
            let quotes = concept.excerpts.map { excerpt -> String in
                var header = "> **\(excerpt.documentTitle)**（\(excerpt.chapterLabel)・p.\(excerpt.pageNumber)／\(excerpt.accentCategory.japaneseLabel)）"
                header += "\n> \(excerpt.highlightedText)"
                if !excerpt.userMarginNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    header += "\n>\n> *余白メモ*：\(excerpt.userMarginNote)"
                }
                return header
            }
            sections.append("## 原典抜粋アンカー\n\n" + quotes.joined(separator: "\n\n"))
        }

        // 双向概念出链清单
        if !ast.uniqueLinkedConceptTitles.isEmpty {
            let links = ast.uniqueLinkedConceptTitles.map { title in
                if options.convertWikiLinksToStandardLinks {
                    return "- [\(title)](#\(slugify(title)))"
                } else {
                    return "- [[\(title)]]"
                }
            }
            sections.append("## 関連概念リンク\n\n" + links.joined(separator: "\n"))
        }

        // 三眼诊断摘要
        if options.includeDiagnosticSummary, let effectiveReport = report ?? concept.lastReport {
            sections.append(renderDiagnosticSection(effectiveReport))
        }

        // 60秒口述讲解历史
        if options.includeOralHistory, !concept.oralSessions.isEmpty {
            sections.append(renderOralHistorySection(concept.oralSessions))
        }

        return sections.joined(separator: "\n\n") + "\n"
    }
}

// MARK: - 私有 Frontmatter 与 AST 渲染辅助

private extension MarkdownExporter {
    func buildFrontmatter(
        concept: ConceptUnit,
        ast: MarkdownDocumentAST,
        report: GapDiagnosticReport?
    ) -> String {
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]

        let combinedTags = mergedTags(
            conceptTags: concept.tags,
            astTags: ast.flatTags,
            disciplineTag: concept.discipline.rootTagPath
        ).map { $0.hasPrefix("#") ? String($0.dropFirst()) : $0 }

        var lines: [String] = [
            "---",
            "id: \"\(concept.id.uuidString)\"",
            "title: \"\(escapeYAML(concept.title))\"",
            "ruby: \"\(escapeYAML(concept.rubyTitle))\"",
            "discipline: \"\(escapeYAML(concept.discipline.japaneseTitle))\"",
            "stage: \"\(concept.currentStage.code)\"",
            "mastery: \"\(concept.masteryLevel.code)\"",
            "audience: \"\(escapeYAML(concept.targetAudience.audienceNoun))\"",
            "genkoyoshi_400_sheets: \(String(format: "%.2f", ast.manuscriptMetrics.genkoyoshiSheetsDecimal))",
            "visible_characters: \(ast.manuscriptMetrics.characterCountWithoutSpaces)",
            "updated_at: \"\(iso.string(from: concept.updatedAt))\""
        ]

        if let effectiveReport = report ?? concept.lastReport {
            lines.append("feynman_score: \(Int(effectiveReport.overallFeynmanScore.rounded()))")
        }

        if combinedTags.isEmpty {
            lines.append("tags: []")
        } else {
            lines.append("tags:")
            for tag in combinedTags {
                lines.append("  - \"\(escapeYAML(tag))\"")
            }
        }
        lines.append("---")
        return lines.joined(separator: "\n")
    }

    func renderBlocksToStandardMarkdown(
        _ blocks: [MarkdownBlockNode],
        options: MarkdownExportOptions
    ) -> String {
        blocks.map { renderBlock($0, options: options) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n\n")
    }

    func renderBlock(_ block: MarkdownBlockNode, options: MarkdownExportOptions) -> String {
        switch block {
        case .heading(_, let level, _, _, let inlines, _):
            let hashes = String(repeating: "#", count: min(6, max(1, level)))
            return "\(hashes) \(renderInlines(inlines, options: options))"

        case .paragraph(_, let inlines, _):
            return renderInlines(inlines, options: options)

        case .callout(_, let kind, let title, let children, _):
            let tag = calloutGitHubTag(kind)
            var lines: [String] = ["> [!\(tag)] \(title)"]
            for child in children {
                let childText = renderBlock(child, options: options)
                for subline in childText.components(separatedBy: "\n") {
                    lines.append("> \(subline)")
                }
            }
            return lines.joined(separator: "\n")

        case .blockquote(_, let depth, let children, _):
            let prefix = String(repeating: "> ", count: max(1, depth))
            return children.map { child in
                renderBlock(child, options: options)
                    .components(separatedBy: "\n")
                    .map { prefix + $0 }
                    .joined(separator: "\n")
            }.joined(separator: "\n\(prefix)\n")

        case .list(_, _, let items, _):
            return items.map { item in
                let indent = String(repeating: " ", count: item.indent)
                let body = renderInlines(item.inlines, options: options)
                if item.isTask {
                    return "\(indent)- [\(item.isChecked ? "x" : " ")] \(body)"
                } else if let num = item.orderNumber {
                    return "\(indent)\(num). \(body)"
                } else {
                    return "\(indent)- \(body)"
                }
            }.joined(separator: "\n")

        case .codeBlock(_, let language, let code, _):
            return "```\(language)\n\(code)\n```"

        case .table(_, let headers, let alignments, let rows, _):
            let headerRow = "| " + headers.map { renderInlines($0.inlines, options: options) }.joined(separator: " | ") + " |"
            let delimCells = alignments.map { align -> String in
                switch align {
                case .natural: return "---"
                case .left: return ":---"
                case .center: return ":---:"
                case .right: return "---:"
                }
            }
            let delimRow = "| " + delimCells.joined(separator: " | ") + " |"
            let bodyRows = rows.map { row in
                "| " + row.map { renderInlines($0.inlines, options: options) }.joined(separator: " | ") + " |"
            }
            return ([headerRow, delimRow] + bodyRows).joined(separator: "\n")

        case .thematicBreak:
            return "---"

        case .footnoteDefinition(_, let identifier, let inlines, _):
            return "[^\(identifier)]: \(renderInlines(inlines, options: options))"
        }
    }

    func renderInlines(_ inlines: [MarkdownInlineNode], options: MarkdownExportOptions) -> String {
        inlines.map { renderInline($0, options: options) }.joined()
    }

    func renderInline(_ inline: MarkdownInlineNode, options: MarkdownExportOptions) -> String {
        switch inline {
        case .text(let s, _):
            return s
        case .strong(let children, _):
            return "**\(renderInlines(children, options: options))**"
        case .emphasis(let children, _):
            return "*\(renderInlines(children, options: options))*"
        case .strongEmphasis(let children, _):
            return "***\(renderInlines(children, options: options))***"
        case .strikethrough(let children, _):
            return "~~\(renderInlines(children, options: options))~~"
        case .highlight(let children, _):
            return "<mark>\(renderInlines(children, options: options))</mark>"
        case .inlineCode(let code, _):
            return "`\(code)`"
        case .ruby(let base, let reading, _, _):
            switch options.rubyMode {
            case .htmlRubyTag:
                return "<ruby>\(base)<rp>(</rp><rt>\(reading)</rt><rp>)</rp></ruby>"
            case .parentheticalKana:
                return "\(base)（\(reading)）"
            case .preserveKataruSyntax:
                return "\(base)《\(reading)》"
            }
        case .conceptLink(let title, let anchor, let aliasText, _):
            let display = (aliasText?.isEmpty == false) ? aliasText! : (anchor.map { "\(title)#\($0)" } ?? title)
            if options.convertWikiLinksToStandardLinks {
                return "[\(display)](#\(slugify(title)))"
            }
            if let anchor, !anchor.isEmpty, let aliasText, !aliasText.isEmpty {
                return "[[\(title)#\(anchor)|\(aliasText)]]"
            } else if let aliasText, !aliasText.isEmpty {
                return "[[\(title)|\(aliasText)]]"
            } else if let anchor, !anchor.isEmpty {
                return "[[\(title)#\(anchor)]]"
            }
            return "[[\(title)]]"
        case .excerptAnchor(let docTitle, let chapter, let page, _, _):
            let source = docTitle.map { "\($0)｜\(chapter)" } ?? chapter
            if let page {
                return "（出典：\(source)・p.\(page)）"
            }
            return "（出典：\(source)）"
        case .nestedTag(let fullTag, _, _):
            return "`\(fullTag)`"
        case .link(let label, let destination, let isImage, _):
            return isImage ? "![\(label)](\(destination))" : "[\(label)](\(destination))"
        case .footnoteReference(let identifier, _):
            return "[^\(identifier)]"
        case .softBreak:
            return "\n"
        case .hardBreak:
            return "  \n"
        }
    }

    func renderDiagnosticSection(_ report: GapDiagnosticReport) -> String {
        let overall = Int(min(100.0, max(0.0, report.overallFeynmanScore)).rounded())
        let clarity = DocumentFormattingSupport.normalizedPercentInt(from: report.clarityScore)
        let causal = DocumentFormattingSupport.normalizedPercentInt(from: report.causalClosureScore)
        let boundary = DocumentFormattingSupport.normalizedPercentInt(from: report.boundaryCompletenessScore)

        var lines: [String] = [
            "## 三眼診断レポート",
            "",
            "| 評価軸 | スコア | 判定メモ |",
            "| :--- | :---: | :--- |",
            "| 総合ファインマンスコア | **\(overall) / 100** | 推奨習熟度：\(report.recommendedMastery.japaneseTitle) |",
            "| 平易さ・明瞭性 | \(clarity) / 100 | 漢字率：\(JapaneseFormatters.percentageString(report.readability.kanjiRatio)) |",
            "| 因果閉環の密度 | \(causal) / 100 | 因果接続詞：\(report.readability.causalConnectorCount)箇所 |",
            "| 境界・反例の堅牢性 | \(boundary) / 100 | 境界表現：\(report.readability.boundaryMarkerCount)箇所 |",
            "",
            "> 総評：\(report.summaryFeedback)"
        ]

        if !report.jargonSuggestions.isEmpty {
            lines.append("")
            lines.append("### 専門用語の言い換え提案")
            for sug in report.jargonSuggestions {
                let alts = sug.plainReplacements.joined(separator: "・")
                let trimmedKana = sug.readingKana.trimmingCharacters(in: .whitespacesAndNewlines)
                let kanaPart = trimmedKana.isEmpty ? "" : "（\(trimmedKana)）"
                lines.append("- **\(sug.term)**\(kanaPart)→ \(alts)（例え：\(sug.everydayAnalogyHint)）")
            }
        }

        if !report.gaps.isEmpty {
            lines.append("")
            lines.append("### 検知された理解の穴")
            for gap in report.gaps {
                lines.append("- [\(gap.category.japaneseTitle)] **\(gap.title)**：\(gap.explanation)")
            }
        }
        return lines.joined(separator: "\n")
    }

    func renderOralHistorySection(_ sessions: [OralSession]) -> String {
        let rows = sessions.prefix(5).map { s -> String in
            let dateStr = JapaneseFormatters.fullDateWithWeekday(s.recordedAt)
            let rate = Int(s.moraePerMinute.rounded())
            let fluency = Int(s.fluencyScore.rounded())
            return "- \(dateStr)：\(Int(s.durationSeconds.rounded()))秒 ／ \(rate) モーラ/分 ／ 流暢度 \(fluency)点（詰まり \(s.hesitationMarkers.count)回）"
        }
        return "## 60秒口述講義ログ\n\n" + rows.joined(separator: "\n")
    }

    func calloutGitHubTag(_ kind: MarkdownCalloutKind) -> String {
        switch kind {
        case .point: return "IMPORTANT"
        case .boundary: return "WARNING"
        case .causal: return "NOTE"
        case .analogy: return "TIP"
        case .warning: return "CAUTION"
        case .note: return "NOTE"
        }
    }

    func mergedTags(conceptTags: [String], astTags: [String], disciplineTag: String) -> [String] {
        DocumentFormattingSupport.mergedTags(conceptTags: conceptTags, astTags: astTags, disciplineTag: disciplineTag)
    }

    func escapeYAML(_ text: String) -> String {
        DocumentFormattingSupport.escapeYAML(text)
    }

    func slugify(_ text: String) -> String {
        DocumentFormattingSupport.slugify(text)
    }
}
