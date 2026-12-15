import Foundation

/// 【职责说明】：可撤销/重做用户操作命令协议。
/// 【设计模式】：命令模式 (Command)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)。
@MainActor
public protocol UndoableCommand: AnyObject {
    /// 用于 UI 工具栏与操作提示的日语命令名称（如「ノード移動」「関係線の追加」）。
    var japaneseActionTitle: String { get }
    /// 正向执行操作。
    func execute()
    /// 撤销回退操作。
    func undo()
}

/// 【职责说明】：支持最多历史容量上限与状态观察的通用撤销/重做命令栈管理器。
/// 【设计模式】：命令模式调度器 (Command Invoker)。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)。
@Observable
@MainActor
public final class UndoableCommandStack {
    private var undoStack: [UndoableCommand] = []
    private var redoStack: [UndoableCommand] = []
    private let maxHistoryCount: Int

    public private(set) var canUndo: Bool = false
    public private(set) var canRedo: Bool = false
    public private(set) var latestActionLabel: String = ""

    public init(maxHistoryCount: Int = 50) {
        self.maxHistoryCount = max(5, maxHistoryCount)
    }

    /// 执行一条新命令并压入撤销栈，同时清空重做栈。
    ///
    /// 【业务意图】：统一封装图谱拖拽、节点增删及文字改动以便支持原子撤销。
    /// 【边界条件】：超出 `maxHistoryCount` 时移除最旧的一条历史命令。
    /// 【副作用说明】：触发命令的 `execute()` 并更新可观测状态属性。
    public func perform(_ command: UndoableCommand) {
        command.execute()
        undoStack.append(command)
        if undoStack.count > maxHistoryCount {
            undoStack.removeFirst()
        }
        redoStack.removeAll()
        syncObservableFlags()
    }

    /// 撤销栈顶命令。
    public func undo() {
        guard let command = undoStack.popLast() else { return }
        command.undo()
        redoStack.append(command)
        syncObservableFlags()
    }

    /// 重做栈顶命令。
    public func redo() {
        guard let command = redoStack.popLast() else { return }
        command.execute()
        undoStack.append(command)
        syncObservableFlags()
    }

    /// 清空当前上下文历史（例如切换概念图谱时）。
    public func clear() {
        undoStack.removeAll()
        redoStack.removeAll()
        syncObservableFlags()
    }

    private func syncObservableFlags() {
        canUndo = !undoStack.isEmpty
        canRedo = !redoStack.isEmpty
        latestActionLabel = undoStack.last?.japaneseActionTitle ?? ""
    }
}

/// 【职责说明】：基于闭包快照的通用可撤销值变更命令，避免每个简单字段编辑都编写样板子类。
/// 【设计模式】：闭包参数化命令 (Parameterized Command)。
/// 【设计原则】：遵循代码复用原则，消除重复命令样板代码。
@MainActor
public final class SnapshotMutationCommand<State: Sendable>: UndoableCommand {
    public let japaneseActionTitle: String
    private let beforeState: State
    private let afterState: State
    private let applyBlock: @MainActor (State) -> Void

    public init(
        title: String,
        before: State,
        after: State,
        apply: @escaping @MainActor (State) -> Void
    ) {
        self.japaneseActionTitle = title
        self.beforeState = before
        self.afterState = after
        self.applyBlock = apply
    }

    public func execute() {
        applyBlock(afterState)
    }

    public func undo() {
        applyBlock(beforeState)
    }
}
