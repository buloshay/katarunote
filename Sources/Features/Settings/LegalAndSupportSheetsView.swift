import SwiftUI
import UIKit

/// 【职责说明】：构造不含个人识别信息（PII）的本地运行环境与数据规模诊断文本，供用户手动复制到支持联系中使用。
/// 【设计模式】：无状态诊断信息建造者 (Stateless Diagnostic Formatter)。
/// 【设计原则】：遵循单一职责原则(SRP)与隐私最小化原则，严禁读取设备名称或笔记正文内容。
public enum KataruDiagnosticMetadataBuilder {
    /// 官方支持联系邮箱地址。
    public static let supportEmail = "support@katarunote.jp"

    /// 生成可用于展示与核对的只读无隐私环境指标键值对列表。
    ///
    /// 【业务意图】：在复制前向用户完全透明地列示将被复制的每一项字段与数值。
    /// 【边界条件】：版本号或编译号缺失时安全回退 `"1.0.0"` 与 `"1"`；计数自动钳位为非负整数。
    /// 【副作用说明】：仅只读访问 `Bundle` 与 `UIDevice` 非敏感型号信息，不修改任何状态。
    @MainActor
    public static func snapshotFields(
        deckCount: Int,
        conceptCount: Int,
        bundle: Bundle = .main
    ) -> [(label: String, value: String)] {
        let shortVersion = bundle.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let buildNumber = bundle.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        let osVersion = "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)"
        let deviceModel = "\(UIDevice.current.model) (\(hardwareMachineIdentifier()))"

        return [
            ("アプリバージョン", shortVersion),
            ("ビルド番号", buildNumber),
            ("OSバージョン", osVersion),
            ("端末モデル", deviceModel),
            ("学習分野数", "\(max(0, deckCount))分野"),
            ("概念カード数", "\(max(0, conceptCount))件")
        ]
    }

    /// 组装纯文本格式的只读无隐私诊断摘要，专供写入系统剪贴板。
    ///
    /// 【业务意图】：帮助用户在反馈问题时快速提供版本、系统、机型与库规模信息，同时彻底隔绝任何个人数据或学习内容。
    /// 【边界条件】：绝不包含设备自定义名称 (`UIDevice.current.name`)、笔记原文或个人身份信息。
    /// 【副作用说明】：纯字符串构建，无 IO 或网络副作用。
    @MainActor
    public static func buildNonPIIDiagnostics(
        deckCount: Int,
        conceptCount: Int,
        bundle: Bundle = .main
    ) -> String {
        let fields = snapshotFields(
            deckCount: deckCount,
            conceptCount: conceptCount,
            bundle: bundle
        )
        let lines = fields.map { "・\($0.label): \($0.value)" }
        return (["【語るノート 診断用メタ情報】"] + lines + ["※ 個人情報やノート本文は含まれていません。"])
            .joined(separator: "\n")
    }

    private static func hardwareMachineIdentifier() -> String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let mirror = Mirror(reflecting: systemInfo.machine)
        let identifier = mirror.children.reduce(into: "") { partial, element in
            guard let rawChar = element.value as? Int8, rawChar != 0 else { return }
            partial.append(Character(UnicodeScalar(UInt8(rawChar))))
        }
        return identifier.isEmpty ? "iOS端末" : identifier
    }
}

