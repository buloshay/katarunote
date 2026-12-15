import Foundation
import OSLog

/// 【职责说明】：应用统一领域错误体系（全量地道日语本地化描述）。
/// 【设计模式】：类型化错误枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum KataruError: LocalizedError, Sendable, Equatable {
    case conceptNotFound(UUID)
    case invalidBackupPayload
    case persistenceFailure(String)
    case audioCaptureUnavailable(String)
    case emptyDraftContent
    case exportGenerationFailed(String)

    public var errorDescription: String? {
        switch self {
        case .conceptNotFound:
            return "指定された概念カードが見つかりませんでした。"
        case .invalidBackupPayload:
            return "バックアップデータの形式が正しくありません。JSONファイルをご確認ください。"
        case .persistenceFailure(let detail):
            return "データの保存中に問題が発生しました（\(detail)）。"
        case .audioCaptureUnavailable(let detail):
            return "音声入力が利用できない環境のため、練習シミュレーションモードへ切り替えました（\(detail)）。"
        case .emptyDraftContent:
            return "書き出す本文がまだ入力されていません。"
        case .exportGenerationFailed(let detail):
            return "ドキュメントの書き出しに失敗しました（\(detail)）。"
        }
    }
}

/// 【职责说明】：结构化系统日志工具，分域记录引擎运行与性能耗时。
/// 【设计模式】：外观封装 (Facade)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum KataruLogger {
    public static let nlp = Logger(subsystem: AppBuildConfiguration.bundleIdentifier, category: "JapaneseNLP")
    public static let feynman = Logger(subsystem: AppBuildConfiguration.bundleIdentifier, category: "FeynmanEngine")
    public static let graph = Logger(subsystem: AppBuildConfiguration.bundleIdentifier, category: "GraphEngine")
    public static let storage = Logger(subsystem: AppBuildConfiguration.bundleIdentifier, category: "Persistence")
    public static let ui = Logger(subsystem: AppBuildConfiguration.bundleIdentifier, category: "UI")
}

/// 【职责说明】：面向日语界面与数字组版的格式化辅助工具集。
/// 【设计模式】：无状态工具命名空间。
/// 【设计原则】：遵循代码复用原则(DRY)，所有页面共用一致的日语时间、百分比与字符数格式。
public enum JapaneseFormatters {
    private static let jaLocale = Locale(identifier: "ja_JP")

    /// 将日期格式化为简洁自然的日语月日（例：`12月8日`）。
    public static func shortMonthDay(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = jaLocale
        formatter.dateFormat = "M月d日"
        return formatter.string(from: date)
    }

    /// 将日期格式化为带曜日的完整日语日期（例：`2026年12月8日(火)`）。
    public static func fullDateWithWeekday(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = jaLocale
        formatter.dateFormat = "yyyy年M月d日(E)"
        return formatter.string(from: date)
    }

    /// 将剩余或间隔天数转为地道日语相对表述（例：`今日` / `明日` / `3日後`）。
    public static func relativeIntervalDays(_ days: Int) -> String {
        if days <= 0 { return "今日" }
        if days == 1 { return "明日" }
        return "\(days)日後"
    }

    /// 将秒数格式化为等宽计时器文本（例：`00:48`）。
    public static func timerString(seconds: Int) -> String {
        let clamped = max(0, seconds)
        let mins = clamped / 60
        let secs = clamped % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    /// 将 0.0~1.0 比例格式化为日语整数百分比（例：`72%`）。
    public static func percentageString(_ ratio: Double) -> String {
        let clamped = min(1.0, max(0.0, ratio))
        return "\(Int((clamped * 100.0).rounded()))%"
    }
}
