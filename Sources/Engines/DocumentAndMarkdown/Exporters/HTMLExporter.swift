import Foundation

/// 【职责说明】：HTML 导出策略接口，负责生成适配明暗双模和纸/墨黑样式且支持 `<ruby>` 排版的独立 HTML5 文档。
/// 【设计模式】：策略模式接口 (Strategy Interface)。
/// 【设计原则】：遵循接口隔离原则(ISP)与依赖倒置原则(DIP)。
public protocol IHTMLExportStrategy: Sendable {
    /// 导出概念卡片与可选诊断报告为单文件自适应 HTML5 字符串。
    ///
    /// 【业务意图】：产出在浅色和纸与深色墨黑双模式下均具备高可读性与打印友好性的独立 HTML5 归档文档。
    /// 【边界条件】：对全部文本与链接执行 HTML5 实体转义与 URL 消毒；支持空草稿回退提示。
    /// 【副作用说明】：纯函数无副作用。
    func export(
        concept: ConceptUnit,
        report: GapDiagnosticReport?,
        darkAppearance: Bool
    ) -> String
}

/// 【职责说明】：接入 `ThemeFactoryRegistry` 四套主题工厂、内置 Light/Dark 自适应 CSS 与 `<ruby>` 标签的日语 HTML5 导出器。
/// 【设计模式】：策略模式 + 抽象工厂协同 + AST 访问者模式 (Strategy + Abstract Factory + Visitor)。
/// 【设计原则】：遵循单一职责原则(SRP)与代码复用原则(DRY)，所有文本插值均严格执行 HTML 实体转义。
public struct HTMLExporter: IHTMLExportStrategy {
    private let parser: IMarkdownAstParser
    private let defaultThemeFlavor: ThemeFlavor

    public init(
        parser: IMarkdownAstParser = JapaneseMarkdownAstParser(),
        defaultThemeFlavor: ThemeFlavor = .wasiSumi
    ) {
        self.parser = parser
        self.defaultThemeFlavor = defaultThemeFlavor
    }

    /// 按默认主题风格导出自适应 HTML5 学习档案。
    ///
    /// 【业务意图】：满足 `IHTMLExportStrategy` 协议契约，适配 Light 和紙 与 Dark 墨黒双模渲染。
    /// 【边界条件】：所有用户文本、链接、标题、标签均经过 HTML 实体转义；支持空草稿回退展示。
    /// 【副作用说明】：纯函数无副作用。
    public func export(
        concept: ConceptUnit,
        report: GapDiagnosticReport?,
        darkAppearance: Bool
    ) -> String {
        export(
            concept: concept,
            report: report,
            darkAppearance: darkAppearance,
            themeFlavor: defaultThemeFlavor
        )
    }