/// 【职责说明】：展示「語るノート」完全离线隐私政策（无数据收集、本地 SwiftData、麦克风/语音识别、App Group、删除权与联系邮箱）的弹窗视图。
/// 【设计模式】：静态法律说明弹窗 (Privacy Policy Sheet) + 语义色调映射。
/// 【设计原则】：遵循单一职责原则(SRP)、100% 日语本地化与反系统灰色分组 `List`/`Form` 红线。
public struct KataruPrivacyPolicySheet: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let onCopiedFeedback: ((String) -> Void)?
    private let haptics: IHapticFeedbackEngine?

    @State private var inlineNotice: String?

    /// 初始化隐私政策说明弹窗。
    ///
    /// 【业务意图】：向用户清晰透明地说明本应用严格遵循「データ収集なし・トラッキング非実施」原则及各系统权限用途。
    /// 【边界条件】：所有回调与触觉引擎均为可选注入，独立预览或单测可直接零参构造。
    /// 【副作用说明】：点击复制邮箱地址时写入 `UIPasteboard.general.string` 并弹出本地确认横幅。
    public init(
        onCopiedFeedback: ((String) -> Void)? = nil,
        haptics: IHapticFeedbackEngine? = nil
    ) {
        self.onCopiedFeedback = onCopiedFeedback
        self.haptics = haptics
    }

    public var body: some View {
        ZStack {
            Color.clear
                .washiCanvasBackground(showPaperGrain: true, grainSeed: 611, grainIntensity: 0.78)

            VStack(spacing: 0) {
                KataruSheetModalHeaderBar(
                    title: "プライバシーポリシー",
                    sealCharacter: "護",
                    sealTone: palette.evergreen,
                    sealSeed: 121,
                    closeTitle: "閉じる",
                    onClose: {
                        haptics?.triggerSoftSelection()
                        dismiss()
                    }
                )

                ScrollView {
                    VStack(alignment: .leading, spacing: KataruSpacing.md) {
                        if let inlineNotice {
                            InlineCopyConfirmationBanner(message: inlineNotice)
                        }

                        privacyHeroSummaryCard

                        ForEach(Self.policyArticles) { article in
                            LegalPolicyArticleCard(article: article)
                        }

                        supportContactCard
                    }
                    .padding(KataruSpacing.md)
                    .padding(.bottom, KataruSpacing.xl)
                }
            }
        }
    }

    private var privacyHeroSummaryCard: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack(spacing: 6) {
                Image(systemName: "checkmark.shield.fill")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(palette.evergreenReadable)
                Text("データ収集なし・完全オフライン設計")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.evergreenReadable)
            }

            Text("あなたの思考と学習記録は、すべて端末の中だけにとどまります。")
                .font(KataruTypography.cardHeadline(scale: 0.96))
                .foregroundStyle(palette.inkPrimary)

            Text("「語るノート（KataruNote）」は、アカウント登録・外部クラウド送信・広告トラッキングを一切行わない端末内完結型の学習支援アプリです。アプリ内のプライバシー定義においても個人データの収集および追跡は「なし」として設計されています。")
                .font(.system(size: 12.5))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(4.5)
        }
        .sumiCard(elevation: .accented(palette.evergreen), cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private var supportContactCard: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack(spacing: 6) {
                Image(systemName: "envelope.badge.shield.half.filled")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(palette.indigoReadable)
                Text("6. お問い合わせ窓口")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(palette.inkPrimary)
            }

            Text("本プライバシーポリシーやデータの取り扱いに関するご質問・ご要望は、下記のサポート窓口までご連絡ください。お問い合わせの際も、不要な個人情報を記載いただく必要はありません。")
                .font(.system(size: 12.5))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(4.5)

            HStack(spacing: KataruSpacing.sm) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("サポート連絡先メールアドレス")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(palette.inkTertiary)
                    Text(KataruDiagnosticMetadataBuilder.supportEmail)
                        .font(KataruTypography.monoMetric(size: 13))
                        .foregroundStyle(palette.inkPrimary)
                }

                Spacer()

                Button {
                    UIPasteboard.general.string = KataruDiagnosticMetadataBuilder.supportEmail
                    haptics?.triggerNodeSnap()
                    let message = "サポートメールアドレスをコピーしました"
                    withAnimation(KataruMotion.snappySpring) {
                        inlineNotice = message
                    }
                    onCopiedFeedback?(message)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "doc.on.clipboard")
                            .font(.system(size: 11.5, weight: .semibold))
                        Text("コピー")
                            .font(.system(size: 12, weight: .bold))
                    }
                    .foregroundStyle(palette.indigoReadable)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(
                        Capsule(style: .continuous)
                            .fill(palette.indigoSoft)
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(palette.indigoReadable.opacity(0.35), lineWidth: 1)
                            )
                    )
                }
                .buttonStyle(TactilePressButtonStyle())
                .accessibilityLabel("メールアドレスをコピー")
            }
            .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.sm)
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private static let policyArticles: [LegalPolicyArticle] = [
        LegalPolicyArticle(
            id: 1,
            numberBadge: "第1項",
            title: "基本方針（データ収集なし・トラッキングなし）",
            summaryTag: "個人情報非収集",
            systemIcon: "hand.raised.fill",
            tone: .evergreen,
            paragraphs: [
                "本アプリは、氏名・連絡先・位置情報・広告識別子（IDFA）その他の個人データを一切収集しません。また、アプリ横断トラッキングや第三者製の行動分析ツール・広告SDKは一切組み込んでいません。",
                "アカウント登録やログインは不要であり、機内モードなどの完全オフライン環境でもすべての学習機能をご利用いただけます。"
            ]
        ),
        LegalPolicyArticle(
            id: 2,
            numberBadge: "第2項",
            title: "端末内保存（SwiftData によるローカル保管）",
            summaryTag: "端末完結保存",
            systemIcon: "internaldrive.fill",
            tone: .indigo,
            paragraphs: [
                "学習者が作成した概念カード、原典抜粋、マークダウン解説、2D図解盤のノード配置・Apple Pencil の手書きメモ、60秒口述記録、FSRS-5 復習履歴、および組版設定は、すべてお使いの端末内のローカルデータベース（SwiftData）にのみ保存されます。",
                "アプリの動作設定やファイルタイムスタンプ参照は、端末内の設定維持およびバックアップ書き出し・履歴整列の目的のみに使用され、外部へ送信されることはありません。"
            ]
        ),
        LegalPolicyArticle(
            id: 3,
            numberBadge: "第3項",
            title: "マイクと音声認識の利用（60秒口述セッション時のみ）",
            summaryTag: "音声非送信",
            systemIcon: "waveform.and.mic",
            tone: .vermilion,
            paragraphs: [
                "「白紙講義（60秒口述）」セッションを開始し、ご自身で権限を許可した場合に限り、端末のマイクおよび音声認識機能を使用します。",
                "日本語の文字起こしおよび話速・詰まり解析では Apple の端末内（オンデバイス）音声認識処理を優先利用し、語るノート独自の外部サーバーへ音声データや文字起こしテキストを送信・保管することは一切ありません。",
                "マイクおよび音声認識の許可は、iOS / iPadOS の「設定」アプリからいつでも変更・取り消しできます。"
            ]
        ),
        LegalPolicyArticle(
            id: 4,
            numberBadge: "第4項",
            title: "ウィジェットと App Group 共有領域",
            summaryTag: "最小要約のみ",
            systemIcon: "square.grid.2x2.fill",
            tone: .ochre,
            paragraphs: [
                "ホーム画面およびロック画面のウィジェットに今日の学習状況を表示するため、端末内の App Group 共有領域（group.jp.katarunote.shared）には最小限の要約スナップショットのみを保存します。",
                "共有される情報は「本日の復習待ち件数」「L3 達人到達数」「連続学習日数」「本日の注目概念タイトル・問いかけ」などの要約値に限られ、ノートの全文や学習ログ全体が共有領域へ書き出されることはありません。"
            ]
        ),
        LegalPolicyArticle(
            id: 5,
            numberBadge: "第5項",
            title: "バックアップとデータの削除権",
            summaryTag: "自己管理・消去",
            systemIcon: "trash.slash.fill",
            tone: .crimson,
            paragraphs: [
                "設定画面の「完全バックアップと復元（JSON）」から書き出した JSON バックアップファイルは、ご自身の管理責任のもとで「ファイル」アプリや任意の保存先へ保管してください。",
                "端末内のすべての学習記録と設定を完全に消去したい場合は、本アプリを端末から削除するか、設定内の「初期学習データへリセット」を実行して個人の書き込み内容を消去できます。"
            ]
        )
    ]
}

