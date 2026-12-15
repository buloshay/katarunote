import Foundation

/// 【职责说明】：单学科日语种子课程包构建协议，约束每个学科包独立产出自洽的合集、概念集合与初始图谱。
/// 【设计模式】：抽象工厂 + 插件策略协议 (Abstract Factory / Strategy)。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)，新增第七门学科只需追加遵守此协议的工厂并注册。
public protocol SeedPackProtocol: Sendable {
    /// 目标学科枚举标识。
    var discipline: StudyDiscipline { get }

    /// 构建该学科的学习主题合集元数据。
    ///
    /// 【业务意图】：产出所属学科卡组的基础标识、标题副标题、检索标签与封面随机数种子。
    /// 【边界条件】：应保证同一学科内 `id` 稳定可复现，且 `title`/`subtitle` 均为地道日语描述。
    /// 【副作用说明】：纯构造返回不可变 `StudyDeck` 值，无数据库写入或 IO 副作用。
    func buildDeck(referenceDate: Date) -> StudyDeck

    /// 构建该学科的深度概念单元集合（含原典抜粋、L1初稿、L2/L3模范解説、反例边界、因果检查点、比喻卡与诊断报告）。
    ///
    /// 【业务意图】：为单学科合集提供 4 个层层递进、涵盖 L1–L3 不同掌握阶段的高密度学习概念。
    /// 【边界条件】：所有概念需绑定传入的 `deckId`，且所有内部 ID（检查点、引文、比喻卡）需确定性无冲突。
    /// 【副作用说明】：纯构造返回 `[ConceptUnit]`，无持久化副作用。
    func buildConcepts(deckId: UUID, referenceDate: Date) -> [ConceptUnit]

    /// 构建该学科的初始 2D 概念图谱（保证节点坐标留白充分、零重叠且关系边语义丰富）。
    ///
    /// 【业务意图】：将概念及其因果/前置/类比/边界子概念展开为 12 节点以上的和纸手绘知识网络。
    /// 【边界条件】：节点坐标需保持安全间距避免重叠，所有图谱边端点均须指向本图谱内合法节点 ID。
    /// 【副作用说明】：纯构造返回 `ConceptGraph` 值对象，无状态修改。
    func buildGraph(deckId: UUID, concepts: [ConceptUnit], referenceDate: Date) -> ConceptGraph

    /// 构建该学科全概念的四阶渐进苏格拉底追问梯（T0–T3）。
    ///
    /// 【业务意图】：为本学科每个概念配置从 T0 开放提示到 T3 边界归谬的四层连续反问引导数据。
    /// 【边界条件】：每条 `SocraticPrompt` 的 `conceptId` 须准确对应 `buildConcepts` 产出的概念标识。
    /// 【副作用说明】：纯函数无副作用。
    func buildSocraticLadders() -> [SocraticPrompt]
}

public extension SeedPackProtocol {
    /// 提供默认空苏格拉底阶梯实现，保证未显式覆盖该扩展点的旧学科包向后兼容。
    ///
    /// 【业务意图】：避免新增协议方法破坏现有遵循者源码兼容性。
    /// 【边界条件】：默认返回空数组。
    /// 【副作用说明】：纯函数无副作用。
    func buildSocraticLadders() -> [SocraticPrompt] { [] }
}

/// 【职责说明】：全库初始化所需的完整种子数据聚合包。
/// 【设计模式】：不可变数据传输包 (Immutable Bundle DTO)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 并发安全契约。
public struct SeedCatalogBundle: Sendable {
    public let decks: [StudyDeck]
    public let concepts: [ConceptUnit]
    public let graphs: [ConceptGraph]
    public let reviewCards: [ReviewCard]
    public let reviewLogs: [ReviewLog]
    public let defaultProfile: LearnerProfile
    public let socraticPrompts: [SocraticPrompt]

    /// 初始化全量种子课程数据集合包。
    ///
    /// 【业务意图】：聚合 6 学科卡组、概念、图谱、FSRS 复习队列、学习日志、个人配置与苏格拉底追问梯。
    /// 【边界条件】：`socraticPrompts` 可为空数组（默认空）以向后兼容精简包构建。
    /// 【副作用说明】：纯不可变值对象构造，无副作用。
    public init(
        decks: [StudyDeck],
        concepts: [ConceptUnit],
        graphs: [ConceptGraph],
        reviewCards: [ReviewCard],
        reviewLogs: [ReviewLog],
        defaultProfile: LearnerProfile,
        socraticPrompts: [SocraticPrompt] = []
    ) {
        self.decks = decks
        self.concepts = concepts
        self.graphs = graphs
        self.reviewCards = reviewCards
        self.reviewLogs = reviewLogs
        self.defaultProfile = defaultProfile
        self.socraticPrompts = socraticPrompts
    }
}

