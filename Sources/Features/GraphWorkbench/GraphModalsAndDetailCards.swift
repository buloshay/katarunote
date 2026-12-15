import SwiftUI

/// 【职责说明】：选中图谱节点后在底部/侧边滑出的精致概念详情浮层卡（展示核心命题、因果检查点、盲点风险系数与直达「執筆工房」入口）。
/// 【设计模式】：浮层检视面板 (Inspector Overlay Card)。
/// 【设计原则】：遵循单一职责原则(SRP)与全量语义调色板约束（`palette.onAccentInk` 零硬编码白）。
public struct GraphSelectedNodeFloatingCard: View {
    @Environment(\.kataruPalette) private var palette

    private let node: GraphNode
    private let linkedConcept: ConceptUnit?
    private let connectedNodeTitles: [String]
    private let nodeHeat: NodeBlindSpotHeat?
    private let nodeMetrics: NodeStructuralMetrics?
    private let showRuby: Bool
    private let isExpanded: Bool

    private let onToggleExpanded: () -> Void
    private let onClose: () -> Void
    private let onOpenStudio: () -> Void
    private let onFocusNode: () -> Void
    private let onStartConnectEdge: () -> Void

    /// 初始化节点详情浮层卡片。
    ///
    /// 【业务意图】：选中任意卡片后立刻呈现核心因果命题、检查点达标度、盲点风险指数，并支持一键进入「執筆工房」。
    /// 【边界条件】：兼容独立概念子节点（`linkedConcept == nil`），自动退回展示邻接关联语境与创建笔记按钮。
    /// 【副作用说明】：纯视图渲染，动作转发外层回调。
    public init(
        node: GraphNode,
        linkedConcept: ConceptUnit?,
        connectedNodeTitles: [String],
        nodeHeat: NodeBlindSpotHeat?,
        nodeMetrics: NodeStructuralMetrics?,
        showRuby: Bool,
        isExpanded: Bool,
        onToggleExpanded: @escaping () -> Void,
        onClose: @escaping () -> Void,
        onOpenStudio: @escaping () -> Void,
        onFocusNode: @escaping () -> Void,
        onStartConnectEdge: @escaping () -> Void
    ) {
        self.node = node
        self.linkedConcept = linkedConcept
        self.connectedNodeTitles = connectedNodeTitles
        self.nodeHeat = nodeHeat
        self.nodeMetrics = nodeMetrics
        self.showRuby = showRuby
        self.isExpanded = isExpanded
        self.onToggleExpanded = onToggleExpanded
        self.onClose = onClose
        self.onOpenStudio = onOpenStudio
        self.onFocusNode = onFocusNode
        self.onStartConnectEdge = onStartConnectEdge
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            headerRow

            if isExpanded {
                thesisAndMetricsSection
                checkpointAndRiskSection
                footerActionButtons
            }
        }
        .padding(KataruSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                        .fill(palette.surfaceElevated.opacity(palette.isDark ? 0.84 : 0.92))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 1.0)
                )
        )
        .shadow(color: palette.shadowColor.opacity(1.25), radius: 18, x: 0, y: 8)
    }

    private var headerRow: some View {
        HStack(alignment: .center, spacing: 8) {
            MasteryStampView(mastery: node.masteryLevel, style: .compactPill)

            RubyJapaneseTextView(
                (linkedConcept?.rubyTitle.isEmpty == false ? linkedConcept!.rubyTitle : node.title),
                showRuby: showRuby,
                fontSize: 16.0,
                fontDesign: .serif,
                baseWeight: .bold,
                textColor: palette.inkPrimary,
                lineSpacing: 3
            )

            Spacer(minLength: 4)

            if let role = nodeMetrics?.role {
                Text(role.japaneseLabel)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(palette.indigoReadable)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule(style: .continuous).fill(palette.indigoSoft))
                    .lineLimit(1)
            }

            Button(action: onToggleExpanded) {
                Image(systemName: isExpanded ? "chevron.down" : "chevron.up")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(palette.inkSecondary)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(palette.sunken))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isExpanded ? "詳細を折りたたむ" : "詳細を展開する")

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(palette.inkTertiary)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(palette.sunken))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("選択を閉じる")
        }
    }

    private var thesisAndMetricsSection: some View {
        let thesisText: String = {
            if let thesis = linkedConcept?.coreThesis, !thesis.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return thesis
            }
            if !node.subtitle.isEmpty {
                let neighbors = connectedNodeTitles.isEmpty ? "" : "（関連：\(connectedNodeTitles.prefix(3).joined(separator: "・"))）"
                return "\(node.subtitle)\(neighbors)"
            }
            return "この概念カードの中心命題を執筆工房で言語化しましょう。"
        }()

        return RubyJapaneseTextView(
            thesisText,
            showRuby: showRuby,
            fontSize: 13,
            baseWeight: .regular,
            textColor: palette.inkSecondary,
            lineSpacing: 4,
            paragraphSpacing: 4
        )
        .editorialCallout(accentColor: palette.color(for: node.masteryLevel))
    }

    private var checkpointAndRiskSection: some View {
        let checkpoints = linkedConcept?.checkpoints ?? []
        let doneCount = checkpoints.filter(\.isSatisfied).count
        let heatPct = Int(((nodeHeat?.combinedHeatIntensity ?? (node.masteryLevel <= .l1JargonEcho ? 0.65 : 0.12)) * 100.0).rounded())
        let heatTone: KataruSemanticTone = heatPct >= 65 ? .crimson : (heatPct >= 38 ? .ochre : .evergreen)

        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: KataruSpacing.xs) {
                if !checkpoints.isEmpty {
                    KataruMetricPill(
                        label: "因果チェック",
                        valueText: "\(doneCount)/\(checkpoints.count) 達成",
                        systemIcon: "checklist",
                        tone: doneCount == checkpoints.count ? .evergreen : .indigo,
                        compact: true
                    )
                }

                KataruMetricPill(
                    label: "盲点リスク",
                    valueText: "\(heatPct)%",
                    systemIcon: heatPct >= 42 ? "flame.fill" : "shield.checkmark.fill",
                    tone: heatTone,
                    compact: true
                )

                if let blast = nodeHeat?.downstreamBlastRadiusCount, blast > 0 {
                    KataruMetricPill(
                        label: "下流波及",
                        valueText: "\(blast)件",
                        systemIcon: "arrow.triangle.branch",
                        tone: .neutral,
                        compact: true
                    )
                }
            }

            if let reason = nodeHeat?.japaneseRiskReason, !reason.isEmpty {
                Text(reason)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(heatPct >= 42 ? palette.crimson : palette.inkTertiary)
                    .lineLimit(2)
            }
        }
    }

    private var footerActionButtons: some View {
        HStack(spacing: KataruSpacing.xs) {
            Button(action: onFocusNode) {
                HStack(spacing: 4) {
                    Image(systemName: "scope")
                        .font(.system(size: 11.5, weight: .semibold))
                    Text("中央に固定")
                        .font(.system(size: 11.5, weight: .semibold))
                }
                .foregroundStyle(palette.inkPrimary)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(
                    Capsule(style: .continuous)
                        .fill(palette.sunken)
                        .overlay(Capsule(style: .continuous).strokeBorder(palette.hairline, lineWidth: 0.9))
                )
            }
            .buttonStyle(TactilePressButtonStyle())

            Button(action: onStartConnectEdge) {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.up.right.circle")
                        .font(.system(size: 11.5, weight: .semibold))
                    Text("関係線")
                        .font(.system(size: 11.5, weight: .semibold))
                }
                .foregroundStyle(palette.indigo)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(
                    Capsule(style: .continuous)
                        .fill(palette.indigoSoft)
                        .overlay(Capsule(style: .continuous).strokeBorder(palette.indigo.opacity(0.35), lineWidth: 0.9))
                )
            }
            .buttonStyle(TactilePressButtonStyle())

            Spacer(minLength: 4)

            Button(action: onOpenStudio) {
                HStack(spacing: 5) {
                    Image(systemName: "pencil.line")
                        .font(.system(size: 11.5, weight: .bold))
                    Text(linkedConcept != nil ? "執筆工房で開く" : "ノートを作成して執筆")
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundStyle(palette.onAccentInk)
                .padding(.horizontal, 13)
                .padding(.vertical, 7.5)
                .background(Capsule(style: .continuous).fill(palette.vermilion))
            }
            .buttonStyle(TactilePressButtonStyle())
        }
    }
}

