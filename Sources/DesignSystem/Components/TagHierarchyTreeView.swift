import SwiftUI

/// 【职责说明】：Bear 风格层级标签树节点模型（承载完整 `#親/子/孫` 路径、去重概念计数与子级递归树）。
/// 【设计模式】：组合模式树节点 (Composite Tree Node)。
/// 【设计原则】：遵循单一职责原则(SRP)与 `Sendable` 并发安全契约。
public struct TagTreeNode: Identifiable, Hashable, Sendable {
    public var id: String { fullPath }
    public let segmentName: String
    public let fullPath: String
    public let depth: Int
    public let conceptCount: Int
    public let accentDiscipline: StudyDiscipline?
    public let children: [TagTreeNode]

    /// 【业务意图】：构造树状标签层级节点，承载段名、完整路径、自身挂载计数与子树累计概念数。
    /// 【边界条件】：`children` 默认空数组，`directCount`/`totalCount` 应为非负整数。
    /// 【副作用说明】：纯不可变值类型初始化，无副作用。
    public init(
        segmentName: String,
        fullPath: String,
        depth: Int,
        conceptCount: Int,
        accentDiscipline: StudyDiscipline? = nil,
        children: [TagTreeNode] = []
    ) {
        self.segmentName = segmentName
        self.fullPath = fullPath
        self.depth = depth
        self.conceptCount = conceptCount
        self.accentDiscipline = accentDiscipline
        self.children = children
    }

    public var isLeaf: Bool { children.isEmpty }
}

/// 【职责说明】：将概念集合中扁平的 `#タグ/階層` 字符串解析为去重计数、排序稳定的多层嵌套树。
/// 【设计模式】：建造者 / 树解析器 (Tree Builder)。
/// 【设计原则】：遵循单一职责原则(SRP)，使用 `Set<UUID>` 精确归并概念计数，避免多子标签重复计数。
public enum TagHierarchyTreeBuilder {
    private final class MutableTrieNode {
        let segmentName: String
        let fullPath: String
        let depth: Int
        var conceptIds: Set<UUID> = []
        var disciplines: [StudyDiscipline: Int] = [:]
        var children: [String: MutableTrieNode] = [:]

        init(segmentName: String, fullPath: String, depth: Int) {
            self.segmentName = segmentName
            self.fullPath = fullPath
            self.depth = depth
        }

        func freeze() -> TagTreeNode {
            let dominantDiscipline = disciplines.max(by: { $0.value < $1.value })?.key
            let sortedChildren = children.values
                .map { $0.freeze() }
                .sorted { lhs, rhs in
                    if lhs.conceptCount != rhs.conceptCount {
                        return lhs.conceptCount > rhs.conceptCount
                    }
                    return lhs.segmentName.localizedStandardCompare(rhs.segmentName) == .orderedAscending
                }
            return TagTreeNode(
                segmentName: segmentName,
                fullPath: fullPath,
                depth: depth,
                conceptCount: conceptIds.count,
                accentDiscipline: dominantDiscipline,
                children: sortedChildren
            )
        }
    }

    /// 从概念数组提取嵌套标签树。
    ///
    /// 【业务意图】：同时支持单层标签（`#要補強`）与多层斜杠标签（`#資格/応用情報/セキュリティ`）的树状折叠归类。
    /// 【边界条件】：自动剥离多余空白并兼容未带 `#` 前缀的标签；同一概念在同父分支下只计入一次。
    /// 【副作用说明】：纯函数无副作用。
    public static func buildTree(from concepts: [ConceptUnit]) -> [TagTreeNode] {
        var roots: [String: MutableTrieNode] = [:]

        for concept in concepts {
            for rawTag in concept.tags {
                let normalized = normalizeTag(rawTag)
                guard !normalized.isEmpty else { continue }

                let rawComponents = normalized
                    .trimmingCharacters(in: CharacterSet(charactersIn: "#"))
                    .split(separator: "/")
                    .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty }

                guard !rawComponents.isEmpty else { continue }

                var runningPath = "#"
                var currentMap = roots
                var parentNode: MutableTrieNode? = nil

                for (index, segment) in rawComponents.enumerated() {
                    runningPath += (index == 0 ? segment : "/\(segment)")

                    let node: MutableTrieNode
                    if let existing = currentMap[segment] {
                        node = existing
                    } else {
                        node = MutableTrieNode(segmentName: segment, fullPath: runningPath, depth: index)
                        if let parent = parentNode {
                            parent.children[segment] = node
                        } else {
                            roots[segment] = node
                        }
                    }

                    node.conceptIds.insert(concept.id)
                    node.disciplines[concept.discipline, default: 0] += 1
                    parentNode = node
                    currentMap = node.children
                }
            }
        }