/// 【职责说明】：展示「語るノート」買い切り利用許諾・ユーザーコンテンツ所有権・独立学習ツール免責事項・評価指標性質的弹窗视图。
/// 【设计模式】：静态法规条款弹窗 (Terms & Disclaimer Sheet)。
/// 【设计原则】：遵循单一职责原则(SRP)、100% 自然日语表述与 `KataruPalette` 全语义配色准则。
public struct KataruTermsAndDisclaimerSheet: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let haptics: IHapticFeedbackEngine?

    /// 初始化利用条款与免责声明弹窗。
    ///
    /// 【业务意图】：明确界定一次性买断软件授权边界、用户创作笔记的完全所有权以及独立备考工具与官方考试机构的非关联免责声明。
    /// 【边界条件】：无网络依赖或持久化修改。
    /// 【副作用说明】：纯弹窗渲染。
    public init(haptics: IHapticFeedbackEngine? = nil) {
        self.haptics = haptics
    }

    public var body: some View {
        ZStack {
            Color.clear
                .washiCanvasBackground(showPaperGrain: true, grainSeed: 622, grainIntensity: 0.78)

            VStack(spacing: 0) {
                KataruSheetModalHeaderBar(
                    title: "利用規約・免責事項",
                    sealCharacter: "規",
                    sealTone: palette.indigo,
                    sealSeed: 212,
                    closeTitle: "閉じる",
                    onClose: {
                        haptics?.triggerSoftSelection()
                        dismiss()
                    }
                )

                ScrollView {
                    VStack(alignment: .leading, spacing: KataruSpacing.md) {
                        termsHeroNoticeCard

                        ForEach(Self.termsArticles) { article in
                            LegalPolicyArticleCard(article: article)
                        }
                    }
                    .padding(KataruSpacing.md)
                    .padding(.bottom, KataruSpacing.xl)
                }
            }
        }
    }

    private var termsHeroNoticeCard: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack(spacing: 6) {
                Image(systemName: "doc.plaintext.fill")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(palette.indigoReadable)
                Text("買い切り型オフライン学習ソフトウェア")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.indigoReadable)
            }

            Text("独立した自己学習支援ツールとしての位置づけと権利帰属")
                .font(KataruTypography.cardHeadline(scale: 0.96))
                .foregroundStyle(palette.inkPrimary)

            Text("語るノート（KataruNote）を安心してお使いいただくため、ご利用許諾の範囲、作成したノートの権利、ならびに各種資格試験・専門分野に関する免責事項を以下に定めます。")
                .font(.system(size: 12.5))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(4.5)
        }
        .sumiCard(elevation: .accented(palette.indigo), cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private static let termsArticles: [LegalPolicyArticle] = [
        LegalPolicyArticle(
            id: 1,
            numberBadge: "第1条",
            title: "買い切り型オフラインアプリの利用許諾",
            summaryTag: "買い切りライセンス",
            systemIcon: "checkmark.seal.fill",
            tone: .indigo,
            paragraphs: [
                "本アプリは、追加の継続課金やアカウント契約を伴わない買い切り型オフラインアプリとして提供されます。正当な入手経路を通じてダウンロードされたお客様は、ご自身の iPhone および iPad 上で、個人学習・試験対策・研究整理のために本アプリを利用する非独占的な権利を有します。",
                "本アプリのプログラム、和紙と墨デザインシステム、図解レイアウト機構、ならびに初期収録されているシード解説教材の著作権・知的財産権は開発者に帰属します。リバースエンジニアリングや無断再配布は禁止されます。"
            ]
        ),
        LegalPolicyArticle(
            id: 2,
            numberBadge: "第2条",
            title: "ユーザー作成ノートの所有権とデータ保全",
            summaryTag: "作成者へ帰属",
            systemIcon: "pencil.and.outline",
            tone: .evergreen,
            paragraphs: [
                "お客様が本アプリ上で執筆した解説ノート、登録した原典抜粋、作成した比喩カード、図解ノード配置、手書きメモ、口述文字起こしデータ、および書き出した JSON バックアップの権利は、すべてお客様ご本人に帰属します。",
                "本アプリは端末内完結型であり開発者側にデータ復旧用のサーバー控えが存在しないため、OS更新・機種変更・誤削除に備えた JSON バックアップの保管はお客様の自己管理にてお願いいたします。"
            ]
        ),
        LegalPolicyArticle(
            id: 3,
            numberBadge: "第3条",
            title: "公式試験実施機関との無関係性・一次資料確認のお願い",
            summaryTag: "独立学習ツール",
            systemIcon: "exclamationmark.triangle.fill",
            tone: .vermilion,
            paragraphs: [
                "本アプリは独立した学習支援ツールであり、IPA（情報処理推進機構）・法務省・厚生労働省・日本商工会議所などの公式試験実施機関とは一切関係ありません。また、各機関の推奨・認定を受けた公式教材でもありません。",
                "初期収録された解説例や用語辞書は学習の補助を目的としたものであり、法改正・試験要項の変更・医療ガイドラインの改訂等により最新基準と異なる場合があります。各専門分野の最新法令・ガイドラインは必ず公式一次資料をご確認ください。"
            ]
        ),
        LegalPolicyArticle(
            id: 4,
            numberBadge: "第4条",
            title: "診断スコア・習得印章・FSRS 復習間隔の性質",
            summaryTag: "自己点検の目安",
            systemIcon: "gauge.with.needle.fill",
            tone: .ochre,
            paragraphs: [
                "三眼診断（用語逃げ・因果断層・境界脆弱）のスコア、L0〜L3 の習得印章、60秒口述の流暢度指標、ならびに FSRS-5 に基づく次回推奨復習日は、ご自身の説明の分かりやすさを客観視するための参考目安です。",
                "これらの数値や判定は資格試験の合格や実務上の正確性を保証するものではなく、法律相談・医療診断・会計判断等の実務意思決定に単独で用いることはできません。"
            ]
        )
    ]
}