/// 【职责说明】：选中图谱有向边后滑出的关系线操作浮层卡（支持语义修订、反转指向与撤销安全删除）。
/// 【设计模式】：上下文浮层卡 (Edge Inspector Card)。
/// 【设计原则】：遵循单一职责原则(SRP)与双模式可读性规范。
public struct GraphSelectedEdgeFloatingCard: View {
    @Environment(\.kataruPalette) private var palette
    private let edge: GraphEdge
    private let sourceTitle: String
    private let targetTitle: String
    private let fragility: EdgeFragilityHeat?
    private let onEdit: () -> Void
    private let onReverse: () -> Void
    private let onDelete: () -> Void
    private let onClose: () -> Void

    /// 初始化边检视浮层卡片。
    ///
    /// 【业务意图】：用户点中画布任意贝塞尔连线时展示因果两端与关系注解，并提供修改/反转/删除入口。
    /// 【边界条件】：自环边自动禁用「向き反転」防止无效操作。
    /// 【副作用说明】：纯视图渲染，动作交由回调命令栈处理。
    public init(
        edge: GraphEdge,
        sourceTitle: String,
        targetTitle: String,
        fragility: EdgeFragilityHeat?,
        onEdit: @escaping () -> Void,
        onReverse: @escaping () -> Void,
        onDelete: @escaping () -> Void,
        onClose: @escaping () -> Void
    ) {
        self.edge = edge
        self.sourceTitle = sourceTitle
        self.targetTitle = targetTitle
        self.fragility = fragility
        self.onEdit = onEdit
        self.onReverse = onReverse
        self.onDelete = onDelete
        self.onClose = onClose
    }