    /// 按指定四套双模主题工厂（和紙と墨 / 藍染と月 / 苔寺と玄 / 書斎セピア）导出完整 HTML5 学习档案。
    ///
    /// 【业务意图】：直接从 `ThemeFactoryRegistry` 提取对应主题的 Light/Dark 语义调色板生成 CSS 变量，保持与客户端界面 100% 色彩同步。
    /// 【边界条件】：自动注入 `@media print` 浅色纸面覆盖，确保暗黑模式下导出打印仍输出清晰白底黑字。
    /// 【副作用说明】：纯函数无副作用。
    public func export(
        concept: ConceptUnit,
        report: GapDiagnosticReport?,
        darkAppearance: Bool,
        themeFlavor: ThemeFlavor
    ) -> String {
        let ast = parser.parse(concept.markdownDraft)
        let effectiveReport = report ?? concept.lastReport
        let themeAttr = darkAppearance ? "dark" : "light"
        let combinedTags = collectMergedTags(concept: concept, ast: ast)
        let docAnchorID = DocumentFormattingSupport.conceptAnchorID(for: concept.title)
        let dynamicCSS = buildThemeCSS(flavor: themeFlavor, discipline: concept.discipline)

        var htmlParts: [String] = []
        htmlParts.append("""
        <!DOCTYPE html>
        <html lang="ja" data-theme="\(themeAttr)" data-flavor="\(escapeHTML(themeFlavor.rawValue))">
        <head>
          <meta charset="utf-8" />
          <meta name="viewport" content="width=device-width, initial-scale=1.0" />
          <title>\(escapeHTML(concept.title)) — 語るノート</title>
          <style>
        \(dynamicCSS)
          </style>
        </head>
        <body>
          <main class="sheet">
        """)

        // 顶部和纸书斋印章与元数据头
        htmlParts.append("""
            <header class="doc-header">
              <div class="doc-header-top">
                <span class="discipline-badge">\(escapeHTML(concept.discipline.japaneseTitle))</span>
                <span class="seal-stamp mastery-\(concept.masteryLevel.code.lowercased())">\(escapeHTML(concept.masteryLevel.japaneseTitle))</span>
              </div>
              <h1 class="doc-title" id="\(escapeHTML(docAnchorID))">\(escapeHTML(concept.title))</h1>
              \(concept.rubyTitle.isEmpty ? "" : "<p class=\"doc-ruby\">\(escapeHTML(concept.rubyTitle))</p>")
              <div class="meta-grid">
                <div><span class="meta-label">学習段階</span><span class="meta-value">\(escapeHTML(concept.currentStage.code)) \(escapeHTML(concept.currentStage.japaneseTitle))</span></div>
                <div><span class="meta-label">想定聴き手</span><span class="meta-value">\(escapeHTML(concept.targetAudience.audienceNoun))</span></div>
                <div><span class="meta-label">分量換算</span><span class="meta-value">\(escapeHTML(ast.manuscriptMetrics.japaneseSummaryLabel))</span></div>
                <div><span class="meta-label">最終更新</span><span class="meta-value">\(escapeHTML(JapaneseFormatters.fullDateWithWeekday(concept.updatedAt)))</span></div>
              </div>
              \(renderTagPillsHTML(combinedTags))
            </header>
        """)

        // 大纲导航（TOC）
        if ast.tableOfContents.count >= 2 {
            htmlParts.append(renderTOCHTML(ast.tableOfContents))
        }

        // 核心命题卡片
        let thesis = concept.coreThesis.trimmingCharacters(in: .whitespacesAndNewlines)
        if !thesis.isEmpty {
            htmlParts.append("""
                <section class="thesis-box">
                  <div class="section-eyebrow">核心命題（ひとことで言うと）</div>
                  <p class="thesis-text">\(escapeHTML(thesis))</p>
                </section>
            """)
        }

        // 费曼主正文（AST 渲染，包含 <ruby>、[[双链]]、@excerpt、==高亮==、学术 Callout）
        htmlParts.append("<section class=\"prose-section\">")
        htmlParts.append("<h2 class=\"section-heading\">自分の言葉による解体ノート</h2>")
        if ast.blocks.isEmpty {
            htmlParts.append("<p class=\"empty-note\">まだ本文が記録されていません。執筆工房から平易な説明を書き出してください。</p>")
        } else {
            htmlParts.append(renderBlocksHTML(ast.blocks))
        }
        htmlParts.append("</section>")

        // 边界・反例条件
        let boundary = concept.boundaryCounterexample.trimmingCharacters(in: .whitespacesAndNewlines)
        if !boundary.isEmpty {
            htmlParts.append("""
                <section class="callout callout-boundary">
                  <div class="callout-title">適用境界・反例（成り立たない条件）</div>
                  <div class="callout-body"><p>\(escapeHTML(boundary))</p></div>
                </section>
            """)
        }

        // 日常比喻卡组
        if !concept.analogies.isEmpty {
            htmlParts.append("<section class=\"prose-section\"><h2 class=\"section-heading\">日常比喩ラボ</h2><div class=\"card-grid\">")
            for card in concept.analogies {
                htmlParts.append("""
                    <article class="analogy-card">
                      <div class="analogy-title">\(escapeHTML(card.sourceDomainThing))</div>
                      <p class="analogy-map">\(escapeHTML(card.mappingExplanation))</p>
                      \(card.breakingBoundary.isEmpty ? "" : "<p class=\"analogy-limit\"><strong>壊れる境界：</strong>\(escapeHTML(card.breakingBoundary))</p>")
                    </article>
                """)
            }
            htmlParts.append("</div></section>")
        }

        // 因果检查点清单
        if !concept.checkpoints.isEmpty {
            htmlParts.append("<section class=\"prose-section\"><h2 class=\"section-heading\">因果チェックポイント</h2><ul class=\"checkpoint-list\">")
            for cp in concept.checkpoints {
                let statusClass = cp.isSatisfied ? "cp-pass" : "cp-open"
                let badge = cp.isSatisfied ? "通過" : "未確認"
                htmlParts.append("""
                    <li class="checkpoint-item \(statusClass)">
                      <span class="cp-badge">\(badge)</span>
                      <div>
                        <div class="cp-title">\(escapeHTML(cp.title))</div>
                        <div class="cp-question">\(escapeHTML(cp.causalQuestion))</div>
                      </div>
                    </li>
                """)
            }
            htmlParts.append("</ul></section>")
        }

        // 原典摘录列表
        if !concept.excerpts.isEmpty {
            htmlParts.append("<section class=\"prose-section\"><h2 class=\"section-heading\">原典抜粋アンカー</h2>")
            for ex in concept.excerpts {
                htmlParts.append("""
                    <blockquote class="excerpt-quote">
                      <div class="excerpt-source">\(escapeHTML(ex.documentTitle)) ・ \(escapeHTML(ex.chapterLabel)) ・ p.\(ex.pageNumber) <span class="excerpt-rel">\(escapeHTML(ex.accentCategory.japaneseLabel))</span></div>
                      <p>\(escapeHTML(ex.highlightedText))</p>
                      \(ex.userMarginNote.isEmpty ? "" : "<footer class=\"excerpt-note\">余白メモ：\(escapeHTML(ex.userMarginNote))</footer>")
                    </blockquote>
                """)
            }
            htmlParts.append("</section>")
        }

        // 三眼诊断可视化成绩单
        if let report = effectiveReport {
            htmlParts.append(renderDiagnosticHTML(report))
        }

        // 60秒口述讲解声波 SVG 与节拍摘要
        if let latestOral = concept.oralSessions.last {
            htmlParts.append(renderOralSessionHTML(latestOral))
        }

        // 双向出链脚标（携带对应 `#concept-...` 目标锚点 ID，确保文内双向链接可精准跳转定位）
        if !ast.uniqueLinkedConceptTitles.isEmpty {
            let linkBadges = ast.uniqueLinkedConceptTitles.map { title in
                let targetId = DocumentFormattingSupport.conceptAnchorID(for: title)
                return "<span id=\"\(escapeHTML(targetId))\" class=\"wiki-link-pill\">[[\(escapeHTML(title))]]</span>"
            }.joined(separator: " ")
            htmlParts.append("""
                <section class="prose-section">
                  <h2 class="section-heading">関連概念ネットワーク</h2>
                  <div class="tag-row">\(linkBadges)</div>
                </section>
            """)
        }

        htmlParts.append("""
            <footer class="doc-footer">
              <span>語るノート（KataruNote）\(escapeHTML(themeFlavor.japaneseTitle))アーカイブ</span>
              <span>文字数 \(ast.manuscriptMetrics.characterCountWithoutSpaces)字 ・ ルビ \(ast.rubyAnnotations.count)箇所</span>
            </footer>
          </main>
        </body>
        </html>
        """)

        return htmlParts.joined(separator: "\n")
    }
}

