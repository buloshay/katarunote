import Foundation
import SwiftUI

/// 【职责说明】：定义ファインマン執筆工房主工作区的三大模式标签（写作素描・三眼诊断・推敲对比）。
/// 【设计模式】：枚举策略键 (Mode Enum Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)，统一驱动自定义分段控制器的日语标题与 SF Symbol 图标。
public enum StudioEditorTab: String, CaseIterable, Identifiable, Sendable, Hashable {
    /// Bear 风格纸墨素描写作模式。
    case writing
    /// 三眼照妖镜（用語逃げ・因果断層・境界脆弱）诊断高亮视图。
    case tripleAudit
    /// 推敲前后与范文对比 Diff 视图。
    case revisionDiff

    public var id: String { rawValue }

    /// 地道日语模式标签标题。
    public var japaneseTitle: String {
        switch self {
        case .writing: return "書く（素描）"
        case .tripleAudit: return "三眼診断ビュー"
        case .revisionDiff: return "推敲差分・比較"
        }
    }

    /// 紧凑屏幕下使用的短标题。
    public var compactTitle: String {
        switch self {
        case .writing: return "書く"
        case .tripleAudit: return "三眼診断"
        case .revisionDiff: return "推敲差分"
        }
    }

    /// 模式对应的 SF Symbols 图标名。
    public var symbolName: String {
        switch self {
        case .writing: return "pencil.and.outline"
        case .tripleAudit: return "eye.trianglebadge.exclamationmark"
        case .revisionDiff: return "rectangle.2.swap"
        }
    }
}

/// 【职责说明】：定义检视闭环面板（`FeynmanInspectorPanel`）的功能分区标签，便于 iPad 窄侧栏或 iPhone 抽屉分屏导航。
/// 【设计模式】：枚举路由键。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)。
public enum InspectorSectionTab: String, CaseIterable, Identifiable, Sendable, Hashable {
    /// 全部模块垂直总览。
    case all
    /// 三眼雷达指标、可读性标尺与因果检查点。
    case diagnostic
    /// Ethan Mollick 苏格拉底 T0–T3 对话教练与比喻实验室。
    case coaching
    /// 极端境界反例训练、原典摘录与多格式导出。
    case boundaryAndExport

    public var id: String { rawValue }

    /// 地道日语分区标签名。
    public var japaneseTitle: String {
        switch self {
        case .all: return "すべて"
        case .diagnostic: return "診断"
        case .coaching: return "対話"
        case .boundaryAndExport: return "境界"
        }
    }

    /// 分区图标。
    public var symbolName: String {
        switch self {
        case .all: return "square.grid.2x2"
        case .diagnostic: return "gauge.with.dots.needle.33percent"
        case .coaching: return "bubble.left.and.text.bubble.right"
        case .boundaryAndExport: return "shield.lefthalf.filled"
        }
    }
}

/// 【职责说明】：定义「推敲Diff・比較」页签中可供自由配对比较的文稿版本源。
/// 【设计模式】：代数数据类型 (Tagged Union Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)与 `Sendable` 值不可变规范。
public enum RevisionSourceSlot: Identifiable, Hashable, Sendable {
    /// 自动匹配最早一版初稿（若无修订历史则生成基准引导提示文本）。
    case earliestDraft
    /// 当前编辑器中的实时工作草稿。
    case currentDraft
    /// 系统提供的模范平易解说稿（`modelPlainDraft`）。
    case modelPlainDraft
    /// 指定历史修订快照。
    case savedRevision(DraftRevision)

    public var id: String {
        switch self {
        case .earliestDraft: return "earliest"
        case .currentDraft: return "current"
        case .modelPlainDraft: return "model"
        case .savedRevision(let rev): return "rev_\(rev.id.uuidString)"
        }
    }

    /// 供选择胶囊与对比标题使用的地道日语名称。
    public var japaneseLabel: String {
        switch self {
        case .earliestDraft: return "自分の初稿"
        case .currentDraft: return "現在の推敲稿"
        case .modelPlainDraft: return "お手本平易解説"
        case .savedRevision(let rev): return "v\(rev.versionNumber) 保存版"
        }
    }

