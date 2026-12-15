import Foundation
import SwiftUI

/// 【职责说明】：管理「ファインマン執筆工房」本地实时编辑缓冲、防抖三眼诊断、Diff 比较、比喻共鸣实时试算与多格式导出的状态编排控制器。
/// 【设计模式】：表现层控制器 / 中介者 (Presentation Controller & Mediator)。
/// 【设计原则】：遵循单一职责原则(SRP)、迪米特法则(LoD)与 Swift 6 `@MainActor` 并发安全规范。
@Observable
@MainActor
public final class FeynmanStudioSessionController {
    // MARK: - 工作区导航与编辑器状态

    public var activeEditorTab: StudioEditorTab = .writing
    public var inspectorTab: InspectorSectionTab = .all
    public var isInspectorExpanded: Bool = false
    public var isExcerptDrawerExpanded: Bool = false

    public var draftBuffer: String = ""
    public var boundaryBuffer: String = ""
    public var editorSelection: NSRange = NSRange(location: 0, length: 0)
    public var isSyncingFromModel: Bool = false

    public var liveEstimatedMoraCount: Int = 0
    public var liveReadability: ReadabilityMetrics = ReadabilityMetrics()
    public var isConceptLinkPickerPresented: Bool = false

    // MARK: - 修订版本对比 (Diff) 状态

    public var leftDiffSlot: RevisionSourceSlot = .earliestDraft
    public var rightDiffSlot: RevisionSourceSlot = .currentDraft
    public var cachedDiffReport: JapaneseDiffDocumentReport = JapaneseDiffDocumentReport(
        operations: [],
        unchangedSentenceCount: 0,
        modifiedSentenceCount: 0,
        insertedSentenceCount: 0,
        deletedSentenceCount: 0,
        addedCharacterCount: 0,
        removedCharacterCount: 0
    )
    public var cachedComparisonResult: RevisionComparisonResult?

    // MARK: - 苏格拉底对话 & 边界 & 原典追加状态

    public var socraticReplyBuffer: String = ""
    public var focusedGapContext: DetectedGap?
    public var isAddExcerptSheetPresented: Bool = false
    public var newExcerptSourceTitle: String = ""
    public var newExcerptChapter: String = ""
    public var newExcerptPage: String = "1"
    public var newExcerptQuote: String = ""
    public var newExcerptCategory: EdgeRelationType = .causal

    // MARK: - 比喻实验室工坊弹窗状态

    public var isAnalogyWorkshopPresented: Bool = false
    public var analogySourceBuffer: String = ""
    public var analogyMappingBuffer: String = ""
    public var analogyBoundaryBuffer: String = ""
    public var analogyPreviewEvaluation: AnalogyEvaluationResult?

    // MARK: - 多格式导出预览弹窗状态

    public var isExportSheetPresented: Bool = false
    public var selectedExportFormat: DocumentExportFormat = .markdown
    public var exportArtifact: DocumentExportArtifact?
    public var exportPreviewString: String = ""
    public var exportTemporaryFileURL: URL?
    public var exportErrorMessage: String?

    // MARK: - 私有协调句柄

    private var boundConceptId: UUID?
    private var debounceDiagnosticTask: Task<Void, Never>?
    private let moraAnalyzer = MoraSpeechRateAnalyzer()

    /// 初始化執筆工房会话控制器。
    ///
    /// 【业务意图】：在视图初始化时准备纯净的非阻塞编辑与预览状态。
    /// 【边界条件】：无外部 IO 副作用。
    /// 【副作用说明】：纯内存状态初始化。
    public init() {}

    /// 当工作区活跃概念发生切换或首次载入时同步编辑缓冲与衍生指标。
    ///
    /// 【业务意图】：防止切换概念时残留上一个概念的未保存文本或旧的 Diff / 导出缓存。
    /// 【边界条件】：仅在 `concept.id` 改变或强制刷新时重置本地草稿；避免打断正在进行中的连续输入。
    /// 【副作用说明】：刷新 `draftBuffer`、`boundaryBuffer`、实时可读性及 Diff 结果。
    public func syncWithActiveConcept(_ concept: ConceptUnit?, workspace: KataruWorkspaceViewModel, force: Bool = false) {
        guard let concept else {
            boundConceptId = nil
            draftBuffer = ""
            boundaryBuffer = ""
            liveEstimatedMoraCount = 0
            liveReadability = ReadabilityMetrics()
            return
        }

        let isNewConcept = (boundConceptId != concept.id)
        guard isNewConcept || force else { return }

        debounceDiagnosticTask?.cancel()
        boundConceptId = concept.id
        isSyncingFromModel = true
        draftBuffer = concept.markdownDraft
        boundaryBuffer = concept.boundaryCounterexample
        editorSelection = NSRange(location: (concept.markdownDraft as NSString).length, length: 0)
        isSyncingFromModel = false

        if concept.revisions.isEmpty {
            leftDiffSlot = .earliestDraft
        } else if let firstRev = concept.revisions.sorted(by: { $0.versionNumber < $1.versionNumber }).first {
            leftDiffSlot = .savedRevision(firstRev)
        }
        rightDiffSlot = .currentDraft

        recomputeLocalMetrics(for: concept, workspace: workspace)
        recomputeRevisionDiff(for: concept, workspace: workspace)
    }

