import Foundation

/// 【职责说明】：完整 JSON 备份包信封结构体，承载版本号、校验摘要与全量领域快照。
/// 【设计模式】：数据传输对象 (Envelope DTO) + 完整性校验。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)，隔离备份格式演进与仓库内部实现。
public struct KataruBackupEnvelope: Codable, Sendable, Equatable {
    public static let formatIdentifier = "jp.katarunote.backup"
    public static let currentSchemaVersion = 1

    public let formatId: String
    public let schemaVersion: Int
    public let exportedAt: Date
    public let appVersion: String
    public let checksumFNV64: String
    public let payload: KataruBackupPayload

    /// 初始化经过完整性校验的备份信封。
    ///
    /// 【业务意图】：将全量概念、图谱、卡片、日志与档案封箱并生成确定性校验和。
    /// 【边界条件】：自动根据 `payload` 计算 64 位 FNV-1a 校验指纹。
    /// 【副作用说明】：无副作用。
    public init(
        formatId: String = KataruBackupEnvelope.formatIdentifier,
        schemaVersion: Int = KataruBackupEnvelope.currentSchemaVersion,
        exportedAt: Date = Date(),
        appVersion: String = "1.0.0",
        payload: KataruBackupPayload
    ) {
        self.formatId = formatId
        self.schemaVersion = schemaVersion
        self.exportedAt = exportedAt
        self.appVersion = appVersion
        self.payload = payload
        self.checksumFNV64 = Self.computeChecksum(for: payload)
    }

    /// 校验备份信封的格式标识、版本号兼容性、校验和有效性及跨表外键闭合。
    ///
    /// 【业务意图】：在导入恢复覆盖本地库前，彻底拦截损坏、篡改、编码异常（空指纹）或跨表孤立引用的 JSON 文件。
    /// 【边界条件】：允许空概念库备份，但禁止空校验和、负版本号、未知格式标识或任意 `deckId`/`cardId`/`conceptId` 悬空外键。
    /// 【副作用说明】：纯只读校验，无副作用。
    public func validateIntegrity() -> Bool {
        guard formatId == Self.formatIdentifier else { return false }
        guard schemaVersion >= 1 && schemaVersion <= Self.currentSchemaVersion else { return false }
        let expected = Self.computeChecksum(for: payload)
        guard !expected.isEmpty, checksumFNV64 == expected else { return false }

        let deckIds = Set(payload.decks.map(\.id))
        for concept in payload.concepts where !deckIds.contains(concept.deckId) {
            return false
        }
        for graph in payload.graphs where !deckIds.contains(graph.deckId) {
            return false
        }

        let conceptIds = Set(payload.concepts.map(\.id))
        for card in payload.reviewCards where !conceptIds.contains(card.conceptId) {
            return false
        }

        let cardIds = Set(payload.reviewCards.map(\.id))
        for log in payload.reviewLogs {
            if !cardIds.contains(log.cardId) || !conceptIds.contains(log.conceptId) {
                return false
            }
        }
        return true
    }

    /// 预检外部 JSON 备份数据包的结构摘要而不执行本地数据库覆盖。
    ///
    /// 【业务意图】：在设置界面弹出“復元確認ダイアログ”前，安全展示备份包含的学科数、概念数、L3数与导出时间。
    /// 【边界条件】：畸形数据或校验失败时抛出 `KataruError.invalidBackupPayload`。
    /// 【副作用说明】：纯只读预检。
    public static func inspect(data: Data) throws -> BackupInspectionSummary {
        guard !data.isEmpty else {
            throw KataruError.invalidBackupPayload
        }
        guard let envelope = try? DomainBlobCodec.makeBackupDecoder().decode(KataruBackupEnvelope.self, from: data),
              envelope.validateIntegrity() else {
            throw KataruError.invalidBackupPayload
        }
        let l3Count = envelope.payload.concepts.filter { $0.masteryLevel == .l3TransferMastery }.count
        return BackupInspectionSummary(
            schemaVersion: envelope.schemaVersion,
            exportedAt: envelope.exportedAt,
            deckCount: envelope.payload.decks.count,
            conceptCount: envelope.payload.concepts.count,
            masteredL3Count: l3Count,
            graphCount: envelope.payload.graphs.count,
            reviewLogCount: envelope.payload.reviewLogs.count,
            checksumPreview: String(envelope.checksumFNV64.prefix(8))
        )
    }