/// 【职责说明】：确定性 UUID 与教学样本辅助构造工具，确保每次冷启动种子 ID 稳定可追踪。
/// 【设计模式】：静态工厂辅助命名空间。
/// 【设计原则】：遵循代码复用原则(DRY)与单一职责原则(SRP)。
public enum SeedBuilderSupport {
    /// 生成确定性 RFC-4122 兼容 UUID，避免每次启动生成随机 UUID 破坏图谱锚点与 Widget 关联。
    ///
    /// 【业务意图】：让每个学科、概念、节点与卡片在测试及重启中保有固定不变的稳定身份。
    /// 【边界条件】：不同学科请传入互不冲突的 `namespace` 编号（1~6 对应六大学科，100+ 用于卡片/日志）。
    /// 【副作用说明】：纯函数无副作用。
    public static func uuid(namespace: UInt32, category: UInt16, item: UInt32) -> UUID {
        let hex = String(format: "%08X-%04X-4000-8000-%012X", namespace, category, UInt64(item))
        return UUID(uuidString: hex) ?? UUID()
    }

    /// 构造相对于参考时间前移若干天/小时的时间戳。
    ///
    /// 【业务意图】：让种子数据的创建时间、草稿修订轨迹与复习计划呈现真实时间纵深。
    /// 【边界条件】：正数表示未来，负数表示过去。
    /// 【副作用说明】：纯函数无副作用。
    public static func date(_ referenceDate: Date, offsetDays: Int, offsetHours: Int = 0) -> Date {
        let cal = Calendar(identifier: .gregorian)
        let dayShifted = cal.date(byAdding: .day, value: offsetDays, to: referenceDate) ?? referenceDate
        return cal.date(byAdding: .hour, value: offsetHours, to: dayShifted) ?? dayShifted
    }

    /// 生成贴合日语60秒口述节奏的 48 点归一化声学振幅波形序列，在停顿处自动凹陷。
    ///
    /// 【业务意图】：使预置 S5/L3 概念的口述波形图呈现真实的抑扬顿挫与停顿谷底。
    /// 【边界条件】：输出严格限制在 `0.06 ... 0.96` 区间，长度恒为 48。
    /// 【副作用说明】：纯函数无副作用。
    public static func makeOralWaveform(seed: Int, hesitationSeconds: [Double], duration: Double) -> [Double] {
        var samples: [Double] = []
        samples.reserveCapacity(48)
        let safeDuration = max(10.0, duration)

        for idx in 0..<48 {
            let progress = Double(idx) / 48.0
            let secondAtSample = progress * safeDuration
            let phase = Double(idx) * 0.58 + Double(seed) * 1.13
            let phraseEnvelope = 0.48 + 0.28 * sin(phase) + 0.16 * cos(phase * 1.73)
            var amplitude = max(0.14, min(0.94, phraseEnvelope))

            // 若当前时刻靠近口述停顿标记，模拟说话换气或卡壳导致的音量回落。
            for markerSecond in hesitationSeconds {
                let dist = abs(secondAtSample - markerSecond)
                if dist < 2.2 {
                    let dipFactor = max(0.16, dist / 2.2)
                    amplitude *= dipFactor
                }
            }
            samples.append(max(0.06, min(0.96, (amplitude * 1000).rounded() / 1000)))
        }
        return samples
    }

    /// 构造标准 4 列 × 3 行的非重叠图谱安全中心坐标，保证任何两张 `216×94` 节点卡留白充裕。
    ///
    /// 【业务意图】：杜绝初始图谱卡片互相遮挡，一进入「図解盤」即可清晰阅读整张因果结构。
    /// 【边界条件】：列间距 `300pt`（净空 `84pt`），行间距 `180pt`（净空 `86pt`）。
    /// 【副作用说明】：纯函数无副作用。
    public static func gridPoint(column: Int, row: Int, jitterX: Double = 0, jitterY: Double = 0) -> (x: Double, y: Double) {
        let baseX = 160.0 + Double(column) * 300.0 + jitterX
        let baseY = 135.0 + Double(row) * 180.0 + jitterY
        return (baseX, baseY)
    }
}

