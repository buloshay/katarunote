import SwiftUI

/// 【职责说明】：60秒口述演练中央大号等宽倒计时与 4 段节拍色弧节拍器圆环组件。
/// 【设计模式】：声学节拍可视化仪表组件 (Metronome Arc Ring)。
/// 【设计原则】：遵循单一职责原则(SRP)与等宽数字零像素抖动红线（`.monospacedDigit()`）。
public struct OralCountdownMetronomeRing: View {
    @Environment(\.kataruPalette) private var palette
    private let snapshot: ElevatorPitchSnapshot
    private let isRecording: Bool
    private let liveAmplitude: Double
    private let availability: SpeechEngineAvailability

    /// 初始化 60 秒电梯讲演节拍器计时环。
    ///
    /// 【业务意图】：将 60 秒口述倒计时与“痛点—因果—比喻—边界”4 段色带统一呈现于中央焦点区。
    /// 【边界条件】：超时状态下进度环维持满环并切换朱印收束警示色；静音状态不显示振幅晕圈。
    /// 【副作用说明】：纯视图绘制，随 `snapshot` 状态做弹簧动画过渡。
    public init(
        snapshot: ElevatorPitchSnapshot,
        isRecording: Bool,
        liveAmplitude: Double,
        availability: SpeechEngineAvailability
    ) {
        self.snapshot = snapshot
        self.isRecording = isRecording
        self.liveAmplitude = min(1.0, max(0.0, liveAmplitude))
        self.availability = availability
    }

    public var body: some View {
        let elapsedInt = Int(snapshot.elapsedSeconds.rounded(.down))
        let remainingInt = max(0, 60 - elapsedInt)
        let activeBeatColor = color(for: snapshot.currentBeat)
        let ringSize: CGFloat = 196

        VStack(spacing: KataruSpacing.sm) {
            ZStack {
                if isRecording {
                    Circle()
                        .fill(activeBeatColor.opacity(0.08 + liveAmplitude * 0.14))
                        .frame(width: ringSize + CGFloat(liveAmplitude * 24), height: ringSize + CGFloat(liveAmplitude * 24))
                        .animation(.easeOut(duration: 0.12), value: liveAmplitude)
                }

                Circle()
                    .fill(palette.surface)
                    .frame(width: ringSize, height: ringSize)
                    .shadow(color: palette.shadowColor.opacity(0.75), radius: 12, x: 0, y: 4)

                // 四段固定底轨刻度弧（0-12s / 12-36s / 36-50s / 50-60s）
                ForEach(ElevatorPitchBeat.allCases) { beat in
                    let startF = beat.startSecond / 60.0 + 0.008
                    let endF = beat.endSecond / 60.0 - 0.008
                    let beatColor = color(for: beat)
                    let state = snapshot.beatStates.first { $0.beat == beat }
                    let fillEnd = startF + (endF - startF) * (state?.progress ?? 0.0)

                    Circle()
                        .trim(from: startF, to: endF)
                        .stroke(beatColor.opacity(palette.isDark ? 0.22 : 0.16), style: StrokeStyle(lineWidth: 10, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: ringSize - 16, height: ringSize - 16)

                    if let state, state.progress > 0.001 {
                        Circle()
                            .trim(from: startF, to: fillEnd)
                            .stroke(beatColor, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .frame(width: ringSize - 16, height: ringSize - 16)
                            .animation(.linear(duration: 0.08), value: fillEnd)
                    }
                }

                VStack(spacing: 4) {
                    Text(snapshot.isOvertime ? "超過タイム" : snapshot.currentBeat.japaneseTitle)
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(snapshot.isOvertime ? palette.vermilion : activeBeatColor)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3)
                        .background(
                            Capsule(style: .continuous)
                                .fill((snapshot.isOvertime ? palette.vermilion : activeBeatColor).opacity(0.14))
                        )

                    Text(JapaneseFormatters.timerString(seconds: elapsedInt))
                        .font(KataruTypography.monoTimer(size: 40))
                        .foregroundStyle(palette.inkPrimary)
                        .contentTransition(.numericText())

                    Text(snapshot.isOvertime
                         ? "予定より +\(elapsedInt - 60)秒"
                         : "残り \(JapaneseFormatters.timerString(seconds: remainingInt))")
                        .font(KataruTypography.monoMetric(size: 12))
                        .foregroundStyle(snapshot.isBeatTransitionImminent ? palette.ochre : palette.inkSecondary)
                }
            }
            .frame(width: ringSize + 24, height: ringSize + 24)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("経過時間 \(elapsedInt)秒、現在のステップ \(snapshot.currentBeat.japaneseTitle)")

            availabilityStatusPill
        }
    }

    private var availabilityStatusPill: some View {
        let (label, icon, tone): (String, String, Color) = {
            switch availability {
            case .hardwareReady:
                return ("マイク＋日本語音声認識 準備完了", "mic.fill", palette.evergreen)
            case .simulatorAcousticFallback:
                return ("音響リアルタイム解析待機中（マイク・波形モニター）", "waveform.badge.mic", palette.indigo)
            case .permissionDenied:
                return ("マイク未許可のためテキスト／模擬波形解析で動作中", "mic.slash.fill", palette.ochre)
            }
        }()

        return HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 10.5, weight: .semibold))
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .foregroundStyle(tone)
        .padding(.horizontal, 10)
        .padding(.vertical, 4.5)
        .background(
            Capsule(style: .continuous)
                .fill(tone.opacity(palette.isDark ? 0.18 : 0.10))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(tone.opacity(0.30), lineWidth: 0.8)
                )
        )
    }

    private func color(for beat: ElevatorPitchBeat) -> Color {
        switch beat {
        case .coreInquiry: return palette.indigo
        case .mechanismAndCausality: return palette.evergreen
        case .everydayAnalogy: return palette.ochre
        case .exceptionAndBoundary: return palette.vermilion
        }
    }
}

