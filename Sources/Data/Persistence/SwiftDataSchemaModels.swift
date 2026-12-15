import Foundation
import SwiftData

/// 【职责说明】：定义 KataruNote 首版持久化架构版本描述符，为后续跨版本数据迁移提供安全锚点。
/// 【设计模式】：模式版本描述符 (Versioned Schema)。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public enum KataruSchemaV1: VersionedSchema {
    public static let versionIdentifier = Schema.Version(1, 0, 0)

    public static var models: [any PersistentModel.Type] {
        [
            SDStudyDeck.self,
            SDConceptUnit.self,
            SDConceptGraph.self,
            SDReviewCard.self,
            SDReviewLog.self,
            SDLearnerProfile.self
        ]
    }
}

/// 【职责说明】：SwiftData 架构迁移计划，集中管理未来字段升级与数据兼容阶段。
/// 【设计模式】：迁移计划策略 (Migration Plan)。
/// 【设计原则】：遵循开闭原则(OCP)。
public enum KataruMigrationPlan: SchemaMigrationPlan {
    public static var schemas: [any VersionedSchema.Type] {
        [KataruSchemaV1.self]
    }

    public static var stages: [MigrationStage] {
        []
    }
}

/// 【职责说明】：学习主题合集 SwiftData 持久化模型（对应领域实体 `StudyDeck`）。
/// 【设计模式】：持久化数据映射对象 (Data Model / Active Record Backing)。
/// 【设计原则】：遵循单一职责原则(SRP)，将标签数组序列化为 JSON Blob 以确保模拟器 SQLite 稳定。
@Model
public final class SDStudyDeck {
    public var id: UUID = UUID()
    public var title: String = ""
    public var subtitle: String = ""
    public var disciplineRaw: String = StudyDiscipline.appliedIT.rawValue
    public var tagsJSON: Data = Data()
    public var coverSeed: Int = 101
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()