    /// 基于规范排序 JSON 计算稳定 64 位 FNV-1a 十六进制摘要。
    ///
    /// 【业务意图】：避免不同设备编码键序差异导致的校验失败。
    /// 【边界条件】：若编码异常返回空串触发上层拦截。
    /// 【副作用说明】：无副作用。
    public static func computeChecksum(for payload: KataruBackupPayload) -> String {
        let encoder = DomainBlobCodec.makeCanonicalEncoder()
        guard let data = try? encoder.encode(payload) else { return "" }
        var hash: UInt64 = 0xcbf29ce484222325
        let prime: UInt64 = 0x100000001b3
        for byte in data {
            hash ^= UInt64(byte)
            hash = hash &* prime
        }
        return String(format: "%016llx", hash)
    }
}

/// 【职责说明】：备份文件内层核心数据负载。
/// 【设计模式】：聚合快照 DTO。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct KataruBackupPayload: Codable, Sendable, Equatable {
    public let decks: [StudyDeck]
    public let concepts: [ConceptUnit]
    public let graphs: [ConceptGraph]
    public let reviewCards: [ReviewCard]
    public let reviewLogs: [ReviewLog]
    public let profile: LearnerProfile

    /// 初始化备份内层核心数据负载。
    ///
    /// 【业务意图】：打包用户跨设备备份所需的全部领域数组与学习者档案。
    /// 【边界条件】：允许各集合为空数组，后续交由信封执行完整性验证。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public init(
        decks: [StudyDeck],
        concepts: [ConceptUnit],
        graphs: [ConceptGraph],
        reviewCards: [ReviewCard],
        reviewLogs: [ReviewLog],
        profile: LearnerProfile
    ) {
        self.decks = decks
        self.concepts = concepts
        self.graphs = graphs
        self.reviewCards = reviewCards
        self.reviewLogs = reviewLogs
        self.profile = profile
    }
}

/// 【职责说明】：备份文件预检概要信息模型（向用户展示导入预览确认信息）。
/// 【设计模式】：只读摘要值对象 (Summary Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct BackupInspectionSummary: Sendable, Equatable {
    public let schemaVersion: Int
    public let exportedAt: Date
    public let deckCount: Int
    public let conceptCount: Int
    public let masteredL3Count: Int
    public let graphCount: Int
    public let reviewLogCount: Int
    public let checksumPreview: String

    /// 初始化备份文件预检摘要信息对象。
    ///
    /// 【业务意图】：在执行高危覆盖导入前向确认弹窗提供可读的数据量与指纹预览。
    /// 【边界条件】：`checksumPreview` 通常取前 8 位十六进制指纹以便人眼核对。
    /// 【副作用说明】：纯只读值对象构造，无副作用。
    public init(
        schemaVersion: Int,
        exportedAt: Date,
        deckCount: Int,
        conceptCount: Int,
        masteredL3Count: Int,
        graphCount: Int,
        reviewLogCount: Int,
        checksumPreview: String
    ) {
        self.schemaVersion = schemaVersion
        self.exportedAt = exportedAt
        self.deckCount = deckCount
        self.conceptCount = conceptCount
        self.masteredL3Count = masteredL3Count
        self.graphCount = graphCount
        self.reviewLogCount = reviewLogCount
        self.checksumPreview = checksumPreview
    }

    /// 面向日本用户的确认弹窗描述文（自然日语）。
    public var japaneseConfirmationSummary: String {
        "\(JapaneseFormatters.fullDateWithWeekday(exportedAt)) に作成されたバックアップ（\(deckCount)分野・\(conceptCount)概念・L3達人 \(masteredL3Count)件・学習記録 \(reviewLogCount)回）を復元しますか？"
    }
}