/// 【职责说明】：承载 FAQ 折畳卡片、iPad 快捷键速查与无隐私「診断用メタ情報をコピー」操作的支持引导弹窗视图。
/// 【设计模式】：交互式支持面板 (Support & Quick Guide Sheet) + 手风琴折叠状态管理。
/// 【设计原则】：遵循单一职责原则(SRP)与最小知识原则(LoD)，绝不使用系统灰色 `List`/`DisclosureGroup`。
public struct KataruSupportGuideSheet: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let deckCount: Int
    private let conceptCount: Int
    private let onCopiedFeedback: ((String) -> Void)?
    private let haptics: IHapticFeedbackEngine?

    @State private var expandedCategories: Set<SupportFAQCategory> = []
    @State private var inlineNotice: String?

    /// 初始化支持与使用指南弹窗。
    ///
    /// 【业务意图】：集中提供麦克风权限排查、Widget 更新延迟说明、iPad 键盘快捷键清单、JSON 备份说明及无隐私诊断信息一键复制。
    /// 【边界条件】：默认全部 FAQ 保持整齐收拢，点按任意卡片即可平滑展开，且下方诊断复制区在窄屏和宽屏均易于触及。
    /// 【副作用说明】：点击「診断用メタ情報をコピー」时仅写入非 PII 信息到 `UIPasteboard.general.string`。
    public init(
        deckCount: Int,
        conceptCount: Int,
        onCopiedFeedback: ((String) -> Void)? = nil,
        haptics: IHapticFeedbackEngine? = nil
    ) {
        self.deckCount = deckCount
        self.conceptCount = conceptCount
        self.onCopiedFeedback = onCopiedFeedback
        self.haptics = haptics
    }

    public var body: some View {
        ZStack {
            Color.clear
                .washiCanvasBackground(showPaperGrain: true, grainSeed: 633, grainIntensity: 0.78)

            VStack(spacing: 0) {
                KataruSheetModalHeaderBar(
                    title: "サポート・使い方ガイド",
                    sealCharacter: "助",
                    sealTone: palette.ochre,
                    sealSeed: 313,
                    closeTitle: "閉じる",
                    onClose: {
                        haptics?.triggerSoftSelection()
                        dismiss()
                    }
                )

                ScrollView {
                    VStack(alignment: .leading, spacing: KataruSpacing.md) {
                        if let inlineNotice {
                            InlineCopyConfirmationBanner(message: inlineNotice)
                        }

                        supportIntroBanner

                        VStack(spacing: KataruSpacing.sm) {
                            ForEach(SupportFAQCategory.allCases) { category in
                                faqAccordionCard(for: category)
                            }
                        }

                        diagnosticsCopyCard
                    }
                    .padding(KataruSpacing.md)
                    .padding(.bottom, KataruSpacing.xl)
                }
            }
        }
    }

    private var supportIntroBanner: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Image(systemName: "questionmark.circle.fill")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(palette.ochreReadable)
                Text("よくあるご質問と操作ガイド")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.ochreReadable)
            }

            Text("知りたい項目をタップすると詳細な対処手順が開きます。お困りの点が解決しない場合は、下部の「診断用メタ情報をコピー」を添えてサポート窓口までご連絡ください。")
                .font(.system(size: 12.5))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(4)
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func faqAccordionCard(for category: SupportFAQCategory) -> some View {
        let isExpanded = expandedCategories.contains(category)
        let accentColor = category.tone.colors(in: palette).foreground
        let softBg = category.tone.colors(in: palette).softBackground

        return VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(KataruMotion.snappySpring) {
                    if isExpanded {
                        expandedCategories.remove(category)
                    } else {
                        expandedCategories.insert(category)
                    }
                }
                haptics?.triggerSoftSelection()
            } label: {
                HStack(spacing: KataruSpacing.sm) {
                    Image(systemName: category.systemIcon)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(accentColor)
                        .frame(width: 32, height: 32)
                        .background(
                            RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                                .fill(softBg)
                        )

                    VStack(alignment: .leading, spacing: 2) {
                        Text(category.japaneseTitle)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(palette.inkPrimary)
                            .multilineTextAlignment(.leading)

                        Text(category.summarySubtitle)
                            .font(.system(size: 11.5))
                            .foregroundStyle(palette.inkSecondary)
                            .multilineTextAlignment(.leading)
                            .lineLimit(2)
                    }

                    Spacer(minLength: 4)

                    Image(systemName: isExpanded ? "chevron.up.circle.fill" : "chevron.down")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(isExpanded ? accentColor : palette.inkTertiary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(TactilePressButtonStyle())
            .accessibilityLabel(category.japaneseTitle)
            .accessibilityHint(isExpanded ? "詳細を閉じます" : "詳細手順を開きます")

            if isExpanded {
                VStack(alignment: .leading, spacing: KataruSpacing.xs) {
                    WashiKeisenDivider(accentDot: false)
                        .padding(.vertical, KataruSpacing.xs)

                    if category == .ipadShortcuts {
                        keyboardShortcutsGrid
                    }

                    ForEach(Array(category.bulletDetails.enumerated()), id: \.offset) { _, detail in
                        HStack(alignment: .top, spacing: 8) {
                            Circle()
                                .fill(accentColor)
                                .frame(width: 5, height: 5)
                                .padding(.top, 6.5)

                            Text(detail)
                                .font(.system(size: 12.5))
                                .foregroundStyle(palette.inkPrimary)
                                .lineSpacing(4.2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .sumiCard(
            elevation: isExpanded ? .accented(accentColor) : .standard,
            cornerRadius: KataruRadius.card,
            padding: KataruSpacing.md
        )
    }

    private var keyboardShortcutsGrid: some View {
        VStack(spacing: 6) {
            ForEach(Self.shortcutItems) { item in
                HStack(spacing: KataruSpacing.sm) {
                    Text(item.keyCombo)
                        .font(KataruTypography.monoMetric(size: 12))
                        .foregroundStyle(palette.indigoReadable)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .frame(minWidth: 74)
                        .background(
                            RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                                .fill(palette.surfaceElevated)
                                .overlay(
                                    RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                                        .strokeBorder(palette.hairline, lineWidth: 1)
                                )
                        )

                    Text(item.actionTitle)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(palette.inkPrimary)

                    Spacer()
                }
                .padding(.vertical, 3)
            }
        }
        .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.sm)
        .padding(.bottom, 4)
    }

    private var diagnosticsCopyCard: some View {
        let fields = KataruDiagnosticMetadataBuilder.snapshotFields(
            deckCount: deckCount,
            conceptCount: conceptCount
        )

        return VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Label("お問い合わせ・環境情報コピー", systemImage: "stethoscope")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.indigoReadable)

                Spacer()

                Text("個人情報なし")
                    .font(KataruTypography.tagBadge())
                    .foregroundStyle(palette.evergreenReadable)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2.5)
                    .background(Capsule(style: .continuous).fill(palette.evergreenSoft))
            }

            Text("不具合のご相談先：\(KataruDiagnosticMetadataBuilder.supportEmail)")
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(palette.inkPrimary)

            Text("以下のボタンを押すと、端末の個人名やノート本文を一切含まない動作環境メタ情報のみをクリップボードへコピーします。")
                .font(.system(size: 12))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(4)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: KataruSpacing.xs),
                    GridItem(.flexible(), spacing: KataruSpacing.xs)
                ],
                spacing: KataruSpacing.xs
            ) {
                ForEach(fields, id: \.label) { field in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(field.label)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(palette.inkTertiary)
                        Text(field.value)
                            .font(KataruTypography.monoMetric(size: 11.5))
                            .foregroundStyle(palette.inkPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .sunkenWell(cornerRadius: KataruRadius.micro, padding: KataruSpacing.xs)
                }
            }

            Button {
                copyDiagnosticMetadata()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "doc.on.clipboard.fill")
                        .font(.system(size: 13, weight: .bold))
                    Text("診断用メタ情報をコピー")
                        .font(.system(size: 13.5, weight: .bold))
                }
                .foregroundStyle(palette.onAccentInk)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .fill(palette.indigo)
                )
            }
            .buttonStyle(TactilePressButtonStyle())
            .accessibilityLabel("診断用メタ情報をコピー")
        }
        .sumiCard(elevation: .elevated, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func copyDiagnosticMetadata() {
        let payload = KataruDiagnosticMetadataBuilder.buildNonPIIDiagnostics(
            deckCount: deckCount,
            conceptCount: conceptCount
        )
        UIPasteboard.general.string = payload
        haptics?.triggerNodeSnap()
        let feedback = "診断用メタ情報をクリップボードにコピーしました"
        withAnimation(KataruMotion.snappySpring) {
            inlineNotice = feedback
        }
        onCopiedFeedback?(feedback)
    }

    private static let shortcutItems: [KeyboardShortcutGuideItem] = [
        KeyboardShortcutGuideItem(keyCombo: "⌘1 〜 ⌘5", actionTitle: "書斎 / 執筆工房 / 図解盤 / 復習分析 / 統合盤 切替"),
        KeyboardShortcutGuideItem(keyCombo: "⌘L", actionTitle: "白紙講義（60秒口述セッション）を起動"),
        KeyboardShortcutGuideItem(keyCombo: "⌘Z / ⇧⌘Z", actionTitle: "図解盤・統合盤の操作を元に戻す・やり直す"),
        KeyboardShortcutGuideItem(keyCombo: "⌘,", actionTitle: "書斎の設定と組版を開く")
    ]
}