    /// 响应编辑器内容变化，即时重算日语可读性与摩尔数，并在防抖窗口后触发三眼诊断与持久化。
    ///
    /// 【业务意图】：保障打字 120Hz 零延迟，同时实时驱动顶部三眼分数和汉字率标尺刷新。
    /// 【边界条件】：若正在由外部命令（如一键替换术语或 Undo）写入同步，跳过循环回写。
    /// 【副作用说明】：启动防抖异步任务更新 `workspace.updateActiveDraft`。
    public func handleDraftChanged(_ newText: String, workspace: KataruWorkspaceViewModel) {
        draftBuffer = newText
        guard !isSyncingFromModel, let concept = workspace.activeConcept else { return }

        recomputeLocalMetrics(for: concept, workspace: workspace)
        recomputeRevisionDiff(for: concept, workspace: workspace)

        debounceDiagnosticTask?.cancel()
        debounceDiagnosticTask = Task { [weak self, weak workspace] in
            try? await Task.sleep(nanoseconds: 280_000_000)
            guard !Task.isCancelled, let self, let workspace else { return }
            workspace.updateActiveDraft(
                markdownText: self.draftBuffer,
                audience: nil,
                boundaryText: nil,
                recordRevision: false
            )
        }
    }

    /// 显式执行快捷 Markdown 插入（ルビ・概念リンク・太字・因果接続語など）并同步光标位置。
    ///
    /// 【业务意图】：将工具栏按钮动作统一转换为可撤销且对日语输入法友好的文本变更。
    /// 【边界条件】：若动作为 `.conceptLink` 且没有选中文字，可选弹窗提示现有概念列表。
    /// 【副作用说明】：更新 `draftBuffer` 与 `editorSelection`，并触发防抖诊断。
    public func performQuickInsert(
        _ action: MarkdownQuickInsertAction,
        workspace: KataruWorkspaceViewModel
    ) {
        if action == .conceptLink && editorSelection.length == 0 {
            isConceptLinkPickerPresented = true
            workspace.container.haptics.triggerSoftSelection()
            return
        }

        let result = MarkdownInsertionTransform.apply(
            action,
            to: draftBuffer,
            selectedUTF16Range: editorSelection
        )
        applyProgrammaticDraftUpdate(
            result.updatedText,
            newSelection: result.newSelection,
            commandTitle: "挿入（\(action.buttonTitle)）",
            workspace: workspace
        )
        workspace.container.haptics.triggerSoftSelection()
    }

    /// 插入指定概念名称的 `[[概念]]` 双向链接。
    ///
    /// 【业务意图】：在写解释时方便关联知识图谱中已经建立的前置或对照概念。
    /// 【边界条件】：自动闭合中括号并将光标置于末尾。
    /// 【副作用说明】：修改 `draftBuffer` 并入栈可撤销历史。
    public func insertConceptReference(title: String, workspace: KataruWorkspaceViewModel) {
        let result = MarkdownInsertionTransform.insertConceptLink(
            targetTitle: title,
            into: draftBuffer,
            at: editorSelection
        )
        applyProgrammaticDraftUpdate(
            result.updatedText,
            newSelection: result.newSelection,
            commandTitle: "概念リンク挿入（\(title)）",
            workspace: workspace
        )
        isConceptLinkPickerPresented = false
        workspace.container.haptics.triggerNodeSnap()
        workspace.showToast("[[\(title)]] へのリンクを挿入しました")
    }

