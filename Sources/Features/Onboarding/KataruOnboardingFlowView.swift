import SwiftUI

/// 【职责说明】：描述首次引导流程的三阶段枚举（学習サイクル案内・探究分野とテーマ選択・オフラインプライバシー約束）。
/// 【设计模式】：有限步骤枚举 (Wizard Step Descriptor)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 并发安全规范。
public enum KataruOnboardingStep: Int, CaseIterable, Identifiable, Sendable {
    /// 第一步：阐述「原典抜粋＆2D図解盤 → 三眼診断＆問答 → 60秒口述＆FSRS-5」费曼学习闭环。
    case learningCycle = 0
    /// 第二步：选择初期探究学科与实时明暗和纸主题预览。
    case disciplineAndTheme = 1
    /// 第三步：终端内完结隐私承诺与自主学习定位声明。
    case offlinePromise = 2

    public var id: Int { rawValue }

    /// 地道日语步骤标题。
    public var japaneseTitle: String {
        switch self {
        case .learningCycle:
            return "語るノートの学習サイクル"
        case .disciplineAndTheme:
            return "探究分野と紙面テーマの選択"
        case .offlinePromise:
            return "完全オフライン・端末内完結の約束"
        }
    }

    /// 顶部步骤指示用简短日语标签。
    public var shortStepLabel: String {
        switch self {
        case .learningCycle: return "学習法"
        case .disciplineAndTheme: return "分野・紙面"
        case .offlinePromise: return "安心の約束"
        }
    }
}