    public var body: some View {
        let relationTone = palette.color(for: edge.relationType)
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack(spacing: 8) {
                Text(edge.relationType.japaneseLabel)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(palette.onAccentInk)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3.5)
                    .background(Capsule(style: .continuous).fill(relationTone))

                if let fragility, fragility.isFragileConduit {
                    let pct = Int((fragility.transmittedRiskWeight * 100).rounded())
                    Text("脆弱伝播 \(pct)%")
                        .font(KataruTypography.monoMetric(size: 10.5))
                        .foregroundStyle(palette.crimson)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule(style: .continuous).fill(palette.crimsonSoft))
                }

                Spacer()

                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(palette.inkTertiary)
                        .frame(width: 26, height: 26)
                        .background(Circle().fill(palette.sunken))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 6) {
                Text(sourceTitle)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(1)
                Image(systemName: "arrow.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(relationTone)
                Text(targetTitle)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(1)
            }

            if !edge.annotation.isEmpty {
                Text(edge.annotation)
                    .font(.system(size: 12))
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(2)
            }

            HStack(spacing: KataruSpacing.xs) {
                Button(action: onEdit) {
                    Label("編集", systemImage: "slider.horizontal.3")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(palette.indigo)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule(style: .continuous).fill(palette.indigoSoft))
                }
                .buttonStyle(TactilePressButtonStyle())

                if edge.sourceNodeId != edge.targetNodeId {
                    Button(action: onReverse) {
                        Label("向きを反転", systemImage: "arrow.left.arrow.right")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(palette.inkPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule(style: .continuous).fill(palette.sunken))
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }

                Spacer()

                Button(action: onDelete) {
                    Label("削除", systemImage: "trash")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(palette.crimson)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule(style: .continuous).fill(palette.crimsonSoft))
                }
                .buttonStyle(TactilePressButtonStyle())
            }
        }
        .padding(KataruSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                        .fill(palette.surfaceElevated.opacity(palette.isDark ? 0.85 : 0.93))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 1.0)
                )
        )
        .shadow(color: palette.shadowColor.opacity(1.2), radius: 16, x: 0, y: 6)
    }
}