    /// 提取该槽位对应的完整文本及元信息描述。
    ///
    /// 【业务意图】：屏蔽修订数组为空或模型范文为空时的边界情况，确保比较引擎永不面对空白崩溃。
    /// 【边界条件】：当 `earliestDraft` 无保存修订时，按顺序回退到当前草稿；`modelPlainDraft` 为空时返回学科平易引导文。
    /// 【副作用说明】：纯函数无副作用。
    public func resolveText(for concept: ConceptUnit, liveDraft: String) -> (title: String, text: String, badge: String) {
        switch self {
        case .earliestDraft:
            if let firstRev = concept.revisions.sorted(by: { $0.versionNumber < $1.versionNumber }).first {
                return (
                    "v\(firstRev.versionNumber) 初稿（\(JapaneseFormatters.shortMonthDay(firstRev.createdAt))）",
                    firstRev.content,
                    "専門語 \(firstRev.jargonCount)個"
                )
            }
            return (
                "初稿ベースライン",
                concept.coreThesis.isEmpty ? liveDraft : concept.coreThesis,
                "初期メモ"
            )
        case .currentDraft:
            let effective = liveDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? concept.markdownDraft
                : liveDraft
            return ("現在の推敲稿（編集中）", effective, "最新")
        case .modelPlainDraft:
            let model = concept.modelPlainDraft.trimmingCharacters(in: .whitespacesAndNewlines)
            if !model.isEmpty {
                return ("お手本平易解説（L3到達モデル）", model, "模範モデル")
            }
            let fallback = "### \(concept.title)の平易な説明ガイド\n\n\(concept.coreThesis)\n\nただし、\(concept.boundaryCounterexample.isEmpty ? "前提条件が崩れた場合は成り立ちません。" : concept.boundaryCounterexample)"
            return ("構成モデルガイド", fallback, "標準構成")
        case .savedRevision(let rev):
            return (
                "v\(rev.versionNumber) 保存版（\(JapaneseFormatters.shortMonthDay(rev.createdAt))）",
                rev.content,
                "平易さ \(Int(rev.readabilityScore.rounded()))点"
            )
        }
    }
}

/// 【职责说明】：描述日语文本行内一级或二级 Diff 差异的单个语义片段。
/// 【设计模式】：不可变值对象 (Diff Segment DTO)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct JapaneseDiffInlineSpan: Identifiable, Hashable, Sendable {
    /// 【职责说明】：行内字符级差异片段所属的增删改语义类型。
    /// 【设计模式】：类型化差分枚举。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public enum Kind: Sendable, Hashable {
        case unchanged
        case removed
        case added
    }

    public let id: Int
    public let kind: Kind
    public let text: String

    /// 初始化行内字符差异片段。
    ///
    /// 【业务意图】：标记单行修改中哪些词句保持未变、哪些被删改替换、哪些为新补充内容。
    /// 【边界条件】：`text` 不应包含多行换行；索引 `id` 在所属行内唯一。
    /// 【副作用说明】：纯构造器无副作用。
    public init(id: Int, kind: Kind, text: String) {
        self.id = id
        self.kind = kind
        self.text = text
    }
}

/// 【职责说明】：描述日语文本在句子/段落级别对齐后的单条差异操作行。
/// 【设计模式】：不可变差分实体 (Diff Operation Row)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约。
public struct JapaneseDiffOperation: Identifiable, Hashable, Sendable {
    /// 【职责说明】：句子级差异对齐行的变更类型枚举（未修改・删除・新增・部分改写）。
    /// 【设计模式】：类型化差分枚举。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public enum OperationKind: Sendable, Hashable {
        /// 原封不动保留的语句。
        case unchanged
        /// 在新版中已被删除的旧句。
        case deleted
        /// 在新版中新追加的句子。
        case inserted
        /// 在同一位置进行了局部分词改写（内部携带二级行内差异片段）。
        case modified
    }

    public let id: Int
    public let kind: OperationKind
    public let oldSentence: String
    public let newSentence: String
    public let inlineSpans: [JapaneseDiffInlineSpan]

    /// 初始化句子级 Diff 操作条目。
    ///
    /// 【业务意图】：将初稿与推敲稿之间的改写、去术语替换与新加连接句结构化呈现。
    /// 【边界条件】：仅 `.modified` 类型包含非空 `inlineSpans`；其他类型按整句高亮渲染。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        id: Int,
        kind: OperationKind,
        oldSentence: String,
        newSentence: String,
        inlineSpans: [JapaneseDiffInlineSpan] = []
    ) {
        self.id = id
        self.kind = kind
        self.oldSentence = oldSentence
        self.newSentence = newSentence
        self.inlineSpans = inlineSpans
    }
}

