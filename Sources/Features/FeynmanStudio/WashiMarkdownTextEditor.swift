import SwiftUI
import UIKit

/// 【职责说明】：Bear 风格和纸/墨黑日语 Markdown 实时语法高亮文本视图（基于 `UITextView` 封装，保护日文假名汉字转换 IME 状态）。
/// 【设计模式】：视图适配器模式 (UIKit Representable Adapter)。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)，高亮着色完全委托 `MarkdownSyntaxHighlighter` 与 `KataruPalette`。
public struct WashiMarkdownTextViewRepresentable: UIViewRepresentable {
    @Environment(\.kataruPalette) private var palette

    @Binding private var text: String
    @Binding private var selectedRange: NSRange

    private let highlighter: MarkdownSyntaxHighlighter
    private let jargonSuggestions: [JargonRewriteSuggestion]
    private let gaps: [DetectedGap]
    private let fontSize: Double
    private let lineSpacingMultiplier: Double
    private let showRubyReadings: Bool
    private let minimumHeight: CGFloat
    private let placeholderText: String
    private let onQuickInsertFromAccessory: ((MarkdownQuickInsertAction) -> Void)?
    private let onSaveRevisionShortcut: (() -> Void)?

    /// 初始化 UIKit 日语 Markdown 实时着色编辑器视图适配器。
    ///
    /// 【业务意图】：提供大段长文本编辑时的 120Hz 滚动流畅度、波浪线术语提示及稳定光标保持。
    /// 【边界条件】：在日文 IME 组合输入态（`markedTextRange != nil`）严格跳过属性重写，绝不中断候选字转换。
    /// 【副作用说明】：通过 Binding 双向同步文本和光标 `NSRange`。
    public init(
        text: Binding<String>,
        selectedRange: Binding<NSRange>,
        highlighter: MarkdownSyntaxHighlighter,
        jargonSuggestions: [JargonRewriteSuggestion],
        gaps: [DetectedGap],
        fontSize: Double,
        lineSpacingMultiplier: Double,
        showRubyReadings: Bool,
        minimumHeight: CGFloat = 300,
        placeholderText: String = "原典を見ずに、まずは「なぜそうなるか」を自分の言葉で3行書いてみましょう…",
        onQuickInsertFromAccessory: ((MarkdownQuickInsertAction) -> Void)? = nil,
        onSaveRevisionShortcut: (() -> Void)? = nil
    ) {
        self._text = text
        self._selectedRange = selectedRange
        self.highlighter = highlighter
        self.jargonSuggestions = jargonSuggestions
        self.gaps = gaps
        self.fontSize = fontSize
        self.lineSpacingMultiplier = lineSpacingMultiplier
        self.showRubyReadings = showRubyReadings
        self.minimumHeight = minimumHeight
        self.placeholderText = placeholderText
        self.onQuickInsertFromAccessory = onQuickInsertFromAccessory
        self.onSaveRevisionShortcut = onSaveRevisionShortcut
    }

    /// 【业务意图】：构造 UIKit `UITextViewDelegate` 协调器，衔接 SwiftUI 状态绑定与原生输入法事件。
    /// 【边界条件】：在主线程上下文中运行，确保文本同步无竞态。
    /// 【副作用说明】：分配协调器实例。
    public func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    /// 【业务意图】：构建定制和纸排版的 `BearPaperTextView` 实例并挂载键盘辅助工具条。
    /// 【边界条件】：禁用智能引号/破折号以保护 Markdown 与 `《》` / `[[]]` 语法符号完整。
    /// 【副作用说明】：初始化 UIKit 原生视图及初始富文本排版属性。
    public func makeUIView(context: Context) -> BearPaperTextView {
        let textView = BearPaperTextView()
        textView.delegate = context.coordinator
        textView.backgroundColor = .clear
        textView.isScrollEnabled = true
        textView.alwaysBounceVertical = true
        textView.keyboardDismissMode = .interactive
        textView.autocorrectionType = .default
        textView.autocapitalizationType = .none
        textView.smartDashesType = .no
        textView.smartQuotesType = .no
        textView.textContainerInset = UIEdgeInsets(top: 8, left: 2, bottom: 20, right: 2)
        textView.textContainer.lineFragmentPadding = 0
        textView.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let accessoryToolbar = buildAccessoryToolbar(coordinator: context.coordinator, palette: palette)
        textView.inputAccessoryView = accessoryToolbar

        applyStyledText(to: textView, coordinator: context.coordinator, force: true)
        return textView
    }

