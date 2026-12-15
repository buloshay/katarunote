import SwiftUI

/// 【职责说明】：2D 概念图解盘的精致纸墨概念卡片节点组件（适配三层语义缩放 LOD、盲点脉冲热力、磁吸拖拽与上下文菜单）。
/// 【设计模式】：复合交互卡片视图 (Interactive Node Card) + 策略外观分派（按 `SemanticLODLevel` 分层渲染）。
/// 【设计原则】：遵循单一职责原则(SRP)与双模式语义令牌原则（全色值读自 `KataruPalette`，零系统默认灰白）。
public struct GraphNodeCardView: View {
    @Environment(\.kataruPalette) private var palette

    private let node: GraphNode
    private let lodLevel: SemanticLODLevel
    private let isSelected: Bool
    private let isMultiSelected: Bool
    private let isHighlighted: Bool
    private let isDimmed: Bool
    private let isCyclicMember: Bool
    private let isHeatmapEnabled: Bool
    private let nodeHeat: NodeBlindSpotHeat?
    private let structuralRole: NodeStructuralMetrics.StructuralRole?
    private let isLinkSource: Bool
    private let isLinkSnapCandidate: Bool
    private let isInteractive: Bool

    private let onTapSelect: () -> Void
    private let onDoubleTapStudio: () -> Void
    private let onDragChanged: (CGSize) -> Void
    private let onDragEnded: (CGSize) -> Void
    private let onFocusNode: () -> Void
    private let onStartConnectEdge: () -> Void
    private let onTogglePin: () -> Void
    private let onOpenOral: () -> Void

    @State private var pulseBreath: Bool = false
    @State private var isLocallyDragging: Bool = false

    /// 初始化图谱概念卡片节点视图。
    ///
    /// 【业务意图】：以 MarginNote 级精细卡片样式承载概念掌握度、漏洞计数、因果角色与手势交互。
    /// 【边界条件】：节点宽高安全下限钳位至 `120 × 60`；关闭交互态（例如手绘墨迹模式）时自动禁用拖拽防止误触。
    /// 【副作用说明】：在开启盲点热力且节点存在高危脆弱性时启动轻量呼吸脉冲动画。
    public init(
        node: GraphNode,
        lodLevel: SemanticLODLevel,
        isSelected: Bool,
        isMultiSelected: Bool = false,
        isHighlighted: Bool = false,
        isDimmed: Bool = false,
        isCyclicMember: Bool = false,
        isHeatmapEnabled: Bool = true,
        nodeHeat: NodeBlindSpotHeat? = nil,
        structuralRole: NodeStructuralMetrics.StructuralRole? = nil,
        isLinkSource: Bool = false,
        isLinkSnapCandidate: Bool = false,
        isInteractive: Bool = true,
        onTapSelect: @escaping () -> Void,
        onDoubleTapStudio: @escaping () -> Void,
        onDragChanged: @escaping (CGSize) -> Void,
        onDragEnded: @escaping (CGSize) -> Void,
        onFocusNode: @escaping () -> Void,
        onStartConnectEdge: @escaping () -> Void,
        onTogglePin: @escaping () -> Void,
        onOpenOral: @escaping () -> Void
    ) {
        self.node = node
        self.lodLevel = lodLevel
        self.isSelected = isSelected
        self.isMultiSelected = isMultiSelected
        self.isHighlighted = isHighlighted
        self.isDimmed = isDimmed
        self.isCyclicMember = isCyclicMember
        self.isHeatmapEnabled = isHeatmapEnabled
        self.nodeHeat = nodeHeat
        self.structuralRole = structuralRole
        self.isLinkSource = isLinkSource
        self.isLinkSnapCandidate = isLinkSnapCandidate
        self.isInteractive = isInteractive
        self.onTapSelect = onTapSelect
        self.onDoubleTapStudio = onDoubleTapStudio
        self.onDragChanged = onDragChanged
        self.onDragEnded = onDragEnded
        self.onFocusNode = onFocusNode
        self.onStartConnectEdge = onStartConnectEdge
        self.onTogglePin = onTogglePin
        self.onOpenOral = onOpenOral
    }

    private var hasBlindSpotAlert: Bool {
        guard isHeatmapEnabled else { return false }
        if let nodeHeat {
            return nodeHeat.shouldFlagBlindSpotWarning
        }
        return node.hasBlindSpotWarning || node.masteryLevel <= .l1JargonEcho
    }

