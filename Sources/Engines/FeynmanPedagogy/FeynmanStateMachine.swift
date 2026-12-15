import Foundation

/// 【职责说明】：五阶段状态机守卫检验结果，说明当前能否跃迁至下一阶段及阻塞原因（全量地道日语）。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct StageGuardResult: Hashable, Sendable {
    public let isReadyToAdvance: Bool
    public let blockingReasons: [String]
    public let guidanceMessage: String
    public let recommendedNextStage: FeynmanStage
    public let canFastTrackToOral: Bool

    /// 构建阶段守卫检查结果对象。
    ///
    /// 【业务意图】：传达当前能否推进阶段、阻塞原因列表、日语引导建议及快速通道许可标志。
    /// 【边界条件】：允许进阶时 `blockingReasons` 应为空数组。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        isReadyToAdvance: Bool,
        blockingReasons: [String] = [],
        guidanceMessage: String,
        recommendedNextStage: FeynmanStage,
        canFastTrackToOral: Bool = false
    ) {
        self.isReadyToAdvance = isReadyToAdvance
        self.blockingReasons = blockingReasons
        self.guidanceMessage = guidanceMessage
        self.recommendedNextStage = recommendedNextStage
        self.canFastTrackToOral = canFastTrackToOral
    }
}

/// 【职责说明】：阶段内部具体待办核对项，便于 UI 渲染步骤条或诊断前引导清单。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct StageChecklistItem: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let isCompleted: Bool

    /// 构建单条阶段内检查清单项。
    ///
    /// 【业务意图】：在工作台步骤条展示当前阶段尚待完成的具体任务勾选状态。
    /// 【边界条件】：`id` 应在所属阶段内唯一。
    /// 【副作用说明】：纯构造器无副作用。
    public init(id: String, title: String, isCompleted: Bool) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
    }
}

/// 【职责说明】：执行一次状态跃迁尝试后的输出包，包含是否放行、新状态及更新后的概念聚合根。
/// 【设计模式】：命令执行结果值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FeynmanTransitionOutcome: Hashable, Sendable {
    public let didTransition: Bool
    public let previousStage: FeynmanStage
    public let newStage: FeynmanStage
    public let updatedConcept: ConceptUnit
    public let feedbackMessage: String

    /// 构建费曼阶段状态跃迁执行结果包。
    ///
    /// 【业务意图】：向视图模型同步是否跃迁成功、前后阶段枚举、更新后的 `ConceptUnit` 与日语状态反馈。
    /// 【边界条件】：被守卫拦截时 `didTransition` 为 `false` 且 `newStage == previousStage`。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        didTransition: Bool,
        previousStage: FeynmanStage,
        newStage: FeynmanStage,
        updatedConcept: ConceptUnit,
        feedbackMessage: String
    ) {
        self.didTransition = didTransition
        self.previousStage = previousStage
        self.newStage = newStage
        self.updatedConcept = updatedConcept
        self.feedbackMessage = feedbackMessage
    }
}

/// 【职责说明】：某个费曼阶段状态快照，聚合进度比例、守卫检验、合法目标及检查清单。
/// 【设计模式】：只读视图聚合值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FeynmanWorkflowSnapshot: Hashable, Sendable {
    public let currentStage: FeynmanStage
    public let progressFraction: Double
    public let guardResult: StageGuardResult
    public let allowedDestinations: [FeynmanStage]
    public let stageChecklist: [StageChecklistItem]
    public let isEligibleForL3OralSeal: Bool

    /// 构建费曼五阶段工作流实时快照。
    ///
    /// 【业务意图】：聚合当前阶段、进度占比、守卫检查、合法跃迁目的阶段列表及 L3 口述印章达标标志。
    /// 【边界条件】：`progressFraction` 取值保持在 `[0.0, 1.0]`。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        currentStage: FeynmanStage,
        progressFraction: Double,
        guardResult: StageGuardResult,
        allowedDestinations: [FeynmanStage],
        stageChecklist: [StageChecklistItem],
        isEligibleForL3OralSeal: Bool
    ) {
        self.currentStage = currentStage
        self.progressFraction = progressFraction
        self.guardResult = guardResult
        self.allowedDestinations = allowedDestinations
        self.stageChecklist = stageChecklist
        self.isEligibleForL3OralSeal = isEligibleForL3OralSeal
    }
}