    /// 【业务意图】：在外部正文、三眼漏洞提示或纸墨明暗主题变动时增量同步编辑器视觉状态。
    /// 【边界条件】：严格检测 `markedTextRange == nil`，保护日文仮名漢字変換候选框不被中断。
    /// 【副作用说明】：按需更新高亮富文本属性、光标选区及占位提示文字。
    public func updateUIView(_ uiView: BearPaperTextView, context: Context) {
        context.coordinator.parent = self
        uiView.tintColor = UIColor(palette.vermilion)
        uiView.placeholderLabel.text = placeholderText
        uiView.placeholderLabel.textColor = UIColor(palette.inkTertiary)
        uiView.placeholderLabel.font = UIFont.systemFont(ofSize: CGFloat(fontSize), weight: .regular)
        uiView.placeholderLabel.isHidden = !text.isEmpty
        uiView.minimumIntrinsicHeight = minimumHeight

        if let accessory = uiView.inputAccessoryView {
            updateAccessoryAppearance(accessory, palette: palette)
        }

        // 若正在进行日语假名汉字变换，绝不强制重置 attributedText 以保护 IME 组词状态
        guard uiView.markedTextRange == nil else { return }

        let styleFingerprint = HighlightStyleFingerprint(
            isDark: palette.isDark,
            fontSize: fontSize,
            lineSpacing: lineSpacingMultiplier,
            showRuby: showRubyReadings,
            jargonCount: jargonSuggestions.count,
            gapCount: gaps.count,
            jargonSignature: jargonSuggestions.map(\.term).joined(separator: "|")
        )

        let textChanged = (uiView.text != text)
        let styleChanged = (context.coordinator.lastFingerprint != styleFingerprint)

        if textChanged || styleChanged {
            context.coordinator.lastFingerprint = styleFingerprint
            applyStyledText(to: uiView, coordinator: context.coordinator, force: textChanged || styleChanged)
        } else if uiView.selectedRange != selectedRange {
            let maxLen = (uiView.text as NSString).length
            let clampedLoc = min(maxLen, max(0, selectedRange.location))
            let clampedLen = min(maxLen - clampedLoc, max(0, selectedRange.length))
            let target = NSRange(location: clampedLoc, length: clampedLen)
            if uiView.selectedRange != target {
                uiView.selectedRange = target
            }
        }
    }

    private func applyStyledText(to textView: BearPaperTextView, coordinator: Coordinator, force: Bool) {
        guard force else { return }
        coordinator.isApplyingProgrammaticAttributes = true
        defer { coordinator.isApplyingProgrammaticAttributes = false }

        let options = MarkdownHighlightOptions(
            mode: .liveSourceEditor,
            baseFontSize: fontSize,
            lineSpacingMultiplier: lineSpacingMultiplier,
            showRubyReadings: showRubyReadings,
            dimSyntaxPunctuation: true,
            highlightJargonSuggestions: false
        )

        let styled = highlighter.makeUIKitAttributedString(
            markdown: text,
            palette: palette,
            jargonSuggestions: jargonSuggestions,
            gaps: [],
            options: options
        )

        let targetRange: NSRange
        let newLen = styled.length
        let requestedLoc = selectedRange.location
        let requestedLen = selectedRange.length
        if requestedLoc <= newLen {
            let safeLen = min(newLen - requestedLoc, max(0, requestedLen))
            targetRange = NSRange(location: requestedLoc, length: safeLen)
        } else {
            let current = textView.selectedRange
            let safeLoc = min(newLen, max(0, current.location))
            let safeLen = min(newLen - safeLoc, max(0, current.length))
            targetRange = NSRange(location: safeLoc, length: safeLen)
        }

        textView.attributedText = styled
        textView.typingAttributes = [
            .font: UIFont.systemFont(ofSize: CGFloat(fontSize), weight: .regular),
            .foregroundColor: UIColor(palette.inkPrimary),
            .paragraphStyle: {
                let ps = NSMutableParagraphStyle()
                ps.lineHeightMultiple = CGFloat(lineSpacingMultiplier)
                ps.lineBreakMode = .byWordWrapping
                return ps
            }()
        ]
        textView.selectedRange = targetRange
        textView.placeholderLabel.isHidden = !text.isEmpty
        textView.invalidateIntrinsicContentSize()
    }

    private func buildAccessoryToolbar(coordinator: Coordinator, palette: KataruPalette) -> UIView {
        let bar = UIToolbar(frame: CGRect(x: 0, y: 0, width: 320, height: 42))
        bar.barStyle = palette.isDark ? .black : .default
        bar.tintColor = UIColor(palette.vermilion)
        bar.backgroundColor = UIColor(palette.surfaceElevated)

        let rubyBtn = UIBarButtonItem(
            title: "《ルビ》",
            style: .plain,
            target: coordinator,
            action: #selector(Coordinator.handleAccessoryRuby)
        )
        let linkBtn = UIBarButtonItem(
            title: "[[リンク]]",
            style: .plain,
            target: coordinator,
            action: #selector(Coordinator.handleAccessoryLink)
        )
        let causalBtn = UIBarButtonItem(
            title: "なぜなら",
            style: .plain,
            target: coordinator,
            action: #selector(Coordinator.handleAccessoryCausal)
        )
        let boundaryBtn = UIBarButtonItem(
            title: "ただし",
            style: .plain,
            target: coordinator,
            action: #selector(Coordinator.handleAccessoryBoundary)
        )
        let flex = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let saveBtn = UIBarButtonItem(
            title: "履歴保存",
            style: .done,
            target: coordinator,
            action: #selector(Coordinator.handleAccessorySave)
        )
        let dismissBtn = UIBarButtonItem(
            image: UIImage(systemName: "keyboard.chevron.compact.down"),
            style: .plain,
            target: coordinator,
            action: #selector(Coordinator.handleAccessoryDismissKeyboard)
        )
        bar.setItems([rubyBtn, linkBtn, causalBtn, boundaryBtn, flex, saveBtn, dismissBtn], animated: false)
        bar.sizeToFit()
        return bar
    }

