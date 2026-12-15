import Foundation
import SwiftData

/// 【职责说明】：KataruNote 应用唯一组合根（Composition Root）与依赖解析容器，统一组装全部算法引擎、持久化仓库与多感官反馈。
/// 【设计模式】：依赖注入容器 (Dependency Injection Container) + 外观组装 (Composition Root)。
/// 【设计原则】：遵循依赖倒置原则(DIP)与迪米特法则(LoD)，隔离底层具体实现与高层 UI 特性模块。
@MainActor
public final class KataruAppContainer: DependencyResolving {
    public let textAnalyzer: IJapaneseTextAnalyzer
    public let tripleFilter: IFeynmanTripleFilter
    public let socraticCoach: ISocraticCoach
    public let analogyEvaluator: AnalogyQualityEvaluator
    public let stateMachine: FeynmanStateMachine
    public let graphLayoutEngine: IGraphLayoutEngine
    public let graphLayoutCoordinator: GraphLayoutCoordinator
    public let graphTopologyAnalyzer: IGraphTopologyAnalyzer
    public let detailedTopologyAnalyzer: GraphTopologyAnalyzer
    public let blindSpotHeatmapEngine: BlindSpotHeatmapEngine
    public let brokenGraphChallengeGenerator: BrokenGraphChallengeGenerator
    public let bezierEdgeRouter: BezierEdgeRouter
    public let viewportTransformEngine: ViewportTransformEngine
    public let fsrsScheduler: IFSRSScheduler
    public let fsrsEngine: FSRS5SchedulerEngine
    public let forgettingCurveSampler: ForgettingCurveSampler
    public let leechAndRhythmAnalyzer: LeechAndRhythmAnalyzer
    public let markdownParser: JapaneseMarkdownAstParser
    public let markdownHighlighter: MarkdownSyntaxHighlighter
    public let pdfDocumentEngine: PDFStudyDocumentEngine
    public let documentExporter: IDocumentExporter
    public let speechService: ISpeechCoachingService
    public let concreteSpeechService: SimulatorSafeSpeechCoachingService
    public let pitchPacingEngine: ElevatorPitchPacingEngine
    public let repository: IConceptRepository
    public let concreteRepository: SwiftDataConceptRepository
    public let haptics: IHapticFeedbackEngine
    public let eventBus: IDomainEventBus
    public let commandStack: UndoableCommandStack
    public let modelContainer: ModelContainer
    /// 当持久化存储初始化异常并降级至临时内存模式时的日语恢复提示；正常启动为 `nil`。
    public let storageRecoveryNotice: String?

    /// 使用默认磁盘存储容器或自定义容器初始化全部依赖图。
    ///
    /// 【业务意图】：保证生产端与自动化测试环境共用完全一致的注入装配链路。
    /// 【边界条件】：若磁盘 SwiftData 容器创建失败，依次优雅降级至标准内存容器或空 Schema 内存容器并记录日语恢复提示，绝不触发 `fatalError` 闪退。
    /// 【副作用说明】：初始化数据库容器与词法/检索索引。
    public init(inMemory: Bool = false) {
        let resolvedContainer: ModelContainer
        let recoveryNotice: String?
        do {
            if inMemory {
                resolvedContainer = try KataruModelContainerFactory.makeInMemoryContainer()
            } else {
                resolvedContainer = try KataruModelContainerFactory.makePersistentContainer()
            }
            recoveryNotice = nil
        } catch {
            KataruLogger.storage.error("永続ストア初期化に失敗したためインメモリへ切替: \(error.localizedDescription)")
            if let fallbackInMemory = try? KataruModelContainerFactory.makeInMemoryContainer() {
                resolvedContainer = fallbackInMemory
                recoveryNotice = "保存領域の初期化に失敗したため、一時メモリ保存モードで起動しました。大切な記録は設定からJSONバックアップを書き出してください。"
            } else {
                KataruLogger.storage.error("標準インメモリコンテナの生成にも失敗したため空スキーマ構成へ切替します。")
                resolvedContainer = Self.makeEmergencyEmptyContainer()
                recoveryNotice = "データベースの復旧中に問題が発生したため、安全な一時閲覧モードで起動しました。"
            }
        }
        self.modelContainer = resolvedContainer
        self.storageRecoveryNotice = recoveryNotice

        let bus = DomainEventBus()
        self.eventBus = bus
        self.commandStack = UndoableCommandStack(maxHistoryCount: 60)

        let analyzer = JapaneseTextAnalyzer()
        self.textAnalyzer = analyzer
        self.tripleFilter = FeynmanTripleFilterEngine(textAnalyzer: analyzer)
        self.socraticCoach = SocraticCoachEngine(textAnalyzer: analyzer)
        self.analogyEvaluator = AnalogyQualityEvaluator()
        self.stateMachine = FeynmanStateMachine()

        let layoutCoordinator = GraphLayoutCoordinator()
        self.graphLayoutCoordinator = layoutCoordinator
        self.graphLayoutEngine = layoutCoordinator
        let topoAnalyzer = GraphTopologyAnalyzer()
        self.detailedTopologyAnalyzer = topoAnalyzer
        self.graphTopologyAnalyzer = topoAnalyzer
        self.blindSpotHeatmapEngine = BlindSpotHeatmapEngine()
        self.brokenGraphChallengeGenerator = BrokenGraphChallengeGenerator()
        self.bezierEdgeRouter = BezierEdgeRouter()
        self.viewportTransformEngine = ViewportTransformEngine()

        let scheduler = FSRS5SchedulerEngine()
        self.fsrsEngine = scheduler
        self.fsrsScheduler = scheduler
        self.forgettingCurveSampler = ForgettingCurveSampler(scheduler: scheduler)
        self.leechAndRhythmAnalyzer = LeechAndRhythmAnalyzer()

        self.markdownParser = JapaneseMarkdownAstParser()
        self.markdownHighlighter = MarkdownSyntaxHighlighter()
        self.pdfDocumentEngine = PDFStudyDocumentEngine()
        self.documentExporter = DocumentExportCoordinator()

        let speech = SimulatorSafeSpeechCoachingService()
        self.concreteSpeechService = speech
        self.speechService = speech
        self.pitchPacingEngine = ElevatorPitchPacingEngine()

        let repo = SwiftDataConceptRepository(
            modelContext: resolvedContainer.mainContext,
            eventBus: bus
        )
        self.concreteRepository = repo
        self.repository = repo
        self.haptics = KataruHapticEngine()
    }

    /// 构建最小空 Schema 纯内存容器，作为磁盘存储与标准 Schema 内存容器均失败时的兜底方案。
    ///
    /// 【业务意图】：彻底消除启动期 `fatalError`，保证应用在极端损坏环境下仍能打开安全界面。
    /// 【边界条件】：不注册任何持久化实体，仅作 `ModelContainer` 最小占位实例使用。
    /// 【副作用说明】：仅在内存中创建空 SwiftData 容器。
    private static func makeEmergencyEmptyContainer() -> ModelContainer {
        do {
            return try ModelContainer(
                for: Schema([]),
                configurations: [ModelConfiguration(isStoredInMemoryOnly: true)]
            )
        } catch {
            KataruLogger.storage.fault("最小空スキーマコンテナの初期化に異常が発生しました: \(error.localizedDescription)")
            return try! ModelContainer(
                for: Schema([]),
                configurations: [ModelConfiguration(isStoredInMemoryOnly: true)]
            )
        }
    }
}