/// 【职责说明】：4 段电梯讲演节拍进度轨道与概念定制实时提词焦点卡片。
/// 【设计模式】：状态机进度视图 (Beat Track View)。
/// 【设计原则】：遵循单一职责原则(SRP)与和纸/墨黑语义分层原则。
public struct ElevatorPitchBeatTrackView: View {
    @Environment(\.kataruPalette) private var palette
    private let snapshot: ElevatorPitchSnapshot
    private let concept: ConceptUnit?
    private let isBlankSheetMode: Bool
    private let showRuby: Bool

    /// 初始化 4 段节拍进度轨道与定制提词卡。
    ///
    /// 【业务意图】：动态映射 `ElevatorPitchPacingEngine` 四段窗口进度及当前概念专有线索。
    /// 【边界条件】：在「白紙モード」下折叠提示关键词，保持纯粹脱稿挑战；开启辅助时揭示提词与关键词。
    /// 【副作用说明】：纯视图渲染。
    public init(
        snapshot: ElevatorPitchSnapshot,
        concept: ConceptUnit?,
        isBlankSheetMode: Bool,
        showRuby: Bool = true
    ) {
        self.snapshot = snapshot
        self.concept = concept
        self.isBlankSheetMode = isBlankSheetMode
        self.showRuby = showRuby
    }

    public var body: some View {
        let activeColor = color(for: snapshot.currentBeat)

        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            // 4段比例进度条（12s / 24s / 14s / 10s）
            HStack(spacing: 4) {
                ForEach(snapshot.beatStates) { state in
                    let beatColor = color(for: state.beat)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 3) {
                            Text(state.beat.japaneseTitle)
                                .font(.system(size: 10.5, weight: state.isCurrent ? .bold : .medium))
                                .foregroundStyle(state.isCurrent ? beatColor : (state.isCompleted ? palette.inkPrimary : palette.inkTertiary))
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            if state.rhetoricalSignalDetected {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 9))
                                    .foregroundStyle(palette.evergreen)
                            }
                        }