    private func updateAccessoryAppearance(_ view: UIView, palette: KataruPalette) {
        guard let bar = view as? UIToolbar else { return }
        bar.barStyle = palette.isDark ? .black : .default
        bar.tintColor = UIColor(palette.vermilion)
        bar.barTintColor = UIColor(palette.surfaceElevated)
    }

    /// 【职责说明】：跟踪高亮样式指纹以跳过冗余 UIKit 重排，保障输入高帧率响应。
    /// 【设计模式】：不可变值快照 (Dirty-Check Fingerprint)。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    fileprivate struct HighlightStyleFingerprint: Equatable {
        let isDark: Bool
        let fontSize: Double
        let lineSpacing: Double
        let showRuby: Bool
        let jargonCount: Int
        let gapCount: Int
        let jargonSignature: String
    }

    /// 【职责说明】：UIKit `UITextViewDelegate` 协调器，负责实时双向同步文本、光标选区及键盘工具条事件。
    /// 【设计模式】：委托协调器 (Delegate Coordinator)。
    /// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `@MainActor` 并发安全。
    @MainActor
    public final class Coordinator: NSObject, UITextViewDelegate {
        var parent: WashiMarkdownTextViewRepresentable
        var isApplyingProgrammaticAttributes = false
        fileprivate var lastFingerprint: HighlightStyleFingerprint?

        init(parent: WashiMarkdownTextViewRepresentable) {
            self.parent = parent
        }

        /// 【业务意图】：在文本内容改变时即时回写绑定值，并在非组合输入期立刻重新渲染高亮语法。
        /// 【边界条件】：忽略由 `applyStyledText` 程序化赋值引发的递归回响。
        /// 【副作用说明】：更新 SwiftUI `text` 与 `selectedRange` 绑定。
        public func textViewDidChange(_ textView: UITextView) {
            guard !isApplyingProgrammaticAttributes else { return }
            if let bearView = textView as? BearPaperTextView {
                bearView.placeholderLabel.isHidden = !textView.text.isEmpty
            }

            // IME 未确定拼音期先保持文本与选区同步，避免打断候选词条
            let updatedText = textView.text ?? ""
            let currentRange = textView.selectedRange
            parent.selectedRange = currentRange
            if parent.text != updatedText {
                parent.text = updatedText
            }
            if textView.markedTextRange == nil, let bearView = textView as? BearPaperTextView {
                parent.applyStyledText(to: bearView, coordinator: self, force: true)
            }
        }

        /// 【业务意图】：保持外部工具栏按钮的插入锚点始终与用户真实光标/选区同步。
        /// 【边界条件】：在程序性重绘期间屏蔽不必要的选区抖动更新。
        /// 【副作用说明】：更新 `parent.selectedRange`。
        public func textViewDidChangeSelection(_ textView: UITextView) {
            guard !isApplyingProgrammaticAttributes else { return }
            let range = textView.selectedRange
            if parent.selectedRange != range {
                parent.selectedRange = range
            }
        }

        @objc func handleAccessoryRuby() {
            parent.onQuickInsertFromAccessory?(.rubyAnnotation)
        }

        @objc func handleAccessoryLink() {
            parent.onQuickInsertFromAccessory?(.conceptLink)
        }

        @objc func handleAccessoryCausal() {
            parent.onQuickInsertFromAccessory?(.causalScaffold)
        }

        @objc func handleAccessoryBoundary() {
            parent.onQuickInsertFromAccessory?(.boundaryCallout)
        }

        @objc func handleAccessorySave() {
            parent.onSaveRevisionShortcut?()
        }

        @objc func handleAccessoryDismissKeyboard() {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
    }
}

/// 【职责说明】：具备占位符自动排版与最小呼吸高度控制的定制 Bear 风格 `UITextView` 子类。
/// 【设计模式】：模板定制控件 (Customized Native TextView)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public final class BearPaperTextView: UITextView {
    let placeholderLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    var minimumIntrinsicHeight: CGFloat = 300 {
        didSet {
            if abs(oldValue - minimumIntrinsicHeight) > 0.5 {
                invalidateIntrinsicContentSize()
            }
        }
    }

    override init(frame: CGRect, textContainer: NSTextContainer?) {
        super.init(frame: frame, textContainer: textContainer)
        setupPlaceholder()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupPlaceholder()
    }

    private func setupPlaceholder() {
        addSubview(placeholderLabel)
        NSLayoutConstraint.activate([
            placeholderLabel.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            placeholderLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 2),
            placeholderLabel.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -2),
            placeholderLabel.widthAnchor.constraint(lessThanOrEqualTo: widthAnchor, constant: -4)
        ])
    }

    public override var intrinsicContentSize: CGSize {
        let base = super.intrinsicContentSize
        return CGSize(width: base.width, height: max(minimumIntrinsicHeight, base.height))
    }
}

