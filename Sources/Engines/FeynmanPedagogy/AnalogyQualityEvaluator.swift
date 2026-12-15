import Foundation

/// 【职责说明】：比喻实验室（Analogy Lab）单张比喻卡的三维质量评估详细结果。
/// 【设计模式】：值对象 (Evaluation Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct AnalogyEvaluationResult: Hashable, Sendable {
    public let resonanceScore: Double
    public let sourceEverydaynessScore: Double
    public let causalMappingScore: Double
    public let breakingBoundaryScore: Double
    public let strengthLabel: String
    public let coachingFeedback: String
    public let evaluatedCard: AnalogyCard

    /// 构建单张比喻卡的三维质量评分详细报告。
    ///
    /// 【业务意图】：将综合共鸣度与源域日常度、因果映射度、失效边界分项得分及指导反馈封装输出。
    /// 【边界条件】：所有分数值自动钳制在 `[0.0, 1.0]` 闭区间，防止越界。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        resonanceScore: Double,
        sourceEverydaynessScore: Double,
        causalMappingScore: Double,
        breakingBoundaryScore: Double,
        strengthLabel: String,
        coachingFeedback: String,
        evaluatedCard: AnalogyCard
    ) {
        self.resonanceScore = min(1.0, max(0.0, resonanceScore))
        self.sourceEverydaynessScore = min(1.0, max(0.0, sourceEverydaynessScore))
        self.causalMappingScore = min(1.0, max(0.0, causalMappingScore))
        self.breakingBoundaryScore = min(1.0, max(0.0, breakingBoundaryScore))
        self.strengthLabel = strengthLabel
        self.coachingFeedback = coachingFeedback
        self.evaluatedCard = evaluatedCard
    }
}

/// 【职责说明】：评估学习者构建的跨学科比喻卡质量（源域日常度、因果映射契合度、比喻失效边界清晰度）。
/// 【设计模式】：无状态评分策略引擎 (Stateless Evaluator Strategy)。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)与并发安全契约(`Sendable`)。
public final class AnalogyQualityEvaluator: Sendable {

    private let textAnalyzer: IJapaneseTextAnalyzer
    private let scanner: CausalAndBoundaryScanner
    private let registry: DisciplineLexiconRegistry

    /// 具体で誰でも映像化しやすい日常・物理・生活領域の源ドメイン語彙。
    private static let concreteEverydayAnchors: [String] = [
        "台所", "料理", "冷蔵庫", "鍋", "水", "バケツ", "ホース", "ダム", "川", "風船",
        "交通", "信号", "交差点", "高速道路", "渋滞", "電車", "自転車", "車", "ブレーキ", "アクセル",
        "郵便", "手紙", "宅配", "荷物", "倉庫", "棚", "引き出し", "鍵", "合鍵", "扉",
        "銀行", "ATM", "財布", "貯金", "割り勘", "レジ", "店", "予約", "整理券", "看板",
        "学校", "テスト", "ノート", "図書館", "地図", "時計", "タイマー", "鏡", "カメラ", "電話",
        "スポーツ", "リレー", "バトン", "綱引き", "ブランコ", "シーソー", "サイコロ", "コイン", "傘", "電池",
        "病院", "警備", "受付", "案内", "工場", "ベルトコンベア", "掃除", "洗濯", "ゴミ", "階段"
    ]

    /// 構造的・因果的マッピングを示す日本語関係語。
    private static let structuralMappingSignals: [String] = [
        "にあたる", "に当たる", "の役割", "と同じように", "に対応", "のように", "にあたるのが",
        "なぜなら", "そのため", "によって", "結果", "防ぐ", "防げる", "止める", "増える", "減る",
        "詰まる", "溢れる", "伝わる", "守る", "引き起こす", "仕組み", "つまり", "置き換えると"
    ]

    /// 比喩と現実の乖離・限界を明示する指標語。
    private static let boundaryDivergenceSignals: [String] = [
        "ただし", "実際", "現実", "違う", "異なる", "違い", "限界", "成り立たない", "成立しない",
        "通用しない", "あくまで", "厳密には", "わけではない", "ではない", "起きない", "壊れる",
        "例外", "注意", "一方", "逆", "過信", "ズレ", "無理"
    ]