/// 【职责说明】：统一组装 6 大学科种子课程包、跨学科复习卡片分布与过去 28 天真实学习历史记录的总装引擎。
/// 【设计模式】：建造者模式 + 注册表装配 (Builder + Registry)。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public enum SeedCatalogAssembler {
    /// 已注册的 6 大学科种子包工厂列表。
    public static var registeredPacks: [any SeedPackProtocol] {
        [
            AppliedITSeedPack(),
            CivilAdminLawSeedPack(),
            AccountingFinanceSeedPack(),
            NursingPathologySeedPack(),
            PhysicsStatisticsSeedPack(),
            ClassicalHistorySeedPack()
        ]
    }

    /// 构建完整的开箱即用日语种子数据集（6 学科、24 个深度概念、6 张图谱、24 张调度卡、过去 28 天真实复习日志）。
    ///
    /// 【业务意图】：提供极高教育含金量的初始书斋内容，全面覆盖 L0–L3 掌握度与当日待复习/巩固/强化三种复习卡状态。
    /// 【边界条件】：保证每条 `ReviewCard` 唯一绑定到一个 `ConceptUnit`，每条 `ReviewLog` 关联真实 `ReviewCard`。
    /// 【副作用说明】：纯内存构建，不接触磁盘或网络。
    public static func buildBundle(referenceDate: Date = Date()) -> SeedCatalogBundle {
        var decks: [StudyDeck] = []
        var concepts: [ConceptUnit] = []
        var graphs: [ConceptGraph] = []
        var prompts: [SocraticPrompt] = []

        for pack in registeredPacks {
            let deck = pack.buildDeck(referenceDate: referenceDate)
            let packConcepts = pack.buildConcepts(deckId: deck.id, referenceDate: referenceDate)
            let graph = pack.buildGraph(deckId: deck.id, concepts: packConcepts, referenceDate: referenceDate)
            let packPrompts = pack.buildSocraticLadders()

            decks.append(deck)
            concepts.append(contentsOf: packConcepts)
            graphs.append(graph)
            prompts.append(contentsOf: packPrompts)
        }

        let reviewCards = buildCalibratedReviewCards(for: concepts, referenceDate: referenceDate)
        let reviewLogs = buildTwentyEightDayReviewLogs(cards: reviewCards, concepts: concepts, referenceDate: referenceDate)

        let defaultProfile = LearnerProfile(
            displayName: "知の探究者",
            themeFlavor: .wasiSumi,
            appearancePreference: .system,
            bodyFontSize: 16.0,
            lineSpacingMultiplier: 1.62,
            showRubyAnnotations: true,
            dailyTargetMinutes: 25,
            streakDays: 9,
            preferredAudience: .highSchoolPeer,
            hasCompletedOnboarding: false
        )

        return SeedCatalogBundle(
            decks: decks,
            concepts: concepts,
            graphs: graphs,
            reviewCards: reviewCards,
            reviewLogs: reviewLogs,
            defaultProfile: defaultProfile,
            socraticPrompts: prompts
        )
    }

    /// 检索指定概念对应的全四阶渐进苏格拉底脚手架问题（按 T0 → T3 排序）。
    ///
    /// 【业务意图】：供「執筆工房」及「復習」模式直接调取紧贴该概念核心认知盲区的苏格拉底对话阶梯。
    /// 【边界条件】：若传入未注册的 `conceptId`，安全返回空数组。
    /// 【副作用说明】：纯只读集合构建。
    public static func socraticPrompts(for conceptId: UUID) -> [SocraticPrompt] {
        registeredPacks
            .flatMap { $0.buildSocraticLadders() }
            .filter { $0.conceptId == conceptId }
            .sorted { $0.tier < $1.tier }
    }

    /// 生成全 6 大学科种子包的预置苏格拉底全量题库映射表。
    ///
    /// 【业务意图】：方便界面或单元测试一次性按概念 ID 索引 24 组 × 4 阶追问梯。
    /// 【边界条件】：忽略非预置外部概念 ID。
    /// 【副作用说明】：纯函数无副作用。
    public static func allSocraticPromptsByConcept() -> [UUID: [SocraticPrompt]] {
        let all = registeredPacks.flatMap { $0.buildSocraticLadders() }
        return Dictionary(grouping: all, by: \.conceptId)
            .mapValues { $0.sorted { $0.tier < $1.tier } }
    }

    // MARK: - 复习卡片与 28 天历史记录校准生成器

    private static func buildCalibratedReviewCards(for concepts: [ConceptUnit], referenceDate: Date) -> [ReviewCard] {
        var cards: [ReviewCard] = []
        cards.reserveCapacity(concepts.count)

        for (index, concept) in concepts.enumerated() {
            let cardId = SeedBuilderSupport.uuid(namespace: 900, category: 1, item: UInt32(index + 1))

            let preferredMode: ReviewPracticeMode
            switch index % 3 {
            case 0: preferredMode = .blankSheetRecall
            case 1: preferredMode = .brokenGraphFill
            default: preferredMode = .boundaryCounterChallenge
            }

            // 根据概念当前掌握等级与在学科内的排序，精准划入「今日待复习」「要補強」「定着済み」三类队列。
            let card: ReviewCard
            switch concept.masteryLevel {
            case .l0Unstarted:
                // L0 概念：当日立即到期，等待初次白纸建构。
                card = ReviewCard(
                    id: cardId,
                    conceptId: concept.id,
                    stability: 1.4,
                    difficulty: 5.8,
                    elapsedDays: 1,
                    scheduledDays: 0,
                    reps: 1,
                    lapses: 0,
                    stateRaw: 0,
                    dueDate: SeedBuilderSupport.date(referenceDate, offsetDays: 0, offsetHours: -2),
                    lastReviewDate: SeedBuilderSupport.date(referenceDate, offsetDays: -1),
                    preferredMode: .blankSheetRecall
                )
            case .l1JargonEcho:
                // L1 概念（用语堆积/因果断层）：按索引分布差异化 FSRS 稳定度、経過日数与保持率，杜绝机械复制感。
                let l1Stabilities = [1.6, 2.3, 3.1, 4.4, 1.9, 3.7, 2.8, 5.1]
                let l1ElapsedDays = [2, 4, 1, 3, 2, 5, 1, 4]
                let l1Lapses = [1, 2, 0, 3, 1, 2, 2, 0]
                let l1Difficulties = [7.8, 7.1, 6.4, 8.2, 7.4, 6.7, 7.6, 6.2]
                let dueOffsets = [0, 0, 1, 0, 2, 0, 1, 0]
                let slotIdx = index % l1Stabilities.count
                let dueOffset = dueOffsets[slotIdx]
                let dueDate = dueOffset == 0
                    ? SeedBuilderSupport.date(referenceDate, offsetDays: 0, offsetHours: -(2 + (index % 4)))
                    : SeedBuilderSupport.date(referenceDate, offsetDays: dueOffset, offsetHours: 0)
                let stability = l1Stabilities[slotIdx]
                let elapsed = l1ElapsedDays[slotIdx]
                card = ReviewCard(
                    id: cardId,
                    conceptId: concept.id,
                    stability: stability,
                    difficulty: l1Difficulties[slotIdx],
                    elapsedDays: elapsed,
                    scheduledDays: max(1, Int(stability.rounded())),
                    reps: 2 + (index % 4),
                    lapses: l1Lapses[slotIdx],
                    stateRaw: 2,
                    dueDate: dueDate,
                    lastReviewDate: SeedBuilderSupport.date(referenceDate, offsetDays: -elapsed),
                    preferredMode: preferredMode
                )
            case .l2CausalClosure:
                // L2 概念（已建立因果闭环）：按索引呈现差异化保持率与安定日数。
                let l2Stabilities = [5.8, 7.6, 9.2, 6.4, 8.5, 11.0]
                let l2ElapsedDays = [4, 6, 3, 5, 2, 7]
                let slotIdx = index % l2Stabilities.count
                let stability = l2Stabilities[slotIdx]
                let elapsed = l2ElapsedDays[slotIdx]
                let isDueToday = (index % 3 == 1)
                let dueDate = isDueToday
                    ? SeedBuilderSupport.date(referenceDate, offsetDays: 0, offsetHours: -1)
                    : SeedBuilderSupport.date(referenceDate, offsetDays: 4 + (index % 5), offsetHours: 0)
                card = ReviewCard(
                    id: cardId,
                    conceptId: concept.id,
                    stability: stability,
                    difficulty: 4.5 + Double(index % 4) * 0.4,
                    elapsedDays: elapsed,
                    scheduledDays: Int(stability.rounded()),
                    reps: 4 + (index % 3),
                    lapses: index % 2,
                    stateRaw: 2,
                    dueDate: dueDate,
                    lastReviewDate: SeedBuilderSupport.date(referenceDate, offsetDays: -elapsed),
                    preferredMode: .boundaryCounterChallenge
                )
            case .l3TransferMastery:
                // L3 概念（自由迁移达人印章）：高记忆稳定度，到期日在 9~24 天之后。
                let futureDays = 9 + (index % 15)
                card = ReviewCard(
                    id: cardId,
                    conceptId: concept.id,
                    stability: 19.5 + Double(index % 7) * 2.4,
                    difficulty: 3.1,
                    elapsedDays: 7,
                    scheduledDays: futureDays,
                    reps: 8,
                    lapses: 0,
                    stateRaw: 2,
                    dueDate: SeedBuilderSupport.date(referenceDate, offsetDays: futureDays, offsetHours: 0),
                    lastReviewDate: SeedBuilderSupport.date(referenceDate, offsetDays: -7),
                    preferredMode: preferredMode
                )
            }
            cards.append(card)
        }

        return cards
    }

    private static func buildTwentyEightDayReviewLogs(
        cards: [ReviewCard],
        concepts: [ConceptUnit],
        referenceDate: Date
    ) -> [ReviewLog] {
        guard !cards.isEmpty else { return [] }
        let conceptLookup = Dictionary(uniqueKeysWithValues: concepts.map { ($0.id, $0) })
        var logs: [ReviewLog] = []
        var sequenceCounter: UInt32 = 1

        // 在过去 28 天（-27 ~ 0）分布真实学习节奏，包含最近连续 9 天学习记录与少量早期的轻度休息日。
        for dayOffset in stride(from: -27, through: 0, by: 1) {
            // 第 -18、-11 天模拟为休息日（确保最近 9 天连续不断以对齐 streakDays = 9）。
            if dayOffset == -18 || dayOffset == -11 {
                continue
            }

            let sessionCountForDay: Int
            if dayOffset == 0 {
                // 今天早上已先完成 2 轮预热练习，仍有若干卡片等待主界面展示。
                sessionCountForDay = 2
            } else if abs(dayOffset) % 7 == 0 {
                sessionCountForDay = 5
            } else {
                sessionCountForDay = 3 + (abs(dayOffset) % 3)
            }

            for slot in 0..<sessionCountForDay {
                let cardIdx = (abs(dayOffset) * 5 + slot * 3) % cards.count
                let card = cards[cardIdx]
                let concept = conceptLookup[card.conceptId]

                let rating: ReviewRating
                switch concept?.masteryLevel ?? .l1JargonEcho {
                case .l0Unstarted:
                    rating = (slot % 2 == 0) ? .again : .hard
                case .l1JargonEcho:
                    rating = (slot == 0 && abs(dayOffset) > 10) ? .again : (slot % 2 == 0 ? .hard : .good)
                case .l2CausalClosure:
                    rating = (slot % 3 == 0) ? .hard : .good
                case .l3TransferMastery:
                    rating = (abs(dayOffset) < 10 || slot % 2 == 1) ? .easy : .good
                }

                let mode: ReviewPracticeMode
                switch (abs(dayOffset) + slot) % 3 {
                case 0: mode = .blankSheetRecall
                case 1: mode = .brokenGraphFill
                default: mode = .boundaryCounterChallenge
                }

                let hourOffset = -12 + slot * 2
                let reviewedAt = SeedBuilderSupport.date(referenceDate, offsetDays: dayOffset, offsetHours: hourOffset)
                let durationSeconds = 85 + ((abs(dayOffset) * 17 + slot * 29) % 165)
                let scheduledAfter: Int
                switch rating {
                case .again: scheduledAfter = 1
                case .hard: scheduledAfter = 2
                case .good: scheduledAfter = 5 + (slot % 4)
                case .easy: scheduledAfter = 12 + (slot % 11)
                }

                logs.append(
                    ReviewLog(
                        id: SeedBuilderSupport.uuid(namespace: 950, category: 1, item: sequenceCounter),
                        cardId: card.id,
                        conceptId: card.conceptId,
                        rating: rating,
                        mode: mode,
                        masteryAtReview: concept?.masteryLevel ?? .l1JargonEcho,
                        reviewedAt: reviewedAt,
                        durationSeconds: durationSeconds,
                        scheduledDaysAfter: scheduledAfter
                    )
                )
                sequenceCounter += 1
            }
        }

        return logs.sorted { $0.reviewedAt > $1.reviewedAt }
    }
}