/// 【职责说明】：完整日语文档 Diff 分析结果包（包含操作流与定量变化统计）。
/// 【设计模式】：聚合值对象 (Diff Report Aggregate)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct JapaneseDiffDocumentReport: Sendable, Hashable {
    public let operations: [JapaneseDiffOperation]
    public let unchangedSentenceCount: Int
    public let modifiedSentenceCount: Int
    public let insertedSentenceCount: Int
    public let deletedSentenceCount: Int
    public let addedCharacterCount: Int
    public let removedCharacterCount: Int

    /// 判断两版文本在分句层级上是否完全相同。
    public var isIdentical: Bool {
        modifiedSentenceCount == 0 && insertedSentenceCount == 0 && deletedSentenceCount == 0
    }

    /// 构造日语文本 Diff 分析汇总结果。
    ///
    /// 【业务意图】：同步提供可视化逐句差分列表与顶部增量胶囊所需的汇总计数。
    /// 【边界条件】：所有计数非负钳制。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        operations: [JapaneseDiffOperation],
        unchangedSentenceCount: Int,
        modifiedSentenceCount: Int,
        insertedSentenceCount: Int,
        deletedSentenceCount: Int,
        addedCharacterCount: Int,
        removedCharacterCount: Int
    ) {
        self.operations = operations
        self.unchangedSentenceCount = max(0, unchangedSentenceCount)
        self.modifiedSentenceCount = max(0, modifiedSentenceCount)
        self.insertedSentenceCount = max(0, insertedSentenceCount)
        self.deletedSentenceCount = max(0, deletedSentenceCount)
        self.addedCharacterCount = max(0, addedCharacterCount)
        self.removedCharacterCount = max(0, removedCharacterCount)
    }
}

/// 【职责说明】：专为日语段落与句子结构设计的两阶段（句子级 + 行内词素级）Myers/LCS 差分计算引擎。
/// 【设计模式】：无状态算法引擎 (Stateless Diff Engine)。
/// 【设计原则】：遵循单一职责原则(SRP)与纯函数并发安全规范，避免巨型文本 O(N^2) 卡顿。
public enum JapaneseDiffEngine {
    /// 计算旧稿与新稿之间的两阶段语义 Diff 报告。
    ///
    /// 【业务意图】：先按日语自然分句对齐段落结构，再对成对修改的句子计算词字符级精确增删高亮。
    /// 【边界条件】：
    /// 1. 任意文本为空时直接返回纯新增或纯删除操作，不产生空单元格；
    /// 2. 对超长输入（超过 220 句）安全限流回退分段对齐，确保主线程 120Hz 零卡顿。
    /// 【副作用说明】：纯函数无副作用。
    public static func computeDiff(older: String, newer: String) -> JapaneseDiffDocumentReport {
        let oldUnits = segmentIntoLogicalUnits(older)
        let newUnits = segmentIntoLogicalUnits(newer)

        if oldUnits.isEmpty && newUnits.isEmpty {
            return JapaneseDiffDocumentReport(
                operations: [],
                unchangedSentenceCount: 0,
                modifiedSentenceCount: 0,
                insertedSentenceCount: 0,
                deletedSentenceCount: 0,
                addedCharacterCount: 0,
                removedCharacterCount: 0
            )
        }

        // 限制动态规划矩阵上限防止极端长文引发帧率抖动
        let rawOps: [(kind: JapaneseDiffInlineSpan.Kind, text: String)]
        if oldUnits.count * newUnits.count <= 48_400 {
            rawOps = computeLCSOperations(oldItems: oldUnits, newItems: newUnits)
        } else {
            rawOps = computeLinearFallbackOperations(oldItems: oldUnits, newItems: newUnits)
        }

        // 合并连续的 removed + added 为可视化的 modified 句对比组，便于行内高亮词句替换
        var mergedOps: [JapaneseDiffOperation] = []
        var cursor = 0
        var nextId = 0
        var unchangedCount = 0
        var modifiedCount = 0
        var insertedCount = 0
        var deletedCount = 0
        var addedChars = 0
        var removedChars = 0

        while cursor < rawOps.count {
            let current = rawOps[cursor]
            if current.kind == .unchanged {
                mergedOps.append(JapaneseDiffOperation(
                    id: nextId,
                    kind: .unchanged,
                    oldSentence: current.text,
                    newSentence: current.text
                ))
                nextId += 1
                unchangedCount += 1
                cursor += 1
                continue
            }

            var removedBatch: [String] = []
            var addedBatch: [String] = []
            while cursor < rawOps.count && rawOps[cursor].kind != .unchanged {
                if rawOps[cursor].kind == .removed {
                    removedBatch.append(rawOps[cursor].text)
                } else {
                    addedBatch.append(rawOps[cursor].text)
                }
                cursor += 1
            }

            let pairCount = min(removedBatch.count, addedBatch.count)
            for idx in 0..<pairCount {
                let oldLine = removedBatch[idx]
                let newLine = addedBatch[idx]
                if similarityRatio(oldLine, newLine) >= 0.16 {
                    let inline = computeInlineCharDiff(older: oldLine, newer: newLine)
                    mergedOps.append(JapaneseDiffOperation(
                        id: nextId,
                        kind: .modified,
                        oldSentence: oldLine,
                        newSentence: newLine,
                        inlineSpans: inline
                    ))
                    nextId += 1
                    modifiedCount += 1
                    for span in inline {
                        if span.kind == .added { addedChars += span.text.count }
                        if span.kind == .removed { removedChars += span.text.count }
                    }
                } else {
                    mergedOps.append(JapaneseDiffOperation(
                        id: nextId,
                        kind: .deleted,
                        oldSentence: oldLine,
                        newSentence: ""
                    ))
                    nextId += 1
                    deletedCount += 1
                    removedChars += oldLine.count

                    mergedOps.append(JapaneseDiffOperation(
                        id: nextId,
                        kind: .inserted,
                        oldSentence: "",
                        newSentence: newLine
                    ))
                    nextId += 1
                    insertedCount += 1
                    addedChars += newLine.count
                }
            }

            if removedBatch.count > pairCount {
                for idx in pairCount..<removedBatch.count {
                    let rem = removedBatch[idx]
                    mergedOps.append(JapaneseDiffOperation(
                        id: nextId,
                        kind: .deleted,
                        oldSentence: rem,
                        newSentence: ""
                    ))
                    nextId += 1
                    deletedCount += 1
                    removedChars += rem.count
                }
            }

            if addedBatch.count > pairCount {
                for idx in pairCount..<addedBatch.count {
                    let add = addedBatch[idx]
                    mergedOps.append(JapaneseDiffOperation(
                        id: nextId,
                        kind: .inserted,
                        oldSentence: "",
                        newSentence: add
                    ))
                    nextId += 1
                    insertedCount += 1
                    addedChars += add.count
                }
            }
        }

        return JapaneseDiffDocumentReport(
            operations: mergedOps,
            unchangedSentenceCount: unchangedCount,
            modifiedSentenceCount: modifiedCount,
            insertedSentenceCount: insertedCount,
            deletedSentenceCount: deletedCount,
            addedCharacterCount: addedChars,
            removedCharacterCount: removedChars
        )
    }