// MARK: - 私有 AST -> HTML 渲染与动态主题工厂 CSS 样式

private extension HTMLExporter {
    func cssVariableBlock(for palette: KataruPalette, discipline: StudyDiscipline) -> String {
        let f = DocumentFormattingSupport.cssColorString
        return """
          --canvas: \(f(palette.canvas));
          --surface: \(f(palette.surface));
          --surface-elevated: \(f(palette.surfaceElevated));
          --sunken: \(f(palette.sunken));
          --hairline: \(f(palette.hairline));
          --ink-primary: \(f(palette.inkPrimary));
          --ink-secondary: \(f(palette.inkSecondary));
          --ink-tertiary: \(f(palette.inkTertiary));
          --on-accent-ink: \(f(palette.onAccentInk));
          --discipline-accent: \(f(palette.color(for: discipline)));
          --vermilion: \(f(palette.vermilion));
          --vermilion-soft: \(f(palette.vermilionSoft));
          --indigo: \(f(palette.indigo));
          --indigo-soft: \(f(palette.indigoSoft));
          --evergreen: \(f(palette.evergreen));
          --evergreen-soft: \(f(palette.evergreenSoft));
          --ochre: \(f(palette.ochre));
          --ochre-soft: \(f(palette.ochreSoft));
          --crimson: \(f(palette.crimson));
          --crimson-soft: \(f(palette.crimsonSoft));
        """
    }