/// 【职责说明】：嵌套领域集合与 JSON Blob 之间的安全编解码工具。
/// 【设计模式】：编解码外观 (Codec Facade)。
/// 【设计原则】：遵循代码复用原则(DRY)与单一职责原则(SRP)，统一管理 ISO-8601 日期编码策略与容错解码。
public enum DomainBlobCodec {
    /// 创建带稳定键序与 ISO-8601 日期策略的规范 JSON 编码器（与外部备份编解码器保持完全一致的时间精度）。
    ///
    /// 【业务意图】：保证同一领域载荷在导出前计算校验和与 ISO-8601 导入解码后重算校验和时字节完全一致。
    /// 【边界条件】：`dateEncodingStrategy` 必须与 `makeBackupEncoder()` 严格同源，避免毫秒截断引发误报。
    /// 【副作用说明】：无副作用。
    public static func makeCanonicalEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    /// 创建标准 ISO-8601 日期策略的外部备份 JSON 编码器（人类可读）。
    ///
    /// 【业务意图】：导出的用户备份文件具备良好可读性与明确时间戳。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无副作用。
    public static func makeBackupEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    /// 创建备份恢复解码器。
    ///
    /// 【业务意图】：与 `makeBackupEncoder()` 对称解析 ISO-8601 时间戳还原领域实体。
    /// 【边界条件】：无外部状态依赖。
    /// 【副作用说明】：无副作用。
    public static func makeBackupDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    /// 创建内部 SwiftData Blob 编码器。
    ///
    /// 【业务意图】：以统一 ISO-8601 日期策略压缩领域嵌套数组至持久化列。
    /// 【边界条件】：无外部状态依赖。
    /// 【副作用说明】：无副作用。
    public static func makeBlobEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    /// 创建内部 SwiftData Blob 解码器。
    ///
    /// 【业务意图】：安全还原 SwiftData 内保存的嵌套结构体集合。
    /// 【边界条件】：须与 `makeBlobEncoder()` 日期编码策略保持一致。
    /// 【副作用说明】：无副作用。
    public static func makeBlobDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    /// 将任意 `Encodable` 集合编码为 `Data`。
    ///
    /// 【业务意图】：把嵌套数组安全压缩进 SwiftData 单列 Blob。
    /// 【边界条件】：编码失败记录诊断日志并返回空 `Data`。
    /// 【副作用说明】：失败时输出结构化日志。
    public static func encode<T: Encodable>(_ value: T, contextLabel: String) -> Data {
        do {
            return try makeBlobEncoder().encode(value)
        } catch {
            KataruLogger.storage.error("JSON Blob 编码失败 [\(contextLabel)]: \(error.localizedDescription)")
            return Data()
        }
    }

    /// 从 `Data` 解码指定类型值，支持空数据安全回退。
    ///
    /// 【业务意图】：保证数据库字段为空或局部旧数据时不发生闪退。
    /// 【边界条件】：若 `data.isEmpty` 直接返回 `fallback`；解码报错记录诊断日志并返回 `fallback`。
    /// 【副作用说明】：异常时写入系统存储日志。
    public static func decode<T: Decodable>(_ type: T.Type, from data: Data, fallback: T, contextLabel: String) -> T {
        guard !data.isEmpty else { return fallback }
        do {
            return try makeBlobDecoder().decode(type, from: data)
        } catch {
            KataruLogger.storage.error("JSON Blob 解码失败 [\(contextLabel)]: \(error.localizedDescription)")
            return fallback
        }
    }

    /// 从可选 `Data` 解码可选报告对象。
    ///
    /// 【业务意图】：按需还原 `GapDiagnosticReport` 等可空诊断对象，避免数据库升级字段缺失闪退。
    /// 【边界条件】：输入 `nil` 或空 `Data` 时安全返回 `nil`，解码出错记录存储日志。
    /// 【副作用说明】：失败时输出结构化诊断日志。
    public static func decodeOptional<T: Decodable>(_ type: T.Type, from data: Data?, contextLabel: String) -> T? {
        guard let data, !data.isEmpty else { return nil }
        do {
            return try makeBlobDecoder().decode(type, from: data)
        } catch {
            KataruLogger.storage.error("可选 JSON Blob 解码失败 [\(contextLabel)]: \(error.localizedDescription)")
            return nil
        }
    }
}

/// 【职责说明】：SwiftData `@Model` 持久化对象与 `Domain` 纯值结构体之间的无损双向映射器。
/// 【设计模式】：数据映射器模式 (Data Mapper)。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)，保证领域层完全隔绝 SwiftData 宏与托管上下文生命周期。
public enum DomainModelMappers {
    // MARK: - StudyDeck 映射