    /// 立即执行一次带修订版本的保存（`recordRevision: true`）。
    ///
    /// 【业务意图】：让学习者在进行重要推敲前后固定一条里程碑版本，方便后续在 Diff 视图对照。
    /// 【边界条件】：草稿仅为空白时提示用户输入内容而不保存空版本号。
    /// 【副作用说明】：写入数据库并刷新右侧对比列表。
    public func saveMilestoneRevision(workspace: KataruWorkspaceViewModel) {
        let trimmed = draftBuffer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            workspace.showToast("保存する前に1文以上の下書きを入力してください")
            workspace.container.haptics.triggerGapAlert()
            return
        }
        debounceDiagnosticTask?.cancel()
        workspace.updateActiveDraft(
            markdownText: draftBuffer,
            audience: nil,
            boundaryText: boundaryBuffer,
            recordRevision: true
        )
        if let updatedConcept = workspace.activeConcept {
            recomputeRevisionDiff(for: updatedConcept, workspace: workspace)
        }
        workspace.container.haptics.triggerStageAdvance()
        workspace.showToast("現在の推敲版を履歴スナップショットに保存しました")
    }

    /// 一键应用三眼诊断检出的专业术语平易替换，并立刻将更新后的文本拉回编辑器缓冲。
    ///
    /// 【业务意图】：确保 `TripleFilterAnnotatedDraftView` 中的一键改写既走命令栈支持撤销，又实时同步到写作框。
    /// 【边界条件】：如果用户同时还在写作缓冲区中有尚未落盘的新编辑，先将 `draftBuffer` 刷入工作区避免覆盖丢失。
    /// 【副作用说明】：触发 `workspace.applyJargonReplacement` 并强制同步本地缓冲区。
    public func applyJargonReplacement(
        _ suggestion: JargonRewriteSuggestion,
        replacement: String,
        workspace: KataruWorkspaceViewModel
    ) {
        debounceDiagnosticTask?.cancel()
        if let current = workspace.activeConcept, current.markdownDraft != draftBuffer {
            workspace.updateActiveDraft(markdownText: draftBuffer, recordRevision: false)
        }
        workspace.applyJargonReplacement(suggestion, with: replacement)
        if let updated = workspace.activeConcept {
            isSyncingFromModel = true
            draftBuffer = updated.markdownDraft
            let maxLen = (draftBuffer as NSString).length
            editorSelection = NSRange(location: min(maxLen, editorSelection.location), length: 0)
            isSyncingFromModel = false
            recomputeLocalMetrics(for: updated, workspace: workspace)
            recomputeRevisionDiff(for: updated, workspace: workspace)
        }
    }

    /// 切换目标听众层级并立即重算当前草稿的三眼与可读性表现。
    ///
    /// 【业务意图】：直观体现面向「小学生」与「口述面接官」在汉字率与术语宽松度上的实时规则变化。
    /// 【边界条件】：保留当前 `draftBuffer` 未丢失文本。
    /// 【副作用说明】：持久化新的 `AudienceLevel` 并刷新报告与 Diff。
    public func switchAudience(_ level: AudienceLevel, workspace: KataruWorkspaceViewModel) {
        debounceDiagnosticTask?.cancel()
        workspace.updateActiveDraft(
            markdownText: draftBuffer,
            audience: level,
            boundaryText: nil,
            recordRevision: false
        )
        if let concept = workspace.activeConcept {
            recomputeLocalMetrics(for: concept, workspace: workspace)
        }
        workspace.container.haptics.triggerSoftSelection()
    }

    /// 保存极限条件与反例文本。
    ///
    /// 【业务意图】：打通 L3 达人判定的最后一公里——让学习者主动写明成立边界与反例。
    /// 【边界条件】：支持追加启发胶囊后立即编辑微调。
    /// 【副作用说明】：写入概念 `boundaryCounterexample` 并重跑三眼评估。
    public func saveBoundaryCounterexample(workspace: KataruWorkspaceViewModel) {
        debounceDiagnosticTask?.cancel()
        workspace.updateActiveDraft(
            markdownText: draftBuffer,
            audience: nil,
            boundaryText: boundaryBuffer,
            recordRevision: false
        )
        if let concept = workspace.activeConcept {
            recomputeLocalMetrics(for: concept, workspace: workspace)
        }
        workspace.container.haptics.triggerStageAdvance()
        workspace.showToast("例外・境界条件を保存し、三眼判定を更新しました")
    }

    /// 将选中因果检查点的追问提示结构追加至素描末尾，帮助补充遗漏的因果环节。
    ///
    /// 【业务意图】：把“诊断发现缺少因果关节”直接转化为可写的具体结构句。
    /// 【边界条件】：若结尾无空行先补空行。
    /// 【副作用说明】：修改 `draftBuffer` 并触发诊断更新。
    public func insertCheckpointScaffold(_ checkpoint: CausalCheckpoint, workspace: KataruWorkspaceViewModel) {
        let separator = draftBuffer.hasSuffix("\n") || draftBuffer.isEmpty ? "" : "\n\n"
        let snippet = "\(separator)#### \(checkpoint.title)\n- なぜなら、\(checkpoint.causalQuestion.replacingOccurrences(of: "？", with: ""))ためです。\n"
        let combined = draftBuffer + snippet
        let newRange = NSRange(location: (combined as NSString).length, length: 0)
        applyProgrammaticDraftUpdate(
            combined,
            newSelection: newRange,
            commandTitle: "因果チェック項目を挿入",
            workspace: workspace
        )
        activeEditorTab = .writing
        workspace.container.haptics.triggerNodeSnap()
        workspace.showToast("「\(checkpoint.title)」の補足見出しを原稿に追加しました")
    }

    /// 将某条三眼诊断漏洞升级交由苏格拉底阶梯教练聚焦辅导。
    ///
    /// 【业务意图】：打通三眼诊断与 T0-T3 苏格拉底对话的上下文衔接。
    /// 【边界条件】：自动切换到检视栏对话分页并适度提升脚手架梯度。
    /// 【副作用说明】：更新 `focusedGapContext` 与 `workspace.currentPrompt`。
    public func escalateGapToSocratic(_ gap: DetectedGap, workspace: KataruWorkspaceViewModel) {
        focusedGapContext = gap
        inspectorTab = .coaching
        isInspectorExpanded = true
        if let concept = workspace.activeConcept, let report = workspace.activeReport {
            workspace.currentScaffoldingTier = .t1MicroClue
            workspace.currentPrompt = workspace.container.socraticCoach.nextPrompt(
                for: concept,
                report: report,
                tier: .t1MicroClue
            )
        }
        workspace.container.haptics.triggerSoftSelection()
        workspace.showToast("「\(gap.title)」の補完対話を開きました")
    }

    /// 手动切换 Ethan Mollick 苏格拉底脚手架层级（T0–T3）并刷新对应问题卡。
    ///
    /// 【业务意图】：允许学习者主动降阶获取更具体二选一支架，或升阶挑战 T3 归谬法悖论。
    /// 【边界条件】：`workspace.activeConcept` 或 `activeReport` 缺失时静默安全返回。
    /// 【副作用说明】：更新 `workspace.currentScaffoldingTier` 与 `workspace.currentPrompt`。
    public func switchSocraticTier(to tier: ScaffoldingTier, workspace: KataruWorkspaceViewModel) {
        guard let concept = workspace.activeConcept,
              let report = workspace.activeReport ?? concept.lastReport else { return }
        workspace.currentScaffoldingTier = tier
        workspace.currentPrompt = workspace.container.socraticCoach.nextPrompt(
            for: concept,
            report: report,
            tier: tier
        )
        workspace.container.haptics.triggerSoftSelection()
    }

    /// 提交当前苏格拉底回答并清空本地输入框。
    ///
    /// 【业务意图】：简化视图端发送逻辑，统一清空文本与触发反馈。
    /// 【边界条件】：空白字符串会交由引擎触发即时释惑协议或被安全保护。
    /// 【副作用说明】：追加 `workspace.socraticTurns` 并可能晋升概念至 L2。
    public func submitSocraticReply(workspace: KataruWorkspaceViewModel) {
        let reply = socraticReplyBuffer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !reply.isEmpty else {
            workspace.requestInstantSocraticReveal()
            return
        }
        workspace.submitSocraticAnswer(reply)
        socraticReplyBuffer = ""
    }

    /// 新增一条原典抜粋并清空表单。
    ///
    /// 【业务意图】：支持用户在執筆工房直接补录教材原文高亮，实现 S1 原典锚定闭环。
    /// 【边界条件】：引文正文为空时提示补全并阻止无效写入。
    /// 【副作用说明】：追加持久化 `SourceExcerpt`。
    public func submitNewSourceExcerpt(workspace: KataruWorkspaceViewModel) {
        let quote = newExcerptQuote.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !quote.isEmpty else {
            workspace.showToast("抜粋する本文を入力してください")
            workspace.container.haptics.triggerGapAlert()
            return
        }
        let doc = newExcerptSourceTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let chapter = newExcerptChapter.trimmingCharacters(in: .whitespacesAndNewlines)
        let page = max(1, Int(newExcerptPage) ?? 1)

        let excerpt = SourceExcerpt(
            documentTitle: doc.isEmpty ? (workspace.activeDeck?.title ?? "参考資料") : doc,
            chapterLabel: chapter.isEmpty ? "重要抜粋" : chapter,
            pageNumber: page,
            highlightedText: quote,
            userMarginNote: "",
            accentCategory: newExcerptCategory
        )
        workspace.appendSourceExcerpt(excerpt)
        newExcerptQuote = ""
        newExcerptChapter = ""
        isAddExcerptSheetPresented = false
    }

    // MARK: - 比喻实验室工坊联动

    /// 打开比喻工坊并初始化空白或当前聚焦比喻草稿。
    ///
    /// 【业务意图】：开启比喻建构模态工作区，即时联动实时共鸣评估引擎。
    /// 【边界条件】：重置弹窗缓冲区防止旧内容污染。
    /// 【副作用说明】：弹出比喻创建表单并计算初始预览得分。
    public func openAnalogyWorkshop(for concept: ConceptUnit?, workspace: KataruWorkspaceViewModel) {
        analogySourceBuffer = ""
        analogyMappingBuffer = ""
        analogyBoundaryBuffer = ""
        analogyPreviewEvaluation = nil
        isAnalogyWorkshopPresented = true
        if let concept {
            recomputeAnalogyPreview(for: concept, workspace: workspace)
        }
    }

    /// 一键向比喻工坊填入当前概念对应的启发模板。
    ///
    /// 【业务意图】：调用 `AnalogyQualityEvaluator.suggestStarterAnalogy` 为卡壳的学习者提供结构脚手架。
    /// 【边界条件】：概念为空时安全跳过。
    /// 【副作用说明】：填充三个编辑字段并立即计算预演评估结果。
    public func fillStarterAnalogyTemplate(workspace: KataruWorkspaceViewModel) {
        guard let concept = workspace.activeConcept else { return }
        let starter = workspace.container.analogyEvaluator.suggestStarterAnalogy(for: concept)
        analogySourceBuffer = starter.sourceDomainThing
        analogyMappingBuffer = starter.mappingExplanation
        analogyBoundaryBuffer = starter.breakingBoundary
        recomputeAnalogyPreview(for: concept, workspace: workspace)
        workspace.container.haptics.triggerSoftSelection()
    }

    /// 随着用户输入实时评估待新建比喻卡的三维质量。
    ///
    /// 【业务意图】：在保存前即可直观看到“源域日常度 / 因果结构同构度 / 失效边界清晰度”得分变化。
    /// 【边界条件】：三者全空时直接重置为低分初始预览。
    /// 【副作用说明】：更新 `analogyPreviewEvaluation`。
    public func recomputeAnalogyPreview(for concept: ConceptUnit?, workspace: KataruWorkspaceViewModel) {
        guard let concept else {
            analogyPreviewEvaluation = nil
            return
        }
        let card = AnalogyCard(
            sourceDomainThing: analogySourceBuffer,
            mappingExplanation: analogyMappingBuffer,
            breakingBoundary: analogyBoundaryBuffer
        )
        analogyPreviewEvaluation = workspace.container.analogyEvaluator.evaluate(card: card, for: concept)
    }

    /// 保存比喻工坊构建的卡片至当前概念并关闭弹窗。
    ///
    /// 【业务意图】：通过 `workspace.addAnalogyCard` 写入高共鸣比喻并激发节点联动触感。
    /// 【边界条件】：源域与结构一致点均为空时提示输入。
    /// 【副作用说明】：追加 `AnalogyCard` 并关闭模态页。
    public func commitNewAnalogyCard(workspace: KataruWorkspaceViewModel) {
        let source = analogySourceBuffer.trimmingCharacters(in: .whitespacesAndNewlines)
        let mapping = analogyMappingBuffer.trimmingCharacters(in: .whitespacesAndNewlines)
        let boundary = analogyBoundaryBuffer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !source.isEmpty && !mapping.isEmpty else {
            workspace.showToast("「日常の例え」と「構造の一致点」を入力してください")
            workspace.container.haptics.triggerGapAlert()
            return
        }
        workspace.addAnalogyCard(
            sourceThing: source,
            mapping: mapping,
            breakingBoundary: boundary.isEmpty ? "ただし、現実の極端な前提変化時にはこの例えは成り立ちません。" : boundary
        )
        isAnalogyWorkshopPresented = false
    }

    // MARK: - 多格式导出与 Diff 演算

    /// 重新执行版本间 Diff 计算与日语术语消减统计。
    ///
    /// 【业务意图】：保证切换比较源或修改当前推敲稿时，增量卡片与高亮差分流保持同步。
    /// 【边界条件】：概念为空时返回零报告。
    /// 【副作用说明】：更新 `cachedDiffReport` 与 `cachedComparisonResult`。
    public func recomputeRevisionDiff(for concept: ConceptUnit, workspace: KataruWorkspaceViewModel) {
        let leftResolved = leftDiffSlot.resolveText(for: concept, liveDraft: draftBuffer)
        let rightResolved = rightDiffSlot.resolveText(for: concept, liveDraft: draftBuffer)

        cachedDiffReport = JapaneseDiffEngine.computeDiff(
            older: leftResolved.text,
            newer: rightResolved.text
        )
        cachedComparisonResult = workspace.container.textAnalyzer.compareRevisions(
            older: leftResolved.text,
            newer: rightResolved.text,
            discipline: concept.discipline
        )
    }

    /// 打开多格式导出预览弹窗并立即构建当前格式的真实导出产物。
    ///
    /// 【业务意图】：直接调用领域导出协调器，让用户实时审阅 Markdown/HTML/PDF/Anki/JSON 效果。
    /// 【边界条件】：若主草稿未落盘，先同步当前最新草稿确保导出的不是陈旧内容。
    /// 【副作用说明】：写入临时分享文件 URL 以支持系统 `ShareLink`。
    public func openExportPreview(workspace: KataruWorkspaceViewModel) {
        if let active = workspace.activeConcept, active.markdownDraft != draftBuffer {
            workspace.updateActiveDraft(
                markdownText: draftBuffer,
                audience: nil,
                boundaryText: boundaryBuffer,
                recordRevision: false
            )
        }
        isExportSheetPresented = true
        regenerateExportPreview(workspace: workspace)
        workspace.container.haptics.triggerSoftSelection()
    }

    /// 按当前选定格式重新生成导出内容与临时文件句柄。
    ///
    /// 【业务意图】：切换格式标签时实时产出对应的真实文档流和预览字符串。
    /// 【边界条件】：若底层导出器抛出错误，友好转化为可读日语错误提示而不崩溃。
    /// 【副作用说明】：更新 `exportArtifact`、`exportPreviewString` 与 `exportTemporaryFileURL`。
    public func regenerateExportPreview(workspace: KataruWorkspaceViewModel) {
        guard let concept = workspace.activeConcept else {
            exportErrorMessage = "書き出し対象の概念が選択されていません。"
            return
        }
        exportErrorMessage = nil
        let report = workspace.activeReport ?? concept.lastReport

        do {
            let coordinator: DocumentExportCoordinator
            if let concrete = workspace.container.documentExporter as? DocumentExportCoordinator {
                coordinator = concrete
            } else {
                coordinator = DocumentExportCoordinator()
            }
            let artifact = try coordinator.generateArtifact(
                format: selectedExportFormat,
                concept: concept,
                report: report
            )
            let fileURL = try coordinator.writeToTemporaryFile(artifact)
            exportArtifact = artifact
            exportTemporaryFileURL = fileURL

            switch selectedExportFormat {
            case .pdfStudySheet:
                exportPreviewString = ""
            case .markdown, .htmlLight, .htmlDark, .ankiTSV, .jsonArchive:
                exportPreviewString = String(data: artifact.data, encoding: .utf8) ?? ""
            }
        } catch {
            exportErrorMessage = error.localizedDescription
        }
    }

    /// 为当前所属专题卡组生成合订本 Markdown 并替换预览文本（供一键合本导出）。
    ///
    /// 【业务意图】：发挥 `DocumentExportCoordinator.exportStudyDeckMarkdownBook` 的完整价值。
    /// 【边界条件】：专题下无概念时提示异常文本。
    /// 【副作用说明】：生成合订本导出文件并切换到 Markdown 预览模式。
    public func generateDeckBookExport(workspace: KataruWorkspaceViewModel) {
        guard let deck = workspace.activeDeck else { return }
        let deckConcepts = workspace.concepts.filter { $0.deckId == deck.id }
        let coordinator = (workspace.container.documentExporter as? DocumentExportCoordinator) ?? DocumentExportCoordinator()
        do {
            let bookMarkdown = try coordinator.exportStudyDeckMarkdownBook(deck: deck, concepts: deckConcepts)
            let data = Data(bookMarkdown.utf8)
            let artifact = DocumentExportArtifact(
                format: .markdown,
                suggestedFilename: "\(deck.title)_統合講義録.md",
                data: data
            )
            let url = try coordinator.writeToTemporaryFile(artifact)
            selectedExportFormat = .markdown
            exportArtifact = artifact
            exportPreviewString = bookMarkdown
            exportTemporaryFileURL = url
            exportErrorMessage = nil
            workspace.container.haptics.triggerStageAdvance()
            workspace.showToast("「\(deck.title)」全\(deckConcepts.count)概念の統合講義録を生成しました")
        } catch {
            exportErrorMessage = error.localizedDescription
        }
    }

    /// 执行由外部或工具触发的 Undo/Redo 并立即刷新本地缓冲。
    ///
    /// 【业务意图】：与 `container.commandStack` 对齐，确保工具条点击 Undo 后 `UITextView` 立刻回退。
    /// 【边界条件】：无待撤销命令时安全无动作。
    /// 【副作用说明】：执行命令栈逆操作并刷新全部局部面板数据。
    public func performUndo(workspace: KataruWorkspaceViewModel) {
        workspace.undoGraphOrEdit()
        syncBufferAfterCommandStackMutation(workspace: workspace)
    }

    /// 执行 Redo 并刷新本地缓冲。
    ///
    /// 【业务意图】：恢复已撤销的排版或术语替换。
    /// 【边界条件】：无待重做命令时安全无动作。
    /// 【副作用说明】：重做命令并刷新视图状态。
    public func performRedo(workspace: KataruWorkspaceViewModel) {
        workspace.redoGraphOrEdit()
        syncBufferAfterCommandStackMutation(workspace: workspace)
    }

    // MARK: - 内部同步辅助

    private func syncBufferAfterCommandStackMutation(workspace: KataruWorkspaceViewModel) {
        guard let concept = workspace.activeConcept else { return }
        isSyncingFromModel = true
        draftBuffer = concept.markdownDraft
        let len = (draftBuffer as NSString).length
        editorSelection = NSRange(location: min(len, editorSelection.location), length: 0)
        isSyncingFromModel = false
        recomputeLocalMetrics(for: concept, workspace: workspace)
        recomputeRevisionDiff(for: concept, workspace: workspace)
    }

    private func applyProgrammaticDraftUpdate(
        _ newText: String,
        newSelection: NSRange,
        commandTitle: String,
        workspace: KataruWorkspaceViewModel
    ) {
        let oldText = draftBuffer
        let cmd = SnapshotMutationCommand(
            title: commandTitle,
            before: oldText,
            after: newText
        ) { [weak self, weak workspace] appliedText in
            guard let self, let workspace else { return }
            self.isSyncingFromModel = true
            self.draftBuffer = appliedText
            let maxLen = (appliedText as NSString).length
            let clampedLoc = min(maxLen, max(0, newSelection.location))
            let clampedLen = min(maxLen - clampedLoc, max(0, newSelection.length))
            self.editorSelection = NSRange(location: clampedLoc, length: clampedLen)
            self.isSyncingFromModel = false
            workspace.updateActiveDraft(markdownText: appliedText, recordRevision: false)
            if let c = workspace.activeConcept {
                self.recomputeLocalMetrics(for: c, workspace: workspace)
                self.recomputeRevisionDiff(for: c, workspace: workspace)
            }
        }
        workspace.container.commandStack.perform(cmd)
    }

    private func recomputeLocalMetrics(for concept: ConceptUnit, workspace: KataruWorkspaceViewModel) {
        liveReadability = workspace.container.textAnalyzer.analyzeReadability(
            text: draftBuffer,
            audience: concept.targetAudience
        )
        liveEstimatedMoraCount = moraAnalyzer.countMorae(in: draftBuffer).moraCount
    }
}