/// 【职责说明】：新建或编辑 2D 概念图谱有向关系边的全定制和纸弹窗（支持源/目标选择、方向互换、6 类线型预览及日语注记快捷模板）。
/// 【设计模式】：模态表单视图 (Modal Sheet)。
/// 【设计原则】：遵循单一职责原则(SRP)与反系统灰白 Form 红线（全手工纸墨排版）。
public struct GraphCreateEdgeSheet: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let nodes: [GraphNode]
    @State private var payload: GraphEdgeDraftPayload
    private let onCommit: (GraphEdgeDraftPayload) -> Void

    /// 初始化新建或编辑连线弹窗。
    ///
    /// 【业务意图】：让用户直观选择源节点、目标节点、语义关系线型与日文备注，生成高质量有向边。
    /// 【边界条件】：起始节点与目标节点相同时禁用提交并提示用户切换目标节点。
    /// 【副作用说明】：确认时回调 `onCommit` 提交命令栈并自动关闭弹窗。
    public init(
        nodes: [GraphNode],
        initialPayload: GraphEdgeDraftPayload,
        onCommit: @escaping (GraphEdgeDraftPayload) -> Void
    ) {
        self.nodes = nodes
        self._payload = State(initialValue: initialPayload)
        self.onCommit = onCommit
    }

    private var isValidEdge: Bool {
        guard let src = payload.sourceNodeId, let dst = payload.targetNodeId else { return false }
        return src != dst
    }

    public var body: some View {
        VStack(spacing: 0) {
            sheetHeaderBar

            ScrollView {
                VStack(alignment: .leading, spacing: KataruSpacing.md) {
                    nodeEndpointSelectionCard
                    relationTypeGridCard
                    annotationInputCard
                }
                .padding(KataruSpacing.md)
            }
        }
        .washiCanvasBackground(showPaperGrain: true, grainSeed: 73, grainIntensity: 0.7)
    }

    private var sheetHeaderBar: some View {
        HStack {
            Button("キャンセル") {
                dismiss()
            }
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(palette.inkSecondary)

            Spacer()

            Text(payload.editingEdgeId == nil ? "関係線を新しく結ぶ" : "関係線を編集")
                .font(KataruTypography.cardHeadline())
                .foregroundStyle(palette.inkPrimary)

            Spacer()

            Button {
                onCommit(payload)
                dismiss()
            } label: {
                Text(payload.editingEdgeId == nil ? "追加" : "保存")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(palette.onAccentInk)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6.5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(isValidEdge ? palette.vermilion : palette.inkTertiary.opacity(0.4))
                    )
            }
            .disabled(!isValidEdge)
        }
        .padding(.horizontal, KataruSpacing.md)
        .padding(.vertical, KataruSpacing.sm)
        .background(
            palette.surfaceElevated
                .overlay(alignment: .bottom) {
                    Rectangle().fill(palette.hairline).frame(height: 0.9)
                }
        )
    }

    private var nodeEndpointSelectionCard: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Label("始点と終点の概念カード", systemImage: "arrow.triangle.swap")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                Button {
                    let temp = payload.sourceNodeId
                    payload.sourceNodeId = payload.targetNodeId
                    payload.targetNodeId = temp
                } label: {
                    Label("向きを入替", systemImage: "arrow.up.arrow.down")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(palette.indigo)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule(style: .continuous).fill(palette.indigoSoft))
                }
                .buttonStyle(TactilePressButtonStyle())
            }

            endpointMenuRow(
                label: "始点（原因・前提側）",
                selectedId: $payload.sourceNodeId,
                accent: palette.indigo
            )

            endpointMenuRow(
                label: "終点（結果・導出側）",
                selectedId: $payload.targetNodeId,
                accent: palette.vermilion
            )

            if !isValidEdge {
                Text("始点と終点には異なる概念カードを選択してください。")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(palette.crimson)
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func endpointMenuRow(
        label: String,
        selectedId: Binding<UUID?>,
        accent: Color
    ) -> some View {
        let selectedNode = nodes.first { $0.id == selectedId.wrappedValue }

        return VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(accent)

            Menu {
                ForEach(nodes) { node in
                    Button {
                        selectedId.wrappedValue = node.id
                    } label: {
                        HStack {
                            Text(node.title)
                            if node.id == selectedId.wrappedValue {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack {
                    Text(selectedNode?.title ?? "カードを選択...")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(selectedNode != nil ? palette.inkPrimary : palette.inkTertiary)
                        .lineLimit(1)
                    Spacer()
                    if let selectedNode {
                        MasteryStampView(mastery: selectedNode.masteryLevel, style: .compactPill)
                    }
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.inkTertiary)
                }
                .padding(KataruSpacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .fill(palette.sunken)
                        .overlay(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .strokeBorder(palette.hairline, lineWidth: 0.9)
                        )
                )
            }
        }
    }

    private var relationTypeGridCard: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            Label("意味関係と線種（MarginNote 6分類）", systemImage: "point.topleft.down.curvedto.point.bottomright.up")
                .font(KataruTypography.sectionLabel())
                .foregroundStyle(palette.inkSecondary)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: KataruSpacing.xs) {
                ForEach(EdgeRelationType.allCases) { relation in
                    let isSelected = (payload.relationType == relation)
                    let tone = palette.color(for: relation)
                    Button {
                        withAnimation(KataruMotion.snappySpring) {
                            payload.relationType = relation
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text(relation.japaneseLabel)
                                    .font(.system(size: 12.5, weight: .bold))
                                    .foregroundStyle(isSelected ? tone : palette.inkPrimary)
                                Spacer()
                                if isSelected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 12.5))
                                        .foregroundStyle(tone)
                                }
                            }

                            // 虚线样式矢量实时预览线
                            Canvas { ctx, size in
                                var line = Path()
                                line.move(to: CGPoint(x: 2, y: size.height * 0.5))
                                line.addLine(to: CGPoint(x: size.width - 8, y: size.height * 0.5))
                                ctx.stroke(
                                    line,
                                    with: .color(tone),
                                    style: StrokeStyle(
                                        lineWidth: 2.0,
                                        lineCap: .round,
                                        dash: relation.dashPattern.map { CGFloat($0) }
                                    )
                                )
                                var arrow = Path()
                                arrow.move(to: CGPoint(x: size.width - 2, y: size.height * 0.5))
                                arrow.addLine(to: CGPoint(x: size.width - 10, y: size.height * 0.5 - 3.5))
                                arrow.addLine(to: CGPoint(x: size.width - 10, y: size.height * 0.5 + 3.5))
                                arrow.closeSubpath()
                                ctx.fill(arrow, with: .color(tone))
                            }
                            .frame(height: 12)
                        }
                        .padding(KataruSpacing.xs)
                        .background(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .fill(isSelected ? tone.opacity(palette.isDark ? 0.20 : 0.11) : palette.sunken)
                                .overlay(
                                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                        .strokeBorder(isSelected ? tone : palette.hairline, lineWidth: isSelected ? 1.4 : 0.9)
                                )
                        )
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private var annotationInputCard: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            Label("ラベル注記（任意）", systemImage: "tag.fill")
                .font(KataruTypography.sectionLabel())
                .foregroundStyle(palette.inkSecondary)

            TextField(
                "",
                text: $payload.annotation,
                prompt: Text("例：輻輳検知で半減させる根拠")
                    .foregroundStyle(palette.inkTertiary)
            )
            .font(.system(size: 14))
            .foregroundStyle(palette.inkPrimary)
            .padding(KataruSpacing.sm)
            .sunkenWell(cornerRadius: KataruRadius.well, padding: 2)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(GraphEdgeDraftPayload.suggestedAnnotations(for: payload.relationType), id: \.self) { hint in
                        Button {
                            payload.annotation = hint
                        } label: {
                            Text(hint)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(palette.indigo)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(Capsule(style: .continuous).fill(palette.indigoSoft))
                        }
                        .buttonStyle(TactilePressButtonStyle())
                    }
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }
}