    /// 将持久化的 `SDStudyDeck` 转换为纯值 `StudyDeck`。
    ///
    /// 【业务意图】：安全跨越并发与上下文边界向视图层提供只读值快照。
    /// 【边界条件】：若 `disciplineRaw` 无法识别，安全回退为 `.appliedIT`。
    /// 【副作用说明】：无副作用。
    public static func toDomain(_ model: SDStudyDeck) -> StudyDeck {
        let discipline = StudyDiscipline(rawValue: model.disciplineRaw) ?? .appliedIT
        let tags = DomainBlobCodec.decode([String].self, from: model.tagsJSON, fallback: [], contextLabel: "StudyDeck.tags")
        return StudyDeck(
            id: model.id,
            title: model.title,
            subtitle: model.subtitle,
            discipline: discipline,
            tags: tags,
            coverSeed: model.coverSeed,
            createdAt: model.createdAt,
            updatedAt: model.updatedAt
        )
    }

    /// 从领域实体创建全新的 `SDStudyDeck` 模型对象。
    ///
    /// 【业务意图】：用于首次注入种子库或新建学习主题。
    /// 【边界条件】：对标签列表执行 JSON Blob 序列化。
    /// 【副作用说明】：无副作用。
    public static func makeModel(from entity: StudyDeck) -> SDStudyDeck {
        let tagsData = DomainBlobCodec.encode(entity.tags, contextLabel: "StudyDeck.tags")
        return SDStudyDeck(
            id: entity.id,
            title: entity.title,
            subtitle: entity.subtitle,
            disciplineRaw: entity.discipline.rawValue,
            tagsJSON: tagsData,
            coverSeed: entity.coverSeed,
            createdAt: entity.createdAt,
            updatedAt: entity.updatedAt
        )
    }

    /// 将 `StudyDeck` 的最新状态原地写入既有的 `SDStudyDeck` 受管对象。
    ///
    /// 【业务意图】：原地更新避免 SwiftData 重复插入主键冲突。
    /// 【边界条件】：不会修改不可变标识 `id`。
    /// 【副作用说明】：原地变异传入的 `model`。
    public static func apply(_ entity: StudyDeck, to model: SDStudyDeck) {
        model.title = entity.title
        model.subtitle = entity.subtitle
        model.disciplineRaw = entity.discipline.rawValue
        model.tagsJSON = DomainBlobCodec.encode(entity.tags, contextLabel: "StudyDeck.tags")
        model.coverSeed = entity.coverSeed
        model.createdAt = entity.createdAt
        model.updatedAt = entity.updatedAt
    }

    // MARK: - ConceptUnit 映射

    /// 将持久化的 `SDConceptUnit` 转换为纯值 `ConceptUnit` 聚合根。
    ///
    /// 【业务意图】：无损还原原典抜粋、草稿修订、因果检查点、比喻卡、口述会话与诊断报告。
    /// 【边界条件】：所有枚举值或嵌套 Blob 损坏时安全回退合理默认值而不崩溃。
    /// 【副作用说明】：无副作用。
    public static func toDomain(_ model: SDConceptUnit) -> ConceptUnit {
        let discipline = StudyDiscipline(rawValue: model.disciplineRaw) ?? .appliedIT
        let stage = FeynmanStage(rawValue: model.currentStageRaw) ?? .s1SourceExcerpt
        let mastery = MasteryLevel(rawValue: model.masteryLevelRaw) ?? .l0Unstarted
        let audience = AudienceLevel(rawValue: model.targetAudienceRaw) ?? .highSchoolPeer

        let tags = DomainBlobCodec.decode([String].self, from: model.tagsJSON, fallback: [], contextLabel: "Concept.tags")
        let excerpts = DomainBlobCodec.decode([SourceExcerpt].self, from: model.excerptsJSON, fallback: [], contextLabel: "Concept.excerpts")
        let checkpoints = DomainBlobCodec.decode([CausalCheckpoint].self, from: model.checkpointsJSON, fallback: [], contextLabel: "Concept.checkpoints")
        let revisions = DomainBlobCodec.decode([DraftRevision].self, from: model.revisionsJSON, fallback: [], contextLabel: "Concept.revisions")
        let analogies = DomainBlobCodec.decode([AnalogyCard].self, from: model.analogiesJSON, fallback: [], contextLabel: "Concept.analogies")
        let oralSessions = DomainBlobCodec.decode([OralSession].self, from: model.oralSessionsJSON, fallback: [], contextLabel: "Concept.oralSessions")
        let lastReport = DomainBlobCodec.decodeOptional(GapDiagnosticReport.self, from: model.lastReportJSON, contextLabel: "Concept.lastReport")

        return ConceptUnit(
            id: model.id,
            deckId: model.deckId,
            title: model.title,
            rubyTitle: model.rubyTitle,
            discipline: discipline,
            tags: tags,
            currentStage: stage,
            masteryLevel: mastery,
            targetAudience: audience,
            coreThesis: model.coreThesis,
            markdownDraft: model.markdownDraft,
            modelPlainDraft: model.modelPlainDraft,
            boundaryCounterexample: model.boundaryCounterexample,
            excerpts: excerpts,
            checkpoints: checkpoints,
            revisions: revisions,
            analogies: analogies,
            oralSessions: oralSessions,
            lastReport: lastReport,
            isPinned: model.isPinned,
            createdAt: model.createdAt,
            updatedAt: model.updatedAt
        )
    }