/// 【职责说明】：KataruNote（語るノート）三阶段和纸墨色首次引导流程主视图，适配 iPhone 紧凑单栏与 iPad 居中宽屏，并支持昼夜主题实时变幻。
/// 【设计模式】：多步向导协调视图 (Step Wizard Coordinator View) + 组合装饰器复用。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)、迪米特法则(LoD)及 100% 原生日语体验红线（全色值取自 `KataruPalette`）。
public struct KataruOnboardingFlowView: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @Bindable private var themeManager: ThemeManager
    @State private var currentStep: KataruOnboardingStep = .learningCycle
    @State private var selectedDiscipline: StudyDiscipline?

    private let onSelectionFeedback: () -> Void
    private let onComplete: (StudyDiscipline?, ThemeFlavor, AppearancePreference) -> Void
    private let onSkip: (ThemeFlavor, AppearancePreference) -> Void

    /// 初始化三阶段首次引导流程视图。
    ///
    /// 【业务意图】：引导学习者理解三阶段费曼深化循环、选定初始专注学科与纸墨主题，并透明告知完全离线隐私原则。
    /// 【边界条件】：不直接依赖仓储或 `WorkspaceViewModel`；通过 `ThemeManager` 实现主题与明暗模式毫秒级实时预览，结果经回调交由上层统一落盘。
    /// 【副作用说明】：切换 Step 2 主题或外观选项时即时更新 `themeManager` 属性并触发轻量触觉。
    public init(
        themeManager: ThemeManager,
        initialDiscipline: StudyDiscipline? = nil,
        onSelectionFeedback: @escaping () -> Void = {},
        onComplete: @escaping (StudyDiscipline?, ThemeFlavor, AppearancePreference) -> Void,
        onSkip: @escaping (ThemeFlavor, AppearancePreference) -> Void
    ) {
        self.themeManager = themeManager
        self._selectedDiscipline = State(initialValue: initialDiscipline)
        self.onSelectionFeedback = onSelectionFeedback
        self.onComplete = onComplete
        self.onSkip = onSkip
    }

    private var isRegularWidth: Bool {
        horizontalSizeClass == .regular
    }

    private var contentMaxWidth: CGFloat {
        isRegularWidth ? 860 : .infinity
    }

    public var body: some View {
        ZStack {
            Color.clear
                .washiCanvasBackground(showPaperGrain: true, grainSeed: 2026, grainIntensity: 0.88)

            VStack(spacing: 0) {
                onboardingTopBar

                GeometryReader { viewportProxy in
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: isRegularWidth ? KataruSpacing.md : KataruSpacing.sm) {
                            stepContentView
                        }
                        .frame(maxWidth: contentMaxWidth, alignment: .leading)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.horizontal, isRegularWidth ? KataruSpacing.xl : KataruSpacing.md)
                        .padding(.top, isRegularWidth ? KataruSpacing.md : KataruSpacing.xs)
                        .padding(.bottom, isRegularWidth ? KataruSpacing.xl : KataruSpacing.md)
                        .frame(
                            minHeight: (currentStep == .learningCycle && isRegularWidth)
                                ? max(0, viewportProxy.size.height - KataruSpacing.xl)
                                : nil,
                            alignment: .center
                        )
                    }
                }

                onboardingBottomFooter
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }

    // MARK: - 顶部步骤指示与跳过栏

    private var onboardingTopBar: some View {
        VStack(spacing: KataruSpacing.xs) {
            ZStack {
                HStack(spacing: KataruSpacing.sm) {
                    HStack(spacing: 7) {
                        HankoSealCanvasView(
                            character: "語",
                            tintColor: palette.vermilion,
                            seed: 101,
                            isFilledSeal: true,
                            size: 26
                        )
                        Text("語るノート")
                            .font(KataruTypography.editorialTitle(scale: 0.80))
                            .foregroundStyle(palette.inkPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }

                    Spacer(minLength: 8)

                    Button {
                        onSelectionFeedback()
                        onSkip(themeManager.flavor, themeManager.appearancePreference)
                    } label: {
                        Text("スキップ")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(palette.inkSecondary)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(palette.sunken.opacity(0.85))
                                    .overlay(
                                        Capsule(style: .continuous)
                                            .strokeBorder(palette.hairline, lineWidth: 0.8)
                                    )
                            )
                    }
                    .buttonStyle(TactilePressButtonStyle())
                    .fixedSize(horizontal: true, vertical: false)
                    .accessibilityIdentifier("onboardingSkipButton")
                    .accessibilityLabel("ガイドをスキップして書斎へ進む")
                }

                // 物理中央揃えの進捗ピル（iPhone Dynamic Island 及び iPad 中央軸と完全一致）
                stepIndicatorPills
                    .fixedSize(horizontal: true, vertical: false)
            }
            .frame(maxWidth: contentMaxWidth)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, isRegularWidth ? KataruSpacing.xl : KataruSpacing.md)
            .padding(.vertical, KataruSpacing.sm)
        }
        .background(
            palette.surfaceElevated.opacity(palette.isDark ? 0.90 : 0.92)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(palette.hairline)
                        .frame(height: 0.8)
                }
        )
    }

    private var stepIndicatorPills: some View {
        HStack(spacing: 7) {
            HStack(spacing: 5) {
                ForEach(KataruOnboardingStep.allCases) { step in
                    let isCurrent = step == currentStep
                    let isCompleted = step.rawValue < currentStep.rawValue
                    Button {
                        guard step != currentStep else { return }
                        withAnimation(KataruMotion.snappySpring) {
                            currentStep = step
                        }
                        onSelectionFeedback()
                    } label: {
                        Capsule(style: .continuous)
                            .fill(stepDotColor(isCurrent: isCurrent, isCompleted: isCompleted))
                            .frame(width: isCurrent ? 24 : 8, height: 7)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("ステップ\(step.rawValue + 1) \(step.shortStepLabel)")
                }
            }

            Text("\(currentStep.rawValue + 1) / \(KataruOnboardingStep.allCases.count)")
                .font(KataruTypography.monoMetric(size: 11.5))
                .foregroundStyle(palette.isDark ? palette.inkPrimary.opacity(0.88) : palette.inkSecondary)
                .accessibilityIdentifier("onboardingStepCounter")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            Capsule(style: .continuous)
                .fill(palette.sunken)
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 0.8)
                )
        )
    }

    private func stepDotColor(isCurrent: Bool, isCompleted: Bool) -> Color {
        if isCurrent { return palette.vermilionReadable }
        if isCompleted { return palette.evergreenReadable }
        return palette.isDark ? palette.inkTertiary.opacity(0.68) : palette.inkTertiary.opacity(0.45)
    }

    // MARK: - 阶段内容分发

    @ViewBuilder
    private var stepContentView: some View {
        switch currentStep {
        case .learningCycle:
            stepOneLearningCycleBody
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .leading).combined(with: .opacity)
                ))
        case .disciplineAndTheme:
            stepTwoDisciplineAndThemeBody
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .leading).combined(with: .opacity)
                ))
        case .offlinePromise:
            stepThreeOfflinePromiseBody
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .leading).combined(with: .opacity)
                ))
        }
    }

    // MARK: - Step 1: 語るノートの学習サイクル

    private var stepOneLearningCycleBody: some View {
        VStack(alignment: .leading, spacing: isRegularWidth ? KataruSpacing.md : 10) {
            // 1. 無枠の和紙編集ヘッダー（余白と視線誘導を優先し、カードの入れ子・二重朱印・赤点罫線を廃する）
            VStack(alignment: .leading, spacing: isRegularWidth ? 6 : 4) {
                Text("ステップ1・学びの流れ")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(palette.vermilionReadable)

                Text(currentStep.japaneseTitle)
                    .font(KataruTypography.editorialTitle(scale: isRegularWidth ? 1.18 : 1.0))
                    .foregroundStyle(palette.inkPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text("「読んだつもり」を卒業し、自分の言葉で因果を語り切る3つのステップです。")
                    .font(.system(size: isRegularWidth ? 14 : 13, weight: .regular))
                    .foregroundStyle(palette.inkSecondary)
                    .lineSpacing(3.5)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, isRegularWidth ? 4 : 2)
            .padding(.top, isRegularWidth ? 2 : 0)

            // 2. プログラム生成3ステップ循環ループ図解カード
            OnboardingThreePillarLoopDiagram()

            // 3. 三つのステップ解説カード（高さ揃え・用語過負荷の排除・iPhone一画面完結）
            let pillars = OnboardingPillarSpecification.allPillars
            if isRegularWidth {
                HStack(alignment: .top, spacing: KataruSpacing.sm) {
                    ForEach(pillars) { pillar in
                        OnboardingPillarDetailCard(pillar: pillar, isCompactVertical: false)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(spacing: 8) {
                    ForEach(pillars) { pillar in
                        OnboardingPillarDetailCard(pillar: pillar, isCompactVertical: true)
                    }
                }
            }
        }
    }

    // MARK: - Step 2: 探究分野と紙面テーマの選択

    private var stepTwoDisciplineAndThemeBody: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.md) {
            WashiOnboardingHeroCard(
                stepLabel: "ステップ2・書斎の初期設定",
                title: currentStep.japaneseTitle,
                subtitle: "最初に深掘りしたい専門領域と、昼夜問わず目に馴染む紙面テーマをお選びください。あとから設定画面でいつでも切り替えられます。",
                sealCharacter: "書斎",
                sealTint: palette.indigoReadable,
                seed: 224
            )

            // 1. 学科聚焦选择卡
            disciplineSelectionCard

            // 2. 复用设计系统四套双模式主题画廊（实时刷新全屏调色板）
            ThemePreviewGallerySection(
                selectedFlavor: themeManager.flavor,
                onSelectFlavor: { newFlavor in
                    withAnimation(KataruMotion.snappySpring) {
                        themeManager.flavor = newFlavor
                    }
                    onSelectionFeedback()
                }
            )

            // 3. 复用设计系统昼夜外观切换分段器（实时切换 ライト / ダーク / システム連動）
            AppearancePreferenceSection(
                appearancePreference: $themeManager.appearancePreference,
                activeFlavor: themeManager.flavor,
                onChanged: { _ in
                    onSelectionFeedback()
                }
            )
        }
    }

    private var disciplineSelectionCard: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack(spacing: KataruSpacing.xs) {
                Label("探究する専門分野", systemImage: "books.vertical.fill")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.vermilion)

                Spacer()

                Text(selectedDiscipline?.shortJapaneseTitle ?? "全分野")
                    .font(KataruTypography.tagBadge())
                    .fontWeight(.semibold)
                    .foregroundStyle(selectedDiscipline.map { palette.readableColor(for: $0) } ?? palette.vermilion)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3.5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(selectedDiscipline.map { palette.color(for: $0).opacity(palette.isDark ? 0.20 : 0.11) } ?? palette.vermilionSoft)
                    )
            }

            // 全分野選択肢（デフォルト）
            let isAllSelected = (selectedDiscipline == nil)
            Button {
                withAnimation(KataruMotion.snappySpring) {
                    selectedDiscipline = nil
                }
                onSelectionFeedback()
            } label: {
                HStack(spacing: KataruSpacing.sm) {
                    Image(systemName: "square.grid.2x2")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(isAllSelected ? palette.onAccentInk : palette.vermilion)
                        .frame(width: 34, height: 34)
                        .background(
                            RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                                .fill(isAllSelected ? palette.vermilion : palette.vermilionSoft)
                        )

                    VStack(alignment: .leading, spacing: 2) {
                        Text("全分野を広く探究")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(palette.inkPrimary)
                        Text("6分野・24概念のすべてを横断しながら、自分の書棚を育てます。")
                            .font(.system(size: 11.5))
                            .foregroundStyle(palette.inkSecondary)
                            .lineLimit(2)
                    }

                    Spacer(minLength: 4)

                    if isAllSelected {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(palette.vermilion)
                    }
                }
                .padding(KataruSpacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .fill(isAllSelected ? palette.vermilionSoft.opacity(0.65) : palette.sunken)
                        .overlay(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .strokeBorder(isAllSelected ? palette.vermilion : palette.hairline, lineWidth: isAllSelected ? 1.5 : 0.9)
                        )
                )
            }
            .buttonStyle(TactilePressButtonStyle())
            .accessibilityIdentifier("onboardingDisciplineAllButton")

            // 六大学科可点选网格（iPhone 2列 / iPad 3列）
            let columns = isRegularWidth
                ? [GridItem(.flexible(), spacing: KataruSpacing.xs), GridItem(.flexible(), spacing: KataruSpacing.xs), GridItem(.flexible(), spacing: KataruSpacing.xs)]
                : [GridItem(.flexible(), spacing: KataruSpacing.xs), GridItem(.flexible(), spacing: KataruSpacing.xs)]

            LazyVGrid(columns: columns, spacing: KataruSpacing.xs) {
                ForEach(StudyDiscipline.allCases) { discipline in
                    disciplineTileButton(for: discipline)
                }
            }

            // 学科专属费曼诊断焦点说明条
            Text(activeDisciplineGuidanceText)
                .font(.system(size: 12))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(3.5)
                .editorialCallout(accentColor: selectedDiscipline.map { palette.color(for: $0) } ?? palette.indigo)
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func disciplineTileButton(for discipline: StudyDiscipline) -> some View {
        let isSelected = (selectedDiscipline == discipline)
        let accent = palette.color(for: discipline)
        let readableAccent = palette.readableColor(for: discipline)
        let selectedBadgeIconInk = (palette.isDark && discipline == .classicalJapaneseHistory) ? palette.canvas : palette.onAccentInk

        return Button {
            withAnimation(KataruMotion.snappySpring) {
                selectedDiscipline = (selectedDiscipline == discipline) ? nil : discipline
            }
            onSelectionFeedback()
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: discipline.symbolName)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(isSelected ? selectedBadgeIconInk : readableAccent)
                        .frame(width: 28, height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                                .fill(isSelected ? accent : accent.opacity(palette.isDark ? 0.22 : 0.12))
                        )

                    Spacer()

                    if isSelected {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(readableAccent)
                    }
                }

                Text(discipline.japaneseTitle)
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                Text(discipline.rootTagPath)
                    .font(KataruTypography.tagBadge())
                    .foregroundStyle(readableAccent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
            .frame(maxWidth: .infinity, minHeight: 88, alignment: .topLeading)
            .padding(KataruSpacing.sm)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                    .fill(isSelected ? accent.opacity(palette.isDark ? 0.20 : 0.10) : palette.surfaceElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .strokeBorder(isSelected ? accent : palette.hairline, lineWidth: isSelected ? 1.5 : 0.9)
                    )
            )
        }
        .buttonStyle(TactilePressButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(discipline.japaneseTitle)、\(isSelected ? "選択中" : "未選択")")
    }

    private var activeDisciplineGuidanceText: String {
        if let selectedDiscipline {
            return "\(selectedDiscipline.japaneseTitle)：\(selectedDiscipline.diagnosticFocusHint)"
        }
        return "全分野モード：IT設計・法学記述・財務会計・病態生理・物理統計・古文日本史の6分野を自在に行き来して学べます。"
    }

    // MARK: - Step 3: 完全オフライン・端末内完結の約束

    private var stepThreeOfflinePromiseBody: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.md) {
            WashiOnboardingHeroCard(
                stepLabel: "ステップ3・安心とプライバシー",
                title: currentStep.japaneseTitle,
                subtitle: "あなたの試行錯誤や口述の声は、誰にも覗かれない自分だけの書斎に大切に保管されます。",
                sealCharacter: "守",
                sealTint: palette.evergreenReadable,
                seed: 336
            )

            // 1. 隐私与自主权四大承诺卡
            let commitments = OnboardingPrivacyCommitment.allCommitments
            if isRegularWidth {
                LazyVGrid(
                    columns: [GridItem(.flexible(), spacing: KataruSpacing.sm), GridItem(.flexible(), spacing: KataruSpacing.sm)],
                    spacing: KataruSpacing.sm
                ) {
                    ForEach(commitments) { item in
                        OnboardingCommitmentCard(commitment: item)
                            .frame(maxHeight: .infinity, alignment: .topLeading)
                    }
                }
            } else {
                VStack(spacing: KataruSpacing.sm) {
                    ForEach(commitments) { item in
                        OnboardingCommitmentCard(commitment: item)
                    }
                }
            }

            // 2. 独立自主学习定位与非公式关联说明卡
            VStack(alignment: .leading, spacing: KataruSpacing.xs) {
                Label("自主学習ツールとしての位置づけ（ご留意事項）", systemImage: "info.circle.fill")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)

                Text("語るノートは、難関資格や専門書の内容を自分の言葉で整理・定着させるための独立した自己学習支援ツールです。IPA（独立行政法人情報処理推進機構）、法務省、厚生労働省、日本商工会議所その他の公式試験実施団体とは一切提携しておらず、試験の合否や公式見解を保証するものではありません。最新の法令・基準・診療指針は必ず公的機関の一次資料と併せてご確認ください。")
                    .font(.system(size: 12.5))
                    .foregroundStyle(palette.inkSecondary)
                    .lineSpacing(4)
                    .editorialCallout(accentColor: palette.inkSecondary)
            }
            .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)

            // 3. 起程前配置确认摘要卡
            onboardingReadySummaryCard
        }
    }

    private var onboardingReadySummaryCard: some View {
        HStack(spacing: KataruSpacing.sm) {
            HankoSealCanvasView(
                character: "開",
                tintColor: palette.vermilion,
                seed: 512,
                isFilledSeal: true,
                size: 38
            )

            VStack(alignment: .leading, spacing: 3) {
                Text("開架の準備が整いました")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(palette.inkPrimary)

                Text("分野：\(selectedDiscipline?.japaneseTitle ?? "全分野を広く探究") ／ 紙面：\(themeManager.flavor.japaneseTitle)（\(themeManager.appearancePreference.japaneseTitle)）")
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 4)
        }
        .sumiCard(elevation: .accented(palette.vermilion), cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    // MARK: - 底部操作导航栏

    private var onboardingBottomFooter: some View {
        VStack(spacing: 0) {
            HStack(spacing: KataruSpacing.sm) {
                if isRegularWidth {
                    Spacer(minLength: 0)
                }

                if currentStep != .learningCycle {
                    Button {
                        moveToPreviousStep()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 12, weight: .bold))
                            Text("戻る")
                                .font(.system(size: 14, weight: .semibold))
                        }
                        .foregroundStyle(palette.inkPrimary)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 13)
                        .background(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .fill(palette.sunken)
                                .overlay(
                                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                        .strokeBorder(palette.hairline, lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(TactilePressButtonStyle())
                    .accessibilityIdentifier("onboardingBackButton")
                }

                if currentStep == .offlinePromise {
                    Button {
                        onComplete(
                            selectedDiscipline,
                            themeManager.flavor,
                            themeManager.appearancePreference
                        )
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "books.vertical.fill")
                                .font(.system(size: 14, weight: .bold))
                            Text("書斎をひらく")
                                .font(.system(size: 15, weight: .bold))
                        }
                        .foregroundStyle(palette.onAccentInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13.5)
                        .background(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .fill(palette.vermilion)
                        )
                        .shadow(
                            color: palette.vermilion.opacity(palette.isDark ? 0.38 : 0.26),
                            radius: 10,
                            x: 0,
                            y: 4
                        )
                    }
                    .frame(maxWidth: isRegularWidth ? 420 : .infinity)
                    .buttonStyle(TactilePressButtonStyle())
                    .accessibilityIdentifier("onboardingCompleteButton")
                } else {
                    Button {
                        moveToNextStep()
                    } label: {
                        HStack(spacing: 8) {
                            Text("次へ進む")
                                .font(.system(size: 15, weight: .bold))
                            Image(systemName: "arrow.right")
                                .font(.system(size: 13.5, weight: .bold))
                        }
                        .foregroundStyle(palette.onAccentInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13.5)
                        .background(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .fill(palette.vermilion)
                        )
                    }
                    .frame(maxWidth: isRegularWidth ? 420 : .infinity)
                    .buttonStyle(TactilePressButtonStyle())
                    .accessibilityIdentifier("onboardingNextButton")
                }

                if isRegularWidth {
                    Spacer(minLength: 0)
                }
            }
            .frame(maxWidth: contentMaxWidth)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, isRegularWidth ? KataruSpacing.xl : KataruSpacing.md)
            .padding(.vertical, KataruSpacing.sm)
        }
        .background(
            palette.surfaceElevated.opacity(palette.isDark ? 0.94 : 0.96)
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(palette.hairline)
                        .frame(height: 0.9)
                }
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private func moveToNextStep() {
        guard let next = KataruOnboardingStep(rawValue: currentStep.rawValue + 1) else { return }
        withAnimation(KataruMotion.snappySpring) {
            currentStep = next
        }
        onSelectionFeedback()
    }

    private func moveToPreviousStep() {
        guard let prev = KataruOnboardingStep(rawValue: currentStep.rawValue - 1) else { return }
        withAnimation(KataruMotion.snappySpring) {
            currentStep = prev
        }
        onSelectionFeedback()
    }
}