/// 【职责说明】：执行「初期学習データへリセット」前的专用和纸二次确认弹窗，明确说明覆盖范围、推荐先备份 JSON 并提供朱印破坏性确认钮。
/// 【设计模式】：破壊的操作二次確認ダイアログ (Destructive Confirmation Sheet)。
/// 【设计原则】：遵循单一职责原则(SRP)、100% 日语本地化与不可逆操作防误触准则。
public struct KataruSeedResetConfirmationSheet: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let deckCount: Int
    private let conceptCount: Int
    private let onConfirmReset: () -> Void
    private let haptics: IHapticFeedbackEngine?

    /// 初始化初期种子数据重置二次确认弹窗。
    ///
    /// 【业务意图】：防止用户误触清除个人笔记与学习日志，在重置前明确提示先行导出 JSON 备份。
    /// 【边界条件】：取消操作不会触及数据库；确认后回调 `onConfirmReset` 并自动关闭弹窗。
    /// 【副作用说明】：确认时执行外部传入的数据重置闭包并触发朱印确认触觉反馈。
    public init(
        deckCount: Int = 6,
        conceptCount: Int = 24,
        onConfirmReset: @escaping () -> Void,
        haptics: IHapticFeedbackEngine? = nil
    ) {
        self.deckCount = deckCount
        self.conceptCount = conceptCount
        self.onConfirmReset = onConfirmReset
        self.haptics = haptics
    }

    public var body: some View {
        ZStack {
            Color.clear
                .washiCanvasBackground(showPaperGrain: true, grainSeed: 707, grainIntensity: 0.78)

            VStack(spacing: 0) {
                KataruSheetModalHeaderBar(
                    title: "初期学習データのリセット",
                    sealCharacter: "初",
                    sealTone: palette.vermilion,
                    sealSeed: 404,
                    closeTitle: "閉じる",
                    onClose: {
                        haptics?.triggerSoftSelection()
                        dismiss()
                    }
                )

                ScrollView {
                    VStack(alignment: .leading, spacing: KataruSpacing.md) {
                        resetWarningCard
                        backupRecommendationCard
                        continuityReassuranceCard
                        actionButtonsStack
                    }
                    .padding(KataruSpacing.md)
                    .padding(.bottom, KataruSpacing.xl)
                }
            }
        }
    }

    private var resetWarningCard: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack(spacing: 8) {
                Image(systemName: "arrow.counterclockwise.circle.fill")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(palette.vermilion)

                Text("現在のノートと学習履歴を初期状態へ戻しますか？")
                    .font(KataruTypography.cardHeadline(scale: 0.96))
                    .foregroundStyle(palette.inkPrimary)
            }

            Text("この操作を実行すると、現在保存されている \(deckCount)分野・\(conceptCount)概念のデータ（自作カード、書き換えた解説草稿、図解配置、手書きメモ、FSRS 復習履歴）がすべて消去され、初期収録の「6分野・24概念・28日間の学習サンプル」へ置き換わります。")
                .font(.system(size: 13))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(4.5)

            HStack(spacing: KataruSpacing.xs) {
                resetMetricTile(label: "再構成される分野", value: "6分野")
                resetMetricTile(label: "初期概念カード", value: "24概念")
                resetMetricTile(label: "学習履歴サンプル", value: "28日分")
            }
        }
        .sumiCard(elevation: .accented(palette.vermilion), cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private var backupRecommendationCard: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Image(systemName: "externaldrive.badge.checkmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(palette.ochreReadable)
                Text("実行前のバックアップをおすすめします")
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(palette.ochreReadable)
            }

            Text("これまでの書き込みを残しておきたい場合は、一度「キャンセル」で閉じて、設定画面上部の「完全バックアップと復元（JSON）」から JSON ファイルを書き出してから実行してください。")
                .font(.system(size: 12))
                .foregroundStyle(palette.inkPrimary)
                .lineSpacing(4)
        }
        .editorialCallout(accentColor: palette.ochre)
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private var continuityReassuranceCard: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 13))
                .foregroundStyle(palette.indigoReadable)
                .padding(.top, 2)

            Text("リセット後も現在お使いのテーマ・外観モード（昼光 / 深夜書斎）は維持され、「はじめてのガイド」へ強制的に戻ることはありません。")
                .font(.system(size: 12))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.sm)
    }

    private var actionButtonsStack: some View {
        HStack(spacing: KataruSpacing.sm) {
            Button {
                haptics?.triggerSoftSelection()
                dismiss()
            } label: {
                Text("キャンセル")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(palette.inkPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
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
            .accessibilityLabel("キャンセル")

            Button {
                haptics?.triggerGapAlert()
                onConfirmReset()
                dismiss()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 13, weight: .bold))
                    Text("初期データへ戻す")
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundStyle(palette.onAccentInk)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .fill(palette.vermilion)
                )
            }
            .buttonStyle(TactilePressButtonStyle())
            .accessibilityLabel("初期データへ戻す")
        }
        .padding(.top, KataruSpacing.xs)
    }

    private func resetMetricTile(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(palette.inkTertiary)
            Text(value)
                .font(KataruTypography.monoMetric(size: 13))
                .foregroundStyle(palette.vermilionReadable)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sunkenWell(cornerRadius: KataruRadius.micro, padding: KataruSpacing.xs)
    }
}