        return roots.values
            .map { $0.freeze() }
            .sorted { lhs, rhs in
                if lhs.conceptCount != rhs.conceptCount {
                    return lhs.conceptCount > rhs.conceptCount
                }
                return lhs.segmentName.localizedStandardCompare(rhs.segmentName) == .orderedAscending
            }
    }

    private static func normalizeTag(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        return trimmed.hasPrefix("#") ? trimmed : "#\(trimmed)"
    }
}

/// 【职责说明】：Bear 风格可折叠嵌套 `#タグ/サブタグ` 侧栏树组件（适配深色侧栏表面与和纸弹窗表面双模式）。
/// 【设计模式】：递归组件视图 (Recursive Composite View)。
/// 【设计原则】：遵循单一职责原则(SRP)与反系统灰白列表红线，全手绘折叠行与垂直导引线。
public struct TagHierarchyTreeView: View {
    @Environment(\.kataruPalette) private var palette
    private let nodes: [TagTreeNode]
    private let totalConceptCount: Int
    private let selectedTagPath: String?
    private let useSidebarSurface: Bool
    private let onSelectTagPath: (String?) -> Void

    @State private var expandedPaths: Set<String>

    /// 初始化 Bear 风格嵌套标签树视图。
    ///
    /// 【业务意图】：在 iPad 左侧边栏和 iPhone 筛选抽屉中提供优雅的多层标签钻取导航。
    /// 【边界条件】：默认自动展开第 0 层根分类节点，支持单点展开/收起子级。
    /// 【副作用说明】：内部维护折叠状态集 `expandedPaths`，点击标签触发 `onSelectTagPath`。
    public init(
        nodes: [TagTreeNode],
        totalConceptCount: Int,
        selectedTagPath: String?,
        useSidebarSurface: Bool = false,
        initiallyExpandedPaths: Set<String>? = nil,
        onSelectTagPath: @escaping (String?) -> Void
    ) {
        self.nodes = nodes
        self.totalConceptCount = totalConceptCount
        self.selectedTagPath = selectedTagPath
        self.useSidebarSurface = useSidebarSurface
        self.onSelectTagPath = onSelectTagPath

        let defaultExpanded = initiallyExpandedPaths ?? Set(nodes.map(\.fullPath))
        self._expandedPaths = State(initialValue: defaultExpanded)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            // 「すべての概念」汇总顶行
            allConceptsRow

            if !nodes.isEmpty {
                Rectangle()
                    .fill(dividerColor)
                    .frame(height: 1)
                    .padding(.vertical, 6)

                Text("階層タグ")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(mutedTextColor)
                    .padding(.horizontal, KataruSpacing.sm)
                    .padding(.bottom, 2)

                ForEach(nodes) { rootNode in
                    TagTreeRowRecursiveView(
                        node: rootNode,
                        selectedTagPath: selectedTagPath,
                        expandedPaths: $expandedPaths,
                        useSidebarSurface: useSidebarSurface,
                        onSelectTagPath: onSelectTagPath
                    )
                }
            }
        }
        .padding(.vertical, KataruSpacing.xs)
    }

    private var allConceptsRow: some View {
        let isSelected = (selectedTagPath == nil || selectedTagPath?.isEmpty == true)
        return Button {
            onSelectTagPath(nil)
        } label: {
            HStack(spacing: KataruSpacing.xs) {
                Image(systemName: "tray.full.fill")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(isSelected ? palette.vermilion : mutedTextColor)
                    .frame(width: 20)

                Text("すべてのノート")
                    .font(.system(size: 14, weight: isSelected ? .bold : .medium))
                    .foregroundStyle(isSelected ? activeTextColor : primaryTextColor)

                Spacer()

                Text("\(totalConceptCount)")
                    .font(KataruTypography.monoMetric(size: 12))
                    .foregroundStyle(isSelected ? palette.vermilion : mutedTextColor)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(
                        Capsule(style: .continuous)
                            .fill(isSelected ? palette.vermilionSoft : badgeBackgroundColor)
                    )
            }
            .padding(.horizontal, KataruSpacing.sm)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                    .fill(isSelected ? selectedRowBackground : Color.clear)
            )
        }
        .buttonStyle(TactilePressButtonStyle())
    }

    private var primaryTextColor: Color {
        useSidebarSurface ? palette.sidebarInk : palette.inkPrimary
    }

    private var activeTextColor: Color {
        useSidebarSurface ? palette.sidebarInk : palette.inkPrimary
    }

    private var mutedTextColor: Color {
        useSidebarSurface ? palette.sidebarInkMuted : palette.inkSecondary
    }

    private var dividerColor: Color {
        useSidebarSurface ? palette.sidebarInkMuted.opacity(0.22) : palette.hairline
    }

    private var badgeBackgroundColor: Color {
        useSidebarSurface ? palette.sidebarInk.opacity(0.09) : palette.sunken
    }

    private var selectedRowBackground: Color {
        useSidebarSurface ? palette.sidebarInk.opacity(0.14) : palette.vermilionSoft
    }
}