    func buildThemeCSS(flavor: ThemeFlavor, discipline: StudyDiscipline) -> String {
        let factory = ThemeFactoryRegistry.factory(for: flavor)
        let lightPalette = factory.makePalette(isDark: false)
        let darkPalette = factory.makePalette(isDark: true)
        let lightVars = cssVariableBlock(for: lightPalette, discipline: discipline)
        let darkVars = cssVariableBlock(for: darkPalette, discipline: discipline)

        return """
        :root, html[data-theme="light"] {
        \(lightVars)
        }
        html[data-theme="dark"] {
        \(darkVars)
        }
        @media (prefers-color-scheme: dark) {
          html:not([data-theme="light"]) {
        \(darkVars)
          }
        }
        * { box-sizing: border-box; }
        body {
          margin: 0;
          padding: 32px 16px;
          background: var(--canvas);
          color: var(--ink-primary);
          font-family: "Hiragino Sans", "Hiragino Kaku Gothic ProN", "Yu Gothic", -apple-system, sans-serif;
          font-size: 16px;
          line-height: 1.82;
          font-feature-settings: "palt";
          -webkit-font-smoothing: antialiased;
        }
        .sheet {
          max-width: 820px;
          margin: 0 auto;
          background: var(--surface);
          border: 1px solid var(--hairline);
          border-radius: 16px;
          padding: 40px 44px;
          box-shadow: 0 12px 32px rgba(0, 0, 0, 0.08);
        }
        .doc-header { border-bottom: 1px solid var(--hairline); padding-bottom: 24px; margin-bottom: 28px; }
        .doc-header-top { display: flex; justify-content: space-between; align-items: center; gap: 12px; flex-wrap: wrap; }
        .discipline-badge {
          font-size: 12px; font-weight: 700; letter-spacing: 0.04em;
          color: var(--on-accent-ink); background: var(--discipline-accent);
          padding: 4px 11px; border-radius: 999px;
        }
        .seal-stamp {
          font-size: 12px; font-weight: 700; padding: 4px 12px; border-radius: 6px;
          border: 1.5px solid var(--ink-tertiary); color: var(--ink-secondary); background: var(--sunken);
        }
        .seal-stamp.mastery-l1 { border-color: var(--ochre); color: var(--ochre); background: var(--ochre-soft); }
        .seal-stamp.mastery-l2 { border-color: var(--evergreen); color: var(--evergreen); background: var(--evergreen-soft); }
        .seal-stamp.mastery-l3 { border-color: var(--vermilion); color: var(--vermilion); background: var(--vermilion-soft); }
        .doc-title {
          font-family: "Hiragino Mincho ProN", "Yu Mincho", Georgia, serif;
          font-size: 30px; line-height: 1.35; margin: 16px 0 4px 0; color: var(--ink-primary);
        }
        .doc-ruby { margin: 0 0 16px 0; font-size: 13px; color: var(--ink-secondary); }
        .meta-grid {
          display: grid; grid-template-columns: repeat(auto-fit, minmax(175px, 1fr));
          gap: 10px 16px; background: var(--surface-elevated);
          border: 1px solid var(--hairline); border-radius: 10px; padding: 12px 16px; margin-top: 14px;
        }
        .meta-label { display: block; font-size: 11px; color: var(--ink-tertiary); font-weight: 600; }
        .meta-value { font-size: 13.5px; color: var(--ink-primary); font-weight: 600; font-variant-numeric: tabular-nums; }
        .tag-row { display: flex; flex-wrap: wrap; gap: 8px; margin-top: 14px; }
        .tag-pill {
          font-size: 12px; font-weight: 600; padding: 3px 10px; border-radius: 999px;
          color: var(--vermilion); background: var(--vermilion-soft);
        }
        .wiki-link-pill {
          font-size: 13px; font-weight: 600; padding: 4px 11px; border-radius: 8px;
          color: var(--indigo); background: var(--indigo-soft);
        }
        .toc-box {
          background: var(--surface-elevated); border: 1px solid var(--hairline);
          border-radius: 12px; padding: 14px 20px; margin-bottom: 24px;
        }
        .toc-title { font-size: 12px; font-weight: 700; color: var(--ink-secondary); margin-bottom: 8px; }
        .toc-list { margin: 0; padding-left: 18px; font-size: 14px; }
        .toc-list a { color: var(--indigo); text-decoration: none; }
        .toc-list a:hover { text-decoration: underline; }
        .thesis-box {
          background: var(--vermilion-soft); border-left: 4px solid var(--vermilion);
          border-radius: 0 12px 12px 0; padding: 16px 20px; margin-bottom: 28px;
        }
        .section-eyebrow { font-size: 11.5px; font-weight: 700; color: var(--vermilion); margin-bottom: 6px; }
        .thesis-text { margin: 0; font-size: 17px; font-weight: 600; }
        .prose-section { margin-bottom: 30px; }
        .section-heading {
          font-family: "Hiragino Mincho ProN", "Yu Mincho", Georgia, serif;
          font-size: 20px; border-bottom: 1px solid var(--hairline); padding-bottom: 6px; margin: 28px 0 14px 0;
        }
        ruby { ruby-position: over; }
        rt { font-size: 0.62em; color: var(--indigo); font-weight: 500; }
        mark.washi-highlight {
          background: var(--ochre-soft); color: var(--ink-primary);
          padding: 1px 4px; border-radius: 4px;
        }
        a.wiki-link {
          color: var(--indigo); background: var(--indigo-soft); padding: 1px 6px;
          border-radius: 5px; text-decoration: none; font-weight: 600;
        }
        .excerpt-badge {
          font-size: 12px; font-weight: 600; color: var(--evergreen);
          background: var(--evergreen-soft); padding: 2px 7px; border-radius: 6px;
        }
        code {
          font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
          font-size: 0.88em; background: var(--sunken); padding: 2px 6px; border-radius: 5px;
        }
        pre {
          background: var(--sunken); border: 1px solid var(--hairline);
          border-radius: 10px; padding: 14px 16px; overflow-x: auto; line-height: 1.5;
        }
        pre code { background: transparent; padding: 0; }
        blockquote {
          margin: 16px 0; padding: 12px 18px; border-left: 3.5px solid var(--indigo);
          background: var(--surface-elevated); border-radius: 0 10px 10px 0; color: var(--ink-secondary);
        }
        .callout {
          border-radius: 12px; padding: 14px 18px; margin: 18px 0; border: 1px solid var(--hairline);
        }
        .callout-point { border-left: 4px solid var(--indigo); background: var(--indigo-soft); }
        .callout-boundary { border-left: 4px solid var(--vermilion); background: var(--vermilion-soft); }
        .callout-causal { border-left: 4px solid var(--evergreen); background: var(--evergreen-soft); }
        .callout-analogy { border-left: 4px solid var(--ochre); background: var(--ochre-soft); }
        .callout-warning { border-left: 4px solid var(--crimson); background: var(--crimson-soft); }
        .callout-note { border-left: 4px solid var(--ink-secondary); background: var(--sunken); }
        .callout-title { font-size: 13px; font-weight: 700; margin-bottom: 6px; }
        table { width: 100%; border-collapse: collapse; margin: 18px 0; font-size: 14.5px; }
        th, td { border: 1px solid var(--hairline); padding: 9px 12px; }
        th { background: var(--sunken); font-weight: 700; text-align: left; }
        .card-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(240px, 1fr)); gap: 14px; }
        .analogy-card {
          background: var(--surface-elevated); border: 1px solid var(--hairline);
          border-radius: 12px; padding: 14px 16px;
        }
        .analogy-title { font-weight: 700; color: var(--evergreen); margin-bottom: 6px; }
        .analogy-map { margin: 0 0 8px 0; font-size: 14.5px; }
        .analogy-limit { margin: 0; font-size: 13px; color: var(--vermilion); }
        .checkpoint-list { list-style: none; padding: 0; margin: 0; display: grid; gap: 10px; }
        .checkpoint-item {
          display: flex; align-items: flex-start; gap: 12px;
          padding: 12px 14px; border-radius: 10px; border: 1px solid var(--hairline); background: var(--surface-elevated);
        }
        .cp-badge { font-size: 11px; font-weight: 700; padding: 2px 8px; border-radius: 999px; white-space: nowrap; }
        .cp-pass .cp-badge { background: var(--evergreen-soft); color: var(--evergreen); }
        .cp-open .cp-badge { background: var(--ochre-soft); color: var(--ochre); }
        .cp-title { font-weight: 700; font-size: 14.5px; }
        .cp-question { font-size: 13.5px; color: var(--ink-secondary); }
        .excerpt-quote { border-left-color: var(--evergreen); }
        .excerpt-source { font-size: 12px; font-weight: 700; color: var(--evergreen); margin-bottom: 6px; }
        .excerpt-rel { background: var(--evergreen-soft); padding: 1px 7px; border-radius: 999px; margin-left: 6px; }
        .excerpt-note { font-size: 13px; color: var(--ink-secondary); margin-top: 6px; }
        .meter-row { margin: 10px 0; }
        .meter-head { display: flex; justify-content: space-between; font-size: 13.5px; font-weight: 600; margin-bottom: 4px; }
        .meter-track { height: 9px; border-radius: 999px; background: var(--sunken); overflow: hidden; }
        .meter-fill { height: 100%; border-radius: 999px; background: var(--indigo); }
        .waveform-svg { width: 100%; height: 64px; background: var(--surface-elevated); border: 1px solid var(--hairline); border-radius: 10px; padding: 8px; }
        .doc-footer {
          margin-top: 36px; padding-top: 16px; border-top: 1px solid var(--hairline);
          display: flex; justify-content: space-between; flex-wrap: wrap; gap: 8px;
          font-size: 12px; color: var(--ink-tertiary);
        }
        @media print {
          :root, html[data-theme="dark"], html[data-theme="light"] {
        \(lightVars)
            --canvas: #FFFFFF;
            --surface: #FFFFFF;
          }
          body { background: #FFFFFF; color: var(--ink-primary); padding: 0; }
          .sheet { box-shadow: none; border: none; padding: 18px; }
        }
        """
    }