// MARK: - 私有共用弹窗页眉、法务条款卡与支持数据模型

/// 【职责说明】：四个法务与支持弹窗共用的和纸页眉栏，统一提供「閉じる」钮、朱印标题与 1px 细分割线。
/// 【设计模式】：共享视觉骨架组件 (Shared Modal Header)。
/// 【设计原则】：遵循代码复用原则(DRY)与单一职责原则(SRP)，消除多弹窗重复页眉布局代码。
private struct KataruSheetModalHeaderBar: View {
    @Environment(\.kataruPalette) private var palette
    let title: String
    let sealCharacter: String
    let sealTone: Color
    let sealSeed: Int
    let closeTitle: String
    let onClose: () -> Void

    var body: some View {
        ZStack {
            HStack {
                Button(closeTitle, action: onClose)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(palette.inkSecondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .accessibilityLabel(closeTitle)

                Spacer()
            }

            HStack(spacing: 6) {
                HankoSealCanvasView(
                    character: sealCharacter,
                    tintColor: sealTone,
                    seed: sealSeed,
                    isFilledSeal: true,
                    size: 22
                )
                Text(title)
                    .font(KataruTypography.cardHeadline(scale: 0.94))
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
            .padding(.horizontal, 68)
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
}

/// 【职责说明】：隐私政策与利用条款的単条结构化法务条文数据模型。
/// 【设计模式】：不可变值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
private struct LegalPolicyArticle: Identifiable, Sendable {
    let id: Int
    let numberBadge: String
    let title: String
    let summaryTag: String
    let systemIcon: String
    let tone: KataruSemanticTone
    let paragraphs: [String]
}

/// 【职责说明】：统一渲染单条法务/免责条文的和纸卡片组件。
/// 【设计模式】：数据驱动渲染卡 (Article Card)。
/// 【设计原则】：遵循代码复用原则(DRY)与 `KataruPalette` 全语义着色准则。
private struct LegalPolicyArticleCard: View {
    @Environment(\.kataruPalette) private var palette
    let article: LegalPolicyArticle

    var body: some View {
        let resolvedTone = article.tone.colors(in: palette)

        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack(spacing: 7) {
                Image(systemName: article.systemIcon)
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(resolvedTone.foreground)
                    .frame(width: 26, height: 26)
                    .background(
                        RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                            .fill(resolvedTone.softBackground)
                    )

                Text("\(article.numberBadge)　\(article.title)")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(palette.inkPrimary)

                Spacer(minLength: 4)

                Text(article.summaryTag)
                    .font(KataruTypography.tagBadge())
                    .foregroundStyle(resolvedTone.foreground)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule(style: .continuous).fill(resolvedTone.softBackground))
            }

            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(article.paragraphs.enumerated()), id: \.offset) { _, paragraph in
                    Text(paragraph)
                        .font(.system(size: 12.5))
                        .foregroundStyle(palette.inkSecondary)
                        .lineSpacing(4.5)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .editorialCallout(accentColor: resolvedTone.foreground)
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }
}

/// 【职责说明】：弹窗内部剪贴板复制成功的和纸提示胶囊，防止系统底层的 Toast 被当前模态层遮挡。
/// 【设计模式】：内联状态反馈横幅。
/// 【设计原则】：遵循单一职责原则(SRP)。
private struct InlineCopyConfirmationBanner: View {
    @Environment(\.kataruPalette) private var palette
    let message: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(palette.evergreenReadable)
            Text(message)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(palette.inkPrimary)
            Spacer()
        }
        .padding(.horizontal, KataruSpacing.sm)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                .fill(palette.evergreenSoft)
                .overlay(
                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                        .strokeBorder(palette.evergreenReadable.opacity(0.42), lineWidth: 1)
                )
        )
        .transition(.opacity.combined(with: .move(edge: .top)))
    }
}