private struct TagTreeRowRecursiveView: View {
    @Environment(\.kataruPalette) private var palette
    let node: TagTreeNode
    let selectedTagPath: String?
    @Binding var expandedPaths: Set<String>
    let useSidebarSurface: Bool
    let onSelectTagPath: (String?) -> Void

    var body: some View {
        let isSelected = (selectedTagPath == node.fullPath)
        let isExpanded = expandedPaths.contains(node.fullPath)
        let indent = CGFloat(node.depth) * 14.0

        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                if node.depth > 0 {
                    Spacer().frame(width: indent)
                }

                // 折叠展开钮（仅非叶子节点可交互，叶子节点展示轻量井号指示符）
                if !node.isLeaf {
                    Button {
                        withAnimation(KataruMotion.snappySpring) {
                            if isExpanded {
                                expandedPaths.remove(node.fullPath)
                            } else {
                                expandedPaths.insert(node.fullPath)
                            }
                        }
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(mutedInk)
                            .rotationEffect(.degrees(isExpanded ? 90 : 0))
                            .frame(width: 20, height: 24)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                } else {
                    Text("#")
                        .font(KataruTypography.monoMetric(size: 11.5))
                        .foregroundStyle(accentTone.opacity(0.85))
                        .frame(width: 20, height: 24)
                }

                Button {
                    onSelectTagPath(isSelected ? nil : node.fullPath)
                } label: {
                    HStack(spacing: 6) {
                        if node.depth == 0 {
                            Image(systemName: node.accentDiscipline?.symbolName ?? "number")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(isSelected ? Color(hex: 0xF06A54) : accentTone)
                        }

                        Text(node.segmentName)
                            .font(.system(size: node.depth == 0 ? 13.5 : 13, weight: isSelected ? .bold : .medium))
                            .foregroundStyle(isSelected ? Color(hex: 0xF06A54) : primaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)

                        Spacer(minLength: 4)

                        Text("\(node.conceptCount)")
                            .font(KataruTypography.monoMetric(size: 11))
                            .foregroundStyle(isSelected ? Color(hex: 0xF06A54) : mutedInk)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1.5)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(isSelected ? palette.vermilionSoft : badgeFill)
                            )
                    }
                    .padding(.vertical, 6)
                    .padding(.trailing, KataruSpacing.xs)
                    .contentShape(Rectangle())
                }
                .buttonStyle(TactilePressButtonStyle())
            }
            .padding(.horizontal, KataruSpacing.xs)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                    .fill(isSelected ? selectedRowBg : Color.clear)
            )

            if !node.isLeaf && isExpanded {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(node.children) { child in
                        TagTreeRowRecursiveView(
                            node: child,
                            selectedTagPath: selectedTagPath,
                            expandedPaths: $expandedPaths,
                            useSidebarSurface: useSidebarSurface,
                            onSelectTagPath: onSelectTagPath
                        )
                    }
                }
                .overlay(alignment: .leading) {
                    Rectangle()
                        .fill(guideLineColor)
                        .frame(width: 1)
                        .padding(.leading, indent + 17)
                        .padding(.vertical, 3)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private var primaryInk: Color {
        useSidebarSurface ? palette.sidebarInk : palette.inkPrimary
    }

    private var mutedInk: Color {
        useSidebarSurface ? palette.sidebarInkMuted : palette.inkSecondary
    }

    private var accentTone: Color {
        if useSidebarSurface {
            guard let discipline = node.accentDiscipline else { return palette.sidebarInk.opacity(0.84) }
            switch discipline {
            case .appliedIT: return Color(hex: 0x7EB4EE)
            case .civilAdminLaw: return Color(hex: 0xEC7762)
            case .accountingFinance: return Color(hex: 0xE8B454)
            case .nursingPathology: return Color(hex: 0xEA757A)
            case .physicsStatistics: return Color(hex: 0x62C994)
            case .classicalJapaneseHistory: return Color(hex: 0xD8A76E)
            }
        }
        guard let discipline = node.accentDiscipline else { return palette.indigo }
        return palette.color(for: discipline)
    }

    private var badgeFill: Color {
        useSidebarSurface ? palette.sidebarInk.opacity(0.09) : palette.sunken
    }

    private var selectedRowBg: Color {
        useSidebarSurface ? palette.sidebarInk.opacity(0.14) : palette.vermilionSoft
    }

    private var guideLineColor: Color {
        useSidebarSurface ? palette.sidebarInkMuted.opacity(0.24) : palette.hairline
    }
}