    /// 从领域实体 `ConceptUnit` 创建全新 `SDConceptUnit`。
    ///
    /// 【业务意图】：构造可插入 `ModelContext` 的持久化概念记录。
    /// 【边界条件】：如果 `lastReport` 为空，则 `lastReportJSON` 存储为 `nil`。
    /// 【副作用说明】：无副作用。
    public static func makeModel(from entity: ConceptUnit) -> SDConceptUnit {
        let reportData: Data? = entity.lastReport.map {
            DomainBlobCodec.encode($0, contextLabel: "Concept.lastReport")
        }
        return SDConceptUnit(
            id: entity.id,
            deckId: entity.deckId,
            title: entity.title,
            rubyTitle: entity.rubyTitle,
            disciplineRaw: entity.discipline.rawValue,
            tagsJSON: DomainBlobCodec.encode(entity.tags, contextLabel: "Concept.tags"),
            currentStageRaw: entity.currentStage.rawValue,
            masteryLevelRaw: entity.masteryLevel.rawValue,
            targetAudienceRaw: entity.targetAudience.rawValue,
            coreThesis: entity.coreThesis,
            markdownDraft: entity.markdownDraft,
            modelPlainDraft: entity.modelPlainDraft,
            boundaryCounterexample: entity.boundaryCounterexample,
            excerptsJSON: DomainBlobCodec.encode(entity.excerpts, contextLabel: "Concept.excerpts"),
            checkpointsJSON: DomainBlobCodec.encode(entity.checkpoints, contextLabel: "Concept.checkpoints"),
            revisionsJSON: DomainBlobCodec.encode(entity.revisions, contextLabel: "Concept.revisions"),
            analogiesJSON: DomainBlobCodec.encode(entity.analogies, contextLabel: "Concept.analogies"),
            oralSessionsJSON: DomainBlobCodec.encode(entity.oralSessions, contextLabel: "Concept.oralSessions"),
            lastReportJSON: reportData,
            isPinned: entity.isPinned,
            createdAt: entity.createdAt,
            updatedAt: entity.updatedAt
        )
    }