                        GeometryReader { proxy in
                            ZStack(alignment: .leading) {
                                Capsule(style: .continuous)
                                    .fill(palette.sunken)
                                Capsule(style: .continuous)
                                    .fill(beatColor)
                                    .frame(width: max(state.progress > 0 ? 5 : 0, proxy.size.width * state.progress))
                            }
                        }
                        .frame(height: state.isCurrent ? 7 : 5)

                        Text(state.beat.timeWindowLabel)
                            .font(KataruTypography.monoMetric(size: 9.5))
                            .foregroundStyle(palette.inkTertiary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            // 当前实时定制提词卡
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: snapshot.currentBeat.symbolName)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(activeColor)
                    Text(snapshot.shortCueHeadline)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(snapshot.isBeatTransitionImminent ? palette.ochre : activeColor)
                    Spacer()
                }

                if isBlankSheetMode {
                    Text("白紙チャレンジ中：構成ガイドは非表示です。自分の言葉だけで今の時間帯（\(snapshot.currentBeat.japaneseTitle)）を語り切りましょう。")
                        .font(.system(size: 12.5))
                        .foregroundStyle(palette.inkSecondary)
                        .lineSpacing(4)
                } else {
                    RubyJapaneseTextView(
                        snapshot.personalizedPrompt,
                        showRuby: showRuby,
                        fontSize: 13.5,
                        baseWeight: .medium,
                        textColor: palette.inkPrimary,
                        lineSpacing: 5
                    )

                    let keywords = DisciplineScaffoldCatalog.pitchBeatCueKeywords(for: snapshot.currentBeat, concept: concept)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(keywords, id: \.self) { kw in
                                Text(kw)
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(activeColor)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(activeColor.opacity(palette.isDark ? 0.20 : 0.11)))
                            }
                        }
                    }
                }
            }
            .editorialCallout(accentColor: activeColor)
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.sm)
    }

    private func color(for beat: ElevatorPitchBeat) -> Color {
        switch beat {
        case .coreInquiry: return palette.indigo
        case .mechanismAndCausality: return palette.evergreen
        case .everydayAnalogy: return palette.ochre
        case .exceptionAndBoundary: return palette.vermilion
        }
    }
}

/// 【职责说明】：日语摩尔语速区间刻度仪表卡（高亮标注 280〜360 モーラ/分 黄金带，呈现实际语速指针与教练点评）。
/// 【设计模式】：定量指标可视化仪表 (Gauge Visualization Card)。
/// 【设计原则】：遵循单一职责原则(SRP)与等宽数字红线。
public struct MoraSpeechRateGaugeCard: View {
    @Environment(\.kataruPalette) private var palette
    private let report: SpeechRateAnalysisReport

    private let scaleMin: Double = 140.0
    private let scaleMax: Double = 480.0

    /// 初始化摩尔语速分析仪表卡。
    ///
    /// 【业务意图】：帮助用户把握「最清晰易懂的日语解说语速（280〜360 拍/分）」，既不结巴过慢也不过快赶读。
    /// 【边界条件】：极端语速自动钳位至量程端值不发生指针飞出边界。
    /// 【副作用说明】：纯视图渲染。
    public init(report: SpeechRateAnalysisReport) {
        self.report = report
    }

