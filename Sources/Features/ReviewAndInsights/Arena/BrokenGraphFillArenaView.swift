import SwiftUI

/// 【职责说明】：「欠損図解の補完」互动因果图谱填空竞技场（渲染可缩放拖拽的微型贝塞尔因果图、空栏填卡、连线补全及带标签子图同构实时判分）。
/// 【设计模式】：复合交互画布工作台 (Interactive Mini-Graph Workbench)。
/// 【设计原则】：遵循单一职责原则(SRP)与双模式视觉规范，直接复用 `BezierEdgeRouter` 与 `ViewportTransformEngine` 确保几何精度。
public struct BrokenGraphFillArenaView: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Bindable private var viewModel: ReviewArenaViewModel
    @State private var measuredContainerWidth: CGFloat = 0

    /// 初始化欠损图解补完竞技场视图。
    ///
    /// 【业务意图】：通过主动补全因果网络中的缺口节点与有向因果箭头，彻底杜绝伪理解。
    /// 【边界条件】：即便是少于 2 个节点的最小自建图谱，也安全降级提供边补全与概念校准。
    /// 【副作用说明】：交互操作同步驱动 `ReviewArenaViewModel` 验证引擎。
    public init(viewModel: ReviewArenaViewModel) {
        self.viewModel = viewModel
    }

    private var shouldUseTwoColumnBoard: Bool {
        horizontalSizeClass == .regular && measuredContainerWidth >= 700
    }

    public var body: some View {
        Group {
            if let challenge = viewModel.activeGraphChallenge {
                VStack(alignment: .leading, spacing: KataruSpacing.md) {
                    challengeHeaderCard(challenge)

                    if shouldUseTwoColumnBoard {
                        HStack(alignment: .top, spacing: KataruSpacing.md) {
                            VStack(alignment: .leading, spacing: KataruSpacing.sm) {
                                BrokenGraphMiniCanvas(viewModel: viewModel, challenge: challenge)
                                edgeBuilderControlCard(challenge)
                            }
                            .frame(maxWidth: .infinity)

                            VStack(alignment: .leading, spacing: 10) {
                                slotInspectorAndHintsCard(challenge)
                                candidateOptionsTray(challenge)
                                verificationActionAndReportCard(challenge)
                            }
                            .frame(width: min(350, max(280, measuredContainerWidth * 0.42)))
                        }
                    } else {
                        BrokenGraphMiniCanvas(viewModel: viewModel, challenge: challenge)
                        edgeBuilderControlCard(challenge)
                        slotInspectorAndHintsCard(challenge)
                        candidateOptionsTray(challenge)
                        verificationActionAndReportCard(challenge)
                    }

                    FSRSRatingActionBar(
                        previews: viewModel.ratingPreviews,
                        recommendedRating: viewModel.recommendedRatingHighlight,
                        inspectedBreakdown: viewModel.inspectedBreakdown,
                        onSubmitRating: { rating in
                            viewModel.submitRating(rating)
                        },
                        onInspectBreakdown: { rating in
                            viewModel.inspectFormulaBreakdown(for: rating)
                        }
                    )
                }
            } else {
                SumiEmptyStateIllustration(
                    kind: .emptyLibrary,
                    title: "図解チャレンジを準備中",
                    subtitle: "対象概念を含む因果図解を読み込むと、ここに穴埋めチャレンジが表示されます。"
                )
                .frame(maxWidth: .infinity)
                .sumiCard(elevation: .standard)
            }
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { newWidth in
            if abs(measuredContainerWidth - newWidth) > 2 {
                measuredContainerWidth = newWidth
            }
        }
    }

    // MARK: - 顶部难度切换与题面指导卡片

    private func challengeHeaderCard(_ challenge: BrokenGraphChallenge) -> some View {
        let filledSlots = challenge.missingNodeSlots.filter { viewModel.slotSelections[$0.placeholderNodeId] != nil }.count
        let totalSlots = challenge.missingNodeSlots.count

        return VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack(spacing: KataruSpacing.xs) {
                Label("欠損図解の補完チャレンジ", systemImage: "puzzlepiece.extension.fill")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.indigo)

                Spacer()

                KataruMetricPill(
                    label: "空欄",
                    valueText: "\(filledSlots)/\(totalSlots)",
                    tone: filledSlots == totalSlots ? .evergreen : .ochre,
                    compact: true
                )

                Button {
                    withAnimation(KataruMotion.snappySpring) {
                        viewModel.regenerateBrokenGraphChallenge(advanceSeed: true)
                    }
                } label: {
                    Label("別問題", systemImage: "arrow.triangle.2.circlepath")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.vermilion)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Capsule(style: .continuous).fill(palette.vermilionSoft))
                }
                .buttonStyle(TactilePressButtonStyle())
            }

            // 难度分级选择器
            KataruSegmentedControl(
                options: ChallengeDifficulty.allCases.map(ChallengeDifficultySegmentItem.init),
                selection: Binding(
                    get: { ChallengeDifficultySegmentItem(difficulty: viewModel.challengeDifficulty) },
                    set: { viewModel.challengeDifficulty = $0.difficulty }
                ),
                titleProvider: { difficultyShortTitle($0.difficulty) },
                accentTone: .indigo
            )

            Text(challenge.japanesePromptSummary)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(palette.inkPrimary)
                .lineSpacing(4)
                .editorialCallout(accentColor: palette.indigo)
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func difficultyShortTitle(_ difficulty: ChallengeDifficulty) -> String {
        switch difficulty {
        case .standard: return "標準（基礎穴埋め）"
        case .advanced: return "応用（因果連結）"
        case .mastery: return "熟達（総合推論）"
        }
    }

    // MARK: - 缺失边重连与方向选择面板

    private func edgeBuilderControlCard(_ challenge: BrokenGraphChallenge) -> some View {
        let missingEdgeCount = challenge.missingEdgeSlots.count
        let addedCount = viewModel.reconstructedEdges.count

        return VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack {
                Label("因果矢印の接続・復元", systemImage: "point.topleft.down.to.point.bottomright.curvepath")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)

                Spacer()

                KataruMetricPill(
                    label: "補完線",
                    valueText: "\(addedCount)/\(missingEdgeCount)本",
                    tone: addedCount >= missingEdgeCount && missingEdgeCount > 0 ? .evergreen : .neutral,
                    compact: true
                )
            }

            // 交互连线开关 + 辅助幽灵线开关
            HStack(spacing: KataruSpacing.xs) {
                Button {
                    withAnimation(KataruMotion.snappySpring) {
                        viewModel.isEdgeDrawingMode.toggle()
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: viewModel.isEdgeDrawingMode ? "hand.draw.fill" : "plus.circle.fill")
                            .font(.system(size: 12, weight: .bold))
                        Text(viewModel.isEdgeDrawingMode ? "矢印接続モード中（2ノードをタップ）" : "図上で矢印をつなぐ")
                            .font(.system(size: 12, weight: .bold))
                    }
                    .foregroundStyle(viewModel.isEdgeDrawingMode ? palette.onAccentInk : palette.indigo)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
                    .background(
                        Capsule(style: .continuous)
                            .fill(viewModel.isEdgeDrawingMode ? palette.vermilion : palette.indigoSoft)
                    )
                }
                .buttonStyle(TactilePressButtonStyle())

                Spacer()

                if missingEdgeCount > 0 {
                    Button {
                        withAnimation(KataruMotion.gentleEase) {
                            viewModel.showMissingEdgeGhostGuides.toggle()
                        }
                    } label: {
                        Label(viewModel.showMissingEdgeGhostGuides ? "位置ヒント隠す" : "欠損箇所ヒント", systemImage: "dashed")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(viewModel.showMissingEdgeGhostGuides ? palette.ochre : palette.inkSecondary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(viewModel.showMissingEdgeGhostGuides ? palette.ochreSoft : palette.sunken)
                            )
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }
            }

            // 选择将要画出的连线语义关系标签（自适应换行网格，杜绝右端硬裁剪）
            VStack(alignment: .leading, spacing: 6) {
                Text("関係種別:")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(palette.inkTertiary)

                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 94), spacing: 6)],
                    alignment: .leading,
                    spacing: 6
                ) {
                    ForEach(EdgeRelationType.allCases) { relation in
                        let isChosen = (viewModel.pendingEdgeRelationType == relation)
                        let relColor = palette.color(for: relation)
                        Button {
                            withAnimation(KataruMotion.snappySpring) {
                                viewModel.pendingEdgeRelationType = relation
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(relColor)
                                    .frame(width: 6, height: 6)
                                Text(relation.japaneseLabel)
                                    .font(.system(size: 11, weight: isChosen ? .bold : .medium))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.80)
                            }
                            .frame(maxWidth: .infinity)
                            .foregroundStyle(isChosen ? palette.onAccentInk : palette.inkSecondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(isChosen ? relColor : palette.sunken)
                            )
                        }
                        .buttonStyle(TactilePressButtonStyle())
                    }
                }
            }

            if viewModel.isEdgeDrawingMode {
                let statusText: String = {
                    if let srcId = viewModel.pendingEdgeSourceNodeId,
                       let srcNode = challenge.maskedGraph.nodes.first(where: { $0.id == srcId }) {
                        let title = viewModel.displayedTitle(for: srcNode)
                        return "始点「\(title)」を選択中 → 次に矢印の終点ノードをタップしてください。"
                    }
                    return "まず原因・前提となる「始点ノード」を図上でタップしてください。"
                }()

                Text(statusText)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(palette.vermilion)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                            .fill(palette.vermilionSoft)
                    )
            }

            // 已追加的重建有向边清单（支持一键反转方向与删除）
            if !viewModel.reconstructedEdges.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(viewModel.reconstructedEdges) { edge in
                        reconstructedEdgeRow(edge, challenge: challenge)
                    }
                }
                .padding(.top, 4)
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func reconstructedEdgeRow(_ edge: GraphEdge, challenge: BrokenGraphChallenge) -> some View {
        let srcTitle = challenge.maskedGraph.nodes.first(where: { $0.id == edge.sourceNodeId }).map { viewModel.displayedTitle(for: $0) } ?? "始点"
        let dstTitle = challenge.maskedGraph.nodes.first(where: { $0.id == edge.targetNodeId }).map { viewModel.displayedTitle(for: $0) } ?? "終点"
        let tone = palette.color(for: edge.relationType)

        return HStack(spacing: 8) {
            Text(edge.relationType.japaneseLabel)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(tone)
                .padding(.horizontal, 6)
                .padding(.vertical, 2.5)
                .background(Capsule(style: .continuous).fill(tone.opacity(palette.isDark ? 0.22 : 0.12)))

            Text("\(srcTitle) → \(dstTitle)")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)

            Spacer()

            Button {
                viewModel.flipReconstructedEdge(edge.id)
            } label: {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(palette.indigo)
                    .padding(5)
                    .background(Circle().fill(palette.indigoSoft))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("矢印の向きを反転")

            Button {
                viewModel.removeReconstructedEdge(edge.id)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(palette.crimson)
                    .padding(5)
                    .background(Circle().fill(palette.crimsonSoft))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("接続を削除")
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                .fill(palette.sunken)
        )
    }

    // MARK: - 槽位检查器与渐进 T1-T3 提示

    private func slotInspectorAndHintsCard(_ challenge: BrokenGraphChallenge) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            Label("空欄スロット＆段階ヒント", systemImage: "square.dashed.inset.filled")
                .font(KataruTypography.sectionLabel())
                .foregroundStyle(palette.inkSecondary)

            if challenge.missingNodeSlots.isEmpty {
                Text("この問題では欠損ノードはありません。図上の欠損した矢印を再接続してください。")
                    .font(.system(size: 12))
                    .foregroundStyle(palette.inkSecondary)
            } else {
                ForEach(challenge.missingNodeSlots) { slot in
                    slotInspectorRow(slot, challenge: challenge)
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func slotInspectorRow(_ slot: MissingNodeSlot, challenge: BrokenGraphChallenge) -> some View {
        let isFocused = (viewModel.selectedSlotPlaceholderId == slot.placeholderNodeId)
        let chosenOptId = viewModel.slotSelections[slot.placeholderNodeId]
        let chosenOpt = challenge.candidateOptions.first { $0.id == chosenOptId }
        let revealedTier = viewModel.revealedHintCountBySlot[slot.placeholderNodeId] ?? 0

        return VStack(alignment: .leading, spacing: 6) {
            Button {
                viewModel.selectSlot(slot.placeholderNodeId)
            } label: {
                HStack(spacing: 8) {
                    Text(slot.slotLabel)
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(isFocused ? palette.onAccentInk : palette.vermilion)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(
                            Capsule(style: .continuous)
                                .fill(isFocused ? palette.vermilion : palette.vermilionSoft)
                        )

                    if let chosenOpt {
                        Text(chosenOpt.title)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(palette.evergreen)
                            .lineLimit(1)
                    } else {
                        Text("下の候補カードから選択して埋める")
                            .font(.system(size: 12))
                            .foregroundStyle(palette.inkTertiary)
                            .lineLimit(1)
                    }

                    Spacer()

                    if chosenOpt != nil {
                        Button {
                            viewModel.clearSlot(slot.placeholderNodeId)
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 14))
                                .foregroundStyle(palette.inkTertiary)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .buttonStyle(.plain)

            // 上下游语境速览
            if !slot.incomingContextTitles.isEmpty || !slot.outgoingContextTitles.isEmpty {
                let inSummary = slot.incomingContextTitles.isEmpty ? "起点" : slot.incomingContextTitles.joined(separator: "・")
                let outSummary = slot.outgoingContextTitles.isEmpty ? "帰結" : slot.outgoingContextTitles.joined(separator: "・")
                Text("因果文脈：\(inSummary) → [\(slot.slotLabel)] → \(outSummary)")
                    .font(.system(size: 11))
                    .foregroundStyle(palette.inkSecondary)
            }

            // 渐进揭示提示（T1 -> T3）
            if revealedTier > 0 {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(0..<min(revealedTier, slot.progressiveHints.count), id: \.self) { idx in
                        Text(slot.progressiveHints[idx])
                            .font(.system(size: 11.5))
                            .foregroundStyle(palette.inkPrimary)
                            .padding(6)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                                    .fill(palette.ochreSoft)
                            )
                    }
                }
            }

            if revealedTier < slot.progressiveHints.count {
                Button {
                    viewModel.revealNextHint(for: slot)
                } label: {
                    Label("段階ヒントを見る（\(revealedTier)/\(slot.progressiveHints.count)）", systemImage: "lightbulb.min")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.ochre)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(KataruSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                .fill(palette.sunken)
                .overlay(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .strokeBorder(isFocused ? palette.vermilion : palette.hairline, lineWidth: isFocused ? 1.4 : 0.9)
                )
        )
    }

    // MARK: - 候选概念卡点选池

    private func candidateOptionsTray(_ challenge: BrokenGraphChallenge) -> some View {
        let assignedOptionIds = Set(viewModel.slotSelections.values)

        return VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Label("候補概念カード群（ダミー選択肢含む）", systemImage: "rectangle.stack.fill")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                Text("\(challenge.candidateOptions.count)枚")
                    .font(KataruTypography.monoMetric(size: 11))
                    .foregroundStyle(palette.inkTertiary)
            }

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 145), spacing: KataruSpacing.xs)],
                spacing: KataruSpacing.xs
            ) {
                ForEach(challenge.candidateOptions) { option in
                    let isUsed = assignedOptionIds.contains(option.id)
                    Button {
                        viewModel.assignCandidate(option)
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 4) {
                                Text(option.title)
                                    .font(.system(size: 12.5, weight: .bold))
                                    .foregroundStyle(isUsed ? palette.evergreen : palette.inkPrimary)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: 2)
                                Image(systemName: isUsed ? "checkmark.circle.fill" : "plus.circle")
                                    .font(.system(size: 12))
                                    .foregroundStyle(isUsed ? palette.evergreen : palette.indigo)
                            }
                            if !option.subtitle.isEmpty {
                                Text(option.subtitle)
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(palette.inkTertiary)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(KataruSpacing.xs)
                        .background(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .fill(isUsed ? palette.evergreenSoft : palette.surfaceElevated)
                                .overlay(
                                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                        .strokeBorder(isUsed ? palette.evergreen.opacity(0.45) : palette.hairline, lineWidth: 1.0)
                                )
                        )
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    // MARK: - 提交判定按钮与同构结果报告

    private func verificationActionAndReportCard(_ challenge: BrokenGraphChallenge) -> some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            Button {
                viewModel.verifyBrokenGraphChallenge()
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "checkmark.shield.fill")
                        .font(.system(size: 14, weight: .bold))
                    Text("図解同型チェックを実行")
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundStyle(palette.onAccentInk)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .fill(palette.indigo)
                )
            }
            .buttonStyle(TactilePressButtonStyle())

            if let result = viewModel.graphVerificationResult {
                verificationResultDetailPanel(result)
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func verificationResultDetailPanel(_ result: ChallengeVerificationResult) -> some View {
        let accuracyTone: KataruSemanticTone = result.accuracyScore >= 0.85 ? .evergreen : (result.accuracyScore >= 0.55 ? .ochre : .crimson)

        return VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack(spacing: KataruSpacing.sm) {
                KataruProgressRing(
                    progress: result.accuracyScore,
                    centerLabel: JapaneseFormatters.percentageString(result.accuracyScore),
                    subtitleLabel: "同型率",
                    size: 60,
                    lineWidth: 5.5,
                    tone: accuracyTone
                )

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        if result.isTopologicallyIsomorphic {
                            Label("構造同型正解", systemImage: "seal.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(palette.evergreen)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule(style: .continuous).fill(palette.evergreenSoft))
                        }
                        KataruMetricPill(
                            label: "概念",
                            valueText: JapaneseFormatters.percentageString(result.nodeAccuracy),
                            tone: result.nodeAccuracy >= 0.8 ? .evergreen : .ochre,
                            compact: true
                        )
                        KataruMetricPill(
                            label: "矢印",
                            valueText: JapaneseFormatters.percentageString(result.edgeTopologyAccuracy),
                            tone: result.edgeTopologyAccuracy >= 0.8 ? .evergreen : .ochre,
                            compact: true
                        )
                    }

                    Text(result.japaneseFeedbackSummary)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(palette.inkPrimary)
                        .lineSpacing(3)
                }
            }

            if !result.slotDetails.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    Text("空欄スロット判定明細")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.inkSecondary)

                    ForEach(result.slotDetails) { detail in
                        verificationDetailRow(detail)
                    }
                }
            }

            if !result.edgeDetails.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    Text("因果矢印・向き判定明細")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.inkSecondary)

                    ForEach(result.edgeDetails) { detail in
                        verificationDetailRow(detail)
                    }
                }
            }
        }
        .padding(.top, 4)
    }

    private func verificationDetailRow(_ detail: SlotVerificationDetail) -> some View {
        let tone: Color = {
            switch detail.status {
            case .exactMatch, .isomorphicAlternative: return palette.evergreen
            case .relationMismatch, .reversedDirection: return palette.ochre
            case .wrongOrMissing: return palette.crimson
            }
        }()

        return HStack(alignment: .top, spacing: 7) {
            Text(detail.status.japaneseLabel)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(tone)
                .padding(.horizontal, 6)
                .padding(.vertical, 2.5)
                .background(Capsule(style: .continuous).fill(tone.opacity(palette.isDark ? 0.22 : 0.12)))

            Text(detail.japaneseExplanation)
                .font(.system(size: 12))
                .foregroundStyle(palette.inkPrimary)
                .lineSpacing(3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(7)
        .background(
            RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                .fill(palette.sunken)
        )
    }
}

/// 【职责说明】：渲染「欠損図解の補完」可平移缩放微型因果图谱画布（直接消费 `BezierEdgeRouter` 三次贝塞尔曲线与 `ViewportTransformEngine` 坐标变换）。
/// 【设计模式】：Canvas + SwiftUI 混合交互图谱视口 (Hybrid Graph Viewport)。
/// 【设计原则】：遵循单一职责原则(SRP)与双模式锐利对比度规范。
private struct BrokenGraphMiniCanvas: View {
    @Environment(\.kataruPalette) private var palette
    @Bindable var viewModel: ReviewArenaViewModel
    let challenge: BrokenGraphChallenge

    @State private var viewportState: ViewportState?
    @State private var lastDragTranslation: CGSize = .zero
    @State private var lastMagnification: CGFloat = 1.0
    @State private var canvasSize: CGSize = CGSize(width: 340, height: 340)

    private let router = BezierEdgeRouter()
    private let viewportEngine = ViewportTransformEngine()

    var body: some View {
        // 合并原题面边与用户已重建边进行同屏联合几何路由
        let combinedGraph = ConceptGraph(
            id: challenge.maskedGraph.id,
            deckId: challenge.maskedGraph.deckId,
            title: challenge.maskedGraph.title,
            layoutMode: challenge.maskedGraph.layoutMode,
            nodes: challenge.maskedGraph.nodes,
            edges: challenge.maskedGraph.edges + viewModel.reconstructedEdges
        )
        let routedEdges = router.routeAllEdges(in: combinedGraph)
        let userEdgeIds = Set(viewModel.reconstructedEdges.map(\.id))

        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("因果トポロジー盤面（ドラッグで移動・ピンチで拡大）", systemImage: "point.3.connected.trianglepath.dotted")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                if let vp = viewportState {
                    Text(vp.formattedZoomPercentage)
                        .font(KataruTypography.monoMetric(size: 10.5))
                        .foregroundStyle(palette.inkTertiary)
                }
            }

            GeometryReader { proxy in
                let activeViewport = resolvedViewport(for: proxy.size, graph: combinedGraph)
                let nodeById = Dictionary(uniqueKeysWithValues: combinedGraph.nodes.map { ($0.id, $0) })

                ZStack {
                    // 1. 和纸方眼底纹 + 三次贝塞尔因果连线层
                    Canvas { context, size in
                        drawDotGrid(in: &context, size: size, viewport: activeViewport)

                        // 若开启欠损位置引导，绘制缺失边虚线引导轨
                        if viewModel.showMissingEdgeGhostGuides {
                            drawMissingEdgeGhosts(
                                in: &context,
                                nodeById: nodeById,
                                viewport: activeViewport
                            )
                        }

                        // 绘制全部路由后的三次贝塞尔有向边
                        for routed in routedEdges {
                            let isUserEdge = userEdgeIds.contains(routed.edgeId)
                            drawRoutedEdge(routed, isUserAdded: isUserEdge, in: &context, viewport: activeViewport)
                        }
                    }

                    // 2. 连线关系标签胶囊层
                    ForEach(routedEdges) { routed in
                        let screenMid = viewportEngine.worldToScreen(routed.labelMidpoint, viewport: activeViewport)
                        let isUserEdge = userEdgeIds.contains(routed.edgeId)
                        let edgeTone = palette.color(for: routed.relationType)

                        if activeViewport.scale >= 0.28 {
                            Text(isUserEdge ? "★\(routed.relationType.japaneseLabel)" : routed.relationType.japaneseLabel)
                                .font(.system(size: max(8.0, 9.5 * activeViewport.scale), weight: .bold))
                                .foregroundStyle(isUserEdge ? palette.onAccentInk : edgeTone)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(isUserEdge ? edgeTone : palette.surfaceElevated.opacity(0.92))
                                        .overlay(
                                            Capsule(style: .continuous)
                                                .strokeBorder(edgeTone.opacity(0.45), lineWidth: 0.7)
                                        )
                                )
                                .position(screenMid.cgPoint)
                                .allowsHitTesting(false)
                        }
                    }

                    // 3. 交互式节点卡片层（锚点卡 & 挖空空栏卡）
                    ForEach(combinedGraph.nodes) { node in
                        nodeView(node, viewport: activeViewport)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous))
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .fill(palette.sunken)
                        .overlay(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .strokeBorder(palette.hairline, lineWidth: 1.0)
                        )
                )
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 6)
                        .onChanged { value in
                            let delta = CGSize(
                                width: value.translation.width - lastDragTranslation.width,
                                height: value.translation.height - lastDragTranslation.height
                            )
                            lastDragTranslation = value.translation
                            let base = viewportState ?? activeViewport
                            viewportState = viewportEngine.pan(
                                viewport: base,
                                byScreenDelta: GraphVector2D(dx: Double(delta.width), dy: Double(delta.height))
                            )
                        }
                        .onEnded { _ in
                            lastDragTranslation = .zero
                        }
                )
                .simultaneousGesture(
                    MagnifyGesture()
                        .onChanged { value in
                            let factor = value.magnification / max(0.1, lastMagnification)
                            lastMagnification = value.magnification
                            let base = viewportState ?? activeViewport
                            let center = GraphPoint2D(x: Double(proxy.size.width * 0.5), y: Double(proxy.size.height * 0.5))
                            viewportState = viewportEngine.zoom(viewport: base, byFactor: Double(factor), aroundScreenPoint: center)
                        }
                        .onEnded { _ in
                            lastMagnification = 1.0
                        }
                )
                .overlay(alignment: .bottomTrailing) {
                    zoomControlPill(size: proxy.size, graph: combinedGraph)
                        .padding(8)
                }
                .onAppear {
                    canvasSize = proxy.size
                    recomputeInitialViewport(for: proxy.size, graph: combinedGraph)
                }
                .onChange(of: proxy.size) { _, newSize in
                    if abs(newSize.width - canvasSize.width) > 4 || abs(newSize.height - canvasSize.height) > 4 {
                        canvasSize = newSize
                        recomputeInitialViewport(for: newSize, graph: combinedGraph)
                    }
                }
                .onChange(of: challenge.id) { _, _ in
                    recomputeInitialViewport(for: canvasSize, graph: combinedGraph)
                }
            }
            .frame(height: 296)
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
    }

    // MARK: - 节点卡片与状态着色

    private func nodeView(_ node: GraphNode, viewport: ViewportState) -> some View {
        let screenCenter = viewportEngine.worldToScreen(node.centerPoint, viewport: viewport)
        let cardSize = renderedNodeCardSize(for: node, scale: viewport.scale)
        let cardW = cardSize.width
        let cardH = cardSize.height

        let slot = viewModel.slotForNode(node.id)
        let isSlot = (slot != nil)
        let isSlotSelected = (viewModel.selectedSlotPlaceholderId == node.id)
        let isFilled = isSlot && (viewModel.slotSelections[node.id] != nil)
        let isPendingSource = (viewModel.pendingEdgeSourceNodeId == node.id)
        let displayTitle = viewModel.displayedTitle(for: node)

        let borderColor: Color = {
            if isPendingSource { return palette.vermilion }
            if isSlotSelected { return palette.vermilion }
            if isFilled { return palette.evergreen }
            if isSlot { return palette.ochre }
            return palette.hairline
        }()

        let fillColor: Color = {
            if isSlot && !isFilled { return palette.ochreSoft }
            if isFilled { return palette.evergreenSoft }
            return palette.surface
        }()

        return Button {
            viewModel.handleGraphNodeTap(node)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    if let slot {
                        Text(slot.slotLabel)
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(isFilled ? palette.evergreen : palette.vermilion)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(isFilled ? palette.evergreen.opacity(0.18) : palette.vermilionSoft)
                            )
                    } else {
                        Circle()
                            .fill(palette.color(for: node.masteryLevel))
                            .frame(width: 6, height: 6)
                    }

                    Spacer(minLength: 2)

                    if isPendingSource {
                        Text("始点")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(palette.onAccentInk)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(Capsule(style: .continuous).fill(palette.vermilion))
                    }
                }

                Text(displayTitle)
                    .font(.system(size: max(9.5, 12.5 * min(1.0, viewport.scale * 1.15)), weight: .bold))
                    .foregroundStyle(isSlot && !isFilled ? palette.ochre : palette.inkPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.70)
                    .multilineTextAlignment(.leading)
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 5)
            .frame(width: cardW, height: cardH, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(fillColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(
                                borderColor,
                                style: StrokeStyle(
                                    lineWidth: (isSlotSelected || isPendingSource) ? 2.0 : 1.1,
                                    dash: (isSlot && !isFilled) ? [4, 3] : []
                                )
                            )
                    )
            )
            .shadow(color: palette.shadowColor.opacity(0.6), radius: 4, x: 0, y: 2)
        }
        .buttonStyle(TactilePressButtonStyle(pressedScale: 0.96))
        .position(screenCenter.cgPoint)
    }

    // MARK: - Canvas 绘制辅助（点阵网格、贝塞尔曲线、箭头多边形、缺失提示线）

    private func drawDotGrid(in context: inout GraphicsContext, size: CGSize, viewport: ViewportState) {
        let step = max(18.0, 36.0 * viewport.scale)
        let offsetX = viewport.translation.x.truncatingRemainder(dividingBy: step)
        let offsetY = viewport.translation.y.truncatingRemainder(dividingBy: step)
        let dotColor = palette.inkTertiary.opacity(0.22)

        var x = offsetX
        while x < size.width {
            var y = offsetY
            while y < size.height {
                let rect = CGRect(x: x - 0.8, y: y - 0.8, width: 1.6, height: 1.6)
                context.fill(Path(ellipseIn: rect), with: .color(dotColor))
                y += step
            }
            x += step
        }
    }

    private func drawMissingEdgeGhosts(
        in context: inout GraphicsContext,
        nodeById: [UUID: GraphNode],
        viewport: ViewportState
    ) {
        for missing in challenge.missingEdgeSlots {
            guard let src = nodeById[missing.maskedSourceNodeId],
                  let dst = nodeById[missing.maskedTargetNodeId] else { continue }
            let p1 = viewportEngine.worldToScreen(src.centerPoint, viewport: viewport).cgPoint
            let p2 = viewportEngine.worldToScreen(dst.centerPoint, viewport: viewport).cgPoint
            var path = Path()
            path.move(to: p1)
            path.addLine(to: p2)
            context.stroke(
                path,
                with: .color(palette.ochre.opacity(0.55)),
                style: StrokeStyle(lineWidth: 2.2, lineCap: .round, dash: [6, 5])
            )
        }
    }

    private func drawRoutedEdge(
        _ routed: RoutedGraphEdge,
        isUserAdded: Bool,
        in context: inout GraphicsContext,
        viewport: ViewportState
    ) {
        let p0 = viewportEngine.worldToScreen(routed.bezier.p0, viewport: viewport).cgPoint
        let c1 = viewportEngine.worldToScreen(routed.bezier.c1, viewport: viewport).cgPoint
        let c2 = viewportEngine.worldToScreen(routed.bezier.c2, viewport: viewport).cgPoint
        let p3 = viewportEngine.worldToScreen(routed.bezier.p3, viewport: viewport).cgPoint

        var curve = Path()
        curve.move(to: p0)
        curve.addCurve(to: p3, control1: c1, control2: c2)

        let tone = palette.color(for: routed.relationType)
        let strokeColor = isUserAdded ? tone : tone.opacity(palette.isDark ? 0.78 : 0.72)
        let dashScale = max(CGFloat(0.7), CGFloat(viewport.scale))
        let dash: [CGFloat] = routed.dashPattern.map { CGFloat($0) * dashScale }

        context.stroke(
            curve,
            with: .color(strokeColor),
            style: StrokeStyle(
                lineWidth: isUserAdded ? 2.5 : 1.7,
                lineCap: .round,
                dash: dash
            )
        )

        if routed.arrowheadPolygon.count >= 3 {
            let pts = routed.arrowheadPolygon.map { viewportEngine.worldToScreen($0, viewport: viewport).cgPoint }
            var arrow = Path()
            arrow.move(to: pts[0])
            arrow.addLine(to: pts[1])
            arrow.addLine(to: pts[2])
            arrow.closeSubpath()
            context.fill(arrow, with: .color(strokeColor))
        }
    }

    // MARK: - 视口控制栏与初始化

    private func zoomControlPill(size: CGSize, graph: ConceptGraph) -> some View {
        let center = GraphPoint2D(x: Double(size.width * 0.5), y: Double(size.height * 0.5))

        return HStack(spacing: 4) {
            Button {
                let current = viewportState ?? resolvedViewport(for: size, graph: graph)
                viewportState = viewportEngine.zoom(viewport: current, byFactor: 1.2, aroundScreenPoint: center)
            } label: {
                Image(systemName: "plus.magnifyingglass")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(palette.inkPrimary)
                    .padding(6)
            }
            .buttonStyle(.plain)

            Button {
                let current = viewportState ?? resolvedViewport(for: size, graph: graph)
                viewportState = viewportEngine.zoom(viewport: current, byFactor: 0.84, aroundScreenPoint: center)
            } label: {
                Image(systemName: "minus.magnifyingglass")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(palette.inkPrimary)
                    .padding(6)
            }
            .buttonStyle(.plain)

            Button {
                withAnimation(KataruMotion.snappySpring) {
                    recomputeInitialViewport(for: size, graph: graph)
                }
            } label: {
                Text("全体")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(palette.indigo)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 4)
        .background(
            Capsule(style: .continuous)
                .fill(palette.surfaceElevated.opacity(0.92))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 0.8)
                )
        )
    }

    private func resolvedViewport(for size: CGSize, graph: ConceptGraph) -> ViewportState {
        if let viewportState {
            return viewportState
        }
        return makeReadableViewport(for: size, graph: graph)
    }

    private func recomputeInitialViewport(for size: CGSize, graph: ConceptGraph) {
        viewportState = makeReadableViewport(for: size, graph: graph)
    }

    private func renderedNodeCardSize(for node: GraphNode, scale: Double) -> (width: Double, height: Double) {
        let cardW = max(92.0, min(176.0, node.width * scale))
        let cardH = max(42.0, min(76.0, node.height * scale))
        return (cardW, cardH)
    }

    private func makeReadableViewport(for size: CGSize, graph: ConceptGraph) -> ViewportState {
        let safeSize = GraphSize2D(width: max(120, Double(size.width)), height: max(120, Double(size.height)))
        let insets = ViewportInsets(top: 16, leading: 16, bottom: 40, trailing: 16)
        var fitted = viewportEngine.fitAll(
            graph: graph,
            viewportSize: safeSize,
            insets: insets,
            minScale: 0.25,
            maxScale: 1.5,
            maxAutoFitScale: 0.95
        )
        guard !graph.nodes.isEmpty else { return fitted }

        let safeWidth = max(40.0, safeSize.width - 20.0)
        let safeHeight = max(40.0, safeSize.height - 64.0)
        var scale = fitted.scale

        // 按节点实际渲染外接框（含 cardW/cardH 下界钳制）逐轮收敛缩放与平移，确保上下曲线标签与最右节点均完整落于画布内
        for _ in 0..<6 {
            var minLeft = Double.infinity
            var maxRight = -Double.infinity
            var minTop = Double.infinity
            var maxBottom = -Double.infinity

            for node in graph.nodes {
                let card = renderedNodeCardSize(for: node, scale: scale)
                let cx = node.centerPoint.x * scale
                let cy = node.centerPoint.y * scale
                minLeft = min(minLeft, cx - card.width * 0.5)
                maxRight = max(maxRight, cx + card.width * 0.5)
                minTop = min(minTop, cy - card.height * 0.5)
                maxBottom = max(maxBottom, cy + card.height * 0.5)
            }

            let spanW = max(1.0, maxRight - minLeft)
            let spanH = max(1.0, maxBottom - minTop)
            let ratioX = safeWidth / spanW
            let ratioY = safeHeight / spanH
            let limitingRatio = min(ratioX, ratioY)

            if limitingRatio < 0.995 && scale > 0.22 {
                scale = max(0.22, scale * limitingRatio * 0.96)
            } else {
                let tx = 10.0 + (safeWidth - spanW) * 0.5 - minLeft
                let ty = 26.0 + (safeHeight - spanH) * 0.5 - minTop
                fitted = ViewportState(
                    scale: scale,
                    translation: GraphPoint2D(x: tx, y: ty),
                    viewportSize: safeSize,
                    minScale: 0.22,
                    maxScale: 1.5
                )
                return fitted
            }
        }

        // 兜底精确居中
        var minLeft = Double.infinity
        var maxRight = -Double.infinity
        var minTop = Double.infinity
        var maxBottom = -Double.infinity
        for node in graph.nodes {
            let card = renderedNodeCardSize(for: node, scale: scale)
            let cx = node.centerPoint.x * scale
            let cy = node.centerPoint.y * scale
            minLeft = min(minLeft, cx - card.width * 0.5)
            maxRight = max(maxRight, cx + card.width * 0.5)
            minTop = min(minTop, cy - card.height * 0.5)
            maxBottom = max(maxBottom, cy + card.height * 0.5)
        }
        let spanW = max(1.0, maxRight - minLeft)
        let spanH = max(1.0, maxBottom - minTop)
        return ViewportState(
            scale: scale,
            translation: GraphPoint2D(
                x: 10.0 + (safeWidth - spanW) * 0.5 - minLeft,
                y: 26.0 + (safeHeight - spanH) * 0.5 - minTop
            ),
            viewportSize: safeSize,
            minScale: 0.22,
            maxScale: 1.5
        )
    }
}

/// 【职责说明】：将引擎层 `ChallengeDifficulty` 包装为符合 `Identifiable` 的分段控件选项适配器，避免跨越模块界限施加追溯性协议遵循。
/// 【设计模式】：适配器值对象 (Adapter Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 严格并发模块化隔离规范。
private struct ChallengeDifficultySegmentItem: Identifiable, Hashable {
    var id: String { difficulty.rawValue }
    let difficulty: ChallengeDifficulty
}