/// 【职责说明】：支持指南 FAQ 四大主题枚举及各自详细日语排障指引。
/// 【设计模式】：数据驱动枚举策略。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
private enum SupportFAQCategory: String, CaseIterable, Identifiable, Sendable {
    case microphoneAndSpeech
    case widgetRefresh
    case ipadShortcuts
    case jsonBackupAndRestore

    var id: String { rawValue }

    var japaneseTitle: String {
        switch self {
        case .microphoneAndSpeech:
            return "マイク・音声認識の許可確認"
        case .widgetRefresh:
            return "ウィジェットが更新されない場合"
        case .ipadShortcuts:
            return "iPad キーボードショートカット"
        case .jsonBackupAndRestore:
            return "JSON バックアップと復元"
        }
    }

    var summarySubtitle: String {
        switch self {
        case .microphoneAndSpeech:
            return "60秒口述セッションで音声が拾えないときの権限設定"
        case .widgetRefresh:
            return "ホーム画面の復習件数や問いかけが反映されないときの確認"
        case .ipadShortcuts:
            return "外部キーボード接続時に使える移動・編集ショートカット"
        case .jsonBackupAndRestore:
            return "データの書き出し・引き継ぎとチェックサム安全検証"
        }
    }

    var systemIcon: String {
        switch self {
        case .microphoneAndSpeech: return "mic.badge.plus"
        case .widgetRefresh: return "square.grid.2x2.fill"
        case .ipadShortcuts: return "keyboard.fill"
        case .jsonBackupAndRestore: return "externaldrive.badge.checkmark"
        }
    }