// MARK: - 引导页和纸视觉子组件与领域描述模型

/// 【职责说明】：引导页各步骤顶部通用的和纸纤维英雄卡片（配朱印落款、步骤眉题与衬线主标题）。
/// 【设计模式】：复合展示卡片组件 (Editorial Hero Card)。
/// 【设计原则】：遵循单一职责原则(SRP)与 `WashiProceduralArt` 复用原则。
private struct WashiOnboardingHeroCard: View {
    @Environment(\.kataruPalette) private var palette
    let stepLabel: String
    let title: String
    let subtitle: String
    let sealCharacter: String
    let sealTint: Color
    let seed: Int

    var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack(alignment: .top, spacing: KataruSpacing.sm) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(stepLabel)
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(sealTint)

                    Text(title)
                        .font(KataruTypography.editorialTitle(scale: 1.06))
                        .foregroundStyle(palette.inkPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 6)

                HankoSealCanvasView(
                    character: sealCharacter,
                    tintColor: sealTint,
                    seed: seed,
                    isFilledSeal: true,
                    size: 44
                )
                .rotationEffect(.degrees(-4))
            }

            WashiKeisenDivider(accentDot: false)

            Text(subtitle)
                .font(.system(size: 13.5, weight: .regular))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(4.5)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(KataruSpacing.md)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                    .fill(palette.surfaceElevated)
                WashiFiberCanvas(seed: seed, intensity: 0.92)
                    .clipShape(RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous))
            }
            .overlay(
                RoundedRectangle(cornerRadius: KataruRadius.card, style: .continuous)
                    .strokeBorder(palette.hairline, lineWidth: 1.0)
            )
            .overlay(
                RoundedRectangle(cornerRadius: KataruRadius.card - 4, style: .continuous)
                    .strokeBorder(sealTint.opacity(0.20), lineWidth: 0.7)
                    .padding(4)
            )
            .shadow(color: palette.shadowColor.opacity(palette.isDark ? 0.85 : 0.95), radius: 12, x: 0, y: 4)
        )
    }
}