/// 【职责说明】：种子课程包全量一致性自检结果报告（供诊断测试与启动完整性校验）。
/// 【设计模式】：只读检验报告值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SeedIntegrityReport: Sendable, Equatable {
    public let isValid: Bool
    public let deckCount: Int
    public let conceptCount: Int
    public let totalCheckpointsCount: Int
    public let totalExcerptsCount: Int
    public let totalGraphNodesCount: Int
    public let totalGraphEdgesCount: Int
    public let totalSocraticPromptsCount: Int
    public let violations: [String]

    /// 初始化种子数据包完整性验证报告。
    ///
    /// 【业务意图】：结构化记录六学科全量引导数据的质量指标与潜在违反项清单。
    /// 【边界条件】：当 `violations` 为空时 `isValid` 应为 `true`。
    /// 【副作用说明】：纯只读报告构造。
    public init(
        isValid: Bool,
        deckCount: Int,
        conceptCount: Int,
        totalCheckpointsCount: Int,
        totalExcerptsCount: Int,
        totalGraphNodesCount: Int,
        totalGraphEdgesCount: Int,
        totalSocraticPromptsCount: Int = 0,
        violations: [String]
    ) {
        self.isValid = isValid
        self.deckCount = deckCount
        self.conceptCount = conceptCount
        self.totalCheckpointsCount = totalCheckpointsCount
        self.totalExcerptsCount = totalExcerptsCount
        self.totalGraphNodesCount = totalGraphNodesCount
        self.totalGraphEdgesCount = totalGraphEdgesCount
        self.totalSocraticPromptsCount = totalSocraticPromptsCount
        self.violations = violations
    }
}