    var tone: KataruSemanticTone {
        switch self {
        case .microphoneAndSpeech: return .vermilion
        case .widgetRefresh: return .ochre
        case .ipadShortcuts: return .indigo
        case .jsonBackupAndRestore: return .evergreen
        }
    }

    var bulletDetails: [String] {
        switch self {
        case .microphoneAndSpeech:
            return [
                "iPhone / iPad の「設定」アプリを開き、「プライバシーとセキュリティ」＞「マイク」および「音声認識」で「語るノート」がオンになっているかご確認ください。",
                "Apple の端末内（オンデバイス）音声認識を優先するため、初回利用時のみ認識エンジンの準備に数秒かかることがあります。",
                "マイクが許可されていない環境や静かな場所でも、手入力による60秒口述練習モードへ自動で切り替わります。"
            ]
        case .widgetRefresh:
            return [
                "語るノートは端末内の App Group（group.jp.katarunote.shared）経由でウィジェットへ要約スナップショットを連携しています。",
                "iOS / iPadOS の省電力仕様により、学習完了直後の反映まで数分ほど時間差が生じる場合があります。アプリを一度開くか復習を1件完了すると更新が再要求されます。",
                "低電力モードがオンの場合やウィジェットを追加した直後は、数秒アプリを表示してからホーム画面へお戻りください。"
            ]
        case .ipadShortcuts:
            return [
                "テキスト入力欄にカーソルが当たっている間は、文字編集用の「元に戻す（⌘Z）」が優先されます。",
                "図解盤・統合盤でノード移動や関係線の追加を取り消したい場合は、入力欄の外をタップしてから ⌘Z / ⇧⌘Z をお使いください。"
            ]
        case .jsonBackupAndRestore:
            return [
                "設定画面の「JSONを共有・保存」または「ファイルへ保存」から、6分野・図解・復習ログ・組版設定を一括で書き出せます。",
                "「検証して復元」では FNV-64 改ざん検知チェックサムを自動確認します。1文字でも破損している場合は既存データを保護するため安全に復元を中断します。",
                "OS更新や「初期学習データへリセット」の前には、最新のバックアップファイルを保存しておくことをおすすめします。"
            ]
        }
    }
}

/// 【职责说明】：iPad 键盘快捷键引导行的值对象。
/// 【设计模式】：只读展示值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
private struct KeyboardShortcutGuideItem: Identifiable, Sendable {
    var id: String { keyCombo }
    let keyCombo: String
    let actionTitle: String
}