    public var body: some View {
        let mpm = Int(report.moraePerMinute.rounded())
        let bandColor = color(for: report.rateBand)
        let idealStartRatio = (SpeechRateBand.optimalLowerBound - scaleMin) / (scaleMax - scaleMin)
        let idealEndRatio = (SpeechRateBand.optimalUpperBound - scaleMin) / (scaleMax - scaleMin)
        let pointerRatio = min(1.0, max(0.0, (report.moraePerMinute - scaleMin) / (scaleMax - scaleMin)))

        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Label("日本語モーラ話速分析", systemImage: "speedometer")
                        .font(KataruTypography.sectionLabel())
                        .foregroundStyle(palette.inkSecondary)
                    Text(report.rateBand.japaneseTitle)
                        .font(KataruTypography.cardHeadline(scale: 0.94))
                        .foregroundStyle(bandColor)
                }

                Spacer()

                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("\(mpm)")
                        .font(KataruTypography.monoTimer(size: 28))
                        .foregroundStyle(bandColor)
                    Text("モーラ/分")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.inkSecondary)
                }
            }

            // 语速刻度带（理想 280〜360 モーラ/分 常磐绿高亮区）
            VStack(spacing: 5) {
                GeometryReader { proxy in
                    let w = max(40, proxy.size.width)
                    let idealX = w * idealStartRatio
                    let idealW = w * (idealEndRatio - idealStartRatio)
                    let markerX = min(w - 10, max(0, w * pointerRatio - 5))

                    ZStack(alignment: .leading) {
                        Capsule(style: .continuous)
                            .fill(palette.sunken)
                            .frame(height: 12)

                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(palette.evergreen.opacity(palette.isDark ? 0.34 : 0.24))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder(palette.evergreen.opacity(0.6), lineWidth: 1)
                            )
                            .frame(width: idealW, height: 14)
                            .offset(x: idealX)

                        // 实际话速指针菱形/圆标
                        Circle()
                            .fill(bandColor)
                            .frame(width: 16, height: 16)
                            .overlay(
                                Circle()
                                    .strokeBorder(palette.onAccentInk, lineWidth: 2)
                            )
                            .shadow(color: palette.shadowColor, radius: 3, x: 0, y: 1)
                            .offset(x: markerX)
                    }
                }
                .frame(height: 18)

                HStack {
                    Text("140 ゆっくり")
                    Spacer()
                    Text("280〜360 理想ゾーン")
                        .foregroundStyle(palette.evergreen)
                        .fontWeight(.bold)
                    Spacer()
                    Text("480 早口")
                }
                .font(KataruTypography.monoMetric(size: 10))
                .foregroundStyle(palette.inkTertiary)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: KataruSpacing.xs) {
                    KataruMetricPill(
                        label: "総音拍",
                        valueText: "\(report.moraCount)拍",
                        tone: .indigo,
                        compact: true
                    )
                    KataruMetricPill(
                        label: "口癖密度",
                        valueText: String(format: "%.1f回/100拍", report.fillerDensityPer100Morae),
                        tone: report.fillerOccurrences.isEmpty ? .evergreen : .ochre,
                        compact: true
                    )
                    KataruMetricPill(
                        label: "因果接続語",
                        valueText: "\(report.detectedCausalConnectors.count)個",
                        tone: report.detectedCausalConnectors.isEmpty ? .ochre : .evergreen,
                        compact: true
                    )
                    KataruMetricPill(
                        label: "残存専門語",
                        valueText: "\(report.detectedJargonCount)個",
                        tone: report.detectedJargonCount == 0 ? .evergreen : .crimson,
                        compact: true
                    )
                }
            }

            Text(report.coachingSummary)
                .font(.system(size: 12.5))
                .foregroundStyle(palette.inkSecondary)
                .lineSpacing(4.5)
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func color(for band: SpeechRateBand) -> Color {
        switch band {
        case .tooSlow: return palette.ochre
        case .deliberateSlow: return palette.indigo
        case .optimal: return palette.evergreen
        case .brisk: return palette.indigo
        case .rushed: return palette.vermilion
        }
    }
}