    func renderTOCHTML(_ toc: [MarkdownHeadingItem]) -> String {
        let items = toc.map { item -> String in
            let indentStyle = "margin-left: \((item.level - 1) * 16)px;"
            return "<li style=\"\(indentStyle)\"><a href=\"#\(escapeHTML(item.slug))\">\(escapeHTML(item.title))</a></li>"
        }.joined(separator: "\n")
        return """
            <nav class="toc-box" aria-label="目次">
              <div class="toc-title">構成目次</div>
              <ul class="toc-list">
        \(items)
              </ul>
            </nav>
        """
    }

    func renderBlocksHTML(_ blocks: [MarkdownBlockNode]) -> String {
        blocks.map { renderBlockHTML($0) }.joined(separator: "\n")
    }

    func renderBlockHTML(_ block: MarkdownBlockNode) -> String {
        switch block {
        case .heading(_, let level, _, let slug, let inlines, _):
            let clamped = min(6, max(1, level))
            return "<h\(clamped) id=\"\(escapeHTML(slug))\">\(renderInlinesHTML(inlines))</h\(clamped)>"

        case .paragraph(_, let inlines, _):
            return "<p>\(renderInlinesHTML(inlines))</p>"

        case .callout(_, let kind, let title, let children, _):
            let cls = "callout-" + kind.rawValue.lowercased()
            return """
                <aside class="callout \(cls)">
                  <div class="callout-title">\(escapeHTML(kind.japaneseDefaultTitle)) — \(escapeHTML(title))</div>
                  <div class="callout-body">\(renderBlocksHTML(children))</div>
                </aside>
            """

        case .blockquote(_, _, let children, _):
            return "<blockquote>\(renderBlocksHTML(children))</blockquote>"

        case .list(_, let style, let items, _):
            let tag = (style == .unordered || style == .task) ? "ul" : "ol"
            let listItems = items.map { item -> String in
                let content = renderInlinesHTML(item.inlines)
                if item.isTask {
                    let mark = item.isChecked ? "☑" : "☐"
                    return "<li style=\"list-style:none;\">\(mark) \(content)</li>"
                }
                return "<li>\(content)</li>"
            }.joined(separator: "\n")
            return "<\(tag)>\n\(listItems)\n</\(tag)>"

        case .codeBlock(_, let language, let code, _):
            let langAttr = language.isEmpty ? "" : " class=\"language-\(escapeHTML(language))\""
            return "<pre><code\(langAttr)>\(escapeHTML(code))</code></pre>"

        case .table(_, let headers, let alignments, let rows, _):
            let ths = headers.enumerated().map { idx, cell -> String in
                let align = idx < alignments.count ? cssAlign(alignments[idx]) : "left"
                return "<th style=\"text-align:\(align)\">\(renderInlinesHTML(cell.inlines))</th>"
            }.joined()
            let trs = rows.map { row in
                let tds = row.enumerated().map { idx, cell -> String in
                    let align = idx < alignments.count ? cssAlign(alignments[idx]) : "left"
                    return "<td style=\"text-align:\(align)\">\(renderInlinesHTML(cell.inlines))</td>"
                }.joined()
                return "<tr>\(tds)</tr>"
            }.joined(separator: "\n")
            return "<table><thead><tr>\(ths)</tr></thead><tbody>\n\(trs)\n</tbody></table>"

        case .thematicBreak:
            return "<hr />"

        case .footnoteDefinition(_, let identifier, let inlines, _):
            return "<p class=\"footnote-def\" id=\"fn-\(escapeHTML(identifier))\"><sup>[\(escapeHTML(identifier))]</sup> \(renderInlinesHTML(inlines))</p>"
        }
    }

