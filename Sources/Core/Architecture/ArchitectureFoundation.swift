import Foundation

/// 【职责说明】：统一异步/同步业务用例基础契约，隔离表示层与领域/引擎编排细节。
/// 【设计模式】：用例交互器模式 (Interactor / UseCase)。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)。
public protocol UseCaseProtocol {
    associatedtype Input: Sendable
    associatedtype Output: Sendable
    func execute(_ input: Input) async throws -> Output
}

/// 【职责说明】：应用依赖注入解析容器协议。
/// 【设计模式】：服务定位 / 装配容器 (Composition Root Container)。
/// 【设计原则】：遵循依赖倒置原则(DIP)，向 Feature 模块暴露抽象协议而非具体持久化实现。
@MainActor
public protocol DependencyResolving: AnyObject {
    var textAnalyzer: IJapaneseTextAnalyzer { get }
    var tripleFilter: IFeynmanTripleFilter { get }
    var socraticCoach: ISocraticCoach { get }
    var graphLayoutEngine: IGraphLayoutEngine { get }
    var graphTopologyAnalyzer: IGraphTopologyAnalyzer { get }
    var fsrsScheduler: IFSRSScheduler { get }
    var speechService: ISpeechCoachingService { get }
    var documentExporter: IDocumentExporter { get }
    var repository: IConceptRepository { get }
    var haptics: IHapticFeedbackEngine { get }
    var eventBus: IDomainEventBus { get }
}

/// 【职责说明】：独立打包关联防护与应用元信息配置常量。
/// 【设计模式】：配置只读命名空间。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum AppBuildConfiguration {
    public static let bundleIdentifier = "jp.katarunote.app"
    public static let deepLinkScheme = "katarunote"
    public static let defaultStoragePrefix = "katarunote_v1"
    public static let maxDraftRevisionHistory = 30
    public static let maxOralDurationSeconds = 60
}
