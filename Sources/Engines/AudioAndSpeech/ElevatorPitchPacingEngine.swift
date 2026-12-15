import Foundation

/// 【职责说明】：60 秒费曼电梯讲演的四个结构化节拍定义。
/// 【设计模式】：状态描述枚举值对象 (State Descriptor)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)。
public enum ElevatorPitchBeat: Int, CaseIterable, Comparable, Sendable, Hashable, Codable, Identifiable {
    /// 第 1 拍（0–12秒）：問いの核心（解决什么痛点与存在理由）。
    case coreInquiry = 1
    /// 第 2 拍（12–36秒）：仕組みと因果（不用黑话讲通因果机制）。
    case mechanismAndCausality = 2
    /// 第 3 拍（36–50秒）：日常比喩（映射到生活直观意象）。
    case everydayAnalogy = 3
    /// 第 4 拍（50–60秒）：例外と境界（点破成立边界与反例）。
    case exceptionAndBoundary = 4

    public var id: Int { rawValue }

    public static func < (lhs: ElevatorPitchBeat, rhs: ElevatorPitchBeat) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    /// 该节拍起始秒数（闭区间起点）。
    public var startSecond: Double {
        switch self {
        case .coreInquiry: return 0.0
        case .mechanismAndCausality: return 12.0
        case .everydayAnalogy: return 36.0
        case .exceptionAndBoundary: return 50.0
        }
    }

    /// 该节拍结束秒数（开区间上界）。
    public var endSecond: Double {
        switch self {
        case .coreInquiry: return 12.0
        case .mechanismAndCausality: return 36.0
        case .everydayAnalogy: return 50.0
        case .exceptionAndBoundary: return 60.0
        }
    }

    /// 该节拍持续总秒数。
    public var durationSeconds: Double {
        endSecond - startSecond
    }

    /// 地道日语节拍标题。
    public var japaneseTitle: String {
        switch self {
        case .coreInquiry: return "問いの核心"
        case .mechanismAndCausality: return "仕組みと因果"
        case .everydayAnalogy: return "日常比喩"
        case .exceptionAndBoundary: return "例外と境界"
        }
    }

    /// 时间区间标签（日语等宽格式友好）。
    public var timeWindowLabel: String {
        switch self {
        case .coreInquiry: return "0–12秒"
        case .mechanismAndCausality: return "12–36秒"
        case .everydayAnalogy: return "36–50秒"
        case .exceptionAndBoundary: return "50–60秒"
        }
    }

    /// 通用日语实时提词引导语。
    public var defaultPromptGuidance: String {
        switch self {
        case .coreInquiry:
            return "「これは結局どんな困りごとを解決する知恵なのか」を、最初の1〜2文でズバリ言い切りましょう。"
        case .mechanismAndCausality:
            return "専門用語を抜きにして、「何がきっかけで・次に何が起き・結果どうなるか」の歯車を繋いで語りましょう。"
        case .everydayAnalogy:
            return "「要するに身近な〇〇と同じ仕組みです」と、他分野の相手が頭の中で映像を描ける比喩に置き換えましょう。"
        case .exceptionAndBoundary:
            return "「ただし〇〇という条件が崩れると成り立たない」という例外・限界を一言添えて締めくくりましょう。"
        }
    }

    /// 简短日语动作提示（显示在提词胶囊）。
    public var actionVerbCue: String {
        switch self {
        case .coreInquiry: return "結論の核を掴む"
        case .mechanismAndCausality: return "因果の矢印を辿る"
        case .everydayAnalogy: return "身近な例えへ橋渡し"
        case .exceptionAndBoundary: return "限界と例外で締める"
        }
    }

    /// SF Symbols 图标名。
    public var symbolName: String {
        switch self {
        case .coreInquiry: return "scope"
        case .mechanismAndCausality: return "arrow.triangle.branch"
        case .everydayAnalogy: return "lightbulb.fill"
        case .exceptionAndBoundary: return "exclamationmark.octagon.fill"
        }
    }