    /// 将 `ConceptUnit` 最新状态原地同步到既有 `SDConceptUnit`。
    ///
    /// 【业务意图】：避免创建游离副本，保证单条记录持久化更新的原子性。
    /// 【边界条件】：自动处理 `lastReport` 置空或更新。
    /// 【副作用说明】：原地变异传入的 `model`。
    public static func apply(_ entity: ConceptUnit, to model: SDConceptUnit) {
        model.deckId = entity.deckId
        model.title = entity.title
        model.rubyTitle = entity.rubyTitle
        model.disciplineRaw = entity.discipline.rawValue
        model.tagsJSON = DomainBlobCodec.encode(entity.tags, contextLabel: "Concept.tags")
        model.currentStageRaw = entity.currentStage.rawValue
        model.masteryLevelRaw = entity.masteryLevel.rawValue
        model.targetAudienceRaw = entity.targetAudience.rawValue
        model.coreThesis = entity.coreThesis
        model.markdownDraft = entity.markdownDraft
        model.modelPlainDraft = entity.modelPlainDraft
        model.boundaryCounterexample = entity.boundaryCounterexample
        model.excerptsJSON = DomainBlobCodec.encode(entity.excerpts, contextLabel: "Concept.excerpts")
        model.checkpointsJSON = DomainBlobCodec.encode(entity.checkpoints, contextLabel: "Concept.checkpoints")
        model.revisionsJSON = DomainBlobCodec.encode(entity.revisions, contextLabel: "Concept.revisions")
        model.analogiesJSON = DomainBlobCodec.encode(entity.analogies, contextLabel: "Concept.analogies")
        model.oralSessionsJSON = DomainBlobCodec.encode(entity.oralSessions, contextLabel: "Concept.oralSessions")
        model.lastReportJSON = entity.lastReport.map {
            DomainBlobCodec.encode($0, contextLabel: "Concept.lastReport")
        }
        model.isPinned = entity.isPinned
        model.updatedAt = entity.updatedAt
    }

    // MARK: - ConceptGraph 映射

    /// 将持久化的 `SDConceptGraph` 转换为纯值 `ConceptGraph`。
    ///
    /// 【业务意图】：恢复图谱节点坐标、大小、盲点状态、关系边与手写墨迹数据。
    /// 【边界条件】：未知布局模式回退 `.hierarchicalCausal`。
    /// 【副作用说明】：无副作用。
    public static func toDomain(_ model: SDConceptGraph) -> ConceptGraph {
        let layoutMode = GraphLayoutMode(rawValue: model.layoutModeRaw) ?? .hierarchicalCausal
        let nodes = DomainBlobCodec.decode([GraphNode].self, from: model.nodesJSON, fallback: [], contextLabel: "Graph.nodes")
        let edges = DomainBlobCodec.decode([GraphEdge].self, from: model.edgesJSON, fallback: [], contextLabel: "Graph.edges")
        return ConceptGraph(
            id: model.id,
            deckId: model.deckId,
            title: model.title,
            layoutMode: layoutMode,
            nodes: nodes,
            edges: edges,
            inkDrawingData: model.inkDrawingData,
            updatedAt: model.updatedAt
        )
    }

    /// 从领域实体 `ConceptGraph` 创建全新 `SDConceptGraph`。
    ///
    /// 【业务意图】：持久化新生成的图谱坐标、节点与手写笔迹数据。
    /// 【边界条件】：节点与关系边通过 `DomainBlobCodec` 编码为独立列。
    /// 【副作用说明】：无副作用。
    public static func makeModel(from entity: ConceptGraph) -> SDConceptGraph {
        SDConceptGraph(
            id: entity.id,
            deckId: entity.deckId,
            title: entity.title,
            layoutModeRaw: entity.layoutMode.rawValue,
            nodesJSON: DomainBlobCodec.encode(entity.nodes, contextLabel: "Graph.nodes"),
            edgesJSON: DomainBlobCodec.encode(entity.edges, contextLabel: "Graph.edges"),
            inkDrawingData: entity.inkDrawingData,
            updatedAt: entity.updatedAt
        )
    }

    /// 将 `ConceptGraph` 最新状态原地同步到既有 `SDConceptGraph`。
    ///
    /// 【业务意图】：支持图解盘节点拖拽与 Apple Pencil 笔迹的原地增量保存。
    /// 【边界条件】：保持主键 `id` 不可变。
    /// 【副作用说明】：原地变异传入的 `model`。
    public static func apply(_ entity: ConceptGraph, to model: SDConceptGraph) {
        model.deckId = entity.deckId
        model.title = entity.title
        model.layoutModeRaw = entity.layoutMode.rawValue
        model.nodesJSON = DomainBlobCodec.encode(entity.nodes, contextLabel: "Graph.nodes")
        model.edgesJSON = DomainBlobCodec.encode(entity.edges, contextLabel: "Graph.edges")
        model.inkDrawingData = entity.inkDrawingData
        model.updatedAt = entity.updatedAt
    }

    // MARK: - ReviewCard 映射

