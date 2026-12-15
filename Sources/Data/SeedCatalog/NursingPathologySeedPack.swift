import Foundation

/// 【职责说明】：构造「看護・病態生理」学科的全套高质量日语种子课程（心不全の代償機構とうっ血、代謝性アシドーシスと呼吸性代償、敗血症性ショック、腎ネフロンの濾過圧バランス）。
/// 【设计模式】：具体抽象工厂 (Concrete Seed Factory)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)，严格实现“一次異常→代償反応→破綻兆候”的因果链与患者向け平易言語翻訳。
public struct NursingPathologySeedPack: SeedPackProtocol {
    public let discipline: StudyDiscipline = .nursingPathology
    private let ns: UInt32 = 400

    /// 初始化看護・病態生理学科种子包工厂。
    ///
    /// 【业务意图】：以无状态插件实例向 `SeedCatalogAssembler` 提供临床病理生理课程构建能力。
    /// 【边界条件】：无外部状态依赖，线程安全。
    /// 【副作用说明】：无副作用。
    public init() {}

    /// 构建看護・病態生理学科的学习合集元数据。
    ///
    /// 【业务意图】：生成面向日本看护师国家考试的病态生理主题合集元数据及标签树。
    /// 【边界条件】：基于固定命名空间生成稳定 UUID。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public func buildDeck(referenceDate: Date) -> StudyDeck {
        StudyDeck(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 1, item: 1),
            title: "看護・病態生理 メカニズム連鎖",
            subtitle: "症状の丸暗記を脱し「一次異常→代償→破綻」を患者にも伝わる言葉へ",
            discipline: .nursingPathology,
            tags: [
                "#専門/病態生理",
                "#専門/病態生理/循環器",
                "#専門/病態生理/腎・酸塩基",
                "#専門/病態生理/救急集中ケア"
            ],
            coverSeed: 404,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -28),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
        )
    }

    /// 构建看護・病態生理学科的 4 个深度概念单元。
    ///
    /// 【业务意图】：输出心力衰竭代偿、代谢性酸中毒呼吸代偿、脓毒症休克与肾小体滤过压平衡教案。
    /// 【边界条件】：绑定传入的 `deckId`。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public func buildConcepts(deckId: UUID, referenceDate: Date) -> [ConceptUnit] {
        [
            buildHeartFailureCompensationConcept(deckId: deckId, referenceDate: referenceDate),
            buildMetabolicAcidosisConcept(deckId: deckId, referenceDate: referenceDate),
            buildSepticShockConcept(deckId: deckId, referenceDate: referenceDate),
            buildNephronFiltrationConcept(deckId: deckId, referenceDate: referenceDate)
        ]
    }

    /// 构建看護・病態生理学科的 12 节点无重叠概念图谱。
    ///
    /// 【业务意图】：揭示生命体从一次异常到代偿机制、再到极限破绽（HFpEF/Triple Whammy）的病理链条。
    /// 【边界条件】：索引检查确保安全，不依赖外部顺序。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public func buildGraph(deckId: UUID, concepts: [ConceptUnit], referenceDate: Date) -> ConceptGraph {
        let hfId = concepts.indices.contains(0) ? concepts[0].id : nil
        let acidId = concepts.indices.contains(1) ? concepts[1].id : nil
        let sepsisId = concepts.indices.contains(2) ? concepts[2].id : nil
        let nephronId = concepts.indices.contains(3) ? concepts[3].id : nil

        let nHF = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 1),
            conceptId: hfId,
            title: "心不全の代償機構とうっ血",
            subtitle: "拍出低下に対する交感神経・RAAS反応",
            positionX: SeedBuilderSupport.gridPoint(column: 0, row: 0).x,
            positionY: SeedBuilderSupport.gridPoint(column: 0, row: 0).y,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 1,
            isPinnedPosition: true,
            groupLabel: "循環器"
        )
        let nCongestion = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 2),
            conceptId: nil,
            title: "肺うっ血と起座呼吸（左心）",
            subtitle: "左房圧上昇が肺胞へ水を滲み出させる",
            positionX: SeedBuilderSupport.gridPoint(column: 1, row: 0).x,
            positionY: SeedBuilderSupport.gridPoint(column: 1, row: 0).y,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "循環器"
        )
        let nStarlingLimit = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 3),
            conceptId: nil,
            title: "過伸展による代償破綻",
            subtitle: "フランク・スターリング曲線の下降脚",
            positionX: SeedBuilderSupport.gridPoint(column: 2, row: 0).x,
            positionY: SeedBuilderSupport.gridPoint(column: 2, row: 0).y,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "反例境界"
        )
        let nAcid = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 4),
            conceptId: acidId,
            title: "代謝性アシドーシスと呼吸代償",
            subtitle: "重炭酸緩衝系とクスマウル大呼吸",
            positionX: SeedBuilderSupport.gridPoint(column: 0, row: 1).x,
            positionY: SeedBuilderSupport.gridPoint(column: 0, row: 1).y,
            masteryLevel: .l3TransferMastery,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "酸塩基平衡"
        )
        let nBuffer = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 5),
            conceptId: nil,
            title: "CO2呼出によるH+中和",
            subtitle: "揮発性酸として肺から即座に排出",
            positionX: SeedBuilderSupport.gridPoint(column: 1, row: 1).x,
            positionY: SeedBuilderSupport.gridPoint(column: 1, row: 1).y,
            masteryLevel: .l3TransferMastery,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "酸塩基平衡"
        )
        let nSepsis = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 6),
            conceptId: sepsisId,
            title: "敗血症性ショックと血管透過性",
            subtitle: "血液分布異常性ショックと組織低灌流",
            positionX: SeedBuilderSupport.gridPoint(column: 0, row: 2).x,
            positionY: SeedBuilderSupport.gridPoint(column: 0, row: 2).y,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: true,
            gapCount: 3,
            groupLabel: "救急・炎症"
        )
        let nWarmCold = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 7),
            conceptId: nil,
            title: "Warm ShockからCold Shockへ",
            subtitle: "血管拡張期の末梢温感という初期落とし穴",
            positionX: SeedBuilderSupport.gridPoint(column: 1, row: 2).x,
            positionY: SeedBuilderSupport.gridPoint(column: 1, row: 2).y,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: true,
            gapCount: 1,
            groupLabel: "反例境界"
        )
        let nNephron = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 8),
            conceptId: nephronId,
            title: "腎ネフロンの濾過圧バランス",
            subtitle: "糸球体血圧−膠質浸透圧−嚢内圧",
            positionX: SeedBuilderSupport.gridPoint(column: 2, row: 1).x,
            positionY: SeedBuilderSupport.gridPoint(column: 2, row: 1).y,
            masteryLevel: .l0Unstarted,
            hasBlindSpotWarning: true,
            gapCount: 2,
            groupLabel: "腎臓生理"
        )
        let nRAAS = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 9),
            conceptId: nil,
            title: "RAASによる輸出細動脈収縮",
            subtitle: "低血圧下で濾過圧を死守する水門調整",
            positionX: SeedBuilderSupport.gridPoint(column: 3, row: 1).x,
            positionY: SeedBuilderSupport.gridPoint(column: 3, row: 1).y,
            masteryLevel: .l0Unstarted,
            hasBlindSpotWarning: false,
            gapCount: 1,
            groupLabel: "腎臓生理"
        )
        let nNSAIDs = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 10),
            conceptId: nil,
            title: "NSAIDs＋ARB併用による急性腎障害",
            subtitle: "入口縮小＋出口拡張で濾過圧がゼロに崩落",
            positionX: SeedBuilderSupport.gridPoint(column: 3, row: 2).x,
            positionY: SeedBuilderSupport.gridPoint(column: 3, row: 2).y,
            masteryLevel: .l0Unstarted,
            hasBlindSpotWarning: true,
            gapCount: 2,
            groupLabel: "臨床薬理境界"
        )
        let nHFpEF = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 11),
            conceptId: nil,
            title: "拡張不全型心不全（HFpEF）",
            subtitle: "駆出率が正常でも壁が硬くうっ血する境界",
            positionX: SeedBuilderSupport.gridPoint(column: 3, row: 0).x,
            positionY: SeedBuilderSupport.gridPoint(column: 3, row: 0).y,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 1,
            groupLabel: "循環器"
        )
        let nRespFatigue = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 12),
            conceptId: nil,
            title: "呼吸筋疲労による代償破綻（PaCO2上昇）",
            subtitle: "過換気から浅い呼吸へ落ちる急変サイン",
            positionX: SeedBuilderSupport.gridPoint(column: 2, row: 2).x,
            positionY: SeedBuilderSupport.gridPoint(column: 2, row: 2).y,
            masteryLevel: .l3TransferMastery,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "酸塩基平衡"
        )

        let nodes = [
            nHF, nCongestion, nStarlingLimit,
            nAcid, nBuffer, nSepsis,
            nWarmCold, nNephron, nRAAS, nNSAIDs,
            nHFpEF, nRespFatigue
        ]

        let edges = [
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 1),
                sourceNodeId: nHF.id,
                targetNodeId: nCongestion.id,
                relationType: .causal,
                annotation: "左心室が送り出せない血液が肺静脈へ渋滞・逆流"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 2),
                sourceNodeId: nHF.id,
                targetNodeId: nStarlingLimit.id,
                relationType: .counterexample,
                annotation: "前負荷が増えすぎると心筋線維が伸びきり収縮力が急落"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 3),
                sourceNodeId: nAcid.id,
                targetNodeId: nBuffer.id,
                relationType: .causal,
                annotation: "HCO3-がH+を捕まえてCO2へ変え換気で体外へ逃がす"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 4),
                sourceNodeId: nSepsis.id,
                targetNodeId: nAcid.id,
                relationType: .causal,
                annotation: "組織の酸素不足により嫌気性代謝が亢進し乳酸アシドーシスを併発"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 5),
                sourceNodeId: nSepsis.id,
                targetNodeId: nWarmCold.id,
                relationType: .component,
                annotation: "初期は末梢血管拡張により手足が温かく見える非典型像"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 6),
                sourceNodeId: nHF.id,
                targetNodeId: nRAAS.id,
                relationType: .causal,
                annotation: "腎血流低下を感知し体液貯留で前負荷を増やす悪循環"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 7),
                sourceNodeId: nRAAS.id,
                targetNodeId: nNephron.id,
                relationType: .causal,
                annotation: "出口（輸出細動脈）を締めて糸球体内圧を高く維持"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 8),
                sourceNodeId: nNephron.id,
                targetNodeId: nNSAIDs.id,
                relationType: .counterexample,
                annotation: "入口拡張(PG)阻害＋出口拡張(ARB)の二重打撃で濾過停止"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 9),
                sourceNodeId: nSepsis.id,
                targetNodeId: nCongestion.id,
                relationType: .contrast,
                annotation: "同じ肺水腫でも静水圧上昇(心原性) vs 血管壁の穴拡大(非心原性)"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 10),
                sourceNodeId: nHF.id,
                targetNodeId: nHFpEF.id,
                relationType: .counterexample,
                annotation: "収縮率正常でも拡張障害により同一の肺うっ血を来す例外"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 11),
                sourceNodeId: nAcid.id,
                targetNodeId: nRespFatigue.id,
                relationType: .counterexample,
                annotation: "呼吸筋疲弊で代償性が失われ混合性アシドーシスへ急変"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 12),
                sourceNodeId: nNephron.id,
                targetNodeId: nAcid.id,
                relationType: .prerequisite,
                annotation: "腎ネフロンでのH+排泄とHCO3-再吸収不全が代謝性酸血症を起こす"
            )
        ]

        return ConceptGraph(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 19, item: 1),
            deckId: deckId,
            title: "心・肺・腎・炎症の代償と破綻メカニズム図",
            layoutMode: .hierarchicalCausal,
            nodes: nodes,
            edges: edges,
            inkDrawingData: nil,
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
        )
    }

    // MARK: - 1. 心不全の代償機構とうっ血機序（L2 / S4）

    private func buildHeartFailureCompensationConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 1)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 101),
            title: "なぜ良かれと思った「代償反応」が心不全を悪化させるのか",
            causalQuestion: "心拍出量が落ちたときに体が交感神経やRAASで「血圧と水分を増やす」反応が、やがて自分を追い詰める悪循環になる理由を説明できますか？",
            expectedKeywords: ["水分", "塩分", "後負荷", "疲れ", "悪循環"],
            isSatisfied: true
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 102),
            title: "左心不全と右心不全で「渋滞する場所」が分かれる解剖的因果",
            causalQuestion: "なぜ左心のポンプが弱ると「起座呼吸・ピンク色泡沫痰」になり、右心が弱ると「足のむくみ・頸静脈怒張」になるのですか？",
            expectedKeywords: ["肺", "手前", "渋滞", "静脈", "重力"],
            isSatisfied: true
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 103),
            title: "高心拍出量性心不全と拡張障害型心不全（HFpEF）の例外",
            causalQuestion: "心臓の収縮力（EF）が正常で、むしろ血を普段より多く送り出しているのに心不全が起きる例外（甲状腺機能亢進症や重症貧血など）はなぜ起きますか？",
            expectedKeywords: ["需要", "追いつかない", "硬い", "拡張", "酸素"],
            isSatisfied: false
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 104),
            title: "BNP（脳性ナトリウム利尿ペプチド）が診断指標になる理由",
            causalQuestion: "「心不全の悪化時に心臓自身がBNPというホルモンを出す」のは、体にどんなブレーキをかけようとする防御反応ですか？",
            expectedKeywords: ["利尿", "血管拡張", "圧負荷", "心室", "引き下げ"],
            isSatisfied: true
        )

        let draft = """
        ### 心臓の「お助けシステム」が、慢性化すると首を絞める理由
        心臓は全身に血液を送るポンプです。このポンプが弱って1回に送り出す量が減ると、体は「緊急事態だ！」と判断して3つの応援部隊（代償機構）を出動させます。
        1. **交感神経を全開にする**：心拍数を上げて無理やり回数で稼ぎ、血管をギュッと縮めて血圧を保とうとします。
        2. **腎臓に水と塩を溜め込ませる（RAAS系）**：ポンプの中に水を多く流し込めば、ゴムのように心筋が引き伸ばされて強く跳ね返る（フランク・スターリングの法則）ため、一時的には拍出量が戻ります。

        #### なぜそれが「うっ血」という破綻に変わるのか？
        短時間なら救命になりますが、何週間も続けると**血管を縮めすぎたせいで心臓が押し出す壁（後負荷）が重くなり、溜め込んだ過剰な水分のせいで弱ったポンプが水浸しになってしまいます**。
        その結果、ポンプの手前に血液が渋滞（うっ血）します。**左側のポンプが滞ればそのすぐ手前の「肺」に水が溢れて横になると息苦しくなり（起座呼吸）**、**右側のポンプが滞れば全身の帰りの道路が渋滞して「足や肝臓のむくみ・首の静脈の張り」**として現れます。
        """

        let modelDraft = """
        ### 患者さんにも伝わる「心不全の代償と渋滞（うっ血）」の物語
        心不全とは「心臓が急に止まる病気」ではなく、**「体の需要に見合うだけの血液を送り出す力が落ち、その尻拭いのために体じゅうで水と圧が渋滞してしまう状態」**です。

        #### ① 一次異常→代償反応→慢性破綻の因果チェーン
        1. **一次異常**：心筋梗塞や長年の高血圧で心臓のポンプ力が落ち、全身や腎臓へ行く血が減る。
        2. **代償反応**：脳と腎臓が「血が足りない！」と焦り、交感神経を興奮させて心拍数を上げ、ホルモン（RAAS）を出して尿を減らし、体の中に水分と塩分を溜め込む。引き伸ばされたゴムが強く戻るように（フランク・スターリングの法則）、最初はこれで血圧と血液量が保たれる。
        3. **破綻兆候**：しかし弱った心臓に大量の水分を流し込み続け、さらに末梢の血管をギューッと締め上げると、心臓は**「重い荷物を抱えて急な坂道（高い血管抵抗）を全力疾走させられる状態」**になり、ついにゴムが伸びきって動けなくなる。

        #### ② なぜ左心と右心で症状が真逆に出るのか？
        血液は「全身 → 右心 → 肺 → 左心 → 全身」の一方通行で流れます。**渋滞は必ず「故障した料金所の手前」で起きます**。
        - **左心不全**：左心室の手前は「肺」。肺の毛細血管に圧がかかって肺の空気袋へ水が染み出すため、横になると肺に水が回って苦しく、起き上がると少し楽になります（起座呼吸）。
        - **右心不全**：右心室の手前は「全身の静脈」。足首のむくみ、肝臓の腫れ、首の血管の膨らみが出ます。

        #### ③ 境界・反例：拡張不全（HFpEF）と高心拍出性心不全
        「ポンプの縮む力（駆出率EF）が弱ったときだけ心不全になる」と誤解されがちですが、加齢や高血圧で心臓の壁がガチガチに硬くなり**「しっかり縮めるのに血を吸い込めない心不全（HFpEF）」**が現代では半数近くを占めます。また重度の貧血や甲状腺機能亢進症では心臓が正常以上に働いても体の酸素需要に追いつかず「高心拍出性心不全」を起こします。

        #### ④ 看護国試・臨床観察での典型的な落とし穴
        1. **左心不全と右心不全のうっ血先の取り違え**：左心室の手前は肺（起座呼吸・湿性ラ音・ピンク色泡沫痰）、右心室の手前は体静脈（下腿浮腫・頸静脈怒張・体重急増・肝腫大）。血管の「渋滞の上流側」を辿れば暗記不要。
        2. **代償破綻のサインを見落とす**：「頻脈だから元気」「尿量がまだ少しある」と安心せず、RAAS亢進による体重の急増（水貯留）や夜間発作性呼吸困難が出たら肺うっ血悪化のサイン。
        """

        let report = GapDiagnosticReport(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 5, item: 101),
            conceptId: cid,
            evaluatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3),
            audience: .highSchoolPeer,
            readability: ReadabilityMetrics(
                totalCharacters: 486,
                sentenceCount: 10,
                averageSentenceLength: 48.6,
                kanjiRatio: 0.32,
                katakanaTermCount: 4,
                compoundKangoCount: 2,
                causalConnectorCount: 5,
                analogyMarkerCount: 1,
                boundaryMarkerCount: 0,
                plainJapaneseScore: 81.0
            ),
            jargonSuggestions: [
                JargonRewriteSuggestion(
                    term: "RAAS系",
                    readingKana: "らあすけい",
                    plainReplacements: ["腎臓が血圧低下を察知して水分と塩分を体へ引き止めるホルモン連鎖"],
                    everydayAnalogyHint: "「水不足を感じたダム管理者が放水ゲートを閉じる仕組み」と言えます。",
                    occurrenceRangeStart: 204,
                    occurrenceRangeLength: 5
                )
            ],
            gaps: [
                DetectedGap(
                    category: .boundaryFragility,
                    severity: 2,
                    title: "収縮不全だけでなく「拡張不全（HFpEF）」の境界視点が未記述",
                    explanation: "ポンプの縮む力とゴムの弾性の流れは極めて明快ですが、左室駆出率が保たれているのにうっ血するケースへの言及がありません。",
                    actionablePrompt: "「心臓が硬くなって広がらない場合」や「高拍出性心不全」の例外条件を追加してみましょう。",
                    highlightedSnippet: "足や肝臓のむくみ・首の静脈の張り」として現れます。"
                )
            ],
            satisfiedCheckpointIds: [cp1.id, cp2.id],
            recommendedMastery: .l2CausalClosure,
            clarityScore: 85.0,
            causalClosureScore: 88.0,
            boundaryCompletenessScore: 56.0,
            overallFeynmanScore: 79.5,
            summaryFeedback: "ゴムの弾性や料金所手前の渋滞という表現が素晴らしく、代償から悪循環への転換が一目瞭然です。収縮力が正常な心不全の境界を足せば L3 です。"
        )

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "心不全の代償機構とうっ血機序",
            rubyTitle: "心不全《しんふぜん》の代償機構《だいしょうきこう》と鬱血《うっけつ》機序《きじょ》",
            discipline: .nursingPathology,
            tags: ["#専門/病態生理/循環器", "#心不全", "#看護師国家試験"],
            currentStage: .s4SocraticRepair,
            masteryLevel: .l2CausalClosure,
            targetAudience: .highSchoolPeer,
            coreThesis: "拍出低下を補う交感神経とRAASによる水分貯留・血管収縮は、短期的には血圧を守るが長期的には前負荷・後負荷を増大させて肺や体静脈のうっ血を招く。",
            markdownDraft: draft,
            modelPlainDraft: modelDraft,
            boundaryCounterexample: "左室駆出率（LVEF）が50%以上で保たれているにもかかわらず左室の拡張能障害（壁硬化）によって肺うっ血を来すHFpEF（拡張不全）や、甲状腺機能亢進症・重症貧血・脚気衝心などで心拍出量自体は増大しているのに末梢の代謝需要を満たせず破綻する高心拍出性心不全が存在する。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 101),
                    documentTitle: "病態生理学 循環器疾患編",
                    chapterLabel: "第3章 心不全の神経体液性因子とリモデリング",
                    pageNumber: 112,
                    highlightedText: "心拍出量の低下に対して生体は交感神経系の活性化およびレニン・アンジオテンシン・アルドステロン系（RAAS）の亢進により循環血液量と血圧を維持しようとするが、過剰な前負荷・後負荷は心筋酸素消費量を増大させ心室リモデリングを進行させる。",
                    userMarginNote: "「急性期を生き延びるための緊急反応」が「慢性期には心筋を壊す毒」になる二面性が治療薬（β遮断薬・ACE阻害薬）の根拠。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -15)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 102),
                    documentTitle: "急性・慢性心不全診療ガイドライン（日本循環器学会）",
                    chapterLabel: "HFpEFとHFrEFの病態比較",
                    pageNumber: 38,
                    highlightedText: "左室駆出率が保持された心不全（HFpEF）では、左室心筋の線維化と弛緩能障害により拡張末期圧が上昇し、収縮力が保たれていても肺うっ血と運動耐容能低下が生じる。",
                    userMarginNote: "「心臓が縮む力」だけでなく「広がるしなやかさ」もポンプ性能の半分を決める。",
                    accentCategory: .counterexample,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -11)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 103),
                    documentTitle: "日本循環器学会 急性・慢性心不全診療ガイドライン",
                    chapterLabel: "Clinical Scenario（CS）分類とうっ血・低灌流評価",
                    pageNumber: 34,
                    highlightedText: "心不全の初期評価では左室駆出率（LVEF）だけでなく、肺うっ血・体うっ血の有無（Wet/Dry）と末梢低灌流の有無（Warm/Cold）を独立に評価し治療方針を決定する。",
                    userMarginNote: "臨床では「水が余っているか（Wet）」と「先まで血が届いているか（Cold）」の2軸で観察を整理する。",
                    accentCategory: .prerequisite,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -8)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [
                DraftRevision(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 101),
                    versionNumber: 1,
                    content: "心不全では心拍出量低下により交感神経系とRAASが亢進し、フランク・スターリングの法則による代償が働くが、前負荷・後負荷増大で肺うっ血と体うっ血が生じる。",
                    audience: .highSchoolPeer,
                    jargonCount: 6,
                    readabilityScore: 41.0,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -12)
                ),
                DraftRevision(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 102),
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
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 101),
                    sourceDomainThing: "故障しかけた排水ポンプに「早く回せ」と鞭を打ちながら水を足し続ける作業",
                    mappingExplanation: "最初は水圧で押し流せるが、ポンプの前の貯水槽が溢れて上流（肺や脚）に水が逆流して水浸しになるのがうっ血。",
                    breakingBoundary: "機械のポンプは自己修復できないが、生体の心筋は過度な負荷に適応して壁が厚くなったり（心肥大）逆に薄く広がったりと組織そのものが変形（リモデリング）する。",
                    resonanceScore: 0.91
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 102),
                    sourceDomainThing: "硬くなった古いゴム製スポイト（拡張不全 HFpEF）と握力が弱った手（収縮不全 HFrEF）",
                    mappingExplanation: "握力が強くてもスポイト自体がカチカチに硬化していたら中に水を吸い込めず、押し出せる量も減って手前で水が溢れてしまう。",
                    breakingBoundary: "スポイトは硬くなったら一定だが、生体の心不全では虚血や不整脈の併発で数時間以内に急性肺水腫へ急変する動的な悪循環が存在する。",
                    resonanceScore: 0.89
                )
            ],
            oralSessions: [
                OralSession(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 9, item: 101),
                    conceptId: cid,
                    recordedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3),
                    durationSeconds: 50.5,
                    transcript: "心不全では送り出す血液が減ると、体が良かれと思って心拍数を上げ、水を溜め込みます。ところがこれが続くと心臓の出口の抵抗が増え、手前に血液が渋滞して、左心の故障なら肺に水が溢れて苦しくなります。ただ…駆出率が落ちていないのに起こる心不全の違いが言葉になりきれていません。",
                    moraePerMinute: 294.0,
                    normalizedWaveformSamples: SeedBuilderSupport.makeOralWaveform(seed: 401, hesitationSeconds: [37.0], duration: 50.5),
                    hesitationMarkers: [
                        OralHesitationMarker(
                            id: SeedBuilderSupport.uuid(namespace: ns, category: 8, item: 101),
                            secondOffset: 37.0,
                            durationSeconds: 1.4,
                            reasonLabel: "HFpEFと高拍出の境界説明"
                        )
                    ],
                    detectedJargonCount: 1,
                    fluencyScore: 79.0
                )
            ],
            lastReport: report,
            isPinned: true,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -15),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3)
        )
    }

    // MARK: - 2. 代謝性アシドーシスと呼吸性代償（L3 / S5）

    private func buildMetabolicAcidosisConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 2)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 201),
            title: "重炭酸緩衝系の平衡移動",
            causalQuestion: "血中に乳酸やケトン体（H+）が増えたとき、なぜ「速く深い呼吸（クスマウル大呼吸）」をすると血液の酸性が和らぐのですか？",
            expectedKeywords: ["CO2", "二酸化炭素", "結合", "重炭酸", "排出"],
            isSatisfied: true
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 202),
            title: "肺の代償（数分）と腎の代償（数日）の時間差",
            causalQuestion: "なぜ代謝性アシドーシスではまず呼吸が即座に反応し、腎臓でのHCO3-再吸収やH+排泄が追いつくまでに時間がかかるのですか？",
            expectedKeywords: ["即座", "数分", "数日", "時間", "速い"],
            isSatisfied: true
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 203),
            title: "過代償しない原則と混合性酸塩基平衡異常",
            causalQuestion: "代謝性アシドーシスが起きているのに PaCO2 が下がらずむしろ高い場合、体の中で何が同時に起きていますか？",
            expectedKeywords: ["呼吸筋疲労", "呼吸性アシドーシス", "合併", "COPD", "限界"],
            isSatisfied: true
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 204),
            title: "アニオンギャップ（AG）上昇型と正常型の原因切り分け",
            causalQuestion: "同じ代謝性アシドーシスでも、乳酸やケトン体が増えた場合と、激しい下痢で HCO3− が直接失われた場合ではなぜイオンバランスが異なるのですか？",
            expectedKeywords: ["陰イオン", "クロール", "下痢", "乳酸", "代償補充"],
            isSatisfied: true
        )

        let modelAndDraft = """
        ### 「酸性の体」を「息を吐くこと」で緊急中和するチームワーク
        人間の血液は pH 7.35〜7.45 というごく狭い範囲に保たれていないと、体内の酵素が働けなくなり命に関わります。ところが糖尿病の悪化（ケトアシドーシス）や重度の下痢、酸素不足による乳酸蓄積が起きると、血液の中に**「酸のもと（水素イオン H+）」**が急増して血液が酸性に傾きます（代謝性アシドーシス）。

        #### ① なぜ「深くて速い呼吸」をすると血液の酸が減るのか？
        ここが最重要な仕組みです。血液の中には、酸を捕まえるスポンジ役（**重炭酸イオン HCO3−**）が溶けています。
        1. 増えた酸（H+）をスポンジ（HCO3−）がキャッチすると、**最終的には「水（H2O）」と「二酸化炭素（CO2）」に姿を変えます**。
        2. つまり血液中から「CO2」を肺でどんどん外へ吐き出してしまえば、玉突き式に右方向へ反応が進み、**血液の中に溜まった酸（H+）を消すことができる**のです！

        そのため脳の呼吸中枢は、代謝性アシドーシスを感知すると数分以内に呼吸を深く・速くし（**クスマウル大呼吸**）、CO2を積極的に追い出して pH を正常域へ引き戻そうとします。

        #### ② 肺と腎臓の役割分担（スピードの違い）
        - **肺（数分〜数時間）**：CO2を吐き出すだけで即効性がある「緊急ブレーキ」。
        - **腎臓（数日）**：消費したスポンジ（HCO3−）を新しく作り直し、酸を尿から捨てる「根本復旧」。ただし下痢のときはまだしも、腎不全が原因のアシドーシスでは腎臓自体が壊れているため呼吸だけに頼ることになります。

        #### ③ 境界・注意点：代償の限界と「呼吸の疲れ」
        人間の代償反応は「完全に元のpHへ戻しすぎる（過代償）」ことは通常ありません。また、もし患者さんが苦しそうに深呼吸を続けていたのに、**急に呼吸が浅く遅くなって血液の CO2 が増え始めたら**、「良くなった」のではなく**「呼吸筋が疲れ果てて代償が破綻し、呼吸性アシドーシスまで重なった（呼吸停止直前）」**という極めて危険なサインです。

        #### ④ 看護国試・臨床観察での典型的な落とし穴
        1. **「呼吸数が落ち着いてきた」＝改善という致命的誤認**：糖尿病ケトアシドーシス等でクスマウル大呼吸が続いていた患者の呼吸数が急に落ちたら、まず血液ガスと意識レベルを確認し「換気筋疲労による代償破綻」を疑う。
        2. **アニオンギャップ（AG）評価の抜け**：同じ代謝性アシドーシスでも、下痢（HCO3−の直接喪失＝AG正常）か、乳酸・ケトン体の蓄積（AG開大）かで原因検索と輸液方針が全く異なる。
        """

        let oralTranscript = """
        代謝性アシドーシスで呼吸が深く速くなる理由は、血液に溜まった余分な酸を息として外に逃がすためです。血液は pH 7.4 付近でないと細胞が正常に動けません。ところがケトン体や乳酸などで酸が増えると血液が酸性に傾きます。このとき血液中の重炭酸イオンが酸をキャッチすると、最終的に水と二酸化炭素へと変わります。だから肺がいつも以上に深く速く息を吐いて二酸化炭素を体の外へ追い出せば、バランスを保つためにどんどん酸が二酸化炭素へ変換され、結果として血液の酸性を和らげることができます。これがクスマウル大呼吸です。ただしずっと全力で息を吐き続けると呼吸の筋肉が疲れ果ててしまい、逆に二酸化炭素が溜まり始めて急変する危険な境界点があることも見逃せません。
        """

        let oralSession = OralSession(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 9, item: 201),
            conceptId: cid,
            recordedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -9),
            durationSeconds: 52.6,
            transcript: oralTranscript,
            moraePerMinute: 308.0,
            normalizedWaveformSamples: SeedBuilderSupport.makeOralWaveform(seed: 402, hesitationSeconds: [24.0], duration: 52.6),
            hesitationMarkers: [
                OralHesitationMarker(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 8, item: 201),
                    secondOffset: 24.0,
                    durationSeconds: 0.7,
                    reasonLabel: "化学反応方向の整理"
                )
            ],
            detectedJargonCount: 1,
            fluencyScore: 95.0
        )

        let report = GapDiagnosticReport(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 5, item: 201),
            conceptId: cid,
            evaluatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -9),
            audience: .highSchoolPeer,
            readability: ReadabilityMetrics(
                totalCharacters: 726,
                sentenceCount: 17,
                averageSentenceLength: 42.7,
                kanjiRatio: 0.30,
                katakanaTermCount: 5,
                compoundKangoCount: 2,
                causalConnectorCount: 7,
                analogyMarkerCount: 2,
                boundaryMarkerCount: 2,
                plainJapaneseScore: 91.0
            ),
            jargonSuggestions: [],
            gaps: [],
            satisfiedCheckpointIds: [cp1.id, cp2.id, cp3.id],
            recommendedMastery: .l3TransferMastery,
            clarityScore: 94.0,
            causalClosureScore: 95.0,
            boundaryCompletenessScore: 92.0,
            overallFeynmanScore: 93.6,
            summaryFeedback: "化学平衡の方向を「スポンジと換気」に置き換えた説明が秀逸です。臨床上の最重要境界である「呼吸筋疲労による代償破綻」まで語り切れており模範的な L3 です。"
        )

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "代謝性アシドーシスと呼吸性代償",
            rubyTitle: "代謝性《たいしゃせい》アシドーシスと呼吸性代償《こきゅうせいだいしょう》",
            discipline: .nursingPathology,
            tags: ["#専門/病態生理/腎・酸塩基", "#血液ガス", "#救急", "#L3達人"],
            currentStage: .s5OralRetention,
            masteryLevel: .l3TransferMastery,
            targetAudience: .highSchoolPeer,
            coreThesis: "重炭酸緩衝系の可逆平衡を通じて、不揮発性酸（H+）の蓄積を揮発性のCO2呼出増大へ変換し、肺の過換気によって数分単位で血液pHの破綻を防ぐ。",
            markdownDraft: modelAndDraft,
            modelPlainDraft: modelAndDraft,
            boundaryCounterexample: "Wintersの式（予測PaCO2 ≒ 1.5×[HCO3−]+8±2）から逸脱して実測PaCO2が高すぎる場合は、呼吸筋疲労・中枢抑制・COPD等による「呼吸性アシドーシスの合併」を意味し、人工呼吸管理を要する危険兆候。また単なる代償だけではpHを7.40超えへ過代償することは原則ない。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 201),
                    documentTitle: "ヘンダーソン・ハッセルバルヒの式と酸塩基平衡講義",
                    chapterLabel: "第5章 代謝性酸塩基障害と代償予測式",
                    pageNumber: 134,
                    highlightedText: "H+ + HCO3− ⇄ H2CO3 ⇄ CO2 + H2O。血漿重炭酸イオン濃度の低下に対し、頸動脈小体・延髄化学受容体がアシデミアを感知して分時換気量を増大させ、PaCO2を低下させることで比 [HCO3−]/PaCO2 を維持しようとする。",
                    userMarginNote: "「比」を保つために、分子（HCO3−）が減ったら分母（PaCO2）も下げる、と理解すると一発で忘れない。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -19)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 202),
                    documentTitle: "救急・集中治療 血液ガス実践マニュアル",
                    chapterLabel: "代償破綻と混合性酸塩基障害の判別",
                    pageNumber: 54,
                    highlightedText: "代謝性アシドーシスにおいて予測PaCO2（Winters式：1.5×[HCO3−]+8±2）を上回るPaCO2上昇を認める場合、呼吸性アシドーシスの合併を意味し、呼吸筋疲労による換気不全の前兆として緊急評価を要する。",
                    userMarginNote: "PaCO2 が正常範囲内（例：40mmHg）に見えても、アシドーシス下では「高すぎる＝代償不全」という落とし穴。",
                    accentCategory: .counterexample,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -14)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 203),
                    documentTitle: "救急・集中治療 血液ガス実践マニュアル",
                    chapterLabel: "アニオンギャップ（AG）による原因鑑別",
                    pageNumber: 92,
                    highlightedText: "AG = [Na+] − ([Cl−] + [HCO3−])（基準値 12±2 mEq/L）。乳酸アシドーシスやケトアシドーシスでは陰イオンである酸の蓄積によりAGが開大し、重度の下痢による重炭酸喪失ではCl−が代償性に増加するためAG正常型となる。",
                    userMarginNote: "「酸が増えた（AG開大）」のか「アルカリが逃げてClが埋めた（AG正常）」のかを式で直観する。",
                    accentCategory: .contrast,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -10)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [
                DraftRevision(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 201),
                    versionNumber: 1,
                    content: "代謝性アシドーシスでは血漿HCO3−が低下しアニオンギャップ開大等を認める。呼吸中枢刺激によりクスマウル大呼吸が生じPaCO2を低下させる呼吸性代償が機能する。",
                    audience: .highSchoolPeer,
                    jargonCount: 6,
                    readabilityScore: 40.0,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -19)
                ),
                DraftRevision(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 202),
                    versionNumber: 2,
                    content: modelAndDraft,
                    audience: .highSchoolPeer,
                    jargonCount: 1,
                    readabilityScore: 91.0,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -9)
                )
            ],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 201),
                    sourceDomainThing: "満員電車の混雑（H+）を隣車両の窓（CO2排出）から外へ逃がしてバランスを取ること",
                    mappingExplanation: "「酸」そのものは重い荷物で直接肺から飛び出せないが、重炭酸イオンという引換券と組むことでガス（CO2）に変身し、換気扇（肺）から一斉に外へ掃き出せる。",
                    breakingBoundary: "換気扇はCO2の濃度を下げるだけで限界（呼吸筋疲労・PaCO2の下限約10〜15mmHg）があり、元栓の酸産生（ケトン体や乳酸の原因）を止めなければ根本治療にならない。",
                    resonanceScore: 0.93
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 202),
                    sourceDomainThing: "分子（HCO3−）と分母（PaCO2）の比率を保つ天秤シーソー",
                    mappingExplanation: "pHを7.4という水平に保つため、左皿の重炭酸イオンが半分に減ったなら、肺が急いで右皿のCO2を半分近くへ減らしてつり合いを取り戻そうとする。",
                    breakingBoundary: "シーソーの片側を完全にゼロにはできないように、生体には解剖学的死腔と呼吸筋の仕事限界があるため完全な100%代償（pH 7.40超え）には原則達しない。",
                    resonanceScore: 0.91
                )
            ],
            oralSessions: [oralSession],
            lastReport: report,
            isPinned: false,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -19),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -9)
        )
    }

    // MARK: - 3. 敗血症性ショックの血管透過性亢進（L1 / S3）

    private func buildSepticShockConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 3)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 301),
            title: "なぜ細菌「そのもの」ではなく「自分の免疫」がショックを起こすのか",
            causalQuestion: "敗血症性ショックで血管が開きすぎたり穴が開いたりする直接の引き金は何で、なぜ本来味方のはずの免疫が裏目に出るのですか？",
            expectedKeywords: ["サイトカイン", "一酸化窒素", "過剰", "血管拡張", "免疫"],
            isSatisfied: false
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 302),
            title: "「血液量は減っていないのに低血圧になる」理由",
            causalQuestion: "出血性ショックと違い出血していないのに、なぜ血圧が維持できなくなり臓器へ酸素が届かなくなるのですか？",
            expectedKeywords: ["血管拡張", "容器", "隙間", "漏れ", "有効循環"],
            isSatisfied: false
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 303),
            title: "Warm Shock（初期）を見逃しやすい臨床上の罠",
            causalQuestion: "「ショック＝手足が冷たく真っ青」と思い込んでいると、敗血症性ショックの初期を見逃してしまうのはなぜですか？",
            expectedKeywords: ["温かい", "皮膚血管", "代償", "心拍出量", "Cold"],
            isSatisfied: false
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 304),
            title: "qSOFA と乳酸値上昇が示す「細胞の酸素飢餓」",
            causalQuestion: "血圧が下がりきる前から呼吸数が速くなり意識がぼんやりしたり血中乳酸値が上がったりするのは、末梢の細胞で何が起きているからですか？",
            expectedKeywords: ["嫌気", "微小循環", "シャント", "ミトコンドリア", "灌流"],
            isSatisfied: false
        )

        let l1Draft = """
        敗血症性ショックは感染に対する生体反応が調節不全に陥り臓器障害を来す病態である。エンドトキシン等によりマクロファージが活性化してサイトカインストームを引き起こし、誘導型一酸化窒素合成酵素により血管が異常拡張する。さらに血管内皮細胞障害により血管透過性が亢進してサードスペースへ血漿が漏出し、血液分布異常性ショックと循環不全に陥る。
        """

        let modelDraft = """
        ### 「ホースが急に太くなり、さらに小さな穴だらけになる」危機
        出血性ショックは「ホースの中の水が減る事故」ですが、敗血症性ショックは血が1滴も外に出ていないのに起きます。原因は**「侵入した菌と戦おうとする自分の免疫の暴走」**です。

        #### ① なぜ血管が広がり、水が漏れ出すのか？
        細菌の毒素に驚いた白血球が、応援を呼ぶ警報物質（サイトカイン）を全身へ大量にばらまきます。警報を受けた血管は「白血球を現場の組織へ早く送り届けよう！」として、2つの変化を起こします。
        1. **血管の太さを一気に広げる（血管拡張）**：同じ血液量しか入っていないのに、入れ物である血管が急に太くなると、中の圧力（血圧）はスカスカに下がります。
        2. **血管の壁の隙間を広げる（透過性亢進）**：白血球が通り抜けやすいように壁のレンガに隙間を空けるため、そこから血液の液体成分（血漿）まで周囲の組織へドバドバ漏れ出します。

        この「入れ物の拡大＋中身の水漏れ」が重なり、心臓へ戻る血液が激減して脳や腎臓へ酸素が届かなくなります。

        #### ② 境界・臨床の罠：最初は「手足がポカポカ温かい（Warm Shock）」
        一般的なショックは血管が締まって「冷たく青白い」印象ですが、敗血症の初期（Warm shock）は末梢の血管がパッと開いて心臓も全力で血を送り出そうとするため、**血圧が下がっているのに手足は温かく頬が赤い**ことがあります。「手足が温かいから大丈夫」と判断すると、直後に心筋も疲れ切って一気に手足が冷たくなる破綻期（Cold shock）へ転落し手遅れになります。

        #### ③ 看護・救急トリアージでの典型的な落とし穴
        1. **収縮期血圧の数値だけを見て安心する**：「SBP 100mmHgだから様子見」ではなく、敗血症早期に現れる**頻呼吸・意識変容（不穏/せん妄＝qSOFA）・四肢の温感と脈圧拡大**の段階で迅速に血液培養と抗菌薬・補液へ繋ぐ。
        2. **輸液過剰による肺水腫とのジレンマ**：血管透過性が上がって穴だらけのため、大量輸液を続けると肺間質に水が漏れて酸素化が悪化する。動的指標（乳酸クリアランス等）と昇圧薬（ノルアドレナリン）併用のバランスを見守る。
        """

        let report = GapDiagnosticReport(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 5, item: 301),
            conceptId: cid,
            evaluatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -2),
            audience: .highSchoolPeer,
            readability: ReadabilityMetrics(
                totalCharacters: 184,
                sentenceCount: 3,
                averageSentenceLength: 61.3,
                kanjiRatio: 0.51,
                katakanaTermCount: 4,
                compoundKangoCount: 7,
                causalConnectorCount: 1,
                analogyMarkerCount: 0,
                boundaryMarkerCount: 0,
                plainJapaneseScore: 32.0
            ),
            jargonSuggestions: [
                JargonRewriteSuggestion(
                    term: "血管透過性亢進",
                    readingKana: "けっかんとうかせいこうしん",
                    plainReplacements: ["血管の壁の網目が粗くなって水分が外へ漏れ出すこと"],
                    everydayAnalogyHint: "「水を通さないホースが、目の粗いザルに変わる」ように描けます。",
                    occurrenceRangeStart: 121,
                    occurrenceRangeLength: 7
                ),
                JargonRewriteSuggestion(
                    term: "サードスペース",
                    readingKana: "さーどすぺーす",
                    plainReplacements: ["血管の外にある細胞どうしの隙間（むくみの溜まり場）"],
                    everydayAnalogyHint: "「血管という水道管の外側の空き地」と訳せます。",
                    occurrenceRangeStart: 131,
                    occurrenceRangeLength: 7
                )
            ],
            gaps: [
                DetectedGap(
                    category: .jargonCopOut,
                    severity: 3,
                    title: "難読医学用語の連続（サイトカインストーム・誘導型NO・サードスペース）",
                    explanation: "病態の専門用語を並べただけで、「なぜ本来体を守るための反応が、血管を広げて穴を開けるのか」という合目的性からの暴走が見えません。",
                    actionablePrompt: "「白血球を現場へ送るために血管を広げ隙間を空ける」という元の目的から説明しましょう。",
                    highlightedSnippet: "誘導型一酸化窒素合成酵素により血管が異常拡張する。"
                ),
                DetectedGap(
                    category: .boundaryFragility,
                    severity: 3,
                    title: "Warm shock と Cold shock の観察上の落とし穴が未記述",
                    explanation: "看護アセスメントで最も致命的なのは、初期の「手足が温かいショック」を見逃すことです。",
                    actionablePrompt: "出血性ショックとの体温・皮膚所見の違いを最後に書いてみましょう。",
                    highlightedSnippet: "血液分布異常性ショックと循環不全に陥る。"
                )
            ],
            satisfiedCheckpointIds: [],
            recommendedMastery: .l1JargonEcho,
            clarityScore: 30.0,
            causalClosureScore: 34.0,
            boundaryCompletenessScore: 15.0,
            overallFeynmanScore: 27.5,
            summaryFeedback: "医学用語の連結精度は高いですが、フェインマン基準では「なぜ免疫反応が血管を広げて穴を開けるのか」をホースや道路に置き換えて語る必要があります。"
        )

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "敗血症性ショックの血管透過性亢進",
            rubyTitle: "敗血症性《はいけつしょうせい》ショックの血管透過性亢進《けっかんとうかせいこうしん》",
            discipline: .nursingPathology,
            tags: ["#専門/病態生理/救急集中ケア", "#敗血症", "#要補強"],
            currentStage: .s3TripleAudit,
            masteryLevel: .l1JargonEcho,
            targetAudience: .highSchoolPeer,
            coreThesis: "感染に対する過剰な免疫サイトカイン放出が「血管の過剰拡張」と「血管内皮の間隙拡大による血漿漏出」を同時に引き起こし、出血なく循環血漿量不足と低血圧を招く。",
            markdownDraft: l1Draft,
            modelPlainDraft: modelDraft,
            boundaryCounterexample: "出血性・心原性ショックは早期から末梢血管収縮により四肢冷感（Cold）を呈するが、敗血症性ショック初期（Warm shock）は異常な血管拡張により末梢が温かく皮膚紅潮を伴うため、バイタルの軽微な頻脈・呼吸数増加（qSOFA指標）を見落とすと急激にCold shock・多臓器不全へ移行する。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 301),
                    documentTitle: "日本版敗血症診療ガイドライン（J-SSCG）解説",
                    chapterLabel: "敗血症（Sepsis-3）の定義と循環動態異常",
                    pageNumber: 24,
                    highlightedText: "敗血症性ショックは、循環不全および細胞・代謝異常が顕著に進行し死亡率が上昇した敗血症のサブセットであり、適切な輸液負荷にもかかわらず平均血圧65mmHg以上を保つために血管収縮薬を要し、かつ血清乳酸値2mmol/L超を呈する状態と定義される。",
                    userMarginNote: "「輸液（水足し）だけでは血圧が戻らない」のは、血管自体が緩み、壁から漏れ続けているから。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 302),
                    documentTitle: "集中治療看護テキスト — ショックの病態鑑別",
                    chapterLabel: "血液分布異常性ショックとWarm/Cold移行",
                    pageNumber: 186,
                    highlightedText: "敗血症性ショック初期のHyperdynamic状態では、全身血管抵抗の著減を心拍出量増大で補うため四肢は温かく脈圧が拡大する（Warm shock）が、心筋抑制と血管外漏出が進行すると急速に末梢冷感と乏尿（Cold shock）へ転じる。",
                    userMarginNote: "「手足が温かい＋発熱＋頻呼吸＋不穏」の段階でいかに早期抗菌薬・輸液に繋ぐかが救命の分水嶺。",
                    accentCategory: .counterexample,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 303),
                    documentTitle: "Surviving Sepsis Campaign 国際ガイドライン",
                    chapterLabel: "1時間バンドルと血管作動薬（ノルアドレナリン）",
                    pageNumber: 42,
                    highlightedText: "敗血症による低血圧または乳酸値4mmol/L以上に対しては迅速に晶質液30mL/kgの投与を開始し、輸液反応性に乏しい場合は平均血圧65mmHg以上を目標に第一選択の血管収縮薬としてノルアドレナリンを併用する。",
                    userMarginNote: "「広げすぎたホースを締め直す薬（ノルアドレナリン）」と「漏れた水を補う輸液」を両輪で使う根拠。",
                    accentCategory: .prerequisite,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -2)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [
                DraftRevision(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 301),
                    versionNumber: 1,
                    content: l1Draft,
                    audience: .highSchoolPeer,
                    jargonCount: 7,
                    readabilityScore: 32.0,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -2)
                )
            ],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 301),
                    sourceDomainThing: "緊急車両を通すため全車線を開放し、さらに周囲の歩道へ水を撒くように壁に隙間を空けた水圧ホース",
                    mappingExplanation: "本来は白血球という応援部隊を通しやすくするための緊急措置だが、ホース全体が急に太くブカブカになり、しかも継ぎ目から水が染み出して先端の噴射圧（血圧）がゼロに近づく。",
                    breakingBoundary: "ホースにただ水を足し続けると敗血症では漏れた水が肺や全身に溜まって重い肺水腫（ARDS）を悪化させるため、輸液と同時に血管を締める昇圧薬のバランス調整が必要。",
                    resonanceScore: 0.89
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 302),
                    sourceDomainThing: "真冬の暖房全開＋玄関・窓の全開換気（Warm Shock期の空回り）",
                    mappingExplanation: "心臓という暖房機が全力で熱い血を送り出しているため最初は部屋（皮膚表面）がぽかぽか温かいが、壁の隙間からエネルギーと水が外へ逃げ続けており、やがて燃料切れで一気に凍りつく。",
                    breakingBoundary: "暖房と違い、敗血症では血管内皮のグリコカリックス層が壊れて微小血栓（DIC）まで同時進行する点が生体の複合危機。",
                    resonanceScore: 0.87
                )
            ],
            oralSessions: [
                OralSession(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 9, item: 301),
                    conceptId: cid,
                    recordedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -2),
                    durationSeconds: 41.5,
                    transcript: "敗血症性ショックでは炎症サイトカインが一酸化窒素を出させて血管が急にゆるみ、さらに血管の壁に隙間ができて水分が外へ漏れます。だから最初のウォームショックでは手足が温かいまま血圧が下がるのですが、えーと、なぜその後急に手足が冷たくなるかという機序がうまくつながりませんでした。",
                    moraePerMinute: 278.0,
                    normalizedWaveformSamples: SeedBuilderSupport.makeOralWaveform(seed: 301, hesitationSeconds: [26.8, 35.1], duration: 41.5),
                    hesitationMarkers: [
                        OralHesitationMarker(
                            id: SeedBuilderSupport.uuid(namespace: ns, category: 8, item: 301),
                            secondOffset: 26.8,
                            durationSeconds: 1.7,
                            reasonLabel: "Warm→Cold移行の心筋抑制機序で言い淀み"
                        )
                    ],
                    detectedJargonCount: 3,
                    fluencyScore: 69.2
                )
            ],
            lastReport: report,
            isPinned: false,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -2)
        )
    }

    // MARK: - 4. 腎ネフロンの濾過圧バランス（L0 / S1）

    private func buildNephronFiltrationConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 4)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 401),
            title: "糸球体濾過圧を決める3つの力の綱引き",
            causalQuestion: "血液を押し出す力（糸球体血圧）に対して、それを押し返して尿を出にくくする2つの反対の力は何ですか？",
            expectedKeywords: ["膠質浸透圧", "アルブミン", "ボーマン嚢", "引き戻す", "尿管結石"],
            isSatisfied: false
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 402),
            title: "なぜ「出口（輸出細動脈）」を締めると濾過が増えるのか",
            causalQuestion: "血圧が下がって腎臓へ来る血が減ったとき、なぜ体が出口側の血管（輸出細動脈）を細く絞るのかイメージできますか？",
            expectedKeywords: ["水圧", "せき止める", "輸出", "圧を保つ", "アンジオテンシン"],
            isSatisfied: false
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 403),
            title: "鎮痛薬（NSAIDs）＋降圧薬（ARB）の危険な落とし穴",
            causalQuestion: "脱水気味の高齢者がロキソニン（NSAIDs）と降圧薬（ARB）を一緒に飲むと、なぜ突然尿が出なくなる（急性腎障害）のですか？",
            expectedKeywords: ["入口", "出口", "両方", "ゼロ", "プロスタグランジン"],
            isSatisfied: false
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 404),
            title: "ネフローゼ症候群（低アルブミン血症）が引き起こす濾過とむくみ",
            causalQuestion: "糸球体のフィルターが壊れてアルブミンが尿へ漏れ出すと、血管の中の水を引き止める力（膠質浸透圧）に何が起きますか？",
            expectedKeywords: ["膠質浸透圧", "低下", "浮腫", "むくみ", "間質"],
            isSatisfied: false
        )

        let modelDraft = """
        ### 腎臓の「水圧フィルター」を支える押し出しと引き戻しのバランス
        腎臓の糸球体は、血液をザルで濾してオシッコのもと（原尿）を作る工場です。ザルから水や老廃物を押し出すためには**3つの力の引き算（有効濾過圧）**で決まります。

        1. **押し出す力：糸球体の血圧（約50mmHg）** … 心臓から来た血がザルを外へ押す力。
        2. **引き戻す力①：血の中のタンパク質が水を吸う力（膠質浸透圧 約25mmHg）** … アルブミンという大きい分子がザルの中に残り、「水を逃がすな」と内側から引っ張ります。
        3. **引き戻す力②：受け皿側の水圧（ボーマン嚢内圧 約15mmHg）** … ザルの外側（受け皿）に溜まった水からの押し返し。

        差し引き **50 − 25 − 15 ＝ プラス10mmHg** の余力があるおかげで、毎日おしっこのもとが濾過され続けます。

        #### なぜ出口を絞ると濾過力が復活するのか？
        大出血や脱水で血圧が下がり、押し出す力が弱くなったとき、腎臓は**「水門の出口（輸出細動脈）をキュッと締める」**という妙技を使います。ホースの出口を指で少し塞ぐと中の水圧がグッと上がって穴から水が吹き出すように、出口を狭めることでザルの中の内圧を保ち尿を作り続けられるのです。

        #### 境界・反例：鎮痛薬＋降圧薬の「ダブルパンチ」
        さらに普段はプロスタグランジンという物質が**「入口（輸入細動脈）」を広げて**血を流し込んでくれています。もし脱水時に鎮痛薬（NSAIDs）を飲むと入口が閉じ、そこへ血圧の薬（ARB）が重なって出口までゆるゆるに開くと、**「入口から水が入らないのに出口はスカスカ」になってザルの水圧がゼロに落ち、急性の腎不全**を起こしてしまいます。

        #### ④ 看護・服薬指導での典型的な落とし穴
        1. **輸入細動脈と輸出細動脈の効果の逆転**：同じ「血管収縮」でも、入口を締めれば水が来なくなってGFRは低下、出口を適度に締めれば堰き止め効果で糸球体内圧が上がりGFRは保たれる。
        2. **シックデイ（発熱・下痢・食欲不振時）の服薬確認**：ARB/ACE阻害薬や利尿薬を飲んでいる高齢者が、腰痛等で市販のNSAIDsを併用し夏場に脱水になると急に無尿・高カリウム血症になりやすい。
        """

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "腎ネフロンの濾過圧バランス",
            rubyTitle: "｜腎ネフロン《じんねふろん》の濾過圧《ろかあつ》バランス",
            discipline: .nursingPathology,
            tags: ["#専門/病態生理/腎・酸塩基", "#糸球体濾過", "#臨床薬理", "#未着手"],
            currentStage: .s1SourceExcerpt,
            masteryLevel: .l0Unstarted,
            targetAudience: .highSchoolPeer,
            coreThesis: "糸球体濾過は「血管内静水圧 − 血漿膠質浸透圧 − ボーマン嚢内圧」の正味差圧で駆動され、輸入・輸出細動脈の径の対比制御によって血圧変動下でも安定維持される。",
            markdownDraft: "",
            modelPlainDraft: modelDraft,
            boundaryCounterexample: "NSAIDs（プロスタグランジン合成阻害による輸入細動脈収縮）＋RAAS阻害薬（ARB/ACEiによる輸出細動脈拡張）＋利尿薬（循環血漿量減少）の「Triple Whammy（3剤併用）」が重なると、糸球体毛細血管圧が急落し虚血性急性腎障害（AKI）を高率に引き起こす。また尿管結石ではボーマン嚢内圧の上昇により濾過圧が相殺される。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 401),
                    documentTitle: "標準生理学 腎と体液の調節",
                    chapterLabel: "第25章 糸球体濾過量（GFR）と自己調節能",
                    pageNumber: 718,
                    highlightedText: "有効濾過圧 ＝ 糸球体毛細血管血圧（約45–50mmHg）− 血漿膠質浸透圧（約25mmHg）− ボーマン嚢内圧（約10–15mmHg）。輸出細動脈の収縮は糸球体毛細血管圧を上昇させてGFRを維持する一方、輸入細動脈の過度な収縮は血流と濾過圧をともに低下させる。",
                    userMarginNote: "「入口を締めれば濾過が減る」「出口を締めれば（適度なら）濾過が増える」を庭の散水ホースで覚える。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 402),
                    documentTitle: "日本腎臓学会 AKI（急性腎障害）診療ガイドライン",
                    chapterLabel: "薬剤性腎前性AKI — Triple Whammy",
                    pageNumber: 64,
                    highlightedText: "利尿薬による体液量減少下にNSAIDsとRA系阻害薬（ARB/ACE阻害薬）を併用すると、輸入細動脈の収縮と輸出細動脈の拡張が重なり糸球体内圧が著しく低下してAKIを惹起する。",
                    userMarginNote: "夏場の脱水＋鎮痛剤＋高血圧薬のセットは在宅・病棟どちらでも最重要の見守りポイント。",
                    accentCategory: .counterexample,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 403),
                    documentTitle: "標準腎臓病学 — ネフローゼ症候群と浮腫機序",
                    chapterLabel: "糸球体基底膜障害による低アルブミン血症",
                    pageNumber: 214,
                    highlightedText: "大量のアルブミン尿喪失により血漿膠質浸透圧が低下すると、全身毛細血管での水分引き戻し力が減弱し血管外間質へ水が移行して全身性浮腫を呈する。",
                    userMarginNote: "同じ「膠質浸透圧」が糸球体では濾過を押し返し、全身の毛細血管では水を血管内に引き戻すという統一理解。",
                    accentCategory: .contrast,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 401),
                    sourceDomainThing: "小さな穴が多数空いた園芸用ホースの「蛇口（入口）」と「先端ノズル（出口）」",
                    mappingExplanation: "水道の元圧が弱くなったとき、先端ノズル（輸出細動脈）を指で少し押さえて出口を狭めると、ホース内部の圧が上がって途中の穴（糸球体）から勢いよく水が染み出し続ける。",
                    breakingBoundary: "現実のホースは出口を完全に塞いでも穴から出続けるが、腎臓では血液自体が全く流れ替わらないとタンパク質濃度（膠質浸透圧）が急上昇して結局濾過が止まる。",
                    resonanceScore: 0.90
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 402),
                    sourceDomainThing: "目の細かいドリップコーヒーの「注ぐお湯（血圧）」と「紙フィルターにしみ込む豆の吸水力（膠質浸透圧）」",
                    mappingExplanation: "コーヒーを落とす水圧に対して、フィルターの中の粉や受け皿の満杯コーヒー（ボーマン嚢内圧）が下に落ちるのを押し返しており、差引きの正味圧力だけで雫が落ちる。",
                    breakingBoundary: "ドリップと違い、腎臓の輸出細動脈（出口）はホルモンの指令で自律的に太さを変えて圧力を一定に保つ動的な自動水門を持っている。",
                    resonanceScore: 0.86
                )
            ],
            oralSessions: [],
            lastReport: nil,
            isPinned: false,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
        )
    }

    // MARK: - 四阶渐进苏格拉底对话阶梯（全 4 概念 × T0~T3）

    /// 构建本学科全部 4 个概念对应的 T0–T3 四阶苏格拉底追问梯。
    ///
    /// 【业务意图】：为日本看护师国家考试与临床病情评估学习者提供直击「代偿破绽、呼吸肌疲劳、血管通透性休克、GFR滤过压拮抗」的渐进追问。
    /// 【边界条件】：为每个概念生成 4 个阶梯（共 16 题）确定性 UUID，绝不与其他学科冲突。
    /// 【副作用说明】：纯内存值对象构造，无副作用。
    public func buildSocraticLadders() -> [SocraticPrompt] {
        let c1 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 1)
        let c2 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 2)
        let c3 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 3)
        let c4 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 4)

        return [
            // 概念1: 心不全の代償機構とうっ血機序
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 401),
                conceptId: c1,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "心臓のポンプ力が落ちて全身へ送る血が減ったとき、なぜ体は「交感神経」と「RAAS（レニン・アンジオテンシン・アルドステロン系）」を総動員して血圧と水分量を増やそうとし、それが慢性期にはかえって心臓を壊すことになるのですか？",
                hintExample: "出血ショックの数時間なら『脈を速め、血管を締め、おしっこを止めて水を抱え込む』ことは命を救います。しかし何年もの間、疲れた心臓に同じムチを打ち続けたらどうなるでしょう。",
                instantRevealAnswer: "急性期には頻脈・血管収縮・Na/水再吸収が脳や腎臓の血流を守る救命反応になりますが、慢性の心不全では『増えた水（前負荷）＋締まった血管（後負荷）』が弱ったポンプへ重い重荷としてのしかかり、心筋をさらに肥大・疲労させて悪循環（心室リモデリング）に陥ります。",
                rampVerificationQuestion: "β遮断薬やACE阻害薬が『最初は弱める薬に見えて、実は長期予後を延ばす』理由を1文で繋げてみてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 402),
                conceptId: c1,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "左心不全では「息苦しさ・ピンク色の泡の痰・横になれない（起座呼吸）」が出て、右心不全では「足のむくみ・首の血管の膨らみ」が出るのは、それぞれ心臓のすぐ手前のどこで交通渋滞が起きているからですか？",
                hintExample: "右心室→肺→左心室→全身の順で血が一周します。渋滞は必ず『詰まった関所のひとつ手前（上流）』に溜まります。",
                instantRevealAnswer: "左心室のすぐ上流は肺の血管なので、左心がさばけなくなると肺に水が溢れて（肺うっ血）横になると苦しくなります。対して右心室のすぐ上流は全身から戻る大静脈なので、右心が渋滞すると足・肝臓・頸静脈が水膨れになります。",
                rampVerificationQuestion: "右心不全で「左心の症状」が出ないのか、それとも左心不全が長引くと結局両方が渋滞しやすいのか整理してみましょう。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 403),
                conceptId: c1,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "左心不全の患者さんが夜中に突然苦しがって起き上がり、椅子に座って前かがみになると呼吸が少し楽になる（起座呼吸）生理的理由はどちらですか？",
                hintExample: "横になると足や腹部から心臓と肺へ一気に戻ってくる血液量（静脈還流）がどう変わるかに注目します。",
                binaryChoiceOptions: [
                    "起き上がることで重力により血液が下半身へ下がり、心臓と肺へ戻る水量が減って肺うっ血が一時的に軽くなるから",
                    "座った姿勢の方が横隔膜が肺を強く押し上げて、余分な血液を直接食道へ押し戻すことができるから"
                ],
                instantRevealAnswer: "臥位では下肢や腹部の血液が胸腔内へ戻って左心・肺の渋滞（前負荷）を急増させますが、座位・起立にすると重力で下肢へ血液が溜まり肺血管のうっ血圧が下がって呼吸が楽になります。",
                rampVerificationQuestion: "看護計画でベッドをセミファーラー位にしつつ『急激な体重増加』を毎朝チェックする意味を一言で答えてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 404),
                conceptId: c1,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "「エコー検査で心臓の縮む力（駆出率 LVEF 60%）が正常値なのに、重い肺うっ血で入院する高齢の心不全患者（HFpEF）」が急増しているのはなぜですか？",
                hintExample: "水を押し出す『縮み方』ではなく、次の血を受け入れる『膨らみやすさ（しなやかさ）』が硬くなっています。",
                binaryChoiceOptions: [
                    "高血圧や加齢で心筋の壁が硬く分厚くなり、収縮は保たれていても拡張期に血を十分に吸い込めず手前の肺へ圧力が跳ね返るから",
                    "駆出率が正常でも心臓弁が逆向きに開いて、すべての動脈血を直接静脈へ流してしまうから"
                ],
                instantRevealAnswer: "ポンプ性能は『よく絞れるか（収縮能）』と『しなやかに広がって満たせるか（拡張能）』の両輪です。壁が硬い拡張不全（HFpEF）では LVEF が高く見えても拡張末期圧が跳ね上がり重篤な肺うっ血を起こします。",
                rampVerificationQuestion: "『LVEF が正常＝心不全ではない』と言い切ってはいけない理由を1行でまとめてください。"
            ),
            // 概念2: 代謝性アシドーシスと呼吸性代償
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 411),
                conceptId: c2,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "重度の糖尿病ケトアシドーシスや腎不全で血液が酸性に傾いたとき（代謝性アシドーシス）、なぜ脳や心臓と全く無関係に見える「肺」が猛烈に深く速い呼吸（クスマウル大呼吸）を始めるのですか？",
                hintExample: "血液のpHはアルカリのスポンジ（HCO3−）と酸の気体（CO2）の『比』で決まっています。",
                instantRevealAnswer: "血液の緩衝式（H+ + HCO3− ⇄ H2CO3 ⇄ CO2 + H2O）では、酸性物質がたまってアルカリ（HCO3−）が減ったとき、相棒である酸性ガス（CO2）を肺からどんどん外へ吐き出して分母を減らすことで、血液の pH バランスを数分で緊急避難させられます。",
                rampVerificationQuestion: "「腎臓が数日かけて根本修理する間に、肺が数分で何をして時間を稼いでいるか」を1文にしてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 412),
                conceptId: c2,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "同じ「代謝性アシドーシス」でも、重度の下痢による場合と、敗血症（乳酸蓄積）やケトアシドーシスの場合で『アニオンギャップ（AG）』の値が違う理由を直感で説明できますか？",
                hintExample: "『アルカリの重炭酸（HCO3−）が外へ逃げて、代わりに塩素（Cl−）が穴埋めした場合』と、『体内で新しい酸のマイナスイオン（乳酸・ケトン体）が増えた場合』を比べます。",
                instantRevealAnswer: "下痢でHCO3−が抜けると電気的釣り合いを保つためCl−が増えて陰イオン合計の帳尻が合うのでAGは正常（正常AG型）です。一方、乳酸やケトン体など測っていない酸が増えるとHCO3−を消費してAGが大きく開きます（開大AG型）。",
                rampVerificationQuestion: "検査結果で『pH 7.22, HCO3− 12, AG 24』と見た瞬間、医師・看護師がまず何を疑うか考えてみましょう。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 413),
                conceptId: c2,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "代謝性アシドーシスの患者さんで動脈血ガスを取ったところ「pH 7.18、HCO3− 10 mEq/L、PaCO2 40 mmHg（基準値ど真ん中）」だったとき、正しい臨床判断はどちらですか？",
                hintExample: "重炭酸イオンが 10 まで減っているのに、本来なら 23 前後まで下がっているはずの CO2 が 40 もある状態です。",
                binaryChoiceOptions: [
                    "「PaCO2 40は正常」ではなく、十分な過換気ができておらず『呼吸性アシドーシスを合併した呼吸筋疲労・換気不全』の超危険サインと読む",
                    "PaCO2が基準値の35〜45に収まっているので、肺の代償が完璧に成功して安全圏に入ったと判断する"
                ],
                instantRevealAnswer: "Winters式（予測 PaCO2 = 1.5 × HCO3− + 8 ± 2）に当てはめると HCO3−=10 のときの予測 PaCO2 は約 23 mmHg です。40 もあるのは呼吸筋が疲れ切って CO2 を吐き出せなくなった混合性アシドーシス（挿管検討レベル）です。",
                rampVerificationQuestion: "『クスマウル大呼吸だった患者の呼吸数が急に落ちて穏やかに見えたとき』こそ最も警戒すべき理由を一言で書いてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 414),
                conceptId: c2,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "呼吸性代償はなぜ「血液の pH を完全に 7.40（基準値）まで戻し、さらに 7.45 以上へ行き過ぎる（過代償）」ことが原則として起きないのですか？",
                hintExample: "呼吸中枢へ「もっと速く呼吸せよ」と命令を出しているトリガー自体が『血液の酸性度（H+濃度）』だからです。",
                binaryChoiceOptions: [
                    "pHが正常値に近づくにつれて呼吸中枢への過剰換気刺激が弱まる負のフィードバックが働くため、通常は完全正常化まで戻しきらない",
                    "肺の気管支は一度に30回以上呼吸すると物理的に完全に閉じてしまう安全弁がついているから"
                ],
                instantRevealAnswer: "代償反応は生体の負のフィードバックなので、もし pH が 7.40 を完全に回復すれば過換気のドライブ自体が止まります。したがって代償だけで pH が逆側（アルカレミア）まで振れるなら別病態の合併を疑います。",
                rampVerificationQuestion: "pH・PaCO2・HCO3− の3つを見るとき『主病態（最初の崩れ）』と『代償』をどう見分けるか自分の言葉で整理してください。"
            ),
            // 概念3: 敗血症性ショックの血管透過性亢進
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 421),
                conceptId: c3,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "出血していない敗血症性ショックの患者さんで、なぜ出血性ショックと同じように血圧が急降下し、しかも点滴で水を足してもなかなか血圧が戻らないのですか？",
                hintExample: "血管という『ホース』の容量（太さ）と壁の隙間（水漏れ）の2つが同時に起きています。",
                instantRevealAnswer: "感染による過剰な炎症サイトカインが一酸化窒素（NO）を大量産生させて全身の血管をダランと拡張させ（入れ物の急拡大）、さらに血管内皮のつなぎ目が緩んで水分が組織の間質へ漏れ出す（血管透過性亢進）ため、血流量は変わらなくても循環血液量・末梢抵抗とも激減します。",
                rampVerificationQuestion: "「入れ物が広がること」と「壁から水が漏れること」の両方を日常のホースの比喩で説明してください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 422),
                conceptId: c3,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "敗血症性ショックの初期（Warm Shock）に、なぜ血圧が下がり始めているのに患者さんの手足は温かく頬が赤いことがあるのですか？",
                hintExample: "他のショック（出血・心原性）では末端を犠牲にして血管をギュッと締めるため冷たくなりますが、敗血症初期は逆が起きます。",
                instantRevealAnswer: "末梢血管が炎症で大きく開ききり、心臓もまだ力があって全身へ全力で血液を送り出している（Hyperdynamic状態）ため皮膚表面には温かい血がたくさん流れます。しかし組織の酸素利用や灌流圧はすでに危うく、やがて心筋抑制と漏れが進行すると一気に冷たくなるCold Shockへ転落します。",
                rampVerificationQuestion: "『手足が温かい＋発熱＋呼吸が速い＋ぼんやり不穏』を見たら何を疑うべきか一言で答えてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 423),
                conceptId: c3,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "敗血症性ショックの初期蘇生で、まず30mL/kgの輸液を行っても平均血圧 65 mmHg 以上が保てないとき、ただ点滴を無制限に追加せず『ノルアドレナリン（昇圧薬）』を併用する最大の理由はどちらですか？",
                hintExample: "ザルのようになった血管へ水だけを際限なく注ぎ足すと、漏れた水がどこへ溜まって致命的になるかを考えます。",
                binaryChoiceOptions: [
                    "緩みきった血管を締めて灌流圧を取り戻さない限り、過剰な輸液は穴の空いた血管壁から肺間質等へ漏れ出して重い肺水腫（呼吸不全）を悪化させるから",
                    "ノルアドレナリンには細菌の細胞壁を直接破壊する強力な抗菌作用が備わっているから"
                ],
                instantRevealAnswer: "血管内皮が傷害され透過性が亢進した状態で水（晶質液）だけを入れ続けると血管外へ逃げ肺水腫（ARDS）を招くため、血管収縮薬（ノルアドレナリン）でホースの径を締め直して平均血圧65mmHgを死守します。",
                rampVerificationQuestion: "『補液（中身を足す）』と『ノルアドレナリン（広がった管を締める）』の役割分担を一文でまとめましょう。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 424),
                conceptId: c3,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "敗血症患者で「血圧は 105/65 mmHg あったが、1分間に呼吸が26回あり、いつもより少し話が噛み合わず（不穏）、血清乳酸値（Lactate）が 3.8 mmol/L に上がっている」状態を見逃してはいけない理由はなぜですか？",
                hintExample: "収縮期血圧が下がるのは『代償が崩れかけた最後の段階』であり、細胞レベルの酸欠（乳酸上昇）や脳の異常はそれより前に出ます。",
                binaryChoiceOptions: [
                    "代償性頻脈で血圧が保たれていても微小循環はすでに酸素不足（潜在的組織低灌流・cryptic shock）に陥っており、血圧低下を待つと手遅れになるから",
                    "乳酸値が上がると腎臓の機能が自動的に10倍に活性化して血圧が一時的に上昇するため危険ではないから"
                ],
                instantRevealAnswer: "敗血症では血圧が崩れる前に、肺の頻呼吸・意識変容（qSOFA項目）および組織嫌気性代謝の指標である高乳酸血症（2 mmol/L超）が先行します。数値上の血圧だけで安心すると急激なCold Shock破綻を見逃します。",
                rampVerificationQuestion: "なぜバイタル測定で血圧だけでなく『呼吸数と意識状態』の2つを必ずセットで見るのか言葉にしてください。"
            ),
            // 概念4: 腎ネフロンの濾過圧バランス
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 431),
                conceptId: c4,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "腎臓の糸球体は単に「心臓の血圧で血を押し出す」だけでなく、内側から水を引っ張り戻す力（血漿膠質浸透圧）や受け皿からの押し返し（ボーマン嚢内圧）と綱引きをしています。もし大下痢・出血で血圧が下がったら、3つの力の足し算（有効濾過圧）はどうなりますか？",
                hintExample: "50 − 25 − 15 ＝ +10 mmHg だった押し出す圧力が、血圧 38 mmHg まで落ちた状況を計算してみます。",
                instantRevealAnswer: "引き戻す力（膠質浸透圧25＋嚢内圧15＝40mmHg）はすぐには変わらないため、糸球体血圧が40mmHg付近まで下がった時点で正味の濾過圧はゼロになり、原尿が作れず無尿（腎前性急性腎障害）へ傾きます。",
                rampVerificationQuestion: "有効濾過圧の3要素『押す力1つ』と『押し返す力2つ』を暗算できるように言葉にしてみてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 432),
                conceptId: c4,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "血圧が少し下がったとき、腎臓がわざわざ「出口側の細い血管（輸出細動脈）」をギュッと狭く締めるのは、ホースの口を指で押さえる現象の何とそっくりですか？",
                hintExample: "水道の元栓が少し弱くなっても、ホースの先（出口）を細く絞れば手前側の穴から勢いよく水が噴き出します。",
                instantRevealAnswer: "出口（輸出細動脈）をアンジオテンシンIIの力で少し堰き止めることで、手前の糸球体毛細血管内部の水圧（静水圧）を高く保ち、全身の血圧が多少揺らいでも一定の尿量（GFR）を安定させる自己調節機構です。",
                rampVerificationQuestion: "逆に『入口側（輸入細動脈）』をギュッと締めたら糸球体の水圧はどう変わるか即答してください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 433),
                conceptId: c4,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "ネフローゼ症候群で糸球体の網目が傷み大量のアルブミン（血漿タンパク）が尿へ漏れ出ると、全身の皮膚に強い「むくみ（浮腫）」が出るのはなぜですか？",
                hintExample: "血管の中に水を吸い止めていたスポンジ（アルブミン）が減ると、全身の毛細血管で水を血管内に引き戻す力（膠質浸透圧）が弱まります。",
                binaryChoiceOptions: [
                    "血中のアルブミン低下により血漿膠質浸透圧が落ち、全身の毛細血管から細胞間質へ漏れ出た水を血管内へ引き戻せなくなるから",
                    "アルブミンが尿へ出ると、血液中の白血球が全員皮膚の下へ移動して炎症水を溜め込むから"
                ],
                instantRevealAnswer: "血漿中のアルブミンは血管内の水を保持する膠質浸透圧の約8割を担っています。これが尿へ失われると低アルブミン血症となり、毛細血管で水分を再吸収できず全身の間質に水が溢れて浮腫が生じ、さらに循環血漿量減少からRAASも動いて悪化します。",
                rampVerificationQuestion: "『同じ膠質浸透圧の低下』が糸球体と全身の毛細血管でどんな役割を果たしているか1行で言い表してください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 434),
                conceptId: c4,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "夏場に脱水気味の高齢者が、高血圧の薬（ARB）とむくみ止めの利尿薬を飲んでいるうえに、膝が痛くて市販のロキソニン（NSAIDs）を飲み始めた途端に「尿が出なくなる（Triple Whammy）」最悪の仕組みはなぜ起きるのですか？",
                hintExample: "NSAIDsはプロスタグランジンを止めて『入口』を締め、ARBは『出口』をゆるめ、利尿薬は『元の水量』を減らします。",
                binaryChoiceOptions: [
                    "水量が減ったうえに『入口が閉じて血が入らず、出口が開きっぱなしで圧が溜まらない』状態が重なり、糸球体濾過圧がほぼゼロへ落ちるから",
                    "ロキソニンの粒が物理的に尿管の出口に詰まってボーマン嚢内圧を上昇させる尿管結石になるから"
                ],
                instantRevealAnswer: "腎血流がピンチのときに入口（輸入細動脈）を開いてくれていたプロスタグランジンを NSAIDs が止め、同時に出口（輸出細動脈）を締めて圧を稼いでいたアンジオテンシンIIを ARB が外すため、二重の安全装置が同時に外れて急性腎障害（AKI）を起こします。",
                rampVerificationQuestion: "尿管結石による『腎後性AKI』では3つの力のどれが跳ね上がって濾過が止まるのか比較して答えましょう。"
            )
        ]
    }
}