    /// 根据已流逝秒数映射当前所属节拍。
    ///
    /// 【业务意图】：将实时口述计时秒数精确映射为 4 段电梯讲演节拍枚举。
    /// 【边界条件】：负数秒数钳制到 0；超过 60 秒后维持在第 4 拍收束期。
    /// 【副作用说明】：纯函数无副作用。
    public static func beat(forElapsedSeconds seconds: Double) -> ElevatorPitchBeat {
        let clamped = max(0.0, seconds)
        if clamped < 12.0 { return .coreInquiry }
        if clamped < 36.0 { return .mechanismAndCausality }
        if clamped < 50.0 { return .everydayAnalogy }
        return .exceptionAndBoundary
    }
}

/// 【职责说明】：单个节拍在时间轴上的即时状态条目。
/// 【设计模式】：视图投影值对象 (Projection Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ElevatorPitchBeatState: Identifiable, Sendable, Hashable, Codable {
    public var id: Int { beat.id }
    public let beat: ElevatorPitchBeat
    public let isCompleted: Bool
    public let isCurrent: Bool
    public let progress: Double
    public let rhetoricalSignalDetected: Bool

    public init(
        beat: ElevatorPitchBeat,
        isCompleted: Bool,
        isCurrent: Bool,
        progress: Double,
        rhetoricalSignalDetected: Bool
    ) {
        self.beat = beat
        self.isCompleted = isCompleted
        self.isCurrent = isCurrent
        self.progress = progress
        self.rhetoricalSignalDetected = rhetoricalSignalDetected
    }
}

/// 【职责说明】：60 秒电梯讲演进行中的实时节拍引导快照。
/// 【设计模式】：状态机快照值对象 (State Snapshot)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约。
public struct ElevatorPitchSnapshot: Sendable, Hashable, Codable {
    public let elapsedSeconds: Double
    public let remainingSeconds: Double
    public let overallProgress: Double
    public let currentBeat: ElevatorPitchBeat
    public let currentBeatProgress: Double
    public let currentBeatRemainingSeconds: Double
    public let isBeatTransitionImminent: Bool
    public let isOvertime: Bool
    public let personalizedPrompt: String
    public let shortCueHeadline: String
    public let beatStates: [ElevatorPitchBeatState]

    public init(
        elapsedSeconds: Double,
        remainingSeconds: Double,
        overallProgress: Double,
        currentBeat: ElevatorPitchBeat,
        currentBeatProgress: Double,
        currentBeatRemainingSeconds: Double,
        isBeatTransitionImminent: Bool,
        isOvertime: Bool,
        personalizedPrompt: String,
        shortCueHeadline: String,
        beatStates: [ElevatorPitchBeatState]
    ) {
        self.elapsedSeconds = elapsedSeconds
        self.remainingSeconds = remainingSeconds
        self.overallProgress = overallProgress
        self.currentBeat = currentBeat
        self.currentBeatProgress = currentBeatProgress
        self.currentBeatRemainingSeconds = currentBeatRemainingSeconds
        self.isBeatTransitionImminent = isBeatTransitionImminent
        self.isOvertime = isOvertime
        self.personalizedPrompt = personalizedPrompt
        self.shortCueHeadline = shortCueHeadline
        self.beatStates = beatStates
    }
}

/// 【职责说明】：60 秒电梯讲演结束后的四段结构覆盘评估报告。
/// 【设计模式】：审计报告值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ElevatorPitchPostMortem: Sendable, Hashable, Codable {
    public let totalDurationSeconds: Double
    public let coveredBeats: [ElevatorPitchBeat]
    public let missingBeats: [ElevatorPitchBeat]
    public let structuralBalanceScore: Double
    public let feedbackHeadline: String
    public let beatChecklistNotes: [ElevatorPitchBeat: String]

    public init(
        totalDurationSeconds: Double,
        coveredBeats: [ElevatorPitchBeat],
        missingBeats: [ElevatorPitchBeat],
        structuralBalanceScore: Double,
        feedbackHeadline: String,
        beatChecklistNotes: [ElevatorPitchBeat: String]
    ) {
        self.totalDurationSeconds = totalDurationSeconds
        self.coveredBeats = coveredBeats
        self.missingBeats = missingBeats
        self.structuralBalanceScore = structuralBalanceScore
        self.feedbackHeadline = feedbackHeadline
        self.beatChecklistNotes = beatChecklistNotes
    }
}