/// 【职责说明】：从图解盘快速新建概念卡片并自动入图的全定制和纸弹窗。
/// 【设计模式】：模态表单视图。
/// 【设计原则】：遵循单一职责原则(SRP)与日语本地化标准。
public struct GraphCreateNodeSheet: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var rubyTitle: String = ""
    @State private var discipline: StudyDiscipline
    @State private var coreThesis: String = ""
    @State private var excerptText: String = ""
    private let onCreate: (String, String, StudyDiscipline, String, String) -> Void

    /// 初始化快速新增概念卡片弹窗。
    ///
    /// 【业务意图】：允许用户在概念图谱思索途中直接添置一张新概念卡并自动接入当前专题图谱。
    /// 【边界条件】：`title` 为空白时禁用「図解に追加」按钮。
    /// 【副作用说明】：确认后回调创建方法并关闭弹窗。
    public init(
        defaultDiscipline: StudyDiscipline,
        onCreate: @escaping (String, String, StudyDiscipline, String, String) -> Void
    ) {
        self._discipline = State(initialValue: defaultDiscipline)
        self.onCreate = onCreate
    }

    private var canSubmit: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("キャンセル") { dismiss() }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                Text("新しい概念カードを追加")
                    .font(KataruTypography.cardHeadline())
                    .foregroundStyle(palette.inkPrimary)
                Spacer()
                Button {
                    onCreate(
                        title.trimmingCharacters(in: .whitespacesAndNewlines),
                        rubyTitle.trimmingCharacters(in: .whitespacesAndNewlines),
                        discipline,
                        coreThesis.trimmingCharacters(in: .whitespacesAndNewlines),
                        excerptText.trimmingCharacters(in: .whitespacesAndNewlines)
                    )
                    dismiss()
                } label: {
                    Text("図解に追加")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(palette.onAccentInk)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            Capsule(style: .continuous)
                                .fill(canSubmit ? palette.vermilion : palette.inkTertiary.opacity(0.4))
                        )
                }
                .disabled(!canSubmit)
            }
            .padding(.horizontal, KataruSpacing.md)
            .padding(.vertical, KataruSpacing.sm)
            .background(
                palette.surfaceElevated
                    .overlay(alignment: .bottom) { Rectangle().fill(palette.hairline).frame(height: 0.9) }
            )

            ScrollView {
                VStack(alignment: .leading, spacing: KataruSpacing.md) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("概念のタイトル（必須）")
                            .font(KataruTypography.sectionLabel())
                            .foregroundStyle(palette.inkSecondary)

                        TextField(
                            "",
                            text: $title,
                            prompt: Text("例：ベイズ更新の直感的意味").foregroundStyle(palette.inkTertiary)
                        )
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(palette.inkPrimary)
                        .padding(10)
                        .sunkenWell(cornerRadius: KataruRadius.well, padding: 2)

                        Text("読み仮名・ルビ（任意）")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(palette.inkTertiary)
                        TextField(
                            "",
                            text: $rubyTitle,
                            prompt: Text("例：べいずこうしんのちょっかんてきいみ").foregroundStyle(palette.inkTertiary)
                        )
                        .font(.system(size: 13))
                        .foregroundStyle(palette.inkPrimary)
                        .padding(10)
                        .sunkenWell(cornerRadius: KataruRadius.well, padding: 2)
                    }
                    .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("結局なにを解決する知恵か（中心命題）")
                            .font(KataruTypography.sectionLabel())
                            .foregroundStyle(palette.inkSecondary)

                        TextEditor(text: $coreThesis)
                            .scrollContentBackground(.hidden)
                            .font(.system(size: 14))
                            .foregroundStyle(palette.inkPrimary)
                            .frame(minHeight: 82)
                            .padding(8)
                            .background(
                                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                    .fill(palette.sunken)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                            .strokeBorder(palette.hairline, lineWidth: 0.9)
                                    )
                            )

                        Text("原典・教材からのメモ抜粋（任意）")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(palette.inkTertiary)
                        TextField(
                            "",
                            text: $excerptText,
                            prompt: Text("条文・教科書の定義文を貼り付け…").foregroundStyle(palette.inkTertiary)
                        )
                        .font(.system(size: 13))
                        .foregroundStyle(palette.inkPrimary)
                        .padding(10)
                        .sunkenWell(cornerRadius: KataruRadius.well, padding: 2)
                    }
                    .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
                }
                .padding(KataruSpacing.md)
            }
        }
        .washiCanvasBackground(showPaperGrain: true, grainSeed: 129, grainIntensity: 0.7)
    }
}

