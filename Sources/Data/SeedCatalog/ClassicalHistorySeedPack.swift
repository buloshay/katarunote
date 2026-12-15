import Foundation

/// 【职责说明】：构造「古文・日本史因果」学科的全套高质量日语种子课程（助動詞「き・けり」の視点、御恩と奉公から見る荘園公領制、太閤検地と兵農分離、統帥権の独立）。
/// 【设计模式】：具体抽象工厂 (Concrete Seed Factory)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)，将古典文法与历史制度转化为利害・视角驱动的因果链。
public struct ClassicalHistorySeedPack: SeedPackProtocol {
    public let discipline: StudyDiscipline = .classicalJapaneseHistory
    private let ns: UInt32 = 600

    /// 初始化古文・日本史因果学科种子包工厂。
    ///
    /// 【业务意图】：以无状态插件实例向 `SeedCatalogAssembler` 提供古典文法与历史因果课程构建能力。
    /// 【边界条件】：无外部状态依赖，线程安全。
    /// 【副作用说明】：无副作用。
    public init() {}

    /// 构建古文・日本史因果学科的学习合集元数据。
    ///
    /// 【业务意图】：生成面向日本古文语法视角与历史制度演变的主题合集与青海波封面参数。
    /// 【边界条件】：使用固定命名空间确保重启后标识一致。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public func buildDeck(referenceDate: Date) -> StudyDeck {
        StudyDeck(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 1, item: 1),
            title: "古文・日本史 構造と因果",
            subtitle: "年号と助動詞表の丸暗記を超え「語り手のカメラ距離」と「利害構造」で読む",
            discipline: .classicalJapaneseHistory,
            tags: [
                "#人文/歴史因果",
                "#人文/歴史因果/古典文法",
                "#人文/歴史因果/中世近世史",
                "#人文/歴史因果/近代立憲史"
            ],
            coverSeed: 606,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -26),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
        )
    }

    /// 构建古文・日本史因果学科的 4 个深度概念单元。
    ///
    /// 【业务意图】：输出助动词「き・けり」视角、庄园公领制、太阁检地兵农分离与明治宪法统帅权独立教案。
    /// 【边界条件】：含带振假名注音的一次历史典籍抜粋，绑定给定 `deckId`。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public func buildConcepts(deckId: UUID, referenceDate: Date) -> [ConceptUnit] {
        [
            buildKiKeriPerspectiveConcept(deckId: deckId, referenceDate: referenceDate),
            buildShoenFeudalSystemConcept(deckId: deckId, referenceDate: referenceDate),
            buildTaikoKenchiSeparationConcept(deckId: deckId, referenceDate: referenceDate),
            buildSupremeCommandIndependenceConcept(deckId: deckId, referenceDate: referenceDate)
        ]
    }

    /// 构建古文・日本史因果学科的 12 节点无重叠概念图谱。
    ///
    /// 【业务意图】：串连中世职的体系解体至近代军部统帅权膨胀的历史因果链与反例节点。
    /// 【边界条件】：安全检查数组索引不越界。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public func buildGraph(deckId: UUID, concepts: [ConceptUnit], referenceDate: Date) -> ConceptGraph {
        let kikeriId = concepts.indices.contains(0) ? concepts[0].id : nil
        let shoenId = concepts.indices.contains(1) ? concepts[1].id : nil
        let taikoId = concepts.indices.contains(2) ? concepts[2].id : nil
        let meijiId = concepts.indices.contains(3) ? concepts[3].id : nil

        let nKiKeri = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 1),
            conceptId: kikeriId,
            title: "助動詞「き・けり」の語り手視点",
            subtitle: "直接体験(き) vs 伝聞・詠嘆のズーム(けり)",
            positionX: SeedBuilderSupport.gridPoint(column: 0, row: 0).x,
            positionY: SeedBuilderSupport.gridPoint(column: 0, row: 0).y,
            masteryLevel: .l3TransferMastery,
            hasBlindSpotWarning: false,
            gapCount: 0,
            isPinnedPosition: true,
            groupLabel: "古典語用論"
        )
        let nWakaKeri = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 2),
            conceptId: nil,
            title: "会話・和歌中の「けり」（気づき詠嘆）",
            subtitle: "過去ではなく「今初めてハッとした」感動",
            positionX: SeedBuilderSupport.gridPoint(column: 1, row: 0).x,
            positionY: SeedBuilderSupport.gridPoint(column: 1, row: 0).y,
            masteryLevel: .l3TransferMastery,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "反例境界"
        )
        let nShoen = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 3),
            conceptId: shoenId,
            title: "御恩と奉公・荘園公領制",
            subtitle: "「職の体系」重層支配と地頭・守護",
            positionX: SeedBuilderSupport.gridPoint(column: 0, row: 1).x,
            positionY: SeedBuilderSupport.gridPoint(column: 0, row: 1).y,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 1,
            groupLabel: "中世社会"
        )
        let nShiki = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 4),
            conceptId: nil,
            title: "寄進地系荘園の「職」重層構造",
            subtitle: "開発領主・領家・本所が収益権を共有",
            positionX: SeedBuilderSupport.gridPoint(column: 1, row: 1).x,
            positionY: SeedBuilderSupport.gridPoint(column: 1, row: 1).y,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "中世社会"
        )
        let nJito = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 5),
            conceptId: nil,
            title: "地頭請と下地中分（現地浸食）",
            subtitle: "年貢徴収権を握る武士が実質支配を奪う",
            positionX: SeedBuilderSupport.gridPoint(column: 2, row: 1).x,
            positionY: SeedBuilderSupport.gridPoint(column: 2, row: 1).y,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "中世社会"
        )
        let nTaiko = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 6),
            conceptId: taikoId,
            title: "太閤検地と兵農分離の構造",
            subtitle: "重層権利を廃し「一地一作人」へ一元化",
            positionX: SeedBuilderSupport.gridPoint(column: 0, row: 2).x,
            positionY: SeedBuilderSupport.gridPoint(column: 0, row: 2).y,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: true,
            gapCount: 3,
            groupLabel: "近世転換"
        )
        let nKokudaka = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 7),
            conceptId: nil,
            title: "石高制と刀狩りによる身分別離",
            subtitle: "武装解除と検地帳登録が武士を城下町へ集約",
            positionX: SeedBuilderSupport.gridPoint(column: 1, row: 2).x,
            positionY: SeedBuilderSupport.gridPoint(column: 1, row: 2).y,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: true,
            gapCount: 1,
            groupLabel: "近世転換"
        )
        let nSatsuma = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 8),
            conceptId: nil,
            title: "外様藩・辺境における地方知行の残存",
            subtitle: "薩摩郷士制など全国完全一様でない境界",
            positionX: SeedBuilderSupport.gridPoint(column: 2, row: 2).x,
            positionY: SeedBuilderSupport.gridPoint(column: 2, row: 2).y,
            masteryLevel: .l0Unstarted,
            hasBlindSpotWarning: false,
            gapCount: 1,
            groupLabel: "反例境界"
        )
        let nMeiji = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 9),
            conceptId: meijiId,
            title: "明治憲法の統帥権の独立",
            subtitle: "内閣の関与を遮断した軍部二元統治の欠陥",
            positionX: SeedBuilderSupport.gridPoint(column: 3, row: 1).x,
            positionY: SeedBuilderSupport.gridPoint(column: 3, row: 1).y,
            masteryLevel: .l0Unstarted,
            hasBlindSpotWarning: true,
            gapCount: 2,
            groupLabel: "近代立憲史"
        )
        let nActiveMinister = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 10),
            conceptId: nil,
            title: "軍部大臣現役武官制と内閣崩壊",
            subtitle: "陸海軍の推薦拒否による内閣生殺与奪権",
            positionX: SeedBuilderSupport.gridPoint(column: 3, row: 2).x,
            positionY: SeedBuilderSupport.gridPoint(column: 3, row: 2).y,
            masteryLevel: .l0Unstarted,
            hasBlindSpotWarning: true,
            gapCount: 1,
            groupLabel: "近代立憲史"
        )
        let nPublicDomain = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 11),
            conceptId: nil,
            title: "公領（国衙領）との並存構造",
            subtitle: "全国が荘園一色ではなく約半分は国領",
            positionX: SeedBuilderSupport.gridPoint(column: 2, row: 0).x,
            positionY: SeedBuilderSupport.gridPoint(column: 2, row: 0).y,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "中世社会"
        )
        let nLondonTreaty = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 12),
            conceptId: nil,
            title: "ロンドン軍縮会議と第12条編制権",
            subtitle: "政府の軍縮調印に対する統帥権干犯攻撃",
            positionX: SeedBuilderSupport.gridPoint(column: 3, row: 0).x,
            positionY: SeedBuilderSupport.gridPoint(column: 3, row: 0).y,
            masteryLevel: .l0Unstarted,
            hasBlindSpotWarning: true,
            gapCount: 2,
            groupLabel: "反例境界"
        )

        let nodes = [
            nKiKeri, nWakaKeri, nShoen, nShiki, nJito,
            nTaiko, nKokudaka, nSatsuma, nMeiji, nActiveMinister,
            nPublicDomain, nLondonTreaty
        ]

        let edges = [
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 1),
                sourceNodeId: nKiKeri.id,
                targetNodeId: nWakaKeri.id,
                relationType: .counterexample,
                annotation: "地の文＝伝聞過去 vs 会話・和歌＝眼前の発見（詠嘆）"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 2),
                sourceNodeId: nShiki.id,
                targetNodeId: nShoen.id,
                relationType: .component,
                annotation: "国司の徴税免除と治安保護のため階層的権利を積む"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 3),
                sourceNodeId: nShoen.id,
                targetNodeId: nJito.id,
                relationType: .causal,
                annotation: "鎌倉幕府が新補地頭を通じ荘園の現地支配を蚕食"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 4),
                sourceNodeId: nShoen.id,
                targetNodeId: nTaiko.id,
                relationType: .contrast,
                annotation: "中世の重層的「職」支配を太閤検地が根底から解体"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 5),
                sourceNodeId: nTaiko.id,
                targetNodeId: nKokudaka.id,
                relationType: .causal,
                annotation: "統一基準の石高把握と農民定住化が軍役・兵糧を安定"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 6),
                sourceNodeId: nTaiko.id,
                targetNodeId: nSatsuma.id,
                relationType: .counterexample,
                annotation: "辺境外様藩等では在地武士制（地方知行）が例外残存"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 7),
                sourceNodeId: nMeiji.id,
                targetNodeId: nActiveMinister.id,
                relationType: .causal,
                annotation: "11条の統帥権分離と組閣規定が連動し政党内閣を拘束"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 8),
                sourceNodeId: nKiKeri.id,
                targetNodeId: nMeiji.id,
                relationType: .analogy,
                annotation: "「誰が権限・視点を握るか」の主語追跡が読解と歴史の共通鍵"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 9),
                sourceNodeId: nTaiko.id,
                targetNodeId: nMeiji.id,
                relationType: .prerequisite,
                annotation: "近世の身分統制・藩体制の解体が近代徴兵令と統帥設計へ"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 10),
                sourceNodeId: nShoen.id,
                targetNodeId: nPublicDomain.id,
                relationType: .contrast,
                annotation: "私有荘園と国衙領（公領）が「職」の仕組みを共有し併存"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 11),
                sourceNodeId: nMeiji.id,
                targetNodeId: nLondonTreaty.id,
                relationType: .counterexample,
                annotation: "政府責任である12条編制権の領域へ軍が11条を拡張侵食"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 12),
                sourceNodeId: nActiveMinister.id,
                targetNodeId: nLondonTreaty.id,
                relationType: .causal,
                annotation: "浜口内閣以降の政党内閣機能不全と軍部主導政治への転換点"
            )
        ]

        return ConceptGraph(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 19, item: 1),
            deckId: deckId,
            title: "古文語り手視点 × 中世・近世・近代権力構造図",
            layoutMode: .hierarchicalCausal,
            nodes: nodes,
            edges: edges,
            inkDrawingData: nil,
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
        )
    }

    // MARK: - 1. 助動詞「き・けり」の語り手視点（L3 / S5）

    private func buildKiKeriPerspectiveConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 1)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 101),
            title: "「直接経験のき」と「距離をおくけり」の本質差",
            causalQuestion: "「き」と「けり」をただ「どちらも過去」と訳すと、古文の物語構造（誰が現場にいたか）の何が消えてしまいますか？",
            expectedKeywords: ["直接", "伝聞", "語り手", "体験", "カメラ"],
            isSatisfied: true
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 102),
            title: "なぜ和歌や会話の「けり」は過去ではなく「気づき（詠嘆）」になるのか",
            causalQuestion: "昔話の冒頭（今は昔〜ありけり）と同じ「けり」が、目の前の花や相手の言葉に対して「〜だったのだなあ」と使われる心理的つながりは何ですか？",
            expectedKeywords: ["以前から", "今気づく", "発見", "詠嘆", "タイムラグ"],
            isSatisfied: true
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 103),
            title: "「き」の変則活用（せ・○・き・し・しか・○）が意味の証拠になる理由",
            causalQuestion: "『伊勢物語』や『源氏物語』で語り手が突然「けり」から「き」へ切り替えたとき、文章のリアリティに何が起きますか？",
            expectedKeywords: ["臨場感", "目撃", "告白", "作者", "視点変更"],
            isSatisfied: true
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 104),
            title: "文語「き（連体形・し）」と現代語「し」の誤読防止",
            causalQuestion: "「ありし日」「見し人」という連体形の「し」を「サ変動詞」や「過去のシ」と区別し、語り手が共有する経験を読み取るコツは何ですか？",
            expectedKeywords: ["連体形", "き", "直接", "懐かしむ", "体言"],
            isSatisfied: true
        )

        let modelAndDraft = """
        ### 「き」と「けり」は時間ではなく「語り手の心のカメラ位置」の違い
        学校の古典文法では「き＝直接経験の過去、けり＝伝聞過去・詠嘆」と丸暗記させられますが、本来この2つは**「昔の出来事に対して、語り手がどれくらい当事者として近いか・離れているか」という視点の距離感**を表す言葉です。

        #### ① 「き」＝自分の目で確かめたカメラ（生々しい体験）
        「き（し・しか）」は、話し手や語り手が**「私がこの目で見た・自分で体験して知っている」**という確信が乗ります。
        たとえば『土佐日記』や日記文学では自分が旅した記録なので「き」が並びますし、物語の中でずっと「〜けり」と昔話のトーンで語っていた作者が、ある一行だけ**「〜し（き）」に切り替えると、「実は語り手が直接そばで目撃していた／本人のリアルな告白として臨場感を出す」**という鮮やかな演出になります。

        #### ② 「けり」＝「外から気づく・引き出して眺める」視点
        「けり」のコアにある感覚は**「それまで自分が知らなかった・直接そこにいなかった世界から、事実を受け取って『ああ、そうだったのか！』と気づくこと」**です。
        - **地の文（物語の語り手）**：自分が経験したわけではない昔の伝説を「〜だったそうだ（と伝わっている）」と客観的な額縁に入れて語るため「けり」になります（『竹取物語』の「ありけり」）。
        - **会話や和歌の中**：目の前の桜を見て「春は来ていたのだなあ（来にけり）」と言うとき、**「桜は昨日までもう咲き始めていたのに、今ハッとその事実に気づいた（詠嘆）」**という意味になります。「以前からの事実を、今になって外から発見する」という点で、過去の伝聞と根っこが完全に一本の糸で繋がっています！

        #### ③ 境界・注意点：会話文中の「けり」を何でも「〜た」と訳す誤読
        和歌や会話文に出てくる「けり」を機械的に「〜た」と過去形に訳すと、「昨日来ていた（今はもういない）」のように意味が崩壊することがあります。**会話・和歌の「けり」は、まず「今気がついた（〜だったのだなあ）」と現在進行の発見として読む**のが鉄則です。

        #### ④ 共通テスト・記述入試での典型的な落とし穴
        1. **「けり＝伝聞推定（〜そうだ）」との混同**：平安文法では「〜そうだ（伝聞）」は終止形接続の「なり」、一方で「けり（来あり）」は「以前から続いていて今気づく／語り手が距離を置いて語る（〜たとか・〜だったのだなあ）」という視点の違いがある。
        2. **連用形接続の区別と「き」の特殊活用**：助動詞「き」は未然形「せ（〜せば…まし）」・連体形「し」・已然形「しか」と不規則に変化し、カ変・サ変との接続（「来《こ》し／来《き》しか」「せし／ししか」）も頻出。意味と接続をセットで語る力が必要。
        """

        let oralTranscript = """
        古文の助動詞「き」と「けり」は、単なる過去の時間ではなく、話している人のカメラの位置を決める言葉です。「き」は自分がその場にいて直接見たり体験したことに使うため、日記や体験談に多く、物語の途中で使うと急に臨場感が出ます。一方で「けり」の本質は、自分が直接関わっていなかった事実を「あとから知って、なるほどそうだったのかと受け止めること」にあります。そのため昔の物語の地の文では「昔こういうことがあったそうだ」という語り口になり、逆に会話や和歌の中で使うと「実はもう春が来ていたのだなあ」という目の前の発見と感動を表します。会話や和歌の「けり」をすべて過去の「た」で訳さない点が読解の大きな境界線です。
        """

        let oralSession = OralSession(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 9, item: 101),
            conceptId: cid,
            recordedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -6),
            durationSeconds: 51.4,
            transcript: oralTranscript,
            moraePerMinute: 304.0,
            normalizedWaveformSamples: SeedBuilderSupport.makeOralWaveform(seed: 601, hesitationSeconds: [23.8], duration: 51.4),
            hesitationMarkers: [
                OralHesitationMarker(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 8, item: 101),
                    secondOffset: 23.8,
                    durationSeconds: 0.6,
                    reasonLabel: "詠嘆と伝聞の接続"
                )
            ],
            detectedJargonCount: 0,
            fluencyScore: 95.5
        )

        let report = GapDiagnosticReport(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 5, item: 101),
            conceptId: cid,
            evaluatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -6),
            audience: .highSchoolPeer,
            readability: ReadabilityMetrics(
                totalCharacters: 716,
                sentenceCount: 16,
                averageSentenceLength: 44.8,
                kanjiRatio: 0.30,
                katakanaTermCount: 2,
                compoundKangoCount: 2,
                causalConnectorCount: 7,
                analogyMarkerCount: 1,
                boundaryMarkerCount: 2,
                plainJapaneseScore: 91.5
            ),
            jargonSuggestions: [],
            gaps: [],
            satisfiedCheckpointIds: [cp1.id, cp2.id, cp3.id],
            recommendedMastery: .l3TransferMastery,
            clarityScore: 95.0,
            causalClosureScore: 94.0,
            boundaryCompletenessScore: 92.0,
            overallFeynmanScore: 93.8,
            summaryFeedback: "「伝聞の過去」と「詠嘆の気づき」を一つのコア概念（外部からの気づき・焦点距離）で統合しており、古典読解の実戦力が極めて高い L3 達人レベルです。"
        )

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "助動詞「き・けり」の語り手視点",
            rubyTitle: "助動詞《じょどうし》「き・けり」の語《かた》り手《て》視点《してん》",
            discipline: .classicalJapaneseHistory,
            tags: ["#人文/歴史因果/古典文法", "#語り手視点", "#L3達人"],
            currentStage: .s5OralRetention,
            masteryLevel: .l3TransferMastery,
            targetAudience: .highSchoolPeer,
            coreThesis: "「き」は語り手の直接体験の内側視点を示し、「けり」は語り手の外側にある事実に遅れて気づく視点（地の文の伝聞回想・和歌の現在詠嘆）を担う。",
            markdownDraft: modelAndDraft,
            modelPlainDraft: modelAndDraft,
            boundaryCounterexample: "『古今和歌集』の「春立てる今日」等における「〜にけり」を過去の完了と誤訳すると歌の核心が崩れる。和歌・会話の「けり」は「今この瞬間に以前からの状態変化に気づいた（〜ていたのだなあ）」という非過去の詠嘆として機能する境界がある。また『伊勢物語』で同人物の行動に「けり」と「き」が混在する箇所は語り手の視座移動を示す。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 101),
                    documentTitle: "竹取物語 冒頭",
                    chapterLabel: "かぐや姫の生い立ち",
                    pageNumber: 1,
                    highlightedText: "今は昔、竹取の翁といふものありけり。野山にまじりて竹を取りつつ、よろづのことに使ひけり。",
                    userMarginNote: "語り手が「聞いた物語」として距離をとるため「けり」が文末のリズムを作る。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -18)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 102),
                    documentTitle: "古今和歌集 秋上（藤原敏行朝臣）",
                    chapterLabel: "立秋の歌（169番）",
                    pageNumber: 169,
                    highlightedText: "秋来ぬと目にはさやかに見えねども風の音にぞおどろかれぬる（参考対比：春は来にけり＝冬から春へ移っていたことに今気づいた）。",
                    userMarginNote: "「気づきのハッとする瞬間」がなぜ「けり」の本質（来＋あり）から生まれるのか確認。",
                    accentCategory: .contrast,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -14)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 103),
                    documentTitle: "竹取物語《たけとりものがたり》冒頭 / 土佐日記《とさにっき》",
                    chapterLabel: "語り手の遠近法：「けり」による物語世界と「き」による記録",
                    pageNumber: 3,
                    highlightedText: "いまは昔《むかし》、竹取《たけとり》の翁《おきな》といふものありけり。 / 男もすなる日記《にき》といふものを、女もしてみむとてするなり。それの年の師走《しはす》の二十日《はつか》あまり一日の日の戌《いぬ》の時に門出《かどで》す…（そのころ見し人）",
                    userMarginNote: "『竹取物語』が「ありけり」で遠い昔話として立ち上がり、『土佐日記』や『更級日記』が「見し」「聞きし」で筆者自身の直接体験を刻む鮮やかな対比。",
                    accentCategory: .prerequisite,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -11)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [
                DraftRevision(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 101),
                    versionNumber: 1,
                    content: "「き」は直接過去の助動詞で活用は「せ・○・き・し・しか・○」であり、「けり」は間接過去および詠嘆の助動詞である。",
                    audience: .highSchoolPeer,
                    jargonCount: 3,
                    readabilityScore: 48.0,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -16)
                ),
                DraftRevision(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 102),
                    versionNumber: 2,
                    content: modelAndDraft,
                    audience: .highSchoolPeer,
                    jargonCount: 0,
                    readabilityScore: 91.5,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -6)
                )
            ],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 101),
                    sourceDomainThing: "主人公目線のウェアラブルカメラ映像（き） vs 番組ナレーターの「〜だったそうである」＋「おや、いつの間にか〜していたのだな」（けり）",
                    mappingExplanation: "同じ過去の出来事でも、カメラを自分の胸につけていた映像が「き」、資料映像を外から紹介したり、ふと時計を見て「もう3時だったのか！」と気づく声が「けり」。",
                    breakingBoundary: "映像カメラの例えでは音声だけで伝えられる「和歌のリズム・余韻」の情緒的効果までは完全には捉えきれない。",
                    resonanceScore: 0.93
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 102),
                    sourceDomainThing: "日記の「昨日見た映画は凄かった（き）」vs 歴史書・写真を見て「この街にもかつて市場があったのだなあ（けり）」",
                    mappingExplanation: "「き」は自分の体験記憶の引き出しから直接取り出す感覚、「けり」は伝聞資料や眼前の痕跡を通じて自分の外側の事実を新たに意識へ取り込む感覚。",
                    breakingBoundary: "『大鏡』などの歴史物語では、語り手（大宅世継）が「自分の目撃談」として語る場面にわざと「き」を混ぜて説得力を高める修辞的使い分けが行われる。",
                    resonanceScore: 0.90
                )
            ],
            oralSessions: [oralSession],
            lastReport: report,
            isPinned: true,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -18),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -6)
        )
    }

    // MARK: - 2. 御恩と奉公から見る荘園公領制（L2 / S4）

    private func buildShoenFeudalSystemConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 2)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 201),
            title: "なぜ土地を開墾した武士はわざわざ京都の貴族へ「寄進」したのか",
            causalQuestion: "自分で汗水垂らして開拓した土地を、なぜ中央の大貴族や寺社（本所・領家）へ名義上譲る「寄進地系荘園」が広がったのですか？",
            expectedKeywords: ["国司", "税金", "不輸不入", "権威", "守る"],
            isSatisfied: true
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 202),
            title: "「土地所有の単一支配」ではなく「職（しき）の重層共有」とは何か",
            causalQuestion: "現代の所有権（一物一権）と違い、同じ一つの田んぼに本所・領家・預所・地頭が同時にぶら下がれたのはなぜですか？",
            expectedKeywords: ["収益", "分け前", "職務", "年貢", "重層"],
            isSatisfied: true
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 203),
            title: "鎌倉幕府の地頭設置がなぜ荘園領主の支配を崩したのか（下地中分）",
            causalQuestion: "御恩として与えられた「地頭職」が、なぜ「請け負い（地頭請）」から土地の真っ二つ分割（下地中分）へとエスカレートしたのですか？",
            expectedKeywords: ["年貢未進", "現地武力", "紛争", "半々", "一円支配"],
            isSatisfied: false
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 204),
            title: "承久の乱と「新補地頭」による西国への影響拡大",
            causalQuestion: "1221年の承久の乱で幕府が勝利したことが、東国中心だった武士支配を西日本一帯の荘園へ広げた転機になったのはなぜですか？",
            expectedKeywords: ["没収", "新補地頭", "西国", "上皇方", "十一町別一町"],
            isSatisfied: true
        )

        let draft = """
        ### ひとつの田んぼに「権利の階層」が重なり、最後に現地の武士が勝ち取る物語
        平安時代後期、地方の開墾者（開発領主）はせっかく田畑を作っても、地方長官（国司）から重い税金を取り立てられる恐れがありました。そこで彼らは**「この土地の書類上の名義は京都の有力貴族や大寺院へ差し上げます（寄進）。その代わり私は現地の管理人（下司・荘官）として実質的に耕し、国司の役人を追い払う『不輸・不入の権』を手に入れてもらう」**というwin-winの契約を結びました。

        #### 現代の「1つの土地に1人の持ち主」との決定的な違い
        中世の荘園は、誰か一人が丸ごと所有するのではなく、**「毎年のお米の取り分を受け取る権利（職＝しき）」を何層にも重ねたシェアハウス**のような構造でした。上には本所・領家（貴族）、下には現地の武士・名主が並び、それぞれの役割に応じて年貢を分け合っていました。

        #### 「御恩と奉公」が持ち込んだ変化
        やがて鎌倉幕府が開かれると、源頼朝は「御家人（武士）のこれまでの支配権を認め（本領安堵）、あるいは新たな土地の管理役（地頭職＝新恩給与）を与える」代わりに、戦時の出動（奉公）を義務づけました。しかし現地で武装し農民を直接握っていた地頭たちが年貢を京都へ送らなくなり、泥沼の紛争が頻発します。
        """

        let modelDraft = """
        ### 「権威の傘」を借りた取引が、やがて武士の一円支配へ変わる因果構造
        #### ① なぜ自力で開いた土地を貴族へ寄付したのか？（寄進の損得計算）
        地方の有力者（開発領主）にとって最大の脅威は、国から派遣された国司による重い課税と没収でした。そこで彼らは**「上納金（年貢の一部）を払う代わりに、京都の藤原氏や大寺院という最強の『保護傘』の名義に書き換える」**選択をします。権門貴族の力を使えば、税金免除（不輸）と役人立ち入り禁止（不入）を朝廷に認めさせられたため、結局自分の手元に多くの土地と富を残せたのです。

        #### ② 「職（しき）の体系」＝お米の配当権の重層シェア
        現代の民法では「1つの土地の持ち主は1人（完全な所有権）」ですが、中世の荘園では**本所・領家・地頭・名主がそれぞれ「自分の持ち分に応じた年貢をもらうポスト（職）」を同時に持っている**状態でした。

        #### ③ 鎌倉幕府の「御恩と奉公」から「下地中分」への歴史的転換
        源頼朝は武士の忠誠（奉公）に対する見返り（御恩）として、全国の荘園・公領に幕府側の「地頭」を置きました。最初はあくまで「年貢を集めて京都の貴族へ送る管理人」に過ぎなかった地頭ですが、**現地に武力と徴税権を持っているため強引に年貢を横領し始めます**。困り果てた京都の貴族（領家）は、最初は一定額を請け負わせ（**地頭請**）、それでも約束が守られないとついに**「もう土地そのものを地図上で半分に割って、東側は完全に貴族のもの、西側は完全に地頭のものにしよう（下地中分）」**と和解しました。これが、上からの貴族の口出しを排した武士の**完全な土地支配（一円支配・大名領国制）の始まり**です。

        #### ④ 境界視点：「荘園」だけでなく国領である「公領（国衙領）」も並存していた
        「平安末〜鎌倉の日本＝すべて貴族の私有荘園」と誤解されがちですが、実際には国司が支配する公領（国衙領）も全国の約半分近く残り、両者が同じ「職の体系」の仕組みで並び立っていた（荘園公領制）点が重要です。

        #### ⑤ 日本史論述での典型的な落とし穴
        1. **荘園を「近代的な絶対所有権（一人の地主が丸ごと持つ土地）」と誤解する**：実際は一つの田んぼから生まれる収益（加地子・年貢・公事）を本家・領家・預所・地頭・名主が「職《しき》」として重層的に分け合う構造だった。
        2. **「寄進＝土地を手放すこと」と捉えるミス**：開発領主は実務支配権（預所職・下司職）を手元に残したまま名目上の権利だけを中央貴族へ捧げ、不輸・不入の特権という「傘」を手に入れた。
        """

        let report = GapDiagnosticReport(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 5, item: 201),
            conceptId: cid,
            evaluatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3),
            audience: .highSchoolPeer,
            readability: ReadabilityMetrics(
                totalCharacters: 534,
                sentenceCount: 8,
                averageSentenceLength: 66.8,
                kanjiRatio: 0.35,
                katakanaTermCount: 2,
                compoundKangoCount: 3,
                causalConnectorCount: 4,
                analogyMarkerCount: 1,
                boundaryMarkerCount: 0,
                plainJapaneseScore: 79.0
            ),
            jargonSuggestions: [],
            gaps: [
                DetectedGap(
                    category: .causalLeap,
                    severity: 2,
                    title: "年貢未進から「地頭請・下地中分」へ至る結末と公領並存の境界が未記述",
                    explanation: "「紛争が頻発します」で止まっており、その紛争がどうやって武士の完全支配（下地中分）へ転換したのかの最終歯車が描かれていません。",
                    actionablePrompt: "年貢トラブルを解決するために領主と地頭が取った「地頭請」「下地中分」と、公領も含む「荘園公領制」の全体像を結びましょう。",
                    highlightedSnippet: "泥沼の紛争が頻発します。"
                )
            ],
            satisfiedCheckpointIds: [cp1.id, cp2.id],
            recommendedMastery: .l2CausalClosure,
            clarityScore: 83.0,
            causalClosureScore: 81.0,
            boundaryCompletenessScore: 55.0,
            overallFeynmanScore: 77.2,
            summaryFeedback: "寄進地系荘園と「職」をシェアハウスに例えた発想が実に鮮やかです。地頭請・下地中分による中世末期の帰結まで書き足すと L3 達人になります。"
        )

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "御恩と奉公から見る荘園公領制",
            rubyTitle: "御恩《ごおん》と奉公《ほうこう》から見《み》る荘園公領制《しょうえんこうりょうせい》",
            discipline: .classicalJapaneseHistory,
            tags: ["#人文/歴史因果/中世近世史", "#荘園公領制", "#日本史論述"],
            currentStage: .s4SocraticRepair,
            masteryLevel: .l2CausalClosure,
            targetAudience: .highSchoolPeer,
            coreThesis: "国司の課税を逃れる「権威の寄進と職の重層共有」として成立した荘園公領制は、幕府が御恩として置いた地頭の現地実力（地頭請・下地中分）により武士の一円支配へと解体再編された。",
            markdownDraft: draft,
            modelPlainDraft: modelDraft,
            boundaryCounterexample: "荘園制の完成期（12世紀）においても、日本全土が荘園に覆われたわけではなく公領（国衙領）が約4〜5割並存し、国衙もまた在庁官人による「職の体系」に組み込まれていた。また畿内周辺の小規模荘園では武士の横領より寺社本所の直接経営が江戸初期まで温存された例外もある。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 201),
                    documentTitle: "詳説日本史研究 — 中世の社会構造",
                    chapterLabel: "第4章 武家政権の成立と荘園公領制",
                    pageNumber: 108,
                    highlightedText: "1185年の文治の勅許により源頼朝は諸国に守護・地頭を設置する権限を得た。地頭は本来荘園・公領の年貢徴収と治安維持を担う職であったが、現地の実力を背景に荘園領主の取り分を侵食し、地頭請や下地中分を通じて在地領主制を確立した。",
                    userMarginNote: "「一所懸命（1つの土地＝職を守るために命を懸ける）」の語源もこの在地領主制。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -12)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 202),
                    documentTitle: "御成敗式目（貞永式目）第8条・第42条",
                    chapterLabel: "年紀法（20年知行）と百姓の去留の自由",
                    pageNumber: 8,
                    highlightedText: "当知行の後二十箇年を過ぐれば、理非を論ぜず改替せしむべからず。また百姓逃散の時は、年貢・所当の未進さえなくば地頭が引き留めてはならない。",
                    userMarginNote: "武士たちの実効支配を法制化しつつも、まだ農民を土地へ縛り付けきれていない中世社会のリアルな力関係。",
                    accentCategory: .contrast,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -9)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 203),
                    documentTitle: "新補地頭令《しんぽじとうれい》（貞応二年・1223年）／吾妻鏡《あづまかがみ》",
                    chapterLabel: "本領安堵《ほんりょうあんど》と新補率法《しんぽりっぽう》",
                    pageNumber: 214,
                    highlightedText: "前右大将家《さきのうだいしょうけ》の御時《おんとき》、定め置かるる所《ところ》の本司《ほんし》の例に任せ、十一町別《じゅういっちょうべつ》に一町の免田《めんでん》を給《たま》ひ、段別《たんべつ》に五升の加徴米《かちょうまい》を取るべし。",
                    userMarginNote: "承久の乱後に置かれた新補地頭への報酬基準（11町ごとに1町＋段別5升）が明文化され、公家荘園との紛争（下地中分）へ直結した一次史料。",
                    accentCategory: .prerequisite,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -8)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [
                DraftRevision(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 201),
                    versionNumber: 1,
                    content: "平安末期に寄進地系荘園が形成され、鎌倉幕府の御恩と奉公により地頭職が補任された後、地頭請や下地中分により荘園制が変容した。",
                    audience: .highSchoolPeer,
                    jargonCount: 5,
                    readabilityScore: 44.0,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -11)
                ),
                DraftRevision(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 202),
                    versionNumber: 2,
                    content: draft,
                    audience: .highSchoolPeer,
                    jargonCount: 1,
                    readabilityScore: 79.0,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3)
                )
            ],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 201),
                    sourceDomainThing: "税務署対策にフランチャイズ大手の「看板名義」を借りた個人商店と、後から派遣された警備員（地頭）",
                    mappingExplanation: "本店（本所・領家）の看板を掲げることで地元の役人（国司）の介入を拒める代わりに、売上の配当（年貢）を階層で分け合う。やがて現場を仕切る警備会社（地頭）が力をつけ、ついに店を半分ずつ（下地中分）自分の店にしてしまった。",
                    breakingBoundary: "現代の警備契約は契約期間で解除できるが、中世の「職」は相続や幕府の政治保証（安堵）と結びついた世襲的財産権であったため容易に解任できなかった。",
                    resonanceScore: 0.89
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 202),
                    sourceDomainThing: "ビルの「名義オーナー」「管理会社」「テナント店長」が家賃収入を一定の割合で分け合う共同収益権（職の体系）",
                    mappingExplanation: "土地を100%誰か一人が持つのではなく、「管理責任を果たす見返りに収益の2割を得る権利」のように機能別・階層別の配当権が重なっていた。",
                    breakingBoundary: "近世（太閤検地）に入ると、この重層的な共同権利はすべて切り捨てられ、検地帳の耕作者と領主のシンプルな一対一関係へ整理された。",
                    resonanceScore: 0.91
                )
            ],
            oralSessions: [
                OralSession(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 9, item: 201),
                    conceptId: cid,
                    recordedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3),
                    durationSeconds: 48.0,
                    transcript: "荘園公領制は、地方で土地を開墾した人が国司の重い税を避けるために、京都の貴族に名義を寄進して保護してもらうところから始まりました。同じ土地でもお米の取り分（職）が重層になっているのが特徴です。そこに幕府が地頭を送り込むと…えー、年貢トラブルの結果どうして土地を半分に割る下地中分まで進んだかの流れが途中で止まりました。",
                    moraePerMinute: 286.0,
                    normalizedWaveformSamples: SeedBuilderSupport.makeOralWaveform(seed: 602, hesitationSeconds: [34.0], duration: 48.0),
                    hesitationMarkers: [
                        OralHesitationMarker(
                            id: SeedBuilderSupport.uuid(namespace: ns, category: 8, item: 201),
                            secondOffset: 34.0,
                            durationSeconds: 1.5,
                            reasonLabel: "地頭請と下地中分の接続"
                        )
                    ],
                    detectedJargonCount: 1,
                    fluencyScore: 77.5
                )
            ],
            lastReport: report,
            isPinned: false,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -12),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3)
        )
    }

    // MARK: - 3. 太閤検地と兵農分離の構造（L1 / S3）

    private func buildTaikoKenchiSeparationConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 3)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 301),
            title: "なぜ「一地一作人」が中世の荘園を一撃で壊したのか",
            causalQuestion: "1つの田んぼに何重もの権利（本所・名主・作人）が重なっていた中世から、「直接耕す人1人だけを帳簿に載せる」と何が断ち切られましたか？",
            expectedKeywords: ["中間搾取", "名主", "荘園", "否定", "年貢負担者"],
            isSatisfied: false
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 302),
            title: "検地・石高制・刀狩りが「1つのセット（兵農分離）」になる因果",
            causalQuestion: "「全国同じ桝で測る」「刀を取り上げる」「武士を城下町へ引っ越させる」の3つがなぜバラバラの政策ではなく一本の設計図なのですか？",
            expectedKeywords: ["軍役", "移動禁止", "一揆", "石高", "城下町"],
            isSatisfied: false
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 303),
            title: "全国一律ではなかった兵農分離の地域境界",
            causalQuestion: "豊臣政権・江戸幕府のもとでも、薩摩藩や東北の一部など、武士が農村に住み続け農耕も兼ねた地域が残ったのはなぜですか？",
            expectedKeywords: ["外様", "薩摩", "郷士", "地方知行", "例外"],
            isSatisfied: false
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 304),
            title: "「一地一作人」と「本百姓体制」による村請制の確立",
            causalQuestion: "検地帳に登録された農民に連帯責任で年貢を納めさせた「村請制」は、領主にとってどんな徴税コスト削減メリットがありましたか？",
            expectedKeywords: ["村単位", "自治", "連帯", "年貢", "安定"],
            isSatisfied: false
        )

        let l1Draft = """
        太閤検地は全国統一基準の京桝と6尺3寸の検地竿を用いて土地面積・地味・標準収穫量（石高）を把握し、検地帳に現実の耕作者を登録する一地一作人の原則を貫いた。これにより中世以来の重層的職の体系や荘園制が解体され、石高制に基づく軍役動員体制が確立した。さらに刀狩令により農民の武装を解除することで、身分固定と兵農分離が完成した。
        """

        let modelDraft = """
        ### バラバラの土地ルールと武装農民を「1つの統治OS」へ書き換えた大改革
        戦国時代までの日本は、地域ごとに1反の広さも枡の大きさもバラバラで、さらに1つの田んぼから寺・貴族・ボス農民（名主）・小作人が何重にも取り分を吸い上げ、しかも農民自身が槍や刀を持って一揆や合戦に参加する（兵農未分離）カオスな状態でした。

        豊臣秀吉は全国統一を長持ちさせるため、**「土地」「お金（米）」「武器」「身分」をセットで組み替える大手術**を行いました。

        #### ① 一地一作人：中間のピンハネ層を切り離す
        秀吉は「1つの田んぼにつき、実際に汗を流して耕している農民1人だけの名前を検地帳（住民台帳）に登録する」と決めました（**一地一作人**）。これにより京都の貴族や村の中間ボスが主張していた古い取り分権利（職・荘園）が一掃され、農民は年貢を確実に納める代わりに耕す権利を国から保証されました。

        #### ② 石高制＋刀狩り＝「逃亡・反乱せず年貢を納める村」と「給料制の武士」
        全国の田畑を同じモノサシと枡で測り「お米何石分採れる土地か（石高）」に換算したことで、秀吉は大名たちに「お前の領地は10万石だから、戦のときは何人の兵を出せ」と**全国一律の計算式で軍役（兵力・税金）を割り振れる**ようになりました。
        そして同時に刀狩りで農民から武器を取り上げ、「お前たちは検地帳に載った土地を耕して年貢だけ納めろ（一揆は起こすな）。戦う仕事は城下町に集めた専業の武士だけに任せる」と**身分と居住地を完全に切り離しました（兵農分離）**。

        #### ③ 境界・反例：地方に残った「半農半士（郷士・外様藩の地方知行）」
        もっとも、この改革が一瞬で日本中を100%均一に変えたわけではありません。中央から遠い薩摩藩の「外城制（郷士）」や仙台・土佐などの大藩の一部では、軍事動員の効率や旧家臣の抵抗を抑える妥協から、武士が農村に住み続けて土地を直接治める「地方知行」の仕組みが江戸時代まで例外的に残りました。

        #### ④ 日本史論述での典型的な落とし穴
        1. **「太閤検地で日本の全百姓が豊かな自作農になった」と短絡するミス**：中世の重層的な中間搾取（加地子）を排除し「直接耕作者＝年貢負担者」を一本化したことが核心であり、石高の大小や新田開発に伴う地主・小作分化は江戸中期以降に再発生した。
        2. **刀狩りの目的を「武器奪取＝平和主義」とだけ書くミス**：本質は年貢徴収の確実化（一揆防止）と、武士・農民の身分確定（兵農分離）を法制的に固定化することにあった。
        """

        let report = GapDiagnosticReport(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 5, item: 301),
            conceptId: cid,
            evaluatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -2),
            audience: .highSchoolPeer,
            readability: ReadabilityMetrics(
                totalCharacters: 182,
                sentenceCount: 3,
                averageSentenceLength: 60.7,
                kanjiRatio: 0.56,
                katakanaTermCount: 0,
                compoundKangoCount: 8,
                causalConnectorCount: 1,
                analogyMarkerCount: 0,
                boundaryMarkerCount: 0,
                plainJapaneseScore: 28.0
            ),
            jargonSuggestions: [
                JargonRewriteSuggestion(
                    term: "一地一作人",
                    readingKana: "いっちいっさくにん",
                    plainReplacements: ["1つの田畑に実際に耕す1人だけを登録して中間権利を消すルール"],
                    everydayAnalogyHint: "「転貸し・多重ピンハネを禁止し、直接働く人だけを台帳に載せる仕組み」と言えます。",
                    occurrenceRangeStart: 61,
                    occurrenceRangeLength: 5
                ),
                JargonRewriteSuggestion(
                    term: "兵農分離",
                    readingKana: "へいのうぶんり",
                    plainReplacements: ["戦う専業の武士（城下町）と耕す農民（村）を身分・住まいごと分けること"],
                    everydayAnalogyHint: "「兼業農家兼兵士をなくし、プロ軍人と専業農家に分業させた」と訳せます。",
                    occurrenceRangeStart: 171,
                    occurrenceRangeLength: 4
                )
            ],
            gaps: [
                DetectedGap(
                    category: .jargonCopOut,
                    severity: 3,
                    title: "歴史用語の圧縮密度（漢字率 56%）：動機と因果の肉付けが不足",
                    explanation: "教科書の見出し語をすべて1段落に圧縮しており、「なぜ検地と石高と刀狩りをセットでやらねばならなかったのか」という権力者側の切実な理由が見えません。",
                    actionablePrompt: "「もし刀狩りをせずに農民に土地を持たせたら何が起きるか？」「なぜ枡を全国統一する必要があったのか？」を因果で繋ぎましょう。",
                    highlightedSnippet: "石高制に基づく軍役動員体制が確立した。"
                ),
                DetectedGap(
                    category: .boundaryFragility,
                    severity: 2,
                    title: "全国一様化への例外（薩摩郷士制・地方知行）が未記載",
                    explanation: "「完成した」と断定してしまっていますが、地域差や例外的な残存構造に触れると歴史論述の説得力が格段に増します。",
                    actionablePrompt: "薩摩藩や辺境での兵農分離の不徹底例を1〜2文で添えてみましょう。",
                    highlightedSnippet: "身分固定と兵農分離が完成した。"
                )
            ],
            satisfiedCheckpointIds: [],
            recommendedMastery: .l1JargonEcho,
            clarityScore: 27.0,
            causalClosureScore: 30.0,
            boundaryCompletenessScore: 15.0,
            overallFeynmanScore: 25.0,
            summaryFeedback: "入試キーワードの網羅率は高いですが、なぜ「土地台帳・枡の統一・武器没収」が連動しているのかの因果解説がゼロです。動機と例外を加えましょう。"
        )

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "太閤検地と兵農分離の構造",
            rubyTitle: "太閤検地《たいこうけんち》と兵農分離《へいのうぶんり》の構造《こうぞう》",
            discipline: .classicalJapaneseHistory,
            tags: ["#人文/歴史因果/中世近世史", "#太閤検地", "#兵農分離", "#要補強"],
            currentStage: .s3TripleAudit,
            masteryLevel: .l1JargonEcho,
            targetAudience: .highSchoolPeer,
            coreThesis: "統一基準の石高制と一地一作人による中世的「職」の解体、さらに刀狩りによる武装解除を連動させることで、荘園制を終わらせ集権的な身分・軍役統治を構築した。",
            markdownDraft: l1Draft,
            modelPlainDraft: modelDraft,
            boundaryCounterexample: "太閤検地によって全国すべての地域で即座かつ完全に兵農分離・俸禄制（蔵米知行）が貫かれたわけではない。薩摩藩の「外城制（麓集落に住み平常は農耕を行う郷士）」や仙台藩・肥後藩などの「地方知行」の存続に見られるように、外様大名領や辺境では中世的在地支配の要素が近世を通じ残存した。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 301),
                    documentTitle: "天正16年 刀狩令（秀吉朱印状）",
                    chapterLabel: "第1条・第2条の趣意",
                    pageNumber: 1588,
                    highlightedText: "諸国百姓、刀・わきざし・弓・やり・てっぽう其外武具のたぐい所持候事、かたく御停止候。その子細は、いらざる道具をあいたくわへ、年貢所当を難渋せしめ、自然一揆を企て…",
                    userMarginNote: "「いらざる武具を持って年貢を渋り一揆を起こすな」と理由を直截に書いているのが面白い。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 302),
                    documentTitle: "天正19年 人掃令（身分統制令）",
                    chapterLabel: "奉公人・町人・百姓の移動禁止",
                    pageNumber: 1591,
                    highlightedText: "在々百姓等、田畠を打ち捨て、あるいはあきない、あるいは賃仕事に出る輩これあらば、その身は申すに及ばず地下中御成敗たるべき事。",
                    userMarginNote: "刀狩りで武器を取り上げ、さらに人掃令で転業・逃散を禁じることで初めて兵農分離が固定した。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -4)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 303),
                    documentTitle: "天正《てんしょう》十九年 秀吉《ひでよし》身分統制令《みぶんとうせいれい》",
                    chapterLabel: "奉公人・侍・百姓の転身禁止（3か条）",
                    pageNumber: 1,
                    highlightedText: "一、奉公人《ほうこうにん》、侍《さむらい》、中間《ちゅうげん》、小者《こもの》、あらしこに至るまで、当秋《とうしゅう》より町人《ちょうにん》・百姓《ひゃくしょう》に罷りなるべからざる事。",
                    userMarginNote: "「太閤検地（土地と米の一元化）＋刀狩令（武装解除）＋身分統制令（転職禁止）」の3点セットで中世の職の体系が幕を閉じる。",
                    accentCategory: .contrast,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3)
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
                    readabilityScore: 28.0,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -2)
                )
            ],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 301),
                    sourceDomainThing: "ローカル通貨と下請け多重構造の企業を「全国共通ポイント＋直接雇用台帳＋警備部と生産部の分業」へ統合すること",
                    mappingExplanation: "支社ごとに違う尺度（ローカル枡）と多重ピンハネを廃止し、全拠点の生産力を単一指標（石高）で見える化したことで初めて中央からの統一配置が可能になった。",
                    breakingBoundary: "現代企業の分業と違い、太閤検地〜江戸の身分統制は職業選択の自由や居住移転を原則凍結する強権的な身分固定を伴った。",
                    resonanceScore: 0.87
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 302),
                    sourceDomainThing: "戦時中の民兵村（農民兼兵士）から、武器を取り上げて都市駐屯の職業軍隊と定住農村に分け直した改革",
                    mappingExplanation: "農民から武器を没収すれば反乱（一揆）を鎮圧しやすくなり、城下町へ武士を集住させれば大名からの呼び出しに即応できるうえ、土地への土着独立心も断ち切れる。",
                    breakingBoundary: "薩摩藩の郷士のように国境防衛や財政事情からあえて半農半士の在地武士を残した地域もあり、100%画一的な移行ではなかった。",
                    resonanceScore: 0.90
                )
            ],
            oralSessions: [
                OralSession(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 9, item: 301),
                    conceptId: cid,
                    recordedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -2),
                    durationSeconds: 40.3,
                    transcript: "太閤検地は全国でバラバラだった桝のサイズを京桝に統一して、実際に畑を耕している人の名前を検地帳に1対1で記録した政策です。これで中間の権利者を整理して石高という米の基準で年貢も軍役も測れるようになりました。えっと、地方知行が残った薩摩などの例外とどう繋がるかが少し言葉に詰まりました。",
                    moraePerMinute: 289.0,
                    normalizedWaveformSamples: SeedBuilderSupport.makeOralWaveform(seed: 301, hesitationSeconds: [29.0], duration: 40.3),
                    hesitationMarkers: [
                        OralHesitationMarker(
                            id: SeedBuilderSupport.uuid(namespace: ns, category: 8, item: 301),
                            secondOffset: 29.0,
                            durationSeconds: 1.4,
                            reasonLabel: "兵農分離の例外（地方知行・郷士）の説明で小休止"
                        )
                    ],
                    detectedJargonCount: 2,
                    fluencyScore: 73.5
                )
            ],
            lastReport: report,
            isPinned: false,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -2)
        )
    }

    // MARK: - 4. 明治憲法体制における統帥権の独立（L0 / S1）

    private func buildSupremeCommandIndependenceConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 4)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 401),
            title: "明治憲法11条（統帥権）と55条（国務大臣輔弼）の隙間",
            causalQuestion: "大日本帝国憲法のどの設計上の隙間が、内閣総理大臣から軍の作戦指揮に口を出す権限を奪いましたか？",
            expectedKeywords: ["11条", "帷幄上奏", "国務", "統帥", "内閣"],
            isSatisfied: false
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 402),
            title: "なぜ元々は「政党による軍の私物化を防ぐ」はずの制度が暴走したのか",
            causalQuestion: "明治元勲（伊藤博文・山県有朋ら）が意図した統帥権独立と、昭和期に「統帥権干犯」という攻撃兵器に転じた決定的な環境変化は何ですか？",
            expectedKeywords: ["元老", "調整役", "政党内閣", "軍部大臣現役武官制", "歯止め"],
            isSatisfied: false
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 403),
            title: "ロンドン海軍軍縮条約（第12条編成権との衝突境界）",
            causalQuestion: "1930年のロンドン軍縮会議では、なぜ「兵力量の決定（12条：政府の責任）」と「用兵作戦（11条：軍の責任）」の境界線が大問題になったのですか？",
            expectedKeywords: ["編成権", "12条", "干犯", "予算", "境界"],
            isSatisfied: false
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 404),
            title: "二・二六事件後の「軍部大臣現役武官制の復活」が果たした役割",
            causalQuestion: "1936年に広田弘毅内閣が軍部大臣現役武官制を復活させたことで、なぜ事実上「軍の同意なしに内閣を1日も維持できない」状態が完成したのですか？",
            expectedKeywords: ["宇垣内閣", "流産", "推薦拒否", "陸海軍", "拒否権"],
            isSatisfied: false
        )

        let modelDraft = """
        ### 「元老という人間接着剤」が消えた後に露呈した、憲法上の二元権力バグ
        現代の日本や民主国家では、内閣総理大臣が自衛隊や軍の最高指揮官であり、軍は政府の命令に従います（文民統制・シビリアンコントロール）。ところが大日本帝国憲法では、**「政治（国務）」は内閣が担当し、「軍の指揮（統帥）」は天皇に直結した参謀本部・軍令部が担当する**という、2つの独立した縦割りルートが作られました。

        #### ① なぜ最初から「軍を政府の外に置いた」のか？
        明治の指導者たちは当初、「もし将来、自由民権派の政党が内閣を握ったとき、党派争いのために軍隊を私物化されたら困る」と考え、ドイツ（プロイセン）を手本に軍の作戦権（11条）を内閣の関与から切り離しました（**統帥権の独立**・**帷幄上奏**）。明治時代の間は、伊藤博文や山県有朋といった「元老」が政府と軍の両方に強い影響力を持っていたため、この2つの歯車が噛み合っていました。

        #### ② 歯止め崩壊の因果連鎖：軍部大臣現役武官制＋元老の退場
        ところが明治の元老たちが世を去り、議会と軍部の利害を調整する「上位の調停者」がいなくなると、憲法の構造欠陥が一気に牙をむきます。
        1. 軍は「作戦に関することは総理大臣に相談せず天皇へ直接報告できる（帷幄上奏）」ため、内閣が勝手に軍の作戦や現地での拡大行動（満洲事変等）を止められません。
        2. さらに「陸軍大臣・海軍大臣は現役の将官から選ばなければならない（**軍部大臣現役武官制**）」というルールがあるため、内閣が軍に逆らう政策をとろうとすると、軍が大臣を出さずに引き揚げて**内閣自体をいつでも総辞職・崩壊させられる拒否権**まで握っていました。

        #### ③ 境界論点：11条（統帥権）と12条（編成権）のせめぎ合い
        本来、憲法12条の「軍隊の規模や予算（編成）」は内閣の責任範囲と解釈されていましたが、1930年のロンドン海軍軍縮条約で浜口内閣が軍部の反対を押し切って条約に調印した際、野党や軍強硬派は「兵力の数を決めることも11条の統帥権の侵害（統帥権干犯）だ！」と攻撃を仕掛けました。この論争によって軍の自律性が際限なく拡張され、以後の政党政治の衰退と暴走を招く決定的契機となりました。

        #### ④ 近現代史論述・公民科での典型的な落とし穴
        1. **「最初から議会に軍事権が全くなかった」と誤読する**：憲法67条・71条で議会には軍事予算の審議権があり、伊藤博文自身も『憲法義解』で第12条の編成権は内閣輔弼の対象と記していた。破綻の真因は11条の曖昧な境界と「軍部大臣現役武官制」「帷幄上奏」の慣行拡大にある。
        2. **戦後の「文民統制（シビリアン・コントロール）」との対比が曖昧**：日本国憲法第66条2項の「内閣総理大臣その他の国務大臣は、文民でなければならない」が、なぜ戦前の軍部大臣現役武官制の裏返しとして設けられたかまで結ぶと一気に因果が閉じる。
        """

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "明治憲法体制における統帥権の独立",
            rubyTitle: "明治憲法体制《めいじけんぽうたいせい》における統帥権《とうすいけん》の独立《どくりつ》",
            discipline: .classicalJapaneseHistory,
            tags: ["#人文/歴史因果/近代立憲史", "#大日本帝国憲法", "#統帥権", "#未着手"],
            currentStage: .s1SourceExcerpt,
            masteryLevel: .l0Unstarted,
            targetAudience: .highSchoolPeer,
            coreThesis: "国務（55条）と統帥（11条）を二元分離した明治憲法構造が、元老という人的調停者の喪失と軍部大臣現役武官制と結びつき、昭和期の文民統制不能をもたらした。",
            markdownDraft: "",
            modelPlainDraft: modelDraft,
            boundaryCounterexample: "大日本帝国憲法第11条（統帥権）と第12条（編制権＝本来は国務大臣の輔弼対象）の間には憲法正文上の境界が存在した。大正デモクラシー期（原敬内閣等）には政党側が第12条や軍部大臣の文官・予備役拡大（1913年改正）をテコに軍への統制を試みたが、元老の消滅と1936年（広田内閣）の現役武官制復活により法的・政治的歯止めが完全に失われた。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 401),
                    documentTitle: "大日本帝国憲法 第11条・第12条・第55条",
                    chapterLabel: "天皇大権と国務大臣の輔弼",
                    pageNumber: 11,
                    highlightedText: "第11条 天皇ハ陸海軍ヲ統帥ス。 / 第12条 天皇ハ陸海軍ノ編制及常備兵額ヲ定ム。 / 第55条 国務各大臣ハ天皇ヲ輔弼シ其ノ責ニ任ス。",
                    userMarginNote: "11条だけが「内閣（55条）」から切り離されて解釈されたのが制度的発火点。美濃部達吉の天皇機関説は12条を内閣側に留めようとした。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -2)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 402),
                    documentTitle: "伊藤博文『憲法義解』第11条・第12条注釈",
                    chapterLabel: "統帥大権と国務大臣の輔弼範囲",
                    pageNumber: 24,
                    highlightedText: "兵馬の統一は至尊の大権に専属し、帷幄の機務は議会の干渉を許さず。然れども編制及び予算の如きは国務大臣の輔弼により議会の協賛を要するものとす。",
                    userMarginNote: "起草者の伊藤博文自身は12条（軍の規模・予算）を政府と議会の側へ残すつもりだった歴史の皮肉。",
                    accentCategory: .contrast,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 403),
                    documentTitle: "明治22年 内閣官制 第7条（帷幄上奏権）",
                    chapterLabel: "軍機軍令《ぐんきぐんれい》の総理大臣経由免除",
                    pageNumber: 7,
                    highlightedText: "事ノ軍機軍令ニ係リ奏上スルモノハ天皇ノ旨ニ依リ之ヲ内閣ニ下付セラルルノ件ヲ除ク外、陸軍大臣海軍大臣ヨリ内閣総理大臣ニ報告スベシ。",
                    userMarginNote: "「内閣総理大臣を通じてではなく、参謀総長・軍令部長が直接天皇へ上奏し、事後報告だけで済む」制度上のバイパス回路。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 401),
                    sourceDomainThing: "「社長（内閣）」と「警備隊長（参謀本部）」が同じオーナー（天皇）に別々に直属し、社長が警備隊の配置変更に一切口出しできない会社組織",
                    mappingExplanation: "創業者（元老）が存命中は社長と警備隊長のケンカを裏で仲裁できたが、創業者が亡くなった後は、さらに「警備部の推薦がなければ役員会を開けない（現役武官制）」規定と重なり、警備隊が会社全体の予算と方針を乗っ取る構造になった。",
                    breakingBoundary: "民間会社は株主総会で定款を即時変更できるが、明治憲法（欽定憲法）は天皇の発議のみによる極めて硬直な改正手続（第73条）であり、一度も改正されないまま運用解釈が肥大化した。",
                    resonanceScore: 0.91
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 402),
                    sourceDomainThing: "「予算を決める財務課（議会・内閣）」と「運転ルールに誰も口出しさせない高速列車（統帥部）」",
                    mappingExplanation: "「何両編成にするか（12条）」まで運転士側が「それも安全運転の専権事項（11条）だ」と主張し始め、さらに乗務員の派遣拒否（現役武官制）で会社を止められるようにした瞬間、ブレーキが完全に消えた。",
                    breakingBoundary: "現実の日本軍内部でも陸軍と海軍で統帥部同士が対立し、全体統合の最高司令官（天皇）も立憲君主的慣行から直接拒否権を行使しにくかった「無責任の体系」が存在した。",
                    resonanceScore: 0.93
                )
            ],
            oralSessions: [],
            lastReport: nil,
            isPinned: false,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -2),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
        )
    }

    // MARK: - 四阶渐进苏格拉底对话阶梯（全 4 概念 × T0~T3）

    /// 构建本学科全部 4 个概念对应的 T0–T3 四阶苏格拉底追问梯。
    ///
    /// 【业务意图】：为日本大学入学考试古文与日本史论述学习者提供直击「叙事视角助动词、职的重层支配、兵农分离边界、统帅权制度缺陷」的渐进追问。
    /// 【边界条件】：为每个概念生成 4 个阶梯（共 16 题）确定性 UUID，绝不与其他学科冲突。
    /// 【副作用说明】：纯内存值对象构造，无副作用。
    public func buildSocraticLadders() -> [SocraticPrompt] {
        let c1 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 1)
        let c2 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 2)
        let c3 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 3)
        let c4 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 4)

        return [
            // 概念1: 助動詞「き・けり」の語り手視点
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 601),
                conceptId: c1,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "平安時代の古文では「き」も「けり」も教科書で過去を表すと言われますが、なぜ『土佐日記』や日記文学では「見し・聞きし（き）」が多く、『竹取物語』の冒頭は「ありけり（けり）」で始まるのですか？",
                hintExample: "どちらも昔のことを話しているのに、話している人の『カメラの位置』が現場の内部にあるか、遠く外から語っているかが違います。",
                instantRevealAnswer: "『き』は語り手がその場に立ち会って直接目撃・体験した生々しい回想を表すのに対し、『けり』は直接体験していない出来事や昔話を一歩引いて『そういうことがあったそうだ』と伝聞的に語るカメラ位置の違いを表します。",
                rampVerificationQuestion: "物語の地の文の中で普段ずっと『〜けり』だったのに、突然『〜き（し）』に変わったとき、読み手はどう受け取るべきですか？"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 602),
                conceptId: c1,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "「けり」の語源が「来《き》＋あり」だとすると、現代語の「〜た」よりも、実はどんな瞬間（ハッとする心理）が一番元の意味に近いのですか？",
                hintExample: "ずっと前から春は来ていた（来あり）のに、梅が咲くのを見て『ああ、もう春が来ていたのだなあ！』と今気づく感情です。",
                instantRevealAnswer: "『来＋あり（今まで続いて目の前に存在している）』から生まれたため、話し手がそれまで気付いていなかった事実にハッと出会った瞬間の『なんと〜だったのだなあ（詠嘆・気づき）』が『けり』の核となる感覚です。",
                rampVerificationQuestion: "「詠嘆のけり」と「過去のけり」を別の無関係な2単語として丸暗記しなくて済む理由を一文にしてみてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 603),
                conceptId: c1,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "会話文や和歌に出てくる「花の色はうつりにけりな」のような『けり』を、機械的に「花の色はもう色あせてしまった（過去完了）」と訳すより優れている読解はどちらですか？",
                hintExample: "鏡や花を『今まさに』目の前で見て、時の流れに気づいた心の動きを訳に映します。",
                binaryChoiceOptions: [
                    "『なんとまあ、いつの間にか虚しく色あせてしまっていたのだなあ』と、目の前でハッと気づいた現在の詠嘆として訳す",
                    "会話文中の『けり』はすべて昨日以前の完了事項しか表さないため、必ず『昨日は〜したそうだ』と伝聞過去で訳す"
                ],
                instantRevealAnswer: "会話や和歌の『けり』を単なる過去の『〜た』にしてしまうと、今目の前で気づいて感動している臨場感が消えて意味を取り違えます。原則として会話・和歌は気づき・詠嘆（〜だったのだなあ）を第一候補にします。",
                rampVerificationQuestion: "助動詞『き』の未然形「せ（〜せば…まし）」・連体形「し」・已然形「しか」と、カ変・サ変への特殊な付き方を思い出してみましょう。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 604),
                conceptId: c1,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "『男もすなる日記といふものを…』の「なる」と、「昔、男ありけり」の「けり」はどちらも『〜そうだ』と聞きますが、文法的には何が決定的に違うのですか？",
                hintExample: "一つは『声・噂を耳で聞いて推定する（伝聞推定のなり＝終止形接続）』、もう一つは『語り手・気づき（連用形接続のけり）』です。",
                binaryChoiceOptions: [
                    "『なり（終止形接続）』は音や噂を耳にして行う伝聞推定であり、『けり（連用形接続）』は伝承の語り口または気づき・詠嘆で接続と語源が異なる",
                    "『なり』と『けり』は全く同じ単語の平安初期と末期の表記揺れに過ぎない"
                ],
                instantRevealAnswer: "終止形接続の『なり（音あり）』は聴覚情報に基づく伝聞・推定（『〜という噂だ・〜の音がする』）であり、連用形接続の『けり（来あり）』は歴史的遠近感や発見を表すため、入試読解では接続形（終止か連用か）で見分けるのが境界線です。",
                rampVerificationQuestion: "『すなる（サ変終止形＋なり）』と『しけり／ありけり』を見分けるときの確認手順を1行で言えますか？"
            ),
            // 概念2: 御恩と奉公から見る荘園公領制
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 611),
                conceptId: c2,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "平安時代の開発領主（地方の有力農民・武士）が、せっかく自分で開拓した土地をわざわざ京都の有力貴族や大寺社へ「寄進」したのは、損をして土地を手放すためですか？",
                hintExample: "地方の役人（国司）が重い税金や土地没収でいじめてくるとき、誰の『名前と傘』を借りれば国司の役人を追い返せましたか。",
                instantRevealAnswer: "土地を丸ごと捨てたのではなく、名目上の最高権利（本家職・領家職）と一部の年貢だけを京都の権力者へ差し出して『不輸・不入の権』という傘を借り、現地の実際支配権（預所職・下司職）はしっかり自分（開発領主）の手元に残す戦略でした。",
                rampVerificationQuestion: "中世の土地を『一人の絶対所有権』ではなく『重層的な職《しき》のシェア』と呼ぶ理由を1文にしましょう。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 612),
                conceptId: c2,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "鎌倉幕府が置いた「地頭（じとう）」が荘園の中へ送り込まれたあと、なぜ貴族（荘園領主）と地頭のあいだで年貢をめぐる泥沼のケンカが頻発したのですか？",
                hintExample: "京都にいる貴族と、刀と弓を持って現地で農民を直接握っている武士（地頭）の力関係を比べます。",
                instantRevealAnswer: "地頭は幕府から『治安維持・年貢徴収の請負』という強い職を保証されて現地へ乗り込みましたが、年貢を取り立てる実力を持つうちに『京都へ送る分を横領（年貢対捍）して自分の領地化したい』と動き出し、領主との対立が激化しました。",
                rampVerificationQuestion: "『本領安堵』と『新恩給与』が御家人の立場（旧来からの権利保証 vs 新規の職付与）にどう繋がるか説明してください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 613),
                conceptId: c2,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "地頭による年貢未納（対捍）の争いに手を焼いた荘園領主が、最終的に「下地中分（したじちゅうぶん）」という解決策を受け入れた最大の背景はどちらですか？",
                hintExample: "同じ1枚の田んぼの年貢を毎年半分ずつ分ける契約だと、現地にいる地頭に毎年ごまかされて一円も届きません。",
                binaryChoiceOptions: [
                    "同じ土地から年貢を分け合う関係（重層支配）を諦め、土地そのものを物理的に半分こして『完全に別の独立領地』に割り切った方が残りの半分を確実に守れるから",
                    "鎌倉幕府が御成敗式目で全国すべての荘園領主の土地没収を命じたため、領主が土地を手放すしかなくなったから"
                ],
                instantRevealAnswer: "地頭請（請負定額制）すら守られないため、領主は『田んぼそのものを東と西で真っ二つに線引きし、半分を完全に地頭へ渡す代わりに残り半分への地頭の口出しを一切禁じる』下地中分を選びました。これが武士の一円支配（後の戦国大名の領地）へ繋がります。",
                rampVerificationQuestion: "下地中分が中世の『職の体系（1つの土地に複数権利者が重なる）』を壊していく最初の一撃になった理由を一言で答えてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 614),
                conceptId: c2,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "「平安末期〜鎌倉時代の日本は、全国の土地が100%貴族・寺社の私有荘園で覆い尽くされていた」というイメージにはどんな歴史事実上の見落としがありますか？",
                hintExample: "国司が治める公の領地である『国衙領（公領）』も、荘園と同じ『職の体系』で並存していました。",
                binaryChoiceOptions: [
                    "実際には貴族の私有荘園と国司支配の国衙領（公領）が全国のほぼ半分ずつ併存して『荘園公領制』を形作っていた",
                    "鎌倉幕府が開かれた1192年時点で、日本全国の公領は一晩ですべて源頼朝の私有荘園へ書き換わっていた"
                ],
                instantRevealAnswer: "中世の土地制度は荘園だけではなく『公領（国衙領）』もほぼ同規模で存続し、国司の知行国や在庁官人も『職』として権利を持っていました。両者が同じ原理で並存した構造こそ『荘園公領制』の正確な姿です。",
                rampVerificationQuestion: "『新補地頭（承久の乱後に増設）』への報酬が『11町につき1町＋段別5升』と明記された意義を考えてみてください。"
            ),
            // 概念3: 太閤検地と兵農分離の構造
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 621),
                conceptId: c3,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "豊臣秀吉が全国で同じ物差し（6尺3寸の竿と京桝）を使って「実際に田んぼを耕している1人の農民の名前（一地一作人）」を検地帳へ書き込んだことで、中世の複雑な土地制度はどう壊れたのですか？",
                hintExample: "それまでは1つの田んぼに本家・領家・名主・作人など何重にも年貢を取る中間権利者がぶら下がっていました。",
                instantRevealAnswer: "検地帳に現実の耕作者だけを年貢納入者として登録（一地一作人）することで、中間に挟まっていた重層的な権利（職・中間搾取）を一掃し、『領主と直接の百姓が1対1で結びつく』近世の一元的な土地支配へ作り変えました。",
                rampVerificationQuestion: "「京桝への統一」と「一地一作人」がそれぞれ何を揃えた政策なのか1文で繋げてみてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 622),
                conceptId: c3,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "「石高制（こくだかせい）」によって土地の力をすべて『お米何石分か』という数字に換算したことが、なぜそのまま『軍隊の動員システム（大名の軍事力）』と直結できたのですか？",
                hintExample: "以前は土地の広さやお金の単位（貫高）が地方ごとにバラバラで、『1万石の大名なら鉄砲何丁・兵士何人』という共通見積りができませんでした。",
                instantRevealAnswer: "全国すべての土地を玄米の生産能力（石高）という共通通貨で測り直すことで、『20万石の大名には石高に応じた軍役（兵士・武器の数）を課す』という透明かつ一元的な全国動員システムが初めて可能になりました。",
                rampVerificationQuestion: "石高の計算で、畑や屋敷地までお米の『石』に換算（石盛）した理由は何ですか？"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 623),
                conceptId: c3,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "太閤検地だけでなく「刀狩令」と「人掃令（身分統制令）」をセットで打ち出すことで初めて「兵農分離」が完成した理由はどちらですか？",
                hintExample: "土地に農民を名指ししても、その農民が刀を持って一揆を起こしたり、勝手に城下町へ引っ越して武士や商人に転職できたら計画が崩れます。",
                binaryChoiceOptions: [
                    "検地で年貢負担者を確定し、刀狩で武装を奪って農民を非軍事化し、身分統制令で転職・逃散を禁じることで初めて武士（城下町）と農民（村）の移動を遮断できたから",
                    "刀狩で集めた鉄をすべて農民の新しいクワに作り替えて配ることで、農業収穫量を10倍にするためだったから"
                ],
                instantRevealAnswer: "中世までは『戦があれば槍を取る武装農民（地侍）』が珍しくありませんでした。検地（土地固定）＋刀狩（非武装化）＋身分統制令（転職禁止）の3点が揃って初めて、城下町で俸禄をもらう専業武士と農村で年貢を出す専業百姓が制度上完全に分離しました。",
                rampVerificationQuestion: "刀狩令の原文に『いらざる武具を蓄え、年貢を難渋せしめ、一揆を企て…』と書かれている直截な狙いを一言にしてみましょう。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 624),
                conceptId: c3,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "「兵農分離によって江戸時代には日本全国の武士が100%城下町へ集住し、農村に住みながら土地を直接治める武士はいなくなった」と言い切ると減点されるのはなぜですか？",
                hintExample: "中央から遠い外様の大藩（薩摩・仙台・土佐など）では、防備の都合や旧家臣の反発から例外制度が長く残りました。",
                binaryChoiceOptions: [
                    "薩摩藩の『外城制（郷士）』や仙台・土佐藩などの一部では、武士が農村に居座って農業や直接支配を続ける『地方知行』が例外的に残ったから",
                    "江戸時代になってからも、関ヶ原の戦いまでは石田三成以外のすべての大名が石高制を拒否していたから"
                ],
                instantRevealAnswer: "歴史の大変革も地域差と妥協の産物です。とくに中世的在地勢力が強かった辺境の外様大藩（薩摩藩の郷士制や仙台・土佐藩の地方知行）では、城下町集住と蔵米知行（俸禄制）への移行が不徹底な『半農半士』的構造が幕末まで存続しました。",
                rampVerificationQuestion: "歴史論述で『原則としての構造変化』と『地域的例外（地方知行・郷士）』の両面を書くとなぜ説得力が増すのですか？"
            ),
            // 概念4: 明治憲法体制における統帥権の独立
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 631),
                conceptId: c4,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "大日本帝国憲法では「大臣が天皇を助けて責任を負う（第55条・輔弼）」と書いてあるのに、なぜ内閣総理大臣が軍部の軍事作戦を止められなくなったのですか？",
                hintExample: "憲法第11条の『天皇ハ陸海軍ヲ統帥ス』の解釈として、総理大臣を通さず直接天皇へ上奏できる別のパイプラインが作られてしまいました。",
                instantRevealAnswer: "第11条の『統帥権（軍を動かす作戦指揮権）』は政党政治（内閣や議会）の干渉から独立し、天皇に直属する参謀総長・軍令部長だけが輔佐するという『統帥権の独立』の慣行・官制（帷幄上奏権）が確立されたため、内閣は作戦命令へ口を出せない二元構造に陥りました。",
                rampVerificationQuestion: "『第55条の国務大臣ルート』と『第11条の統帥権ルート（帷幄上奏）』が天皇の前で二股に分かれた構造を一文で表してください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 632),
                conceptId: c4,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "さらに内閣が軍に逆らう政策を打ち出すと、なぜ軍部が「大臣を出さない・辞めさせる」だけで簡単に内閣を丸ごと潰せてしまったのですか？",
                hintExample: "陸軍大臣・海軍大臣に『民間人や退役した元将軍』を任命できない特別なルール（軍部大臣現役武官制）を思い出してください。",
                instantRevealAnswer: "軍部大臣現役武官制のもとでは現役の大将・中将しか陸海軍大臣になれないため、軍部が意に沿わない内閣を潰したければ『現役大臣を引き揚げて後任を出さない』だけで内閣が組閣・存続不能になり、軍が内閣への事実上の生殺与奪権（拒否権）を握りました。",
                rampVerificationQuestion: "1913年の山本権兵衛内閣で予後備役にも広げたのに、なぜ1936年（広田弘毅内閣）に再び現役武官制が復活したか繋がりますか？"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 633),
                conceptId: c4,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "1930年のロンドン海軍軍縮条約で起きた「統帥権干犯（かんぱん）問題」が日本の憲政史上極めて重大な転換点になった理由はどちらですか？",
                hintExample: "本来、兵力の『数や予算（憲法12条の編成権）』と『作戦指揮（11条の統帥権）』は区別されていました。",
                binaryChoiceOptions: [
                    "本来は内閣の責任範囲とされていた『第12条の兵力量決定（編成権）』まで第11条の統帥権に含めて内閣を攻撃し、軍部の権限が際限なく膨張したから",
                    "ロンドン条約の調印によって大日本帝国憲法から第11条そのものが削除され、議会がすべての軍事指揮権を直接握ったから"
                ],
                instantRevealAnswer: "伊藤博文の『憲法義解』でも第12条（常備兵額と予算＝編成）は内閣の輔弼・議会の協賛対象と解釈されていましたが、浜口雄幸内閣が軍令部の反対を押し切って調印した際、野党や軍強硬派が『編成決定も統帥権の侵害だ』と攻撃したことで軍部の政治介入が歯止めを失いました。",
                rampVerificationQuestion: "憲法11条（統帥）と12条（編成）の境界が崩れたことが、その後の満州事変や政党内閣終焉へどう繋がったか一言で言ってください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 634),
                conceptId: c4,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "「戦前の軍部大臣現役武官制や統帥権の独立による苦い教訓」の裏返しとして、現在の日本国憲法（第66条2項）にはどんな決定的な歯止めの一文が書き込まれていますか？",
                hintExample: "内閣総理大臣や防衛大臣を含めたすべての国務大臣の資格要件に関する有名な条文です。",
                binaryChoiceOptions: [
                    "第66条2項の『内閣総理大臣その他の国務大臣は、文民でなければならない』という文民統制（シビリアン・コントロール）の明文化",
                    "第66条2項の『防衛大臣は必ず現役自衛官の将官から選出しなければならない』という規定"
                ],
                instantRevealAnswer: "大日本帝国憲法では明文上の『統帥と国務の分離』と現役武官制が政治に対する軍事の暴走を許したため、日本国憲法第66条2項では明文で全閣僚を『文民』に限定し、さらに第72条・73条で行政権を一元化して文民統制を制度化しました。",
                rampVerificationQuestion: "歴史的失敗（統帥権の独立）と現代憲法（66条2項の文民規定）を対比して1文で表現してみましょう。"
            )
        ]
    }
}