    /// 将持久化的 `SDReviewCard` 转换为纯值 `ReviewCard`。
    ///
    /// 【业务意图】：还原 FSRS 记忆稳定度、难度、复习次数及偏好练习模式。
    /// 【边界条件】：未识别练习模式回退 `.blankSheetRecall`。
    /// 【副作用说明】：无副作用。
    public static func toDomain(_ model: SDReviewCard) -> ReviewCard {
        let mode = ReviewPracticeMode(rawValue: model.preferredModeRaw) ?? .blankSheetRecall
        return ReviewCard(
            id: model.id,
            conceptId: model.conceptId,
            stability: model.stability,
            difficulty: model.difficulty,
            elapsedDays: model.elapsedDays,
            scheduledDays: model.scheduledDays,
            reps: model.reps,
            lapses: model.lapses,
            stateRaw: model.stateRaw,
            dueDate: model.dueDate,
            lastReviewDate: model.lastReviewDate,
            preferredMode: mode
        )
    }

    /// 从领域实体 `ReviewCard` 创建全新 `SDReviewCard`。
    ///
    /// 【业务意图】：为新建或引导注入的概念初始化 FSRS 调度卡持久化记录。
    /// 【边界条件】：各数值参数直接映射写入。
    /// 【副作用说明】：无副作用。
    public static func makeModel(from entity: ReviewCard) -> SDReviewCard {
        SDReviewCard(
            id: entity.id,
            conceptId: entity.conceptId,
            stability: entity.stability,
            difficulty: entity.difficulty,
            elapsedDays: entity.elapsedDays,
            scheduledDays: entity.scheduledDays,
            reps: entity.reps,
            lapses: entity.lapses,
            stateRaw: entity.stateRaw,
            dueDate: entity.dueDate,
            lastReviewDate: entity.lastReviewDate,
            preferredModeRaw: entity.preferredMode.rawValue
        )
    }

    /// 将 `ReviewCard` 最新状态原地同步到既有 `SDReviewCard`。
    ///
    /// 【业务意图】：每次 FSRS 复盘评分后更新稳定度与下次复习日期。
    /// 【边界条件】：不更改 `id` 与 `conceptId` 关联归属。
    /// 【副作用说明】：原地变异传入的 `model`。
    public static func apply(_ entity: ReviewCard, to model: SDReviewCard) {
        model.stability = entity.stability
        model.difficulty = entity.difficulty
        model.elapsedDays = entity.elapsedDays
        model.scheduledDays = entity.scheduledDays
        model.reps = entity.reps
        model.lapses = entity.lapses
        model.stateRaw = entity.stateRaw
        model.dueDate = entity.dueDate
        model.lastReviewDate = entity.lastReviewDate
        model.preferredModeRaw = entity.preferredMode.rawValue
    }

    // MARK: - ReviewLog 映射

    /// 将持久化的 `SDReviewLog` 转换为纯值 `ReviewLog`。
    ///
    /// 【业务意图】：供 28 天热力图、记忆曲线分析与习惯仪表板消费历史复习事件。
    /// 【边界条件】：耗时和调度天数钳位至非负整数，枚举未知值安全回退默认值。
    /// 【副作用说明】：无副作用。
    public static func toDomain(_ model: SDReviewLog) -> ReviewLog {
        let rating = ReviewRating(rawValue: model.ratingRaw) ?? .good
        let mode = ReviewPracticeMode(rawValue: model.modeRaw) ?? .blankSheetRecall
        let mastery = MasteryLevel(rawValue: model.masteryAtReviewRaw) ?? .l1JargonEcho
        return ReviewLog(
            id: model.id,
            cardId: model.cardId,
            conceptId: model.conceptId,
            rating: rating,
            mode: mode,
            masteryAtReview: mastery,
            reviewedAt: model.reviewedAt,
            durationSeconds: max(0, model.durationSeconds),
            scheduledDaysAfter: max(0, model.scheduledDaysAfter)
        )
    }