/// 【职责说明】：高亮标出口述文稿中的日语口癖（`えーと`・`あのー`・`まあ`）与残留专业术语的诊断卡片。
/// 【设计模式】：文本诊断高亮渲染视图。
/// 【设计原则】：遵循单一职责原则(SRP)与 UTF-16 安全范围着色规范。
public struct OralFillerAndJargonHighlightView: View {
    @Environment(\.kataruPalette) private var palette
    private let report: SpeechRateAnalysisReport

    /// 初始化口述转写口癖与术语高亮卡片。
    ///
    /// 【业务意图】：把“口癖でつなぎがちな場所”和“まだカタカナ・専門語のまま喋ってしまった箇所”直接可视化标出。
    /// 【边界条件】：基于 UTF-16 坐标稳健切片，越界偏移安全跳过，不发生 Range 崩溃。
    /// 【副作用说明】：纯视图渲染。
    public init(report: SpeechRateAnalysisReport) {
        self.report = report
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Label("口癖（フィラー）・専門語チェック", systemImage: "text.magnifyingglass")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                if report.fillerOccurrences.isEmpty && report.detectedJargonTerms.isEmpty {
                    Text("フィラーなし・明瞭")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.evergreen)
                }
            }

            if !report.transcript.isEmpty {
                Text(buildAnnotatedTranscript())
                    .font(KataruTypography.bodyJapanese(baseSize: 14))
                    .lineSpacing(6.5)
                    .padding(KataruSpacing.sm)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.xs)
            }

            if !report.fillerOccurrences.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("検出された口癖と置き換えヒント")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.ochre)

                    let uniqueHints = deduplicatedFillers(report.fillerOccurrences)
                    ForEach(uniqueHints, id: \.canonical) { item in
                        HStack(alignment: .top, spacing: 8) {
                            Text("「\(item.canonical)」×\(item.count)")
                                .font(KataruTypography.monoMetric(size: 11.5))
                                .foregroundStyle(palette.ochre)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(palette.ochreSoft))

                            Text(item.hint)
                                .font(.system(size: 12))
                                .foregroundStyle(palette.inkSecondary)
                                .lineSpacing(3.5)
                        }
                    }
                }
            }

            if !report.detectedJargonTerms.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    Text("口頭でそのまま出てしまった専門用語")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.crimson)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(report.detectedJargonTerms, id: \.self) { term in
                                Text(term)
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(palette.crimson)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(palette.crimsonSoft))
                            }
                        }
                    }
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }

    private func buildAnnotatedTranscript() -> AttributedString {
        var attr = AttributedString(report.transcript)
        attr.foregroundColor = palette.inkPrimary
        let text = report.transcript
        let utf16 = text.utf16

        for filler in report.fillerOccurrences {
            let start = filler.utf16Start
            let len = filler.utf16Length
            guard start >= 0, len > 0, start + len <= utf16.count else { continue }
            let low16 = utf16.index(utf16.startIndex, offsetBy: start)
            let up16 = utf16.index(low16, offsetBy: len)
            if let strLow = String.Index(low16, within: text),
               let strUp = String.Index(up16, within: text),
               let attrLow = AttributedString.Index(strLow, within: attr),
               let attrUp = AttributedString.Index(strUp, within: attr),
               attrLow < attrUp {
                attr[attrLow..<attrUp].foregroundColor = palette.ochre
                attr[attrLow..<attrUp].backgroundColor = palette.ochreSoft
                attr[attrLow..<attrUp].font = .system(size: 14, weight: .bold)
            }
        }

        for term in report.detectedJargonTerms where !term.isEmpty {
            var searchStart = text.startIndex
            while searchStart < text.endIndex,
                  let found = text.range(of: term, range: searchStart..<text.endIndex) {
                searchStart = found.upperBound
                if let attrLow = AttributedString.Index(found.lowerBound, within: attr),
                   let attrUp = AttributedString.Index(found.upperBound, within: attr),
                   attrLow < attrUp {
                    attr[attrLow..<attrUp].foregroundColor = palette.crimson
                    attr[attrLow..<attrUp].underlineStyle = Text.LineStyle(pattern: .solid, color: palette.crimson)
                }
            }
        }
        return attr
    }

    private func deduplicatedFillers(_ list: [DetectedFillerOccurrence]) -> [(canonical: String, count: Int, hint: String)] {
        var counts: [String: (count: Int, hint: String)] = [:]
        var order: [String] = []
        for item in list {
            if let existing = counts[item.canonicalForm] {
                counts[item.canonicalForm] = (existing.count + 1, existing.hint)
            } else {
                counts[item.canonicalForm] = (1, item.replacementHint)
                order.append(item.canonicalForm)
            }
        }
        return order.compactMap { key in
            guard let v = counts[key] else { return nil }
            return (key, v.count, v.hint)
        }
    }
}