    func renderInlinesHTML(_ inlines: [MarkdownInlineNode]) -> String {
        inlines.map { renderInlineHTML($0) }.joined()
    }

    func renderInlineHTML(_ inline: MarkdownInlineNode) -> String {
        switch inline {
        case .text(let s, _):
            return escapeHTML(s)
        case .strong(let children, _):
            return "<strong>\(renderInlinesHTML(children))</strong>"
        case .emphasis(let children, _):
            return "<em>\(renderInlinesHTML(children))</em>"
        case .strongEmphasis(let children, _):
            return "<strong><em>\(renderInlinesHTML(children))</em></strong>"
        case .strikethrough(let children, _):
            return "<del>\(renderInlinesHTML(children))</del>"
        case .highlight(let children, _):
            return "<mark class=\"washi-highlight\">\(renderInlinesHTML(children))</mark>"
        case .inlineCode(let code, _):
            return "<code>\(escapeHTML(code))</code>"
        case .ruby(let base, let reading, _, _):
            return "<ruby>\(escapeHTML(base))<rp>(</rp><rt>\(escapeHTML(reading))</rt><rp>)</rp></ruby>"
        case .conceptLink(let targetTitle, let sectionAnchor, let aliasText, _):
            let label = (aliasText?.isEmpty == false) ? aliasText! : (sectionAnchor.map { "\(titleOrEmpty(targetTitle))#\($0)" } ?? targetTitle)
            let href = "#\(DocumentFormattingSupport.conceptAnchorID(for: targetTitle))"
            return "<a class=\"wiki-link\" href=\"\(escapeHTML(href))\">\(escapeHTML(label))</a>"
        case .excerptAnchor(let docTitle, let chapter, let page, _, _):
            let docPrefix = docTitle.map { "\($0)｜" } ?? ""
            let pageSuffix = page.map { "・p.\($0)" } ?? ""
            return "<span class=\"excerpt-badge\">📖 \(escapeHTML(docPrefix + chapter + pageSuffix))</span>"
        case .nestedTag(let fullTag, _, _):
            return "<span class=\"tag-pill\">\(escapeHTML(fullTag))</span>"
        case .link(let label, let destination, let isImage, _):
            let safeDest = sanitizeURLDestination(destination)
            if isImage {
                return "<img src=\"\(escapeHTML(safeDest))\" alt=\"\(escapeHTML(label))\" style=\"max-width:100%;\" />"
            }
            return "<a href=\"\(escapeHTML(safeDest))\">\(escapeHTML(label))</a>"
        case .footnoteReference(let id, _):
            return "<sup><a href=\"#fn-\(escapeHTML(id))\">[\(escapeHTML(id))]</a></sup>"
        case .softBreak:
            return "\n"
        case .hardBreak:
            return "<br />\n"
        }
    }