/// 【职责说明】：对组装完毕的 6 大学科种子数据进行结构完整性、UUID 唯一性、图谱非重叠坐标与引用闭合检验的验证器。
/// 【设计模式】：静态校验器 (Specification Validator)。
/// 【设计原则】：遵循单一职责原则(SRP)，确保所有预置图谱节点互不遮挡且所有概念检查点与调度卡一一对齐。
public enum SeedCatalogIntegrityValidator {
    /// 检验种子包是否满足全部结构与排版约束。
    ///
    /// 【业务意图】：在工程构建和单测阶段拦截重复 ID、孤立边及図解盤卡片重叠问题。
    /// 【边界条件】：允许外部传入自定义构建的 `SeedCatalogBundle`。
    /// 【副作用说明】：纯只读校验，无副作用。
    public static func validate(_ bundle: SeedCatalogBundle) -> SeedIntegrityReport {
        var violations: [String] = []
        var seenUUIDs = Set<UUID>()

        func trackUnique(_ id: UUID, label: String) {
            if !seenUUIDs.insert(id).inserted {
                violations.append("重複UUID検出: \(label) (\(id.uuidString))")
            }
        }

        let coveredDisciplines = Set(bundle.decks.map(\.discipline))
        for discipline in StudyDiscipline.allCases where !coveredDisciplines.contains(discipline) {
            violations.append("未収録学科: \(discipline.japaneseTitle)")
        }

        for deck in bundle.decks {
            trackUnique(deck.id, label: "Deck:\(deck.title)")
        }
        let deckIds = Set(bundle.decks.map(\.id))

        var checkpointTotal = 0
        var excerptTotal = 0

        for concept in bundle.concepts {
            trackUnique(concept.id, label: "Concept:\(concept.title)")
            if !deckIds.contains(concept.deckId) {
                violations.append("孤立概念(存在しないDeck): \(concept.title)")
            }
            if concept.checkpoints.count < 3 {
                violations.append("因果チェックポイント不足(<3): \(concept.title)")
            }
            if concept.excerpts.isEmpty {
                violations.append("原典抜粋が空: \(concept.title)")
            }
            if concept.modelPlainDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                violations.append("模範平易解説が空: \(concept.title)")
            }
            if concept.boundaryCounterexample.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                violations.append("限界・反例が空: \(concept.title)")
            }
            for cp in concept.checkpoints {
                trackUnique(cp.id, label: "Checkpoint:\(cp.title)")
            }
            for ex in concept.excerpts {
                trackUnique(ex.id, label: "Excerpt:\(ex.documentTitle)")
            }
            checkpointTotal += concept.checkpoints.count
            excerptTotal += concept.excerpts.count
        }

        let conceptIds = Set(bundle.concepts.map(\.id))
        let cardConceptIds = Set(bundle.reviewCards.map(\.conceptId))
        for cid in conceptIds where !cardConceptIds.contains(cid) {
            violations.append("復習カード未生成の概念: \(cid.uuidString)")
        }

        var nodeTotal = 0
        var edgeTotal = 0
        for graph in bundle.graphs {
            trackUnique(graph.id, label: "Graph:\(graph.title)")
            let nodeIds = Set(graph.nodes.map(\.id))
            for node in graph.nodes {
                trackUnique(node.id, label: "Node:\(node.title)")
            }
            // 任意ペアの矩形重なりを検出。
            for i in 0..<graph.nodes.count {
                for j in (i + 1)..<graph.nodes.count {
                    let a = graph.nodes[i]
                    let b = graph.nodes[j]
                    let dx = abs(a.positionX - b.positionX)
                    let dy = abs(a.positionY - b.positionY)
                    let minDx = (a.width + b.width) * 0.5 + 8.0
                    let minDy = (a.height + b.height) * 0.5 + 8.0
                    if dx < minDx && dy < minDy {
                        violations.append("図解盤ノード重なり(\(graph.title)): \(a.title) と \(b.title)")
                    }
                }
            }
            for edge in graph.edges {
                trackUnique(edge.id, label: "Edge:\(edge.annotation)")
                if !nodeIds.contains(edge.sourceNodeId) || !nodeIds.contains(edge.targetNodeId) {
                    violations.append("不正な図解エッジ参照(\(graph.title)): \(edge.annotation)")
                }
            }
            nodeTotal += graph.nodes.count
            edgeTotal += graph.edges.count
        }

        let promptByConcept = Dictionary(grouping: bundle.socraticPrompts, by: \.conceptId)
        for prompt in bundle.socraticPrompts {
            trackUnique(prompt.id, label: "SocraticPrompt:\(prompt.tier.code)")
            if !conceptIds.contains(prompt.conceptId) {
                violations.append("孤立ソクラテス問答(存在しない概念): \(prompt.id.uuidString)")
            }
            if prompt.questionText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                prompt.instantRevealAnswer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                violations.append("ソクラテス問答の内容が空: \(prompt.id.uuidString)")
            }
        }
        if !bundle.socraticPrompts.isEmpty {
            for concept in bundle.concepts {
                let tiers = Set((promptByConcept[concept.id] ?? []).map(\.tier))
                if tiers.count < 4 {
                    violations.append("T0-T3段階ソクラテス問答不足: \(concept.title)")
                }
            }
        }

        return SeedIntegrityReport(
            isValid: violations.isEmpty,
            deckCount: bundle.decks.count,
            conceptCount: bundle.concepts.count,
            totalCheckpointsCount: checkpointTotal,
            totalExcerptsCount: excerptTotal,
            totalGraphNodesCount: nodeTotal,
            totalGraphEdgesCount: edgeTotal,
            totalSocraticPromptsCount: bundle.socraticPrompts.count,
            violations: violations
        )
    }
}