/// 【职责说明】：费曼学习五阶段状态机各具体状态的抽象状态接口。
/// 【设计模式】：状态模式 (State Interface)。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)，消除巨型 `switch` 状态跃迁耦合。
public protocol IFeynmanStageState: Sendable {
    /// 当前状态所对应的领域阶段枚举。
    var stage: FeynmanStage { get }

    /// 检验当前概念与练习记录是否满足本阶段前进守卫条件。
    ///
    /// 【业务意图】：由各具体状态节点依据自身教学门槛决定是否放行推进及给出日语阻塞说明。
    /// 【边界条件】：最新诊断报告或对话记录为空时应保守给出明确缺口提示，不得崩溃。
    /// 【副作用说明】：纯函数无副作用。
    func evaluateGuard(
        concept: ConceptUnit,
        latestReport: GapDiagnosticReport?,
        dialogueTurns: [SocraticDialogueTurn]
    ) -> StageGuardResult

    /// 生成当前阶段的日语核对清单。
    ///
    /// 【业务意图】：为界面步骤引导区输出可读性强、勾选即时的日语微任务清单。
    /// 【边界条件】：清单项数量恒定且与对应状态门槛一致。
    /// 【副作用说明】：纯函数无副作用。
    func checklistItems(
        concept: ConceptUnit,
        latestReport: GapDiagnosticReport?,
        dialogueTurns: [SocraticDialogueTurn]
    ) -> [StageChecklistItem]

    /// 计算从当前阶段合法可跳转的阶段列表（包含向前回溯与合法推进）。
    ///
    /// 【业务意图】：约束界面导航栏可跳转目标，杜绝跳过前置步骤的虚假跃迁。
    /// 【边界条件】：向前回溯重修默认开放，向前推进仅在 `evaluateGuard` 放行时解锁。
    /// 【副作用说明】：纯函数无副作用。
    func allowedTransitions(
        concept: ConceptUnit,
        latestReport: GapDiagnosticReport?,
        dialogueTurns: [SocraticDialogueTurn]
    ) -> [FeynmanStage]
}

// MARK: - 具体五阶段状态实现

/// 【职责说明】：S1（原典抜粋）阶段状态实现：锚定教材原典高亮或核心问题意识。
/// 【设计模式】：状态模式具体状态 (Concrete State)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct S1SourceExcerptState: IFeynmanStageState {
    public let stage: FeynmanStage = .s1SourceExcerpt

    /// 初始化 S1（原典抜粋）具体状态处理器。
    ///
    /// 【业务意图】：创建负责检验原典摘录与问题意识锚定条件的状态实例。
    /// 【边界条件】：无内部状态依赖。
    /// 【副作用说明】：纯构造器无副作用。
    public init() {}

    /// 评估概念是否已完成原典摘录或核心命题锚定，决定能否进入 S2 素描执笔。
    ///
    /// 【业务意图】：防止学习者在未明确「该知识解决什么问题」前直接盲目写作。
    /// 【边界条件】：满足任一非空有效摘录（≥8字）或核心命题（≥10字）即放行。
    /// 【副作用说明】：纯函数无副作用。
    public func evaluateGuard(
        concept: ConceptUnit,
        latestReport: GapDiagnosticReport?,
        dialogueTurns: [SocraticDialogueTurn]
    ) -> StageGuardResult {
        let hasValidExcerpt = concept.excerpts.contains {
            $0.highlightedText.trimmingCharacters(in: .whitespacesAndNewlines).count >= 8
        }
        let hasCoreThesis = concept.coreThesis.trimmingCharacters(in: .whitespacesAndNewlines).count >= 10

        var blockers: [String] = []
        if !hasValidExcerpt && !hasCoreThesis {
            blockers.append("原典の抜粋（8文字以上）を登録するか、「結局なにを解決する知恵か」を10文字以上で記入してください。")
        }

        let ready = blockers.isEmpty
        return StageGuardResult(
            isReadyToAdvance: ready,
            blockingReasons: blockers,
            guidanceMessage: ready
                ? "問題の核が定まりました。次は専門用語を外して「素描執筆」へ進みましょう。"
                : blockers.joined(separator: " "),
            recommendedNextStage: .s2NaiveDraft,
            canFastTrackToOral: false
        )
    }

    /// 生成 S1 阶段的日语核对清单项。
    ///
    /// 【业务意图】：引导用户完成原典高亮与一句话问题意识锚定。
    /// 【边界条件】：摘录与命题各自独立计算完成状态。
    /// 【副作用说明】：纯函数无副作用。
    public func checklistItems(
        concept: ConceptUnit,
        latestReport: GapDiagnosticReport?,
        dialogueTurns: [SocraticDialogueTurn]
    ) -> [StageChecklistItem] {
        let hasExcerpt = concept.excerpts.contains { !$0.highlightedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        let hasThesis = concept.coreThesis.trimmingCharacters(in: .whitespacesAndNewlines).count >= 10
        return [
            StageChecklistItem(id: "s1_excerpt", title: "教科書・条文から核心の一節をハイライト", isCompleted: hasExcerpt),
            StageChecklistItem(id: "s1_thesis", title: "「何を解決する仕組みか」を1行で定義する", isCompleted: hasThesis)
        ]
    }

    /// 计算 S1 阶段当前允许跳转的目标阶段列表。
    ///
    /// 【业务意图】：仅在 S1 守卫通过时允许前进至 S2。
    /// 【边界条件】：未满足前置条件时返回空数组。
    /// 【副作用说明】：纯函数无副作用。
    public func allowedTransitions(
        concept: ConceptUnit,
        latestReport: GapDiagnosticReport?,
        dialogueTurns: [SocraticDialogueTurn]
    ) -> [FeynmanStage] {
        let guardResult = evaluateGuard(concept: concept, latestReport: latestReport, dialogueTurns: dialogueTurns)
        return guardResult.isReadyToAdvance ? [.s2NaiveDraft] : []
    }
}