    /// 将日语 Markdown 文稿切分为自然逻辑分句/标题块以便精准对比。
    ///
    /// 【业务意图】：把多段文字按换行和句末标点（`。`、`！`、`？`）拆成适度粒度的句子单元。
    /// 【边界条件】：过滤纯空行；保留标题标记以便在对比面板呈现章节层次。
    /// 【副作用说明】：纯函数无副作用。
    public static func segmentIntoLogicalUnits(_ text: String) -> [String] {
        let normalized = text.replacingOccurrences(of: "\r\n", with: "\n")
        let lines = normalized.components(separatedBy: "\n")
        var units: [String] = []
        let delimiters: Set<Character> = ["。", "！", "？", "!", "?"]

        for rawLine in lines {
            let trimmed = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }

            // 标题或引用行整行作为一个语义单元，不做句中拆分
            if trimmed.hasPrefix("#") || trimmed.hasPrefix(">") {
                units.append(trimmed)
                continue
            }

            var current = ""
            for ch in trimmed {
                current.append(ch)
                if delimiters.contains(ch) {
                    let piece = current.trimmingCharacters(in: .whitespaces)
                    if !piece.isEmpty {
                        units.append(piece)
                    }
                    current.removeAll(keepingCapacity: true)
                }
            }
            let tail = current.trimmingCharacters(in: .whitespaces)
            if !tail.isEmpty {
                units.append(tail)
            }
        }
        return units
    }

    /// 计算单个修改句子内部的字符/日语词素级行内差异（将连续同类型操作归并成可读块）。
    ///
    /// 【业务意图】：在对比卡片中实现高亮显示被替代的汉字术语与新加入的平易解释。
    /// 【边界条件】：单句超长（> 240 字符）时改用首尾公共前后缀收缩，保障实时响应性能。
    /// 【副作用说明】：纯函数无副作用。
    public static func computeInlineCharDiff(older: String, newer: String) -> [JapaneseDiffInlineSpan] {
        let oldChars = Array(older).map { String($0) }
        let newChars = Array(newer).map { String($0) }

        let rawOps: [(kind: JapaneseDiffInlineSpan.Kind, text: String)]
        if oldChars.count * newChars.count <= 57_600 {
            rawOps = computeLCSOperations(oldItems: oldChars, newItems: newChars)
        } else {
            rawOps = computePrefixSuffixFallback(oldChars: oldChars, newChars: newChars)
        }

        // 合并相邻同种操作形成平滑词块
        var grouped: [JapaneseDiffInlineSpan] = []
        var idCounter = 0
        for item in rawOps {
            if let last = grouped.last, last.kind == item.kind {
                grouped[grouped.count - 1] = JapaneseDiffInlineSpan(
                    id: last.id,
                    kind: last.kind,
                    text: last.text + item.text
                )
            } else {
                grouped.append(JapaneseDiffInlineSpan(
                    id: idCounter,
                    kind: item.kind,
                    text: item.text
                ))
                idCounter += 1
            }
        }
        return grouped
    }

    private static func computeLCSOperations(
        oldItems: [String],
        newItems: [String]
    ) -> [(kind: JapaneseDiffInlineSpan.Kind, text: String)] {
        let m = oldItems.count
        let n = newItems.count
        var dp = Array(repeating: Array(repeating: 0, count: n + 1), count: m + 1)

        if m > 0 && n > 0 {
            for i in stride(from: m - 1, through: 0, by: -1) {
                for j in stride(from: n - 1, through: 0, by: -1) {
                    if oldItems[i] == newItems[j] {
                        dp[i][j] = dp[i + 1][j + 1] + 1
                    } else {
                        dp[i][j] = max(dp[i + 1][j], dp[i][j + 1])
                    }
                }
            }
        }

        var ops: [(kind: JapaneseDiffInlineSpan.Kind, text: String)] = []
        var i = 0
        var j = 0
        while i < m && j < n {
            if oldItems[i] == newItems[j] {
                ops.append((.unchanged, oldItems[i]))
                i += 1
                j += 1
            } else if dp[i + 1][j] >= dp[i][j + 1] {
                ops.append((.removed, oldItems[i]))
                i += 1
            } else {
                ops.append((.added, newItems[j]))
                j += 1
            }
        }
        while i < m {
            ops.append((.removed, oldItems[i]))
            i += 1
        }
        while j < n {
            ops.append((.added, newItems[j]))
            j += 1
        }
        return ops
    }

    private static func computeLinearFallbackOperations(
        oldItems: [String],
        newItems: [String]
    ) -> [(kind: JapaneseDiffInlineSpan.Kind, text: String)] {
        let oldSet = Set(oldItems)
        let newSet = Set(newItems)
        var ops: [(kind: JapaneseDiffInlineSpan.Kind, text: String)] = []
        for item in oldItems {
            ops.append((newSet.contains(item) ? .unchanged : .removed, item))
        }
        for item in newItems where !oldSet.contains(item) {
            ops.append((.added, item))
        }
        return ops
    }

    private static func computePrefixSuffixFallback(
        oldChars: [String],
        newChars: [String]
    ) -> [(kind: JapaneseDiffInlineSpan.Kind, text: String)] {
        var prefix = 0
        while prefix < oldChars.count && prefix < newChars.count && oldChars[prefix] == newChars[prefix] {
            prefix += 1
        }
        var suffix = 0
        while suffix < (oldChars.count - prefix) && suffix < (newChars.count - prefix) {
            let oldIdx = oldChars.count - 1 - suffix
            let newIdx = newChars.count - 1 - suffix
            if oldChars[oldIdx] == newChars[newIdx] {
                suffix += 1
            } else {
                break
            }
        }

        var ops: [(kind: JapaneseDiffInlineSpan.Kind, text: String)] = []
        if prefix > 0 {
            ops.append((.unchanged, oldChars[0..<prefix].joined()))
        }
        if prefix < oldChars.count - suffix {
            ops.append((.removed, oldChars[prefix..<(oldChars.count - suffix)].joined()))
        }
        if prefix < newChars.count - suffix {
            ops.append((.added, newChars[prefix..<(newChars.count - suffix)].joined()))
        }
        if suffix > 0 {
            ops.append((.unchanged, oldChars[(oldChars.count - suffix)...].joined()))
        }
        return ops
    }

    private static func similarityRatio(_ a: String, _ b: String) -> Double {
        let aSet = Set(a)
        let bSet = Set(b)
        let unionCount = aSet.union(bSet).count
        guard unionCount > 0 else { return 0.0 }
        let intersectCount = aSet.intersection(bSet).count
        return Double(intersectCount) / Double(unionCount)
    }
}