/// 【职责说明】：管理「60秒口述講義スタジオ」的高频计时、四段节拍状态机、实时声波采样窗口与摩尔/口癖覆盘报告的控制器。
/// 【设计模式】：表现层状态机编排控制器 (Presentation State Controller)。
/// 【设计原则】：遵循单一职责原则(SRP)、里氏替换原则(LSP，无缝兼容真机麦克风与模拟器降级)与 `@MainActor` 并发安全规范。
@Observable
@MainActor
public final class OralStudioSessionController {
    // MARK: - 计时与录制实时状态

    public var isRecording: Bool = false
    public var isProcessingResult: Bool = false
    public var elapsedSeconds: Double = 0.0
    public var targetDurationSeconds: Double = 60.0
    public var engineAvailability: SpeechEngineAvailability = .simulatorAcousticFallback
    public var liveWaveformBars: [Double] = Array(repeating: 0.08, count: 64)
    public var isBlankSheetChallengeMode: Bool = false
    public var manualTranscriptDraft: String = ""
    public var liveAmplitude: Double = 0.0

    // MARK: - 4 段节拍与复盘诊断状态

    public var pacingSnapshot: ElevatorPitchSnapshot
    public var latestDetailedReport: OralCoachingDetailedReport?
    public var inspectedSessionId: UUID?
    public var simulatedPlaybackProgress: Double?
    public var focusedHesitationMarker: OralHesitationMarker?
    public var didEarnL3SealThisSession: Bool = false

