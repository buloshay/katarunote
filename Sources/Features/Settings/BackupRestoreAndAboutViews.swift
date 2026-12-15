import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// 【职责说明】：全量 JSON 备份导出（系统分享、文件导出与剪贴板导出）与校验恢复入口区块。
/// 【设计模式】：门面操作面板 (Backup & Restore Panel)。
/// 【设计原则】：遵循单一职责原则(SRP)与数据完整性保护原则——任何恢复操作必须先通过版本号与 FNV-64 校验和核验。
public struct BackupAndArchiveSection: View {
    @Environment(\.kataruPalette) private var palette
    private let workspace: KataruWorkspaceViewModel
    private let themeManager: ThemeManager

    @State private var currentExportData: Data?
    @State private var currentSummary: BackupInspectionSummary?
    @State private var isFileExporterPresented: Bool = false
    @State private var isImportSheetPresented: Bool = false
    @State private var exportedDocument: KataruJSONArchiveFileDocument?

    /// 初始化数据备份导出与校验还原面板。
    ///
    /// 【业务意图】：允许学习者将全部学科、概念、图谱、FSRS 复习记录与偏好打包为带完整性指纹的 JSON，并安全迁移还原。
    /// 【边界条件】：导出数据实时从 `workspace.exportBackupPayload()` 获取；为空时安全禁用导出钮。
    /// 【副作用说明】：读取仓库生成备份快照，导出或恢复时触发对应系统弹窗与数据库事务。
    public init(workspace: KataruWorkspaceViewModel, themeManager: ThemeManager) {
        self.workspace = workspace
        self.themeManager = themeManager
    }