/// 【职责说明】：S2（素描執筆）阶段状态实现：选定听众对象并用白话写出费曼初稿。
/// 【设计模式】：状态模式具体状态 (Concrete State)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct S2NaiveDraftState: IFeynmanStageState {
    public let stage: FeynmanStage = .s2NaiveDraft

    /// 初始化 S2（素描執筆）具体状态处理器。
    ///
    /// 【业务意图】：创建负责校验费曼白话初稿书写充分度的状态实例。
    /// 【边界条件】：无内部状态依赖。
    /// 【副作用说明】：纯构造器无副作用。
    public init() {}

    /// 评估概念草稿实质字数与句子完整度，决定能否提交三眼诊断。
    ///
    /// 【业务意图】：过滤空白、纯符号或寥寥数字的无效草稿，确保三眼扫描有足量上下文。
    /// 【边界条件】：实质内容字符 ≥ 25 且至少包含 1 个有效句子时放行。
    /// 【副作用说明】：纯函数无副作用。
    public func evaluateGuard(
        concept: ConceptUnit,
        latestReport: GapDiagnosticReport?,
        dialogueTurns: [SocraticDialogueTurn]
    ) -> StageGuardResult {
        let contentChars = JapaneseScriptClassifier.analyzeHistogram(in: concept.markdownDraft).contentCharacters
        let sentences = JapaneseScriptClassifier.segmentSentences(in: concept.markdownDraft)

        var blockers: [String] = []
        if contentChars < 25 {
            blockers.append("素描がまだ短すぎます（現在\(contentChars)文字・25文字以上で三眼診断を実行できます）。")
        }
        if sentences.isEmpty {
            blockers.append("少なくとも1文以上の説明を書き出してください。")
        }

        let ready = blockers.isEmpty
        return StageGuardResult(
            isReadyToAdvance: ready,
            blockingReasons: blockers,
            guidanceMessage: ready
                ? "「\(concept.targetAudience.audienceNoun)」向けの素描が揃いました。三眼診断で用語逃げ・因果断層を可視化しましょう。"
                : blockers.joined(separator: " "),
            recommendedNextStage: .s3TripleAudit,
            canFastTrackToOral: false
        )
    }

    /// 生成 S2 阶段的日语核对清单项。
    ///
    /// 【业务意图】：提示学习者完成白话素描正文并尝试补充失效边界反例。
    /// 【边界条件】：边界反例为推荐项，不阻塞三眼初诊入口。
    /// 【副作用说明】：纯函数无副作用。
    public func checklistItems(
        concept: ConceptUnit,
        latestReport: GapDiagnosticReport?,
        dialogueTurns: [SocraticDialogueTurn]
    ) -> [StageChecklistItem] {
        let contentChars = JapaneseScriptClassifier.analyzeHistogram(in: concept.markdownDraft).contentCharacters
        let hasCounter = concept.boundaryCounterexample.trimmingCharacters(in: .whitespacesAndNewlines).count >= 12
        return [
            StageChecklistItem(id: "s2_draft_len", title: "専門語を避けて自分の言葉で素描を書く（25字以上）", isCompleted: contentChars >= 25),
            StageChecklistItem(id: "s2_boundary", title: "壊れる条件・例外（境界反例）を添える", isCompleted: hasCounter)
        ]
    }

    /// 计算 S2 阶段当前允许跳转的目标阶段列表。
    ///
    /// 【业务意图】：始终允许退回 S1 修改原典锚定，草稿达标时解锁推进至 S3。
    /// 【边界条件】：未满足 25 实质字数前仅包含 `.s1SourceExcerpt`。
    /// 【副作用说明】：纯函数无副作用。
    public func allowedTransitions(
        concept: ConceptUnit,
        latestReport: GapDiagnosticReport?,
        dialogueTurns: [SocraticDialogueTurn]
    ) -> [FeynmanStage] {
        var destinations: [FeynmanStage] = [.s1SourceExcerpt]
        if evaluateGuard(concept: concept, latestReport: latestReport, dialogueTurns: dialogueTurns).isReadyToAdvance {
            destinations.append(.s3TripleAudit)
        }
        return destinations
    }
}