/// 【职责说明】：封装快捷工具栏、实时纸墨高亮编辑区与底部语言学/三眼微指标条的完整 Bear 级写作组件。
/// 【设计模式】：复合交互编辑容器 (Composite Editorial Composer)。
/// 【设计原则】：遵循单一职责原则(SRP)与 `sumiCard` 纸墨装饰规范。
public struct BearEditorialMarkdownComposer: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    private let workspace: KataruWorkspaceViewModel
    @Bindable private var controller: FeynmanStudioSessionController
    @State private var showFormatToolbar: Bool = false
    @State private var isLiveEditing: Bool = false

    /// 初始化 Bear 风格复合和纸写作编辑器。
    ///
    /// 【业务意图】：将工具条、原生实时着色编辑区、快捷因果/比喻插入胶囊与实时汉字率/摩尔数底条融合为一体。
    /// 【边界条件】：兼容 iPhone 窄屏横向滚动工具条与 iPad 宽屏大面积呼吸写作区。
    /// 【副作用说明】：通过 `controller` 与 `workspace` 执行防抖三眼诊断和撤销栈记录。
    public init(
        workspace: KataruWorkspaceViewModel,
        controller: FeynmanStudioSessionController
    ) {
        self.workspace = workspace
        self.controller = controller
    }

    public var body: some View {
        let activeConcept = workspace.activeConcept
        let report = workspace.activeReport ?? activeConcept?.lastReport
        let audience = activeConcept?.targetAudience ?? workspace.profile.preferredAudience

        let isCompactWidth = (horizontalSizeClass == .compact)
        let placeholderText = activeConcept.map {
            "「\($0.title)」を\(audience.speakingRolePhrase)つもりで、専門用語を使わずに書いてみましょう…"
        } ?? "原典を見ずに自分の言葉で説明を書いてみましょう…"

        VStack(spacing: 0) {
            if isLiveEditing {
                if showFormatToolbar {
                    toolbarRibbon
                        .transition(.move(edge: .top).combined(with: .opacity))
                    WashiKeisenDivider(accentDot: false)
                }

                WashiMarkdownTextViewRepresentable(
                    text: Binding(
                        get: { controller.draftBuffer },
                        set: { newValue in
                            controller.handleDraftChanged(newValue, workspace: workspace)
                        }
                    ),
                    selectedRange: $controller.editorSelection,
                    highlighter: workspace.container.markdownHighlighter,
                    jargonSuggestions: report?.jargonSuggestions ?? [],
                    gaps: report?.gaps ?? [],
                    fontSize: workspace.profile.bodyFontSize,
                    lineSpacingMultiplier: workspace.profile.lineSpacingMultiplier,
                    showRubyReadings: workspace.profile.showRubyAnnotations,
                    minimumHeight: isCompactWidth ? 440 : 540,
                    placeholderText: placeholderText,
                    onQuickInsertFromAccessory: { action in
                        controller.performQuickInsert(action, workspace: workspace)
                    },
                    onSaveRevisionShortcut: {
                        controller.saveMilestoneRevision(workspace: workspace)
                    }
                )
                .frame(minHeight: isCompactWidth ? 440 : 540, maxHeight: isCompactWidth ? 600 : 700)
            } else {
                BearComposedMarkdownView(
                    markdown: controller.draftBuffer,
                    highlighter: workspace.container.markdownHighlighter,
                    fontSize: workspace.profile.bodyFontSize,
                    lineSpacingMultiplier: workspace.profile.lineSpacingMultiplier,
                    showRubyReadings: workspace.profile.showRubyAnnotations,
                    placeholderText: placeholderText,
                    onTapConceptLink: { targetTitle in
                        if let linked = workspace.concepts.first(where: { $0.title == targetTitle }) {
                            workspace.selectConcept(linked)
                            workspace.container.haptics.triggerSoftSelection()
                        }
                    },
                    onRequestEdit: {
                        withAnimation(KataruMotion.snappySpring) {
                            isLiveEditing = true
                        }
                        workspace.container.haptics.triggerSoftSelection()
                    }
                )
                .padding(.vertical, 6)
                .padding(.horizontal, 4)
            }

            editorMetricsFooter(audience: audience, report: report, isCompactWidth: isCompactWidth)
        }
        .background(Color.clear)
        .sheet(isPresented: $controller.isConceptLinkPickerPresented) {
            ConceptLinkPickerSheet(
                concepts: workspace.concepts,
                activeConceptId: activeConcept?.id,
                onSelectConcept: { selected in
                    controller.insertConceptReference(title: selected.title, workspace: workspace)
                }
            )
            .presentationDetents([.medium, .large])
        }
    }

    private var toolbarRibbon: some View {
        HStack(spacing: KataruSpacing.xs) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(MarkdownQuickInsertAction.allCases) { action in
                        Button {
                            controller.performQuickInsert(action, workspace: workspace)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: action.symbolName)
                                    .font(.system(size: 11, weight: .semibold))
                                Text(action.buttonTitle)
                                    .font(.system(size: 11.5, weight: .semibold))
                            }
                            .foregroundStyle(toolbarAccent(for: action))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5.5)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(palette.sunken)
                                    .overlay(
                                        Capsule(style: .continuous)
                                            .strokeBorder(palette.hairline, lineWidth: 0.8)
                                    )
                            )
                        }
                        .buttonStyle(TactilePressButtonStyle())
                        .accessibilityLabel(action.accessibilityLabel)
                    }
                }
                .padding(.vertical, 4)
            }

            HStack(spacing: 4) {
                Button {
                    controller.performUndo(workspace: workspace)
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(workspace.container.commandStack.canUndo ? palette.inkPrimary : palette.inkTertiary)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(palette.sunken))
                }
                .buttonStyle(TactilePressButtonStyle())
                .disabled(!workspace.container.commandStack.canUndo)
                .accessibilityLabel("直前の操作を取り消す")

                Button {
                    controller.performRedo(workspace: workspace)
                } label: {
                    Image(systemName: "arrow.uturn.forward")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(workspace.container.commandStack.canRedo ? palette.inkPrimary : palette.inkTertiary)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(palette.sunken))
                }
                .buttonStyle(TactilePressButtonStyle())
                .disabled(!workspace.container.commandStack.canRedo)
                .accessibilityLabel("取り消した操作をやり直す")
            }
        }
        .padding(.horizontal, KataruSpacing.sm)
        .padding(.vertical, 6)
        .background(palette.surfaceElevated)
    }

    private func editorMetricsFooter(audience: AudienceLevel, report: GapDiagnosticReport?, isCompactWidth: Bool) -> some View {
        let metrics = controller.liveReadability
        let kanjiPct = Int((metrics.kanjiRatio * 100.0).rounded())
        let maxKanjiPct = Int((audience.maxRecommendedKanjiRatio * 100.0).rounded())
        let isKanjiOver = metrics.kanjiRatio > audience.maxRecommendedKanjiRatio

        return HStack(spacing: 8) {
            Text(isCompactWidth ? "\(metrics.totalCharacters)字 ・ 漢字 \(kanjiPct)%" : "\(metrics.totalCharacters)字 ・ 漢字 \(kanjiPct)% / 目安\(maxKanjiPct)%")
                .font(KataruTypography.monoMetric(size: 11))
                .foregroundStyle(isKanjiOver ? palette.inkSecondary : palette.evergreenReadable)
                .lineLimit(1)

            Spacer(minLength: 4)

            if isLiveEditing {
                Button {
                    withAnimation(KataruMotion.snappySpring) {
                        showFormatToolbar.toggle()
                    }
                    workspace.container.haptics.triggerSoftSelection()
                } label: {
                    Text("Aa")
                        .font(.system(size: 12, weight: showFormatToolbar ? .bold : .medium, design: .serif))
                        .foregroundStyle(showFormatToolbar ? palette.vermilionReadable : palette.inkSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule(style: .continuous)
                                .fill(showFormatToolbar ? palette.vermilionSoft : Color.clear)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(showFormatToolbar ? "書式バーを隠す" : "書式バーを表示")
            }

            Button {
                withAnimation(KataruMotion.snappySpring) {
                    isLiveEditing.toggle()
                }
                workspace.container.haptics.triggerSoftSelection()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: isLiveEditing ? "checkmark" : "square.and.pencil")
                        .font(.system(size: 10.5, weight: .semibold))
                    Text(isLiveEditing ? "完了" : "編集")
                        .font(.system(size: 11.5, weight: .semibold))
                }
                .foregroundStyle(isLiveEditing ? palette.indigoReadable : palette.inkSecondary)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(
                    Capsule(style: .continuous)
                        .fill(isLiveEditing ? palette.indigoSoft : palette.sunken)
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isLiveEditing ? "草稿の閲覧に戻る" : "草稿を編集")

            Button {
                controller.saveMilestoneRevision(workspace: workspace)
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "bookmark")
                        .font(.system(size: 10.5, weight: .semibold))
                    Text("保存")
                        .font(.system(size: 11.5, weight: .semibold))
                }
                .foregroundStyle(palette.vermilionReadable)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(
                    Capsule(style: .continuous)
                        .fill(palette.vermilionSoft)
                )
            }
            .buttonStyle(TactilePressButtonStyle())
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 6)
    }

    private func toolbarAccent(for action: MarkdownQuickInsertAction) -> Color {
        switch action {
        case .rubyAnnotation, .conceptLink: return palette.indigo
        case .pointCallout, .causalScaffold: return palette.evergreen
        case .boundaryCallout: return palette.vermilion
        case .analogyScaffold: return palette.ochre
        case .boldEmphasis, .bulletItem: return palette.inkPrimary
        }
    }
}