/// 【职责说明】：Step 1 专属程序化「原典抜粋・図解 → 執筆・三眼診断 → 60秒口述・復習」3步闭环矢量图解画布。
/// 【设计模式】：程序化矢量图解组件 (Procedural Diagram Canvas)。
/// 【设计原则】：遵循单一职责原则(SRP)与暗黑/浅色高对比几何排版原则，保障任意屏幕宽度下三节点互不遮挡。
private struct OnboardingThreePillarLoopDiagram: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private var isRegularWidth: Bool {
        horizontalSizeClass == .regular
    }

    private var diagramHeight: CGFloat {
        isRegularWidth ? 220 : 162
    }

    var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack(spacing: 8) {
                Label("3ステップの理解ループ", systemImage: "arrow.triangle.2.circlepath")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.indigoReadable)

                Spacer(minLength: 6)

                Text("読んで整理 → 書いて磨く → 声で定着")
                    .font(.system(size: isRegularWidth ? 11 : 10, weight: .semibold))
                    .foregroundStyle(palette.vermilionReadable)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule(style: .continuous).fill(palette.vermilionSoft))
            }

            GeometryReader { proxy in
                let width = max(240, proxy.size.width)
                let height = max(140, proxy.size.height)
                let cx = width * 0.5
                let spreadX = min(width * 0.285, isRegularWidth ? 210 : 112)
                let p1 = CGPoint(x: cx, y: 24)
                let p2 = CGPoint(x: cx + spreadX, y: height - 28)
                let p3 = CGPoint(x: cx - spreadX, y: height - 28)
                let triangleSpanY = max(60, (height - 28) - 24)
                let loopCenter = CGPoint(x: cx, y: 24 + triangleSpanY * 0.56)
                let innerRing: CGFloat = isRegularWidth ? 36 : 31
                let outerRing: CGFloat = isRegularWidth ? 52 : 40

                ZStack {
                    Canvas { context, _ in
                        // 1. 同心和本辅助引导圆环
                        for radius in [innerRing, outerRing] {
                            let ringRect = CGRect(
                                x: loopCenter.x - radius,
                                y: loopCenter.y - radius,
                                width: radius * 2,
                                height: radius * 2
                            )
                            context.stroke(
                                Path(ellipseIn: ringRect),
                                with: .color(palette.hairline.opacity(palette.isDark ? 0.65 : 0.80)),
                                style: StrokeStyle(lineWidth: 0.9, dash: [4, 4])
                            )
                        }

                        // 2. 三段单向弧形因果连线 + 中段方向箭头（直接连线，绝不叠加浊色墨晕圆斑）
                        drawCurvedLoopArrow(
                            from: p1,
                            to: p2,
                            center: loopCenter,
                            bulgeFactor: 0.20,
                            color: palette.indigoReadable,
                            in: &context
                        )
                        drawCurvedLoopArrow(
                            from: p2,
                            to: p3,
                            center: loopCenter,
                            bulgeFactor: isRegularWidth ? 0.08 : 0.10,
                            color: palette.vermilionReadable,
                            in: &context
                        )
                        drawCurvedLoopArrow(
                            from: p3,
                            to: p1,
                            center: loopCenter,
                            bulgeFactor: 0.20,
                            color: palette.evergreenReadable,
                            in: &context
                        )
                    }
                    .allowsHitTesting(false)

                    // 中心静谧标题（去掉多余朱印，避免与顶栏印章重复）
                    Text("理解の循環")
                        .font(.system(size: isRegularWidth ? 11.5 : 10.5, weight: .semibold, design: .serif))
                        .foregroundStyle(palette.isDark ? palette.inkPrimary.opacity(0.72) : palette.inkSecondary)
                        .position(loopCenter)

                    // 顶点 1：原典抜粋・図解
                    diagramNodePill(
                        stepCode: "1",
                        title: "原典抜粋・図解",
                        solidAccent: palette.indigo,
                        borderAccent: palette.indigoReadable,
                        softBg: palette.indigoSoft
                    )
                    .position(p1)

                    // 顶点 2：執筆・三眼診断
                    diagramNodePill(
                        stepCode: "2",
                        title: "執筆・三眼診断",
                        solidAccent: palette.vermilion,
                        borderAccent: palette.vermilionReadable,
                        softBg: palette.vermilionSoft
                    )
                    .frame(maxWidth: min(176, width * 0.45))
                    .position(p2)

                    // 顶点 3：60秒口述・復習
                    diagramNodePill(
                        stepCode: "3",
                        title: "60秒口述・復習",
                        solidAccent: palette.evergreen,
                        borderAccent: palette.evergreenReadable,
                        softBg: palette.evergreenSoft
                    )
                    .frame(maxWidth: min(176, width * 0.45))
                    .position(p3)
                }
            }
            .frame(height: diagramHeight)
            .padding(.horizontal, KataruSpacing.xs)
            .padding(.vertical, 2)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                    .fill(palette.sunken.opacity(palette.isDark ? 0.55 : 0.65))
            )
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: isRegularWidth ? KataruSpacing.md : KataruSpacing.sm)
    }

    private func diagramNodePill(
        stepCode: String,
        title: String,
        solidAccent: Color,
        borderAccent: Color,
        softBg: Color
    ) -> some View {
        HStack(spacing: 5) {
            Text(stepCode)
                .font(KataruTypography.monoMetric(size: 10.5))
                .foregroundStyle(palette.onAccentInk)
                .frame(width: 18, height: 18)
                .background(Circle().fill(solidAccent))

            Text(title)
                .font(.custom("HiraginoSans-W6", size: isRegularWidth ? 12 : 11))
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
        }
        .padding(.horizontal, isRegularWidth ? 10 : 8)
        .padding(.vertical, isRegularWidth ? 6 : 5)
        .background(
            Capsule(style: .continuous)
                .fill(palette.surfaceElevated)
                .overlay(
                    Capsule(style: .continuous)
                        .fill(softBg.opacity(0.40))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(borderAccent.opacity(0.68), lineWidth: 1.2)
                )
                .shadow(color: palette.shadowColor.opacity(0.55), radius: 5, x: 0, y: 2)
        )
    }

    private func drawCurvedLoopArrow(
        from start: CGPoint,
        to end: CGPoint,
        center: CGPoint,
        bulgeFactor: CGFloat,
        color: Color,
        in context: inout GraphicsContext
    ) {
        let dx = end.x - start.x
        let dy = end.y - start.y
        let length = max(1, hypot(dx, dy))
        let mid = CGPoint(x: (start.x + end.x) * 0.5, y: (start.y + end.y) * 0.5)

        // 计算朝向环中心外侧的法线向量，使弧线向外部张开。
        var nx = -dy / length
        var ny = dx / length
        let toMidX = mid.x - center.x
        let toMidY = mid.y - center.y
        if (nx * toMidX + ny * toMidY) < 0 {
            nx = -nx
            ny = -ny
        }

        let control = CGPoint(
            x: mid.x + nx * length * bulgeFactor,
            y: mid.y + ny * length * bulgeFactor
        )

        var path = Path()
        path.move(to: start)
        path.addQuadCurve(to: end, control: control)
        context.stroke(
            path,
            with: .color(color.opacity(0.72)),
            style: StrokeStyle(lineWidth: 1.8, lineCap: .round)
        )

        // 在二次贝塞尔弧中点附近 (t = 0.5) 绘制清晰方向箭头，避免被顶点胶囊遮挡。
        let t: CGFloat = 0.5
        let mt = 1 - t
        let tip = CGPoint(
            x: mt * mt * start.x + 2 * mt * t * control.x + t * t * end.x,
            y: mt * mt * start.y + 2 * mt * t * control.y + t * t * end.y
        )
        let tx = 2 * mt * (control.x - start.x) + 2 * t * (end.x - control.x)
        let ty = 2 * mt * (control.y - start.y) + 2 * t * (end.y - control.y)
        let angle = atan2(ty, tx)
        let arrowLength: CGFloat = 7.5
        let spread: CGFloat = .pi / 5.5

        var arrowHead = Path()
        arrowHead.move(to: CGPoint(
            x: tip.x - cos(angle - spread) * arrowLength,
            y: tip.y - sin(angle - spread) * arrowLength
        ))
        arrowHead.addLine(to: tip)
        arrowHead.addLine(to: CGPoint(
            x: tip.x - cos(angle + spread) * arrowLength,
            y: tip.y - sin(angle + spread) * arrowLength
        ))
        context.stroke(
            arrowHead,
            with: .color(color),
            style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round)
        )
    }
}