/// 【职责说明】：展示 60 秒电梯讲演四段修辞覆盖评估清单（問い・仕組み・比喩・境界）的复盘卡。
/// 【设计模式】：结构覆盘清单卡片。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ElevatorPitchPostMortemCard: View {
    @Environment(\.kataruPalette) private var palette
    private let postMortem: ElevatorPitchPostMortem

    /// 初始化 4 段修辞结构覆盘卡片。
    ///
    /// 【业务意图】：直观回馈刚刚的 60 秒口述是否包含「核心痛点・因果机制・日常比喻・例外境界」四要素。
    /// 【边界条件】：缺少某节拍时以温和的日语补强提醒标示。
    /// 【副作用说明】：纯视图渲染。
    public init(postMortem: ElevatorPitchPostMortem) {
        self.postMortem = postMortem
    }

    public var body: some View {
        let score = Int(postMortem.structuralBalanceScore.rounded())

        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            HStack {
                Label("60秒4拍子 構成チェック", systemImage: "list.bullet.clipboard")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.indigo)
                Spacer()
                Text("構成バランス \(score)点")
                    .font(KataruTypography.monoMetric(size: 12))
                    .foregroundStyle(score >= 80 ? palette.evergreen : palette.indigo)
            }

            Text(postMortem.feedbackHeadline)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(palette.inkPrimary)
                .lineSpacing(4)

            VStack(spacing: 6) {
                ForEach(ElevatorPitchBeat.allCases) { beat in
                    let isCovered = postMortem.coveredBeats.contains(beat)
                    let note = postMortem.beatChecklistNotes[beat] ?? ""

                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: isCovered ? "checkmark.seal.fill" : "exclamationmark.circle")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(isCovered ? palette.evergreen : palette.ochre)
                            .padding(.top, 1)

                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text("\(beat.japaneseTitle)（\(beat.timeWindowLabel)）")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(palette.inkPrimary)
                                Spacer()
                            }
                            Text(note)
                                .font(.system(size: 11.5))
                                .foregroundStyle(palette.inkSecondary)
                                .lineSpacing(3)
                        }
                    }
                    .padding(8)
                    .background(
                        RoundedRectangle(cornerRadius: KataruRadius.micro, style: .continuous)
                            .fill(isCovered ? palette.evergreenSoft.opacity(0.6) : palette.ochreSoft.opacity(0.55))
                    )
                }
            }
        }
        .sumiCard(elevation: .standard, cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
    }
}

/// 【职责说明】：聚合历次 60 秒口述演练时间轴（嵌入 `OralHesitationTimelineCard` 及停顿反思反馈与 L3 达人授印）。
/// 【设计模式】：复合历史列表组件。
/// 【设计原则】：遵循单一职责原则(SRP)与复用 DesignSystem `OralHesitationTimelineCard` 原则。
public struct OralSessionHistoryTimelineView: View {
    @Environment(\.kataruPalette) private var palette
    private let concept: ConceptUnit
    private let showRuby: Bool
    @Bindable private var controller: OralStudioSessionController
    private let workspace: KataruWorkspaceViewModel

