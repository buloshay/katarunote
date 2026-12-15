import SwiftUI

/// 【职责说明】：聚合展示单次 60 秒白板口述录音的声学波形、莫拉(Mora)语速仪表、卡壳时间轴标签与原文转写文本。
/// 【设计模式】：复合展示卡片组件 (Composite Session Card)。
/// 【设计原则】：遵循单一职责原则(SRP)与等宽数值可读性，严格遵守用户振假名偏好设置。
public struct OralHesitationTimelineCard: View {
    @Environment(\.kataruPalette) private var palette
    private let session: OralSession
    private let showRuby: Bool
    private let playbackProgress: Double?
    private let onSelectMarker: ((OralHesitationMarker) -> Void)?

    @State private var showTranscript = false

    /// 初始化 60 秒口述声学复盘时间轴卡片。
    ///
    /// 【业务意图】：把白板口述的语速节奏、停顿卡壳瞬间与转写文稿整合呈现，辅助定位思考卡点。
    /// 【边界条件】：`showRuby` 由上层学习者档案注入；无卡壳标记或转写为空时自动隐藏对应区段。
    /// 【副作用说明】：纯视图渲染与折叠交互。
    public init(
        session: OralSession,
        showRuby: Bool = true,
        playbackProgress: Double? = nil,
        onSelectMarker: ((OralHesitationMarker) -> Void)? = nil
    ) {
        self.session = session
        self.showRuby = showRuby
        self.playbackProgress = playbackProgress
        self.onSelectMarker = onSelectMarker
    }

    public var body: some View {
        let fluency = Int(session.fluencyScore.rounded())
        let mpm = Int(session.moraePerMinute.rounded())
        let isIdealPace = (260...345).contains(mpm)

        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: KataruSpacing.xs) {
                    KataruMetricPill(
                        label: "流暢度",
                        valueText: "\(fluency)点",
                        tone: fluency >= 85 ? .evergreen : (fluency >= 70 ? .indigo : .ochre),
                        compact: true
                    )
                    KataruMetricPill(
                        label: "話速",
                        valueText: "\(mpm)モーラ/分",
                        tone: isIdealPace ? .indigo : .ochre,
                        compact: true
                    )
                    KataruMetricPill(
                        label: "残存専門語",
                        valueText: "\(session.detectedJargonCount)個",
                        tone: session.detectedJargonCount == 0 ? .evergreen : .vermilion,
                        compact: true
                    )
                }
            }

            WashiAcousticWaveformCanvas(
                samples: session.normalizedWaveformSamples,
                hesitationMarkers: session.hesitationMarkers,
                durationSeconds: session.durationSeconds,
                playbackProgress: playbackProgress
            )

            if !session.hesitationMarkers.isEmpty {
                hesitationMarkersStrip
            }

            if !session.transcript.isEmpty {
                transcriptDisclosureSection
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private var hesitationMarkersStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(session.hesitationMarkers) { marker in
                    Button {
                        onSelectMarker?(marker)
                    } label: {
                        HStack(spacing: 5) {
                            Text(JapaneseFormatters.timerString(seconds: Int(marker.secondOffset.rounded())))
                                .font(KataruTypography.monoMetric(size: 11))
                                .foregroundStyle(palette.ochre)
                            Text(marker.reasonLabel)
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(palette.inkPrimary)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(
                            Capsule(style: .continuous)
                                .fill(palette.ochreSoft)
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(palette.ochre.opacity(0.35), lineWidth: 0.9)
                                )
                        )
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }
            }
        }
    }

    private var transcriptDisclosureSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                withAnimation(KataruMotion.gentleEase) {
                    showTranscript.toggle()
                }
            } label: {
                HStack {
                    Label(showTranscript ? "口述の文字起こしを閉じる" : "口述の文字起こしを見る", systemImage: "text.quote")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.indigo)
                    Spacer()
                    Image(systemName: showTranscript ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11))
                        .foregroundStyle(palette.inkTertiary)
                }
            }
            .buttonStyle(.plain)

            if showTranscript {
                RubyJapaneseTextView(
                    session.transcript,
                    showRuby: showRuby,
                    fontSize: 13.5,
                    baseWeight: .regular,
                    textColor: palette.inkSecondary,
                    lineSpacing: 6
                )
                .padding(KataruSpacing.xs)
                .sunkenWell(cornerRadius: KataruRadius.micro, padding: KataruSpacing.xs)
            }
        }
    }
}