/// 【职责说明】：Step 1 引导三支柱描述数据结构。
/// 【设计模式】：不可变视图模型值对象 (Specification DTO)。
/// 【设计原则】：遵循单一职责原则(SRP)与数据驱动布局规范。
private struct OnboardingPillarSpecification: Identifiable, Sendable {
    let id: Int
    let stepBadge: String
    let title: String
    let description: String
    let symbolName: String
    let tone: KataruSemanticTone

    static let allPillars: [OnboardingPillarSpecification] = [
        OnboardingPillarSpecification(
            id: 1,
            stepBadge: "ステップ1",
            title: "原典抜粋・図解",
            description: "文献や条文の要点を切り出し、原因と結果のつながりを図解盤で整理します。",
            symbolName: "point.3.connected.trianglepath.dotted",
            tone: .indigo
        ),
        OnboardingPillarSpecification(
            id: 2,
            stepBadge: "ステップ2",
            title: "執筆・三眼診断",
            description: "自分の言葉で書いた下書きから曖昧な箇所を見つけ、対話で言い換えを深めます。",
            symbolName: "eye.trianglebadge.exclamationmark.fill",
            tone: .vermilion
        ),
        OnboardingPillarSpecification(
            id: 3,
            stepBadge: "ステップ3",
            title: "60秒口述・復習",
            description: "原稿を見ずに60秒で声に出して説明し、記憶曲線に沿った復習で定着させます。",
            symbolName: "waveform.and.mic",
            tone: .evergreen
        )
    ]
}