/// 【职责说明】：S3（三眼診断）阶段状态实现：必须完成至少一次三眼扫描，并根据诊断等级分流至对话补完或快速通向口述。
/// 【设计模式】：状态模式具体状态 (Concrete State)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct S3TripleAuditState: IFeynmanStageState {
    public let stage: FeynmanStage = .s3TripleAudit

    /// 初始化 S3（三眼診断）具体状态处理器。
    ///
    /// 【业务意图】：创建负责检验三眼审查执行状态及分流至对话修补或口述快速通道的状态实例。
    /// 【边界条件】：无内部状态依赖。
    /// 【副作用说明】：纯构造器无副作用。
    public init() {}

    /// 评估概念是否已获得有效的三眼诊断报告，并判定是否满足直接进入 S5 口述的快速通道条件。
    ///
    /// 【业务意图】：未完成三眼诊断前阻止前进；当达到 L2 且无严重漏洞（severity >= 3）时开放直通 S5 的快捷路径。
    /// 【边界条件】：优先读取入参 `latestReport`，缺省时回落至 `concept.lastReport`。
    /// 【副作用说明】：纯函数无副作用。
    public func evaluateGuard(
        concept: ConceptUnit,
        latestReport: GapDiagnosticReport?,
        dialogueTurns: [SocraticDialogueTurn]
    ) -> StageGuardResult {
        let report = latestReport ?? concept.lastReport
        guard let report else {
            return StageGuardResult(
                isReadyToAdvance: false,
                blockingReasons: ["まず「三眼診断」を実行して、用語逃げ・因果断層・境界脆弱をチェックしてください。"],
                guidanceMessage: "素描に対する三眼診断がまだ未実施です。",
                recommendedNextStage: .s3TripleAudit,
                canFastTrackToOral: false
            )
        }

        let hasSevereGap = report.gaps.contains { $0.severity >= 3 }
        let canFastTrack = report.recommendedMastery >= .l2CausalClosure && !hasSevereGap

        let msg: String
        if report.recommendedMastery >= .l3TransferMastery {
            msg = "三眼すべてが L3 基準に達しました。対話でさらに比喩を磨くか、そのまま「口述定着」へ進めます。"
        } else if canFastTrack {
            msg = "因果は閉環しています（L2達成）。対話補完で境界と比喩を深めることも、60秒口述へ進むことも可能です。"
        } else {
            msg = "三眼診断で見つかった\(report.gaps.count)件の穴を「対話補完」で1つずつ塞ぎましょう。"
        }

        return StageGuardResult(
            isReadyToAdvance: true,
            blockingReasons: [],
            guidanceMessage: msg,
            recommendedNextStage: canFastTrack ? .s5OralRetention : .s4SocraticRepair,
            canFastTrackToOral: canFastTrack
        )
    }

    /// 生成 S3 阶段的日语核对清单项。
    ///
    /// 【业务意图】：直观展示三眼诊断执行状态及是否已跨越 L2 因果闭环基准线。
    /// 【边界条件】：无报告时所有完成项均为 `false`。
    /// 【副作用说明】：纯函数无副作用。
    public func checklistItems(
        concept: ConceptUnit,
        latestReport: GapDiagnosticReport?,
        dialogueTurns: [SocraticDialogueTurn]
    ) -> [StageChecklistItem] {
        let report = latestReport ?? concept.lastReport
        return [
            StageChecklistItem(id: "s3_ran", title: "三眼診断による評価を完了する", isCompleted: report != nil),
            StageChecklistItem(
                id: "s3_l2",
                title: "因果閉環ライン（L2以上）に到達する",
                isCompleted: (report?.recommendedMastery ?? .l0Unstarted) >= .l2CausalClosure
            )
        ]
    }

    /// 计算 S3 阶段当前允许跳转的目标阶段列表。
    ///
    /// 【业务意图】：支持回退至 S1/S2 修改文稿，完成诊断后解锁 S4，达到 L2 无重度阻塞时额外解锁 S5 快速通道。
    /// 【边界条件】：未执行诊断前仅可向前回溯。
    /// 【副作用说明】：纯函数无副作用。
    public func allowedTransitions(
        concept: ConceptUnit,
        latestReport: GapDiagnosticReport?,
        dialogueTurns: [SocraticDialogueTurn]
    ) -> [FeynmanStage] {
        var destinations: [FeynmanStage] = [.s1SourceExcerpt, .s2NaiveDraft]
        let guardResult = evaluateGuard(concept: concept, latestReport: latestReport, dialogueTurns: dialogueTurns)
        if guardResult.isReadyToAdvance {
            destinations.append(.s4SocraticRepair)
            if guardResult.canFastTrackToOral {
                destinations.append(.s5OralRetention)
            }
        }
        return destinations
    }
}