/// 【职责说明】：60 秒费曼电梯讲演四段节拍引导引擎接口。
/// 【设计模式】：状态机与策略接口 (State + Strategy Interface)。
/// 【设计原则】：遵循接口隔离原则(ISP)与依赖倒置原则(DIP)。
public protocol IElevatorPitchPacingEngine: Sendable {
    /// 计算指定时刻与概念上下文下的实时节拍引导状态与个性化日语提词。
    ///
    /// 【业务意图】：驱动 60 秒四段电梯讲演实况提词卡与进度环更新。
    /// 【边界条件】：超过 60 秒后自动切换至收尾超时引导状态。
    /// 【副作用说明】：纯函数无副作用。
    func snapshot(
        elapsedSeconds: Double,
        concept: ConceptUnit?,
        liveTranscript: String
    ) -> ElevatorPitchSnapshot

    /// 在讲演结束后评估四段结构的修辞覆盖度并输出日语改进清单。
    ///
    /// 【业务意图】：从“痛点—因果—比喻—边界”四维检查讲演完整度并给出具体补强提示。
    /// 【边界条件】：空转写或短转写安全返回全部缺失列表。
    /// 【副作用说明】：纯函数无副作用。
    func evaluatePostMortem(
        durationSeconds: Double,
        transcript: String,
        concept: ConceptUnit?
    ) -> ElevatorPitchPostMortem
}

/// 【职责说明】：管理 60 秒费曼电梯讲演四段节拍（0–12秒問いの核心 → 12–36秒仕組みと因果 → 36–50秒日常比喩 → 50–60秒例外と境界）的状态机引导引擎。
/// 【设计模式】：状态机模式 (State Pattern)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约。
public struct ElevatorPitchPacingEngine: IElevatorPitchPacingEngine {
    public static let totalPitchSeconds: Double = 60.0

    public init() {}

    /// 生成实时节拍状态、进度比例与概念定制的日语提词。
    ///
    /// 【业务意图】：让学习者在 60 秒限时口述中不慌乱、不超时，并始终记得用日常比喻和边界反例收尾。
    /// 【边界条件】：即使 `elapsedSeconds > 60` 也能安全钳制进度条并标记 `isOvertime = true` 提示收束。
    /// 【副作用说明】：纯函数无副作用。
    public func snapshot(
        elapsedSeconds: Double,
        concept: ConceptUnit? = nil,
        liveTranscript: String = ""
    ) -> ElevatorPitchSnapshot {
        let clampedElapsed = max(0.0, elapsedSeconds)
        let isOvertime = clampedElapsed > Self.totalPitchSeconds
        let currentBeat = ElevatorPitchBeat.beat(forElapsedSeconds: clampedElapsed)
        let remainingTotal = max(0.0, Self.totalPitchSeconds - clampedElapsed)
        let overallProgress = min(1.0, clampedElapsed / Self.totalPitchSeconds)

        let beatElapsed = max(0.0, clampedElapsed - currentBeat.startSecond)
        let beatProgress = min(1.0, beatElapsed / currentBeat.durationSeconds)
        let beatRemaining = max(0.0, currentBeat.endSecond - clampedElapsed)
        let transitionImminent = !isOvertime && beatRemaining <= 2.5

        let coverage = detectRhetoricalCoverage(in: liveTranscript, concept: concept)
        let beatStates = ElevatorPitchBeat.allCases.map { beat in
            let completed = beat < currentBeat || (beat == .exceptionAndBoundary && clampedElapsed >= Self.totalPitchSeconds)
            let isCur = beat == currentBeat
            let prog: Double
            if completed {
                prog = 1.0
            } else if isCur {
                prog = beatProgress
            } else {
                prog = 0.0
            }
            return ElevatorPitchBeatState(
                beat: beat,
                isCompleted: completed,
                isCurrent: isCur,
                progress: prog,
                rhetoricalSignalDetected: coverage.contains(beat)
            )
        }

        let prompt = buildPersonalizedPrompt(for: currentBeat, concept: concept, isOvertime: isOvertime)
        let headline: String
        if isOvertime {
            headline = "60秒経過 — 一言で結論を締めましょう"
        } else if transitionImminent, let nextBeat = ElevatorPitchBeat(rawValue: currentBeat.rawValue + 1) {
            headline = "\(currentBeat.timeWindowLabel)｜まもなく「\(nextBeat.japaneseTitle)」へ"
        } else {
            headline = "\(currentBeat.timeWindowLabel)｜\(currentBeat.japaneseTitle)：\(currentBeat.actionVerbCue)"
        }

        return ElevatorPitchSnapshot(
            elapsedSeconds: clampedElapsed,
            remainingSeconds: remainingTotal,
            overallProgress: overallProgress,
            currentBeat: currentBeat,
            currentBeatProgress: beatProgress,
            currentBeatRemainingSeconds: beatRemaining,
            isBeatTransitionImminent: transitionImminent,
            isOvertime: isOvertime,
            personalizedPrompt: prompt,
            shortCueHeadline: headline,
            beatStates: beatStates
        )
    }