/// 【职责说明】：全 6 大学科种子库宏观教学统计摘要（用于分析看板及自动化集成验收）。
/// 【设计模式】：不可变聚合统计值对象 (Summary Projection DTO)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SeedCurriculumSummary: Sendable, Equatable {
    public let totalDisciplines: Int
    public let totalConcepts: Int
    public let masteryDistribution: [MasteryLevel: Int]
    public let dueTodayCount: Int
    public let reinforcedSoonCount: Int
    public let stableRetentionCount: Int
    public let totalSocraticPrompts: Int
    public let twentyEightDayStudyMinutes: Int

    /// 初始化种子课程库宏观教学统计摘要。
    ///
    /// 【业务意图】：汇总掌握分布、复盘队列压力与过去 28 天学习总时长。
    /// 【边界条件】：计数字段均应为非负整数。
    /// 【副作用说明】：纯只读统计值对象构造。
    public init(
        totalDisciplines: Int,
        totalConcepts: Int,
        masteryDistribution: [MasteryLevel: Int],
        dueTodayCount: Int,
        reinforcedSoonCount: Int,
        stableRetentionCount: Int,
        totalSocraticPrompts: Int,
        twentyEightDayStudyMinutes: Int
    ) {
        self.totalDisciplines = totalDisciplines
        self.totalConcepts = totalConcepts
        self.masteryDistribution = masteryDistribution
        self.dueTodayCount = dueTodayCount
        self.reinforcedSoonCount = reinforcedSoonCount
        self.stableRetentionCount = stableRetentionCount
        self.totalSocraticPrompts = totalSocraticPrompts
        self.twentyEightDayStudyMinutes = twentyEightDayStudyMinutes
    }
}