/// 【职责说明】：S4（対話補完）阶段状态实现：通过 T0-T3 苏格拉底单步追问或比喻卡修补认知漏洞，通往口述定着。
/// 【设计模式】：状态模式具体状态 (Concrete State)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct S4SocraticRepairState: IFeynmanStageState {
    public let stage: FeynmanStage = .s4SocraticRepair

    /// 初始化 S4（対話補完）具体状态处理器。
    ///
    /// 【业务意图】：创建负责检验苏格拉底对话补全与比喻卡共鸣达标条件的状态实例。
    /// 【边界条件】：无内部状态依赖。
    /// 【副作用说明】：纯构造器无副作用。
    public init() {}

    /// 评估概念是否已完成实质性的苏格拉底追问交互、高质量比喻构建或 L2 达标，决定能否进入 S5 口述。
    ///
    /// 【业务意图】：确保薄弱点确实通过思考回答或比喻建模得到了加固，而非空转过关。
    /// 【边界条件】：满足 L2 掌握度、至少一次非单纯求助的实质对话、或共鸣度 ≥ 0.45 的比喻卡之一即可放行。
    /// 【副作用说明】：纯函数无副作用。
    public func evaluateGuard(
        concept: ConceptUnit,
        latestReport: GapDiagnosticReport?,
        dialogueTurns: [SocraticDialogueTurn]
    ) -> StageGuardResult {
        let report = latestReport ?? concept.lastReport
        let hasL2Mastery = (report?.recommendedMastery ?? concept.masteryLevel) >= .l2CausalClosure
        let hasSubstantiveDialogue = dialogueTurns.contains { turn in
            !turn.userResponse.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                (turn.resolvedMasteryDelta > 0 || !turn.didRequestInstantReveal)
        }
        let hasGoodAnalogy = concept.analogies.contains { $0.resonanceScore >= 0.45 }

        let ready = hasL2Mastery || hasSubstantiveDialogue || hasGoodAnalogy
        var blockers: [String] = []
        if !ready {
            blockers.append("ソクラテス対話に1問以上自分の言葉で答えるか、比喩カード（共鳴度45%以上）を作成して補強してください。")
        }

        return StageGuardResult(
            isReadyToAdvance: ready,
            blockingReasons: blockers,
            guidanceMessage: ready
                ? "弱点の補強が完了しました。仕上げに原稿を見ずに60秒で語る「口述定着」へ進みましょう。"
                : blockers.joined(separator: " "),
            recommendedNextStage: .s5OralRetention,
            canFastTrackToOral: false
        )
    }

    /// 生成 S4 阶段的日语核对清单项。
    ///
    /// 【业务意图】：拆解并显示苏格拉底阶梯对话与比喻实验室两项补强任务进度。
    /// 【边界条件】：对空白回答不计入已完成对话。
    /// 【副作用说明】：纯函数无副作用。
    public func checklistItems(
        concept: ConceptUnit,
        latestReport: GapDiagnosticReport?,
        dialogueTurns: [SocraticDialogueTurn]
    ) -> [StageChecklistItem] {
        let hasDialogue = dialogueTurns.contains { !$0.userResponse.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        let hasAnalogy = concept.analogies.contains { $0.resonanceScore >= 0.45 }
        return [
            StageChecklistItem(id: "s4_dialogue", title: "段階対話（T0〜T3）で穴を自力で補う", isCompleted: hasDialogue),
            StageChecklistItem(id: "s4_analogy", title: "日常のものへの例え話カードを設計する", isCompleted: hasAnalogy)
        ]
    }

    /// 计算 S4 阶段当前允许跳转的目标阶段列表。
    ///
    /// 【业务意图】：始终允许回溯 S1〜S3；守卫通过后解锁最终阶段 S5。
    /// 【边界条件】：未满足守卫条件时不包含 `.s5OralRetention`。
    /// 【副作用说明】：纯函数无副作用。
    public func allowedTransitions(
        concept: ConceptUnit,
        latestReport: GapDiagnosticReport?,
        dialogueTurns: [SocraticDialogueTurn]
    ) -> [FeynmanStage] {
        var destinations: [FeynmanStage] = [.s1SourceExcerpt, .s2NaiveDraft, .s3TripleAudit]
        if evaluateGuard(concept: concept, latestReport: latestReport, dialogueTurns: dialogueTurns).isReadyToAdvance {
            destinations.append(.s5OralRetention)
        }
        return destinations
    }
}