    private var boundConceptId: UUID?
    private var recordingStartDate: Date?
    private var lastAnnouncedBeat: ElevatorPitchBeat = .coreInquiry
    private var samplingTask: Task<Void, Never>?
    private let pacingEngine = ElevatorPitchPacingEngine()

    /// 初始化 60 秒口述工作室会话控制器。
    ///
    /// 【业务意图】：构建处于 0 秒待命态的四段节拍引导快照与静音平缓波纹底线。
    /// 【边界条件】：无外部状态依赖，线程安全。
    /// 【副作用说明】：纯状态初始化。
    public init() {
        self.pacingSnapshot = pacingEngine.snapshot(elapsedSeconds: 0, concept: nil, liveTranscript: "")
    }

    /// 当用户切换概念或进入工作室时同步概念上下文并准备麦克风/模拟器状态。
    ///
    /// 【业务意图】：预热 `SimulatorSafeSpeechCoachingService` 的概念上下文与权限状态，确保点击录制零延迟。
    /// 【边界条件】：若正在录制中，先安全停止采样循环，不让旧录制污染新概念。
    /// 【副作用说明】：探测音频授权状态并更新初始提词。
    public func prepare(for concept: ConceptUnit?, workspace: KataruWorkspaceViewModel) async {
        if boundConceptId != concept?.id {
            cancelSamplingLoop()
            isRecording = false
            elapsedSeconds = 0.0
            liveWaveformBars = Array(repeating: 0.08, count: 64)
            simulatedPlaybackProgress = nil
            focusedHesitationMarker = nil
            didEarnL3SealThisSession = false
            latestDetailedReport = nil
            boundConceptId = concept?.id
            inspectedSessionId = concept?.oralSessions.first?.id
        }

        if let concept {
            await workspace.container.concreteSpeechService.registerConceptContext(concept)
            if manualTranscriptDraft.isEmpty && !concept.modelPlainDraft.isEmpty {
                manualTranscriptDraft = ""
            }
        }

        engineAvailability = await workspace.container.speechService.prepareAuthorizationStatus()
        pacingSnapshot = pacingEngine.snapshot(
            elapsedSeconds: elapsedSeconds,
            concept: concept,
            liveTranscript: manualTranscriptDraft
        )
    }

