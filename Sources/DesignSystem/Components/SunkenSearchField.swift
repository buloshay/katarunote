import SwiftUI

/// 【职责说明】：内凹纸槽风格的日语全文检索输入框（支持假名提示、范围过滤角标、实时命中数与一键清空）。
/// 【设计模式】：受控输入组件 (Controlled Input View)。
/// 【设计原则】：遵循单一职责原则(SRP)与双模式可读性规范。
public struct SunkenSearchField: View {
    @Environment(\.kataruPalette) private var palette
    @FocusState private var isFocused: Bool

    @Binding private var query: String
    private let placeholder: String
    private let resultCount: Int?
    private let activeScopeLabel: String?
    private let onClearScope: (() -> Void)?
    private let onSubmit: (() -> Void)?

    /// 初始化内凹纸槽检索框。
    ///
    /// 【业务意图】：提供安静专注的纸墨槽体输入体验，告别生硬默认灰色 UISearchBar。
    /// 【边界条件】：`resultCount` 在非空搜索词时展示等宽数字计数；点击清除键清空输入并保留或释放焦点。
    /// 【副作用说明】：双向绑定修改 `query`。
    public init(
        query: Binding<String>,
        placeholder: String = "概念・ひらがな読み・原典・#タグを検索…",
        resultCount: Int? = nil,
        activeScopeLabel: String? = nil,
        onClearScope: (() -> Void)? = nil,
        onSubmit: (() -> Void)? = nil
    ) {
        self._query = query
        self.placeholder = placeholder
        self.resultCount = resultCount
        self.activeScopeLabel = activeScopeLabel
        self.onClearScope = onClearScope
        self.onSubmit = onSubmit
    }

    public var body: some View {
        HStack(spacing: KataruSpacing.xs) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14.5, weight: .semibold))
                .foregroundStyle(isFocused ? palette.indigo : palette.inkTertiary)

            if let scope = activeScopeLabel, !scope.isEmpty {
                Button {
                    onClearScope?()
                } label: {
                    HStack(spacing: 3) {
                        Text(scope)
                            .font(.system(size: 11, weight: .semibold))
                        if onClearScope != nil {
                            Image(systemName: "xmark")
                                .font(.system(size: 9, weight: .bold))
                        }
                    }
                    .foregroundStyle(palette.indigo)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3.5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(palette.indigoSoft)
                    )
                }
                .buttonStyle(.plain)
            }

            TextField(
                "",
                text: $query,
                prompt: Text(placeholder)
                    .foregroundStyle(palette.inkTertiary)
            )
            .font(.system(size: 14.5, weight: .regular))
            .foregroundStyle(palette.inkPrimary)
            .kataruDisableAutocapitalization()
            .autocorrectionDisabled(true)
            .submitLabel(.search)
            .focused($isFocused)
            .onSubmit {
                onSubmit?()
            }

            if let resultCount, !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text("\(resultCount)件")
                    .font(KataruTypography.monoMetric(size: 11.5))
                    .foregroundStyle(resultCount > 0 ? palette.inkSecondary : palette.crimson)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(palette.surface)
                    )
            }

            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(palette.inkTertiary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("検索文字を消去")
            }
        }
        .padding(.horizontal, KataruSpacing.sm)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                .fill(palette.sunken)
                .overlay(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .strokeBorder(
                            isFocused ? palette.indigo.opacity(0.75) : palette.hairline,
                            lineWidth: isFocused ? 1.4 : 0.9
                        )
                )
        )
        .animation(KataruMotion.gentleEase, value: isFocused)
    }
}

/// 【职责说明】：渲染检索结果高亮片段切片的数据结构（与数据层解耦的 UI 视图值对象）。
/// 【设计模式】：表示层值对象 (View DTO)。
/// 【设计原则】：遵循依赖倒置原则(DIP)，设计系统不直接耦合底层检索索引实现。
public struct HighlightedTextChunk: Identifiable, Hashable, Sendable {
    public let id: Int
    public let text: String
    public let isHighlighted: Bool

    /// 【业务意图】：构建检索高亮文本片段，标记当前切片是否为命中的检索关键词区间。
    /// 【边界条件】：`id` 应在单次渲染片段列表中唯一，避免 ForEach 标识冲突。
    /// 【副作用说明】：纯值类型构造，无副作用。
    public init(id: Int, text: String, isHighlighted: Bool) {
        self.id = id
        self.text = text
        self.isHighlighted = isHighlighted
    }
}