/// 【职责说明】：S5（口述定着）阶段状态实现：评估 60 秒白纸口述表现与 L3 印章授予条件。
/// 【设计模式】：状态模式具体状态 (Concrete State)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct S5OralRetentionState: IFeynmanStageState {
    public let stage: FeynmanStage = .s5OralRetention

    /// 初始化 S5（口述定着）具体状态处理器。
    ///
    /// 【业务意图】：创建负责校验 60 秒无稿口述流利度与 L3 印章授予条件的状态实例。
    /// 【边界条件】：无内部状态依赖。
    /// 【副作用说明】：纯构造器无副作用。
    public init() {}

    /// 评估学习者在 S5 口述定着阶段是否已达成 L3 熟达印章标准。
    ///
    /// 【业务意图】：结合最新诊断等级与口述录音时长、流利度及术语逃避数判断是否授予 L3 印章。
    /// 【边界条件】：最高阶段无后续阶段，推荐阶段维持 `.s5OralRetention`。
    /// 【副作用说明】：纯函数无副作用。
    public func evaluateGuard(
        concept: ConceptUnit,
        latestReport: GapDiagnosticReport?,
        dialogueTurns: [SocraticDialogueTurn]
    ) -> StageGuardResult {
        let isSealed = Self.isEligibleForL3OralSeal(concept: concept, latestReport: latestReport)
        return StageGuardResult(
            isReadyToAdvance: isSealed,
            blockingReasons: isSealed ? [] : ["20秒以上の口述トレーニングで流暢さ65%以上・未変換用語2個以内を達成すると L3 定着印章が授与されます。"],
            guidanceMessage: isSealed
                ? "60秒口述テスト合格です！L3 印章を獲得し、知識グラフへ完全定着しました。"
                : "原稿を閉じて声に出し、詰まりなく因果を語り切ってみましょう。",
            recommendedNextStage: .s5OralRetention,
            canFastTrackToOral: false
        )
    }

    /// 生成 S5 阶段的日语核对清单项。
    ///
    /// 【业务意图】：显示 20 秒以上口述演练及流利脱稿 L3 印章两项终极验收标准。
    /// 【边界条件】：存在任意达标录音即标记对应清单项为已完成。
    /// 【副作用说明】：纯函数无副作用。
    public func checklistItems(
        concept: ConceptUnit,
        latestReport: GapDiagnosticReport?,
        dialogueTurns: [SocraticDialogueTurn]
    ) -> [StageChecklistItem] {
        let hasOral = concept.oralSessions.contains { $0.durationSeconds >= 20 }
        let hasFluentOral = Self.isEligibleForL3OralSeal(concept: concept, latestReport: latestReport)
        return [
            StageChecklistItem(id: "s5_oral_run", title: "20秒以上の口述講義を実施する", isCompleted: hasOral),
            StageChecklistItem(id: "s5_oral_fluent", title: "詰まり少なく用語を抑えて語り切る（L3認定）", isCompleted: hasFluentOral)
        ]
    }

    /// 计算 S5 阶段当前允许跳转的目标阶段列表。
    ///
    /// 【业务意图】：允许从终极口述阶段随时回溯至 S1〜S4 重新推敲文本或比喻。
    /// 【边界条件】：返回固定前序四阶段数组。
    /// 【副作用说明】：纯函数无副作用。
    public func allowedTransitions(
        concept: ConceptUnit,
        latestReport: GapDiagnosticReport?,
        dialogueTurns: [SocraticDialogueTurn]
    ) -> [FeynmanStage] {
        [.s1SourceExcerpt, .s2NaiveDraft, .s3TripleAudit, .s4SocraticRepair]
    }

    /// 判定当前概念是否已达成 S5 口述 L3 印章资格。
    ///
    /// 【业务意图】：确保只有在三眼因果闭环（L2 以上）基础上，且实际完成 20 秒以上低卡顿、低术语口述讲授后才颁发 L3 印章。
    /// 【边界条件】：口述会话数组为空或最新掌握度低于 `.l2CausalClosure` 时一律返回 `false`。
    /// 【副作用说明】：纯函数无副作用。
    public static func isEligibleForL3OralSeal(
        concept: ConceptUnit,
        latestReport: GapDiagnosticReport?
    ) -> Bool {
        let reportMastery = latestReport?.recommendedMastery ?? concept.lastReport?.recommendedMastery ?? concept.masteryLevel
        guard reportMastery >= .l2CausalClosure else { return false }
        return concept.oralSessions.contains { session in
            session.durationSeconds >= 20.0 &&
                session.fluencyScore >= 0.65 &&
                session.detectedJargonCount <= 2
        }
    }
}