    /// 开始一次 60 秒白纸口述练讲录音（真机启用硬件，模拟器启用逼真声学波形采样）。
    ///
    /// 【业务意图】：开启计时、周期性采集声波振幅与实时 4 段节拍推进提示。
    /// 【边界条件】：若已在录制中则幂等忽略；若接近 60 秒或超过 60 秒继续计时并柔和高亮收束提示，不强制截断说话者思路。
    /// 【副作用说明】：调用 `speechService.startSession` 并启动 75ms 刷新循环。
    public func startRecording(for concept: ConceptUnit, workspace: KataruWorkspaceViewModel) async {
        guard !isRecording else { return }

        didEarnL3SealThisSession = false
        focusedHesitationMarker = nil
        simulatedPlaybackProgress = nil
        latestDetailedReport = nil
        elapsedSeconds = 0.0
        liveWaveformBars = Array(repeating: 0.08, count: 64)
        lastAnnouncedBeat = .coreInquiry

        await workspace.container.concreteSpeechService.registerConceptContext(concept)
        do {
            try await workspace.container.speechService.startSession(conceptId: concept.id)
            engineAvailability = await workspace.container.speechService.prepareAuthorizationStatus()
            isRecording = true
            recordingStartDate = Date()
            workspace.container.haptics.triggerStageAdvance()
            startSamplingLoop(concept: concept, workspace: workspace)
        } catch {
            workspace.showToast(error.localizedDescription)
            workspace.container.haptics.triggerGapAlert()
        }
    }