/// 【职责说明】：Bear 风格写作工具条快捷插入动作枚举（支持ルビ、双向概念链接、结构块与因果脚手架模板）。
/// 【设计模式】：命令描述枚举 (Command Specifier)。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public enum MarkdownQuickInsertAction: String, CaseIterable, Identifiable, Sendable {
    case rubyAnnotation
    case conceptLink
    case boldEmphasis
    case bulletItem
    case pointCallout
    case boundaryCallout
    case causalScaffold
    case analogyScaffold

    public var id: String { rawValue }

    /// 工具栏按钮显示标签（极简日语）。
    public var buttonTitle: String {
        switch self {
        case .rubyAnnotation: return "ルビ"
        case .conceptLink: return "リンク"
        case .boldEmphasis: return "太字"
        case .bulletItem: return "箇条書"
        case .pointCallout: return "要点"
        case .boundaryCallout: return "境界"
        case .causalScaffold: return "なぜ"
        case .analogyScaffold: return "たとえ"
        }
    }

    /// SF Symbols 图标名。
    public var symbolName: String {
        switch self {
        case .rubyAnnotation: return "character.book.closed"
        case .conceptLink: return "link"
        case .boldEmphasis: return "bold"
        case .bulletItem: return "list.bullet"
        case .pointCallout: return "pin"
        case .boundaryCallout: return "exclamationmark.triangle"
        case .causalScaffold: return "arrow.triangle.branch"
        case .analogyScaffold: return "lightbulb"
        }
    }

    /// 工具栏辅助无障碍标签。
    public var accessibilityLabel: String {
        switch self {
        case .rubyAnnotation: return "漢字のふりがなルビを挿入"
        case .conceptLink: return "概念同士の双方向リンクを挿入"
        case .boldEmphasis: return "選択文字を太字で強調"
        case .bulletItem: return "箇条書き行を挿入"
        case .pointCallout: return "要点メモ枠を挿入"
        case .boundaryCallout: return "例外・境界メモ枠を挿入"
        case .causalScaffold: return "因果の接続フレーズを挿入"
        case .analogyScaffold: return "日常比喩のフレーズを挿入"
        }
    }
}