    func renderDiagnosticHTML(_ report: GapDiagnosticReport) -> String {
        let clarity = DocumentFormattingSupport.normalizedPercentInt(from: report.clarityScore)
        let causal = DocumentFormattingSupport.normalizedPercentInt(from: report.causalClosureScore)
        let boundary = DocumentFormattingSupport.normalizedPercentInt(from: report.boundaryCompletenessScore)
        let overall = Int(min(100.0, max(0.0, report.overallFeynmanScore)).rounded())

        var jargonTableHTML = ""
        if !report.jargonSuggestions.isEmpty {
            let rows = report.jargonSuggestions.map { s in
                let trimmedKana = s.readingKana.trimmingCharacters(in: .whitespacesAndNewlines)
                let readingSuffix = trimmedKana.isEmpty ? "" : "（\(escapeHTML(trimmedKana))）"
                return "<tr><td><strong>\(escapeHTML(s.term))</strong>\(readingSuffix)</td><td>\(escapeHTML(s.plainReplacements.joined(separator: "・")))</td><td>\(escapeHTML(s.everydayAnalogyHint))</td></tr>"
            }.joined(separator: "\n")
            jargonTableHTML = """
              <table>
                <thead><tr><th>専門用語</th><th>平易な言い換え候補</th><th>日常比喩のヒント</th></tr></thead>
                <tbody>\(rows)</tbody>
              </table>
            """
        }

        return """
            <section class="prose-section">
              <h2 class="section-heading">三眼診断スコアカード（総合 \(overall)点 ／ \(escapeHTML(report.recommendedMastery.japaneseTitle))）</h2>
              <div class="meter-row">
                <div class="meter-head"><span>平易さ・明瞭性</span><span>\(clarity) / 100</span></div>
                <div class="meter-track"><div class="meter-fill" style="width:\(min(100, max(0, clarity)))%;background:var(--evergreen);"></div></div>
              </div>
              <div class="meter-row">
                <div class="meter-head"><span>因果閉環の密度</span><span>\(causal) / 100</span></div>
                <div class="meter-track"><div class="meter-fill" style="width:\(min(100, max(0, causal)))%;background:var(--indigo);"></div></div>
              </div>
              <div class="meter-row">
                <div class="meter-head"><span>境界・反例の堅牢性</span><span>\(boundary) / 100</span></div>
                <div class="meter-track"><div class="meter-fill" style="width:\(min(100, max(0, boundary)))%;background:var(--vermilion);"></div></div>
              </div>
              <p>\(escapeHTML(report.summaryFeedback))</p>
              \(jargonTableHTML)
            </section>
        """
    }