public extension SeedCatalogAssembler {
    /// 计算指定种子包在给定参考时间点下的全局统计画像（今日到期卡、强化队列、28天累计学习时长与掌握分布）。
    ///
    /// 【业务意图】：为「復習分析」看板与自动化断言提供零副作用的教学数据投影。
    /// 【边界条件】：允许空日志或空卡片数组输入，计时至少归零不出现负值。
    /// 【副作用说明】：纯函数无副作用。
    static func summarize(_ bundle: SeedCatalogBundle, referenceDate: Date = Date()) -> SeedCurriculumSummary {
        var masteryMap: [MasteryLevel: Int] = [:]
        for level in MasteryLevel.allCases {
            masteryMap[level] = 0
        }
        for concept in bundle.concepts {
            masteryMap[concept.masteryLevel, default: 0] += 1
        }

        let tomorrow = SeedBuilderSupport.date(referenceDate, offsetDays: 1)
        let soonCutoff = SeedBuilderSupport.date(referenceDate, offsetDays: 4)
        var dueToday = 0
        var soonCount = 0
        var stableCount = 0

        for card in bundle.reviewCards {
            if card.dueDate <= referenceDate {
                dueToday += 1
            } else if card.dueDate <= soonCutoff && card.scheduledDays <= 3 {
                soonCount += 1
            } else if card.dueDate >= tomorrow {
                stableCount += 1
            }
        }

        let totalSeconds = bundle.reviewLogs.reduce(0) { $0 + max(0, $1.durationSeconds) }

        return SeedCurriculumSummary(
            totalDisciplines: bundle.decks.count,
            totalConcepts: bundle.concepts.count,
            masteryDistribution: masteryMap,
            dueTodayCount: dueToday,
            reinforcedSoonCount: soonCount,
            stableRetentionCount: stableCount,
            totalSocraticPrompts: bundle.socraticPrompts.count,
            twentyEightDayStudyMinutes: totalSeconds / 60
        )
    }