/// 【职责说明】：当前选定层级标签的面包屑快速取消条，便于在窄屏手机上直接回退上级或清空过滤。
/// 【设计模式】：导航辅助条组件。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct TagBreadcrumbStrip: View {
    @Environment(\.kataruPalette) private var palette
    private let activeTagPath: String
    private let onSelectTagPath: (String?) -> Void

    /// 【业务意图】：初始化标签层级面包屑导航条，按 `/` 拆分激活路径支持逐级向上回退筛选。
    /// 【边界条件】：传入空路径时仍展示根级别“すべて”重置芯片；点击末级标签允许清除或保持当前选择。
    /// 【副作用说明】：纯视图值构造，点击段节点时回调通知上层调整筛选路径。
    public init(activeTagPath: String, onSelectTagPath: @escaping (String?) -> Void) {
        self.activeTagPath = activeTagPath
        self.onSelectTagPath = onSelectTagPath
    }

    public var body: some View {
        let segments = activeTagPath
            .trimmingCharacters(in: CharacterSet(charactersIn: "#"))
            .split(separator: "/")
            .map(String.init)

        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                Button {
                    onSelectTagPath(nil)
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(palette.vermilion)
                }
                .buttonStyle(.plain)

                ForEach(Array(segments.enumerated()), id: \.offset) { idx, segment in
                    let prefixPath = "#" + segments.prefix(idx + 1).joined(separator: "/")
                    let isLast = (idx == segments.count - 1)

                    if idx > 0 {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(palette.inkTertiary)
                    }

                    Button {
                        onSelectTagPath(prefixPath)
                    } label: {
                        Text(idx == 0 ? "#\(segment)" : segment)
                            .font(KataruTypography.tagBadge())
                            .fontWeight(isLast ? .bold : .medium)
                            .foregroundStyle(isLast ? palette.vermilion : palette.inkSecondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(isLast ? palette.vermilionSoft : palette.sunken)
                            )
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }
            }
            .padding(.horizontal, KataruSpacing.xs)
        }
    }
}