    func renderOralSessionHTML(_ session: OralSession) -> String {
        let samples = session.normalizedWaveformSamples
        let barCount = max(1, min(90, samples.count))
        let strideStep = max(1, samples.count / barCount)
        var rects = ""
        var barIndex = 0
        var i = 0
        while i < samples.count && barIndex < barCount {
            let amp = min(1.0, max(0.08, samples[i]))
            let height = amp * 44.0
            let y = (48.0 - height) / 2.0
            let x = Double(barIndex) * 8.0 + 2.0
            rects += "<rect x=\"\(String(format: "%.1f", x))\" y=\"\(String(format: "%.1f", y))\" width=\"4.5\" height=\"\(String(format: "%.1f", height))\" rx=\"2\" fill=\"var(--indigo)\" />"
            barIndex += 1
            i += strideStep
        }
        let svgWidth = max(120, barIndex * 8)

        return """
            <section class="prose-section">
              <h2 class="section-heading">60秒口述講義ログ</h2>
              <p>話速：<strong>\(Int(session.moraePerMinute.rounded())) モーラ/分</strong> ・ 流暢度：<strong>\(Int(session.fluencyScore.rounded()))点</strong> ・ 言い淀み：\(session.hesitationMarkers.count)回</p>
              <svg class="waveform-svg" viewBox="0 0 \(svgWidth) 48" preserveAspectRatio="none" role="img" aria-label="口述波形">\(rects)</svg>
              \(session.transcript.isEmpty ? "" : "<blockquote>\(escapeHTML(session.transcript))</blockquote>")
            </section>
        """
    }

    func renderTagPillsHTML(_ tags: [String]) -> String {
        guard !tags.isEmpty else { return "" }
        let pills = tags.map { "<span class=\"tag-pill\">\(escapeHTML($0))</span>" }.joined(separator: "")
        return "<div class=\"tag-row\">\(pills)</div>"
    }

    func collectMergedTags(concept: ConceptUnit, ast: MarkdownDocumentAST) -> [String] {
        DocumentFormattingSupport.mergedTags(
            conceptTags: concept.tags,
            astTags: ast.flatTags,
            disciplineTag: concept.discipline.rootTagPath
        )
    }

    func cssAlign(_ alignment: MarkdownTableAlignment) -> String {
        switch alignment {
        case .natural, .left: return "left"
        case .center: return "center"
        case .right: return "right"
        }
    }

    func sanitizeURLDestination(_ url: String) -> String {
        let lower = url.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if lower.hasPrefix("javascript:") || lower.hasPrefix("data:") {
            return "#"
        }
        return url
    }

    func titleOrEmpty(_ s: String) -> String { s }

    func escapeHTML(_ text: String) -> String {
        DocumentFormattingSupport.escapeHTML(text)
    }
}