/// 【职责说明】：根据现有文本与选区位置计算精准 Markdown 插入与新光标偏移的纯函数变换器。
/// 【设计模式】：无状态文本转换策略 (Stateless Transformation)。
/// 【设计原则】：遵循单一职责原则(SRP)与防御性边界处理（UTF-16 越界保护）。
public enum MarkdownInsertionTransform {
    /// 对给定文本与 UTF-16 选区执行指定快捷插入动作并返回更新后文本及推荐选区范围。
    ///
    /// 【业务意图】：
    /// - 选中汉字如「輻輳」再点击 `《ルビ》` 时，自动生成 `輻輳《ふりがな》` 并选中内部假名占位以便直接覆盖输入；
    /// - 点击 `[[リンク]]` 无选中时生成 `[[概念名]]` 并配合概念弹窗联想；
    /// - 行首型动作自动确保前后换行呼吸感。
    /// 【边界条件】：所有 `NSRange` 位置严格钳制在 `[0, nsText.length]` 范围内，绝不抛出越界异常。
    /// 【副作用说明】：纯函数无副作用。
    public static func apply(
        _ action: MarkdownQuickInsertAction,
        to source: String,
        selectedUTF16Range: NSRange
    ) -> (updatedText: String, newSelection: NSRange) {
        let nsSource = source as NSString
        let totalLen = nsSource.length
        let loc = min(totalLen, max(0, selectedUTF16Range.location))
        let len = min(totalLen - loc, max(0, selectedUTF16Range.length))
        let safeRange = NSRange(location: loc, length: len)
        let selectedText = len > 0 ? nsSource.substring(with: safeRange) : ""

        let prefixBreak = (loc > 0 && !nsSource.substring(with: NSRange(location: loc - 1, length: 1)).hasSuffix("\n"))
            ? "\n"
            : ""

        let inserted: String
        let newCursorLocation: Int
        let newCursorLength: Int

        switch action {
        case .rubyAnnotation:
            if !selectedText.isEmpty {
                let rubyPlaceholder = "よみ"
                inserted = "\(selectedText)《\(rubyPlaceholder)》"
                newCursorLocation = loc + (selectedText as NSString).length + 1
                newCursorLength = (rubyPlaceholder as NSString).length
            } else {
                let sampleBase = "漢字"
                let sampleReading = "かんじ"
                inserted = "\(sampleBase)《\(sampleReading)》"
                newCursorLocation = loc + (sampleBase as NSString).length + 1
                newCursorLength = (sampleReading as NSString).length
            }

        case .conceptLink:
            if !selectedText.isEmpty {
                inserted = "[[\(selectedText)]]"
                newCursorLocation = loc + (inserted as NSString).length
                newCursorLength = 0
            } else {
                let placeholder = "関連概念"
                inserted = "[[\(placeholder)]]"
                newCursorLocation = loc + 2
                newCursorLength = (placeholder as NSString).length
            }

        case .boldEmphasis:
            if !selectedText.isEmpty {
                inserted = "**\(selectedText)**"
                newCursorLocation = loc + (inserted as NSString).length
                newCursorLength = 0
            } else {
                let placeholder = "重要なポイント"
                inserted = "**\(placeholder)**"
                newCursorLocation = loc + 2
                newCursorLength = (placeholder as NSString).length
            }

        case .bulletItem:
            inserted = "\(prefixBreak)- "
            newCursorLocation = loc + (inserted as NSString).length
            newCursorLength = 0

        case .pointCallout:
            let body = selectedText.isEmpty ? "この仕組みが防いでいる本質的な問題は、〇〇です。" : selectedText
            inserted = "\(prefixBreak)> [!POINT] 核心の要点\n> \(body)\n"
            newCursorLocation = loc + (inserted as NSString).length
            newCursorLength = 0

        case .boundaryCallout:
            let body = selectedText.isEmpty ? "ただし、〇〇という極端条件では成り立ちません。" : selectedText
            inserted = "\(prefixBreak)> [!BOUNDARY] 壊れる境界・例外\n> \(body)\n"
            newCursorLocation = loc + (inserted as NSString).length
            newCursorLength = 0

        case .causalScaffold:
            let template = "なぜなら、〇〇が引き金となって次の変化が起きるためです。"
            inserted = selectedText.isEmpty ? template : "\(selectedText)（なぜなら、〇〇のためです。）"
            newCursorLocation = loc + (inserted as NSString).length
            newCursorLength = 0

        case .analogyScaffold:
            let template = "たとえば身近な〇〇に置き換えると、〇〇と同じ役割を果たしています。"
            inserted = selectedText.isEmpty ? template : "\(selectedText)\n\(template)"
            newCursorLocation = loc + (inserted as NSString).length
            newCursorLength = 0
        }

        let updated = nsSource.replacingCharacters(in: safeRange, with: inserted)
        return (updated, NSRange(location: newCursorLocation, length: newCursorLength))
    }