    /// 从领域实体 `ReviewLog` 创建全新 `SDReviewLog`。
    ///
    /// 【业务意图】：记录单次主动召回练习的评分、模式、持续时长与间隔天数。
    /// 【边界条件】：耗时与间隔负数将被安全钳位至 0。
    /// 【副作用说明】：无副作用。
    public static func makeModel(from entity: ReviewLog) -> SDReviewLog {
        SDReviewLog(
            id: entity.id,
            cardId: entity.cardId,
            conceptId: entity.conceptId,
            ratingRaw: entity.rating.rawValue,
            modeRaw: entity.mode.rawValue,
            masteryAtReviewRaw: entity.masteryAtReview.rawValue,
            reviewedAt: entity.reviewedAt,
            durationSeconds: max(0, entity.durationSeconds),
            scheduledDaysAfter: max(0, entity.scheduledDaysAfter)
        )
    }

    // MARK: - LearnerProfile 映射

    /// 将持久化的 `SDLearnerProfile` 转换为纯值 `LearnerProfile`。
    ///
    /// 【业务意图】：向主题引擎与阅读排版组件提供最新字号、行距、振假名与连续学习天数。
    /// 【边界条件】：字号钳位 `13...24`，行距钳位 `1.2...2.2`，目标分钟至少 `5`。
    /// 【副作用说明】：无副作用。
    public static func toDomain(_ model: SDLearnerProfile) -> LearnerProfile {
        let flavor = ThemeFlavor(rawValue: model.themeFlavorRaw) ?? .wasiSumi
        let appearance = AppearancePreference(rawValue: model.appearancePreferenceRaw) ?? .system
        let audience = AudienceLevel(rawValue: model.preferredAudienceRaw) ?? .highSchoolPeer
        return LearnerProfile(
            displayName: model.displayName,
            themeFlavor: flavor,
            appearancePreference: appearance,
            bodyFontSize: min(24.0, max(13.0, model.bodyFontSize)),
            lineSpacingMultiplier: min(2.2, max(1.2, model.lineSpacingMultiplier)),
            showRubyAnnotations: model.showRubyAnnotations,
            dailyTargetMinutes: max(5, model.dailyTargetMinutes),
            streakDays: max(0, model.streakDays),
            preferredAudience: audience,
            hasCompletedOnboarding: model.hasCompletedOnboarding
        )
    }

    /// 从领域实体 `LearnerProfile` 创建全新 `SDLearnerProfile`。
    ///
    /// 【业务意图】：首次冷启动时写入唯一键值为 `"primary"` 的学习者配置行。
    /// 【边界条件】：强制将 `profileKey` 设为 `"primary"` 实现单例化约束。
    /// 【副作用说明】：无副作用。
    public static func makeModel(from entity: LearnerProfile) -> SDLearnerProfile {
        SDLearnerProfile(
            profileKey: "primary",
            displayName: entity.displayName,
            themeFlavorRaw: entity.themeFlavor.rawValue,
            appearancePreferenceRaw: entity.appearancePreference.rawValue,
            bodyFontSize: entity.bodyFontSize,
            lineSpacingMultiplier: entity.lineSpacingMultiplier,
            showRubyAnnotations: entity.showRubyAnnotations,
            dailyTargetMinutes: entity.dailyTargetMinutes,
            streakDays: entity.streakDays,
            preferredAudienceRaw: entity.preferredAudience.rawValue,
            hasCompletedOnboarding: entity.hasCompletedOnboarding,
            updatedAt: Date()
        )
    }

    /// 将 `LearnerProfile` 最新偏好原地写入既有的 `SDLearnerProfile`。
    ///
    /// 【业务意图】：持久化主题皮肤、振假名开关、听众视角与打卡天数更新。
    /// 【边界条件】：自动刷新 `updatedAt` 时间戳。
    /// 【副作用说明】：原地变异传入的 `model`。
    public static func apply(_ entity: LearnerProfile, to model: SDLearnerProfile) {
        model.displayName = entity.displayName
        model.themeFlavorRaw = entity.themeFlavor.rawValue
        model.appearancePreferenceRaw = entity.appearancePreference.rawValue
        model.bodyFontSize = entity.bodyFontSize
        model.lineSpacingMultiplier = entity.lineSpacingMultiplier
        model.showRubyAnnotations = entity.showRubyAnnotations
        model.dailyTargetMinutes = entity.dailyTargetMinutes
        model.streakDays = entity.streakDays
        model.preferredAudienceRaw = entity.preferredAudience.rawValue
        model.hasCompletedOnboarding = entity.hasCompletedOnboarding
        model.updatedAt = Date()
    }
}