    /// 使用指定日语分析器、因果扫描器与词典初始化比喻质量评估引擎。
    ///
    /// 【业务意图】：通过依赖注入支持离线词典扩展及可重复的自动化评估单测。
    /// 【边界条件】：默认参数均为不可变 `Sendable` 实例。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        textAnalyzer: IJapaneseTextAnalyzer = JapaneseTextAnalyzer(),
        scanner: CausalAndBoundaryScanner = CausalAndBoundaryScanner(),
        registry: DisciplineLexiconRegistry = .shared
    ) {
        self.textAnalyzer = textAnalyzer
        self.scanner = scanner
        self.registry = registry
    }

    /// 评估比喻卡在目标概念上的三维质量并返回带有更新后 `resonanceScore` 的诊断结果。
    ///
    /// 【业务意图】：引导学习者跳出“外观相似的浅层比喻”，建立“源域事物极日常 + 因果结构同构 + 明确说出比喻失效边界”的高质量费曼类比。
    /// 【边界条件】：
    /// 1. 若源域直接照抄原概念标题或塞满学科术语（同义循环），日常度强制压低；
    /// 2. 若未填写失效边界（`breakingBoundary`），整体共鸣分上限受阻（难以超过 0.72）；
    /// 3. 全量输出地道自然日语。
    /// 【副作用说明】：返回更新了 `resonanceScore` 的新 `AnalogyCard` 值副本，无外部副作用。
    public func evaluate(card: AnalogyCard, for concept: ConceptUnit) -> AnalogyEvaluationResult {
        let sourceClean = JapaneseScriptClassifier.normalizeTextForAnalysis(
            card.sourceDomainThing.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        let mappingClean = JapaneseScriptClassifier.normalizeTextForAnalysis(
            card.mappingExplanation.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        let boundaryClean = JapaneseScriptClassifier.normalizeTextForAnalysis(
            card.breakingBoundary.trimmingCharacters(in: .whitespacesAndNewlines)
        )

        // 1. 源域の日常度評価（わかりやすい・専門語を含まない・同語反復でない）
        let sourceScore = evaluateSourceEverydayness(sourceClean, concept: concept)

        // 2. 因果・構造マッピングの一致度評価
        let mappingScore = evaluateCausalMapping(mappingClean, source: sourceClean, concept: concept)

        // 3. 比喩が成り立たなくなる限界境界の明確さ評価
        let boundaryScore = evaluateBreakingBoundary(boundaryClean)

        // 総合共鳴スコア合成（構造一致 45% + 日常度 30% + 限界明示 25%）
        var resonance = sourceScore * 0.30 + mappingScore * 0.45 + boundaryScore * 0.25

        // どれか1軸が完全に空・機能不全の場合の天井キャップ
        if sourceClean.isEmpty || mappingClean.isEmpty {
            resonance = min(resonance, 0.28)
        } else if boundaryScore < 0.30 {
            // 比喩の限界が書かれていないと高評価になりすぎないよう制御
            resonance = min(resonance, 0.72)
        }

        let roundedResonance = (min(1.0, max(0.0, resonance)) * 100.0).rounded() / 100.0

        let strengthLabel: String
        if roundedResonance >= 0.80 {
            strengthLabel = "熟達アナロジー"
        } else if roundedResonance >= 0.60 {
            strengthLabel = "因果共鳴あり"
        } else if roundedResonance >= 0.35 {
            strengthLabel = "構造を補強中"
        } else {
            strengthLabel = "下書き・要具体化"
        }

        let feedback = buildCoachingFeedback(
            resonance: roundedResonance,
            sourceScore: sourceScore,
            mappingScore: mappingScore,
            boundaryScore: boundaryScore,
            card: card,
            concept: concept
        )

        var updatedCard = card
        updatedCard.resonanceScore = roundedResonance

        return AnalogyEvaluationResult(
            resonanceScore: roundedResonance,
            sourceEverydaynessScore: sourceScore,
            causalMappingScore: mappingScore,
            breakingBoundaryScore: boundaryScore,
            strengthLabel: strengthLabel,
            coachingFeedback: feedback,
            evaluatedCard: updatedCard
        )
    }

    /// 概念に対応する参考用の比喩カード出発テンプレートを生成する（白紙で行き詰まった際の補助）。
    ///
    /// 【业务意图】：当学习者面对空白比喻卡无从下手时，优先从学科词典提取对应日常类比与失效边界生成起步模板。
    /// 【边界条件】：若词典未命中该概念标题，则回退至对应学科诊断画像中的通用日常类比模板，保证非空输出。
    /// 【副作用说明】：纯计算无副作用（返回 `resonanceScore == 0.0` 的待完善草稿卡）。
    public func suggestStarterAnalogy(for concept: ConceptUnit) -> AnalogyCard {
        if let entry = registry.lookup(termOrAlias: concept.title, discipline: concept.discipline)
            ?? registry.searchEntries(matching: concept.title, discipline: concept.discipline).first {
            return AnalogyCard(
                sourceDomainThing: "日常の身近な例",
                mappingExplanation: entry.everydayAnalogyHint + " つまり、\(entry.coreCausalMechanism)",
                breakingBoundary: entry.boundaryWarningHint,
                resonanceScore: 0.0
            )
        }
        let profile = DisciplineDiagnosticProfile.profile(for: concept.discipline)
        return AnalogyCard(
            sourceDomainThing: profile.fallbackEverydayAnalogies.first ?? "身近な道具や街の仕組み",
            mappingExplanation: "「\(concept.title)」の部品や働きを、身近なモノの役割に当てはめて「なぜ防げるか・動くか」を書きます。",
            breakingBoundary: "ただし、現実の概念では\(profile.boundaryConditionHints.first ?? "前提が崩れる極限状態")になると例え通りには動かなくなります。",
            resonanceScore: 0.0
        )
    }

    // MARK: - 各軸のアルゴリズム評価

    private func evaluateSourceEverydayness(_ source: String, concept: ConceptUnit) -> Double {
        let hist = JapaneseScriptClassifier.analyzeHistogram(in: source)
        guard hist.contentCharacters >= 2 else { return 0.0 }

        // 原概念タイトルと同義反復・循環定義になっている場合は大きく減点
        let titleClean = concept.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !titleClean.isEmpty && (source == titleClean || source.contains(titleClean)) {
            return 0.15
        }

        let jargons = textAnalyzer.detectJargonTerms(in: source, discipline: concept.discipline)
        if !jargons.isEmpty {
            // 例えの側にも専門用語を使ってしまうと「専門語を専門語で説明する」失敗になる
            return max(0.20, 0.55 - Double(jargons.count) * 0.18)
        }

        var score = 0.52

        // 具体的日常語アンカーの命中ボーナス
        let anchorHits = Self.concreteEverydayAnchors.filter { source.contains($0) }.count
        if anchorHits >= 1 {
            score += min(0.32, Double(anchorHits) * 0.22)
        }

        // 漢字率が低〜中庸（0.05〜0.38）で小学生・高校生にもイメージしやすい
        if hist.kanjiRatio <= 0.38 {
            score += 0.16
        } else {
            score -= min(0.25, (hist.kanjiRatio - 0.38) * 0.8)
        }

        if hist.contentCharacters < 4 {
            score *= 0.78
        }

        return min(1.0, max(0.0, score))
    }

    private func evaluateCausalMapping(_ mapping: String, source: String, concept: ConceptUnit) -> Double {
        let hist = JapaneseScriptClassifier.analyzeHistogram(in: mapping)
        guard hist.contentCharacters >= 10 else { return 0.08 }

        let scan = scanner.scan(text: mapping)
        let profile = DisciplineDiagnosticProfile.profile(for: concept.discipline)

        var score = 0.20

        // 1. 構造対応・因果ブリッジ語の評価（「〜に当たる」「〜の役割」「なぜなら〜」）
        let mappingSignalHits = Self.structuralMappingSignals.filter { mapping.contains($0) }.count
        score += min(0.32, Double(mappingSignalHits) * 0.11)

        // 2. CausalAndBoundaryScanner による因果連結と学科動作動詞
        let causalOrMech = scan.causalConnectorCount + scan.mechanismBridgeCount
        if causalOrMech >= 1 {
            score += min(0.20, Double(causalOrMech) * 0.12)
        }
        let actionHits = profile.mechanismActionVerbs.filter { mapping.contains($0) }.count
        score += min(0.12, Double(actionHits) * 0.06)

        // 3. 源域と元概念・チェックポイント双方への接続度
        if !source.isEmpty && source.count >= 2 {
            // 源域キーワードの一部でも説明内に登場して対応づけられているか
            let sourceChars = source.components(separatedBy: CharacterSet(charactersIn: "の・でのと ")).filter { $0.count >= 2 }
            if mapping.contains(source) || sourceChars.contains(where: { mapping.contains($0) }) {
                score += 0.08
            }
        }

        // チェックポイントまたは中核命題のキーワードが平易語で反映されているか
        if !concept.checkpoints.isEmpty {
            var cpMatched = 0
            for cp in concept.checkpoints {
                let anyHit = cp.expectedKeywords.contains { kw in
                    registry.plainEquivalents(for: kw, discipline: concept.discipline)
                        .contains { mapping.contains($0) }
                }
                if anyHit { cpMatched += 1 }
            }
            let ratio = Double(cpMatched) / Double(concept.checkpoints.count)
            score += ratio * 0.16
        } else if let entry = registry.lookup(termOrAlias: concept.title, discipline: concept.discipline) {
            let anchors = entry.coreCausalMechanism.components(separatedBy: CharacterSet(charactersIn: "、。「」")).filter { $0.count >= 3 }
            if anchors.contains(where: { mapping.contains(String($0.prefix(3))) }) {
                score += 0.12
            }
        }

        // 未説明の専門語だらけのマッピングは減点
        let jargons = textAnalyzer.detectJargonTerms(in: mapping, discipline: concept.discipline)
        if jargons.count >= 2 {
            score -= min(0.24, Double(jargons.count - 1) * 0.12)
        }

        return min(1.0, max(0.0, score))
    }

    private func evaluateBreakingBoundary(_ boundary: String) -> Double {
        let hist = JapaneseScriptClassifier.analyzeHistogram(in: boundary)
        guard hist.contentCharacters >= 8 else { return 0.0 }

        let lower = boundary.lowercased()
        let placeholders = ["なし", "特になし", "わからない", "不明", "テスト", "test"]
        if placeholders.contains(lower) {
            return 0.05
        }

        let scan = scanner.scan(text: boundary)
        let explicitMarkers = Self.boundaryDivergenceSignals.filter { boundary.contains($0) }.count

        var score = 0.25
        score += min(0.40, Double(explicitMarkers) * 0.20)

        if scan.boundaryMarkerCount > 0 || scan.extremeCollapseMarkerCount > 0 {
            score += 0.25
        }
        if hist.contentCharacters >= 22 {
            score += 0.10
        }

        return min(1.0, max(0.0, score))
    }

    private func buildCoachingFeedback(
        resonance: Double,
        sourceScore: Double,
        mappingScore: Double,
        boundaryScore: Double,
        card: AnalogyCard,
        concept: ConceptUnit
    ) -> String {
        if card.sourceDomainThing.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
            card.mappingExplanation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "まずは「身近な例（たとえ先）」と「何が何の役割に当たるか」の2つを埋めて、共鳴テストを走らせましょう。"
        }

        var weakestAxis = "boundary"
        var minVal = boundaryScore
        if sourceScore < minVal {
            minVal = sourceScore
            weakestAxis = "source"
        }
        if mappingScore < minVal {
            minVal = mappingScore
            weakestAxis = "mapping"
        }

        if resonance >= 0.80 {
            return "非常に完成度の高い比喩です。日常の例えが鮮やかで、仕組みの対応関係と「比喩が通用しなくなる限界」まで正確に切り分けられています。"
        }

        switch weakestAxis {
        case "source":
            return "たとえ先の「\(card.sourceDomainThing)」にまだ硬い専門語が残っているか、少し抽象的です。台所・電車・銀行窓口など小学5年生が頭の中で絵にできるモノへ置き換えると共鳴度が一気に上がります。"
        case "mapping":
            return "たとえ先は良い選び方ですが、「見た目が似ている」だけでなく「Aが起きるとBが防げる／詰まる」という因果の対応関係を「〜に当たるのが〜で、そのため〜」と繋ぐと説得力が倍増します。"
        default:
            let profile = DisciplineDiagnosticProfile.profile(for: concept.discipline)
            let hint = profile.boundaryConditionHints.first ?? "極端な量や前提条件が崩れたときの限界"
            return "比喩の対応はよく書けています！最後に「ただし現実の『\(concept.title)』では、\(hint)の点でこの例えとは違う動きになる」と比喩の壊れる境界線を1文添えると完璧です。"
        }
    }
}