/// 【职责说明】：向笔记光标处插入现有概念双向链接 `[[概念]]` 的快速搜索选择弹窗。
/// 【设计模式】：模态选择器 (Modal Selector Sheet)。
/// 【设计原则】：遵循单一职责原则(SRP)与反系统默认灰白列表规范。
public struct ConceptLinkPickerSheet: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let concepts: [ConceptUnit]
    private let activeConceptId: UUID?
    private let onSelectConcept: (ConceptUnit) -> Void

    @State private var filterText: String = ""

    /// 初始化双向链接概念选择弹窗。
    ///
    /// 【业务意图】：方便写作时零记忆负担地引用书斋中已存在的任意概念单元。
    /// 【边界条件】：自动排除当前概念自身或允许过滤全部，提供实时关键词过滤。
    /// 【副作用说明】：选中后回调传入概念并自动关闭弹窗。
    public init(
        concepts: [ConceptUnit],
        activeConceptId: UUID?,
        onSelectConcept: @escaping (ConceptUnit) -> Void
    ) {
        self.concepts = concepts
        self.activeConceptId = activeConceptId
        self.onSelectConcept = onSelectConcept
    }

    public var body: some View {
        let candidates = filteredCandidates

        VStack(spacing: KataruSpacing.sm) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("双方向リンク [[概念]] を挿入")
                        .font(KataruTypography.editorialTitle(scale: 0.85))
                        .foregroundStyle(palette.inkPrimary)
                    Text("図解盤の知識ノードと自動連携します")
                        .font(.system(size: 12))
                        .foregroundStyle(palette.inkSecondary)
                }
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(palette.inkTertiary)
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 13))
                    .foregroundStyle(palette.inkTertiary)
                TextField("リンク先の概念名・分野・タグを検索", text: $filterText)
                    .font(.system(size: 14))
                    .foregroundStyle(palette.inkPrimary)
                if !filterText.isEmpty {
                    Button {
                        filterText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(palette.inkTertiary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .sunkenWell(cornerRadius: KataruRadius.well, padding: 0)

            ScrollView {
                LazyVStack(spacing: KataruSpacing.xs) {
                    if candidates.isEmpty {
                        SumiEmptyStateIllustration(
                            kind: .emptySearch,
                            title: "該当する概念が見つかりません",
                            subtitle: "キーワードを変えるか、新しい概念を作成してください。"
                        )
                    } else {
                        ForEach(candidates) { concept in
                            Button {
                                onSelectConcept(concept)
                                dismiss()
                            } label: {
                                HStack(spacing: KataruSpacing.sm) {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(concept.title)
                                            .font(KataruTypography.cardHeadline(scale: 0.92))
                                            .foregroundStyle(palette.inkPrimary)
                                        Text(concept.coreThesis.isEmpty ? concept.discipline.japaneseTitle : concept.coreThesis)
                                            .font(.system(size: 12))
                                            .foregroundStyle(palette.inkSecondary)
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                    MasteryStampView(mastery: concept.masteryLevel, style: .compactPill)
                                    Image(systemName: "plus.circle.fill")
                                        .font(.system(size: 16))
                                        .foregroundStyle(palette.indigo)
                                }
                                .sumiCard(elevation: .standard, cornerRadius: KataruRadius.well, padding: KataruSpacing.sm)
                            }
                            .buttonStyle(TactilePressButtonStyle())
                        }
                    }
                }
            }
        }
        .padding(KataruSpacing.md)
        .washiCanvasBackground(showPaperGrain: true, grainSeed: 216, grainIntensity: 0.65)
    }

    private var filteredCandidates: [ConceptUnit] {
        let base = concepts.filter { $0.id != activeConceptId }
        let q = filterText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return base }
        return base.filter {
            $0.title.localizedCaseInsensitiveContains(q)
                || $0.discipline.japaneseTitle.localizedCaseInsensitiveContains(q)
                || $0.tags.contains(where: { $0.localizedCaseInsensitiveContains(q) })
        }
    }
}