    /// 在光标位置直接插入指向某个具体概念的双向链接 `[[概念タイトル]]`。
    ///
    /// 【业务意图】：配合编辑器概念补全浮层，点击任意现有概念卡立即写入规范的双链标记。
    /// 【边界条件】：自动钳制光标范围，避免替换越界。
    /// 【副作用说明】：纯函数无副作用。
    public static func insertConceptLink(
        targetTitle: String,
        into source: String,
        at selectedUTF16Range: NSRange
    ) -> (updatedText: String, newSelection: NSRange) {
        let nsSource = source as NSString
        let totalLen = nsSource.length
        let loc = min(totalLen, max(0, selectedUTF16Range.location))
        let len = min(totalLen - loc, max(0, selectedUTF16Range.length))
        let safeRange = NSRange(location: loc, length: len)
        let cleanTitle = targetTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let insertion = "[[\(cleanTitle)]]"
        let updated = nsSource.replacingCharacters(in: safeRange, with: insertion)
        return (updated, NSRange(location: loc + (insertion as NSString).length, length: 0))
    }
}

/// 【职责说明】：按六大日本专业学科提供的费曼引导脚手架短语库（边界反例模板、因果连结与口述开场模板）。
/// 【设计模式】：只读学科知识策略库 (Discipline Template Registry)。
/// 【设计原则】：遵循开闭原则(OCP)与 100% 地道日语体验规范。
public enum DisciplineScaffoldCatalog {
    /// 返回指定学科专属的极端条件/反例启发短语列表（供反例填报卡一键填入启发）。
    ///
    /// 【业务意图】：消除学习者面对「例外・反例を書いてみよう」时无从落笔的畏难感。
    /// 【边界条件】：覆盖全部 6 大学科，每项均不少于 3 条具体且地道的日语提示。
    /// 【副作用说明】：纯只读函数无副作用。
    public static func boundaryPromptChips(for discipline: StudyDiscipline) -> [String] {
        switch discipline {
        case .appliedIT:
            return [
                "ただし、通信回線が切れたりパケット損失が雑音由来である場合は誤判定が起きます。",
                "ただし、鍵の持ち主を保証する認証局（CA）自体が侵害されたときは防御が崩れます。",
                "ただし、アクセスが局所性を失ってメモリ容量を超えるとスラッシングが発生します。"
            ]
        case .civilAdminLaw:
            return [
                "ただし、第三者に悪意または重過失がある場合は取引安全より本人の保護が優先されます。",
                "ただし、相手方の権利義務に直接具体的な変動を与えない単なる行政指導には処分性が認められません。",
                "ただし、登記を備える前に取消しがなされた場合と取消後の第三者では対抗要件の扱いが逆転します。"
            ]
        case .accountingFinance:
            return [
                "ただし、帳簿上は黒字であっても売掛金の回収より先に支払期限が来れば資金ショート（黒字倒産）します。",
                "ただし、操業度が大きく変わって固定費の段階的増加（ステップコスト）が起きると損益分岐点は移動します。",
                "ただし、現金主義のままでは期間損益と設備投資の対応関係が歪みます。"
            ]
        case .nursingPathology:
            return [
                "ただし、慢性的な高炭酸ガス血症患者に高濃度酸素を急速投与すると呼吸抑制（CO2ナルコーシス）を招きます。",
                "ただし、血管透過性が極端に亢進した敗血症ショック初期は単純な水分負荷だけでは血圧が保てません。",
                "ただし、高齢者や腎機能低下例では代償反応そのものが遅れて非典型的な兆候を示します。"
            ]
        case .physicsStatistics:
            return [
                "ただし、試行同士が独立でなく強い裾野の重い分布（べき乗則）に従う場合は中心極限定理が収束しません。",
                "ただし、観測対象が光速に近づく極限やプランクスケールではニュートン力学の近似が破綻します。",
                "ただし、標本数が極小で事前分布の影響が強い領域では相関と因果の取り違えが致命的になります。"
            ]
        case .classicalJapaneseHistory:
            return [
                "ただし、戦乱や飢饉によって朝廷・幕府の軍事強制力が失われた地域では法令の実効性が崩れます。",
                "ただし、係り結びの強調表現であっても、逆接の接続助詞が直後に続くと文末の結びが流れる例外があります。",
                "ただし、貨幣経済の浸透度が低い遠隔地の荘園では年貢の代銭納がそのまま当てはまりません。"
            ]
        }
    }

