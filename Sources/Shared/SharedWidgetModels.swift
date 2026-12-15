import Foundation

/// 【职责说明】：主应用与 WidgetKit 小组件共享的今日学习快照模型。
/// 【设计模式】：数据传输对象 (DTO) + App Group 轻量桥接。
/// 【设计原则】：遵循接口隔离原则(ISP)与最小知识原则(LoD)，仅传递小组件渲染所需的最小纯值字段，避免 Widget 依赖 SwiftData 主库。
public struct SharedWidgetSnapshot: Codable, Sendable, Equatable {
    /// 当日待复盘的概念数量。
    public let dueReviewCount: Int
    /// 已经达到 L3（自由自在）掌握等级的概念总数。
    public let masteredL3Count: Int
    /// 词库中的总概念卡片数量。
    public let totalConceptCount: Int
    /// 连续学习天数（ストリーク）。
    public let streakDays: Int
    /// 今日推荐进行“白纸费曼讲解”的核心概念名称（日语）。
    public let featuredConceptTitle: String
    /// 今日推荐概念所属学科名称（日语）。
    public let featuredDisciplineTitle: String
    /// 今日推荐概念当前的费曼提问提示语（日语）。
    public let featuredPromptQuestion: String
    /// 当前用户的掌握度等级标签（例如 `L2 因果閉環`）。
    public let featuredMasteryLabel: String
    /// 快照生成的 UTC 时间戳。
    public let updatedAt: Date

    /// 初始化共享小组件快照。
    ///
    /// 【业务意图】：构建不可变跨进程快照供主应用写入、Widget 读取。
    /// 【边界条件】：所有数值均会钳制在非负合法区间。
    /// 【副作用说明】：无副作用。
    public init(
        dueReviewCount: Int,
        masteredL3Count: Int,
        totalConceptCount: Int,
        streakDays: Int,
        featuredConceptTitle: String,
        featuredDisciplineTitle: String,
        featuredPromptQuestion: String,
        featuredMasteryLabel: String,
        updatedAt: Date = Date()
    ) {
        self.dueReviewCount = max(0, dueReviewCount)
        self.masteredL3Count = max(0, masteredL3Count)
        self.totalConceptCount = max(0, totalConceptCount)
        self.streakDays = max(0, streakDays)
        self.featuredConceptTitle = featuredConceptTitle
        self.featuredDisciplineTitle = featuredDisciplineTitle
        self.featuredPromptQuestion = featuredPromptQuestion
        self.featuredMasteryLabel = featuredMasteryLabel
        self.updatedAt = updatedAt
    }

    /// 计算整体 L3 精通率（0.0 ~ 1.0）。
    ///
    /// 【业务意图】：为 Widget 环形仪表盘提供规范化进度比率。
    /// 【边界条件】：当 `totalConceptCount <= 0` 时安全返回 0.0。
    /// 【副作用说明】：无副作用。
    public var masteryRatio: Double {
        guard totalConceptCount > 0 else { return 0.0 }
        return min(1.0, max(0.0, Double(masteredL3Count) / Double(totalConceptCount)))
    }

    /// 首次安装或尚未写入共享容器时的地道日语默认展示快照。
    public static let fallbackSample = SharedWidgetSnapshot(
        dueReviewCount: 4,
        masteredL3Count: 7,
        totalConceptCount: 18,
        streakDays: 6,
        featuredConceptTitle: "公開鍵暗号と電子署名",
        featuredDisciplineTitle: "応用情報・IT設計",
        featuredPromptQuestion: "なぜ暗号化と署名で「使う鍵の向き」が逆になるのか、専門用語なしで説明できますか？",
        featuredMasteryLabel: "L2 因果閉環"
    )
}

/// 【职责说明】：主应用与 Widget 之间通过共享容器或标准 UserDefaults 进行快照读写的门面工具。
/// 【设计模式】：外观模式 (Facade)。
/// 【设计原则】：遵循里氏替换原则(LSP)，在无付费签名的模拟器环境自动回退到标准域读写而绝不崩溃。
public enum SharedWidgetStore {
    /// App Group 标识符。
    public static let appGroupIdentifier = "group.jp.katarunote.shared"
    /// 存储快照 JSON 的键名。
    private static let snapshotStorageKey = "katarunote.widget.snapshot.v1"

    /// 写入最新的学习进度快照。
    ///
    /// 【业务意图】：主应用状态变更后将统计数据同步给桌面小组件。
    /// 【边界条件】：编码失败时静默忽略，不影响主业务流程。
    /// 【副作用说明】：写入 App Group `UserDefaults`（不可用时回退至 `.standard`）。
    public static func save(_ snapshot: SharedWidgetSnapshot) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(snapshot) else { return }
        let defaults = UserDefaults(suiteName: appGroupIdentifier) ?? .standard
        defaults.set(data, forKey: snapshotStorageKey)
    }

    /// 读取最新的学习进度快照。
    ///
    /// 【业务意图】：为 WidgetKit TimelineProvider 提供最新日语学习状态。
    /// 【边界条件】：若尚未持久化或解码失败，返回 `SharedWidgetSnapshot.fallbackSample`。
    /// 【副作用说明】：只读访问 `UserDefaults`。
    public static func load() -> SharedWidgetSnapshot {
        let defaults = UserDefaults(suiteName: appGroupIdentifier) ?? .standard
        guard let data = defaults.data(forKey: snapshotStorageKey) else {
            return .fallbackSample
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode(SharedWidgetSnapshot.self, from: data)) ?? .fallbackSample
    }
}