/// 【职责说明】：Bear 2 级所见即所得和纸排版视图，将 Markdown AST 无源码痕迹地渲染为原生标题、列表、细线表格与学术提示块。
/// 【设计模式】：访问者组合渲染器 (Visitor Block Renderer)，与 `MarkdownSyntaxHighlighter` 共用词法/语法 AST。
/// 【设计原则】：遵循单一职责原则(SRP)与代码复用原则(DRY)，所有色值均来自 `KataruPalette` 语义令牌。
public struct BearComposedMarkdownView: View {
    @Environment(\.kataruPalette) private var palette

    private let markdown: String
    private let highlighter: MarkdownSyntaxHighlighter
    private let fontSize: Double
    private let lineSpacingMultiplier: Double
    private let showRubyReadings: Bool
    private let placeholderText: String
    private let onTapConceptLink: ((String) -> Void)?
    private let onRequestEdit: (() -> Void)?

    /// 初始化 Bear 风格所见即所得 Markdown 排版视图。
    ///
    /// 【业务意图】：在日常阅读与推敲浏览时隐藏 `##`、`**`、`>` 等原始语法符号，呈现杂志级纸墨排版，点击正文可切换至源码编辑态。
    /// 【边界条件】：当草稿为空或仅含空白字符时，展示淡墨色提示语。
    /// 【副作用说明】：仅在触发双向概念链接或点击编辑时通过回调向外通知。
    public init(
        markdown: String,
        highlighter: MarkdownSyntaxHighlighter,
        fontSize: Double = 16.0,
        lineSpacingMultiplier: Double = 1.62,
        showRubyReadings: Bool = false,
        placeholderText: String = "原典を見ずに自分の言葉で説明を書いてみましょう…",
        onTapConceptLink: ((String) -> Void)? = nil,
        onRequestEdit: (() -> Void)? = nil
    ) {
        self.markdown = markdown
        self.highlighter = highlighter
        self.fontSize = fontSize
        self.lineSpacingMultiplier = lineSpacingMultiplier
        self.showRubyReadings = showRubyReadings
        self.placeholderText = placeholderText
        self.onTapConceptLink = onTapConceptLink
        self.onRequestEdit = onRequestEdit
    }