/// 【职责说明】：全文检索命中卡片高亮摘要行（显示命中字段来源、掌握印章与朱印着色的上下文匹配摘要）。
/// 【设计模式】：展示子组件。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SearchResultHighlightRow: View {
    @Environment(\.kataruPalette) private var palette
    private let title: String
    private let disciplineTitle: String
    private let mastery: MasteryLevel
    private let matchedFieldLabel: String
    private let chunks: [HighlightedTextChunk]
    private let onTap: () -> Void

    /// 【业务意图】：初始化检索结果高亮展示行，对命中的概念标题、假名与正文摘录分段施以朱墨底纹高亮。
    /// 【边界条件】：未命中关键词或查询为空时平滑退化为普通和纸列表行；支持传入可选 `mastery` 以免冗余显示。
    /// 【副作用说明】：纯视图值构造，无副作用。
    public init(
        title: String,
        disciplineTitle: String,
        mastery: MasteryLevel,
        matchedFieldLabel: String,
        chunks: [HighlightedTextChunk],
        onTap: @escaping () -> Void
    ) {
        self.title = title
        self.disciplineTitle = disciplineTitle
        self.mastery = mastery
        self.matchedFieldLabel = matchedFieldLabel
        self.chunks = chunks
        self.onTap = onTap
    }

    public var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: KataruSpacing.xs) {
                HStack(alignment: .center, spacing: KataruSpacing.xs) {
                    Text(title)
                        .font(KataruTypography.cardHeadline(scale: 0.95))
                        .foregroundStyle(palette.inkPrimary)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    MasteryStampView(mastery: mastery, style: .compactPill)
                }

                HStack(spacing: 6) {
                    Text(disciplineTitle)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.indigo)

                    Text("・")
                        .foregroundStyle(palette.inkTertiary)

                    Text("一致箇所：\(matchedFieldLabel)")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(palette.inkSecondary)
                }

                if !chunks.isEmpty {
                    attributedSnippetText
                        .font(.system(size: 13, weight: .regular))
                        .lineSpacing(3.5)
                        .lineLimit(3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(KataruSpacing.xs)
                        .background(
                            RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                                .fill(palette.sunken)
                        )
                }
            }
            .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
        }
        .buttonStyle(TactilePressButtonStyle())
    }

    private var attributedSnippetText: Text {
        var composed = AttributedString()
        for chunk in chunks {
            var part = AttributedString(chunk.text)
            if chunk.isHighlighted {
                part.foregroundColor = palette.vermilion
                part.backgroundColor = palette.vermilionSoft
                part.font = .system(size: 13, weight: .bold)
            } else {
                part.foregroundColor = palette.inkSecondary
                part.font = .system(size: 13, weight: .regular)
            }
            composed.append(part)
        }
        return Text(composed)
    }
}

/// 【职责说明】：检索零命中或推荐时的「もしかして（拼写纠正）」及热门检索词胶囊栏。
/// 【设计模式】：动作建议条组件。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SearchSuggestionChipBar: View {
    @Environment(\.kataruPalette) private var palette
    private let titlePrefix: String
    private let suggestions: [String]
    private let onSelectSuggestion: (String) -> Void

    /// 【业务意图】：初始化检索联想推荐词胶囊条，在无精确命中或拼写偏差时提供快速替换建议。
    /// 【边界条件】：当 `suggestions` 为空数组时内部自动不占用布局高度。
    /// 【副作用说明】：纯视图值构造，点击推荐词时触发 `onSelectSuggestion` 回调。
    public init(
        titlePrefix: String = "もしかして：",
        suggestions: [String],
        onSelectSuggestion: @escaping (String) -> Void
    ) {
        self.titlePrefix = titlePrefix
        self.suggestions = suggestions
        self.onSelectSuggestion = onSelectSuggestion
    }

    public var body: some View {
        if !suggestions.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: KataruSpacing.xs) {
                    Text(titlePrefix)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.inkSecondary)

                    ForEach(suggestions, id: \.self) { term in
                        Button {
                            onSelectSuggestion(term)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "sparkle.magnifyingglass")
                                    .font(.system(size: 10.5))
                                Text(term)
                                    .font(.system(size: 12, weight: .medium))
                            }
                            .foregroundStyle(palette.indigo)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(palette.indigoSoft)
                                    .overlay(
                                        Capsule(style: .continuous)
                                            .strokeBorder(palette.indigo.opacity(0.35), lineWidth: 0.9)
                                    )
                            )
                        }
                        .buttonStyle(TactilePressButtonStyle())
                    }
                }
                .padding(.horizontal, KataruSpacing.xs)
            }
        }
    }
}

private extension View {
    /// 仅在 iOS 端关闭英文输入法自动首字母大写（兼容 macOS 命令行独立编译验证）。
    @ViewBuilder
    func kataruDisableAutocapitalization() -> some View {
        #if os(iOS)
        textInputAutocapitalization(.never)
        #else
        self
        #endif
    }
}