/// 【职责说明】：图谱拓扑健康度与盲点热力诊断深度检视弹窗（展示结构完整度评分分解、基本有向环、最弱因果链与根因修复排行榜）。
/// 【设计模式】：分析诊断模态视图 (Diagnostic Inspector Sheet)。
/// 【设计原则】：遵循单一职责原则(SRP)与全量语义配色原则。
public struct GraphTopologyAndHeatmapSheet: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let graph: ConceptGraph
    private let topology: DetailedGraphTopologyReport
    private let heatmap: BlindSpotHeatmapReport
    private let criticalChain: CausalChainVulnerabilityReport?
    private let groupRisks: [GroupThermalSummary]

    private let onFocusNodes: (Set<UUID>, Set<UUID>) -> Void
    private let onReverseCycleEdge: (UUID) -> Void

    /// 初始化拓扑健康与盲点热力深度诊断弹窗。
    ///
    /// 【业务意图】：将 `GraphTopologyAnalyzer` 与 `BlindSpotHeatmapEngine` 的全部数学图论分析转化为可操作日式诊断清单。
    /// 【边界条件】：兼容空环、空热力及无因果链的初建图谱状态。
    /// 【副作用说明】：点击高亮或修环按钮时通知图谱工作台定位并执行命令栈修正。
    public init(
        graph: ConceptGraph,
        topology: DetailedGraphTopologyReport,
        heatmap: BlindSpotHeatmapReport,
        criticalChain: CausalChainVulnerabilityReport?,
        groupRisks: [GroupThermalSummary],
        onFocusNodes: @escaping (Set<UUID>, Set<UUID>) -> Void,
        onReverseCycleEdge: @escaping (UUID) -> Void
    ) {
        self.graph = graph
        self.topology = topology
        self.heatmap = heatmap
        self.criticalChain = criticalChain
        self.groupRisks = groupRisks
        self.onFocusNodes = onFocusNodes
        self.onReverseCycleEdge = onReverseCycleEdge
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("トポロジー・盲点診断")
                    .font(KataruTypography.editorialTitle(scale: 0.92))
                    .foregroundStyle(palette.inkPrimary)
                Spacer()
                Button("閉じる") { dismiss() }
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(palette.vermilion)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule(style: .continuous).fill(palette.vermilionSoft))
            }
            .padding(.horizontal, KataruSpacing.md)
            .padding(.vertical, KataruSpacing.sm)
            .background(
                palette.surfaceElevated
                    .overlay(alignment: .bottom) { Rectangle().fill(palette.hairline).frame(height: 0.9) }
            )

            ScrollView {
                VStack(alignment: .leading, spacing: KataruSpacing.md) {
                    integrityOverviewCard
                    if let criticalChain, !criticalChain.orderedNodeIds.isEmpty {
                        criticalChainCard(criticalChain)
                    }
                    if !topology.elementaryCycles.isEmpty {
                        cyclesWarningSection
                    }
                    if !heatmap.remediationPriorities.isEmpty {
                        remediationPrioritiesSection
                    }
                    if !topology.diagnostics.isEmpty {
                        topologyDiagnosticsSection
                    }
                    if !groupRisks.isEmpty {
                        groupThermalSection
                    }
                }
                .padding(KataruSpacing.md)
            }
        }
        .washiCanvasBackground(showPaperGrain: true, grainSeed: 199, grainIntensity: 0.7)
    }

    private var integrityOverviewCard: some View {
        let breakdown = topology.integrityBreakdown
        let total = Int(breakdown.totalScore.rounded())
        let ringTone: KataruSemanticTone = total >= 82 ? .evergreen : (total >= 60 ? .indigo : .ochre)

        return VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack(spacing: KataruSpacing.md) {
                KataruProgressRing(
                    progress: breakdown.totalScore / 100.0,
                    centerLabel: "\(total)",
                    subtitleLabel: "構造点",
                    size: 72,
                    lineWidth: 6.5,
                    tone: ringTone
                )

                VStack(alignment: .leading, spacing: 4) {
                    Text(topology.summary.hasCycle ? "循環論証が混在しています" : "有向非循環（DAG）構造")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(topology.summary.hasCycle ? palette.crimson : palette.evergreen)

                    Text(topology.japaneseOverallEvaluation)
                        .font(.system(size: 12.5))
                        .foregroundStyle(palette.inkSecondary)
                        .lineSpacing(3.5)
                }
            }

            Divider()

            VStack(spacing: 6) {
                breakdownBar(title: "ネットワーク連結性", value: breakdown.connectivityScore, max: 25, color: palette.indigo)
                breakdownBar(title: "無閉路の論理性", value: breakdown.acyclicityScore, max: 25, color: palette.evergreen)
                breakdownBar(title: "因果・前提エッジ比率", value: breakdown.causalEdgeRatioScore, max: 20, color: palette.vermilion)
                breakdownBar(title: "L2以上理解カバー率", value: breakdown.masteryCoverageScore, max: 20, color: palette.ochre)
                breakdownBar(title: "因果チェーン推論深度", value: breakdown.reasoningDepthScore, max: 10, color: palette.indigo)
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func breakdownBar(title: String, value: Double, max maxVal: Double, color: Color) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(palette.inkSecondary)
                .frame(width: 138, alignment: .leading)

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous).fill(palette.sunken)
                    Capsule(style: .continuous)
                        .fill(color)
                        .frame(width: max(4, proxy.size.width * min(1.0, value / maxVal)))
                }
            }
            .frame(height: 6)

            Text("\(Int(value.rounded()))/\(Int(maxVal))")
                .font(KataruTypography.monoMetric(size: 11))
                .foregroundStyle(palette.inkPrimary)
                .frame(width: 40, alignment: .trailing)
        }
    }

    private func criticalChainCard(_ chain: CausalChainVulnerabilityReport) -> some View {
        let survivalPct = Int((chain.chainSurvivalProbability * 100).rounded())
        return VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack {
                Label("最長因果チェーンの耐久度", systemImage: "link")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.indigo)
                Spacer()
                Text("通過信頼度 \(survivalPct)%")
                    .font(KataruTypography.monoMetric(size: 12))
                    .foregroundStyle(survivalPct >= 62 ? palette.evergreen : palette.crimson)
            }

            Text(chain.japaneseChainDiagnosis)
                .font(.system(size: 12.5))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(3.5)

            HStack {
                Button {
                    onFocusNodes(Set(chain.orderedNodeIds), [])
                    dismiss()
                } label: {
                    Label("図解で主鎖をハイライト", systemImage: "scope")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(palette.indigo)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule(style: .continuous).fill(palette.indigoSoft))
                }
                .buttonStyle(TactilePressButtonStyle())

                if let weakId = chain.weakestNodeId, let weakTitle = chain.weakestNodeTitle {
                    Button {
                        onFocusNodes([weakId], [])
                        dismiss()
                    } label: {
                        Text("最弱点「\(weakTitle)」へ")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundStyle(palette.crimson)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule(style: .continuous).fill(palette.crimsonSoft))
                            .lineLimit(1)
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private var cyclesWarningSection: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            Label("検出された循環論法（ループ）", systemImage: "exclamationmark.triangle.fill")
                .font(KataruTypography.sectionLabel())
                .foregroundStyle(palette.crimson)

            ForEach(topology.elementaryCycles) { cycle in
                let cutEdge = topology.feedbackArcSuggestions.first { cycle.edgeIds.contains($0.edgeId) }
                VStack(alignment: .leading, spacing: 6) {
                    Text(cycle.nodeTitles.joined(separator: " → ") + " → " + (cycle.nodeTitles.first ?? ""))
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(palette.crimson)
                    Text(cycle.japaneseDescription)
                        .font(.system(size: 12))
                        .foregroundStyle(palette.inkSecondary)

                    if let cutEdge {
                        Text("解消ヒント：\(cutEdge.japaneseReason)")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(palette.inkPrimary)
                    }

                    HStack(spacing: 8) {
                        Button {
                            onFocusNodes(Set(cycle.nodeIds), Set(cycle.edgeIds))
                            dismiss()
                        } label: {
                            Text("図解でループを確認")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(palette.crimson)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule(style: .continuous).fill(palette.crimsonSoft))
                        }
                        .buttonStyle(TactilePressButtonStyle())

                        if let cutEdge, cutEdge.sourceNodeId != cutEdge.targetNodeId {
                            Button {
                                onReverseCycleEdge(cutEdge.edgeId)
                            } label: {
                                Text("矢印を反転して解消")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(palette.onAccentInk)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule(style: .continuous).fill(palette.vermilion))
                            }
                            .buttonStyle(TactilePressButtonStyle())
                        }
                    }
                }
                .sumiCard(elevation: .accented(palette.crimson), cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
            }
        }
    }

    private var remediationPrioritiesSection: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack {
                Label("盲点補強の優先順位（波及インパクト順）", systemImage: "flame.fill")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.vermilion)
                Spacer()
                Text("全体リスク \(Int((heatmap.globalFragilityIndex * 100).rounded()))%")
                    .font(KataruTypography.monoMetric(size: 11))
                    .foregroundStyle(palette.inkSecondary)
            }

            ForEach(Array(heatmap.remediationPriorities.prefix(5).enumerated()), id: \.element.id) { idx, item in
                Button {
                    onFocusNodes([item.nodeId], [])
                    dismiss()
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Text("\(idx + 1)")
                            .font(KataruTypography.monoMetric(size: 12))
                            .foregroundStyle(palette.onAccentInk)
                            .frame(width: 22, height: 22)
                            .background(Circle().fill(idx == 0 ? palette.crimson : palette.ochre))

                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(item.title)
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(palette.inkPrimary)
                                Spacer()
                                Text("+\(Int(item.expectedStabilityRecoveryScore.rounded()))% 安定")
                                    .font(KataruTypography.monoMetric(size: 11))
                                    .foregroundStyle(palette.evergreen)
                            }
                            Text(item.japaneseGuidance)
                                .font(.system(size: 11.5))
                                .foregroundStyle(palette.inkSecondary)
                                .multilineTextAlignment(.leading)
                        }
                    }
                    .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
                }
                .buttonStyle(TactilePressButtonStyle())
            }
        }
    }

    private var topologyDiagnosticsSection: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            Label("構造診断レポート", systemImage: "stethoscope")
                .font(KataruTypography.sectionLabel())
                .foregroundStyle(palette.inkSecondary)

            ForEach(topology.diagnostics) { item in
                let tone: Color = {
                    switch item.severity {
                    case .critical: return palette.crimson
                    case .warning: return palette.ochre
                    case .info: return palette.indigo
                    }
                }()
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(item.severity.japaneseLabel)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(tone)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule(style: .continuous).fill(tone.opacity(0.15)))
                        Text(item.title)
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundStyle(palette.inkPrimary)
                        Spacer()
                    }
                    Text(item.detail)
                        .font(.system(size: 12))
                        .foregroundStyle(palette.inkSecondary)
                        .lineSpacing(3)
                }
                .editorialCallout(accentColor: tone)
                .onTapGesture {
                    if !item.relatedNodeIds.isEmpty || !item.relatedEdgeIds.isEmpty {
                        onFocusNodes(Set(item.relatedNodeIds), Set(item.relatedEdgeIds))
                        dismiss()
                    }
                }
            }
        }
    }

    private var groupThermalSection: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            Label("グループ別盲点ヒートマップ", systemImage: "square.grid.2x2")
                .font(KataruTypography.sectionLabel())
                .foregroundStyle(palette.inkSecondary)

            ForEach(groupRisks) { summary in
                let pct = Int((summary.meanHeatIntensity * 100).rounded())
                let tone = summary.meanHeatIntensity >= 0.45 ? palette.crimson : (summary.meanHeatIntensity >= 0.25 ? palette.ochre : palette.evergreen)
                HStack {
                    Text(summary.groupLabel)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(palette.inkPrimary)
                    Text("\(summary.nodeCount)枚")
                        .font(KataruTypography.monoMetric(size: 11))
                        .foregroundStyle(palette.inkTertiary)
                    Spacer()
                    Text("平均リスク \(pct)%")
                        .font(KataruTypography.monoMetric(size: 11.5))
                        .foregroundStyle(tone)
                }
                .padding(.horizontal, KataruSpacing.sm)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .fill(palette.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .strokeBorder(palette.hairline, lineWidth: 0.9)
                        )
                )
            }
        }
    }
}