    private var thermalSeverity: ThermalSeverityTier {
        if let nodeHeat { return nodeHeat.severityTier }
        if node.masteryLevel == .l0Unstarted { return .criticalBlindSpot }
        if node.masteryLevel == .l1JargonEcho { return .fragileDependency }
        return .clear
    }

    private var cardShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: KataruRadius.node, style: .continuous)
    }

    private var masteryColor: Color {
        palette.color(for: node.masteryLevel)
    }

    private var thermalColor: Color {
        switch thermalSeverity {
        case .criticalBlindSpot: return palette.crimson
        case .fragileDependency: return palette.ochre
        case .mildCaution: return palette.ochre.opacity(0.8)
        case .clear: return masteryColor
        }
    }

    public var body: some View {
        let cardW = max(120.0, node.width)
        let cardH = max(60.0, node.height)

        ZStack(alignment: .top) {
            cardBackgroundSurface

            VStack(alignment: .leading, spacing: 0) {
                // 顶部掌握度语义色条（标准 4pt，宏观缩放下适度加粗以保持辨识度）
                masteryTopStrip

                // 根据当前 SemanticLODLevel 自适应切换字号与元数据密度
                switch lodLevel {
                case .macroSilhouette:
                    macroContentBody
                case .compactCard:
                    compactContentBody
                case .fullDetail:
                    fullDetailContentBody
                }
            }
            .clipShape(cardShape)

            // 选中 / 循环 / 盲点热力脉冲光晕描边
            outerSemanticHaloOverlay
        }
        .frame(width: cardW, height: cardH)
        .opacity(isDimmed ? 0.36 : 1.0)
        .scaleEffect(isLocallyDragging ? 1.035 : (isLinkSource ? 1.025 : 1.0))
        .shadow(
            color: shadowTint,
            radius: isSelected || isLocallyDragging ? 16 : 7,
            x: 0,
            y: isSelected || isLocallyDragging ? 7 : 3
        )
        .contentShape(cardShape)
        .allowsHitTesting(isInteractive)
        .simultaneousGesture(dragInteractionGesture)
        .onTapGesture(count: 2) {
            guard isInteractive else { return }
            onDoubleTapStudio()
        }
        .onTapGesture(count: 1) {
            guard isInteractive else { return }
            onTapSelect()
        }
        .contextMenu {
            nodeContextMenuContent
        }
        .onAppear {
            syncPulseAnimation()
        }
        .onChange(of: hasBlindSpotAlert) { _, _ in
            syncPulseAnimation()
        }
        .onChange(of: isHeatmapEnabled) { _, _ in
            syncPulseAnimation()
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(node.title)、\(node.masteryLevel.japaneseTitle)")
        .accessibilityHint("タップで選択、ダブルタップで執筆工房を開きます")
    }

    // MARK: - 纸面底衬与顶部色条

    private var cardBackgroundSurface: some View {
        let thermalWash: Color = hasBlindSpotAlert
            ? thermalColor.opacity(palette.isDark ? (pulseBreath ? 0.14 : 0.07) : (pulseBreath ? 0.08 : 0.03))
            : Color.clear

        return cardShape
            .fill(palette.surface)
            .overlay(
                cardShape.fill(thermalWash)
            )
            .overlay(
                cardShape.strokeBorder(baseBorderColor, lineWidth: baseBorderWidth)
            )
    }

    private var masteryTopStrip: some View {
        let barHeight: CGFloat = {
            switch lodLevel {
            case .macroSilhouette: return 8.0
            case .compactCard: return 5.5
            case .fullDetail: return 4.0
            }
        }()
        let barColor = isCyclicMember ? palette.crimson : masteryColor
        return Rectangle()
            .fill(barColor)
            .frame(height: barHeight)
    }

    // MARK: - 三级语义 LOD 内部排版

    private var macroContentBody: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .center, spacing: 6) {
                Text(node.title)
                    .font(.system(size: 19.5, weight: .bold, design: .serif))
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.72)

                Spacer(minLength: 2)
            }

            Spacer(minLength: 2)

            HStack(spacing: 6) {
                Text(node.masteryLevel.code)
                    .font(KataruTypography.monoMetric(size: 13.5))
                    .foregroundStyle(palette.onAccentInk)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule(style: .continuous).fill(masteryColor))

                if hasBlindSpotAlert {
                    HStack(spacing: 3) {
                        Circle()
                            .fill(thermalColor)
                            .frame(width: 8, height: 8)
                        if node.gapCount > 0 {
                            Text("\(node.gapCount)")
                                .font(KataruTypography.monoMetric(size: 12.5))
                                .foregroundStyle(thermalColor)
                        }
                    }
                }

                Spacer()
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private var compactContentBody: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .top, spacing: 6) {
                Text(node.title)
                    .font(.system(size: 15.5, weight: .bold, design: .serif))
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)

                Spacer(minLength: 2)

                topRightCompactBadges
            }

            Spacer(minLength: 2)

            HStack(spacing: 6) {
                if !node.groupLabel.isEmpty {
                    Text(node.groupLabel)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.inkSecondary)
                        .lineLimit(1)
                }
                Spacer()
                if isCyclicMember {
                    Text("循環")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(palette.crimson)
                }
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 7)
    }

    private var fullDetailContentBody: some View {
        VStack(alignment: .leading, spacing: 4) {
            // 第一行：概念主标题 + 右上角 L0–L3 印章与漏洞计数圆点
            HStack(alignment: .top, spacing: 6) {
                Text(node.title)
                    .font(.system(size: 13.5, weight: .bold, design: .serif))
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.84)
                    .multilineTextAlignment(.leading)

                Spacer(minLength: 2)

                topRightMicroSealAndGaps
            }

            // 第二行：核心机制副标题
            if !node.subtitle.isEmpty {
                Text(node.subtitle)
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            // 第三行：分组/结构角色徽标 + 钉选/关联状态指示
            HStack(spacing: 5) {
                if !node.groupLabel.isEmpty {
                    Text(node.groupLabel)
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(palette.indigo)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule(style: .continuous)
                                .fill(palette.indigoSoft)
                        )
                        .lineLimit(1)
                }

                if let role = structuralRole, role != .intermediate {
                    Text(role.japaneseLabel)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(role == .cyclicMember ? palette.crimson : palette.inkTertiary)
                        .lineLimit(1)
                }

                Spacer(minLength: 2)

                if isHeatmapEnabled, let heat = nodeHeat, heat.inheritedDependencyRisk >= 0.35 && node.masteryLevel >= .l2CausalClosure {
                    HStack(spacing: 2) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 8.5))
                        Text("前提弱")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundStyle(palette.ochre)
                }

                if node.isPinnedPosition {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(palette.inkTertiary)
                        .accessibilityLabel("位置固定")
                }

                if node.conceptId != nil {
                    Image(systemName: "doc.text.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(palette.inkTertiary.opacity(0.85))
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 6)
        .padding(.bottom, 7)
    }

    // MARK: - 右上角微型印章与漏洞点数

    private var topRightCompactBadges: some View {
        HStack(spacing: 4) {
            if node.gapCount > 0 {
                gapCountDotBadge
            }
            microMasterySealPill
        }
    }

    private var topRightMicroSealAndGaps: some View {
        HStack(spacing: 4) {
            if node.gapCount > 0 {
                gapCountDotBadge
            }
            microMasterySealPill
        }
    }

    private var microMasterySealPill: some View {
        let isL3 = (node.masteryLevel == .l3TransferMastery)
        return HStack(spacing: 2.5) {
            Text(sealCharacter)
                .font(.system(size: 9, weight: .bold, design: .serif))
                .foregroundStyle(isL3 ? palette.onAccentInk : masteryColor)
                .frame(width: 13, height: 13)
                .background(
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(isL3 ? masteryColor : Color.clear)
                        .overlay(
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .strokeBorder(masteryColor.opacity(isL3 ? 0 : 0.7), lineWidth: 0.8)
                        )
                )

            Text(node.masteryLevel.code)
                .font(KataruTypography.monoMetric(size: 9.5))
                .foregroundStyle(masteryColor)
        }
        .padding(.horizontal, 4.5)
        .padding(.vertical, 2)
        .background(
            Capsule(style: .continuous)
                .fill(palette.softBackground(for: node.masteryLevel))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(masteryColor.opacity(palette.isDark ? 0.45 : 0.28), lineWidth: 0.7)
                )
        )
    }

    private var gapCountDotBadge: some View {
        let dotTone = (node.masteryLevel <= .l1JargonEcho || isHeatmapEnabled) ? palette.crimson : palette.ochre
        return HStack(spacing: 2) {
            Circle()
                .fill(dotTone)
                .frame(width: 5.5, height: 5.5)
            Text("\(node.gapCount)")
                .font(KataruTypography.monoMetric(size: 9.5))
                .foregroundStyle(dotTone)
        }
        .padding(.horizontal, 4.5)
        .padding(.vertical, 1.5)
        .background(
            Capsule(style: .continuous)
                .fill(dotTone.opacity(palette.isDark ? 0.22 : 0.12))
        )
        .accessibilityLabel("弱点ギャップ \(node.gapCount)件")
    }

    private var sealCharacter: String {
        switch node.masteryLevel {
        case .l0Unstarted: return "未"
        case .l1JargonEcho: return "詞"
        case .l2CausalClosure: return "理"
        case .l3TransferMastery: return "達"
        }
    }

    // MARK: - 焦点与盲点热力脉冲外圈

    @ViewBuilder
    private var outerSemanticHaloOverlay: some View {
        if isLinkSource {
            cardShape
                .strokeBorder(palette.vermilion, lineWidth: 2.2)
                .padding(-3)
                .overlay(alignment: .topLeading) {
                    Text("接続元")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(palette.onAccentInk)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule(style: .continuous).fill(palette.vermilion))
                        .offset(x: 8, y: -9)
                }
        } else if isLinkSnapCandidate {
            cardShape
                .strokeBorder(palette.indigo, style: StrokeStyle(lineWidth: 2.0, dash: [4, 3]))
                .padding(-3)
        } else if isSelected {
            cardShape
                .strokeBorder(palette.vermilion, lineWidth: 2.2)
                .padding(-2.5)
                .overlay(
                    cardShape
                        .strokeBorder(palette.indigo.opacity(palette.isDark ? 0.45 : 0.30), lineWidth: 4.5)
                        .padding(-5.5)
                )
        } else if isMultiSelected || isHighlighted {
            cardShape
                .strokeBorder(palette.indigo, lineWidth: 1.8)
                .padding(-2)
        } else if isCyclicMember {
            cardShape
                .strokeBorder(palette.crimson, style: StrokeStyle(lineWidth: 1.8, dash: [5, 3]))
                .padding(-2)
        } else if hasBlindSpotAlert {
            cardShape
                .strokeBorder(
                    thermalColor.opacity(pulseBreath ? 0.80 : 0.28),
                    lineWidth: pulseBreath ? 2.2 : 1.1
                )
                .padding(-2.5)
        }
    }

    // MARK: - 手势与上下文菜单

    private var dragInteractionGesture: some Gesture {
        DragGesture(minimumDistance: 6, coordinateSpace: .global)
            .onChanged { value in
                guard isInteractive else { return }
                isLocallyDragging = true
                onDragChanged(value.translation)
            }
            .onEnded { value in
                guard isInteractive else { return }
                isLocallyDragging = false
                onDragEnded(value.translation)
            }
    }

    @ViewBuilder
    private var nodeContextMenuContent: some View {
        Button {
            onDoubleTapStudio()
        } label: {
            Label("執筆工房で開く", systemImage: "pencil.line")
        }

        Button {
            onFocusNode()
        } label: {
            Label("このカードにフォーカス", systemImage: "scope")
        }

        Button {
            onStartConnectEdge()
        } label: {
            Label("ここから関係線を引く", systemImage: "arrow.up.right.circle")
        }

        Button {
            onOpenOral()
        } label: {
            Label("60秒白紙口述へ", systemImage: "mic.fill")
        }

        Divider()

        Button {
            onTogglePin()
        } label: {
            Label(
                node.isPinnedPosition ? "配置固定を解除" : "現在位置にピン留め",
                systemImage: node.isPinnedPosition ? "pin.slash" : "pin.fill"
            )
        }
    }

    // MARK: - 视觉辅助计算

    private var baseBorderColor: Color {
        if isSelected { return palette.vermilion }
        if isHighlighted || isMultiSelected { return palette.indigo }
        if isCyclicMember { return palette.crimson.opacity(0.85) }
        if hasBlindSpotAlert { return thermalColor.opacity(palette.isDark ? 0.55 : 0.42) }
        return palette.hairline
    }

    private var baseBorderWidth: CGFloat {
        (isSelected || isHighlighted || isMultiSelected) ? 1.4 : 1.0
    }

    private var shadowTint: Color {
        if isSelected {
            return palette.vermilion.opacity(palette.isDark ? 0.34 : 0.22)
        }
        if hasBlindSpotAlert && pulseBreath {
            return thermalColor.opacity(palette.isDark ? 0.28 : 0.18)
        }
        return palette.shadowColor
    }

    private func syncPulseAnimation() {
        if hasBlindSpotAlert {
            withAnimation(.easeInOut(duration: 1.45).repeatForever(autoreverses: true)) {
                pulseBreath = true
            }
        } else {
            pulseBreath = false
        }
    }
}