    /// 对完整口述文本执行四段节拍结构覆盘评分。
    ///
    /// 【业务意图】：诊断用户是否只背了定义却漏掉比喻或边界例外，给出下一轮 60 秒演练的具体改进重点。
    /// 【边界条件】：对空文本返回全缺失状态并提示引导语，不除以零。
    /// 【副作用说明】：纯函数无副作用。
    public func evaluatePostMortem(
        durationSeconds: Double,
        transcript: String,
        concept: ConceptUnit? = nil
    ) -> ElevatorPitchPostMortem {
        let coverage = detectRhetoricalCoverage(in: transcript, concept: concept)
        let covered = ElevatorPitchBeat.allCases.filter { coverage.contains($0) }
        let missing = ElevatorPitchBeat.allCases.filter { !coverage.contains($0) }

        var notes: [ElevatorPitchBeat: String] = [:]
        for beat in ElevatorPitchBeat.allCases {
            if coverage.contains(beat) {
                notes[beat] = positiveNote(for: beat)
            } else {
                notes[beat] = correctiveNote(for: beat, concept: concept)
            }
        }

        // 时长加权平衡分：4段覆盘占比 75% + 接近 45~65 秒节奏完成度占 25%
        let coverageScore = (Double(covered.count) / 4.0) * 75.0
        let durationFit: Double
        if durationSeconds >= 40.0 && durationSeconds <= 66.0 {
            durationFit = 25.0
        } else if durationSeconds >= 25.0 && durationSeconds <= 78.0 {
            durationFit = 16.0
        } else if durationSeconds > 5.0 {
            durationFit = 8.0
        } else {
            durationFit = 0.0
        }
        let totalScore = min(100.0, max(0.0, coverageScore + durationFit))

        let headline: String
        if covered.count == 4 && durationSeconds <= 65.0 {
            headline = "4つのリズムすべてを網羅した完成度の高い60秒講義です。"
        } else if missing.contains(.exceptionAndBoundary) {
            headline = "仕組みは伝わりました。最後に「ただし〇〇のときは崩れる」と境界を足すとL3到達です。"
        } else if missing.contains(.everydayAnalogy) {
            headline = "論理は明確です。「たとえば身近な〇〇に似ています」の一言で聴き手の理解が一気に深まります。"
        } else if missing.contains(.mechanismAndCausality) {
            headline = "結論から入れました。「なぜそう動くか」の中間ステップを接続詞で繋ぎましょう。"
        } else {
            headline = "冒頭の10秒で「結局なにを解決する概念か」を先に言い切ると全体が締まります。"
        }

        return ElevatorPitchPostMortem(
            totalDurationSeconds: durationSeconds,
            coveredBeats: covered,
            missingBeats: missing,
            structuralBalanceScore: totalScore,
            feedbackHeadline: headline,
            beatChecklistNotes: notes
        )
    }
}

// MARK: - 私有提词定制与修辞线索检测