/// 【职责说明】：费曼五阶段工作流状态机调度外观，集中管理状态注册表、跃迁守卫、回退推敲与进度画像。
/// 【设计模式】：状态模式上下文 (State Context) + 状态注册表。
/// 【设计原则】：遵循开闭原则(OCP)与迪米特法则(LoD)，视图层仅通过单一状态机接口完成合法阶段切换。
public final class FeynmanStateMachine: Sendable {

    private let stateRegistry: [FeynmanStage: any IFeynmanStageState]

    /// 使用默认或自定义五阶段状态对象集合构建状态机调度外观。
    ///
    /// 【业务意图】：通过策略注册表模式接管 S1–S5 状态行为，方便在单测或扩展流中替换单阶段守卫规则。
    /// 【边界条件】：若传入重复 `stage` 键则后者覆盖前者；缺省阶段在运行时兜底回落到 S1。
    /// 【副作用说明】：纯构造器无副作用。
    public init(states: [any IFeynmanStageState] = FeynmanStateMachine.defaultStates()) {
        var map: [FeynmanStage: any IFeynmanStageState] = [:]
        for state in states {
            map[state.stage] = state
        }
        self.stateRegistry = map
    }

    /// 返回内置五阶段具体状态对象集合。
    ///
    /// 【业务意图】：集中装配 S1 原典抜粋至 S5 口述定着的标准状态策略实现。
    /// 【边界条件】：固定返回 5 个无状态 `Sendable` 具体状态实例。
    /// 【副作用说明】：纯函数无副作用。
    public static func defaultStates() -> [any IFeynmanStageState] {
        [
            S1SourceExcerptState(),
            S2NaiveDraftState(),
            S3TripleAuditState(),
            S4SocraticRepairState(),
            S5OralRetentionState()
        ]
    }

    /// 生成指定概念在当前时刻的完整工作流快照。
    ///
    /// 【业务意图】：为 Studio 页面顶部 5 阶段胶囊导航条提供可点击状态、阻塞说明和完成百分比。
    /// 【边界条件】：所有阶段均存在默认状态对象保护，绝不出现缺失状态崩溃。
    /// 【副作用说明】：纯函数无副作用。
    public func snapshot(
        for concept: ConceptUnit,
        latestReport: GapDiagnosticReport? = nil,
        dialogueTurns: [SocraticDialogueTurn] = []
    ) -> FeynmanWorkflowSnapshot {
        let current = concept.currentStage
        let state = stateRegistry[current] ?? S1SourceExcerptState()
        let guardResult = state.evaluateGuard(concept: concept, latestReport: latestReport, dialogueTurns: dialogueTurns)
        let allowed = state.allowedTransitions(concept: concept, latestReport: latestReport, dialogueTurns: dialogueTurns)
        let checklist = state.checklistItems(concept: concept, latestReport: latestReport, dialogueTurns: dialogueTurns)
        let oralSeal = S5OralRetentionState.isEligibleForL3OralSeal(concept: concept, latestReport: latestReport)

        let baseProgress = Double(current.rawValue - 1) / Double(FeynmanStage.allCases.count)
        let completedRatio = checklist.isEmpty
            ? 0.0
            : Double(checklist.filter(\.isCompleted).count) / Double(checklist.count)
        let stageSpan = 1.0 / Double(FeynmanStage.allCases.count)
        let totalProgress = min(1.0, baseProgress + completedRatio * stageSpan)

        return FeynmanWorkflowSnapshot(
            currentStage: current,
            progressFraction: totalProgress,
            guardResult: guardResult,
            allowedDestinations: allowed,
            stageChecklist: checklist,
            isEligibleForL3OralSeal: oralSeal
        )
    }