    /// 结束当前录制、解析摩尔语速与口癖并保存为一条新的 `OralSession`。
    ///
    /// 【业务意图】：全链路打通「录音停止 → 语速/波形/停顿/4段覆盘计算 → 写入历史并检验 L3 达人印章」。
    /// 【边界条件】：用户若输入了自定义口述文稿则会作为覆盖转写来源；否则自动采取真机识别结果或模拟器时长对齐脚本。
    /// 【副作用说明】：调用 `workspace.recordOralSession`，可能晋升概念为 `.l3TransferMastery`。
    public func stopAndAnalyze(for concept: ConceptUnit, workspace: KataruWorkspaceViewModel) async {
        guard isRecording else { return }
        cancelSamplingLoop()
        isRecording = false
        isProcessingResult = true
        defer { isProcessingResult = false }

        do {
            let trimmedManual = manualTranscriptDraft.trimmingCharacters(in: .whitespacesAndNewlines)
            let overrideText: String? = trimmedManual.isEmpty ? nil : trimmedManual
            let previousMastery = concept.masteryLevel

            let session = try await workspace.container.speechService.finishSession(
                conceptId: concept.id,
                manualTranscriptOverride: overrideText
            )
            let detail = await workspace.container.concreteSpeechService.latestDetailedCoachingReport()
            latestDetailedReport = detail
            inspectedSessionId = session.id

            if trimmedManual.isEmpty {
                manualTranscriptDraft = session.transcript
            }

            workspace.recordOralSession(session)

            if let updated = workspace.activeConcept,
               updated.id == concept.id,
               updated.masteryLevel == .l3TransferMastery,
               previousMastery < .l3TransferMastery {
                didEarnL3SealThisSession = true
            }
        } catch {
            workspace.showToast(error.localizedDescription)
            workspace.container.haptics.triggerGapAlert()
        }
    }

