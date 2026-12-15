import Foundation

/// 【职责说明】：构造「物理・統計直感」学科的全套高质量日语种子课程（ベイズ推定の逐次更新、中心極限定理と不偏分散、p値の誤解と第一種の過誤、エントロピー増大則の統計的直感）。
/// 【设计模式】：具体抽象工厂 (Concrete Seed Factory)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)，用直观思想实验取代纯公式推导，凸显数学极限反例。
public struct PhysicsStatisticsSeedPack: SeedPackProtocol {
    public let discipline: StudyDiscipline = .physicsStatistics
    private let ns: UInt32 = 500

    /// 初始化物理・統計直感学科种子包工厂。
    ///
    /// 【业务意图】：以无状态插件实例向 `SeedCatalogAssembler` 提供数理直觉课程构建能力。
    /// 【边界条件】：无外部状态依赖，线程安全。
    /// 【副作用说明】：无副作用。
    public init() {}

    /// 构建物理・統計直感学科的学习合集元数据。
    ///
    /// 【业务意图】：生成数理统计与热统计直觉合集元数据与标签路径。
    /// 【边界条件】：依赖确定性 UUID 与基准日偏移量。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public func buildDeck(referenceDate: Date) -> StudyDeck {
        StudyDeck(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 1, item: 1),
            title: "物理・統計 直感モデル工房",
            subtitle: "数式の変形に逃げず「なぜ直感と一致し、どの極限で壊れるか」を語る",
            discipline: .physicsStatistics,
            tags: [
                "#理学/統計直感",
                "#理学/統計直感/ベイズ・推測",
                "#理学/統計直感/熱統計力学",
                "#数理思考"
            ],
            coverSeed: 505,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -27),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
        )
    }

    /// 构建物理・統計直感学科的 4 个深度概念单元。
    ///
    /// 【业务意图】：输出贝叶斯更新、中心极限定理与无偏方差、p值误区与熵增统计直觉深度样本。
    /// 【边界条件】：绑定给定 `deckId`。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public func buildConcepts(deckId: UUID, referenceDate: Date) -> [ConceptUnit] {
        [
            buildBayesianUpdatingConcept(deckId: deckId, referenceDate: referenceDate),
            buildCentralLimitUnbiasedConcept(deckId: deckId, referenceDate: referenceDate),
            buildPValueMisconceptionConcept(deckId: deckId, referenceDate: referenceDate),
            buildEntropyStatisticalConcept(deckId: deckId, referenceDate: referenceDate)
        ]
    }

    /// 构建物理・統計直感学科的 12 节点无重叠概念图谱。
    ///
    /// 【业务意图】：将条件概率、自由度几何、伪阳性率及开放系负熵串联成严谨直觉模型图。
    /// 【边界条件】：索引安全校验防越界。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public func buildGraph(deckId: UUID, concepts: [ConceptUnit], referenceDate: Date) -> ConceptGraph {
        let bayesId = concepts.indices.contains(0) ? concepts[0].id : nil
        let cltId = concepts.indices.contains(1) ? concepts[1].id : nil
        let pvalId = concepts.indices.contains(2) ? concepts[2].id : nil
        let entId = concepts.indices.contains(3) ? concepts[3].id : nil

        let nBaseRate = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 2),
            conceptId: nil,
            title: "基準率無視の錯誤",
            subtitle: "希少事象は偽陽性が優位",
            positionX: 160.0,
            positionY: 115.0,
            masteryLevel: .l3TransferMastery,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "ベイズ推測"
        )
        let nBayes = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 1),
            conceptId: bayesId,
            title: "ベイズ推定と事前確率の更新",
            subtitle: "ベースレートと尤度比較",
            positionX: 470.0,
            positionY: 115.0,
            masteryLevel: .l3TransferMastery,
            hasBlindSpotWarning: false,
            gapCount: 0,
            isPinnedPosition: true,
            groupLabel: "ベイズ推測"
        )
        let nCromwell = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 11),
            conceptId: nil,
            title: "クロムウェル則（事前確率0の禁止）",
            subtitle: "確率0で証拠更新が停止",
            positionX: 780.0,
            positionY: 115.0,
            masteryLevel: .l3TransferMastery,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "ベイズ推測"
        )
        let nMultiple = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 6),
            conceptId: nil,
            title: "多重比較と p-hacking",
            subtitle: "20回の検定で偶然1回有意",
            positionX: 160.0,
            positionY: 310.0,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: true,
            gapCount: 1,
            groupLabel: "仮説検定"
        )
        let nPval = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 5),
            conceptId: pvalId,
            title: "p値の誤解と第一種の過誤",
            subtitle: "データ側の確率 vs 仮説側",
            positionX: 470.0,
            positionY: 310.0,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: true,
            gapCount: 3,
            groupLabel: "仮説検定"
        )
        let nStatSig = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 7),
            conceptId: nil,
            title: "統計的有意と効果量(実質差)",
            subtitle: "大標本で微小差も有意化",
            positionX: 780.0,
            positionY: 310.0,
            masteryLevel: .l0Unstarted,
            hasBlindSpotWarning: true,
            gapCount: 1,
            groupLabel: "仮説検定"
        )
        let nCauchy = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 4),
            conceptId: nil,
            title: "コーシー分布（分散無限大の反例）",
            subtitle: "平均が収束しない極端裾",
            positionX: 160.0,
            positionY: 505.0,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "推測統計"
        )
        let nCLT = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 3),
            conceptId: cltId,
            title: "中心極限定理と不偏分散",
            subtitle: "標本平均の収束と自由度",
            positionX: 470.0,
            positionY: 505.0,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 1,
            groupLabel: "推測統計"
        )
        let nPoincare = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 10),
            conceptId: nil,
            title: "孤立系の前提とポアンカレ再帰",
            subtitle: "外部仕事・少数粒子の揺らぎ",
            positionX: 1090.0,
            positionY: 195.0,
            masteryLevel: .l0Unstarted,
            hasBlindSpotWarning: false,
            gapCount: 1,
            groupLabel: "熱統計力学"
        )
        let nLifeOpen = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 12),
            conceptId: nil,
            title: "開放系としての生命と負のエントロピー",
            subtitle: "排熱により局所秩序を維持",
            positionX: 1390.0,
            positionY: 195.0,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: false,
            gapCount: 1,
            groupLabel: "熱統計力学"
        )
        let nEntropy = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 8),
            conceptId: entId,
            title: "エントロピー増大則の統計直感",
            subtitle: "状態数Wと多数派への偏り",
            positionX: 1090.0,
            positionY: 505.0,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: true,
            gapCount: 2,
            groupLabel: "熱統計力学"
        )
        let nMicrostate = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 9),
            conceptId: nil,
            title: "ボルツマンの原理 S = k ln W",
            subtitle: "同一マクロ状態の配置数",
            positionX: 1390.0,
            positionY: 505.0,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: false,
            gapCount: 1,
            groupLabel: "熱統計力学"
        )

        let nodes = [
            nBayes, nBaseRate, nCLT, nCauchy,
            nPval, nMultiple, nStatSig,
            nEntropy, nMicrostate, nPoincare,
            nCromwell, nLifeOpen
        ]

        let edges = [
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 1),
                sourceNodeId: nBayes.id,
                targetNodeId: nBaseRate.id,
                relationType: .causal,
                annotation: "事前確率が極端に小さいほど事前比率が事後確率を支配"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 2),
                sourceNodeId: nBayes.id,
                targetNodeId: nPval.id,
                relationType: .contrast,
                annotation: "P(仮説|データ)を求めるベイズ vs P(データ|仮説)の頻度論p値"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 3),
                sourceNodeId: nCLT.id,
                targetNodeId: nCauchy.id,
                relationType: .counterexample,
                annotation: "期待値・分散が存在しない裾の重い分布では法則が崩壊"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 4),
                sourceNodeId: nCLT.id,
                targetNodeId: nPval.id,
                relationType: .prerequisite,
                annotation: "標本の正規近似がt検定・z検定のp値計算を支える"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 5),
                sourceNodeId: nPval.id,
                targetNodeId: nMultiple.id,
                relationType: .causal,
                annotation: "検定を繰り返すほど第一種の過誤が幾何級数的に増大"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 6),
                sourceNodeId: nPval.id,
                targetNodeId: nStatSig.id,
                relationType: .counterexample,
                annotation: "標準誤差が1/√Nで縮小するため本質差ゼロでも有意になり得る"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 7),
                sourceNodeId: nMicrostate.id,
                targetNodeId: nEntropy.id,
                relationType: .component,
                annotation: "偏り状態より一様分布状態の組合せ数が天文学的に多い"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 8),
                sourceNodeId: nEntropy.id,
                targetNodeId: nPoincare.id,
                relationType: .counterexample,
                annotation: "ナノ系や開放系（生命）では局所的なエントロピー減少が可能"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 9),
                sourceNodeId: nCLT.id,
                targetNodeId: nEntropy.id,
                relationType: .analogy,
                annotation: "多数独立粒子の和は極端な偏りを消して平均的状態へ集中する"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 10),
                sourceNodeId: nBayes.id,
                targetNodeId: nCromwell.id,
                relationType: .counterexample,
                annotation: "事前確率0を置くと乗法更新が永遠に停止する極端境界"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 11),
                sourceNodeId: nEntropy.id,
                targetNodeId: nLifeOpen.id,
                relationType: .contrast,
                annotation: "閉じた箱の崩壊 vs 太陽光や食物を消費して秩序を作る生命"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 12),
                sourceNodeId: nBaseRate.id,
                targetNodeId: nMultiple.id,
                relationType: .causal,
                annotation: "事前確率が低い仮説群へ多重検定を掛けると偽陽性が論文を埋め尽くす"
            )
        ]

        return ConceptGraph(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 19, item: 1),
            deckId: deckId,
            title: "確率推測・極限定理・統計熱力学の直感連関図",
            layoutMode: .hierarchicalCausal,
            nodes: nodes,
            edges: edges,
            inkDrawingData: nil,
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
        )
    }

    // MARK: - 1. ベイズ推定における事前確率と更新（L3 / S5）

    private func buildBayesianUpdatingConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 1)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 101),
            title: "なぜ99%精度の検査で陽性が出ても「99%病気」にならないのか",
            causalQuestion: "1万人に1人の難病で感度・特異度が99%の検査を受けて陽性になったとき、本当に病気の確率がなぜ約1%に留まるのですか？",
            expectedKeywords: ["健康な人", "母数", "偽陽性", "事前確率", "面積"],
            isSatisfied: true
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 102),
            title: "条件をひっくり返す操作としてのベイズ更新",
            causalQuestion: "ベイズの定理の分子と分母を「確率の掛け算」ではなく「新しい世界への絞り込み」として説明できますか？",
            expectedKeywords: ["絞り込み", "比率", "全体", "前提", "更新"],
            isSatisfied: true
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 103),
            title: "事前確率0や1を設定するクロムウェル則違反の危険",
            causalQuestion: "「絶対あり得ない」と事前確率に 0 を設定すると、どんなに強力な新証拠が出てもベイズ更新が永遠に動かなくなるのはなぜですか？",
            expectedKeywords: ["掛け算", "ゼロ", "動かない", "クロムウェル"],
            isSatisfied: true
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 104),
            title: "ベイズの「逐次更新」が再検査で効く理由",
            causalQuestion: "同じ精度の検査でも「無症状の集団検診」より「すでに症状が出て医師が疑った後の精密検査」で的中率が劇的に上がるのはなぜですか？",
            expectedKeywords: ["事前確率", "有病率", "高まる", "土台", "陽性的中率"],
            isSatisfied: true
        )

        let modelAndDraft = """
        ### 「元の人数比」を忘れて「検査の精度」だけを見ると騙される理由
        ベイズ推定の本質は難しい数式ではなく、**「新しい証拠（検査結果など）を手に入れたあと、あり得る候補の箱を狭めて『生き残った比率』を計算し直すだけ」**という非常に自然な考え方です。

        #### ① なぜ「99%当たる検査で陽性」なのに99%病気ではないのか？
        1万人の街を想像してください。
        - **もともと病気の人（事前確率）**：1万人に1人だけ。
        - **もともと健康な人**：残りの9,999人。

        ここで「99%正しい検査」を全員に実施します。
        - 本物の患者1人は、99%の確率で正しく「陽性」になります（真陽性 ＝ **約1人**）。
        - 一方、健康な9,999人のうち1%は間違って「陽性」になってしまいます（偽陽性 ＝ **約100人**）。

        さあ、今あなたは「陽性チーム」の中に入りました。陽性になった箱の中を覗くと、**「本当の患者1人」と「健康なのに誤判定された人100人」の合計101人**が並んでいます。だからあなたが本当に病気である確率（事後確率）は99%ではなく、**1 ÷ 101 ≒ 約1%** に過ぎないのです！

        #### ② 昨日の事後確率が、今日の事前確率になる（逐次更新）
        もし別の日に2回目の検査を受け、もう一度陽性になったらどうなるでしょう？今度は「さっきの1%（101分の1）」を新しいスタートライン（事前確率）にして計算し直すため、2回目も間違える確率がグッと減り、一気に確率が50%近くまで跳ね上がります。これが「経験から賢くなるベイズ更新」です。

        #### ③ 境界条件：事前確率 0（クロムウェル則）の罠
        掛け算で確率を更新する仕組み上、最初に「これは絶対にあり得ない（確率 0%）」と決めつけてしまうと、あとから100万件の証拠を掛けても `0 × 証拠 = 0` のままで永遠に考えを改められません。完全な論理矛盾以外は極小でも 0.0001 などの余地を残すのが鉄則です。

        #### ④ 記述・データサイエンス面接での典型的な落とし穴
        1. **条件付き確率の逆転（検察官の誤謬）**：`P(陽性|病気)=0.99`（感度）と `P(病気|陽性)`（陽性的中率）を取り違え、基準率（有病率）を無視してしまう。
        2. **尤度比だけで事後確率を語るミス**：検査精度（尤度比）が同じでも、有病率1%の専門外来と有病率0.01%の一般健診では事後確率が100倍近く変わる。「前の比率（事前オッズ）× 当たりやすさ（尤度比）＝ 後の比率」の積の形を明示すること。
        """

        let oralTranscript = """
        ベイズ推定の核心は、新しい手がかりが出たときに「元の数の比」と「手がかりの当たりの強さ」を掛け合わせて考えをアップデートすることです。たとえば1万人に1人しかいない珍しい病気に対して、99%の精度を持つ検査を受け、陽性になったとします。直感では99%病気だと思いがちですが、ここが罠です。もともと健康な人が9,999人もいますから、その1%が誤判定されると約100人の健康な人が陽性になります。一方で本物の患者はたった1人です。つまり陽性グループ101人の中で本当の患者は1人しかいないので、実際の病気の確率は約1%に留まります。もう一つの大事なルールとして、最初の思い込みを完全に0%にすると掛け算で永遠に0から動けなくなる点にも気をつける必要があります。
        """

        let oralSession = OralSession(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 9, item: 101),
            conceptId: cid,
            recordedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5),
            durationSeconds: 53.2,
            transcript: oralTranscript,
            moraePerMinute: 315.0,
            normalizedWaveformSamples: SeedBuilderSupport.makeOralWaveform(seed: 501, hesitationSeconds: [27.5], duration: 53.2),
            hesitationMarkers: [
                OralHesitationMarker(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 8, item: 101),
                    secondOffset: 27.5,
                    durationSeconds: 0.7,
                    reasonLabel: "101人の分母計算"
                )
            ],
            detectedJargonCount: 0,
            fluencyScore: 96.0
        )

        let report = GapDiagnosticReport(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 5, item: 101),
            conceptId: cid,
            evaluatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5),
            audience: .highSchoolPeer,
            readability: ReadabilityMetrics(
                totalCharacters: 688,
                sentenceCount: 16,
                averageSentenceLength: 43.0,
                kanjiRatio: 0.30,
                katakanaTermCount: 4,
                compoundKangoCount: 2,
                causalConnectorCount: 6,
                analogyMarkerCount: 1,
                boundaryMarkerCount: 2,
                plainJapaneseScore: 92.5
            ),
            jargonSuggestions: [],
            gaps: [],
            satisfiedCheckpointIds: [cp1.id, cp2.id, cp3.id],
            recommendedMastery: .l3TransferMastery,
            clarityScore: 95.0,
            causalClosureScore: 96.0,
            boundaryCompletenessScore: 92.0,
            overallFeynmanScore: 94.3,
            summaryFeedback: "自然頻度（1万人中の人数）へ翻訳することで条件付き確率の直感を一気に解き明かし、逐次更新と事前確率ゼロの境界まで完璧に押さえています。"
        )

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "ベイズ推定における事前確率と更新",
            rubyTitle: "ベイズ推定《すいてい》における事前確率《じぜんかくりつ》と更新《こうしん》",
            discipline: .physicsStatistics,
            tags: ["#理学/統計直感/ベイズ・推測", "#条件付き確率", "#L3達人"],
            currentStage: .s5OralRetention,
            masteryLevel: .l3TransferMastery,
            targetAudience: .highSchoolPeer,
            coreThesis: "事前比率（ベースレート）と新たな観測の尤度を掛け合わせて可能性空間を絞り込むことで、主観的信念をデータに基づき逐次更新する。",
            markdownDraft: modelAndDraft,
            modelPlainDraft: modelAndDraft,
            boundaryCounterexample: "事前確率を厳密な 0 または 1 に設定すると、ベイズ更新の乗法的構造により事後確率がデータ量にかかわらず固定化される（クロムウェル則違反）。また現実の医療診断では「自覚症状があり受診した人」の事前確率（有病率）は一般健診集団よりはるかに高いため、同じ検査でも陽性的中率は大きく跳ね上がる。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 101),
                    documentTitle: "統計学が最強の学問である・ベイズ統計入門講義",
                    chapterLabel: "自然頻度表現によるベイズの定理の可視化",
                    pageNumber: 76,
                    highlightedText: "P(H|D) = P(D|H)P(H) / P(D)。人間の脳はパーセント表示の条件付き確率の反転に弱いが、10,000人の具体人数（自然頻度）へ翻訳すると、真陽性と偽陽性の面積比が即座に直感できる。",
                    userMarginNote: "数式を暗記させるのではなく「1万人のうち何人か」へ置き換えること自体が最大のフェインマン技術。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -17)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 102),
                    documentTitle: "統計的意思決定の理論 — クロムウェルの法則",
                    chapterLabel: "事前分布のサポートと連続ベイズ更新",
                    pageNumber: 92,
                    highlightedText: "Dennis Lindleyによるクロムウェル則（Cromwell's Rule）は、論理的に絶対真または絶対偽である命題を除き、事前確率に 0 や 1 を割り当ててはならないと警告する。さもなくばいかなる観測尤度も事後分布を変更できない。",
                    userMarginNote: "「絶対に間違いない」と思った瞬間に、データから学ぶ能力を失うという数理的教訓。",
                    accentCategory: .counterexample,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -12)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 103),
                    documentTitle: "Daniel Kahneman『ファスト＆スロー』",
                    chapterLabel: "第14章 基準率の無視（Base-rate neglect）",
                    pageNumber: 218,
                    highlightedText: "タクシーのひき逃げ事件において、青タクシー85%・緑タクシー15%という基準率情報があるにもかかわらず、証人の識別精度80%だけを与えられると多くの人は事後確率を41%ではなく80%近くに見積もってしまう。",
                    userMarginNote: "有名な「タクシー問題」——事前分布の割合（母数の偏り）を忘れる人間の認知バイアスそのもの。",
                    accentCategory: .contrast,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -9)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [
                DraftRevision(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 101),
                    versionNumber: 1,
                    content: "ベイズ推定は事前分布と尤度関数の積を周辺尤度で正規化して事後分布を導出する枠組みであり、逐次データ同化を可能にする。",
                    audience: .highSchoolPeer,
                    jargonCount: 5,
                    readabilityScore: 42.0,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -17)
                ),
                DraftRevision(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 102),
                    versionNumber: 2,
                    content: modelAndDraft,
                    audience: .highSchoolPeer,
                    jargonCount: 0,
                    readabilityScore: 92.5,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5)
                )
            ],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 101),
                    sourceDomainThing: "犯人候補の広大な地図から「目撃証言エリア」だけハサミで切り抜いて確率を100%へ正規化する作業",
                    mappingExplanation: "「元の地図上の面積（事前確率）」が広い地域ほど、同じ倍率の証言精度が重なっても面積の大きさが効いてくる。最後に残った紙片全体の中で自分のエリアが占める割合が事後確率。",
                    breakingBoundary: "地図の切り抜きは1回限りだが、現実のベイズフィルタやロボットの自己位置推定では連続した新しいセンサー観測で毎秒この切り抜きと拡大を繰り返す。",
                    resonanceScore: 0.91
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 102),
                    sourceDomainThing: "スポーツのスカウト評価を「練習試合1試合」で決めず、基礎成績（事前確率）に最新試合を掛け合わせて更新すること",
                    mappingExplanation: "普段打率1割の選手がたまたま1試合ホームランを打っても、基礎比率が重しになって即3割打者とは見なされない。しかし次の週も連続で打てば、前回の更新結果が新しい土台になり急上昇する。",
                    breakingBoundary: "人間の打率は調子やケガで時間変化（非定常過程）するため、ベイズ推定を実運用に使う際は古い記憶を少しずつ忘却させる重み付けが必要。",
                    resonanceScore: 0.89
                )
            ],
            oralSessions: [oralSession],
            lastReport: report,
            isPinned: true,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -17),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5)
        )
    }

    // MARK: - 2. 中心極限定理と不偏分散（L2 / S4）

    private func buildCentralLimitUnbiasedConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 2)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 201),
            title: "なぜサイコロ（一様分布）を足して平均すると釣鐘型になるのか",
            causalQuestion: "元のデータが少しも釣鐘型でないのに、たくさん足した平均の分布が綺麗な正規分布（釣鐘型）に集まる直感的理由はなぜですか？",
            expectedKeywords: ["打ち消し", "組み合わせ", "中央", "極端", "独立"],
            isSatisfied: true
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 202),
            title: "なぜ不偏分散は「n」ではなく「n−1」で割るのか",
            causalQuestion: "真の平均の代わりに「自分たちの標本平均」を使って散らばりを測ると、なぜ必ず過小評価され、1つ分引いて割る必要があるのですか？",
            expectedKeywords: ["過小評価", "重心", "自分たち", "自由度", "引き寄せる"],
            isSatisfied: true
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 203),
            title: "中心極限定理が成立しない極端分布（コーシー分布）",
            causalQuestion: "独立な同じ試行を何万回平均しても一向に一つの値に落ち着かない「中心極限定理の破綻例」とはどんな分布ですか？",
            expectedKeywords: ["分散が無限", "裾が重い", "コーシー", "外れ値", "べき乗"],
            isSatisfied: false
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 204),
            title: "不偏分散 s² は不偏でも「その平方根の標準偏差 s」が少し小さくなる理由",
            causalQuestion: "「期待値が真の分散に一致する不偏分散 s²」のルートを取った不偏標準偏差が、厳密には真の標準偏差 σ と完全一致しない数学的直感（凸不等式）は何ですか？",
            expectedKeywords: ["平方根", "上に凸", "イェンセン", "平均", "非線形"],
            isSatisfied: true
        )

        let draft = """
        ### なぜバラバラな現象でも「平均の集まり」は釣鐘型（正規分布）になるのか？
        サイコロを1回振るだけなら1〜6が全部同じ確率の平らな形です。ところがサイコロを10回振って平均を出すと、「全部1」や「全部6」という極端な組み合わせはたった1通りしかないのに、「合計が35前後（平均3.5付近）」になる組み合わせは何百万通りもあります。

        さらに、**独立に振れば「たまたま大きい目」と「たまたま小さい目」が互いに打ち消し合う**ため、元のサイコロや株価の形がどんなに歪んでいても、十分な数を足して平均をとると、真ん中が高く左右になだらかな釣鐘型（正規分布）へ勝手に整っていきます。

        #### なぜ不偏分散では n ではなく「n − 1」で割るのか？
        全体の「本当の平均」が分からないまま、**手元にある n 個のデータから計算した「仮の平均（標本平均）」**を使って散らばり具合を測るとします。実はどんなグループでも、**「自分たちの重心の真上」からの距離を測るのが一番小さくなる**という性質があります。
        つまり「仮の平均」は必ず手元のデータ群のど真ん中に寄ってしまい、本来の「真の平均」からのズレよりも散らばりを小さく（過小評価）見積もってしまいます。その「1個分の甘さ」を補正して公平な大きさに戻すために、n個ではなく **n − 1** で割るのです。
        """

        let modelDraft = """
        ### 「足し合わせの魔法」と「n − 1 割り算」の謎を言葉で解く
        #### ① 中心極限定理：なぜどんな形からも釣鐘型が生まれるのか？
        サイコロ1個なら1〜6の確率は平ら（一様分布）ですし、年収分布のように右に長く尾を引く形もあります。しかし、そこからランダムに n 個選んで平均をとる操作を繰り返すと、**「極端に大きい値ばかり連続で引く」組合せは極めて珍しく、「大きい値と小さい値が混ざって真ん中へ相殺する」組合せが圧倒的に多い**という数の力（対称性の回復）が働きます。その結果、n が大きくなるほど平均のばらつきは `1/√n` のスピードで狭まりながら美しい正規分布へ収束します。

        #### ② 不偏分散：なぜ `n` ではなく `n − 1` で割るのか？
        もし手元にデータがたった `n = 1` 個（たとえば1人の身長 170cm）しかない状態を考えてみてください。そのデータだけから作った「標本平均」は当然 170cm です。自分と自分の平均の差は `170 − 170 = 0`。もし `n = 1` で割ったら「人類の身長のばらつきはゼロです」というデタラメな結論が出ます。
        同じことが `n` 個でも起きます。**標本平均は、その n 個にとって「二乗誤差の合計を最小にする一番都合のいい中心」に自動的に座ってしまう**ため、母集団の真の平均からの本当の散らばりより常に少し小さく出ます。その縮んだ分の比率がちょうど `(n − 1) / n` なので、あらかじめ `n − 1` で割っておけば、長期的な期待値が真の分散とピタリと一致する（不偏性）のです。

        #### ③ 境界・反例：裾が重すぎる分布（コーシー分布）
        中心極限定理には「元の分布に有限の分散があること」という絶対条件があります。たとえば山の尾根からランダムな角度でレーザーを撃った先の着地点（コーシー分布）や、一部の極端なべき乗則分布では、**1回のとてつもない外れ値がそれまでの1万回の平均を一瞬で吹き飛ばしてしまう**ため、どれだけサンプルを増やしても正規分布へ収束しません。

        #### ④ 統計検定・口頭試問での典型的な落とし穴
        1. **「母集団自体が正規分布に近づく」という誤解**：サンプル数を増やしても個々の身長や所得の分布（ヒストグラムの形）は変わらない。正規分布へ近づくのはあくまで「何回も抜き出して計算した『標本平均』のバラつき」だけ。
        2. **「標準偏差（SD）」と「標準誤差（SE）」の混同**：データの散らばり幅そのものは `n` を増やしてもほぼ一定（SD）だが、平均値の推定ブレ幅（SE = SD/√n）だけが `1/√n` で縮んでいく。
        """

        let report = GapDiagnosticReport(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 5, item: 201),
            conceptId: cid,
            evaluatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -4),
            audience: .highSchoolPeer,
            readability: ReadabilityMetrics(
                totalCharacters: 504,
                sentenceCount: 10,
                averageSentenceLength: 50.4,
                kanjiRatio: 0.30,
                katakanaTermCount: 3,
                compoundKangoCount: 2,
                causalConnectorCount: 5,
                analogyMarkerCount: 1,
                boundaryMarkerCount: 0,
                plainJapaneseScore: 84.0
            ),
            jargonSuggestions: [],
            gaps: [
                DetectedGap(
                    category: .boundaryFragility,
                    severity: 2,
                    title: "有限分散・独立性という適用境界（コーシー分布等の反例）が未記載",
                    explanation: "サイコロの組み合わせと過小評価の理由が抜群に分かりやすいですが、「分散が無限の分布」や「互いに独立でない相関データ」で崩れる境界が抜けています。",
                    actionablePrompt: "中心極限定理が成り立たなくなる極端な分布や「n=1の極端思考実験」を追加しましょう。",
                    highlightedSnippet: "n − 1 で割るのです。"
                )
            ],
            satisfiedCheckpointIds: [cp1.id, cp2.id],
            recommendedMastery: .l2CausalClosure,
            clarityScore: 88.0,
            causalClosureScore: 89.0,
            boundaryCompletenessScore: 54.0,
            overallFeynmanScore: 80.4,
            summaryFeedback: "不偏分散の「標本平均は自分たちの重心の真上に寄るから散らばりが小さく出る」という本質説明が秀逸です。反例分布を添えれば L3 に到達します。"
        )

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "中心極限定理と不偏分散",
            rubyTitle: "中心極限定理《ちゅうしんきょくげんていり》と不偏分散《ふへんぶんさん》",
            discipline: .physicsStatistics,
            tags: ["#理学/統計直感/推測統計", "#正規分布", "#自由度"],
            currentStage: .s4SocraticRepair,
            masteryLevel: .l2CausalClosure,
            targetAudience: .highSchoolPeer,
            coreThesis: "独立試行の和における極端事象の相殺が正規収束を生み、標本平均の自己中心化による分散の過小評価を自由度 n−1 の除算が打ち消す。",
            markdownDraft: draft,
            modelPlainDraft: modelDraft,
            boundaryCounterexample: "分散が存在しない（無限大の）コーシー分布や α≦2 の安定分布（レヴィ分布など）に従う変数は、何万回標本平均をとっても分布の幅が 1/√n で縮まらず1サンプルと同じ広がりのままになる。また金融リターンやSNS拡散数のように強い相関・裾の重さがある場合も正規近似は危険な過小評価をもたらす。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 201),
                    documentTitle: "現代数理統計学の基礎",
                    chapterLabel: "第4章 標本分布と中心極限定理",
                    pageNumber: 98,
                    highlightedText: "平均 μ、有限分散 σ² を持つ同一分布に独立に従う確率変数列の標本平均は、n → ∞ のとき標準化すると標準正規分布 N(0, 1) に分布収束する。また未知の母平均を標本平均で代用すると自由度が1失われ、不偏分散は分母を n−1 とする。",
                    userMarginNote: "「自由度1を標本平均の推定に消費した」という幾何学的イメージ（n次元空間の(n−1)次元超平面への射影）。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -13)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 202),
                    documentTitle: "ブラック・スワンとファットテールの確率論",
                    chapterLabel: "有限分散仮定とコーシー分布の反例",
                    pageNumber: 214,
                    highlightedText: "期待値・分散が発散するコーシー分布に従う確率変数 X1,...,Xn の標本平均は、サンプル数 n をいかに増やしても単一の点に収束せず、常に元の1個のコーシー分布と全く同じ広がりを保つ。",
                    userMarginNote: "「データを増やせば必ず安心できる」という無邪気な大数信仰を打ち砕く最重要の反例。",
                    accentCategory: .counterexample,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -10)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 203),
                    documentTitle: "統計数理演習 — 標本分布と自由度",
                    chapterLabel: "標本分散の不偏性と √n 法則",
                    pageNumber: 112,
                    highlightedText: "標本分散 S² の期待値は母分散 σ² より (n−1)/n 倍だけ小さくなる（E[S²] = ((n−1)/n)σ²）。これは標本平均からの偏差平方和が n−1 次元部分空間に射影されるためである。また不偏分散 s² は母分散の不偏推定量だが、平方根をとった s は標準偏差の正確な不偏推定量にはならない（イェンセンの不等式）。",
                    userMarginNote: "「s²は不偏だが、√s²であるsは厳密には少し小さく偏る」まで知っていると統計理解が一段深まる。",
                    accentCategory: .prerequisite,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -7)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [
                DraftRevision(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 201),
                    versionNumber: 1,
                    content: "中心極限定理によりi.i.d.の標本平均は正規分布へ漸近し、標準誤差はσ/√nとなる。不偏分散は自由度n-1で除すことでE[s^2]=σ^2を満たす。",
                    audience: .highSchoolPeer,
                    jargonCount: 5,
                    readabilityScore: 41.0,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -11)
                ),
                DraftRevision(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 202),
                    versionNumber: 2,
                    content: draft,
                    audience: .highSchoolPeer,
                    jargonCount: 0,
                    readabilityScore: 84.0,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -4)
                )
            ],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 201),
                    sourceDomainThing: "地図上の本来の基準点（母平均）ではなく、自分のクラスの集合写真のど真ん中（標本平均）から全員の距離を測ること",
                    mappingExplanation: "クラス全員の一番真ん中にカメラマンが立てば、本当の町役場（真の平均）から測るより全員の距離の二乗合計は必ず小さくなる。その割引分を補正するのが n−1。",
                    breakingBoundary: "サンプル数が10,000人と巨大になれば n と n−1 の差は0.01%になり無視できるが、小規模実験（n=4〜5）では20〜25%もの致命的な差を生む。",
                    resonanceScore: 0.90
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 202),
                    sourceDomainThing: "身長の平均（ガウス分布）vs 「1兆円資産家」が紛れ込む年収・災害規模の分布（ファットテール）",
                    mappingExplanation: "身長なら1万人の平均はすぐ落ち着くが、もし街に1人だけ資産1兆円の大富豪が入る可能性がある世界（裾が重い分布）では、1万人の平均をとってもその1人だけで平均値が10倍跳ね上がり安定しない。",
                    breakingBoundary: "現実の金融市場や災害被害は厳密には有限（地球上の富の総量などで上限がある）だが、実務的な観測年数ではコーシー分布と同様に正規仮定が破綻する。",
                    resonanceScore: 0.93
                )
            ],
            oralSessions: [
                OralSession(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 9, item: 201),
                    conceptId: cid,
                    recordedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -4),
                    durationSeconds: 44.1,
                    transcript: "中心極限定理がすごいのは、サイコロみたいに平らな形でも偏った分布でも、そこからn個抜き出して平均をとると、平均値の集まりが美しい釣鐘型（正規分布）に揃っていくところです。あと不偏分散でn−1で割るのは、仮の平均をデータ自身から決めたせいで1個分の自由度を使い切り、散らばりを控えめに見積もりすぎるのを補正するためです。ただ、えっと、分散が無限に大きくなるコーシー分布が例外になる理由はもう少し噛み砕いて話したいです。",
                    moraePerMinute: 296.0,
                    normalizedWaveformSamples: SeedBuilderSupport.makeOralWaveform(seed: 201, hesitationSeconds: [33.4], duration: 44.1),
                    hesitationMarkers: [
                        OralHesitationMarker(
                            id: SeedBuilderSupport.uuid(namespace: ns, category: 8, item: 201),
                            secondOffset: 33.4,
                            durationSeconds: 1.3,
                            reasonLabel: "コーシー分布（裾の重さと外れ値支配）の平易化で一瞬迷い"
                        )
                    ],
                    detectedJargonCount: 1,
                    fluencyScore: 84.2
                )
            ],
            lastReport: report,
            isPinned: false,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -13),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -4)
        )
    }

    // MARK: - 3. p値の誤解と第一種の過誤（L1 / S3）

    private func buildPValueMisconceptionConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 3)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 301),
            title: "「p = 0.03」の正しい主語（条件付き確率の向き）",
            causalQuestion: "なぜ p = 0.03 は「薬に効果がない確率が3%」という意味ではないのか、条件付き確率の前提側から説明できますか？",
            expectedKeywords: ["もし効かないなら", "仮定の下", "偶然", "逆", "データ"],
            isSatisfied: false
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 302),
            title: "多重比較と p-hacking の確率膨張",
            causalQuestion: "全く効果のない20種類のゼリービーンズとニキビの関係をそれぞれ p < 0.05 で検定すると、なぜ高い確率で「緑色だけ有意差あり！」が出てしまうのですか？",
            expectedKeywords: ["20回", "1回", "64%", "偶然", "αエラー"],
            isSatisfied: false
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 303),
            title: "統計的有意性（p値）と実用的効果量の乖離",
            causalQuestion: "100万人規模のA/Bテストで p < 0.0001 が出ても、その施策を採用してはいけないケースがあるのはなぜですか？",
            expectedKeywords: ["効果量", "サンプル数", "0.01%", "コスト", "実質"],
            isSatisfied: false
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 304),
            title: "p値＝0.06 は「効果ゼロの証明」ではない（検出力の視点）",
            causalQuestion: "新薬の実験で p = 0.08 だったとき、「効果がないことが証明された」と結論づけるのが誤りなのはなぜですか？",
            expectedKeywords: ["第二種", "サンプル不足", "証拠不在", "検出力", "判定保留"],
            isSatisfied: false
        )

        let l1Draft = """
        ## 帰無仮説のもとで観測される確率

        p値は **帰無仮説 H0 が正しい** という仮定のもとで、実際に観測されたデータと同等以上に極端な統計量が得られる確率である。

        - 有意水準 `α = 0.05` を下回ると帰無仮説を棄却し対立仮説を採択する
        - **p値自体は帰無仮説が真である確率ではない**（条件の向きに注意）
        - 多重比較では第一種の過誤が累積するため、ボンフェローニ補正が必要になる

        | 観点 | よくある誤解 | 本来の定義 |
        | :--- | :--- | :--- |
        | 条件の向き | 仮説が真である確率 | H0 の下でデータが出る確率 |
        | 多重比較 | 何度試しても有意水準は同じ | 第一種の過誤が累積し補正が要る |

        > [!POINT]
        > [[基準率無視の錯誤]]や検出力・効果量との併用評価なしに `p < 0.05` だけで判断してはならない。
        """

        let modelDraft = """
        ### 「p < 0.05＝95%正しい」という世界中で最も多い統計の勘違い
        論文やビジネスデータで「p = 0.03 で統計的に有意差あり！」と出ると、つい「つまり97%の確率でこの薬は効くんだな（間違っている確率は3%だけ）」と解釈してしまいがちです。しかし**これは条件の向きを逆さまにした完全な誤解**です。

        #### ① p値が本当に語っているのは「もし無罪だったら、この証拠はどれほど珍しいか」
        裁判の例えが一番わかりやすいでしょう。
        - 帰無仮説 ＝「この人は無実（ただの偶然に過ぎない）」
        - p値 ＝ **「仮に100%無実だったとしたら、現場にこんな一致した証拠が残る確率は3%しかない」**

        しかし、「無実のときに偶然そろう確率が3%」だからといって、「今目の前の人が無実である確率が3%」にはなりません。もし最初から「アリバイが強固で犯人であるはずがない（事前確率が極小）」なら、3%の珍しい一致が起きたとしても、やはり無実の可能性が高いままです（ベイズの逆転）。

        #### ② 「20回試せば1回は嘘の当たりを引く」（第一種の過誤の蓄積）
        α = 0.05 とは「本当は何の効果もないのに、20回に1回はうっかり当たりと判定してしまう誤報率」です。もし新薬やアプリのボタン色を**20パターン変えて「どれか1つでも p < 0.05 が出たら採用」と繰り返すと、全部ニセモノでも約64%の確率で『奇跡の発見！』が出てしまいます**（多重比較・p-hacking）。

        #### ③ 境界・反例：サンプル数が100万人のときの「意味のない有意」
        標本数 N が増えると標準誤差が `1/√N` で限りなくゼロへ縮むため、たとえば「新デザインで滞在時間が0.2秒だけ伸びた」という現場ではどうでもいい微小な差でも、100万人集めれば `p < 0.0001` が出ます。**「偶然ではなさそう（p値）」と「ビジネスや医療で役に立つほど大きい差（効果量）」は全く別物**です。

        #### ④ 論文読解・A/Bテスト実務での典型的な落とし穴
        1. **p > 0.05 を見て「差がないことが証明された」と結論づけるミス**：サンプル不足やバラつき大で検出力が低いだけ（Type II error / β過誤）の可能性が高く、「不在の証明」にはならない。
        2. **Peeking（途中覗き見による早期終了）**：A/Bテストの途中で毎日 p 値を監視し `p < 0.05` が出た日に実験を打ち切ると、実質的な多重検定となり偽陽性率が25%〜30%以上に跳ね上がる。
        """

        let report = GapDiagnosticReport(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 5, item: 301),
            conceptId: cid,
            evaluatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1),
            audience: .highSchoolPeer,
            readability: ReadabilityMetrics(
                totalCharacters: 162,
                sentenceCount: 3,
                averageSentenceLength: 54.0,
                kanjiRatio: 0.49,
                katakanaTermCount: 4,
                compoundKangoCount: 7,
                causalConnectorCount: 1,
                analogyMarkerCount: 0,
                boundaryMarkerCount: 0,
                plainJapaneseScore: 34.0
            ),
            jargonSuggestions: [
                JargonRewriteSuggestion(
                    term: "帰無仮説",
                    readingKana: "きむかせつ",
                    plainReplacements: ["「差も効果もまったくない、ただの偶然だ」という最初の疑い仮説"],
                    everydayAnalogyHint: "「とりあえず『何の意味もない偶然だ』と置いておく仮説」と言い換えましょう。",
                    occurrenceRangeStart: 3,
                    occurrenceRangeLength: 4
                ),
                JargonRewriteSuggestion(
                    term: "第一種の過誤",
                    readingKana: "だいいっしゅのかご",
                    plainReplacements: ["本当は効果がないのに「効果あり！」と誤報を出してしまうミス"],
                    everydayAnalogyHint: "「オオカミが来ていないのに警報が鳴る誤報（あわてんぼうミス）」です。",
                    occurrenceRangeStart: 121,
                    occurrenceRangeLength: 6
                )
            ],
            gaps: [
                DetectedGap(
                    category: .jargonCopOut,
                    severity: 3,
                    title: "統計用語の定義暗唱に留まり「なぜ逆解釈が起きるか」が不明",
                    explanation: "「p値自体は帰無仮説が真である確率ではない」と正しく否定できていますが、なぜ違うのかの直感的説明（条件付き確率の主語の違い）が抜け落ちています。",
                    actionablePrompt: "裁判やサイコロの例を使って、「もし仮説が正しければデータがこうなる確率」と「データを見た後で仮説が正しい確率」の差を説明しましょう。",
                    highlightedSnippet: "p値自体は帰無仮説が真である確率ではない。"
                ),
                DetectedGap(
                    category: .boundaryFragility,
                    severity: 2,
                    title: "大標本 N→大 で実質差ゼロでも p < 0.05 が出る罠が未記載",
                    explanation: "効果量という言葉は出ていますが、なぜ N を増やすと p 値が自動で小さくなるのかの仕組みが未説明です。",
                    actionablePrompt: "100万人調査で0.1秒差でも有意になる例を加えてみましょう。",
                    highlightedSnippet: "検出力・効果量の併用評価が必要である。"
                )
            ],
            satisfiedCheckpointIds: [],
            recommendedMastery: .l1JargonEcho,
            clarityScore: 34.0,
            causalClosureScore: 31.0,
            boundaryCompletenessScore: 22.0,
            overallFeynmanScore: 29.5,
            summaryFeedback: "教科書の定義を正確に暗記していますが、「なぜp=0.03が『97%正しい』ではないのか」を身近な例で解きほぐす一歩が必要です。"
        )

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "p値の誤解と第一種の過誤",
            rubyTitle: "p値の誤解《ごかい》と第一種《だいいっしゅ》の過誤《かご》",
            discipline: .physicsStatistics,
            tags: ["#理学/統計直感/仮説検定", "#統計リテラシー", "#要補強"],
            currentStage: .s3TripleAudit,
            masteryLevel: .l1JargonEcho,
            targetAudience: .highSchoolPeer,
            coreThesis: "p値は「帰無仮説が真であると仮定したときデータが生じる確率」であって「仮説が真である確率」ではなく、多重検定や大標本サイズによって容易に誤認を誘発する。",
            markdownDraft: l1Draft,
            modelPlainDraft: modelDraft,
            boundaryCounterexample: "サンプルサイズ N が極めて大きい環境では、標準誤差 SE = σ/√N が極小化するため、実質的に無意味な 0.05% の変換率差でも容易に p < 0.001（統計的有意）に達する。逆に効果が大きくても N が少なすぎると検出力不足（第二種の過誤 β）で見逃す。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 301),
                    documentTitle: "アメリカ統計学会（ASA）2016年 p値に関する声明",
                    chapterLabel: "6原則の抜粋（原則2・原則3・原則4）",
                    pageNumber: 131,
                    highlightedText: "p値は研究されている仮説が真である確率も、データが偶然のみで生成された確率も測らない。科学的な結論やビジネス・政策上の決定は、p値が特定の閾値を超えたか否かのみに基づいて行うべきではない。",
                    userMarginNote: "「p=0.05を神聖な境界線にするな」という歴史的声明。効果量と再現性セットで読む。",
                    accentCategory: .counterexample,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 302),
                    documentTitle: "John P. A. Ioannidis (2005) — Why Most Published Research Findings Are False",
                    chapterLabel: "多重比較・小規模効果・事前確率の複合バイアス",
                    pageNumber: 696,
                    highlightedText: "ある分野で行われる検定数が増え、かつ事前の真の仮説比率が低いほど、p < 0.05 を満たした「統計的有意」な発見のうち偽陽性が占める割合は劇的に上昇し、50%を超えることすらある。",
                    userMarginNote: "「有意差が出た論文」だけが雑誌に載る出版バイアスと組み合わせると、世界中で偽の発見が量産されるメカニズム。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -2)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 303),
                    documentTitle: "Cohen, J.『Statistical Power Analysis』(効果量と検出力)",
                    chapterLabel: "p値と効果量 d・検出力 (1−β) の分離",
                    pageNumber: 25,
                    highlightedText: "統計的検定の有意性はサンプルサイズNに強く依存する関数であり、実質的意味の大きさ（Effect Size）と独立ではない。したがって研究報告には検定統計量だけでなくCohenのdなどの効果量と信頼区間の併記が必須である。",
                    userMarginNote: "「p=0.04で効果d=0.05」より「効果d=0.6で信頼区間が明確」を評価できる目が研究読解の要。",
                    accentCategory: .prerequisite,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [
                DraftRevision(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 301),
                    versionNumber: 1,
                    content: l1Draft,
                    audience: .highSchoolPeer,
                    jargonCount: 6,
                    readabilityScore: 34.0,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
                )
            ],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 301),
                    sourceDomainThing: "「雨の日に傘をさしている確率（ほぼ100%）」と「傘をさしている人が雨に降られている確率」の混同",
                    mappingExplanation: "「もし台風なら窓がガタガタ揺れる確率は90%」でも、窓が揺れているからといって90%台風とは限らない（トラックが通っただけかもしれない）。前提と結論を逆転できないのが条件付き確率の罠。",
                    breakingBoundary: "日常の天気の例では事前確率（台風シーズンか等）が肌感覚で分かるが、新薬実験では「そもそも仮説が当たりやすいか」の事前確率が未知なためp値だけに頼ると誤判断しやすい。",
                    resonanceScore: 0.92
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 302),
                    sourceDomainThing: "20個の金属探知機を砂浜で振り回して、1つだけ鳴った場所を「埋蔵金だ！」と報道する行為（p-hacking）",
                    mappingExplanation: "感度が5%で誤反応する探知機なら、何もない砂浜でも20箇所調べれば高確率（64%）で1回はピピッと鳴る。都合よく鳴った場所だけを切り取って発表するのが多重比較の罠。",
                    breakingBoundary: "探知機を最初から1箇所に限定して事前登録（プレレジストレーション）したり、ボンフェローニ補正等でしきい値を厳しくすることで偶然の誤反応を制御できる。",
                    resonanceScore: 0.94
                )
            ],
            oralSessions: [
                OralSession(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 9, item: 301),
                    conceptId: cid,
                    recordedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -2),
                    durationSeconds: 39.6,
                    transcript: "p値が0.03だったから仮説が正しい確率は97パーセントだ、と言うのは間違いで、本当は『もし何の効果もなかったとしたら、これくらい珍しいデータが出る確率は3パーセントしかない』という条件付きの数字です。あと、20個も同時に検定すると1回くらい偶然当たってしまうので、えっと、その補正方法や検出力とのトレードオフの繋ぎが少し詰まります。",
                    moraePerMinute: 286.0,
                    normalizedWaveformSamples: SeedBuilderSupport.makeOralWaveform(seed: 301, hesitationSeconds: [27.9], duration: 39.6),
                    hesitationMarkers: [
                        OralHesitationMarker(
                            id: SeedBuilderSupport.uuid(namespace: ns, category: 8, item: 301),
                            secondOffset: 27.9,
                            durationSeconds: 1.5,
                            reasonLabel: "α（偽陽性）とβ（偽陰性・検出力）のバランス説明で小休止"
                        )
                    ],
                    detectedJargonCount: 2,
                    fluencyScore: 74.6
                )
            ],
            lastReport: report,
            isPinned: true,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
        )
    }

    // MARK: - 4. エントロピー増大則の統計的直感（L1 / S2）

    private func buildEntropyStatisticalConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 4)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 401),
            title: "個々の分子は可逆なのに全体が一方向へ進む理由",
            causalQuestion: "原子の運動方程式は時間を逆回しにしても成り立つのに、コーヒーとミルクが混ざった後で元に戻らないのはなぜですか？",
            expectedKeywords: ["場合の数", "圧倒的", "確率", "同じ", "ミクロ"],
            isSatisfied: false
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 402),
            title: "「乱雑さ」よりも正確な言葉＝「状態のバリエーション数 W」",
            causalQuestion: "S = k ln W という式の W とは何の個数で、なぜ部屋の片付けと熱力学のエントロピーを安易に同一視するとズレるのですか？",
            expectedKeywords: ["配置", "区別", "エネルギー", "状態数", "組み合わせ"],
            isSatisfied: false
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 403),
            title: "孤立系という前提と生命（開放系）の反例",
            causalQuestion: "エントロピーが増え続けるはずの宇宙の中で、なぜ植物や人間のように秩序だった構造が育つことが許されるのですか？",
            expectedKeywords: ["孤立系", "外へ捨てる", "太陽", "開放", "トータル"],
            isSatisfied: false
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 404),
            title: "マクスウェルの悪魔と「情報の消去コスト（ランダウアーの原理）」",
            causalQuestion: "もし分子の動きを見張って仕分ける小悪魔がいても永久機関が作れない理由が、「記憶の消去」と熱発生で説明されるのはなぜですか？",
            expectedKeywords: ["情報", "メモリ消去", "熱", "ランダウアー", "kT ln 2"],
            isSatisfied: false
        )

        let draft = """
        エントロピー増大則とは、放っておくと物事が散らかった状態（無秩序）へ進むという法則です。
        箱の左半分にだけ集めていた空気の分子の仕切りを外すと、分子は部屋中に広がって二度と左半分だけに集まりません。それは、部屋全体に散らばるパターンの数の方が、片側に偏るパターンの数より圧倒的に多いからです。
        """

        let modelDraft = """
        ### 「絶対の禁止ルール」ではなく「圧倒的多数の確率ゲーム」
        ミクロの原子同士の衝突ルールは、ビデオを逆再生しても物理法則に違反しません。それなのに、割れたコップや混ざったインクが元に戻らないのは、**「元に戻るような都合のいい原子の並び方が禁止されているから」ではなく、「バラバラに混ざった状態を作り出す原子の配置パターン（場合の数 W）が天文学的に多すぎるから」**です。

        #### ① 4個のコインから 10²³ 個の分子へ（ボルツマンの原理）
        部屋を左と右に分け、4個の分子を無作為に置く場合を考えます。「全部左（4対0）」になる置き方は **1通り** しかありませんが、「左右に2個ずつ（2対2）」になる置き方は **6通り** あります。もし分子の数がコップ一杯分（約 10²³ 個）になったら、「均等に散らばった状態」と「片側に全部寄る状態」の場合の数の比は、もはや宇宙の寿命の何億倍もの時間待ってもまず起きないほど開きます。
        つまりエントロピーとは「散らかり具合」という曖昧な言葉ではなく、**「見た目（温度や圧力）を同じに保ったまま、中の粒が取り得るアレンジの総数 W の対数」**に他なりません。

        #### ② 境界・反例：なぜ冷蔵庫や生き物は「秩序（低いエントロピー）」を作れるのか？
        エントロピーが下がらないのは**「外とエネルギーや物質のやり取りを一切しない箱（孤立系）」の中だけ**です。人間の体や植物、冷蔵庫の中が秩序立って綺麗に保たれるのは、私たちがご飯や太陽光のエネルギーを取り込み、その何倍もの**熱（無駄なエントロピー）を部屋の空気や宇宙空間へ捨てている（開放系）**からです。トータルの宇宙全体では依然としてエントロピーが増え続けています。

        #### ③ 記述・物理直感チェックでの典型的な落とし穴
        1. **「元の配置に戻ることは物理法則上禁止されている」という誤解**：ニュートン力学もシュレーディンガー方程式も時間反転対称であり、左半分へ戻る経路自体は存在する。ただその配置数 `W` が散らばった配置に比べて極端に少なく、統計的に遭遇しないだけ（マクスウェルの悪魔・ゆらぎの定理）。
        2. **「部屋が汚い＝エントロピーが高い」の安直な混同**：本が散らかっていても「本1冊の位置エネルギーやマクロ状態のパターン数」は気体分子 `10^23` 個の熱的運動状態の組み合わせ数に比べれば微小。主役はあくまでエネルギー分散（熱と微視的状態数 `W`）である。
        """

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "エントロピー増大則の統計的直感",
            rubyTitle: "エントロピー増大則《ぞうだいそく》の統計的直感《とうけいてきちょっかん》",
            discipline: .physicsStatistics,
            tags: ["#理学/統計直感/熱統計力学", "#ボルツマン", "#情報と物理"],
            currentStage: .s2NaiveDraft,
            masteryLevel: .l1JargonEcho,
            targetAudience: .highSchoolPeer,
            coreThesis: "時間の矢と不可逆性はミクロ法則の非対称性からではなく、同一マクロ状態に対応するミクロ配置数 W の圧倒的な偏り（確率論的必然）から生じる。",
            markdownDraft: draft,
            modelPlainDraft: modelDraft,
            boundaryCounterexample: "エントロピー増大則は「多数の粒子を含む孤立系」における確率的法則であり、①数個の粒子しかないナノスケール系では一時的にエントロピーが減少する揺らぎ（ゆらぎの定理）が実測され、②生命や冷凍庫のような外部から自由エネルギーを流入させて排熱する「開放系」では局所的な秩序形成（エントロピー減少）が常に起こる。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 401),
                    documentTitle: "ファインマン物理学 II 光・熱・波動",
                    chapterLabel: "第44章 熱力学の法則と不可逆性",
                    pageNumber: 312,
                    highlightedText: "自然界が一方の方向へ進んで元へ戻らないのは、分子の力学法則が時間を反転できるにもかかわらず、より多くの微視的状態が存在する巨視的状態へと系が移る確率が圧倒的に高いからである。",
                    userMarginNote: "「元に戻らない」＝「物理的に不可能」ではなく「確率が 10^(-10^23) で事実上ゼロ」という見方が熱統計の核心。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -7)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 402),
                    documentTitle: "シュレーディンガー『生命とは何か』",
                    chapterLabel: "第6章 秩序・無秩序とエントロピー",
                    pageNumber: 71,
                    highlightedText: "生命は「負のエントロピー（ネゲントロピー）」を食べて生きている。より正確に言えば、代謝の要点は生命が生きている限り必然的に産み出してしまうエントロピーを、外界へうまく捨て去ることにある。",
                    userMarginNote: "「生命は第二法則に反している」という素朴な誤解を「開放系の排熱収支」で綺麗に解き明かす名文。",
                    accentCategory: .contrast,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -4)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 403),
                    documentTitle: "田崎晴明『統計力学 I』",
                    chapterLabel: "第2章 マクロな系の確率論とボルツマンの関係式 S = k ln W",
                    pageNumber: 52,
                    highlightedText: "平衡状態で実現するマクロ状態とは、熱力学的な拘束条件のもとで可能な微視的状態数 W が最大（実用的には圧倒的大多数を占める）状態にほかならない。",
                    userMarginNote: "「乱雑さ」という曖昧な日本語を「許されたミクロ配置数 W の対数」という数えられる量へ翻訳する最重要条文。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [
                DraftRevision(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 401),
                    versionNumber: 1,
                    content: draft,
                    audience: .highSchoolPeer,
                    jargonCount: 1,
                    readabilityScore: 66.0,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3)
                )
            ],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 401),
                    sourceDomainThing: "新品トランプをシャッフルすると数字バラバラになり、シャッフルし直しても元の順番に戻らない現象",
                    mappingExplanation: "「元の昇順」に戻すルールが禁止されているわけではなく、52! 通り（約8×10⁶⁷通り）の並び方の中で「昇順」が1通りしかないのに対し「バラバラ」がほぼ全通りを占めているため、混ぜるほど多数派へ落ちる。",
                    breakingBoundary: "トランプの配列はエネルギー保存と無関係だが、物理のエントロピーでは「同じ総エネルギーの範囲内での運動量・位置の組み合わせ数」を数える点が異なる。",
                    resonanceScore: 0.94
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 402),
                    sourceDomainThing: "部屋をピカピカに片付ける代わりにゴミ袋を玄関の外（排熱）へ出し続ける清掃作業",
                    mappingExplanation: "閉め切った部屋（孤立系）の中でモノを動かしても全体として散らかりは減らないが、外部から電力とゴミ出しルート（太陽エネルギーと排熱）を使える開放系なら部屋の中の秩序を保てる。",
                    breakingBoundary: "ただしゴミ袋の例えは見た目だけの空間配置に偏りやすいため、気体や熱移動の「エネルギーの拡散（運動状態のバリエーション W）」を常に意識する必要がある。",
                    resonanceScore: 0.90
                )
            ],
            oralSessions: [],
            lastReport: GapDiagnosticReport(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 5, item: 401),
                conceptId: cid,
                evaluatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3),
                audience: .highSchoolPeer,
                readability: ReadabilityMetrics(
                    totalCharacters: 158,
                    sentenceCount: 3,
                    averageSentenceLength: 52.7,
                    kanjiRatio: 0.31,
                    katakanaTermCount: 2,
                    compoundKangoCount: 2,
                    causalConnectorCount: 1,
                    analogyMarkerCount: 0,
                    boundaryMarkerCount: 0,
                    plainJapaneseScore: 66.0
                ),
                jargonSuggestions: [],
                gaps: [
                    DetectedGap(
                        category: .causalLeap,
                        severity: 2,
                        title: "「乱雑さ」という曖昧語に頼り、孤立系の前提と生命の反例が未展開",
                        explanation: "空気分子の気体例は良い第一歩ですが、「なぜミクロ法則は可逆なのに全体だけ不可逆なのか」「なぜ生き物は秩序を作れるのか」の重要な歯車がまだ不足しています。",
                        actionablePrompt: "「S = k ln W」の意味をコイン数個の例で補い、さらに生命がエントロピー増大に逆らっているように見える理由（開放系）を追記しましょう。",
                        highlightedSnippet: "放っておくと物事が散らかった状態（無秩序）へ進む"
                    )
                ],
                satisfiedCheckpointIds: [],
                recommendedMastery: .l1JargonEcho,
                clarityScore: 68.0,
                causalClosureScore: 54.0,
                boundaryCompletenessScore: 22.0,
                overallFeynmanScore: 51.0,
                summaryFeedback: "平易な日本語で書き出せています。次のステップとして「生命（開放系）ではなぜ局所的に秩序が生まれるのか」と「ミクロ法則の可逆性との橋渡し」を追加しましょう。"
            ),
            isPinned: false,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -7),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3)
        )
    }

    // MARK: - 四阶渐进苏格拉底对话阶梯（全 4 概念 × T0~T3）

    /// 构建本学科全部 4 个概念对应的 T0–T3 四阶苏格拉底追问梯。
    ///
    /// 【业务意图】：为统计检定、理工科本科与数据科学学习者提供直击「基准率忽视、自由度损耗、p值误区、热力学统计直觉」的渐进追问。
    /// 【边界条件】：为每个概念生成 4 个阶梯（共 16 题）确定性 UUID，绝不与其他学科冲突。
    /// 【副作用说明】：纯内存值对象构造，无副作用。
    public func buildSocraticLadders() -> [SocraticPrompt] {
        let c1 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 1)
        let c2 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 2)
        let c3 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 3)
        let c4 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 4)

        return [
            // 概念1: ベイズ推定における事前確率と更新
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 501),
                conceptId: c1,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "「精度99%の検査で陽性が出た」と聞くと直感では99%病気だと感じますが、1万人に1人の珍しい病気なら本当の確率は約1%に過ぎないことがあります。直感が見落としている『掛け算のもう片方』は何ですか？",
                hintExample: "検査を受けた1万人のうち、健康な9,999人の中で『1%の誤報』に引っかかる人数と、本物の患者1人を並べて比べてみてください。",
                instantRevealAnswer: "事後確率は『元の人数比（事前オッズ＝患者1人 vs 健康9,999人）』と『検査の当たりやすさの比（尤度比）』の掛け算で決まります。健康な人の母数が圧倒的に大きいため、1%の誤報だけで約100人の健康な陽性者が出てしまい、本物の1人は約101人中1人に埋もれます。",
                rampVerificationQuestion: "「精度（感度・特異度）」と「実際の的中率（事後確率）」が別物である理由を1文にまとめてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 502),
                conceptId: c1,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "「事前確率」「尤度（ゆうど）」「事後確率」という言葉を一切使わず、昨日の天気や忘れ物の例だけでベイズ更新の式を説明できますか？",
                hintExample: "『もともとの思い込みの割合』×『今の証拠の当てはまり具合』＝『アップデート後の新しい確信』の順番で追ってみましょう。",
                instantRevealAnswer: "最初は『だいたい10回に1回くらい鍵を忘れるな』という元の予想があり、そこに『ポケットが異常に軽いぞ（忘れたときによく起こる手がかり）』を掛け合わせて『よし、半分以上の確率で忘れたはずだ』と確信度を更新する仕組みです。",
                rampVerificationQuestion: "もし同じ検査を2回続けて陽性になったら、なぜ2回目の『事前確率』は1回目の『事後確率』をそのまま引き継げるのですか？"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 503),
                conceptId: c1,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "ひき逃げ事故で「町には青タクシー85%・緑タクシー15%が走り、目撃者は夜の車色を80%の精度で見分け『緑だった』と証言した」場合、本当に緑タクシーである確率が80%よりずっと低い（約41%）本質的理由はどちらですか？",
                hintExample: "町の100台で考えると、青85台×間違い20%＝17台が緑と誤認され、緑15台×正解80%＝12台しか正解しません。",
                binaryChoiceOptions: [
                    "青タクシーの台数（基準率）が圧倒的に多いため、青を緑と見間違える絶対数の方が本物の緑が正しく見られる数より多くなるから",
                    "目撃証言の精度80%と青タクシー比率85%のどちらかが嘘をついていてデータが矛盾しているから"
                ],
                instantRevealAnswer: "人間は『80%当たる目撃者』という尤度情報だけに飛びついて『町の85%が青（基準率・事前確率）』を無視する基準率無視（Base-rate neglect）を起こします。12/(12+17) ≒ 41.4% となりまだ青の可能性の方が高いのです。",
                rampVerificationQuestion: "医師が症状や検査結果だけでなく『流行状況（事前確率）』を問診で必ず聞く数理的理由を答えてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 504),
                conceptId: c1,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "頑固な人が最初に「この仮説は絶対にあり得ない（事前確率 ＝ 0%）」と割り当ててしまうと、その後にどんなに完璧な100件の観測データを集めてもベイズ更新で考えを変えられなくなるのはなぜですか？",
                hintExample: "ベイズの更新規則が『足し算』ではなく『掛け算』である点を確認してください。",
                binaryChoiceOptions: [
                    "事後確率は事前確率に尤度を掛けて計算するため、事前＝0 ならどんな大きな尤度を掛けても積が常に 0 のまま動かない（クロムウェル則）",
                    "確率が0の事象は計算機のメモリ上で自動的に削除されて二度と参照できなくなるから"
                ],
                instantRevealAnswer: "事前確率をちょうど 0 または 1 に設定すると、更新式の掛け算によっていかなる証拠も永遠に 0（または 1）のまま固定されます。数学的矛盾以外は最小の余地を残すべきというクロムウェル則が経験学習の前提条件です。",
                rampVerificationQuestion: "あなたの日常の議論で『事前確率0にしてしまっている思考停止』を防ぐルールを1つ考えてみましょう。"
            ),
            // 概念2: 中心極限定理と不偏分散
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 511),
                conceptId: c2,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "サイコロの出目は1〜6まですべて平ら（一様分布）なのに、「サイコロを30回振った平均」を何千セットも集めてグラフにすると、なぜ元の平らさとは似ても似つかない『釣鐘型（正規分布）』が浮かび上がるのですか？",
                hintExample: "30回全部1が出る組み合わせはたった1通りですが、平均3.5前後になる出目の組み合わせは何億通りあるでしょう。",
                instantRevealAnswer: "たくさんの独立した偶然を足し合わせて平均すると、極端な大当たりと大外れが互いに打ち消し合い、圧倒的多数の組み合わせが存在する『真ん中付近』に値が集中して、元の形に関わらず普遍的な正規分布の鐘形へ収束します（中心極限定理）。",
                rampVerificationQuestion: "このとき釣鐘の形へ近づくのは『元のデータ1個1個の分布』ではなく『何の分布』なのか正確に言い切ってください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 512),
                conceptId: c2,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "手元にある n 個のデータから全体のばらつき（分散）を推定するとき、普通に n で割らずにわざわざ「n − 1」で割る（不偏分散）のは、計算のどんな『ごまかし・甘さ』を帳消しにするためですか？",
                hintExample: "本当の平均（神様が知る平均 μ）からの距離ではなく、自分たちで計算した『手元データの真ん中（標本平均 x̄）』からの距離を測っています。",
                instantRevealAnswer: "どんな数値の集まりでも、一番距離の二乗和が小さくなる基準点は『自分たちの重心（標本平均 x̄）』そのものです。本当の母平均 μ は標本平均と少しズレている分だけ必ずばらつきが大きいのに、x̄ からの距離で測ると平均1個分のズレだけ小さく（甘く）見積もられるため、n−1 で割って公平な大きさへ引き戻します。",
                rampVerificationQuestion: "もしサンプル数 n = 1 のデータしかないとき、不偏分散の分母が `1 − 1 = 0` で計算不能になる直感的意味は何ですか？"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 513),
                conceptId: c2,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "調査サンプル数を 100人 から 400人（4倍）へ増やしたとき、標本平均の推定誤差（標準誤差 SE）と個々人の身長のばらつき（標準偏差 SD）はそれぞれどう変化しますか？",
                hintExample: "人数を4倍にしても背の高い人・低い人の散らばり幅そのものは変わりませんが、平均値の当てずっぽうのブレ幅は √n に反比例します。",
                binaryChoiceOptions: [
                    "標本平均のブレ幅（SE）は 1/√4 ＝ 半分に縮まるが、個々人の散らばり（SD）自体はほぼ変わらず一定値に近づく",
                    "サンプル数を4倍にすると、一人ひとりのデータのばらつき（SD）自体も4分の1に縮んで全員同じような値になる"
                ],
                instantRevealAnswer: "n人を測り直しても母集団の多様性（SD）は縮みません。小さくなるのは『標本平均が真の母平均からどれくらいブレるか（SE = SD/√n）』だけであり、精度を2倍（誤差半分）にするにはコストが4倍かかる理由でもあります。",
                rampVerificationQuestion: "アンケートの誤差幅を半分にしたいなら、なぜ調査人数を2倍ではなく『4倍』集めなければならないのか一言で答えてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 514),
                conceptId: c2,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "金融市場の極端な暴落や、山の上からランダムな角度でレーザーを当てた着地点（コーシー分布）の平均を取るとき、「1万回データを集めたのに平均がまったく1点に安定せず暴れ続ける」のは中心極限定理のどの条件が壊れているからですか？",
                hintExample: "平均値や分散の積分が『無限大に発散する（裾が極端に重い）』分布では、たった1回の超巨大外れ値が前の9,999回の平均を一人で吹き飛ばします。",
                binaryChoiceOptions: [
                    "元の分布の分散 σ² が有限ではない（裾が重すぎる）ため、中心極限定理の前提条件が満たされず平均すら収束しない",
                    "ランダムな角度の値が負の数を含むため、足し算をすると分散がマイナスに反転してしまうから"
                ],
                instantRevealAnswer: "中心極限定理は『期待値と分散が有限である』という条件の上で成り立ちます。コーシー分布や一部のべき乗則のように裾の重い分布では、サンプル数 n をどれだけ増やしても標本平均は収束せず1回の観測と同じ不安定さを保ちます。",
                rampVerificationQuestion: "所得分布やSNSバズ拡散のように裾が重いデータで『平均値だけ』を見ると危険な理由を1行で述べてください。"
            ),
            // 概念3: p値の誤解と第一種の過誤
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 521),
                conceptId: c3,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "「p = 0.03 が出たから、新薬に効果がある確率は97%（帰無仮説が正しい確率は3%）だ」という解釈はなぜ論理的に誤っているのですか？",
                hintExample: "p値を計算するとき最初に置いた仮定『もし本当は何の効果もなかったとしたら…』を思い出してください。",
                instantRevealAnswer: "p値は『仮説 H0（差がない）が100%正しいと仮定した世界線のもとで、今回以上に極端なデータが偶然出る確率 P(データ|H0)』に過ぎません。私たちが知りたい『データを見たうえでH0が正しい確率 P(H0|データ)』とは条件の向きが逆です（事前確率が必要）。",
                rampVerificationQuestion: "「P(データ|仮説)」と「P(仮説|データ)」を取り違える誤謬をベイズの視点と絡めて一文で説明してください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 522),
                conceptId: c3,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "「第一種の過誤（α過誤）」と「第二種の過誤（β過誤）」を、冤罪（えんざい）や火災報知器の例えを使って一発で見分けられますか？",
                hintExample: "『何もない（無罪・火事なし）のに、警報が鳴り響く』のがどちらで、『本当に泥棒や火事があるのに、鳴り損ねる』のがどちらでしょう。",
                instantRevealAnswer: "第一種の過誤（α）は『本当は差がない（無罪）のに有意差ありと誤警報を出す＝早とちり・偽陽性』です。第二種の過誤（β）は『本当は効果がある（真犯人・火事）のに見逃してしまう＝見落とし・偽陰性』であり、この両者を同時にゼロにはできないトレードオフがあります。",
                rampVerificationQuestion: "厳しく α = 0.0001 に絞れば早とちりは減りますが、代わりに何が犠牲になるか（βと検出力）答えてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 523),
                conceptId: c3,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "何の効果もないはずの20種類のハーブティーを「それぞれ別の病気への効果」で順番に p < 0.05 で検定したとき、少なくとも1つは「統計的に有意！」と出てしまいやすい理由（多重比較問題）はどちらですか？",
                hintExample: "20回サイコロやクジを引けば、20分の1の当たり（1 - 0.95^20 ≒ 64%）が1回くらい偶然引けてしまいます。",
                binaryChoiceOptions: [
                    "1回あたりの偽陽性確率5%のクジを20回独立に引くため、どれか1つが偶然 p < 0.05 になる確率が約64%まで累積膨張するから",
                    "20種類をまとめて比較すると標本サイズが自動的に20倍に分割されて分散が消滅するから"
                ],
                instantRevealAnswer: "同じ有意水準5%のまま仮説を20回試すと、すべて無効果でも 1 − (0.95)^20 ≒ 64.2% の確率で最低1個の偽陽性が『大発見』に見えてしまいます。これを抑えるためボンフェローニ補正やFDR制御を使います。",
                rampVerificationQuestion: "WebサイトのA/Bテストを毎日覗き見して『p < 0.05 になった日に実験を打ち切る（Peeking）』ことがなぜ実質的な多重比較になるのか一言で説明してください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 524),
                conceptId: c3,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "大手アプリが1,000万人を対象にテストして「ボタンの色を変えたら滞在時間が 0.12秒だけ伸びて p < 0.00001 になった」と発表しました。この数字からすぐ「劇的な改善だ！」と飛びつけない理由はなぜですか？",
                hintExample: "サンプル数 N を1,000万人まで増やすと、標準誤差 `1/√N` は極限まで小さくなります。",
                binaryChoiceOptions: [
                    "Nが巨大だと現場で無意味なミクロな差（効果量極小）でも簡単に p < 0.0001 になるため、実務上の大きさ（効果量と信頼区間）の検証が欠かせない",
                    "サンプル数が100万人を超えると正規分布が崩壊して常に p 値が 0 と表示されるバグが統計ソフトに存在するから"
                ],
                instantRevealAnswer: "統計的有意（p値）は『サンプル数 N と差の大きさが混ざった指標』であり、N が大きければ実用価値ゼロの微小差でも必ず有意になります。逆に N が小さすぎると大差があっても p > 0.05 になるため、常に『効果量（Cohenのd等）と信頼区間』で実質価値を判断します。",
                rampVerificationQuestion: "また逆に『p = 0.18 だったから、薬に効果がないことが完全に証明された』と言い切ってはいけない理由を一文にしてください。"
            ),
            // 概念4: エントロピー増大則の統計的直感
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 531),
                conceptId: c4,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "容器の左半分に閉じ込めた空気が仕切りを外した瞬間に部屋全体へ広がり、二度と左半分だけに集まり直さないのは、左へ戻る運動が物理法則上『禁止』されているからですか？",
                hintExample: "分子1個1個のニュートン力学（運動方程式）は、時間を逆回しにしてもまったく矛盾なく成り立ちます（時間反転対称）。",
                instantRevealAnswer: "いいえ、分子同士がぶつかって偶然すべて左半分へ戻り直す軌跡も原理的には存在し物理法則はそれを禁止していません。しかし『部屋全体に散らばる分子配置のバリエーション数 W』が『左半分だけに寄る配置数』より宇宙の年齢が何兆回過ぎても出くわさないほど圧倒的に多い（確率的必然）ため一方向にしか進まないように見えます。",
                rampVerificationQuestion: "「ミクロな衝突法則は時間反転対称なのに、マクロな時間の矢が生まれる理由」を一言で要約してください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 532),
                conceptId: c4,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "ボルツマンの公式 `S = k ln W` の核心である『微視的状態数 W』を、52枚のトランプや4枚のコインの表裏の例だけで説明できますか？",
                hintExample: "コイン4枚を投げたとき、マクロな見た目『全部表』になる裏表パターンは1通りしかありませんが、『表2枚・裏2枚』は何通りありますか。",
                instantRevealAnswer: "表4枚（秩序・低W＝1通り）よりも『表2裏2（無秩序・高W＝6通り）』の方が単に組み合わせ数 W が多いからよく出ます。気体分子10^23個になると『散らばった状態』の W の桁違いさが極端になり、S = k ln W（エントロピー）最大の平衡状態へ自動的に向かいます。",
                rampVerificationQuestion: "『部屋が本や服で散らかっている＝物理的エントロピーが高い』と素朴に例えすぎると何が不正確になるか考えられますか？"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 533),
                conceptId: c4,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "冷蔵庫の製氷室が常温の水から規則正しい結晶（氷）を作ったり、人間の体が細胞を秩序正しく作り変えたりできる現象と熱力学第二法則の関係として正しいのはどちらですか？",
                hintExample: "冷蔵庫の『背面や側面』に手を当ててみると、部屋をどう温めているかが体感できます。",
                binaryChoiceOptions: [
                    "生き物も冷蔵庫も外部とエネルギーや熱をやり取りする『開放系』であり、内部で秩序を作る以上の熱（エントロピー）を部屋や宇宙へ捨てているため総和は増加している",
                    "生命のDNAには物理法則を局所的に反転させる特別な量子エネルギー源があるため熱力学第二法則の例外になっている"
                ],
                instantRevealAnswer: "エントロピーが増大し続ける制約は『外と一切の熱・物質の出し入れがない孤立系全体』に課せられます。開放系である生物や冷蔵庫は、太陽光や電気を取り込みながら内部で産まれたエントロピー以上に大きな排熱を外気へ捨てて秩序を保っています。",
                rampVerificationQuestion: "シュレーディンガーが『生命は負のエントロピーを食べて生きる』と表現した本当の意味を平易な日本語で言い換えてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 534),
                conceptId: c4,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "宇宙の分子数は `10^23` 規模なので熱は絶対に冷たい方から熱い方へ逆流しませんが、もし対象が「たった数個の粒子からなるナノマシン」で、観測時間が「数ミリ秒」の極小世界だったら、エントロピー増大則はどう見えますか？",
                hintExample: "コインを100万回投げれば表はほぼ50%ですが、コインを4回しか投げないなら全部表になる揺らぎが普通に起こります。",
                binaryChoiceOptions: [
                    "粒子数がごく少ないナノ系・短時間では『瞬間的にエントロピーが減る向きの揺らぎ（ゆらぎの定理）』が確率的に無視できない頻度で実際に観測される",
                    "粒子数が4個以下の場合でも、1ミリ秒あたり必ず厳密に定数のエントロピーだけ増大し揺らぎはゼロになる"
                ],
                instantRevealAnswer: "熱力学第二法則は『莫大な数の粒子（熱力学極限）の平均』で確率1に近づく統計則です。したがって数個〜数十個の生体分子モーターやナノスケールの短時間領域では一時的に逆向きの熱ゆらぎが起きることが現代の『ゆらぎの定理』として数式と実験で証明されています。",
                rampVerificationQuestion: "『なぜ大きなコップのコーヒーでは一瞬だけ勝手に沸騰するゆらぎを見ないのか』を W の大きさで説明しましょう。"
            )
        ]
    }
}
