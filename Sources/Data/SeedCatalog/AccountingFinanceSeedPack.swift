import Foundation

/// 【职责说明】：构造「簿記・財務会計」学科的全套高质量日语种子课程（減価償却とCFのズレ、貸倒引当金、のれんの会計処理、損益分岐点と限界利益率）。
/// 【设计模式】：具体抽象工厂 (Concrete Seed Factory)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)，将日商簿记・公认会计士核心机制转化为直觉因果链。
public struct AccountingFinanceSeedPack: SeedPackProtocol {
    public let discipline: StudyDiscipline = .accountingFinance
    private let ns: UInt32 = 300

    /// 初始化簿記・財務会計学科种子包工厂。
    ///
    /// 【业务意图】：以无状态插件实例向 `SeedCatalogAssembler` 提供财务会计课程构建能力。
    /// 【边界条件】：无外部状态依赖，线程安全。
    /// 【副作用说明】：无副作用。
    public init() {}

    /// 构建簿記・財務会計学科的学习合集元数据。
    ///
    /// 【业务意图】：生成财务会计合集的标题、双层语义标签、和算封面种子与时间轴。
    /// 【边界条件】：依赖确定性 UUID 与传入的参考日期偏移生成稳定记录。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public func buildDeck(referenceDate: Date) -> StudyDeck {
        StudyDeck(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 1, item: 1),
            title: "簿記・財務会計 損益と現金の力学",
            subtitle: "仕訳の暗記を超え「利益・資産・キャッシュ」のズレを立体解剖する",
            discipline: .accountingFinance,
            tags: [
                "#資格/会計財務",
                "#資格/会計財務/財務会計",
                "#資格/会計財務/管理会計",
                "#キャッシュフロー"
            ],
            coverSeed: 303,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -29),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
        )
    }

    /// 构建簿記・財務会計学科的 4 个深度概念单元。
    ///
    /// 【业务意图】：输出涵盖减值/CF差异、坏账准备、商誉与盈亏平衡点的 L1–L3 梯度教案样本。
    /// 【边界条件】：要求绑定合法 `deckId` 以保证仓储外键闭合。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public func buildConcepts(deckId: UUID, referenceDate: Date) -> [ConceptUnit] {
        [
            buildDepreciationCashFlowConcept(deckId: deckId, referenceDate: referenceDate),
            buildAllowanceDoubtfulConcept(deckId: deckId, referenceDate: referenceDate),
            buildGoodwillImpairmentConcept(deckId: deckId, referenceDate: referenceDate),
            buildBreakEvenLeverageConcept(deckId: deckId, referenceDate: referenceDate)
        ]
    }

    /// 构建簿記・財務会計学科的 12 节点无重叠概念图谱。
    ///
    /// 【业务意图】：按 4×3 安全网格排布会计概念、前提假设与反例边界的因果连线网络。
    /// 【边界条件】：空概念数组时仍安全生成图谱，节点绑定锚点自动退化为自由节点。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public func buildGraph(deckId: UUID, concepts: [ConceptUnit], referenceDate: Date) -> ConceptGraph {
        let depId = concepts.indices.contains(0) ? concepts[0].id : nil
        let allowId = concepts.indices.contains(1) ? concepts[1].id : nil
        let gwId = concepts.indices.contains(2) ? concepts[2].id : nil
        let cvpId = concepts.indices.contains(3) ? concepts[3].id : nil

        let nAccrual = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 1),
            conceptId: nil,
            title: "発生主義と費用収益対応",
            subtitle: "現金の動きと稼得期間を分離する核",
            positionX: SeedBuilderSupport.gridPoint(column: 0, row: 0).x,
            positionY: SeedBuilderSupport.gridPoint(column: 0, row: 0).y,
            masteryLevel: .l3TransferMastery,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "会計公準"
        )
        let nDep = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 2),
            conceptId: depId,
            title: "減価償却とCFのズレ",
            subtitle: "非資金費用と自己金融効果",
            positionX: SeedBuilderSupport.gridPoint(column: 1, row: 0).x,
            positionY: SeedBuilderSupport.gridPoint(column: 1, row: 0).y,
            masteryLevel: .l3TransferMastery,
            hasBlindSpotWarning: false,
            gapCount: 0,
            isPinnedPosition: true,
            groupLabel: "期間配分"
        )
        let nCapex = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 3),
            conceptId: nil,
            title: "設備投資支出（投資CF）",
            subtitle: "購入初年度のキャッシュ一括流出",
            positionX: SeedBuilderSupport.gridPoint(column: 2, row: 0).x,
            positionY: SeedBuilderSupport.gridPoint(column: 2, row: 0).y,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "キャッシュフロー"
        )
        let nAllow = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 4),
            conceptId: allowId,
            title: "貸倒引当金と評価勘定",
            subtitle: "将来損失の先取り計上と債権圧縮",
            positionX: SeedBuilderSupport.gridPoint(column: 0, row: 1).x,
            positionY: SeedBuilderSupport.gridPoint(column: 0, row: 1).y,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 1,
            groupLabel: "引当金"
        )
        let nWriteOff = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 5),
            conceptId: nil,
            title: "黒字倒産のメカニズム",
            subtitle: "利益計上と売掛金回収遅延の乖離",
            positionX: SeedBuilderSupport.gridPoint(column: 1, row: 1).x,
            positionY: SeedBuilderSupport.gridPoint(column: 1, row: 1).y,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "反例境界"
        )
        let nGoodwill = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 6),
            conceptId: gwId,
            title: "のれんの会計処理と減損",
            subtitle: "超過収益力の償却 vs 減損テスト",
            positionX: SeedBuilderSupport.gridPoint(column: 2, row: 1).x,
            positionY: SeedBuilderSupport.gridPoint(column: 2, row: 1).y,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: true,
            gapCount: 3,
            groupLabel: "企業結合"
        )
        let nIfrsDiff = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 7),
            conceptId: nil,
            title: "日本基準 vs IFRSの哲学差",
            subtitle: "費用配分の規律 vs 資産価値の即時反映",
            positionX: SeedBuilderSupport.gridPoint(column: 3, row: 1).x,
            positionY: SeedBuilderSupport.gridPoint(column: 3, row: 1).y,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: true,
            gapCount: 1,
            groupLabel: "国際基準比較"
        )
        let nCvp = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 8),
            conceptId: cvpId,
            title: "損益分岐点と限界利益率",
            subtitle: "固定費回収ラインと販売単価の感度",
            positionX: SeedBuilderSupport.gridPoint(column: 0, row: 2).x,
            positionY: SeedBuilderSupport.gridPoint(column: 0, row: 2).y,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 1,
            groupLabel: "管理会計"
        )
        let nOpLev = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 9),
            conceptId: nil,
            title: "営業レバレッジの諸刃の剣",
            subtitle: "固定費型ビジネスは不況時に赤字転落が速い",
            positionX: SeedBuilderSupport.gridPoint(column: 1, row: 2).x,
            positionY: SeedBuilderSupport.gridPoint(column: 1, row: 2).y,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "管理会計"
        )
        let nStepCost = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 10),
            conceptId: nil,
            title: "準固定費と関連範囲の限界",
            subtitle: "生産増で階段状に跳ね上がる固定費",
            positionX: SeedBuilderSupport.gridPoint(column: 2, row: 2).x,
            positionY: SeedBuilderSupport.gridPoint(column: 2, row: 2).y,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: true,
            gapCount: 1,
            groupLabel: "反例境界"
        )
        let nTaxShield = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 11),
            conceptId: nil,
            title: "タックスシールドの赤字無効境界",
            subtitle: "課税所得ゼロ以下では節税現金留保が消滅",
            positionX: SeedBuilderSupport.gridPoint(column: 3, row: 0).x,
            positionY: SeedBuilderSupport.gridPoint(column: 3, row: 0).y,
            masteryLevel: .l3TransferMastery,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "キャッシュフロー"
        )
        let nBadwill = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 12),
            conceptId: nil,
            title: "負ののれん発生益（特別利益）",
            subtitle: "時価純資産未満での買収差額とリストラ見込",
            positionX: SeedBuilderSupport.gridPoint(column: 3, row: 2).x,
            positionY: SeedBuilderSupport.gridPoint(column: 3, row: 2).y,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: false,
            gapCount: 1,
            groupLabel: "企業結合"
        )

        let nodes = [
            nAccrual, nDep, nCapex,
            nAllow, nWriteOff, nGoodwill,
            nIfrsDiff, nCvp, nOpLev, nStepCost,
            nTaxShield, nBadwill
        ]

        let edges = [
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 1),
                sourceNodeId: nAccrual.id,
                targetNodeId: nDep.id,
                relationType: .prerequisite,
                annotation: "投資支出を耐用年数の収益稼得期間へ按分"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 2),
                sourceNodeId: nCapex.id,
                targetNodeId: nDep.id,
                relationType: .contrast,
                annotation: "1年目の現金流出 vs 毎年の費用配分"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 3),
                sourceNodeId: nAccrual.id,
                targetNodeId: nAllow.id,
                relationType: .causal,
                annotation: "売上と同じ期に将来の回収不能リスクを費用化"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 4),
                sourceNodeId: nAllow.id,
                targetNodeId: nWriteOff.id,
                relationType: .causal,
                annotation: "PL上の利益と現金回収タイムラグが資金ショートを招く"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 5),
                sourceNodeId: nDep.id,
                targetNodeId: nGoodwill.id,
                relationType: .analogy,
                annotation: "無形資産の超過収益力を規則配分する日本基準の発想"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 6),
                sourceNodeId: nGoodwill.id,
                targetNodeId: nIfrsDiff.id,
                relationType: .contrast,
                annotation: "毎年定額で減らす日本基準 vs 価値毀損時に巨額減損するIFRS"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 7),
                sourceNodeId: nDep.id,
                targetNodeId: nCvp.id,
                relationType: .component,
                annotation: "減価償却費は典型的な固定費として損益分岐点を押し上げる"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 8),
                sourceNodeId: nCvp.id,
                targetNodeId: nOpLev.id,
                relationType: .causal,
                annotation: "高い限界利益率が損益分岐点超え後の急増益と急減益を生む"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 9),
                sourceNodeId: nCvp.id,
                targetNodeId: nStepCost.id,
                relationType: .counterexample,
                annotation: "操業度が生産能力限界を超えると固定費が階段状に増加"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 10),
                sourceNodeId: nDep.id,
                targetNodeId: nTaxShield.id,
                relationType: .counterexample,
                annotation: "営業赤字時には節税効果によるキャッシュ留保が消失"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 11),
                sourceNodeId: nGoodwill.id,
                targetNodeId: nBadwill.id,
                relationType: .contrast,
                annotation: "割高買収の資産計上 vs バーゲンパーチェスの一括利益計上"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 12),
                sourceNodeId: nWriteOff.id,
                targetNodeId: nOpLev.id,
                relationType: .analogy,
                annotation: "売掛金長期化も固定費過大も運転資金の脆さとして現れる"
            )
        ]

        return ConceptGraph(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 19, item: 1),
            deckId: deckId,
            title: "損益計算・貸借対照・キャッシュフロー連動図",
            layoutMode: .hierarchicalCausal,
            nodes: nodes,
            edges: edges,
            inkDrawingData: nil,
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
        )
    }

    // MARK: - 1. 減価償却とキャッシュフローのズレ（L3 / S5）

    private func buildDepreciationCashFlowConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 1)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 101),
            title: "なぜ購入年に一括費用にしないのか",
            causalQuestion: "1,000万円の機械を現金で買った年に全額費用計上しない理由を、費用収益対応から説明できますか？",
            expectedKeywords: ["収益", "稼ぐ", "期間", "歪む", "配分"],
            isSatisfied: true
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 102),
            title: "なぜ営業CF計算で減価償却費を足し戻すのか",
            causalQuestion: "「費用なのに現金が出ていかない」とは具体的にどういう資金の動きを意味し、なぜ税引前利益に足し戻すのですか？",
            expectedKeywords: ["現金流出", "非資金", "初年度", "差し引かれた", "足し戻す"],
            isSatisfied: true
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 103),
            title: "自己金融効果とタックスシールドの限界",
            causalQuestion: "減価償却が会社に現金を残す「自己金融効果」が機能しなくなる赤字局面や、キャッシュを生まない誤解の境界とは何ですか？",
            expectedKeywords: ["赤字", "法人税", "売上", "現金を生むわけではない"],
            isSatisfied: true
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 104),
            title: "定額法と定率法で変わらない「生涯総キャッシュ」",
            causalQuestion: "加速償却（定率法）を選ぶと初期の税金は減りますが、耐用年数トータルの償却総額・キャッシュ回収には何が起こりますか？",
            expectedKeywords: ["総額同じ", "前倒し", "時間価値", "後半増加"],
            isSatisfied: true
        )

        let modelAndDraft = """
        ### 「利益と現金がズレる」最大の仕掛け＝減価償却
        たとえばパン屋さんが500万円のオーブンを現金一括で買って、5年間パンを焼き続けるとします。もし買った1年目だけに500万円を全部費用に入れたら、**1年目は大赤字に見え、2〜5年目は機械代ゼロの大黒字に見えて実態が歪みます**。そこで会計では「機械が売上を稼ぎ出す5年間に、毎年100万円ずつ費用を小分けにして乗せる」ルールを採ります。これが**減価償却**です。

        #### ① なぜキャッシュフロー計算書で「足し戻す」のか？
        ここが最も大切な因果です。1年目にオーブン代500万円はすでにメーカーへ現金で払い終わっています（投資CFの流出）。2年目の帳簿では、現金の売上から材料費を引いたうえ、さらに**今年1円も現金が外に出ていない「減価償却費100万円」**を引いて利益を出します。
        つまり「今年の本当の現金増減」を知りたいときは、**お財布から出ていないのに利益計算上だけ差し引かれていた100万円を、もう一度足し戻す**必要があります。

        #### ② 節税効果（タックスシールド）のしくみ
        現金が出ていないのに費用として認められるため、課税対象の利益が100万円小さくなります。税率30%なら**毎年30万円分の税金支払いが減り、その分だけ現金が手元に留まります（自己金融効果）**。

        #### ③ 境界・注意点：「減価償却自体が現金を湧かせる」わけではない
        減価償却はあくまで「過去の支出を費用配分して社外流出（税金や配当）を抑える盾」に過ぎません。もし本業のパンが全く売れず赤字の状態なら、足し戻す元の現金収入も節税メリットも消滅するため、償却費があるからといって資金繰りが楽になるわけではありません。

        #### ④ 記述・口述試験での典型的な落とし穴
        1. **「償却費の計上でキャッシュが増える」と短絡する誤答**：あくまで「設備取得時にキャッシュは出ており、今期は出ていないのに利益から引かれている分を戻している」だけ。投資CFと営業CFの時間軸のズレを言及すること。
        2. **タックスシールド（節税効果）の計算漏れ**：黒字企業では「減価償却費 × 実効税率」だけ法人税のキャッシュアウトが実際に減る（純額で現金が手元に残る）点まで説明できると L3 レベルになる。
        """

        let rev1 = DraftRevision(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 101),
            versionNumber: 1,
            content: "減価償却は有形固定資産の取得原価を耐用年数にわたり費用配分する手続であり、費用収益対応の原則に基づく。非資金費用であるため間接法営業キャッシュフロー計算では税引前当期純利益に加算調整され、タックスシールドによる自己金融効果を生む。",
            audience: .highSchoolPeer,
            jargonCount: 6,
            readabilityScore: 42.0,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -20)
        )
        let rev2 = DraftRevision(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 102),
            versionNumber: 2,
            content: modelAndDraft,
            audience: .highSchoolPeer,
            jargonCount: 1,
            readabilityScore: 90.0,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -8)
        )

        let oralTranscript = """
        減価償却で利益と現金がズレる理由は、お金を払うタイミングと費用として記録するタイミングが意図的にずらされているからです。例えば500万円のオーブンを5年使うなら、買った初年度に現金は全額出ていきますが、損益計算書では「オーブンがパンを稼ぐ5年間に毎年100万円ずつ」費用を割り振ります。すると2年目以降は、現実のお財布から1円も出ていないのに利益から100万円が引かれています。だから手元に残った現金を逆算するときは、出ていないはずの100万円を利益へ足し戻します。さらに利益が圧縮された分だけ税金が軽くなるので、手元に現金が残りやすくなります。ただし本業の売上がゼロで赤字ならそもそも節税する利益がないので、減価償却自体がお金を生み出す魔法ではない点が境界線です。
        """

        let oralSession = OralSession(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 9, item: 101),
            conceptId: cid,
            recordedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -8),
            durationSeconds: 54.8,
            transcript: oralTranscript,
            moraePerMinute: 318.0,
            normalizedWaveformSamples: SeedBuilderSupport.makeOralWaveform(seed: 301, hesitationSeconds: [29.2], duration: 54.8),
            hesitationMarkers: [
                OralHesitationMarker(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 8, item: 101),
                    secondOffset: 29.2,
                    durationSeconds: 0.8,
                    reasonLabel: "足し戻しの接続整理"
                )
            ],
            detectedJargonCount: 1,
            fluencyScore: 94.0
        )

        let report = GapDiagnosticReport(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 5, item: 101),
            conceptId: cid,
            evaluatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -8),
            audience: .highSchoolPeer,
            readability: ReadabilityMetrics(
                totalCharacters: 642,
                sentenceCount: 15,
                averageSentenceLength: 42.8,
                kanjiRatio: 0.30,
                katakanaTermCount: 3,
                compoundKangoCount: 2,
                causalConnectorCount: 7,
                analogyMarkerCount: 2,
                boundaryMarkerCount: 2,
                plainJapaneseScore: 90.0
            ),
            jargonSuggestions: [],
            gaps: [],
            satisfiedCheckpointIds: [cp1.id, cp2.id, cp3.id],
            recommendedMastery: .l3TransferMastery,
            clarityScore: 93.0,
            causalClosureScore: 95.0,
            boundaryCompletenessScore: 90.0,
            overallFeynmanScore: 92.8,
            summaryFeedback: "パン屋のオーブンという身近な例から、非資金費用の足し戻し、タックスシールド、赤字時の限界まで一分の隙もなく説明できています。"
        )

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "減価償却とキャッシュフローのズレ",
            rubyTitle: "減価償却《げんかしょうきゃく》とキャッシュフローのズレ",
            discipline: .accountingFinance,
            tags: ["#資格/会計財務/財務会計", "#キャッシュフロー", "#L3達人"],
            currentStage: .s5OralRetention,
            masteryLevel: .l3TransferMastery,
            targetAudience: .highSchoolPeer,
            coreThesis: "資産購入時のキャッシュ一括流出と耐用年数にわたる費用配分の時間差が利益と現金を乖離させ、非資金費用の加算と節税分だけ手元資金が留保される。",
            markdownDraft: modelAndDraft,
            modelPlainDraft: modelAndDraft,
            boundaryCounterexample: "営業赤字で繰延税金資産も回収不能な企業ではタックスシールド（税負担軽減）が発動せず、減価償却による自己金融効果も「売上による現金流入」が存在しない限り現金増加には結びつかない。また定率法から定額法への変更等では利益は変わっても投資回収CF総額は変わらない。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 101),
                    documentTitle: "企業会計原則 損益計算書原則",
                    chapterLabel: "費用配分の原則と減価償却",
                    pageNumber: 34,
                    highlightedText: "固定資産の減価償却は、正規の減価償却の方法によって、その取得原価を当該資産の耐用期間にわたり各事業年度に規則的に配分する手続である。",
                    userMarginNote: "時価評価ではなく「原価の期間配分」である点が、資産の再調達時価とは連動しない核心理由。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -22)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 102),
                    documentTitle: "連結キャッシュ・フロー計算書等の作成基準",
                    chapterLabel: "営業活動によるキャッシュ・フロー（間接法）",
                    pageNumber: 12,
                    highlightedText: "税金等調整前当期純利益に、減価償却費その他の非資金損益項目を加減調整して営業キャッシュ・フローを算定する。",
                    userMarginNote: "「非資金費用だから現金を増やす」のではなく「利益を引くとき余計に引かれていた分を戻す」が正確な因果。",
                    accentCategory: .contrast,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -18)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 103),
                    documentTitle: "企業会計審議会 連結キャッシュ・フロー計算書等の作成基準",
                    chapterLabel: "第二 営業活動によるキャッシュ・フロー（間接法）",
                    pageNumber: 9,
                    highlightedText: "設備投資に伴う支出は投資活動によるキャッシュ・フローの区分に表示され、取得後の減価償却費は営業活動によるキャッシュ・フローの区分で当期純利益に加算調整される。",
                    userMarginNote: "現金が出ていく瞬間（投資CF）と費用化される瞬間（P/L→営業CF調整）の区分を明確に分ける根拠条文。",
                    accentCategory: .counterexample,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -16)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [rev1, rev2],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 101),
                    sourceDomainThing: "3年一括払いのパソコンを自分の家計簿で「毎月1万円使った気分」で均等割りにすること",
                    mappingExplanation: "銀行口座からお金が減ったのは買った初日だけ。でも毎月の家計実力を測るときは均等割りにして費用を引き、年末の預金残高を合わせるときは「今月は口座から減っていない均等割分」を戻して確認する。",
                    breakingBoundary: "家計簿では税金が減らないが、法人の減価償却は課税所得を減らすため、実際の現金社外流出（法人税）を少なくするリアルな資金留保効果がある。",
                    resonanceScore: 0.92
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 102),
                    sourceDomainThing: "5年間有効の通勤定期券を1日ごとの運賃へ割り戻して営業コストを測ること",
                    mappingExplanation: "現金は初日に出ていても、毎日の仕事成果と運賃コストを対応させるため1日分を帳簿に引く。財布の残高を確かめるときは、今日払っていない定期券分を足し戻す。",
                    breakingBoundary: "定期券の解約返戻金のように途中売却して簿価を上回れば「固定資産売却益」という非資金外の損益調整がCF計算書に加わる。",
                    resonanceScore: 0.89
                )
            ],
            oralSessions: [oralSession],
            lastReport: report,
            isPinned: true,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -22),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -8)
        )
    }

    // MARK: - 2. 貸倒引当金と発生主義・費用収益対応（L2 / S4）

    private func buildAllowanceDoubtfulConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 2)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 201),
            title: "なぜ回収不能が決まる前に費用計上するのか",
            causalQuestion: "相手が実際に倒産する翌期ではなく、売り上げた当期に貸倒見積額を費用にするのはなぜですか？",
            expectedKeywords: ["収益", "同じ期", "対応", "誇張", "適正"],
            isSatisfied: true
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 202),
            title: "評価性引当金と負債性引当金の違い",
            causalQuestion: "貸倒引当金はなぜ負債の部ではなく、売掛金の真下にマイナス表示される「評価勘定」なのですか？",
            expectedKeywords: ["誰かに払う", "資産", "回収見込", "控除", "マイナス"],
            isSatisfied: true
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 203),
            title: "期中償却と償却債権取立益",
            causalQuestion: "前期以前に「もう回収不能」として諦めた売掛金が今期ひょっこり入金されたとき、なぜ引当金を戻すのではなく収益（取立益）にするのですか？",
            expectedKeywords: ["すでに消滅", "過去の損失", "確定", "特別", "収益"],
            isSatisfied: false
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 204),
            title: "営業債権の貸倒繰入（販管費）と貸付金（営業外費用）の区分",
            causalQuestion: "なぜ同じ貸倒引当金繰入額でも、売掛金に対する繰入は「販売費及び一般管理費」に入り、関係会社への貸付金に対する繰入は「営業外費用」に分かれるのですか？",
            expectedKeywords: ["本業", "営業取引", "営業利益", "財務", "区分"],
            isSatisfied: true
        )

        let draft = """
        ### 「売れたけれど数％は取りっぱぐれる」を売上と同じ年に見積もる誠実さ
        掛け売り（後払い）で商品を100万円分売ったとき、過去のデータから「そのうち2%の2万円くらいは相手の倒産で回収できない」と分かっているなら、**売上を計上した今年のうちに、将来のロス2万円を「貸倒引当金繰入」として費用に引いておく**のが筋です。

        もし翌年に相手が倒産してから慌てて費用にすると、**1年目は偽りの大黒字、2年目は突然の大赤字**になって期間損益が歪みます。

        #### なぜ「借金（負債）」ではなく「資産からのマイナス（評価勘定）」なのか？
        退職給付引当金などは将来「従業員にお金を払う義務」だから負債です。対して貸倒引当金は誰かに支払う借金ではなく、**「帳簿上100万円と書いてある売掛金のうち、実質的な現金価値は98万円ですよ」と資産の価値を割り引いて見せる調整役**だからです。
        """

        let modelDraft = """
        ### 貸倒引当金が守る「2つの誠実さ（損益と資産価額）」
        後払いで販売すると、必ず一定の確率で回収不能（貸倒れ）が起きます。これを実際に潰れた年に費用処理すると、「売った年＝売上丸ごとプラス」「翌年＝売上ゼロで貸倒損失だけドカン」となり、**収益を生むためのリスクコストが収益と違う年度に計上されてしまいます**。

        #### ① 費用収益対応の完結＋資産の過大表示防止
        売上の年に合理的な貸倒見積額（たとえば過去実績率2%）を引当計上すれば、**損益計算書では「売上と回収リスク費用」が正しく同じ期に対応**し、同時に**貸借対照表では「100万円のうち本当に現金化できそうな正味98万円」**を正直に表示できます。

        #### ② なぜ負債ではないのか？（評価勘定の意味）
        修繕引当金や賞与引当金は将来の支払い義務ですが、貸倒引当金は「お金を払う義務」ではなく**「手持ちの受取権利が2万円分目減りしている見込み」**なので、売掛金から直接控除する評価性引当金に分類されます。

        #### ③ 境界・反例：過年度の償却債権を回収したケース＆過剰引当（利益操作）
        前期以前に「完全に回収不能」と切り捨てた債権が後日回収された場合は、前期の確定処理に対する臨時回復なので「償却債権取立益」という収益に計上します。また合理的な根拠なく引当金を厚く積む行為は「秘密積立金による利益圧縮」として会計監査上認められません。

        #### ④ 記述・口述試験での典型的な落とし穴
        1. **差額補充法と洗替法の混同**：期末に前期末残高をいったん戻入（貸倒引当金戻入＝収益または販管費控除）するのが洗替法、期末目標額との不足分だけを繰り入れるのが差額補充法。営業外収益と販管費の表示区分にも注意。
        2. **税法上の法定繰入率との違い**：税務上の損金算入限度額と、会計上の「発生主義・保守主義に基づく実態見積り」は別基準であるため、超過分には税効果会計（将来減算一時差異）が生じる。
        """

        let report = GapDiagnosticReport(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 5, item: 201),
            conceptId: cid,
            evaluatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3),
            audience: .highSchoolPeer,
            readability: ReadabilityMetrics(
                totalCharacters: 398,
                sentenceCount: 8,
                averageSentenceLength: 49.8,
                kanjiRatio: 0.33,
                katakanaTermCount: 2,
                compoundKangoCount: 2,
                causalConnectorCount: 4,
                analogyMarkerCount: 1,
                boundaryMarkerCount: 1,
                plainJapaneseScore: 81.0
            ),
            jargonSuggestions: [],
            gaps: [
                DetectedGap(
                    category: .boundaryFragility,
                    severity: 2,
                    title: "洗替法と差額補充法の差および過年度取立の境界が未記述",
                    explanation: "評価勘定と費用収益対応は明確ですが、すでに切り捨てた債権が戻ってきた場合や過度な見積り禁止の境界条件が抜けています。",
                    actionablePrompt: "前期に諦めた売掛金が返ってきた場合や、根拠なく多く積みすぎるとなぜ問題になるかを追記しましょう。",
                    highlightedSnippet: "資産の価値を割り引いて見せる調整役だからです。"
                )
            ],
            satisfiedCheckpointIds: [cp1.id, cp2.id],
            recommendedMastery: .l2CausalClosure,
            clarityScore: 84.0,
            causalClosureScore: 86.0,
            boundaryCompletenessScore: 60.0,
            overallFeynmanScore: 79.0,
            summaryFeedback: "評価性引当金の本質を「負債との対比」で説明できている点が極めて優秀です。境界例を補えば L3 に到達します。"
        )

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "貸倒引当金と発生主義・費用収益対応",
            rubyTitle: "貸倒引当金《かしだおれひきあてきん》と発生主義《はっせいしゅぎ》",
            discipline: .accountingFinance,
            tags: ["#資格/会計財務/財務会計", "#引当金", "#日商簿記"],
            currentStage: .s4SocraticRepair,
            masteryLevel: .l2CausalClosure,
            targetAudience: .highSchoolPeer,
            coreThesis: "後払い売上に伴う回収不能リスクを売上と同じ会計期間へ費用配分し、同時に売掛債権を正味回収可能価額へと実質評価する。",
            markdownDraft: draft,
            modelPlainDraft: modelDraft,
            boundaryCounterexample: "企業会計原則注解18の要件（将来発生の蓋然性・原因の当期発生・合理的見積り）を満たさない漠然としたリスクに対しては引当金計上自体が禁止される（利益操作の防止）。また過年度に貸倒損失確定済みの債権回収は引当戻入ではなく償却債権取立益として処理する。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 201),
                    documentTitle: "企業会計原則注解 注18（引当金について）",
                    chapterLabel: "引当金計上の4要件",
                    pageNumber: 48,
                    highlightedText: "将来の特定の費用又は損失であって、その発生が当期以前の事象に起因し、発生の可能性が高く、かつ、その金額を合理的に見積ることができる場合には、当期の負担に属する金額を当期の費用又は損失として引当金に繰入れ、当該引当金の残高を貸借対照表の負債の部又は資産の部に記載するものとする。",
                    userMarginNote: "4要件のいずれか1つでも欠けると「引当金」ではなく偶発事象（注記のみ）か剰余金処分へ落ちる。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -14)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 202),
                    documentTitle: "企業会計基準第10号 金融商品に関する会計基準",
                    chapterLabel: "債権の3区分と貸倒見積高の算定",
                    pageNumber: 28,
                    highlightedText: "債務者の財政状態及び経営成績等に応じて、一般債権（貸倒実績率法）、貸倒懸念債権（財務内容評価法・CF見積法）、破産更生債権等に区分して貸倒見積高を算定する。",
                    userMarginNote: "相手先の信用悪化度に応じて「統計的な割合」から「個別精密見積り」へ手法を切り替える合理性。",
                    accentCategory: .contrast,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -10)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 203),
                    documentTitle: "企業会計原則 注解 注18（引当金について）",
                    chapterLabel: "負債性引当金と評価性引当金の4要件",
                    pageNumber: 31,
                    highlightedText: "将来の特定の費用又は損失であって、その発生が当期以前の事象に起因し、発生の可能性が高く、かつ、その金額を合理的に見積ることができる場合には、当期の負担に属する金額を当期の費用又は損失として引当金に繰り入れる。",
                    userMarginNote: "4要件（①将来発生 ②当期以前の事象起因 ③発生可能性が高い ④合理的見積り可能）を暗記ではなく費用収益対応から導出する。",
                    accentCategory: .prerequisite,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -8)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [
                DraftRevision(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 201),
                    versionNumber: 1,
                    content: "貸倒引当金は債権の回収不能リスクに備え注解18に基づき設定する評価性引当金であり、洗替法または差額補充法により計上する。",
                    audience: .highSchoolPeer,
                    jargonCount: 4,
                    readabilityScore: 44.0,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -11)
                ),
                DraftRevision(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 202),
                    versionNumber: 2,
                    content: draft,
                    audience: .highSchoolPeer,
                    jargonCount: 1,
                    readabilityScore: 81.0,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3)
                )
            ],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 201),
                    sourceDomainThing: "収穫したリンゴの箱に「傷みやすい2個分」をあらかじめ引いた販売可能個数ラベルを貼ること",
                    mappingExplanation: "配送中に2個腐る経験則があるなら、発送した月の利益計算から2個分のロスを引いておき、お客に見せる箱の価値も実質個数で記しておくのが誠実。",
                    breakingBoundary: "リンゴの傷みは物理現象だが、債権の貸倒率は取引先の信用格付けや担保の有無によって「一般債権・貸倒懸念債権・破産更生債権」の3区分で計算手法が変わる。",
                    resonanceScore: 0.87
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 202),
                    sourceDomainThing: "ツケ払いの居酒屋が過去の実績から「今月売上の3%は未払いリスク」と利益を控えめに見積もること",
                    mappingExplanation: "全額が現金で返ってくると楽観してボーナスを配ってしまわないよう、売上と同じ月の帳簿で先にリスク分を引いておき、同時に貸借対照表の未収金も実質見込額へ圧縮する。",
                    breakingBoundary: "居酒屋のツケと異なり、法人会計では「差額補充法」と「洗替法」という期末調整の手続の違いが期首残高の戻入益計上の有無に表れる。",
                    resonanceScore: 0.90
                )
            ],
            oralSessions: [
                OralSession(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 9, item: 201),
                    conceptId: cid,
                    recordedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5),
                    durationSeconds: 42.6,
                    transcript: "貸倒引当金は売上が立った同じ期に将来の焦げ付きリスクも費用として前倒し計上する仕組みです。例えば100万円を掛けて売ったうち、統計的に2%回収できなさそうなら今期のうちに2万円を貸倒引当金繰入として引いておきます。えっと、来期になって本当に破産して回収不能になった瞬間に利益から引くのと比べて、期間損益が歪まない点と、税法上の損金算入限度額とのズレに注意が必要です。",
                    moraePerMinute: 304.0,
                    normalizedWaveformSamples: SeedBuilderSupport.makeOralWaveform(seed: 201, hesitationSeconds: [24.0], duration: 42.6),
                    hesitationMarkers: [
                        OralHesitationMarker(
                            id: SeedBuilderSupport.uuid(namespace: ns, category: 8, item: 201),
                            secondOffset: 24.0,
                            durationSeconds: 1.1,
                            reasonLabel: "税法上の法定繰入率との対比で小休止"
                        )
                    ],
                    detectedJargonCount: 1,
                    fluencyScore: 84.8
                )
            ],
            lastReport: report,
            isPinned: false,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -14),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3)
        )
    }

    // MARK: - 3. のれんの会計処理と減損リスク（L1 / S3）

    private func buildGoodwillImpairmentConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 3)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 301),
            title: "なぜ帳簿純資産より高く買収するのか",
            causalQuestion: "設備や現金の合計（時価純資産）が10億円の会社を15億円で買うとき、差額5億円は何の対価であり、なぜ資産に載せるのですか？",
            expectedKeywords: ["ブランド", "超過収益力", "将来の稼ぎ", "無形", "プレミアム"],
            isSatisfied: false
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 302),
            title: "日本基準（規則償却）とIFRS（非償却＋減損）の対立点",
            causalQuestion: "日本基準が「毎年必ず少しずつ費用にして減らす」のに対し、IFRSが「価値が落ちたときだけ一発で減らす」とする根拠の対立は何ですか？",
            expectedKeywords: ["消耗", "維持", "投資原価回収", "時価", "一気"],
            isSatisfied: false
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 303),
            title: "巨額減損がM&A企業の財務に与える衝撃と負ののれん",
            causalQuestion: "景気悪化時にIFRS採用企業で巨額減損ショックが起きやすい因果と、逆に安く買えた「負ののれん」が一括利益になる理由を言えますか？",
            expectedKeywords: ["先送り", "特別損失", "割安", "バーゲン", "一括利益"],
            isSatisfied: false
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 304),
            title: "「買入のれん」を認め「自己創設のれん」を禁止する理由",
            causalQuestion: "他社を買収したときのブランド価値は資産計上できるのに、自社が長年育てたブランド価値を自ら資産計上できないのはなぜですか？",
            expectedKeywords: ["客観的", "取引価格", "自己創設", "恣意性", "検証"],
            isSatisfied: false
        )

        let l1Draft = """
        のれんは企業結合における取得原価が被取得企業の識別可能純資産の時価を上回る差額であり、超過収益力を表す無形固定資産として資産計上される。日本基準では20年以内の効果発現期間にわたり規則的に償却するが、IFRSでは定期償却を行わず毎期の減損テストにより減損損失を認識する。取得原価が下回る場合は負ののれん発生益として一括利益処理する。
        """

        let modelDraft = """
        ### 「目に見えない稼ぐ力」に払ったプレミアムと、2つの考え方
        たとえば設備や現金などの持ち物を足すと10億円のカフェチェーンを、別の企業が15億円で買収（M&A）したとします。なぜ5億円も余計に払うのでしょうか？それは土地や機械には載らない**「行列ができるブランド力・熟練バリスタの組織力・立地の常連客」＝今後ライバル以上に稼いでくれる力（超過収益力）**に価値があるからです。この正味財産を上回った5億円が**「のれん」**です。

        #### 日本基準 vs IFRS：同じ「のれん」でなぜ処理が真逆なのか？
        - **日本基準（20年以内の規則償却＝コツコツ引き落とし）**：「過去のブランド力は何もしなければ時間とともに薄れていき、買収後の努力で生まれる新しい力に入れ替わる。だから毎年必ず費用として落としていき、買収に払った元を取れたか利益で厳しくチェックすべきだ」と考えます。
        - **IFRS（非償却＋減損テスト＝価値が壊れたら一撃処理）**：「会社が広告や人材育成を続けている限りブランド価値は勝手に減らない。価値が残っているのに機械的に費用化すると利益が実力より少なく見える」と考えます。

        #### 境界・弱点：減損の先送りリスクと「負ののれん」
        IFRSは普段の営業利益が綺麗に見える反面、経営陣が「まだ稼げるはず」と強気な計画を出し続けると**減損損失の先送り（のれんの肥大化）**が起き、不況が来た瞬間に数千億円単位の突然の赤字転落を招きます。逆に赤字事業を10億円の価値より安い7億円で買収した場合（**負ののれん**）、原則として買収した年の利益に一括計上されますが、将来のリストラ費用を見込んで安くなっているケースも多く本業の実力利益とは区別して見る必要があります。

        #### ④ 記述・口述試験での典型的な落とし穴
        1. **のれんの「超過収益力」の中身を言えない**：なぜ時価純資産より高く買ったのか（ブランド力・技術特許・販売網など買収時点で客観的に支払ったプレミアム）を説明し、**買収後に自力で伸ばした価値（自己創設のれん）は資産計上できない**境界線を押さえる。
        2. **日本基準とIFRSの税前利益比較の罠**：M&Aを積極展開する日本企業同士でも、IFRS適用企業は毎年の償却費が出ないため見かけの営業利益率が高止まりする点に注意。
        """

        let report = GapDiagnosticReport(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 5, item: 301),
            conceptId: cid,
            evaluatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -2),
            audience: .highSchoolPeer,
            readability: ReadabilityMetrics(
                totalCharacters: 185,
                sentenceCount: 3,
                averageSentenceLength: 61.7,
                kanjiRatio: 0.50,
                katakanaTermCount: 2,
                compoundKangoCount: 7,
                causalConnectorCount: 0,
                analogyMarkerCount: 0,
                boundaryMarkerCount: 0,
                plainJapaneseScore: 33.0
            ),
            jargonSuggestions: [
                JargonRewriteSuggestion(
                    term: "識別可能純資産",
                    readingKana: "しきべつかのうじゅんしさん",
                    plainReplacements: ["値段をつけられる機械や現金から借金を引いた正味の財産"],
                    everydayAnalogyHint: "「お店の棚卸し財産から借金を引いた正味価格」と言い換えると明確です。",
                    occurrenceRangeStart: 24,
                    occurrenceRangeLength: 7
                ),
                JargonRewriteSuggestion(
                    term: "超過収益力",
                    readingKana: "ちょうかしゅうえきりょく",
                    plainReplacements: ["普通の会社以上に稼げる見えないブランド力や顧客基盤"],
                    everydayAnalogyHint: "「行列のできる看板の稼ぐ力」に例えられます。",
                    occurrenceRangeStart: 47,
                    occurrenceRangeLength: 5
                )
            ],
            gaps: [
                DetectedGap(
                    category: .jargonCopOut,
                    severity: 3,
                    title: "漢語密度 50%：企業結合の定義文のまま",
                    explanation: "「識別可能純資産」「超過収益力」が翻訳されず並んでいるため、そもそもなぜ元値より高く買うのかという実務感覚が抜け落ちています。",
                    actionablePrompt: "「10億円の価値しかない店をなぜ15億円で買うのか？」から書き出しましょう。",
                    highlightedSnippet: "識別可能純資産の時価を上回る差額"
                ),
                DetectedGap(
                    category: .causalLeap,
                    severity: 3,
                    title: "日本基準とIFRSの対立理由（会計哲学の違い）が不在",
                    explanation: "「償却する／しない」という規則の暗記だけで、「なぜそれぞれが正しいと主張するのか」の理由が抜けています。",
                    actionablePrompt: "のれんは放っておくと減るものか、維持されるものかという両派の主張を対比してください。",
                    highlightedSnippet: "定期償却を行わず毎期の減損テストにより"
                )
            ],
            satisfiedCheckpointIds: [],
            recommendedMastery: .l1JargonEcho,
            clarityScore: 32.0,
            causalClosureScore: 28.0,
            boundaryCompletenessScore: 20.0,
            overallFeynmanScore: 27.0,
            summaryFeedback: "制度の要件は正確に押さえられていますが、専門用語の壁が高く、なぜ規則償却と非償却で意見が割れるかのメカニズムを自分の言葉へ翻訳する必要があります。"
        )

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "のれんの会計処理と減損リスク",
            rubyTitle: "のれんの会計処理《かいけいしょり》と減損《げんそん》リスク",
            discipline: .accountingFinance,
            tags: ["#資格/会計財務/財務会計", "#企業結合", "#IFRS比較", "#要補強"],
            currentStage: .s3TripleAudit,
            masteryLevel: .l1JargonEcho,
            targetAudience: .highSchoolPeer,
            coreThesis: "買収時に支払った「正味財産を超えるブランド・超過収益力」を、自己創設のれん混入を防ぎつつ費用配分するか（日本基準）、価値毀損時のみ一括減損するか（IFRS）の対立構造にある。",
            markdownDraft: l1Draft,
            modelPlainDraft: modelDraft,
            boundaryCounterexample: "買収後に生み出した新たなブランド価値（自己創設のれん）と、買収時に買った旧のれんは帳簿上で区別できない。またIFRSの減損テストでは割引キャッシュフロー見積りに経営者の楽観が入りやすく、リーマンショック級の変化時に巨額一括減損が発生して自己資本を一気に毀損させる危険がある。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 301),
                    documentTitle: "企業会計基準第21号 企業結合に関する会計基準",
                    chapterLabel: "のれんの償却（第32項）",
                    pageNumber: 32,
                    highlightedText: "のれんは、資産に計上し、20年以内のその効果の及ぶ期間にわたって、定額法その他の合理的な方法により規則的に償却する。",
                    userMarginNote: "なぜ20年以内なのか？→買収した超過収益力が競争優位を保てる限界＋投資原価の確実な回収チェック。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -6)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 302),
                    documentTitle: "IAS 36 資産の減損 / IFRS 3 企業結合",
                    chapterLabel: "のれんの非償却と年次減損テスト",
                    pageNumber: 88,
                    highlightedText: "企業結合により取得したのれんは償却してはならず、代わりに少なくとも毎年1回、または減損の兆候がある場合にはその都度、IAS第36号に従って減損テストを行わなければならない。",
                    userMarginNote: "日本企業のIFRS任意適用が相次ぐ大きな動機（M&A時の販管費のれん償却を消せるため営業利益が膨らむ）。",
                    accentCategory: .contrast,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -4)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 303),
                    documentTitle: "ASBJ 企業結合に関する会計基準（第21号）",
                    chapterLabel: "第32項〜第33項 負ののれんの会計処理",
                    pageNumber: 18,
                    highlightedText: "負ののれんが生じると見込まれる場合には、すべての識別可能資産及び負債が把握されているかを見直し、なお負ののれんが生じる場合には、当該生じた事業年度の利益として処理する。",
                    userMarginNote: "割安購入益を安易に計上する前に「偶発債務や無形資産の見落としがないか再検証する」実務手続きが重要。",
                    accentCategory: .counterexample,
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
                    readabilityScore: 33.0,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -2)
                )
            ],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 301),
                    sourceDomainThing: "老舗料亭の「味と常連客の看板代」に対する家賃前払い",
                    mappingExplanation: "厨房の鍋や土地の値段（純資産）以上に「この暖簾に客がついている」分として払う上乗せ金。日本基準は「暖簾の人気は徐々に古びるから毎年少しずつ経費化しよう」、IFRSは「味を守っている限り看板は古びない、本当に客が離れた年だけ一気に価値を落とそう」と判断する。",
                    breakingBoundary: "実際の料理店では暖簾分けで独立した権利を売買することもあるが、会計上ののれんは事業全体から切り離して単独で売却できない不可分な資産である。",
                    resonanceScore: 0.90
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 302),
                    sourceDomainThing: "人気ラーメン店の居抜き買収における「行列プレミアム」",
                    mappingExplanation: "冷蔵庫やカウンターの値段だけなら300万円でも、常連客がついているから800万円で買った場合の差額500万円がのれん。もし翌年からスープの味が落ちて行列が消えたら、IFRSでは500万円の価値を一気にゼロへ切り下げる（減損）。",
                    breakingBoundary: "ラーメン店が後から自分の努力で新しく獲得した常連客（自己創設のれん）は、客観的な売買代金が存在しないため資産に上乗せできない。",
                    resonanceScore: 0.91
                )
            ],
            oralSessions: [
                OralSession(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 9, item: 301),
                    conceptId: cid,
                    recordedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -2),
                    durationSeconds: 46.8,
                    transcript: "のれんというのは企業を買収したとき、その会社の時価純資産よりも高く払った差額のことです。ラーメン屋の居抜きで設備300万円なのに常連客のブランド込みで1000万円払えば、差額の700万円がのれんになります。日本基準ではこれを最大20年で少しずつ費用にしていくのですが、えーと、IFRSだと償却しない代わりに毎年価値が落ちていないか減損テストを行います。",
                    moraePerMinute: 312.0,
                    normalizedWaveformSamples: SeedBuilderSupport.makeOralWaveform(seed: 301, hesitationSeconds: [31.2], duration: 46.8),
                    hesitationMarkers: [
                        OralHesitationMarker(
                            id: SeedBuilderSupport.uuid(namespace: ns, category: 8, item: 301),
                            secondOffset: 31.2,
                            durationSeconds: 0.9,
                            reasonLabel: "日本基準とIFRSの境界切替でわずかな間"
                        )
                    ],
                    detectedJargonCount: 1,
                    fluencyScore: 88.4
                )
            ],
            lastReport: report,
            isPinned: true,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -6),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -2)
        )
    }

    // MARK: - 4. 損益分岐点と限界利益率（L2 / S4）

    private func buildBreakEvenLeverageConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 4)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 401),
            title: "なぜ売上ではなく「限界利益」で固定費を割るのか",
            causalQuestion: "固定費が100万円のとき、なぜ「売上高100万円」ではなく「限界利益100万円」を稼いだ場所がトントンになるのですか？",
            expectedKeywords: ["変動費", "原価", "1個あたり", "貢献", "回収"],
            isSatisfied: true
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 402),
            title: "固定費型ビジネスが持つレバレッジの二面性",
            causalQuestion: "変動費が小さく固定費が大きいビジネス（SaaSや鉄道など）は、損益分岐点を境に利益がなぜ急変するのですか？",
            expectedKeywords: ["利益率", "急増", "赤字", "分岐点", "耐性"],
            isSatisfied: true
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 403),
            title: "CVP分析の線形仮定が崩れる限界条件",
            causalQuestion: "「どこまでも売上を増やせば同じ比率で利益が伸びる」というモデルが現実の工場やITインフラで破綻するのはどんなときですか？",
            expectedKeywords: ["関連範囲", "準固定費", "値引き", "能力限界", "残業"],
            isSatisfied: false
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 404),
            title: "赤字商品の撤退判断と貢献利益（固定費回収）の罠",
            causalQuestion: "全部原価計算で「赤字」に見える部門でも、限界利益がプラスで共通固定費を一部負担しているなら即廃止してはいけないのはなぜですか？",
            expectedKeywords: ["埋没", "共通固定費", "貢献", "残る", "廃止"],
            isSatisfied: true
        )

        let draft = """
        ### 「売れば売るほど出ていくコスト」と「売れてもゼロでもかかるコスト」に分ける
        たとえば1杯500円のコーヒーを出す喫茶店を考えます。豆やカップなどの材料代（**変動費**）は1杯あたり150円かかり、家賃や社員の給料（**固定費**）は月に35万円かかるとします。

        このとき、コーヒー1杯が売れるたびに材料代150円を引いた残りの**350円（限界利益＝粗い稼ぎ）**が手元に残り、この350円の積み上げで毎月の家賃35万円を返済していきます。
        したがって**35万円 ÷ 350円 ＝ 月1,000杯（売上50万円）**を超えた瞬間に家賃を回収し終え、1,001杯目からは350円がそのまま丸ごと利益に変わります。これが損益分岐点です。

        つまり限界利益率（500円のうち350円＝70%）が高い商売ほど、**分岐点を超えた瞬間に利益が爆発的に増える反面、客が減って分岐点を割ると一気に大赤字へ転落する**特徴があります。
        """

        let modelDraft = """
        ### 1分で掴むCVP分析と固定費レバレッジの本質
        会社の費用を「売上の量に比例して増える費用（**変動費**：原材料や配送費）」と「売上がゼロでも毎月必ずかかる費用（**固定費**：家賃・正社員人件費・減価償却）」に分ける（固変分解）ことで、「何円売れば赤字にならないか」が一発で見えます。

        #### ① なぜ「限界利益」が固定費を埋める主役なのか？
        1杯500円のコーヒーで材料費が150円かかるなら、1杯売るごとに手元に残る実質的な稼ぎは**500円 − 150円 ＝ 350円（限界利益、限界利益率70%）**です。家賃などの固定費35万円は、この「1杯350円ずつの貢献」で埋めていくしかありません。だから**損益分岐点売上高 ＝ 固定費 ÷ 限界利益率**という式が必然的に導かれます。

        #### ② 固定費型モデルの諸刃の剣（営業レバレッジ）
        ソフトウェアやホテルのように原価（変動費）がほぼゼロで固定費が重いビジネスは限界利益率が90%近くになるため、分岐点を超えると売上増の大半が利益に直結します。しかし逆に売上が少し落ちただけで巨額の固定費を回収しきれず、**変動費型の商売よりはるかに脆く赤字化しやすい（損益分岐点比率が高い）**という裏表のリスクを抱えています。

        #### ③ 境界・反例：関連範囲と準固定費
        このきれいな直線モデルは「今の設備やスタッフで回せる一定の規模（関連範囲）」の中でしか成り立ちません。販売数が急増して2軒目の店舗を借りたり（階段状の準固定費）、大量販売のために値下げしたり残業代が跳ね上がると、想定していた損益分岐点は上へズレてしまいます。

        #### ④ 記述・口述試験での典型的な落とし穴
        1. **売上高ベースと販売数量ベースの混同**：単価が下がった場合、必要販売数量だけでなく「限界利益率そのものが低下する」ため損益分岐点売上高が急上昇する因果を定量的に示せないと減点される。
        2. **限界利益と粗利（売上総利益）の混同**：製造業では製造原価の中に固定製造間接費（減価償却・工場正社員給与）が含まれるため、全部原価計算の粗利を使ってCVP分析をすると在庫増減で利益が歪む（直接原価計算が必要）。
        """

        let report = GapDiagnosticReport(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 5, item: 401),
            conceptId: cid,
            evaluatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5),
            audience: .elementaryChild,
            readability: ReadabilityMetrics(
                totalCharacters: 382,
                sentenceCount: 7,
                averageSentenceLength: 54.5,
                kanjiRatio: 0.30,
                katakanaTermCount: 2,
                compoundKangoCount: 2,
                causalConnectorCount: 3,
                analogyMarkerCount: 1,
                boundaryMarkerCount: 0,
                plainJapaneseScore: 80.5
            ),
            jargonSuggestions: [],
            gaps: [
                DetectedGap(
                    category: .boundaryFragility,
                    severity: 2,
                    title: "モデルが壊れる「関連範囲」と「ステップ固定費」が未言及",
                    explanation: "コーヒー店の例は秀逸ですが、「お店が満席になって新店舗や追加バイトを雇うとき」のモデルの破綻境界がまだ書かれていません。",
                    actionablePrompt: "生産能力や店舗キャパシティを超えたときに固定費や単価がどう変わるかを書き足しましょう。",
                    highlightedSnippet: "一気に大赤字へ転落する特徴があります。"
                )
            ],
            satisfiedCheckpointIds: [cp1.id, cp2.id],
            recommendedMastery: .l2CausalClosure,
            clarityScore: 87.0,
            causalClosureScore: 86.0,
            boundaryCompletenessScore: 52.0,
            overallFeynmanScore: 78.5,
            summaryFeedback: "喫茶店の数値設計によって限界利益率の意味が驚くほど直感的に伝わります。最後にモデルの適用限界（関連範囲・値崩れ）を添えると完璧です。"
        )

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "損益分岐点と限界利益率",
            rubyTitle: "損益分岐点《そんえきぶんきてん》と限界利益率《げんかいりえきりつ》",
            discipline: .accountingFinance,
            tags: ["#資格/会計財務/管理会計", "#CVP分析", "#経営直感"],
            currentStage: .s4SocraticRepair,
            masteryLevel: .l2CausalClosure,
            targetAudience: .elementaryChild,
            coreThesis: "費用を変動費と固定費に分解し、「売上から変動費を引いた限界利益の蓄積が固定費を完全に埋める点」から収益構造とリスク感度を可視化する。",
            markdownDraft: draft,
            modelPlainDraft: modelDraft,
            boundaryCounterexample: "CVP分析は①販売単価一定、②単位変動費一定、③固定費一定、④プロダクトミックス一定という厳しい線形前提（関連範囲内）に依存する。大量受注によるボリュームディスカウント（単価低下）や設備増設に伴う準固定費の階段上昇が起きる領域では従来の損益分岐点公式が崩れる。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 401),
                    documentTitle: "管理会計論テキスト 第4章 CVP分析",
                    chapterLabel: "4.3 安全余裕率と営業レバレッジ係数",
                    pageNumber: 118,
                    highlightedText: "営業レバレッジ係数＝限界利益÷営業利益。固定費比率が高い企業ほど営業レバレッジが高まり、売上高の微小な変動に対して営業利益が大きく増幅して上下する。",
                    userMarginNote: "安全余裕率の逆数が営業レバレッジになる数学的関係も直感と一致している。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -10)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 402),
                    documentTitle: "意思決定会計と直接原価計算の実務",
                    chapterLabel: "関連範囲と準固定費（ステップ・コスト）",
                    pageNumber: 74,
                    highlightedText: "固定費が一定とみなせるのは既存の設備能力および組織規模が維持される「関連範囲（Relevant Range）」の内部に限られ、操業度がこの範囲を超過すると監督者増員や設備増設により階段状の固定費跳躍が生じる。",
                    userMarginNote: "エクセルの損益分岐点グラフを直線で外挿しすぎる実務上の落とし穴。",
                    accentCategory: .counterexample,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -7)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 403),
                    documentTitle: "原価計算基準 第五章 直接原価計算",
                    chapterLabel: "製品原価と期間原価の区分（CVP分析の前提）",
                    pageNumber: 54,
                    highlightedText: "損益分岐点分析を行うにあたっては、製造原価および販売費・一般管理費を変動費と固定費に固変分解し、売上高の増減に直接連動する限界利益を把握することが不可欠である。",
                    userMarginNote: "全部原価計算のP/Lそのままでは固定加工費が期末在庫に隠れるため、CVPの前にまず固変分解が前提となる。",
                    accentCategory: .prerequisite,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -6)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [
                DraftRevision(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 401),
                    versionNumber: 1,
                    content: "CVP分析では固変分解により損益分岐点売上高＝固定費÷（1−変動費率）を算定し、安全余裕率で収益安全性を評価する。",
                    audience: .elementaryChild,
                    jargonCount: 5,
                    readabilityScore: 45.0,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -10)
                ),
                DraftRevision(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 402),
                    versionNumber: 2,
                    content: draft,
                    audience: .elementaryChild,
                    jargonCount: 0,
                    readabilityScore: 80.5,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5)
                )
            ],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 401),
                    sourceDomainThing: "一定水位のダムを満たすまで一滴も発電機に流れない貯水池",
                    mappingExplanation: "ダムの底（固定費）を貯水（限界利益の積み上げ）で満たしている間はずっと赤字だが、満水線（損益分岐点）を1cm越えた瞬間から溢れた水すべてが発電利益になる。",
                    breakingBoundary: "ダムは一度満水になれば水位が保たれるが、損益計算では翌月になると再び固定費の穴がゼロにリセットされるため、毎月満水ラインまで稼ぎ直す必要がある。",
                    resonanceScore: 0.89
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 402),
                    sourceDomainThing: "1席500円のバスを借り切ってツアーを組む（固定費＝バス代、変動費＝お弁当代）",
                    mappingExplanation: "乗客1人増えるごとにバス代は増えずお弁当代だけ掛かるため、座席数までは分岐点を超えた瞬間に急激に黒字が膨らむ。ただし定員45人を超えた瞬間に「2台目のバスをチャーター」しなければならず、固定費が階段状に倍増する。",
                    breakingBoundary: "実際の製造業では残業手当や夜勤シフトによって「単位あたりの変動費」自体もキャパ限界近くで急上昇する。",
                    resonanceScore: 0.93
                )
            ],
            oralSessions: [
                OralSession(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 9, item: 401),
                    conceptId: cid,
                    recordedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5),
                    durationSeconds: 38.4,
                    transcript: "変動費が材料代で、固定費が家賃です。売上から材料代を引いた残りが限界利益で、これを毎月積み上げて家賃を払い終えたラインが損益分岐点になります。一度ラインを超えると家賃は増えないので利益の伸びが一気に加速しますが、店員を増やすと階段みたいに固定費がポンと跳ね上がる境界には要注意です。",
                    moraePerMinute: 318.0,
                    normalizedWaveformSamples: SeedBuilderSupport.makeOralWaveform(seed: 401, hesitationSeconds: [], duration: 38.4),
                    hesitationMarkers: [],
                    detectedJargonCount: 0,
                    fluencyScore: 91.2
                )
            ],
            lastReport: report,
            isPinned: false,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -10),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5)
        )
    }

    // MARK: - 四阶渐进苏格拉底对话阶梯（全 4 概念 × T0~T3）

    /// 构建本学科全部 4 个概念对应的 T0–T3 四阶苏格拉底追问梯。
    ///
    /// 【业务意图】：为日商簿记1级、公认会计士与财务分析学习者提供直击「资金时间轴、权责发生制、并购商誉溢价、CVP边界」的渐进追问。
    /// 【边界条件】：为每个概念生成 4 个阶梯（共 16 题）确定性 UUID，绝不与其他学科冲突。
    /// 【副作用说明】：纯内存值对象构造，无副作用。
    public func buildSocraticLadders() -> [SocraticPrompt] {
        let c1 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 1)
        let c2 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 2)
        let c3 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 3)
        let c4 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 4)

        return [
            // 概念1: 減価償却とキャッシュフローのズレ
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 301),
                conceptId: c1,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "パン焼き窯を1,000万円で現金購入した年ではなく、翌年から毎年200万円ずつ「減価償却費」として費用にするとき、キャッシュ・フロー計算書ではなぜその200万円を利益へ『足し戻す』のですか？",
                hintExample: "1,000万円の現金が実際に出ていったのは「買った1年目（投資CF）」だけで、2年目のレジの現金は一円も減っていません。",
                instantRevealAnswer: "2年目の損益計算書では実際の稼ぎから『お金の出ていかない費用（200万円）』が引かれて純利益が小さく見えています。営業CFを知りたいときはその余計に引いた200万円を足して元に戻すだけで、償却自体が新しく現金を生み出すわけではありません。",
                rampVerificationQuestion: "「投資CFで1年目に出ていったお金」と「営業CFで毎期足し戻す調整」の時間差を1文で繋げてみてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 302),
                conceptId: c1,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "それでも「減価償却があると節税（タックスシールド）で現金が少し残る」と言われるのは、どういう金の流れが起きているからですか？",
                hintExample: "もし償却費 200 万円のせいで課税所得が 200 万円減ったら、税務署へ払う法人税（約30%）はどう変化しますか。",
                instantRevealAnswer: "利益が200万円少なく計算される結果、もし利益が出ていて黒字なら本来払うはずだった法人税（200万円×30%＝60万円）が社外へ出ていかずに済みます。この『税金が減った分だけ現金流出を抑える効果』がタックスシールドです。",
                rampVerificationQuestion: "減価償却費100万円がすべて現金で戻ってくるのではなく『税率分（例：30万円）だけ』得をする理由を答えてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 303),
                conceptId: c1,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "定額法と定率法（早い時期にたくさん費用計上する方法）を比較したとき、耐用年数全体を通じた総キャッシュ・フローへの本質的な影響はどちらですか？",
                hintExample: "トータルの償却総額（取得原価−残存価額）は同じでも、税金を払う『タイミング』が前後にズレます。",
                binaryChoiceOptions: [
                    "合計の償却額は同じだが、定率法は早期に節税できて手元現金を早く回収できるため時間価値（NPV）の面で有利になりやすい",
                    "定率法の方が建物や機械のトータルの償却総額そのものが1.5倍以上に増えるため最終的な累積利益が常に増える"
                ],
                instantRevealAnswer: "償却累計額の合計は同一なので合計税額も同じ（税率一定なら）ですが、定率法は前半に償却費を大きくして序盤の納税額を後ろへ先送りできるため、資金繰りと現在価値の面でプラスに働きます。",
                rampVerificationQuestion: "逆に『設備投資を始めて初年度から赤字のスタートアップ』があえて定額法を選びやすい事情を想像してみてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 304),
                conceptId: c1,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "「減価償却費さえ計上すれば会社にキャッシュが残る」と考えている経営者が、全く売れなくなった赤字工場で償却費を積み上げるとどうなりますか？",
                hintExample: "足し戻す元になる『本業の現金収入』と、減らす元になる『課税所得（黒字）』があるかを確かめます。",
                binaryChoiceOptions: [
                    "本業の入金がなくもともと赤字なので節税メリットも消滅し、足し戻しても営業CFがプラスになるわけではなく資金ショートは防げない",
                    "利益が大幅なマイナスでも、減価償却費が自動的に銀行口座へ現金として振り込まれるため黒字転換する"
                ],
                instantRevealAnswer: "減価償却費はそれ自体がキャッシュを産む打ち出の小槌ではなく、現金収入から出た利益を費用で圧縮する『傘』に過ぎません。売上がゼロで赤字ならそもそも傘を差す雨（利益と税金）がなく現金は一切増えません。",
                rampVerificationQuestion: "黒字企業と赤字企業で『減価償却費の足し戻し』の資金繰り上の意味がどう違うか一言でまとめましょう。"
            ),
            // 概念2: 貸倒引当金と発生主義・費用収益対応
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 311),
                conceptId: c2,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "まだ取引先が倒産しておらず1円も損が確定していないのに、なぜわざわざ期末に「来年くらいに2%焦げ付くかも」と先回りして貸倒引当金（費用）を引くのですか？",
                hintExample: "今年の売上100万円を計上してボーナスまで配ったのに、翌年破産された瞬間に翌年の責任としてドカンと赤字が出たら公平でしょうか。",
                instantRevealAnswer: "掛け売上の危険（貸倒リスク）は『今年の売上を稼ぎ出した判断』から生まれているため、リスクの費用も同じ今年のP/Lへぶつけておく（費用収益対応・期間損益の適正化）必要があります。",
                rampVerificationQuestion: "「実現主義（売上）」と「発生主義（貸倒リスクの引き当て）」が手を組んで防ぐ歪みは何ですか？"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 312),
                conceptId: c2,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "B/S（貸借対照表）で見ると「売掛金 100 − 貸倒引当金 2 ＝ 98」とマイナス表示（評価性引当金）になっています。なぜ売掛金から直接2を引いて98と書かないのですか？",
                hintExample: "まだ法律上の請求権は『100万円全額』残っていて、相手の請求書額自体は変わっていないためです。",
                instantRevealAnswer: "取引先への法的な請求権はまだ100万円のまま生きているため、元の売掛金総額（100）を消さずに、回収見込額だけを別行で差し引いて『正味回収可能額（98）』を示す二段表示をとります。",
                rampVerificationQuestion: "退職給付引当金（負債）と貸倒引当金（資産のマイナス）がB/Sの反対側に載る理由を直感で答えてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 313),
                conceptId: c2,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "一般債権（過去の平均率）、貸倒懸念債権（財務評価・CF見積）、破産更生債権で引当金の見積もり方法を変える最も合理的な理由はどちらですか？",
                hintExample: "1万人の普通のお客さんに個別の経営調査をするコストと、すでに赤字・返済遅延の1社を精密検査するコストを比べます。",
                binaryChoiceOptions: [
                    "大数の法則が効く一般債権は統計比率で効率的に算定し、危機兆候のある大口先ほど個別の担保やキャッシュ回収計画で精密に見積もる必要があるから",
                    "すべての取引先に一律100%引き当ててしまうと税金がゼロになってしまうため法律で3種類に分けて課税するため"
                ],
                instantRevealAnswer: "信用悪化の度合いに応じて重要性と不確実性が跳ね上がるため、正常先は統計的実績率法、懸念先は個別の担保処分見込額や割引現在価値法へと精密さを段階的に高めます。",
                rampVerificationQuestion: "『貸倒懸念債権』と『破産更生債権等』で、引き当て額が担保を除いた50%程度になるか100%になるかの違いを確認しましょう。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 314),
                conceptId: c2,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "前期以前にすでに「もう回収できない」と諦めて貸倒損失（償却）にして消し込んだ売掛金 50万円が、今年になって相手から突然現金で戻ってきた場合、どう処理すべきですか？",
                hintExample: "今期の貸倒引当金をいじると今期の見積もり精度が狂うので、確定済みの過年度損失が臨時回復した特別利益的な収益にします。",
                binaryChoiceOptions: [
                    "過年度の確定済損失の臨時回復なので、貸倒引当金を戻すのではなく『償却債権取立益』という収益に計上する",
                    "過去の損益計算書までさかのぼって数字を書き直し、過去5年分の決算書を再提出する"
                ],
                instantRevealAnswer: "過年度に確定処理された会計上の見積り変化ではなく事後的な回収事実であるため、過去の決算は修正せず当期の『償却債権取立益』として計上します。なお根拠なく引当金を厚く積む利益圧縮（秘密積立金）も禁止されています。",
                rampVerificationQuestion: "なぜ経営者が『好調な年にわざと貸倒引当金を多めに積んで、不調な年に戻し入れたい』という誘惑に駆られるか見抜けますか？"
            ),
            // 概念3: のれんの会計処理
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 321),
                conceptId: c3,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "設備や在庫を全部時価で足しても300万円にしかならないラーメン店を、1,000万円で買収したとき、なぜ差額の700万円は「払った瞬間の大損（費用）」にならずB/Sの「資産（のれん）」になるのですか？",
                hintExample: "もし買った瞬間に700万円赤字になるとしたら、まともなM&Aをした社長は全員その年にクビになってしまいます。",
                instantRevealAnswer: "余分に払った700万円は損をしたのではなく、『常連客の評判・レシピ・立地ブランドが生み出す将来の超過収益力』という将来の稼ぐマシンの代金を払ったため、一時的には価値ある資産（のれん）として計上されます。",
                rampVerificationQuestion: "買収価格が時価純資産を上回る『のれん』の正体を一言で表現してください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 322),
                conceptId: c3,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "「日本基準は20年以内で毎年少しずつ償却（費用化）する」のに対し、「IFRS（国際基準）は毎年償却せず、価値が落ちたときだけ一気に減損する」という対立が起きる本当の理由は何ですか？",
                hintExample: "ブランド価値は時間とともに『じわじわ古びて減る』と見るか、それとも『維持費（広告費）を払っている間は減らず、危機のときだけドカンと壊れる』と見るかの哲学の差です。",
                instantRevealAnswer: "日本基準は『のれんの競争優位はいずれ陳腐化して減る＋後から育った自社努力のブランド（自己創設のれん）とすり替わらないよう消すべき』と考えます。IFRSは『毎年の価値低下を合理的に測定できないなら定額引きは恣意的。毎年テストして落ちたら一括で落とす方が実態に合う』と立場が分かれます。",
                rampVerificationQuestion: "M&Aを連発する企業が日本基準からIFRSへ乗り換えると、なぜ急に見かけの営業利益が大きく跳ね上がるのか説明してみてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 323),
                conceptId: c3,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "自分の会社が何十年もかけて築いた「最強のブランドと常連客リスト」を、M&Aをしていないのに自社B/Sに『自己創設のれん 100億円』と資産計上できない理由はどちらですか？",
                hintExample: "誰か第三者がその金額を払って実際に買った、という客観的取引価格（証拠）があるかを問います。",
                binaryChoiceOptions: [
                    "第三者との売買価格という客観的測定根拠がなく、経営者が自由に自分のブランド価値を盛って資産・利益を水増しできてしまうから",
                    "会社法でブランドや商標は一切無形資産として扱ってはならないと全面禁止されているから"
                ],
                instantRevealAnswer: "自己創設のれんは第三者への実際の支払対価がなく見積りが完全に恣意的になるため資産計上は禁止されています。M&A時に他者から買い取った部分だけが客観的価格として計上を許されます。",
                rampVerificationQuestion: "もし『日本基準ののれん償却』をサボって放置すると、実質的に何がB/Sに混入してしまうことになりますか？"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 324),
                conceptId: c3,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "逆に、時価純資産10億円の赤字会社をたったの7億円で買収できた「負ののれん（3億円）」が生じたとき、なぜすぐに喜ばしい本業の儲けと同列に見てはいけないのですか？",
                hintExample: "まともな売り手が10億円の資産をわざわざ7億円で叩き売るのは、買収後に『リストラ費用や重い撤退コスト』が待っているからかもしれません。",
                binaryChoiceOptions: [
                    "負ののれんは買収時の割安購入益として一括利益になるが、将来の事業再編コストを織り込んで安く売られた可能性もあり継続的な本業収益力ではないから",
                    "負ののれんが発生した瞬間、買収企業は翌期から20年間ずっと毎年営業損失を計上し続けなければならないから"
                ],
                instantRevealAnswer: "負ののれんが生じたときはまず資産の過大評価や簿外負債（偶発債務）を見落としなく再検証したうえで、なお残る差額を当期の特別利益等へ計上します。一過性の会計上の利益であり持続的なキャッシュ収益とは明確に切り分けて評価すべきです。",
                rampVerificationQuestion: "M&Aで買収金額＝時価純資産以下になったとき、経理担当者が利益計上の前に真っ先に見直すべきチェックは何ですか？"
            ),
            // 概念4: 損益分岐点と営業レバレッジ
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 331),
                conceptId: c4,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "売上100万円に対して利益が10万円の会社が、売上を10%増やして110万円にしても、なぜ利益は10%増（11万円）にとどまらず、一気に20%〜30%以上も跳ね上がることがあるのですか？",
                hintExample: "家賃や正社員給与などの『固定費』が、売上が10%増えても1円も増えない点に注目してください。",
                instantRevealAnswer: "売上が損益分岐点を超えて固定費を回収し終えたあとは、追加売上の『材料費などを引いた残り（限界利益）』がそのまま純増して利益に直結するため、売上成長率よりも利益成長率が大きく増幅（営業レバレッジ）します。",
                rampVerificationQuestion: "逆に売上が10%下がったときに固定費が重い会社ほどなぜ危険なのか一言で表しましょう。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 332),
                conceptId: c4,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "「限界利益」という言葉が難解に聞こえますが、カフェで500円のコーヒー（豆・カップ代100円）を1杯売ったときの『限界利益 400円』は何をするための原資ですか？",
                hintExample: "コーヒー1杯売るごとに生まれる『400円の貯金』で、まず月の初めに何の支払いを埋め終わらなければ赤字のままですか。",
                instantRevealAnswer: "売上から1杯ごとに確実に飛んでいく材料代（変動費）を払った『残り＝限界利益』をコツコツ積み上げて、まず毎月の家賃や人件費（固定費）を全部払い終えたラインが損益分岐点、それ以降の限界利益が丸ごと利益になります。",
                rampVerificationQuestion: "限界利益率が高い事業（例：SaaS・ソフトウェア）と低い事業（例：薄利の小売業）で、値下げ10%のダメージが大きいのはどちらか直感で答えてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 333),
                conceptId: c4,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "財務諸表にある『売上総利益（粗利）』をそのまま限界利益の代わりに使って損益分岐点を計算すると、製造業では深刻な計算ミスが起きることがあります。なぜですか？",
                hintExample: "工場の減価償却費や工場長の給料（固定製造間接費）が、製品を作ったぶん『在庫（棚卸資産）』に紛れ込んで翌期に繰り延べられるせいです。",
                binaryChoiceOptions: [
                    "全部原価計算の売上総利益には『固定製造間接費』が混ざっており、在庫が増減するだけで見かけの利益が変わるため固変分解（直接原価計算）が必須になる",
                    "売上総利益には消費税が含まれていて、限界利益には所得税が含まれているため計算単位が合わないから"
                ],
                instantRevealAnswer: "全部原価計算では固定費が製品単価に組み込まれるため、売れ残りの在庫を増やすだけで当期利益が増えたように見えます。CVP分析を行う際は必ず原価を『変動費と固定費』へ分解（固変分解）して限界利益を取り出す必要があります。",
                rampVerificationQuestion: "『売上は同じなのに工場をフル稼働させて在庫を増やすと粗利が増える現象』とCVPの前提との違いを一文にしましょう。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 334),
                conceptId: c4,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "エクセルで「固定費 100万円、限界利益率 50% だから販売数が2倍、3倍になっても同じ傾きで利益が無限に伸びる」と直線予測した事業計画が現場で破綻する典型的な理由は何ですか？",
                hintExample: "今のキッチンとスタッフ2人で1日何杯までなら無理なく回せるか（関連範囲）を考えてみます。",
                binaryChoiceOptions: [
                    "既存の設備能力（関連範囲）を超えると2店舗目の家賃や増員による階段状の『準固定費』跳躍や、残業代による変動費率悪化が起きて直線モデルが壊れる",
                    "法律上、売上が損益分岐点の2倍を超えると自動的に累進固定費税が課されるから"
                ],
                instantRevealAnswer: "CVP分析の直線は『今の店舗・機械・人員規模のまま回せる操業域（関連範囲）』の内部でだけ有効な局所近似です。規模拡大や深夜残業・値引き販売が入ると固定費が段差状に跳ね、変動費の傾きも曲がります。",
                rampVerificationQuestion: "関連範囲を超えたとき起こる変化を『固定費』と『変動費』の両方から一つずつ挙げてください。"
            )
        ]
    }
}