    /// 初始化持久化学习合集记录。
    ///
    /// 【业务意图】：构建可供 SwiftData 插入与更新的受管合集实体。
    /// 【边界条件】：`tagsJSON` 若为空数据，映射器会自动回退为空标签数组。
    /// 【副作用说明】：无副作用。
    public init(
        id: UUID = UUID(),
        title: String,
        subtitle: String,
        disciplineRaw: String,
        tagsJSON: Data,
        coverSeed: Int,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.disciplineRaw = disciplineRaw
        self.tagsJSON = tagsJSON
        self.coverSeed = coverSeed
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

/// 【职责说明】：核心概念单元 SwiftData 持久化模型（对应领域聚合根 `ConceptUnit`）。
/// 【设计模式】：持久化聚合记录 + 嵌套集合 JSON Blob 存储策略。
/// 【设计原则】：遵循单一职责原则(SRP)，标量索引字段与嵌套集合 Blob 清晰分离，避免 CoreData 复杂关系故障。
@Model
public final class SDConceptUnit {
    public var id: UUID = UUID()
    public var deckId: UUID = UUID()
    public var title: String = ""
    public var rubyTitle: String = ""
    public var disciplineRaw: String = StudyDiscipline.appliedIT.rawValue
    public var tagsJSON: Data = Data()
    public var currentStageRaw: Int = FeynmanStage.s1SourceExcerpt.rawValue
    public var masteryLevelRaw: Int = MasteryLevel.l0Unstarted.rawValue
    public var targetAudienceRaw: String = AudienceLevel.highSchoolPeer.rawValue
    public var coreThesis: String = ""
    public var markdownDraft: String = ""
    public var modelPlainDraft: String = ""
    public var boundaryCounterexample: String = ""
    public var excerptsJSON: Data = Data()
    public var checkpointsJSON: Data = Data()
    public var revisionsJSON: Data = Data()
    public var analogiesJSON: Data = Data()
    public var oralSessionsJSON: Data = Data()
    public var lastReportJSON: Data?
    public var isPinned: Bool = false
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()

    /// 初始化持久化概念单元记录。
    ///
    /// 【业务意图】：完整持久化概念的原典抜粋、草稿修订、因果检查点、比喻卡与口述解析结果。
    /// 【边界条件】：所有枚举字段以原始值存储，缺失或未知值在映射层安全回退默认档。
    /// 【副作用说明】：无副作用。
    public init(
        id: UUID = UUID(),
        deckId: UUID,
        title: String,
        rubyTitle: String,
        disciplineRaw: String,
        tagsJSON: Data,
        currentStageRaw: Int,
        masteryLevelRaw: Int,
        targetAudienceRaw: String,
        coreThesis: String,
        markdownDraft: String,
        modelPlainDraft: String,
        boundaryCounterexample: String,
        excerptsJSON: Data,
        checkpointsJSON: Data,
        revisionsJSON: Data,
        analogiesJSON: Data,
        oralSessionsJSON: Data,
        lastReportJSON: Data? = nil,
        isPinned: Bool = false,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.deckId = deckId
        self.title = title
        self.rubyTitle = rubyTitle
        self.disciplineRaw = disciplineRaw
        self.tagsJSON = tagsJSON
        self.currentStageRaw = currentStageRaw
        self.masteryLevelRaw = masteryLevelRaw
        self.targetAudienceRaw = targetAudienceRaw
        self.coreThesis = coreThesis
        self.markdownDraft = markdownDraft
        self.modelPlainDraft = modelPlainDraft
        self.boundaryCounterexample = boundaryCounterexample
        self.excerptsJSON = excerptsJSON
        self.checkpointsJSON = checkpointsJSON
        self.revisionsJSON = revisionsJSON
        self.analogiesJSON = analogiesJSON
        self.oralSessionsJSON = oralSessionsJSON
        self.lastReportJSON = lastReportJSON
        self.isPinned = isPinned
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

/// 【职责说明】：2D 概念图谱 SwiftData 持久化模型（对应领域实体 `ConceptGraph`）。
/// 【设计模式】：持久化聚合记录。
/// 【设计原则】：遵循单一职责原则(SRP)，将节点列表与有向边列表统一编码为可迁移 JSON Blob。
@Model
public final class SDConceptGraph {
    public var id: UUID = UUID()
    public var deckId: UUID = UUID()
    public var title: String = ""
    public var layoutModeRaw: String = GraphLayoutMode.hierarchicalCausal.rawValue
    public var nodesJSON: Data = Data()
    public var edgesJSON: Data = Data()
    public var inkDrawingData: Data?
    public var updatedAt: Date = Date()

    /// 初始化持久化概念图谱记录。
    ///
    /// 【业务意图】：持久化图谱节点位置、因果关系边语义与手写墨迹二进制数据。
    /// 【边界条件】：`inkDrawingData` 可为空，不影响节点连线序列化。
    /// 【副作用说明】：无副作用。
    public init(
        id: UUID = UUID(),
        deckId: UUID,
        title: String,
        layoutModeRaw: String,
        nodesJSON: Data,
        edgesJSON: Data,
        inkDrawingData: Data? = nil,
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.deckId = deckId
        self.title = title
        self.layoutModeRaw = layoutModeRaw
        self.nodesJSON = nodesJSON
        self.edgesJSON = edgesJSON
        self.inkDrawingData = inkDrawingData
        self.updatedAt = updatedAt
    }
}

/// 【职责说明】：FSRS-5 复习卡片 SwiftData 持久化模型（对应领域实体 `ReviewCard`）。
/// 【设计模式】：持久化记录模型。
/// 【设计原则】：遵循单一职责原则(SRP)。
@Model
public final class SDReviewCard {
    public var id: UUID = UUID()
    public var conceptId: UUID = UUID()
    public var stability: Double = 2.0
    public var difficulty: Double = 5.0
    public var elapsedDays: Int = 0
    public var scheduledDays: Int = 0
    public var reps: Int = 0
    public var lapses: Int = 0
    public var stateRaw: Int = 0
    public var dueDate: Date = Date()
    public var lastReviewDate: Date?
    public var preferredModeRaw: String = ReviewPracticeMode.blankSheetRecall.rawValue

    /// 初始化持久化记忆调度卡片记录。
    ///
    /// 【业务意图】：存储间隔重复算法所需稳定性、难度及下次到期日期。
    /// 【边界条件】：允许 `lastReviewDate` 为空以表示尚未首次复盘的新卡片。
    /// 【副作用说明】：无副作用。
    public init(
        id: UUID = UUID(),
        conceptId: UUID,
        stability: Double,
        difficulty: Double,
        elapsedDays: Int,
        scheduledDays: Int,
        reps: Int,
        lapses: Int,
        stateRaw: Int,
        dueDate: Date,
        lastReviewDate: Date? = nil,
        preferredModeRaw: String
    ) {
        self.id = id
        self.conceptId = conceptId
        self.stability = stability
        self.difficulty = difficulty
        self.elapsedDays = elapsedDays
        self.scheduledDays = scheduledDays
        self.reps = reps
        self.lapses = lapses
        self.stateRaw = stateRaw
        self.dueDate = dueDate
        self.lastReviewDate = lastReviewDate
        self.preferredModeRaw = preferredModeRaw
    }
}

/// 【职责说明】：单次复习提交日志 SwiftData 持久化模型（对应领域实体 `ReviewLog`）。
/// 【设计模式】：追加式审计日志模型。
/// 【设计原则】：遵循单一职责原则(SRP)。
@Model
public final class SDReviewLog {
    public var id: UUID = UUID()
    public var cardId: UUID = UUID()
    public var conceptId: UUID = UUID()
    public var ratingRaw: Int = ReviewRating.good.rawValue
    public var modeRaw: String = ReviewPracticeMode.blankSheetRecall.rawValue
    public var masteryAtReviewRaw: Int = MasteryLevel.l1JargonEcho.rawValue
    public var reviewedAt: Date = Date()
    public var durationSeconds: Int = 0
    public var scheduledDaysAfter: Int = 1

    /// 初始化持久化复习审计日志记录。
    ///
    /// 【业务意图】：支撑遗忘曲线统计、28天热力图绘制与负荷回溯。
    /// 【边界条件】：耗时与间隔天数在映射时钳制为非负整数。
    /// 【副作用说明】：无副作用。
    public init(
        id: UUID = UUID(),
        cardId: UUID,
        conceptId: UUID,
        ratingRaw: Int,
        modeRaw: String,
        masteryAtReviewRaw: Int,
        reviewedAt: Date,
        durationSeconds: Int,
        scheduledDaysAfter: Int
    ) {
        self.id = id
        self.cardId = cardId
        self.conceptId = conceptId
        self.ratingRaw = ratingRaw
        self.modeRaw = modeRaw
        self.masteryAtReviewRaw = masteryAtReviewRaw
        self.reviewedAt = reviewedAt
        self.durationSeconds = durationSeconds
        self.scheduledDaysAfter = scheduledDaysAfter
    }
}

/// 【职责说明】：学习者全局设定与日语排版偏好 SwiftData 持久化模型（对应 `LearnerProfile`）。
/// 【设计模式】：单实例配置记录 (Singleton Configuration Record)。
/// 【设计原则】：遵循单一职责原则(SRP)。
@Model
public final class SDLearnerProfile {
    public var profileKey: String = "primary"
    public var displayName: String = "探究者"
    public var themeFlavorRaw: String = ThemeFlavor.wasiSumi.rawValue
    public var appearancePreferenceRaw: String = AppearancePreference.system.rawValue
    public var bodyFontSize: Double = 16.0
    public var lineSpacingMultiplier: Double = 1.62
    public var showRubyAnnotations: Bool = true
    public var dailyTargetMinutes: Int = 25
    public var streakDays: Int = 6
    public var preferredAudienceRaw: String = AudienceLevel.highSchoolPeer.rawValue
    public var hasCompletedOnboarding: Bool = true
    public var updatedAt: Date = Date()

    /// 初始化学习者档案配置记录。
    ///
    /// 【业务意图】：持久化主题偏好、字号与行距倍率、假名注音开关及连续学习天数。
    /// 【边界条件】：`profileKey` 固定使用 `"primary"` 以确保全局唯一配置行。
    /// 【副作用说明】：无副作用。
    public init(
        profileKey: String = "primary",
        displayName: String = "探究者",
        themeFlavorRaw: String = ThemeFlavor.wasiSumi.rawValue,
        appearancePreferenceRaw: String = AppearancePreference.system.rawValue,
        bodyFontSize: Double = 16.0,
        lineSpacingMultiplier: Double = 1.62,
        showRubyAnnotations: Bool = true,
        dailyTargetMinutes: Int = 25,
        streakDays: Int = 6,
        preferredAudienceRaw: String = AudienceLevel.highSchoolPeer.rawValue,
        hasCompletedOnboarding: Bool = true,
        updatedAt: Date = Date()
    ) {
        self.profileKey = profileKey
        self.displayName = displayName
        self.themeFlavorRaw = themeFlavorRaw
        self.appearancePreferenceRaw = appearancePreferenceRaw
        self.bodyFontSize = bodyFontSize
        self.lineSpacingMultiplier = lineSpacingMultiplier
        self.showRubyAnnotations = showRubyAnnotations
        self.dailyTargetMinutes = dailyTargetMinutes
        self.streakDays = streakDays
        self.preferredAudienceRaw = preferredAudienceRaw
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.updatedAt = updatedAt
    }
}

/// 【职责说明】：SwiftData `ModelContainer` 统一构建工厂，负责磁盘存储初始化与单测内存容器生成。
/// 【设计模式】：工厂模式 (Factory)。
/// 【设计原则】：遵循单一职责原则(SRP)与里氏替换原则(LSP)，真机、模拟器与单元测试共享一致 Schema。
public enum KataruModelContainerFactory {
    /// 获取完整持久化模型架构定义。
    ///
    /// 【业务意图】：集中注册全部 6 个 SwiftData 模型实体。
    /// 【边界条件】：无外部状态依赖，线程安全只读。
    /// 【副作用说明】：无副作用。
    public static func makeSchema() -> Schema {
        Schema(KataruSchemaV1.models)
    }

    /// 创建用于生产环境的磁盘持久化 `ModelContainer`。
    ///
    /// 【业务意图】：在应用 `Application Support` 目录下建立稳定的 SQLite 存储文件。
    /// 【边界条件】：若传入自定义 `storeURL` 则优先使用；若目录不存在则自动创建。
    /// 【副作用说明】：可能创建存储目录及初始化 SQLite 数据库文件。
    public static func makePersistentContainer(storeURL: URL? = nil) throws -> ModelContainer {
        let schema = makeSchema()
        let resolvedURL = try resolveDatabaseURL(customURL: storeURL)
        let configuration = ModelConfiguration(
            "KataruNoteStore",
            schema: schema,
            url: resolvedURL,
            allowsSave: true
        )
        do {
            return try ModelContainer(
                for: schema,
                migrationPlan: KataruMigrationPlan.self,
                configurations: [configuration]
            )
        } catch {
            KataruLogger.storage.error("SwiftData 容器初始化失败，尝试记录并重建错误: \(error.localizedDescription)")
            throw KataruError.persistenceFailure(error.localizedDescription)
        }
    }

    /// 创建纯内存级 `ModelContainer`（专用于单元测试与 SwiftUI 预览）。
    ///
    /// 【业务意图】：提供隔离、高速、无磁盘残留的测试数据库上下文。
    /// 【边界条件】：进程销毁后数据随之释放。
    /// 【副作用说明】：仅在内存中分配 SwiftData 存储空间。
    public static func makeInMemoryContainer() throws -> ModelContainer {
        let schema = makeSchema()
        let configuration = ModelConfiguration(
            "KataruNoteInMemory",
            schema: schema,
            isStoredInMemoryOnly: true,
            allowsSave: true
        )
        return try ModelContainer(
            for: schema,
            configurations: [configuration]
        )
    }

    private static func resolveDatabaseURL(customURL: URL?) throws -> URL {
        if let customURL {
            let parent = customURL.deletingLastPathComponent()
            if !FileManager.default.fileExists(atPath: parent.path) {
                try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
            }
            return customURL
        }
        let appSupport = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let directory = appSupport.appendingPathComponent(AppBuildConfiguration.defaultStoragePrefix, isDirectory: true)
        if !FileManager.default.fileExists(atPath: directory.path) {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        return directory.appendingPathComponent("katarunote_main.store")
    }
}