    public var body: some View {
        let ast = highlighter.parseAST(markdown)
        let extraSpacing = CGFloat(max(3.0, (lineSpacingMultiplier - 1.0) * 7.5))

        VStack(alignment: .leading, spacing: 12) {
            if ast.blocks.isEmpty {
                Text(placeholderText)
                    .font(KataruTypography.bodyJapanese(baseSize: fontSize))
                    .foregroundStyle(palette.inkTertiary)
                    .lineSpacing(extraSpacing)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
            } else {
                ForEach(Array(ast.blocks.enumerated()), id: \.element.id) { index, block in
                    renderBlock(block, fontSize: fontSize, isFirst: index == 0, extraSpacing: extraSpacing)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .onTapGesture {
            onRequestEdit?()
        }
        .tint(palette.indigoReadable)
        .environment(\.openURL, OpenURLAction { url in
            if url.scheme == "katarunote", url.host == "concept" {
                let rawTitle = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
                let decoded = rawTitle.removingPercentEncoding ?? rawTitle
                if !decoded.isEmpty {
                    onTapConceptLink?(decoded)
                    return .handled
                }
            }
            return .systemAction
        })
    }

    private func renderBlock(
        _ block: MarkdownBlockNode,
        fontSize: Double,
        isFirst: Bool,
        extraSpacing: CGFloat
    ) -> AnyView {
        switch block {
        case .heading(_, let level, _, _, let inlines, _):
            let scale: Double = level == 1 ? 1.32 : (level == 2 ? 1.16 : 1.04)
            let headingSize = fontSize * scale
            let attr = highlighter.renderInlineAttributedString(
                inlines,
                palette: palette,
                fontSize: headingSize,
                showRubyReadings: showRubyReadings,
                baseColor: palette.inkPrimary,
                baseWeight: .bold
            )
            return AnyView(
                Text(attr)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, isFirst ? 0 : 6)
            )

        case .paragraph(_, let inlines, _):
            let attr = highlighter.renderInlineAttributedString(
                inlines,
                palette: palette,
                fontSize: fontSize,
                showRubyReadings: showRubyReadings,
                baseColor: palette.inkPrimary
            )
            return AnyView(
                Text(attr)
                    .lineSpacing(extraSpacing)
                    .fixedSize(horizontal: false, vertical: true)
            )

        case .list(_, let style, let items, _):
            return AnyView(
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(items) { item in
                        HStack(alignment: .firstTextBaseline, spacing: 9) {
                            listMarkerView(item: item, style: style, fontSize: fontSize)
                            let attr = highlighter.renderInlineAttributedString(
                                item.inlines,
                                palette: palette,
                                fontSize: fontSize,
                                showRubyReadings: showRubyReadings,
                                baseColor: palette.inkPrimary
                            )
                            Text(attr)
                                .lineSpacing(extraSpacing)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.leading, CGFloat(max(0, item.indent)) * 14)
                    }
                }
            )

        case .table(_, let headers, let alignments, let rows, _):
            return AnyView(renderTable(headers: headers, alignments: alignments, rows: rows, fontSize: fontSize))

        case .callout(_, let kind, let title, let children, _):
            let accent = highlighter.swiftUICalloutAccent(kind: kind, palette: palette)
            let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
            let displayTitle = trimmedTitle.isEmpty ? kind.japaneseDefaultTitle : trimmedTitle
            return AnyView(
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 5) {
                        Image(systemName: kind.symbolName)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(accent)
                        Text(displayTitle)
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundStyle(accent)
                    }

                    ForEach(Array(children.enumerated()), id: \.element.id) { childIndex, child in
                        renderBlock(
                            child,
                            fontSize: max(13.5, fontSize * 0.94),
                            isFirst: childIndex == 0,
                            extraSpacing: max(2.5, extraSpacing * 0.85)
                        )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 13)
                .overlay(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                        .fill(accent)
                        .frame(width: 3)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(palette.surfaceElevated)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(accent.opacity(palette.isDark ? 0.28 : 0.22), lineWidth: 0.8)
                        )
                )
            )

        case .blockquote(_, _, let children, _):
            return AnyView(
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(children.enumerated()), id: \.element.id) { childIndex, child in
                        renderBlock(
                            child,
                            fontSize: max(13.5, fontSize * 0.95),
                            isFirst: childIndex == 0,
                            extraSpacing: max(2.5, extraSpacing * 0.85)
                        )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 12)
                .overlay(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                        .fill(palette.inkTertiary.opacity(0.65))
                        .frame(width: 2.5)
                }
                .padding(.vertical, 2)
            )