    /// 不经过等待直接依据 `manualTranscriptDraft` 运行一次全链路离线摩尔语速与口癖诊断（便于模拟器快速自测或文稿试讲）。
    ///
    /// 【业务意图】：在不便大声朗读的图书馆/电车环境中，仍可输入讲演台词实时检查摩尔语速、口癖与四段覆盖度。
    /// 【边界条件】：若输入为空则自动使用当前概念的平易示范文本进行基准分析示范，并提醒用户可自行改写。
    /// 【副作用说明】：生成 `OralCoachingDetailedReport` 并记录会话。
    public func runOfflineTextSimulation(
        for concept: ConceptUnit,
        estimatedSeconds: Double = 45.0,
        workspace: KataruWorkspaceViewModel,
        saveToHistory: Bool = true
    ) async {
        isProcessingResult = true
        defer { isProcessingResult = false }

        let trimmed = manualTranscriptDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let sourceText: String
        if !trimmed.isEmpty {
            sourceText = trimmed
        } else {
            sourceText = JapaneseMoraPhonologyLexicon.sampleSimulatorTranscript(
                for: concept.discipline,
                conceptTitle: concept.title
            )
            manualTranscriptDraft = sourceText
        }

        let effectiveDuration = max(8.0, min(60.0, elapsedSeconds >= 5.0 ? elapsedSeconds : estimatedSeconds))
        let previousMastery = concept.masteryLevel
        let report = await workspace.container.concreteSpeechService.analyzeOfflineRehearsal(
            concept: concept,
            transcript: sourceText,
            durationSeconds: effectiveDuration
        )
        latestDetailedReport = report
        inspectedSessionId = report.session.id
        liveWaveformBars = report.session.normalizedWaveformSamples

        if saveToHistory {
            workspace.recordOralSession(report.session)
            if let updated = workspace.activeConcept,
               updated.id == concept.id,
               updated.masteryLevel == .l3TransferMastery,
               previousMastery < .l3TransferMastery {
                didEarnL3SealThisSession = true
            }
        } else {
            workspace.container.haptics.triggerSoftSelection()
        }
    }

    /// 重置当前计时器与实时波形至待命初始态。
    ///
    /// 【业务意图】：允许演练者中途重来，无负担开始下一轮 60 秒口述挑战。
    /// 【边界条件】：若仍在录制中安全清理并发采样的服务上下文。
    /// 【副作用说明】：重置本地状态与停止可能存在的采集会话。
    public func resetSession(for concept: ConceptUnit?, workspace: KataruWorkspaceViewModel) {
        cancelSamplingLoop()
        if isRecording, let concept {
            Task {
                _ = try? await workspace.container.speechService.finishSession(
                    conceptId: concept.id,
                    manualTranscriptOverride: nil
                )
            }
        }
        isRecording = false
        elapsedSeconds = 0.0
        liveAmplitude = 0.0
        liveWaveformBars = Array(repeating: 0.08, count: 64)
        focusedHesitationMarker = nil
        simulatedPlaybackProgress = nil
        didEarnL3SealThisSession = false
        pacingSnapshot = pacingEngine.snapshot(elapsedSeconds: 0.0, concept: concept, liveTranscript: "")
        workspace.container.haptics.triggerSoftSelection()
    }

    /// 选中某条卡壳标记并移动波形回放游标到该时间戳。
    ///
    /// 【业务意图】：在历史记录卡中点击「00:24 言い淀み」瞬间定位到波形上的对应脉冲区间。
    /// 【边界条件】：对除零和越界百分比进行严格钳制。
    /// 【副作用说明】：更新 `focusedHesitationMarker` 与 `simulatedPlaybackProgress`。
    public func focusHesitationMarker(_ marker: OralHesitationMarker, in session: OralSession, workspace: KataruWorkspaceViewModel) {
        inspectedSessionId = session.id
        focusedHesitationMarker = marker
        let safeDuration = max(1.0, session.durationSeconds)
        simulatedPlaybackProgress = min(1.0, max(0.0, marker.secondOffset / safeDuration))
        workspace.container.haptics.triggerSoftSelection()
    }

    /// 停止后台采样协程（在视图销毁时调用）。
    ///
    /// 【业务意图】：防止视图离开页面后异步轮询循环继续持有定时器资源。
    /// 【边界条件】：幂等调用安全。
    /// 【副作用说明】：取消内部 `samplingTask`。
    public func teardown() {
        cancelSamplingLoop()
    }

    // MARK: - 私有采样循环

    private func startSamplingLoop(concept: ConceptUnit, workspace: KataruWorkspaceViewModel) {
        cancelSamplingLoop()
        samplingTask = Task { [weak self, weak workspace] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 75_000_000)
                guard !Task.isCancelled, let self, let workspace, self.isRecording else { break }

                if let start = self.recordingStartDate {
                    self.elapsedSeconds = max(0.0, Date().timeIntervalSince(start))
                }
                let amp = await workspace.container.speechService.currentNormalizedAmplitude()
                self.liveAmplitude = amp
                var bars = self.liveWaveformBars
                if bars.count >= 64 {
                    bars.removeFirst()
                }
                bars.append(max(0.06, min(1.0, amp)))
                self.liveWaveformBars = bars

                let snap = await workspace.container.concreteSpeechService.currentPacingSnapshot(concept: concept)
                // 使用经过外部时间推进的即时节拍快照保证文字区与计时器精准同步
                let syncedSnap = self.pacingEngine.snapshot(
                    elapsedSeconds: self.elapsedSeconds,
                    concept: concept,
                    liveTranscript: snap.shortCueHeadline.isEmpty ? self.manualTranscriptDraft : self.manualTranscriptDraft
                )
                self.pacingSnapshot = syncedSnap

                if syncedSnap.currentBeat != self.lastAnnouncedBeat {
                    self.lastAnnouncedBeat = syncedSnap.currentBeat
                    workspace.container.haptics.triggerSoftSelection()
                }
            }
        }
    }

    private func cancelSamplingLoop() {
        samplingTask?.cancel()
        samplingTask = nil
    }
}