    private var exportFilename: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "yyyyMMdd_HHmm"
        return "語るノート_バックアップ_\(formatter.string(from: Date())).json"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Label("完全バックアップと復元（JSON）", systemImage: "externaldrive.badge.checkmark")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.evergreen)

                Spacer()

                if let summary = currentSummary {
                    Text("FNV-64: \(summary.checksumPreview)")
                        .font(KataruTypography.monoMetric(size: 10.5))
                        .foregroundStyle(palette.inkTertiary)
                }
            }

            Text("6分野の概念・原典抜粋・2D図解盤・FSRS復習履歴・組版設定を、改ざん検知チェックサム付き JSON として書き出し・復元できます。")
                .font(.system(size: 12))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(3.5)

            // 实时备份规模预览槽
            archiveMetricsWell

            // 导出操作栏
            VStack(spacing: KataruSpacing.xs) {
                HStack(spacing: KataruSpacing.xs) {
                    if let data = currentExportData {
                        let transferDoc = KataruBackupTransferDocument(
                            filename: exportFilename,
                            jsonData: data
                        )
                        ShareLink(
                            item: transferDoc,
                            preview: SharePreview(
                                exportFilename,
                                image: Image(systemName: "doc.text.fill")
                            )
                        ) {
                            HStack(spacing: 6) {
                                Image(systemName: "square.and.arrow.up")
                                    .font(.system(size: 12.5, weight: .bold))
                                Text("JSONを共有・保存")
                                    .font(.system(size: 12.5, weight: .bold))
                            }
                            .foregroundStyle(palette.onAccentInk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                    .fill(palette.evergreen)
                            )
                        }
                        .buttonStyle(TactilePressButtonStyle())
                    }

                    Button {
                        prepareAndExportFile()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "folder.badge.plus")
                                .font(.system(size: 12.5, weight: .semibold))
                            Text("ファイルへ保存")
                                .font(.system(size: 12.5, weight: .bold))
                        }
                        .foregroundStyle(palette.indigo)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .fill(palette.indigoSoft)
                                .overlay(
                                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                        .strokeBorder(palette.indigo.opacity(0.35), lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }

                HStack(spacing: KataruSpacing.xs) {
                    Button {
                        copyBackupJSONToPasteboard()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "doc.on.clipboard")
                                .font(.system(size: 12, weight: .semibold))
                            Text("JSON文字列をコピー")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(palette.inkPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .fill(palette.sunken)
                                .overlay(
                                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                        .strokeBorder(palette.hairline, lineWidth: 0.9)
                                )
                        )
                    }
                    .buttonStyle(TactilePressButtonStyle())

                    Button {
                        workspace.container.haptics.triggerSoftSelection()
                        isImportSheetPresented = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.counterclockwise.circle.fill")
                                .font(.system(size: 12.5, weight: .bold))
                            Text("検証して復元")
                                .font(.system(size: 12.5, weight: .bold))
                        }
                        .foregroundStyle(palette.vermilion)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                .fill(palette.vermilionSoft)
                                .overlay(
                                    RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                                        .strokeBorder(palette.vermilion.opacity(0.38), lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
        .onAppear {
            refreshExportPreview()
        }
        .onChange(of: workspace.concepts.count) { _, _ in
            refreshExportPreview()
        }
        .onChange(of: workspace.reviewLogs.count) { _, _ in
            refreshExportPreview()
        }
        .fileExporter(
            isPresented: $isFileExporterPresented,
            document: exportedDocument,
            contentType: .json,
            defaultFilename: exportFilename
        ) { result in
            switch result {
            case .success:
                workspace.container.haptics.triggerStageAdvance()
                workspace.showToast("バックアップファイルを書き出しました")
            case .failure(let error):
                workspace.showToast(error.localizedDescription)
            }
        }
        .sheet(isPresented: $isImportSheetPresented) {
            BackupValidationImportSheet(workspace: workspace, themeManager: themeManager) {
                refreshExportPreview()
            }
        }
    }

    private var archiveMetricsWell: some View {
        let byteFormatter = ByteCountFormatter()
        byteFormatter.allowedUnits = [.useKB, .useMB]
        byteFormatter.countStyle = .file
        let sizeLabel = currentExportData.map { byteFormatter.string(fromByteCount: Int64($0.count)) } ?? "--"

        return HStack(spacing: KataruSpacing.xs) {
            metricTile(title: "概念数", value: "\(workspace.concepts.count)件")
            metricTile(title: "図解盤", value: "\(workspace.decks.count)枚")
            metricTile(title: "復習記録", value: "\(workspace.reviewLogs.count)回")
            metricTile(title: "容量", value: sizeLabel)
        }
    }

    private func metricTile(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(palette.inkTertiary)
            Text(value)
                .font(KataruTypography.monoMetric(size: 12.5))
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sunkenWell(cornerRadius: KataruRadius.micro, padding: KataruSpacing.xs)
    }

    private func refreshExportPreview() {
        guard let payload = workspace.exportBackupPayload() else {
            currentExportData = nil
            currentSummary = nil
            return
        }
        currentExportData = payload
        currentSummary = try? KataruBackupEnvelope.inspect(data: payload)
    }

    private func prepareAndExportFile() {
        refreshExportPreview()
        guard let data = currentExportData else {
            workspace.showToast("バックアップデータの生成に失敗しました。")
            return
        }
        exportedDocument = KataruJSONArchiveFileDocument(data: data)
        isFileExporterPresented = true
    }

    private func copyBackupJSONToPasteboard() {
        refreshExportPreview()
        guard let data = currentExportData,
              let jsonText = String(data: data, encoding: .utf8) else {
            workspace.showToast("バックアップデータの生成に失敗しました。")
            return
        }
        UIPasteboard.general.string = jsonText
        workspace.container.haptics.triggerNodeSnap()
        workspace.showToast("書斎バックアップ JSON をクリップボードにコピーしました")
    }
}

/// 【职责说明】：带格式/版本/校验和预检的 JSON 备份导入弹窗（支持从文件导入或直接粘贴 JSON 文本验证）。
/// 【设计模式】：两阶段校验确认弹窗 (Inspect-Then-Restore Modal)。
/// 【设计原则】：遵循单一职责原则(SRP)与破坏性恢复防护原则。
public struct BackupValidationImportSheet: View {
    @Environment(\.kataruPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let workspace: KataruWorkspaceViewModel
    private let themeManager: ThemeManager
    private let onRestored: () -> Void

    @State private var rawJSONText: String = ""
    @State private var candidateData: Data?
    @State private var inspectionSummary: BackupInspectionSummary?
    @State private var validationErrorMessage: String?
    @State private var isFileImporterPresented: Bool = false

    /// 初始化备份校验与导入确认弹窗。
    ///
    /// 【业务意图】：在覆盖本地 SwiftData 数据库前，彻底核验 JSON 签名、Schema 版本与跨表引用完整性并呈现摘要预览。
    /// 【边界条件】：未通过 `KataruBackupEnvelope.inspect(data:)` 校验时绝不开放恢复执行按钮。
    /// 【副作用说明】：用户确认后调用 `workspace.restoreBackupPayload(_:themeManager:)` 原子覆写本地库。
    public init(
        workspace: KataruWorkspaceViewModel,
        themeManager: ThemeManager,
        onRestored: @escaping () -> Void = {}
    ) {
        self.workspace = workspace
        self.themeManager = themeManager
        self.onRestored = onRestored
    }

    public var body: some View {
        ZStack {
            Color.clear
                .washiCanvasBackground(showPaperGrain: true, grainSeed: 505, grainIntensity: 0.78)

            VStack(spacing: 0) {
                sheetHeaderBar

                ScrollView {
                    VStack(alignment: .leading, spacing: KataruSpacing.md) {
                        sourceSelectionCard
                        rawJSONPasteCard
                        validationResultCard
                    }
                    .padding(KataruSpacing.md)
                    .padding(.bottom, KataruSpacing.xl)
                }
            }
        }
        .fileImporter(
            isPresented: $isFileImporterPresented,
            allowedContentTypes: [.json],
            allowsMultipleSelection: false
        ) { result in
            handleFileImport(result)
        }
    }

    private var sheetHeaderBar: some View {
        HStack {
            Button("閉じる") {
                workspace.container.haptics.triggerSoftSelection()
                dismiss()
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(palette.inkSecondary)

            Spacer()

            HStack(spacing: 6) {
                HankoSealCanvasView(character: "復", tintColor: palette.vermilion, seed: 99, isFilledSeal: true, size: 22)
                Text("バックアップ検証と復元")
                    .font(KataruTypography.cardHeadline(scale: 0.95))
                    .foregroundStyle(palette.inkPrimary)
            }

            Spacer()

            Button {
                executeRestore()
            } label: {
                Text("復元を実行")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(inspectionSummary != nil ? palette.onAccentInk : palette.inkTertiary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(
                        Capsule(style: .continuous)
                            .fill(inspectionSummary != nil ? palette.vermilion : palette.sunken)
                    )
            }
            .buttonStyle(TactilePressButtonStyle())
            .disabled(inspectionSummary == nil)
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

    private var sourceSelectionCard: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            Text("1. バックアップファイルまたはJSONを読み込む")
                .font(KataruTypography.sectionLabel())
                .foregroundStyle(palette.indigo)

            HStack(spacing: KataruSpacing.xs) {
                Button {
                    workspace.container.haptics.triggerSoftSelection()
                    isFileImporterPresented = true
                } label: {
                    Label("JSONファイルを選択", systemImage: "doc.badge.gearshape.fill")
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(palette.onAccentInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: KataruRadius.well).fill(palette.indigo))
                }
                .buttonStyle(TactilePressButtonStyle())

                Button {
                    if let clip = UIPasteboard.general.string {
                        rawJSONText = clip
                        inspectTextPayload(clip)
                    } else {
                        validationErrorMessage = "クリップボードにテキストが見つかりませんでした。"
                    }
                } label: {
                    Label("クリップボードから貼付", systemImage: "doc.on.clipboard.fill")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(palette.inkPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: KataruRadius.well)
                                .fill(palette.sunken)
                                .overlay(
                                    RoundedRectangle(cornerRadius: KataruRadius.well)
                                        .strokeBorder(palette.hairline, lineWidth: 1)
                                )
                        )
                }
                .buttonStyle(TactilePressButtonStyle())
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private var rawJSONPasteCard: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            HStack {
                Text("JSONテキスト入力・手動検証")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                Button("整合性を検証") {
                    inspectTextPayload(rawJSONText)
                }
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(palette.indigo)
                .buttonStyle(.plain)
            }

            ZStack(alignment: .topLeading) {
                if rawJSONText.isEmpty {
                    Text("{ \"formatId\": \"jp.katarunote.backup\", ... } をここへ貼り付けできます")
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(palette.inkTertiary)
                        .padding(10)
                        .allowsHitTesting(false)
                }

                TextEditor(text: $rawJSONText)
                    .font(.system(size: 11.5, design: .monospaced))
                    .foregroundStyle(palette.inkPrimary)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 130)
                    .padding(6)
                    .onChange(of: rawJSONText) { _, newValue in
                        if newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            inspectionSummary = nil
                            validationErrorMessage = nil
                            candidateData = nil
                        }
                    }
            }
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                    .fill(palette.sunken)
                    .overlay(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .strokeBorder(palette.hairline, lineWidth: 0.9)
                    )
            )
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    @ViewBuilder
    private var validationResultCard: some View {
        if let summary = inspectionSummary {
            VStack(alignment: .leading, spacing: KataruSpacing.sm) {
                HStack {
                    Label("署名・整合性チェック合格", systemImage: "checkmark.shield.fill")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.evergreen)
                    Spacer()
                    Text("v\(summary.schemaVersion) ・ \(summary.checksumPreview)")
                        .font(KataruTypography.monoMetric(size: 11))
                        .foregroundStyle(palette.evergreen)
                }

                Text(summary.japaneseConfirmationSummary)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(palette.inkPrimary)
                    .lineSpacing(4)
                    .editorialCallout(accentColor: palette.evergreen)

                Text("復元を実行すると、現在の端末内データベースが上記のバックアップ内容に安全に置き換わります。")
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.inkSecondary)

                Button {
                    executeRestore()
                } label: {
                    Label("この内容で書斎データを復元する", systemImage: "arrow.triangle.2.circlepath.circle.fill")
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(palette.onAccentInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(RoundedRectangle(cornerRadius: KataruRadius.well).fill(palette.vermilion))
                }
                .buttonStyle(TactilePressButtonStyle())
            }
            .sumiCard(elevation: .accented(palette.evergreen), cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
        } else if let errorMsg = validationErrorMessage {
            VStack(alignment: .leading, spacing: 6) {
                Label("バックアップ検証エラー", systemImage: "xmark.octagon.fill")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.crimson)
                Text(errorMsg)
                    .font(.system(size: 12.5))
                    .foregroundStyle(palette.inkPrimary)
                    .lineSpacing(3.5)
            }
            .sumiCard(elevation: .accented(palette.crimson), cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
        }
    }

    private func handleFileImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            let didStart = url.startAccessingSecurityScopedResource()
            defer {
                if didStart {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            do {
                let data = try Data(contentsOf: url)
                if let text = String(data: data, encoding: .utf8) {
                    rawJSONText = String(text.prefix(12_000))
                }
                inspectRawData(data)
            } catch {
                validationErrorMessage = error.localizedDescription
                inspectionSummary = nil
            }
        case .failure(let error):
            validationErrorMessage = error.localizedDescription
            inspectionSummary = nil
        }
    }

    private func inspectTextPayload(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let data = trimmed.data(using: .utf8) else {
            validationErrorMessage = KataruError.invalidBackupPayload.localizedDescription
            inspectionSummary = nil
            candidateData = nil
            return
        }
        inspectRawData(data)
    }

    private func inspectRawData(_ data: Data) {
        do {
            let summary = try KataruBackupEnvelope.inspect(data: data)
            candidateData = data
            inspectionSummary = summary
            validationErrorMessage = nil
            workspace.container.haptics.triggerStageAdvance()
        } catch {
            candidateData = nil
            inspectionSummary = nil
            validationErrorMessage = error.localizedDescription
            workspace.container.haptics.triggerGapAlert()
        }
    }

    private func executeRestore() {
        guard let candidateData else { return }
        workspace.restoreBackupPayload(candidateData, themeManager: themeManager)
        workspace.container.haptics.triggerMasterySeal()
        onRestored()
        dismiss()
    }
}

/// 【职责说明】：应用教学理念、内置算法透明性说明、法务隐私入口、使用支持指南、引导重放与初期种子重置入口展示卡。
/// 【设计模式】：门面说明面板 (About, Legal & Support Facade Card) + 模态路由状态调度。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP)与 100% 地道日语产品表达规范，严禁使用系统灰白 `List`/`Form`。
public struct AboutKataruNoteSection: View {
    @Environment(\.kataruPalette) private var palette
    private let deckCount: Int
    private let conceptCount: Int
    private let vocabularyCount: Int
    private let onReplayOnboarding: (() -> Void)?
    private let onResetToInitialSeed: (() -> Void)?
    private let onFeedbackToast: ((String) -> Void)?
    private let haptics: IHapticFeedbackEngine?

    @State private var activeModalSheet: AboutModalSheetRoute?

    /// 初始化应用说明、法务隐私、支持引导与数据管理入口卡片。
    ///
    /// 【业务意图】：透明说明 KataruNote 的学习法原理、离线安全承诺与本地索引规模，并提供隐私政策、利用条款、支持指南、引导重放与初期数据重置弹窗入口。
    /// 【边界条件】：所有新回调参数均提供 `nil` 默认值以保持既有调用方完全向后兼容；仅在传入对应回调时呈现「はじめてのガイドをもう一度見る」与「初期学習データへリセット」按钮。
    /// 【副作用说明】：点击条目时触发对应和纸模态弹窗或执行外部引导重放／种子重置回调。
    public init(
        deckCount: Int,
        conceptCount: Int,
        vocabularyCount: Int,
        onReplayOnboarding: (() -> Void)? = nil,
        onResetToInitialSeed: (() -> Void)? = nil,
        onFeedbackToast: ((String) -> Void)? = nil,
        haptics: IHapticFeedbackEngine? = nil
    ) {
        self.deckCount = deckCount
        self.conceptCount = conceptCount
        self.vocabularyCount = vocabularyCount
        self.onReplayOnboarding = onReplayOnboarding
        self.onResetToInitialSeed = onResetToInitialSeed
        self.onFeedbackToast = onFeedbackToast
        self.haptics = haptics
    }

    private var appVersionText: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "Ver.\(short)（Build \(build)）"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.md) {
            HStack(spacing: KataruSpacing.sm) {
                HankoSealCanvasView(character: "語る", tintColor: palette.vermilion, seed: 108, isFilledSeal: true, size: 40)

                VStack(alignment: .leading, spacing: 2) {
                    Text("語るノート（KataruNote）について")
                        .font(KataruTypography.cardHeadline())
                        .foregroundStyle(palette.inkPrimary)
                    Text("難関資格・専門書のためのファインマン概念解体＆口述トレーニング工房")
                        .font(.system(size: 11.5))
                        .foregroundStyle(palette.inkSecondary)
                }

                Spacer()
            }

            WashiKeisenDivider(accentDot: true)

            VStack(alignment: .leading, spacing: KataruSpacing.sm) {
                pillarRow(
                    title: "三眼診断（用語逃げ・因果断層・境界脆弱）",
                    detail: "専門用語の丸暗記や「なぜそうなるか」の飛躍、反例が成立しない境界の曖昧さを日本語形態素ルールで即時可視化します。",
                    tone: palette.vermilion
                )
                pillarRow(
                    title: "段階的ソクラテス問答（T0〜T3 足場掛け）",
                    detail: "一度に答えを押し付けず、日常比喩ヒント・二択分解・帰謬パラドックスで自力の言語化を促します。詰まった時は即座に解説を開示します。",
                    tone: palette.indigo
                )
                pillarRow(
                    title: "理解度連動 FSRS-5 間隔反復",
                    detail: "L0〜L3 の習得印章に応じて記憶安定度を調整し、用語暗記のまま先に進んだ概念は短い間隔で再点検します。",
                    tone: palette.evergreen
                )
                pillarRow(
                    title: "完全オフライン・端末内完結プライバシー",
                    detail: "あなたの素描ノート・口述記録・PDFハイライトはすべて端末内（SwiftData）に保存され、外部サーバーへ送信されることはありません。",
                    tone: palette.ochre
                )
            }

            WashiKeisenDivider(accentDot: false)

            legalAndSupportRowsSection

            HStack {
                Text(appVersionText)
                    .font(KataruTypography.monoMetric(size: 11))
                    .foregroundStyle(palette.inkTertiary)
                Spacer()
                Text("\(deckCount)分野・\(conceptCount)概念・索引語彙 \(vocabularyCount)語")
                    .font(KataruTypography.monoMetric(size: 11))
                    .foregroundStyle(palette.inkSecondary)
            }
            .padding(.top, 2)
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
        .sheet(item: $activeModalSheet) { sheetRoute in
            Group {
                switch sheetRoute {
                case .privacyPolicy:
                    KataruPrivacyPolicySheet(
                        onCopiedFeedback: onFeedbackToast,
                        haptics: haptics
                    )
                case .termsAndDisclaimer:
                    KataruTermsAndDisclaimerSheet(
                        haptics: haptics
                    )
                case .supportGuide:
                    KataruSupportGuideSheet(
                        deckCount: deckCount,
                        conceptCount: conceptCount,
                        onCopiedFeedback: onFeedbackToast,
                        haptics: haptics
                    )
                case .seedResetConfirmation:
                    KataruSeedResetConfirmationSheet(
                        deckCount: deckCount,
                        conceptCount: conceptCount,
                        onConfirmReset: {
                            onResetToInitialSeed?()
                        },
                        haptics: haptics
                    )
                }
            }
            .environment(\.kataruPalette, palette)
        }
    }

    private var legalAndSupportRowsSection: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.xs) {
            Text("規約・サポート・書斎管理")
                .font(KataruTypography.sectionLabel())
                .foregroundStyle(palette.inkSecondary)
                .padding(.bottom, 2)

            tactileWashiRow(
                title: "プライバシーポリシー",
                subtitle: "データ収集なし・音声認識とウィジェットの取り扱い",
                systemIcon: "hand.raised.fill",
                tone: palette.evergreenReadable,
                trailingIcon: "chevron.right",
                isDestructive: false
            ) {
                haptics?.triggerSoftSelection()
                activeModalSheet = .privacyPolicy
            }

            tactileWashiRow(
                title: "利用規約・免責事項",
                subtitle: "買い切り利用許諾・自作ノートの権利と公式試験免責",
                systemIcon: "doc.text.fill",
                tone: palette.indigoReadable,
                trailingIcon: "chevron.right",
                isDestructive: false
            ) {
                haptics?.triggerSoftSelection()
                activeModalSheet = .termsAndDisclaimer
            }

            tactileWashiRow(
                title: "サポート・使い方ガイド",
                subtitle: "音声許可・ウィジェット更新・iPadショートカット・診断コピー",
                systemIcon: "questionmark.circle.fill",
                tone: palette.ochreReadable,
                trailingIcon: "chevron.right",
                isDestructive: false
            ) {
                haptics?.triggerSoftSelection()
                activeModalSheet = .supportGuide
            }

            if let onReplayOnboarding {
                tactileWashiRow(
                    title: "はじめてのガイドをもう一度見る",
                    subtitle: "5段階のファインマン学習フローと使い方を再表示",
                    systemIcon: "sparkles.rectangle.stack.fill",
                    tone: palette.indigoReadable,
                    trailingIcon: "arrow.up.forward.app",
                    isDestructive: false
                ) {
                    haptics?.triggerSoftSelection()
                    onReplayOnboarding()
                }
            }

            if onResetToInitialSeed != nil {
                tactileWashiRow(
                    title: "初期学習データへリセット",
                    subtitle: "6分野・24概念・28日間サンプル構成へ再初期化",
                    systemIcon: "arrow.counterclockwise.circle.fill",
                    tone: palette.vermilionReadable,
                    trailingIcon: "chevron.right",
                    isDestructive: true
                ) {
                    haptics?.triggerSoftSelection()
                    activeModalSheet = .seedResetConfirmation
                }
            }
        }
    }

    private func tactileWashiRow(
        title: String,
        subtitle: String,
        systemIcon: String,
        tone: Color,
        trailingIcon: String,
        isDestructive: Bool,
        action: @escaping () -> Void
    ) -> some View {
        let rowFill = isDestructive
            ? palette.vermilionSoft.opacity(palette.isDark ? 0.55 : 0.72)
            : palette.surfaceElevated
        let borderColor = isDestructive
            ? tone.opacity(0.36)
            : palette.hairline

        return Button(action: action) {
            HStack(spacing: KataruSpacing.sm) {
                Image(systemName: systemIcon)
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(tone)
                    .frame(width: 30, height: 30)
                    .background(
                        RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                            .fill(tone.opacity(palette.isDark ? 0.18 : 0.11))
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(isDestructive ? tone : palette.inkPrimary)
                        .lineLimit(1)

                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(palette.inkSecondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 4)

                Image(systemName: trailingIcon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isDestructive ? tone : palette.inkTertiary)
            }
            .padding(.horizontal, KataruSpacing.sm)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                    .fill(rowFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous)
                            .strokeBorder(borderColor, lineWidth: 0.9)
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: KataruRadius.well, style: .continuous))
        }
        .buttonStyle(TactilePressButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(title)
    }

    private func pillarRow(title: String, detail: String, tone: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 12.5, weight: .bold))
                .foregroundStyle(tone)
            Text(detail)
                .font(.system(size: 12))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(3.5)
        }
        .editorialCallout(accentColor: tone)
    }
}

/// 【职责说明】：标识「語るノートについて」卡片内可唤起的四大和纸弹窗路由枚举。
/// 【设计模式】：类型安全弹窗路由键 (Sheet Route Identifier)。
/// 【设计原则】：遵循单一职责原则(SRP)与并发安全契约。
private enum AboutModalSheetRoute: String, Identifiable {
    case privacyPolicy
    case termsAndDisclaimer
    case supportGuide
    case seedResetConfirmation

    var id: String { rawValue }
}