        case .codeBlock(_, _, let code, _):
            return AnyView(
                Text(code)
                    .font(.system(size: max(12.5, fontSize * 0.86), weight: .regular, design: .monospaced))
                    .foregroundStyle(palette.inkPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(palette.sunken)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(palette.hairline.opacity(0.8), lineWidth: 0.8)
                            )
                    )
            )

        case .thematicBreak:
            return AnyView(
                Rectangle()
                    .fill(palette.hairline.opacity(0.75))
                    .frame(height: 0.8)
                    .padding(.vertical, 4)
            )

        case .footnoteDefinition(_, let identifier, let inlines, _):
            let attr = highlighter.renderInlineAttributedString(
                inlines,
                palette: palette,
                fontSize: max(12.5, fontSize * 0.86),
                showRubyReadings: showRubyReadings,
                baseColor: palette.inkSecondary
            )
            return AnyView(
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("[\(identifier)]")
                        .font(KataruTypography.monoMetric(size: 11))
                        .foregroundStyle(palette.indigoReadable)
                    Text(attr)
                        .fixedSize(horizontal: false, vertical: true)
                }
            )
        }
    }

    @ViewBuilder
    private func listMarkerView(
        item: MarkdownListItemNode,
        style: MarkdownListStyle,
        fontSize: Double
    ) -> some View {
        if item.isTask {
            Image(systemName: item.isChecked ? "checkmark.square.fill" : "square")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(item.isChecked ? palette.evergreenReadable : palette.inkTertiary)
        } else if let orderNumber = item.orderNumber {
            Text("\(orderNumber).")
                .font(KataruTypography.monoMetric(size: fontSize * 0.86))
                .foregroundStyle(palette.vermilionReadable)
        } else if case .ordered(let start) = style {
            Text("\(start).")
                .font(KataruTypography.monoMetric(size: fontSize * 0.86))
                .foregroundStyle(palette.vermilionReadable)
        } else {
            Circle()
                .fill(palette.vermilionReadable.opacity(0.85))
                .frame(width: 5, height: 5)
                .alignmentGuide(.firstTextBaseline) { d in d.height * 0.5 + 3.5 }
        }
    }

    @ViewBuilder
    private func renderTable(
        headers: [MarkdownTableCellNode],
        alignments: [MarkdownTableAlignment],
        rows: [[MarkdownTableCellNode]],
        fontSize: Double
    ) -> some View {
        let columnCount = max(headers.count, rows.map(\.count).max() ?? 0)
        if columnCount == 0 {
            EmptyView()
        } else {
            Grid(alignment: .topLeading, horizontalSpacing: 0, verticalSpacing: 0) {
                GridRow {
                    ForEach(0..<columnCount, id: \.self) { col in
                        let cell = col < headers.count ? headers[col] : nil
                        let cellAttr = highlighter.renderInlineAttributedString(
                            cell?.inlines ?? [],
                            palette: palette,
                            fontSize: max(12.5, fontSize * 0.84),
                            showRubyReadings: showRubyReadings,
                            baseColor: palette.inkPrimary,
                            baseWeight: .semibold
                        )
                        Text(cellAttr)
                            .frame(maxWidth: .infinity, alignment: swiftAlignment(for: col < alignments.count ? alignments[col] : .natural))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                    }
                }
                .background(palette.sunken.opacity(palette.isDark ? 0.72 : 0.85))

                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    Rectangle()
                        .fill(palette.hairline.opacity(0.75))
                        .frame(height: 0.75)
                        .gridCellUnsizedAxes([.horizontal])

                    GridRow {
                        ForEach(0..<columnCount, id: \.self) { col in
                            let cell = col < row.count ? row[col] : nil
                            let cellAttr = highlighter.renderInlineAttributedString(
                                cell?.inlines ?? [],
                                palette: palette,
                                fontSize: max(12.5, fontSize * 0.83),
                                showRubyReadings: showRubyReadings,
                                baseColor: palette.inkPrimary
                            )
                            Text(cellAttr)
                                .lineSpacing(2)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: swiftAlignment(for: col < alignments.count ? alignments[col] : .natural))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                        }
                    }
                }
            }
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(palette.surfaceElevated.opacity(palette.isDark ? 0.65 : 0.82))
            )
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(palette.hairline.opacity(0.85), lineWidth: 0.8)
            )
        }
    }

    private func swiftAlignment(for alignment: MarkdownTableAlignment) -> Alignment {
        switch alignment {
        case .center: return .center
        case .right: return .trailing
        case .natural, .left: return .leading
        }
    }
}