    /// 尝试将概念状态推进或回溯至目标阶段。
    ///
    /// 【业务意图】：严格阻止跳过前置条件的跃迁（如未写初稿直接进三眼诊断），同时允许随时向前回溯修改原典或草稿。
    /// 【边界条件】：
    /// 1. 跃迁到自身视为无变更放行；
    /// 2. 跨多阶段前跳（除 S3→S5 已达成快速通道外）必须逐阶段满足守卫；
    /// 3. 返回值始终为不可变新 `ConceptUnit` 副本。
    /// 【副作用说明】：纯计算不写持久化。
    public func transition(
        concept: ConceptUnit,
        to targetStage: FeynmanStage,
        latestReport: GapDiagnosticReport? = nil,
        dialogueTurns: [SocraticDialogueTurn] = []
    ) -> FeynmanTransitionOutcome {
        let current = concept.currentStage
        if targetStage == current {
            return FeynmanTransitionOutcome(
                didTransition: false,
                previousStage: current,
                newStage: current,
                updatedConcept: concept,
                feedbackMessage: "現在すでに「\(current.japaneseTitle)」の段階にいます。"
            )
        }

        // 向後（前の段階）への戻りは再推敲のため常に許可
        if targetStage < current {
            var updated = concept
            updated.currentStage = targetStage
            updated.updatedAt = Date()
            return FeynmanTransitionOutcome(
                didTransition: true,
                previousStage: current,
                newStage: targetStage,
                updatedConcept: updated,
                feedbackMessage: "「\(targetStage.japaneseTitle)」へ戻り、内容を練り直します。"
            )
        }

        let state = stateRegistry[current] ?? S1SourceExcerptState()
        let allowed = state.allowedTransitions(concept: concept, latestReport: latestReport, dialogueTurns: dialogueTurns)
        let guardResult = state.evaluateGuard(concept: concept, latestReport: latestReport, dialogueTurns: dialogueTurns)

        if allowed.contains(targetStage) {
            var updated = concept
            updated.currentStage = targetStage
            updated.updatedAt = Date()
            return FeynmanTransitionOutcome(
                didTransition: true,
                previousStage: current,
                newStage: targetStage,
                updatedConcept: updated,
                feedbackMessage: "「\(targetStage.japaneseTitle)」へ進みました。\(targetStage.promptInstruction)"
            )
        }

        let reason = guardResult.blockingReasons.first
            ?? "「\(targetStage.japaneseTitle)」へ進むための条件を先に満たしてください。"
        return FeynmanTransitionOutcome(
            didTransition: false,
            previousStage: current,
            newStage: current,
            updatedConcept: concept,
            feedbackMessage: reason
        )
    }

    /// 快捷推进到系统当前推荐的下一阶段。
    ///
    /// 【业务意图】：为单手主按钮提供一键跃迁入口，依据实时快照中的 `recommendedNextStage` 执行守卫校验与切换。
    /// 【边界条件】：当守卫条件未满足时安全拦截并返回提示，不强制推进阶段。
    /// 【副作用说明】：纯计算不写入持久化存储。
    public func advanceToRecommendedNext(
        concept: ConceptUnit,
        latestReport: GapDiagnosticReport? = nil,
        dialogueTurns: [SocraticDialogueTurn] = []
    ) -> FeynmanTransitionOutcome {
        let snap = snapshot(for: concept, latestReport: latestReport, dialogueTurns: dialogueTurns)
        return transition(
            concept: concept,
            to: snap.guardResult.recommendedNextStage,
            latestReport: latestReport,
            dialogueTurns: dialogueTurns
        )
    }
}