    /// 初始化历史口述训练时间轴列表视图。
    ///
    /// 【业务意图】：串联本次新建和历次历史 `OralSession`，允许点击任意 `OralHesitationMarker` 跳转波形游标与诊断语境。
    /// 【边界条件】：无口述记录时展现优雅水墨占位提示。
    /// 【副作用说明】：交互操作仅更新播放进度聚焦状态与轻微触觉反馈。
    public init(
        concept: ConceptUnit,
        showRuby: Bool,
        controller: OralStudioSessionController,
        workspace: KataruWorkspaceViewModel
    ) {
        self.concept = concept
        self.showRuby = showRuby
        self.controller = controller
        self.workspace = workspace
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KataruSpacing.sm) {
            if controller.didEarnL3SealThisSession {
                HStack(spacing: KataruSpacing.sm) {
                    MasteryStampView(mastery: .l3TransferMastery, style: .sealMedallion, showDescriptionHint: false)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("L3「自由自在」の達人印を獲得！")
                            .font(KataruTypography.cardHeadline())
                            .foregroundStyle(palette.vermilion)
                        Text("20秒以上の口述講義を流暢に語り切りました。FSRS記憶安定度にも最高倍率（×1.28）が反映されます。")
                            .font(.system(size: 12))
                            .foregroundStyle(palette.inkSecondary)
                            .lineSpacing(4)
                    }
                }
                .sumiCard(elevation: .accented(palette.vermilion), cornerRadius: KataruRadius.card, padding: KataruSpacing.md)
            }

            HStack {
                Label("これまでの口述講義タイムライン", systemImage: "clock.arrow.circlepath")
                    .font(KataruTypography.sectionLabel())
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                Text("\(concept.oralSessions.count)件")
                    .font(KataruTypography.monoMetric(size: 11.5))
                    .foregroundStyle(palette.indigo)
            }

            if concept.oralSessions.isEmpty {
                SumiEmptyStateIllustration(
                    kind: .oralStandby,
                    title: "まだ口述の記録がありません",
                    subtitle: "上の録音ボタンまたはテキスト解析シミュレーションを使って、最初の60秒講義を記録してみましょう。"
                )
            } else {
                ForEach(concept.oralSessions) { session in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(JapaneseFormatters.fullDateWithWeekday(session.recordedAt))
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(palette.inkSecondary)
                            Spacer()
                            Text("収録時間 \(JapaneseFormatters.timerString(seconds: Int(session.durationSeconds.rounded())))")
                                .font(KataruTypography.monoMetric(size: 11))
                                .foregroundStyle(palette.inkTertiary)
                        }

                        OralHesitationTimelineCard(
                            session: session,
                            showRuby: showRuby,
                            playbackProgress: controller.inspectedSessionId == session.id
                                ? controller.simulatedPlaybackProgress
                                : nil,
                            onSelectMarker: { marker in
                                controller.focusHesitationMarker(marker, in: session, workspace: workspace)
                            }
                        )

                        if controller.inspectedSessionId == session.id,
                           let focused = controller.focusedHesitationMarker {
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "waveform.path.ecg")
                                    .font(.system(size: 12))
                                    .foregroundStyle(palette.ochre)
                                    .padding(.top, 2)
                                Text("\(JapaneseFormatters.timerString(seconds: Int(focused.secondOffset.rounded())))付近で \(String(format: "%.1f", focused.durationSeconds))秒の「\(focused.reasonLabel)」が検出されました。この箇所の接続詞を決め打ちすると滑らかになります。")
                                    .font(.system(size: 12))
                                    .foregroundStyle(palette.inkPrimary)
                                    .lineSpacing(3.5)
                            }
                            .padding(KataruSpacing.xs)
                            .sunkenWell(cornerRadius: KataruRadius.well, padding: KataruSpacing.xs)
                        }
                    }
                }
            }
        }
    }
}