    /// 返回 60 秒白纸口述练讲前可快速唤醒思路的四段节拍关键词启发标签。
    ///
    /// 【业务意图】：当用户开启「構成ガイド付」时，提供不剧透全文但提醒因果骨子的线索标签。
    /// 【边界条件】：按 `ElevatorPitchBeat` 四段严格返回对应线索数组。
    /// 【副作用说明】：纯函数无副作用。
    public static func pitchBeatCueKeywords(for beat: ElevatorPitchBeat, concept: ConceptUnit?) -> [String] {
        switch beat {
        case .coreInquiry:
            let titleCue = concept.map { "「\($0.title)」の目的" } ?? "解決する困りごと"
            return [titleCue, "一言でいうと", "なぜ必要か"]
        case .mechanismAndCausality:
            var items = ["なぜなら", "すると次に", "その結果"]
            if let cp = concept?.checkpoints.first {
                items.insert(cp.title, at: 0)
            }
            return Array(items.prefix(4))
        case .everydayAnalogy:
            if let analogy = concept?.analogies.first {
                return ["たとえば「\(analogy.sourceDomainThing)」", "同じ役割は何か"]
            }
            return ["たとえば身近な〇〇", "頭の中で映像化する"]
        case .exceptionAndBoundary:
            return ["ただし〇〇のとき", "崩れる限界", "例外条件"]
        }
    }
}