/// 【职责说明】：渲染单个引导步骤解说卡（支持 iPhone 单画面紧凑横向行与 iPad 三栏等高卡片）。
/// 【设计模式】：可复用数据驱动卡片视图。
/// 【设计原则】：遵循单一职责原则(SRP)、暗黑高可读语义色与 `sumiCard` 装饰器复用规范。
private struct OnboardingPillarDetailCard: View {
    @Environment(\.kataruPalette) private var palette
    let pillar: OnboardingPillarSpecification
    let isCompactVertical: Bool

    private var readableAccent: Color {
        switch pillar.tone {
        case .neutral: return palette.inkSecondary
        case .vermilion: return palette.vermilionReadable
        case .indigo: return palette.indigoReadable
        case .evergreen: return palette.evergreenReadable
        case .ochre: return palette.ochreReadable
        case .crimson: return palette.crimsonReadable
        }
    }

    private var softBg: Color {
        pillar.tone.colors(in: palette).softBackground
    }

    var body: some View {
        Group {
            if isCompactVertical {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: pillar.symbolName)
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(readableAccent)
                        .frame(width: 28, height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                                .fill(softBg)
                        )

                    VStack(alignment: .leading, spacing: 2.5) {
                        HStack(spacing: 6) {
                            Text(pillar.stepBadge)
                                .font(.custom("HiraginoSans-W6", size: 10.5))
                                .foregroundStyle(readableAccent)
                            Text(pillar.title)
                                .font(.custom("HiraginoSans-W6", size: 13.5))
                                .foregroundStyle(palette.inkPrimary)
                                .lineLimit(1)
                        }

                        Text(pillar.description)
                            .font(.custom("HiraginoSans-W3", size: 12))
                            .foregroundStyle(palette.inkSecondary)
                            .lineSpacing(3.0)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: 10)
            } else {
                VStack(alignment: .leading, spacing: KataruSpacing.xs) {
                    HStack(spacing: KataruSpacing.xs) {
                        Image(systemName: pillar.symbolName)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(readableAccent)
                            .frame(width: 30, height: 30)
                            .background(
                                RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                                    .fill(softBg)
                            )

                        VStack(alignment: .leading, spacing: 2) {
                            Text(pillar.stepBadge)
                                .font(.custom("HiraginoSans-W6", size: 10.5))
                                .foregroundStyle(readableAccent)
                            Text(pillar.title)
                                .font(.custom("HiraginoSans-W6", size: 14))
                                .foregroundStyle(palette.inkPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer(minLength: 0)
                    }

                    Text(pillar.description)
                        .font(.custom("HiraginoSans-W3", size: 12.5))
                        .foregroundStyle(palette.inkSecondary)
                        .lineSpacing(4.0)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
            }
        }
    }
}

/// 【职责说明】：Step 3 离线隐私与自主性承诺条目的不可变规格模型。
/// 【设计模式】：不可变数据规格值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
private struct OnboardingPrivacyCommitment: Identifiable, Sendable {
    let id: Int
    let title: String
    let detail: String
    let symbolName: String
    let tone: KataruSemanticTone

    static let allCommitments: [OnboardingPrivacyCommitment] = [
        OnboardingPrivacyCommitment(
            id: 1,
            title: "端末内ストレージ（SwiftData）完結",
            detail: "作成した素描ノート・原典ハイライト・2D図解盤・FSRS-5復習履歴はすべてお使いの端末内のみに保存されます。",
            symbolName: "externaldrive.badge.checkmark",
            tone: .evergreen
        ),
        OnboardingPrivacyCommitment(
            id: 2,
            title: "アカウント不要・クラウド依存なし",
            detail: "会員登録やログインは一切不要です。オフライン環境でも動作し、いつでもJSON形式で全データを書き出して保管できます。",
            symbolName: "lock.shield.fill",
            tone: .indigo
        ),
        OnboardingPrivacyCommitment(
            id: 3,
            title: "計測・広告トラッキングゼロ",
            detail: "行動解析や広告SDKは一切含みません。思考の試行錯誤や苦手領域が外部へ送信されることはありません。",
            symbolName: "eye.slash.fill",
            tone: .vermilion
        ),
        OnboardingPrivacyCommitment(
            id: 4,
            title: "端末内音声認識と練習モード自動切替",
            detail: "60秒口述講義はオンデバイス音声認識を優先します。マイクを使えない環境でもテキスト練習モードへ穏やかに移行します。",
            symbolName: "waveform.and.mic",
            tone: .ochre
        )
    ]
}

/// 【职责说明】：Step 3 单个隐私承诺卡片视图。
/// 【设计模式】：展示卡片子组件。
/// 【设计原则】：遵循单一职责原则(SRP)与 `KataruPalette` 语义着色原则。
private struct OnboardingCommitmentCard: View {
    @Environment(\.kataruPalette) private var palette
    let commitment: OnboardingPrivacyCommitment

    var body: some View {
        let toneColors = commitment.tone.colors(in: palette)

        HStack(alignment: .top, spacing: KataruSpacing.sm) {
            Image(systemName: commitment.symbolName)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(toneColors.foreground)
                .frame(width: 34, height: 34)
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                        .fill(toneColors.softBackground)
                )

            VStack(alignment: .leading, spacing: 3) {
                Text(commitment.title)
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(palette.inkPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(commitment.detail)
                    .font(.system(size: 12))
                    .foregroundStyle(palette.inkSecondary)
                    .lineSpacing(3.5)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
    }
}