private extension ElevatorPitchPacingEngine {
    func buildPersonalizedPrompt(
        for beat: ElevatorPitchBeat,
        concept: ConceptUnit?,
        isOvertime: Bool
    ) -> String {
        if isOvertime {
            return "予定の60秒を過ぎました。「つまり要点は〇〇である」の一言で綺麗に締めくくりましょう。"
        }
        guard let concept else {
            return beat.defaultPromptGuidance
        }

        switch beat {
        case .coreInquiry:
            return "「\(concept.title)」は結局なにを解決し、どんな場面の判断ミスを防ぐための知恵なのか、最初の12秒で自分の言葉で言い切りましょう。"

        case .mechanismAndCausality:
            if let firstCp = concept.checkpoints.first {
                return "専門語を避けつつ「\(clampCue(firstCp.causalQuestion, maxChars: 48))」へ答えるつもりで因果を繋ぎましょう。"
            }
            return "「\(concept.title)」の中で、何が原因となって次に何が起きるのかを順を追って声に出しましょう。"

        case .everydayAnalogy:
            if let analogy = concept.analogies.first {
                return "比喩ヒント：身近な「\(analogy.sourceDomainThing)」に例えると、どの部品が同じ役割を果たすか話してみましょう。"
            }
            return "「たとえば日常の〇〇に置き換えると…」と、他分野の友人でも映像が浮かぶ例えを1つ入れましょう。"

        case .exceptionAndBoundary:
            if !concept.boundaryCounterexample.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return "締めくくり：「ただし \(clampCue(concept.boundaryCounterexample, maxChars: 45))」のように成立しない境界を示して終えましょう。"
            }
            return "最後の10秒で「ただし〇〇な極端条件では成り立たない」と限界を語って着地しましょう。"
        }
    }

    func detectRhetoricalCoverage(in transcript: String, concept: ConceptUnit?) -> Set<ElevatorPitchBeat> {
        let trimmed = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 12 else { return [] }

        var covered: Set<ElevatorPitchBeat> = []

        // Beat 1: 核心定位/问题意识标志词
        let coreCues = ["なぜ", "必要", "目的", "解決", "核", "本質", "大事", "大切", "要するに", "ポイント", "とは"]
        if coreCues.contains(where: { trimmed.contains($0) }) || (concept.map { trimmed.contains($0.title) } ?? false) {
            covered.insert(.coreInquiry)
        }

        // Beat 2: 因果机制连接词
        let causalCues = ["なぜなら", "だから", "そのため", "すると", "結果", "仕組み", "によって", "ことで", "つまり", "ところが"]
        if causalCues.contains(where: { trimmed.contains($0) }) {
            covered.insert(.mechanismAndCausality)
        }

        // Beat 3: 日常比喻标志词
        let analogyCues = ["たとえば", "例えば", "例える", "みたい", "ようなもの", "同じように", "イメージ", "日常", "身近"]
        if analogyCues.contains(where: { trimmed.contains($0) })
            || (concept?.analogies.contains(where: { trimmed.contains($0.sourceDomainThing) }) ?? false) {
            covered.insert(.everydayAnalogy)
        }

        // Beat 4: 例外边界标志词
        let boundaryCues = ["ただし", "例外", "境界", "限界", "成り立たない", "崩れる", "条件", "逆に", "注意点", "前提"]
        if boundaryCues.contains(where: { trimmed.contains($0) }) {
            covered.insert(.exceptionAndBoundary)
        }

        return covered
    }

    func positiveNote(for beat: ElevatorPitchBeat) -> String {
        switch beat {
        case .coreInquiry: return "達成：課題意識と核心を冒頭で提示できています。"
        case .mechanismAndCausality: return "達成：因果のつながりを言葉で追えています。"
        case .everydayAnalogy: return "達成：日常のイメージへ橋渡しできています。"
        case .exceptionAndBoundary: return "達成：例外や前提の限界まで語り切れています。"
        }
    }

    func correctiveNote(for beat: ElevatorPitchBeat, concept: ConceptUnit?) -> String {
        switch beat {
        case .coreInquiry:
            return "補強：「\(concept?.title ?? "この概念")は〇〇を防ぐための仕組み」と最初の一文で言い切りましょう。"
        case .mechanismAndCausality:
            return "補強：「なぜなら〜、その結果〜」という因果の接続詞を明示して歯車を繋ぎましょう。"
        case .everydayAnalogy:
            if let source = concept?.analogies.first?.sourceDomainThing {
                return "補強：「たとえば\(source)に似ています」と身近なイメージを添えてみましょう。"
            }
            return "補強：「たとえば日常の〇〇と同じ」と具体的な比喩を1つ差し込みましょう。"
        case .exceptionAndBoundary:
            return "補強：「ただし〇〇の条件が欠けると成立しない」と反例・境界で締めると完璧です。"
        }
    }

    func clampCue(_ text: String, maxChars: Int) -> String {
        let single = text.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        guard single.count > maxChars else { return single }
        let idx = single.index(single.startIndex, offsetBy: maxChars)
        return String(single[..<idx]) + "…"
    }
}