    /// 为指定概念生成开箱可用的苏格拉底渐进问答起始历史记录（便于进入 S3/S4 工房时立刻看到真实教练对话示范）。
    ///
    /// 【业务意图】：用预置的四阶追问梯生成符合该概念掌握等级的 L1→L2 示范问答轮次，让初次体验即感知教练循循善诱的风格。
    /// 【边界条件】：若概念不存在或提示词不足则返回空数组；绝不返回无意义模板字符串。
    /// 【副作用说明】：纯函数构造返回。
    static func starterDialogueTurns(for conceptId: UUID, referenceDate: Date = Date()) -> [SocraticDialogueTurn] {
        let ladders = socraticPrompts(for: conceptId)
        guard let t0 = ladders.first(where: { $0.tier == .t0Initial }),
              let t1 = ladders.first(where: { $0.tier == .t1MicroClue }) else {
            return []
        }

        let firstTurn = SocraticDialogueTurn(
            id: UUID(),
            prompt: t0,
            userResponse: "メカニズムの大枠は掴めましたが、なぜその仕組みでないと破綻するのかという途中の歯車が少し曖昧です。",
            didRequestInstantReveal: false,
            coachEvaluation: "良い着眼点です。言葉の言い換えに入る前に、もう一歩だけ日常の例えへ落として中間の因果を確かめましょう。",
            resolvedMasteryDelta: 0,
            timestamp: SeedBuilderSupport.date(referenceDate, offsetDays: -2, offsetHours: -3)
        )

        let secondTurn = SocraticDialogueTurn(
            id: UUID(),
            prompt: t1,
            userResponse: "日常のモノのやり取りでイメージし直すと、前提条件と逆向きの動きの違いがはっきりつながりました。",
            didRequestInstantReveal: false,
            coachEvaluation: "素晴らしい言語化です。あとは例外・境界条件（T3）まで言い切れれば L3 達人水準に到達します。",
            resolvedMasteryDelta: 1,
            timestamp: SeedBuilderSupport.date(referenceDate, offsetDays: -2, offsetHours: -2)
        )

        return [firstTurn, secondTurn]
    }
}