/// 【职责说明】：支持横向流式自动换行、点击筛选及增删编辑的 `#タグ` 云组件（适配概念详情面板与编辑器页头）。
/// 【设计模式】：标签流式编辑视图。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct TagEditableChipCloud: View {
    @Environment(\.kataruPalette) private var palette
    private let tags: [String]
    private let disciplineTone: Color?
    private let onSelectTag: ((String) -> Void)?
    private let onRemoveTag: ((String) -> Void)?
    private let onAddTag: ((String) -> Void)?

    @State private var draftNewTag: String = ""
    @State private var isAdding: Bool = false

    /// 【业务意图】：初始化可编辑标签芯片流式云视图，展示概念关联标签并可选暴露移除交互按钮。
    /// 【边界条件】：`disciplineTone` 为 `nil` 时回退主题靛蓝色调；未传 `onRemove` 时渲染为只读标签芯片。
    /// 【副作用说明】：纯视图值构造，无副作用。
    public init(
        tags: [String],
        disciplineTone: Color? = nil,
        onSelectTag: ((String) -> Void)? = nil,
        onRemoveTag: ((String) -> Void)? = nil,
        onAddTag: ((String) -> Void)? = nil
    ) {
        self.tags = tags
        self.disciplineTone = disciplineTone
        self.onSelectTag = onSelectTag
        self.onRemoveTag = onRemoveTag
        self.onAddTag = onAddTag
    }

    public var body: some View {
        let tone = disciplineTone ?? palette.indigo

        FlowTagWrapLayout(horizontalSpacing: 6, verticalSpacing: 6) {
            ForEach(tags, id: \.self) { tag in
                HStack(spacing: 4) {
                    Button {
                        onSelectTag?(tag)
                    } label: {
                        Text(tag.hasPrefix("#") ? tag : "#\(tag)")
                            .font(KataruTypography.tagBadge())
                            .foregroundStyle(tone)
                    }
                    .buttonStyle(.plain)
                    .disabled(onSelectTag == nil)

                    if let onRemoveTag {
                        Button {
                            onRemoveTag(tag)
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(palette.inkTertiary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(tag)を削除")
                    }
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 4.5)
                .background(
                    Capsule(style: .continuous)
                        .fill(tone.opacity(palette.isDark ? 0.18 : 0.10))
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(tone.opacity(0.32), lineWidth: 0.8)
                        )
                )
            }

            if let onAddTag {
                if isAdding {
                    HStack(spacing: 4) {
                        TextField("#新しいタグ", text: $draftNewTag)
                            .font(KataruTypography.tagBadge())
                            .foregroundStyle(palette.inkPrimary)
                            .frame(minWidth: 80, maxWidth: 140)
                            .onSubmit {
                                commitTag(using: onAddTag)
                            }
                        Button {
                            commitTag(using: onAddTag)
                        } label: {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 13))
                                .foregroundStyle(palette.evergreen)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule(style: .continuous)
                            .fill(palette.sunken)
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(palette.indigo, lineWidth: 1)
                            )
                    )
                } else {
                    Button {
                        isAdding = true
                    } label: {
                        Label("タグ追加", systemImage: "plus")
                            .font(KataruTypography.tagBadge())
                            .foregroundStyle(palette.inkSecondary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4.5)
                            .background(
                                Capsule(style: .continuous)
                                    .strokeBorder(palette.hairline, style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func commitTag(using onAddTag: (String) -> Void) {
        let cleaned = draftNewTag.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleaned.isEmpty {
            let formatted = cleaned.hasPrefix("#") ? cleaned : "#\(cleaned)"
            onAddTag(formatted)
        }
        draftNewTag = ""
        isAdding = false
    }
}

private struct FlowTagWrapLayout: Layout {
    let horizontalSpacing: CGFloat
    let verticalSpacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = (proposal.width?.isFinite == true && (proposal.width ?? 0) > 20) ? (proposal.width ?? 320) : 320
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxUsedWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxW {
                x = 0
                y += rowHeight + verticalSpacing
                rowHeight = 0
            }
            x += (x > 0 ? horizontalSpacing : 0) + size.width
            rowHeight = max(rowHeight, size.height)
            maxUsedWidth = max(maxUsedWidth, x)
        }
        return CGSize(width: proposal.width ?? maxUsedWidth, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let maxW = bounds.width > 20 ? bounds.width : 320
        var x: CGFloat = bounds.minX
        var y: CGFloat = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX && (x - bounds.minX) + size.width > maxW {
                x = bounds.minX
                y += rowHeight + verticalSpacing
                rowHeight = 0
            }
            subview.place(
                at: CGPoint(x: x, y: y),
                anchor: .topLeading,
                proposal: ProposedViewSize(size)
            )
            x += size.width + horizontalSpacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
