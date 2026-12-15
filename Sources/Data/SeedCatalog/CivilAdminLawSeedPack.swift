import Foundation

/// 【职责说明】：构造「民法・行政法記述」学科的全套高质量日语种子课程（94条2項類推適用、不動産二重譲渡、取消訴訟の原告適格、不法行為の因果関係と過失相殺）。
/// 【设计模式】：具体抽象工厂 (Concrete Seed Factory)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)，严格还原日本司法試験・行政書士記述的因果推论结构。
public struct CivilAdminLawSeedPack: SeedPackProtocol {
    public let discipline: StudyDiscipline = .civilAdminLaw
    private let ns: UInt32 = 200

    /// 初始化民法・行政法記述学科种子包工厂。
    ///
    /// 【业务意图】：以无状态插件实例向 `SeedCatalogAssembler` 提供法学论述课程构建能力。
    /// 【边界条件】：无外部状态依赖，线程安全。
    /// 【副作用说明】：无副作用。
    public init() {}

    /// 构建民法・行政法記述学科的学习合集元数据。
    ///
    /// 【业务意图】：生成法律判例与条文因果论证明细合集元数据及天平几何封面配置。
    /// 【边界条件】：依赖确定性 UUID 与相对时间戳偏移。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public func buildDeck(referenceDate: Date) -> StudyDeck {
        StudyDeck(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 1, item: 1),
            title: "民法・行政法 記述因果構造",
            subtitle: "条文の丸暗記から「要件・利益衡量・帰責性」の論証鎖へ",
            discipline: .civilAdminLaw,
            tags: [
                "#資格/法律記述",
                "#資格/法律記述/民法",
                "#資格/法律記述/行政法",
                "#資格/法律記述/判例法理"
            ],
            coverSeed: 202,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -30),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
        )
    }

    /// 构建民法・行政法記述学科的 4 个深度概念单元。
    ///
    /// 【业务意图】：输出 94 条 2 项类推适用、不动产二重让渡、撤销诉讼原告适格与不法行为过失相抵教案。
    /// 【边界条件】：绑定给定 `deckId`。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public func buildConcepts(deckId: UUID, referenceDate: Date) -> [ConceptUnit] {
        [
            buildArticle94AnalogyConcept(deckId: deckId, referenceDate: referenceDate),
            buildDoubleTransferConcept(deckId: deckId, referenceDate: referenceDate),
            buildStandingToSueConcept(deckId: deckId, referenceDate: referenceDate),
            buildTortCausationOffsetConcept(deckId: deckId, referenceDate: referenceDate)
        ]
    }

    /// 构建民法・行政法記述学科的 12 节点无重叠概念图谱。
    ///
    /// 【业务意图】：构建民法外观法理、公示对抗、行政法保护范围与损害公平分担结构图谱。
    /// 【边界条件】：越界下标自动回退 `nil`，不发生运行时异常。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public func buildGraph(deckId: UUID, concepts: [ConceptUnit], referenceDate: Date) -> ConceptGraph {
        let c94 = concepts.indices.contains(0) ? concepts[0].id : nil
        let c177 = concepts.indices.contains(1) ? concepts[1].id : nil
        let cAdmin9 = concepts.indices.contains(2) ? concepts[2].id : nil
        let c709 = concepts.indices.contains(3) ? concepts[3].id : nil

        let n94 = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 1),
            conceptId: c94,
            title: "94条2項類推適用と外観法理",
            subtitle: "虚偽外観・帰責性・善意無過失",
            positionX: SeedBuilderSupport.gridPoint(column: 0, row: 0).x,
            positionY: SeedBuilderSupport.gridPoint(column: 0, row: 0).y,
            masteryLevel: .l3TransferMastery,
            hasBlindSpotWarning: false,
            gapCount: 0,
            isPinnedPosition: true,
            groupLabel: "取引安全・外観法理"
        )
        let n110 = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 2),
            conceptId: nil,
            title: "110条の法意重畳（意思外形非対応型）",
            subtitle: "承認範囲を超えた登記に無過失を要求",
            positionX: SeedBuilderSupport.gridPoint(column: 1, row: 0).x,
            positionY: SeedBuilderSupport.gridPoint(column: 1, row: 0).y,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "取引安全・外観法理"
        )
        let nForgery = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 3),
            conceptId: nil,
            title: "文書偽造による無断登記",
            subtitle: "真の所有者に帰責性がない反例",
            positionX: SeedBuilderSupport.gridPoint(column: 2, row: 0).x,
            positionY: SeedBuilderSupport.gridPoint(column: 2, row: 0).y,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "反例境界"
        )
        let n177 = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 4),
            conceptId: c177,
            title: "不動産二重譲渡と177条対抗要件",
            subtitle: "登記の先後による確定と自由競争",
            positionX: SeedBuilderSupport.gridPoint(column: 0, row: 1).x,
            positionY: SeedBuilderSupport.gridPoint(column: 0, row: 1).y,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 1,
            groupLabel: "物権変動"
        )
        let nMalicious = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 5),
            conceptId: nil,
            title: "背信的悪意者排除論",
            subtitle: "信義則違反者は「第三者」から除外",
            positionX: SeedBuilderSupport.gridPoint(column: 1, row: 1).x,
            positionY: SeedBuilderSupport.gridPoint(column: 1, row: 1).y,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "物権変動"
        )
        let nAdmin9 = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 6),
            conceptId: cAdmin9,
            title: "取消訴訟の原告適格（行訴法9条）",
            subtitle: "処分の根拠法令が守る個別的利益",
            positionX: SeedBuilderSupport.gridPoint(column: 0, row: 2).x,
            positionY: SeedBuilderSupport.gridPoint(column: 0, row: 2).y,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: true,
            gapCount: 3,
            groupLabel: "行政訴訟"
        )
        let n9Para2 = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 7),
            conceptId: nil,
            title: "9条2項の関連法令・侵害利益参酌",
            subtitle: "直接処分の名宛人以外への救済拡張",
            positionX: SeedBuilderSupport.gridPoint(column: 1, row: 2).x,
            positionY: SeedBuilderSupport.gridPoint(column: 1, row: 2).y,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: true,
            gapCount: 1,
            groupLabel: "行政訴訟"
        )
        let nReflex = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 8),
            conceptId: nil,
            title: "反射的利益の限界",
            subtitle: "単なる公益保護は原告適格を否定",
            positionX: SeedBuilderSupport.gridPoint(column: 2, row: 2).x,
            positionY: SeedBuilderSupport.gridPoint(column: 2, row: 2).y,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: false,
            gapCount: 1,
            groupLabel: "反例境界"
        )
        let nTort = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 9),
            conceptId: c709,
            title: "不法行為の因果関係と過失相殺",
            subtitle: "相当因果関係と損害の公平な分担",
            positionX: SeedBuilderSupport.gridPoint(column: 3, row: 1).x,
            positionY: SeedBuilderSupport.gridPoint(column: 3, row: 1).y,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: true,
            gapCount: 2,
            groupLabel: "不法行為"
        )
        let nFactor = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 10),
            conceptId: nil,
            title: "被害者の素因（体質・既往症）減額",
            subtitle: "722条2項類推による公平調整",
            positionX: SeedBuilderSupport.gridPoint(column: 3, row: 2).x,
            positionY: SeedBuilderSupport.gridPoint(column: 3, row: 2).y,
            masteryLevel: .l0Unstarted,
            hasBlindSpotWarning: false,
            gapCount: 1,
            groupLabel: "不法行為"
        )
        let nSubbuyer = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 11),
            conceptId: nil,
            title: "背信的悪意者からの転得者D",
            subtitle: "相対的構成によりD自身の善意悪性で判定",
            positionX: SeedBuilderSupport.gridPoint(column: 2, row: 1).x,
            positionY: SeedBuilderSupport.gridPoint(column: 2, row: 1).y,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "物権変動"
        )
        let nPhysicalTrait = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 12),
            conceptId: nil,
            title: "単なる身体的特徴の非減額境界",
            subtitle: "疾患でない体格差は素因減額の対象外",
            positionX: SeedBuilderSupport.gridPoint(column: 3, row: 0).x,
            positionY: SeedBuilderSupport.gridPoint(column: 3, row: 0).y,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: false,
            gapCount: 1,
            groupLabel: "反例境界"
        )

        let nodes = [
            n94, n110, nForgery,
            n177, nMalicious, nAdmin9,
            n9Para2, nReflex, nTort, nFactor,
            nSubbuyer, nPhysicalTrait
        ]

        let edges = [
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 1),
                sourceNodeId: n94.id,
                targetNodeId: n110.id,
                relationType: .causal,
                annotation: "本人の意思より外観が肥大した場合に無過失要件を追加"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 2),
                sourceNodeId: n94.id,
                targetNodeId: nForgery.id,
                relationType: .counterexample,
                annotation: "本人に外観作出の帰責性が全くない場合は保護不可"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 3),
                sourceNodeId: n177.id,
                targetNodeId: nMalicious.id,
                relationType: .counterexample,
                annotation: "単純悪意は保護するが背信的悪意は1条2項で排除"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 4),
                sourceNodeId: n94.id,
                targetNodeId: n177.id,
                relationType: .contrast,
                annotation: "権利なき外観信頼(94条2項) vs 適法な二重物権競争(177条)"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 5),
                sourceNodeId: nAdmin9.id,
                targetNodeId: n9Para2.id,
                relationType: .component,
                annotation: "平成16年改正により判断枠組みを明文化"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 6),
                sourceNodeId: nAdmin9.id,
                targetNodeId: nReflex.id,
                relationType: .counterexample,
                annotation: "一般公益のみを根拠とする主張は門前払い（却下）"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 7),
                sourceNodeId: nTort.id,
                targetNodeId: nFactor.id,
                relationType: .causal,
                annotation: "賠償額算定にあたり加害者と被害者の公平分担を貫徹"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 8),
                sourceNodeId: nMalicious.id,
                targetNodeId: nTort.id,
                relationType: .analogy,
                annotation: "いずれも形式的ルールの背後に信義則・公平理念が働く"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 9),
                sourceNodeId: n9Para2.id,
                targetNodeId: n94.id,
                relationType: .analogy,
                annotation: "形式文言の背後にある保護法益・利益衡量の拡張手法"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 10),
                sourceNodeId: nMalicious.id,
                targetNodeId: nSubbuyer.id,
                relationType: .counterexample,
                annotation: "背信性は個別の人に帰属するため転得者D自身が善意なら保護"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 11),
                sourceNodeId: nFactor.id,
                targetNodeId: nPhysicalTrait.id,
                relationType: .counterexample,
                annotation: "首が長い等の通常体格の範囲は減額してはならない判例限界"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 12),
                sourceNodeId: n94.id,
                targetNodeId: nSubbuyer.id,
                relationType: .contrast,
                annotation: "絶対的構成の94条2項転得者保護との異同対比"
            )
        ]

        return ConceptGraph(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 19, item: 1),
            deckId: deckId,
            title: "民法・行政法 要件効果と利益衡量の構造図",
            layoutMode: .hierarchicalCausal,
            nodes: nodes,
            edges: edges,
            inkDrawingData: nil,
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
        )
    }

    // MARK: - 1. 民法94条2項の類推適用と外観法理（L3 / S5）

    private func buildArticle94AnalogyConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 1)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 101),
            title: "なぜ直接適用ではなく類推適用なのか",
            causalQuestion: "不動産登記は通常「相手方と通謀して仮装売買」しなくても名義が残ることがあります。なぜ94条2項の趣旨を借りられるのですか？",
            expectedKeywords: ["通謀", "外観", "公信力", "帰責性", "信頼"],
            isSatisfied: true
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 102),
            title: "類推適用の3要件と「無過失」の分岐",
            causalQuestion: "第三者に「善意」だけで足りる場合と、「無過失」まで要求される場合（110条法意の重畳）はどう分かれ、なぜ差をつけるのですか？",
            expectedKeywords: ["意思", "無過失", "重い", "承認", "110条"],
            isSatisfied: true
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 103),
            title: "真正権利者に帰責性がない極端限界",
            causalQuestion: "全く無関係の他人が書類を偽造して勝手に登記を移した場合、94条2項類推が絶対に認められないのはなぜですか？",
            expectedKeywords: ["帰責性", "落ち度", "静的", "偽造", "保護"],
            isSatisfied: true
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 104),
            title: "転得者が現れた場合の「絶対的構成」",
            causalQuestion: "94条2項の悪意の相手方から買った転得者が「善意」だった場合、その転得者が保護されるのはなぜですか？",
            expectedKeywords: ["絶対的", "取引安全", "転得者", "承継", "善意"],
            isSatisfied: true
        )

        let modelAndDraft = """
        ### 日本の不動産登記に「公信力」がない穴を埋める安全装置
        日本の民法では、不動産登記簿に「Aさんの土地」と書いてあっても、実際にはAさんのものではない場合に「登記を信じて買った人」を無条件で守るルール（登記の公信力）がありません。これを貫くと、真の持ち主は安心できますが、取引相手は怖くて土地を買えません。

        そこで判例は、本来「ウソの契約（通謀虚偽表示）」のために作られた民法94条2項の考え方を応用し、**「真の持ち主に落ち度があってウソの登記（外観）が生まれ、それを信じて取引した第三者が現れたときは、真の持ち主より第三者を優先して守る」**という**外観法理**を築きました。

        #### ① 成立するための3つの歯車
        1. **ウソの外観が存在すること**（例：実際は自分の土地なのに、他人名義の登記になっている）
        2. **真の所有者に帰責性（落ち度）があること**（自分で他人名義にすることを承諾した、または他人の不実登記を知りつつ長期間放置した）
        3. **第三者の信頼（善意・場合により無過失）**

        #### ② 「善意だけでよい場合」と「無過失まで要る場合」の因果分岐
        - **本人がそのウソの登記を作ること自体に同意していた場合**：本人の落ち度が非常に大きいため、第三者は「ウソだと知らなかった（**善意**）」だけで保護されます（94条2項単独類推）。
        - **本人が許した範囲を超えて、代理人が勝手に自分名義の登記にしてしまった場合（意思外形非対応型）**：本人の落ち度が相対的に軽いため、バランスを取るために**民法110条の考え方を重ね、第三者にも「知らなかったことにつき落ち度がないこと（善意かつ無過失）」まで求めます**。

        #### ③ 境界・反例：権利証の盗難と文書偽造
        もし空き巣が印鑑と権利証を盗み出し、勝手に売買登記を偽造したケースでは、真の所有者に「ウソの外観を作った責任（帰責性）」が認められません。どれだけ買主が善意無過失でも、本人の落ち度なしに財産を奪うことはできないため、94条2項類推適用は否定されます。

        #### ④ 記述式・口述試験での典型的な落とし穴
        - **誤答例**：「本人の承諾があれば、第三者は善意無過失で保護される（110条重畳の要否を混同する）」
        - **合格表現**：まず「虚偽の外観作出につき本人が直接承認したか（94条2項単独類推＝善意のみ）」と「承認範囲を逸脱・不実登記を放置したに留まるか（110条法意の重畳＝善意かつ無過失）」を切り分け、必ず「登記に公信力がないため取引安全とのバランスを図る」理由を添える。
        """

        let rev1 = DraftRevision(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 101),
            versionNumber: 1,
            content: "民法94条2項は通謀虚偽表示の第三者保護規定であるが、不動産登記に公信力がないため、虚偽の外観・真の権利者の帰責性・第三者の信頼の3要件の下で類推適用される。意思外形非対応型では110条の法意により無過失が要求される。",
            audience: .highSchoolPeer,
            jargonCount: 6,
            readabilityScore: 43.0,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -21)
        )
        let rev2 = DraftRevision(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 102),
            versionNumber: 2,
            content: modelAndDraft,
            audience: .highSchoolPeer,
            jargonCount: 1,
            readabilityScore: 88.5,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -6)
        )

        let oralTranscript = """
        日本の不動産登記には、登記を信じたら無条件で所有権を得られるという「公信力」がありません。そのため本来なら、本当の持ち主でない人から買っても所有権は手に入りません。しかし、もし本当の持ち主自身が「税金対策などで知人名義にすることを承諾していた」あるいは「偽の登記を何年も放置していた」といった落ち度がある場合まで、事情を知らない買主を犠牲にするのは不公平です。そこで判例は民法94条2項を類推適用し、ウソの外観、真の権利者の落ち度、第三者の信頼が揃えば、買主を守るとしました。さらに持ち主が許した範囲を飛び越えて勝手な登記が作られたケースでは、持ち主の落ち度が少し軽いため、民法110条の考え方と合わせて買主にも「無過失」を要求してバランスを取ります。逆に泥棒が勝手に文書を偽造しただけなら持ち主に落ち度がないため、買主は守られません。
        """

        let oralSession = OralSession(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 9, item: 101),
            conceptId: cid,
            recordedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -6),
            durationSeconds: 58.2,
            transcript: oralTranscript,
            moraePerMinute: 326.0,
            normalizedWaveformSamples: SeedBuilderSupport.makeOralWaveform(seed: 201, hesitationSeconds: [26.0, 44.5], duration: 58.2),
            hesitationMarkers: [
                OralHesitationMarker(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 8, item: 101),
                    secondOffset: 26.0,
                    durationSeconds: 0.9,
                    reasonLabel: "110条法意の言い換え"
                )
            ],
            detectedJargonCount: 1,
            fluencyScore: 91.5
        )

        let report = GapDiagnosticReport(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 5, item: 101),
            conceptId: cid,
            evaluatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -6),
            audience: .highSchoolPeer,
            readability: ReadabilityMetrics(
                totalCharacters: 718,
                sentenceCount: 18,
                averageSentenceLength: 39.9,
                kanjiRatio: 0.32,
                katakanaTermCount: 2,
                compoundKangoCount: 3,
                causalConnectorCount: 8,
                analogyMarkerCount: 2,
                boundaryMarkerCount: 3,
                plainJapaneseScore: 88.5
            ),
            jargonSuggestions: [],
            gaps: [],
            satisfiedCheckpointIds: [cp1.id, cp2.id, cp3.id],
            recommendedMastery: .l3TransferMastery,
            clarityScore: 91.0,
            causalClosureScore: 93.0,
            boundaryCompletenessScore: 91.0,
            overallFeynmanScore: 91.6,
            summaryFeedback: "「登記に公信力がない」という前提問題から、帰責性の大小による善意／善意無過失の衡平分岐、偽造の反例まで完璧な構造で説明できています。"
        )

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "94条2項の類推適用と外観法理",
            rubyTitle: "民法《みんぽう》｜94条2項《きゅうじゅうよんじょうにこう》の類推適用《るいすいてきよう》と外観法理《がいかんほうり》",
            discipline: .civilAdminLaw,
            tags: ["#資格/法律記述/民法", "#物権・総則", "#外観法理", "#L3達人"],
            currentStage: .s5OralRetention,
            masteryLevel: .l3TransferMastery,
            targetAudience: .highSchoolPeer,
            coreThesis: "登記に公信力がない日本民法の構造上、真の権利者の「帰責性の重さ」に応じて第三者に善意または善意無過失を要求し、静的保護と取引安全の均衡を図る。",
            markdownDraft: modelAndDraft,
            modelPlainDraft: modelAndDraft,
            boundaryCounterexample: "他人が印鑑・登記識別情報を窃取または文書偽造して真の所有者に無断で登記名義を移転させた場合（最判昭和45年6月2日等の枠組みに照らし帰責性なし）、本人が不実登記の存続を知りながら異議なく放置し続けたような特段の事情がない限り、94条2項類推適用は否定される。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 101),
                    documentTitle: "民法（明治29年法律第89号）",
                    chapterLabel: "第94条（虚偽表示）第1項・第2項",
                    pageNumber: 94,
                    highlightedText: "相手方と通じてした虚偽の意思表示は、無効とする。２ 前項の規定による意思表示の無効は、善意の第三者に対抗することができない。",
                    userMarginNote: "条文上は「通謀」が必須だが、取引安全の要請から「明示の通謀」以外へも法理が射程拡張された。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -25)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 102),
                    documentTitle: "最高裁判所判決 昭和45年9月22日（民集24巻10号1424頁）",
                    chapterLabel: "94条2項・110条類推適用（意思外形非対応型）",
                    pageNumber: 1424,
                    highlightedText: "不動産の所有者が承諾した範囲を超えて不実の登記が作出された場合においても、右外観作出につき本人に承認と同視し得る程度の帰責性があるときは、民法94条2項、110条の法意に照らし、第三者が善意かつ無過失である限り所有者は無効を対抗できない。",
                    userMarginNote: "なぜ「無過失」が加わるのか？→本人の意思関与が間接的（承認範囲逸脱）だから相手にも注意義務を課す。",
                    accentCategory: .contrast,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -20)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 103),
                    documentTitle: "最高裁判所判決 昭和41年3月18日（民集20巻3号451頁）",
                    chapterLabel: "不実登記の放置による承認同視（不作為の帰責性）",
                    pageNumber: 451,
                    highlightedText: "不実の所有権移転登記がされたことを知りながら、真の所有者が約4年間にわたり何ら抹消手続をとらず漫然と放置していたときは、外観の存続を明示に承認したのと同視すべき帰責性がある。",
                    userMarginNote: "「自ら登記を作った」だけでなく「知って放置した不作為」も帰責性になる点が実戦頻出。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -15)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [rev1, rev2],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 101),
                    sourceDomainThing: "友人に社員証を貸して入館を許した結果、取引先が誤認したケース",
                    mappingExplanation: "「自分の看板（名義）を他人に使わせた」という落ち度があるため、その看板を信じて商談した客が保護される。ただし貸した範囲を勝手に超えて契約されたときは、客側にも確認不足がなかったか（無過失）が問われる。",
                    breakingBoundary: "社員証は一過性の識別ツールだが、不動産登記簿は国家が管理する公簿であるため、長期間の放置（不作為の帰責性）だけでも責任が認められ得る。",
                    resonanceScore: 0.90
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 102),
                    sourceDomainThing: "署名済みの白紙委任状に似た「名義貸し預金通帳」と印鑑盗難の違い",
                    mappingExplanation: "自ら通帳の名義貸しに同意していた場合は94条2項と同じく本人の帰責性が問われるが、泥棒に金庫を破られて印鑑と通帳を盗まれた場合は本人へ責任を負わせられない。",
                    breakingBoundary: "預金取引では銀行法上の本人確認義務や過失割合が問われる一方、不動産物権変動では「所有権がAとCのどちらに帰属するか」というオールオアナッシングの結論になる。",
                    resonanceScore: 0.88
                )
            ],
            oralSessions: [oralSession],
            lastReport: report,
            isPinned: true,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -25),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -6)
        )
    }

    // MARK: - 2. 不動産二重譲渡と対抗要件（L2 / S4）

    private func buildDoubleTransferConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 2)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 201),
            title: "なぜ二重譲渡が成立するのか",
            causalQuestion: "Bに売った瞬間に所有権がBへ移る（176条）はずなのに、なぜ同じ売主AからCへさらに売る契約が有効になり得るのですか？",
            expectedKeywords: ["不完全", "登記", "排他的", "相対的", "対抗要件"],
            isSatisfied: true
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 202),
            title: "単純悪意者が保護される理由",
            causalQuestion: "Cが「すでにAがBに売った」と知っていても（単純悪意）、先に登記を取ればCが勝つとされるのはなぜですか？",
            expectedKeywords: ["自由競争", "取引", "登記", "明確", "画一"],
            isSatisfied: true
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 203),
            title: "背信的悪意者の判断基準と限界",
            causalQuestion: "単純悪意から「背信的悪意者」へと一線を越えるのは具体的にどのような場合で、さらに転得者Dはどう扱われますか？",
            expectedKeywords: ["信義則", "害する", "高値", "転得者", "相対的"],
            isSatisfied: false
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 204),
            title: "登記と「取消後の第三者」「解除後の第三者」との接続",
            causalQuestion: "契約の取消しや解除の後に現れた第三者との優劣も177条の対抗関係（登記の先後）で処理されるのはなぜですか？",
            expectedKeywords: ["復帰的", "対抗関係", "登記", "96条", "545条"],
            isSatisfied: true
        )

        let draft = """
        ### 「契約すれば所有権は移る」のに「登記した者が勝つ」理由
        民法176条では、土地は契約の合意だけで買主Bのものになります。ところが177条は「登記がないと第三者に対抗できない」と定めています。

        ここで不思議な点が起きます。すでにAはBに売って無権利者になったはずなのに、後からAがCにも売った場合、**Cが先に登記を済ませればCが完全な所有者になってしまいます**。判例はこれを**「登記を移すまでは、Bの所有権はまだ完全には世の中に確定していない（不完全物権変動）」**と説明し、AとCの売買は自由競争の枠内と捉えます。

        #### なぜ「知っていたC（単純悪意者）」まで勝つのか？
        「Bが先に買ったと知っていたらダメ」にすると、「知っていたかどうか」を毎回裁判で調べる必要があり不動産取引が混乱します。そのため「登記を取った方が勝ち」という明確なルールを優先し、単なる悪意者は保護されます。

        ただし、**「Bを困らせるためだけに安く買い叩く」「Bに高値で売りつける嫌がらせ目的」のように信義則に反する背信的悪意者**は、そもそも177条が守ろうとする「第三者」に含まれないとして保護を否定されます。
        """

        let modelDraft = """
        ### 1分で掴む民法177条・二重譲渡の論理構造
        「先に契約したBの所有権が、なぜ後から来たCの登記でひっくり返るのか？」という疑問は、**権利の発生（契約）と確定（登記）を2段階に分けて考える**とすっきり解けます。

        #### ① なぜ売主Aから第2の買主Cへ売れるのか？
        契約した時点でBは所有権を得ますが、**登記を自分の名義に移すまでは、外部から見えない「仮確定」の状態（不完全な物権変動）**に留まります。そのため登記簿上まだA名義が残っている限り、Cから見てもAは取引相手になり得るし、Cが先に登記を入れた瞬間にBの仮権利は確定的にCへ奪われます（BはAに対し損害賠償＝履行不能責任を問う道へ進みます）。

        #### ② なぜ「単純悪意者」は勝ち、「背信的悪意者」は負けるのか？
        資本主義の自由競争では「登記というゴールテープを先に切った者が勝つ」というシンプルな基準が取引を迅速にします。仮に「先行契約を知っていたら負け」とすれば、常に内心の調査が必要になり不動産市場が麻痺します。よって**「先に売られたと知っていただけ（単純悪意）」ならCは保護されます**。
        しかし、Bが登記し忘れている隙を突いて不当な高値で買い戻させようとする嫌がらせ目的など、**自由競争の範囲を著しく逸脱し信義則に反する者（背信的悪意者）**は、そもそも「第三者」から除外されBが登記なしで勝てます。

        #### ③ 境界論点：背信的悪意者からの転得者Dの扱い
        背信的悪意者Cからさらに土地を買った転得者Dがいた場合、D自身が背信的悪意者でなければ、**Dは保護されます（相対的構成）**。Cが背信的だからといって土地の流通が永久に止まるわけではなく、悪性はC個人に限って判断されるためです。

        #### ④ 記述式での典型的な落とし穴
        - **誤答例**：「Cは先に売買があったことを知っていた悪意者だから、177条の『第三者』に当たらない」
        - **合格表現**：「知っていただけ（単純悪意）」は自由競争の枠内ゆえ保護され、**登記の欠缺を主張することが信義則に反する背信的事情**がある場合に初めて第三者から排除される点を明確に言い切る。
        """

        let rev1 = DraftRevision(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 201),
            versionNumber: 1,
            content: "二重譲渡において第一譲受人と第二譲受人は対抗関係に立ち、民法177条により登記の先後で優劣を決する。自由競争原理から単純悪意者は第三者に該当するが、実体上信義則に反する背信的悪意者は第三者から排除される。",
            audience: .domainNovice,
            jargonCount: 5,
            readabilityScore: 46.0,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -14)
        )
        let rev2 = DraftRevision(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 202),
            versionNumber: 2,
            content: draft,
            audience: .domainNovice,
            jargonCount: 1,
            readabilityScore: 82.0,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -4)
        )

        let report = GapDiagnosticReport(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 5, item: 201),
            conceptId: cid,
            evaluatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -4),
            audience: .domainNovice,
            readability: ReadabilityMetrics(
                totalCharacters: 446,
                sentenceCount: 10,
                averageSentenceLength: 44.6,
                kanjiRatio: 0.34,
                katakanaTermCount: 1,
                compoundKangoCount: 3,
                causalConnectorCount: 5,
                analogyMarkerCount: 0,
                boundaryMarkerCount: 2,
                plainJapaneseScore: 82.0
            ),
            jargonSuggestions: [
                JargonRewriteSuggestion(
                    term: "不完全物権変動",
                    readingKana: "ふかんぜんぶっけんへんどう",
                    plainReplacements: ["登記するまでは外部に対して未確定な権利状態"],
                    everydayAnalogyHint: "「先着順で座席番号を登録するまでは仮予約扱い」と言い換えると直感的です。",
                    occurrenceRangeStart: 185,
                    occurrenceRangeLength: 7
                )
            ],
            gaps: [
                DetectedGap(
                    category: .boundaryFragility,
                    severity: 2,
                    title: "背信的悪意者からさらに買った「転得者」の結論が未記述",
                    explanation: "「背信的悪意者C」がさらに善意または単純悪意のDへ売却したとき、Dが保護されるか（絶対的排除か相対的構成か）という記述頻出の境界線が抜けています。",
                    actionablePrompt: "Cが背信的悪意者だったとしても、その次の買主Dが普通の人ならどうなるか追記しましょう。",
                    highlightedSnippet: "「第三者」に含まれないとして保護を否定されます。"
                )
            ],
            satisfiedCheckpointIds: [cp1.id, cp2.id],
            recommendedMastery: .l2CausalClosure,
            clarityScore: 84.0,
            causalClosureScore: 85.0,
            boundaryCompletenessScore: 68.0,
            overallFeynmanScore: 80.2,
            summaryFeedback: "自由競争と明確性という177条の制度趣旨が明快です。転得者の扱いに加え、日常のたとえ話を1つ入れると完璧です。"
        )

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "不動産二重譲渡と対抗要件",
            rubyTitle: "不動産二重譲渡《ふどうさんにじゅうじょうと》と対抗要件《たいこうようけん》",
            discipline: .civilAdminLaw,
            tags: ["#資格/法律記述/民法", "#物権変動", "#177条"],
            currentStage: .s4SocraticRepair,
            masteryLevel: .l2CausalClosure,
            targetAudience: .domainNovice,
            coreThesis: "意思表示による物権変動は登記を経るまで第三者に対し未確定状態にあり、登記の先後という画一基準を基本としつつ、信義則を著しく害する背信的悪意者のみを個別排除する。",
            markdownDraft: draft,
            modelPlainDraft: modelDraft,
            boundaryCounterexample: "背信的悪意者Cからさらに譲り受けた転得者Dは、D自身が背信的悪意者でない限り民法177条の「第三者」として保護される（最判平成8年10月29日）。また相続放棄と登記のように対抗関係が問題となる局面と、無権利者からの譲受（そもそも177条不適用）との峻別が境界線になる。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 201),
                    documentTitle: "民法 第177条（不動産に関する物権の変動の対抗要件）",
                    chapterLabel: "第2編 物権 第1章 総則",
                    pageNumber: 177,
                    highlightedText: "不動産に関する物権の得喪及び変更は、不動産登記法その他の登記に関する法律の定めるところに従いその登記をしなければ、第三者に対抗することができない。",
                    userMarginNote: "「第三者」とは当事者及び包括承継人以外で、登記の欠缺を主張する正当な利益を有する者。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -16)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 202),
                    documentTitle: "最高裁判所判決 昭和43年8月2日（民集22巻8号1571頁）",
                    chapterLabel: "背信的悪意者排除論の確立",
                    pageNumber: 1571,
                    highlightedText: "実体上物権変動があった事実を知る者において、右物権変動についての登記の欠缺を主張することが信義に反するものと認められる事情がある場合には、かかる背信的悪意者は民法177条にいう第三者に当たらない。",
                    userMarginNote: "単なる知情（単純悪意）では足りず、相手を害する目的や社会通念上の背信性が要件。",
                    accentCategory: .counterexample,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -12)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 203),
                    documentTitle: "最高裁判所判決 平成8年10月29日（民集50巻9号2506頁）",
                    chapterLabel: "背信的悪意者からの転得者と相対的構成",
                    pageNumber: 2506,
                    highlightedText: "背信的悪意者から目的不動産を譲り受けた転得者は、転得者自身が第一譲受人に対して登記欠缺の主張が信義則に反する背信的悪意者に当たらない限り、第一譲受人に対して所有権取得を対抗できる。",
                    userMarginNote: "背信性は「C個人の主観的悪性」なので、転得者Dには承継されない。",
                    accentCategory: .contrast,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -8)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [rev1, rev2],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 201),
                    sourceDomainThing: "人気レストランの先着確定席登録と転売ヤーの妨害買い",
                    mappingExplanation: "電話で仮予約した人（B）がいても、公式アプリで確定登録（登記）を先に済ませた客（C）が優先されるのが原則。ただしBへの嫌がらせ目的で買い占める悪質業者（背信的悪意者）だけは店側が入店拒否できる。",
                    breakingBoundary: "レストランの席は店側（A）が任意にキャンセル処理できるが、不動産取引では負けた側のBはAに対して損害賠償請求（債務不履行）を行う法的構造となる。",
                    resonanceScore: 0.84
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 202),
                    sourceDomainThing: "バトンリレーの公式記録板（登記）と選手間の内密な予約",
                    mappingExplanation: "「自分が先に約束した」と口頭で言い合っても第三者からは確認しようがないため、公的な掲示板へ名前を書き込んだ者が勝つというルールで市場の秩序を保つ。",
                    breakingBoundary: "背信的悪意者から買った善意の転得者Dを救う「相対的構成」のように、一度失格になった選手のバトンでも次の無実な走者が有効に受け取れる点がスポーツの失格ルールと異なる。",
                    resonanceScore: 0.87
                )
            ],
            oralSessions: [
                OralSession(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 9, item: 201),
                    conceptId: cid,
                    recordedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -4),
                    durationSeconds: 49.0,
                    transcript: "民法177条の二重譲渡では、先に契約した人が登記をしていないと、後から契約して先に登記した人の方が完全な持ち主になります。ただ単に先に買われたと知っていただけの悪意者も自由競争なので勝ちますが、嫌がらせ目的などの背信的悪意者は第三者から外されます。えっと、その背信的悪意者からさらに買った人の扱いは……ちょっとすぐに出てきません。",
                    moraePerMinute: 288.0,
                    normalizedWaveformSamples: SeedBuilderSupport.makeOralWaveform(seed: 202, hesitationSeconds: [36.5], duration: 49.0),
                    hesitationMarkers: [
                        OralHesitationMarker(
                            id: SeedBuilderSupport.uuid(namespace: ns, category: 8, item: 201),
                            secondOffset: 36.5,
                            durationSeconds: 1.5,
                            reasonLabel: "転得者Dの相対的構成で詰まり"
                        )
                    ],
                    detectedJargonCount: 1,
                    fluencyScore: 78.0
                )
            ],
            lastReport: report,
            isPinned: false,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -16),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -4)
        )
    }

    // MARK: - 3. 行政処分の取消訴訟における原告適格（L1 / S3）

    private func buildStandingToSueConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 3)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 301),
            title: "「法律上の利益」と「反射的利益」の分かれ目",
            causalQuestion: "近隣住民が騒音や危険で困っていても、なぜ「単なる事実上の不利益（反射的利益）」なら原告になれず、「法的保護利益」ならなれるのですか？",
            expectedKeywords: ["根拠法令", "公益", "個々人", "利益", "保護"],
            isSatisfied: false
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 302),
            title: "行政事件訴訟法9条2項の2段階アプローチ",
            causalQuestion: "直接処分を受けた本人以外（周辺住民など）について裁判所が原告適格を判断する際、条文の文言だけでなく何を見ますか？",
            expectedKeywords: ["関連法令", "趣旨", "目的", "重大な損害", "性質"],
            isSatisfied: false
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 303),
            title: "距離・範囲による線引き基準",
            causalQuestion: "原子力発電所や鉄道高架化のように周辺影響が広い処分では、どこまでの住民が「個別的利益」を持つと線引きされますか？",
            expectedKeywords: ["直接", "重大", "生命", "身体", "範囲"],
            isSatisfied: false
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 304),
            title: "既存業者の競業利益と距離制限規定の有無",
            causalQuestion: "新規店舗の許可取消しを既存ライバル店が求める場合、なぜ「公衆浴場」では原告適格が認められ「一般薬局・風俗」等と結論が分かれ得るのですか？",
            expectedKeywords: ["距離制限", "過当競争", "衛生", "保護趣旨", "自由競争"],
            isSatisfied: false
        )

        let l1Draft = """
        取消訴訟の原告適格は行政事件訴訟法9条1項の「法律上の利益を有する者」であり、判例は法律上保護された利益説を採用する。処分根拠法規が不特定多数者の一般的公益のみならず、個々人の個別的利益をも保護する趣旨を含むか否かを、同条2項に基づき関連法令の趣旨・目的及び侵害利益の内容・性質を参酌して判断する。単なる事実上の利益や反射的利益を有するに過ぎない者は原告適格を欠き却下判決となる。
        """

        let modelDraft = """
        ### 「迷惑を受けた人全員が裁判を起こせる」わけではない理由
        例えば市役所が新しい道路やマンションの建築許可を出したとき、街の全員が「景色が変わる」「少し交通量が増える」と次々取消訴訟を起こせたら、行政手続きが一切前に進まなくなってしまいます。そこで裁判所は**「その法律は、世の中全体の利益だけでなく、あなた個人の具体的な安全や生活まで守ろうとしているか？」**で入口の門番（原告適格）をしています。

        #### ① 判定の核心：「公益」か「個別的利益」か
        - **反射的利益（門前払い＝却下）**：たとえば「公園の近くに住んでいて散歩が楽しみだったのに、公園が廃止された」というケース。公園法は市民全体の福祉（一般公益）のための法律であって、「Aさんの毎日の散歩権」を個別に保障したわけではないため原告になれません。
        - **法律上保護された利益（原告適格あり）**：逆に、鉄道の高架化事業や危険物施設の許可で「すぐ隣の住民が、騒音・振動や爆発事故で健康や命に直接・重大な被害を受ける」場合は、関係法令が**周辺住民一人ひとりの健康・生命を個別に守る趣旨も含んでいる**と解釈され、原告として裁判を起こせます。

        #### ② 行訴法9条2項の4つの虫眼鏡
        直接許可をもらった業者ではなく「周りの住民」を救うため、平成16年改正で9条2項が追加されました。判断するときは①処分の根拠条文の言葉だけを見ず、②**関連する別の法令（環境基準法など）の趣旨や目的**、③**もし違法な処分がされたときに住民が受ける被害の深刻さ（命や健康か、単なる景観や売上減少か）**まで広げて総合判定します。

        #### ③ 境界事例：経済的損失（同業者の営業権）
        「近くに新しい競合店が許可されるとウチの売上が落ちる」という同業者の主張は、自由競争の枠内であり根拠法規が既存店の売上を守る趣旨ではないため、原則として原告適格が否定されます（距離制限規定がある場合を除く）。

        #### ④ 行政法記述式での典型的な落とし穴
        - **誤答例**：「近隣住民は騒音や環境悪化の被害を実際に受けているのだから、それだけで法律上の利益がある」
        - **合格表現**：単なる事実上の損害の大きさではなく、必ず**「処分の根拠法令および関連法令の趣旨・目的（行訴法9条2項）」が、その損害を受けない利益を一般公益に吸収解消せず個々人の個別的利益としても保護しているか**という法規解釈の橋を架ける。
        """

        let rev1 = DraftRevision(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 301),
            versionNumber: 1,
            content: l1Draft,
            audience: .highSchoolPeer,
            jargonCount: 7,
            readabilityScore: 30.5,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3)
        )

        let report = GapDiagnosticReport(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 5, item: 301),
            conceptId: cid,
            evaluatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3),
            audience: .highSchoolPeer,
            readability: ReadabilityMetrics(
                totalCharacters: 205,
                sentenceCount: 3,
                averageSentenceLength: 68.3,
                kanjiRatio: 0.52,
                katakanaTermCount: 0,
                compoundKangoCount: 9,
                causalConnectorCount: 0,
                analogyMarkerCount: 0,
                boundaryMarkerCount: 0,
                plainJapaneseScore: 30.5
            ),
            jargonSuggestions: [
                JargonRewriteSuggestion(
                    term: "法律上保護された利益説",
                    readingKana: "ほうりつじょうほごされたりえきせつ",
                    plainReplacements: ["法律があなた個人の利益まで守るつもりで書かれているかを基準にする考え方"],
                    everydayAnalogyHint: "「入場パスを持っている人だけが本案の土俵に上がれる判定ルール」と表現できます。",
                    occurrenceRangeStart: 37,
                    occurrenceRangeLength: 11
                ),
                JargonRewriteSuggestion(
                    term: "反射的利益",
                    readingKana: "はんしゃてきりえき",
                    plainReplacements: ["みんなを守るルールのおこぼれで受けていた事実上のメリット"],
                    everydayAnalogyHint: "「街灯がついたおかげで夜道が明るくなった」ような間接的な恩恵に例えましょう。",
                    occurrenceRangeStart: 162,
                    occurrenceRangeLength: 5
                )
            ],
            gaps: [
                DetectedGap(
                    category: .jargonCopOut,
                    severity: 3,
                    title: "漢字率 52%・四字以上の法律熟語が未分解のまま連続",
                    explanation: "基本書の定義文をそのまま書き写しており、初めて聴く人には「一般的公益」と「個別的利益」の違いが抽象的すぎて伝わりません。",
                    actionablePrompt: "「どんな被害なら個別的利益と認められ、どんな不満なら反射的利益になるのか」具体例を対比させてください。",
                    highlightedSnippet: "不特定多数者の一般的公益のみならず、個々人の個別的利益をも保護する趣旨を含むか否か"
                ),
                DetectedGap(
                    category: .causalLeap,
                    severity: 3,
                    title: "なぜ入口で原告を絞るのか（制度理由）が欠落",
                    explanation: "条文要件だけでなく「なぜ被害を受けた人全員を原告にしないのか」という前提動機を語ると記述の説得力が一気に上がります。",
                    actionablePrompt: "冒頭に「もし誰でも訴えられたら何が困るか」を1文入れてみましょう。",
                    highlightedSnippet: "法律上の利益を有する者"
                )
            ],
            satisfiedCheckpointIds: [],
            recommendedMastery: .l1JargonEcho,
            clarityScore: 28.0,
            causalClosureScore: 26.0,
            boundaryCompletenessScore: 18.0,
            overallFeynmanScore: 24.5,
            summaryFeedback: "法律用語を正確に暗記できている強みがありますが、専門外の人には固すぎる文体です。公園廃止や鉄道騒音・競合店の具体例で比較すると一気に L2 以上へ飛躍します。"
        )

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "取消訴訟における原告適格",
            rubyTitle: "行政処分《ぎょうせいしょぶん》の取消訴訟《とりけしそしょう》における原告適格《げんこくてきかく》",
            discipline: .civilAdminLaw,
            tags: ["#資格/法律記述/行政法", "#行政事件訴訟法9条", "#要補強"],
            currentStage: .s3TripleAudit,
            masteryLevel: .l1JargonEcho,
            targetAudience: .highSchoolPeer,
            coreThesis: "処分の直接の名宛人以外の者が訴訟を起こすには、根拠法令および関連法令が「一般公益」だけでなく「その者の生命・身体等の個別的利益」まで保護している必要がある。",
            markdownDraft: l1Draft,
            modelPlainDraft: modelDraft,
            boundaryCounterexample: "競合他社への公衆浴場許可（距離制限あり＝原告適格肯定）と、距離制限規定のない一般許可における既存業者の単なる売上減少主張（自由競争内の事実上の利益＝原告適格否定）。同じ経済的不利益でも法規の目的によって結論が真逆になる。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 301),
                    documentTitle: "行政事件訴訟法 第9条第1項・第2項",
                    chapterLabel: "第2章 抗告訴訟 第1節 取消訴訟",
                    pageNumber: 9,
                    highlightedText: "２ 裁判所は、処分又は裁決の相手方以外の者について前項に規定する法律上の利益の有無を判断するに当たっては、当該処分又は裁決の根拠となる法令の規定の文言のみによることなく、当該法令の趣旨及び目的並びに当該処分において考慮されるべき利益の内容及び性質を考慮するものとする。",
                    userMarginNote: "9条2項のキーワード：「文言のみによることなく」「趣旨及び目的」「関連法令」「重大な損害」。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 302),
                    documentTitle: "最高裁判所大法廷判決 平成17年12月7日（小田急線高架化訴訟）",
                    chapterLabel: "都市計画事業認可の原告適格",
                    pageNumber: 2645,
                    highlightedText: "事業地の周辺に居住する住民のうち、当該事業が実施されることにより騒音・振動等による健康又は生活環境に係る著しい被害を直接的に受けるおそれのある者は、本件事業認可の取消しを求める原告適格を有する。",
                    userMarginNote: "平成16年行訴法改正を受けて大法廷が原告適格を大きく広げた象徴的判例。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -4)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 303),
                    documentTitle: "最高裁判所判決 平成1年2月17日（新潟空港訴訟）／昭和37年1月19日（公衆浴場営業許可）",
                    chapterLabel: "競業者の原告適格と距離制限規定の役割",
                    pageNumber: 56,
                    highlightedText: "公衆浴場法における適正配置・距離制限規定は、過当競争による既存業者の経営破綻と公衆衛生水準の低下を防止する趣旨を含むため、既存業者は新規営業許可の取消しを求める原告適格を有する。",
                    userMarginNote: "同じ経済的競合でも「距離制限の有無」によって原告適格が分かれる決定的な比較事例。",
                    accentCategory: .contrast,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [rev1],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 301),
                    sourceDomainThing: "マンション管理組合の修繕議案に対する「同じ棟の住人」と「向かいの通行人」",
                    mappingExplanation: "「景観が変わって残念だ」という通行人は反射的利益に過ぎないが、修繕工事の足場や振動で直接壁にヒビが入る隣室住人は個別的利益を侵害されるため異議を申し立てる資格がある。",
                    breakingBoundary: "マンションでは所有権契約に基づく直接関係があるが、行政訴訟では私法上の契約ではなく「公法上の根拠法令の保護範囲」という立法者意思の解釈が判断軸となる。",
                    resonanceScore: 0.86
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 302),
                    sourceDomainThing: "防波堤建設で守られる「海沿いの住宅」と「ついでに釣りが楽しめた観光客」",
                    mappingExplanation: "法律が堤防を作ったのは海沿い住民の命（個別的利益）を守るため。観光客が景色を楽しめていたのは「そのおかげで得られた副産物（反射的利益）」なので、防波堤の仕様変更に法的な異議申立て資格を持たない。",
                    breakingBoundary: "しかし近年では関連環境法令の参酌（9条2項）により、従来は反射的利益とされた環境・騒音被害も生命健康に直結する場合は個別的利益へ引き上げられる動向がある。",
                    resonanceScore: 0.89
                )
            ],
            oralSessions: [
                OralSession(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 9, item: 301),
                    conceptId: cid,
                    recordedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3),
                    durationSeconds: 36.0,
                    transcript: "えっと、取消訴訟の原告適格は行訴法9条の法律上の利益を有する者で、えー、法律上保護された利益説をとります。反射的利益の人は却下になり…でも関連法令を参酌する仕組みと、なぜ同業者がダメな場合があるのか、言葉が固いままです。",
                    moraePerMinute: 238.0,
                    normalizedWaveformSamples: SeedBuilderSupport.makeOralWaveform(seed: 203, hesitationSeconds: [12.0, 26.5], duration: 36.0),
                    hesitationMarkers: [
                        OralHesitationMarker(
                            id: SeedBuilderSupport.uuid(namespace: ns, category: 8, item: 301),
                            secondOffset: 12.0,
                            durationSeconds: 1.7,
                            reasonLabel: "専門学説名の直訳で詰まり"
                        )
                    ],
                    detectedJargonCount: 5,
                    fluencyScore: 55.5
                )
            ],
            lastReport: report,
            isPinned: true,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3)
        )
    }

    // MARK: - 4. 不法行為の因果関係と過失相殺（L1 / S2）

    private func buildTortCausationOffsetConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 4)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 401),
            title: "事実的因果関係と相当因果関係の2段階",
            causalQuestion: "「あれなければこれなし（条件関係）」を満たしてもなお、賠償範囲から切り捨てられる損害があるのはなぜですか？",
            expectedKeywords: ["予見", "通常生ずべき", "無限", "特別事情", "相当"],
            isSatisfied: false
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 402),
            title: "過失相殺における被害者の「事理弁識能力」",
            causalQuestion: "被害者が小さな子ども（幼児）のとき、なぜ責任能力（12歳前後）までは不要で「事理弁識能力」で足りるとされるのですか？",
            expectedKeywords: ["公平", "危険", "認識", "責任能力", "722条"],
            isSatisfied: false
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 403),
            title: "過失相殺と素因減額の境界",
            causalQuestion: "被害者にもともとあった持病や体質は、どんな場合に賠償額から差し引かれ、どんな場合に差し引かれませんか？",
            expectedKeywords: ["疾患", "身体的特徴", "通常", "公平", "頸椎"],
            isSatisfied: false
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 404),
            title: "被害者側の過失（家族・監督義務者の不注意）",
            causalQuestion: "親が目を離して幼児が車道へ飛び出した事故で、運転者が「親の不注意も過失相殺に入れてくれ」と主張できるのはなぜですか？",
            expectedKeywords: ["被害者側", "身分上", "生活上", "一体", "722条"],
            isSatisfied: false
        )

        let draft = """
        交通事故を起こしたとき、「事故が起きなければ起きなかった損害」を全部賠償させるとキリがなくなるため、社会通念上もっともな範囲（相当因果関係）までに区切られます。
        また、被害者側にも信号無視やシートベルト未着用といった不注意があれば、すべてを加害者に背負わせるのは不公平なので、民法722条2項の過失相殺で賠償額が減らされます。
        """

        let modelDraft = """
        ### 「無限の連鎖」を止め、「被害者と加害者の公平」を図る2つのブレーキ
        #### ① なぜ「事故が原因のすべて」を賠償させないのか？（因果関係の限定）
        たとえば追突事故でケガをした人が、救急搬送先の病院で地震に遭ったり、事故と無関係な持病で事業が傾いた場合まで加害者に請求できたら、1つの不注意で人生が無限に破滅してしまいます。そこで民法は**「まず事実として原因があるか（あれなければこれなし）」を確かめたうえで、「その種の事故なら通常起こる範囲か・予見できた特別事情か（相当因果関係）」**という第2のフィルターで賠償範囲を線引きします。

        #### ② 過失相殺：なぜ幼児にも減額が認められるのか？
        加害者を責める「責任能力」は12歳程度が必要ですが、被害者側の落ち度を差し引く「過失相殺」は、**「道路に飛び出せば車にぶつかって危ない」と分かる程度の判断力（事理弁識能力＝5〜6歳程度）**があれば認められます。子どもに罰を与えるのではなく、**「親や周囲の監督も含め、損害を公平に分担する」**という目的だからです。

        #### ③ 境界・反例：単なる「身体的特徴（首が長い等）」は減額されない
        被害者がもともと持病（疾患）を抱えて悪化した場合は、公平の観点から賠償を減額（素因減額）できますが、単なる「首が長い・少し痩せている」といった**健康上の個性・身体的特徴の範囲に留まる場合は減額されない**のが判例の明確な境界線です（最判平成8年10月29日）。

        #### ④ 記述式での典型的な落とし穴
        - **誤答例**：「債務不履行の過失相殺（418条）と不法行為の過失相殺（722条2項）は条文効果が同じである」
        - **合格表現**：債務不履行では裁判所は必ず斟酌して「責任の有無（免責）」まで定め得るのに対し、不法行為では「賠償額の算定（減額）のみ考慮でき、全額免責はできない」点や、被害者に事理弁識能力さえあれば足りる点を対比させる。
        """

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "不法行為の因果関係と過失相殺",
            rubyTitle: "不法行為《ふほうこうい》の因果関係《いんがかんけい》と過失相殺《かしつそうさい》",
            discipline: .civilAdminLaw,
            tags: ["#資格/法律記述/民法", "#債権各論", "#709条"],
            currentStage: .s2NaiveDraft,
            masteryLevel: .l1JargonEcho,
            targetAudience: .highSchoolPeer,
            coreThesis: "事実的因果関係を前提としつつ相当因果関係で責任の無限拡大を防ぎ、さらに過失相殺（事理弁識能力基準）と素因減額によって損害の公平な分担を実現する。",
            markdownDraft: draft,
            modelPlainDraft: modelDraft,
            boundaryCounterexample: "交通事故で被害者が平均的な体格より首が長く外傷を受けやすいという単なる「身体的特徴」を有していた事案では、疾患（病的な素因）とは異なり、これを理由とする素因減額は許されない（最判平成8年10月29日）。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 401),
                    documentTitle: "民法 第722条第2項（過失相殺）",
                    chapterLabel: "第3編 債権 第5章 不法行為",
                    pageNumber: 722,
                    highlightedText: "被害者に過失があったときは、裁判所は、これを考慮して、損害賠償の額を定めることができる。",
                    userMarginNote: "債務不履行（418条）は「考慮して定める（必要的）」に対し、不法行為（722条2項）は「定めることができる（任意的）」かつ免責までは認めない点に注意。",
                    accentCategory: .contrast,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -9)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 402),
                    documentTitle: "最高裁判所判決 昭和39年6月24日",
                    chapterLabel: "過失相殺における事理弁識能力",
                    pageNumber: 854,
                    highlightedText: "被害者に過失相殺をなすには、事理を弁識するに足る知能が具わっていれば足り、行為の責任を弁識するに足る知能（責任能力）までは要しない。",
                    userMarginNote: "加害責任（712条）＝12歳前後 vs 過失相殺＝5〜6歳前後。なぜ年齢基準が違うのかを「公平分担」で繋ぐ。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -7)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 403),
                    documentTitle: "最高裁判所判決 平成8年10月29日（民集50巻9号2474頁）",
                    chapterLabel: "身体的特徴と疾患の境界（素因減額の限界）",
                    pageNumber: 2474,
                    highlightedText: "被害者が平均的な体格ないし通常の体質と異なる身体的特徴を有していたとしても、これが疾患に当たらない場合には、特段の事情のない限り、これを過失相殺の規定を類推適用して斟酌することはできない。",
                    userMarginNote: "「疾患」なら減額可、「単なる身体的特徴」なら減額不可という判例の明確な線引き。",
                    accentCategory: .counterexample,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [
                DraftRevision(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 401),
                    versionNumber: 1,
                    content: draft,
                    audience: .highSchoolPeer,
                    jargonCount: 2,
                    readabilityScore: 61.0,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -4)
                )
            ],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 401),
                    sourceDomainThing: "ドミノ倒しの途中で雷が落ちたときの弁償範囲",
                    mappingExplanation: "最初の1枚を倒した人が全責任を負うとすると、風に煽られて別の棚まで壊れた分まで永遠に請求されてしまう。そこで「普通に倒れる連鎖の範囲」でストップを掛けるのが相当因果関係。",
                    breakingBoundary: "ドミノは物理法則のみだが、損害賠償では「加害者が被害者の特別な高額治療や特殊事情を予見していたか」という主観的予測可能性も判断材料になる。",
                    resonanceScore: 0.85
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 402),
                    sourceDomainThing: "ガラスのコップ（持病の素因）と少し背が高いだけのコップ（身体的特徴）",
                    mappingExplanation: "もともとヒビが入った貴重な骨董品（重篤な疾患）が少しの衝撃で砕けたときは公平上減額されることがあるが、「平均より背が高くて倒れやすい」程度の通常の個性（身体的特徴）は社会が普通に受け入れる範囲として減額しない。",
                    breakingBoundary: "実際の判例では心因的素因（事故後の神経症や治療拒否による治癒遅延）も、異常な程度に至れば722条2項類推で減額対象となる。",
                    resonanceScore: 0.88
                )
            ],
            oralSessions: [],
            lastReport: GapDiagnosticReport(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 5, item: 401),
                conceptId: cid,
                evaluatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -4),
                audience: .highSchoolPeer,
                readability: ReadabilityMetrics(
                    totalCharacters: 186,
                    sentenceCount: 2,
                    averageSentenceLength: 93.0,
                    kanjiRatio: 0.36,
                    katakanaTermCount: 2,
                    compoundKangoCount: 2,
                    causalConnectorCount: 2,
                    analogyMarkerCount: 0,
                    boundaryMarkerCount: 0,
                    plainJapaneseScore: 61.0
                ),
                jargonSuggestions: [
                    JargonRewriteSuggestion(
                        term: "相当因果関係",
                        readingKana: "そうとういんがかんけい",
                        plainReplacements: ["社会常識から見て普通に起こり得るつながりの範囲"],
                        everydayAnalogyHint: "「普通そのミスをしたら起きると納得できる範囲」と噛み砕いてみましょう。",
                        occurrenceRangeStart: 64,
                        occurrenceRangeLength: 6
                    )
                ],
                gaps: [
                    DetectedGap(
                        category: .causalLeap,
                        severity: 2,
                        title: "1文が長すぎ、事理弁識能力と素因減額の軸が未登場",
                        explanation: "大枠の方向性は良いものの、1文が90字を超えており、幼児の過失相殺や持病（素因）の扱いといった実戦論点がまだ書き込まれていません。",
                        actionablePrompt: "文を40字前後で区切り、幼児の判断力と身体的特徴の境界を足してみましょう。",
                        highlightedSnippet: "民法722条2項の過失相殺で賠償額が減らされます。"
                    )
                ],
                satisfiedCheckpointIds: [cp1.id],
                recommendedMastery: .l1JargonEcho,
                clarityScore: 63.0,
                causalClosureScore: 54.0,
                boundaryCompletenessScore: 30.0,
                overallFeynmanScore: 51.0,
                summaryFeedback: "基礎的な因果の入り口は描けています。文を短く区切り、過失相殺の能力基準と素因減額の境界条件を補いましょう。"
            ),
            isPinned: false,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -9),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -4)
        )
    }

    // MARK: - 四阶渐进苏格拉底对话阶梯（全 4 概念 × T0~T3）

    /// 构建本学科全部 4 个概念对应的 T0–T3 四阶苏格拉底追问梯。
    ///
    /// 【业务意图】：为行政书士与法学论述学习者提供直指「要件效果、归责性、对抗结构、规范定立」的渐进追问。
    /// 【边界条件】：为每个概念生成 4 个阶梯（共 16 题）确定性 UUID，绝不与其他学科冲突。
    /// 【副作用说明】：纯内存值对象构造，无副作用。
    public func buildSocraticLadders() -> [SocraticPrompt] {
        let c1 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 1)
        let c2 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 2)
        let c3 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 3)
        let c4 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 4)

        return [
            // 概念1: 民法94条2項の類推適用と外観法理
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 201),
                conceptId: c1,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "AはBと通謀（グル）になっておらず、Bが勝手にA名義の登記を自分へ移したのに、なぜ判例は「本来ウソの約束をしたときのルール（94条2項）」を借りてCを保護する場合があるのですか？",
                hintExample: "登記簿だけを見てお金を払ったCと、嘘の登記が載っているのを長く放置したAのどちらが責任を負うべきか考えます。",
                instantRevealAnswer: "通謀虚偽表示（94条2項）の奥にある『真の権利者がウソの外観作りに関与したなら、その外観を信じた善意の第三者に負けても仕方ない』という外観法理（権利外観理論）の精神が、無断登記でも『Aの帰責性』がある場面にそのまま当てはまるからです。",
                rampVerificationQuestion: "外観法理の3要素を『外観・帰責・保護要件』のキーワードで繋げて一文にしましょう。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 202),
                conceptId: c1,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "単純な94条2項類推と、さらに「110条（権限外行為の表見代理）の趣旨」まで重ねて類推する場面では、なぜ第三者Cに『無過失』まで厳しく求められるのですか？",
                hintExample: "Aが『勝手に登記を使われただけ（直接には承認していない）』のと『最初からBへ名義を貸すのに積極同意した』のとでは、Aの落ち度の大きさが違います。",
                instantRevealAnswer: "意思外形対応型（Aが名義を貸すこと自体を許諾した）ならAの帰責性が極めて大きいためCは善意だけで足りますが、意思外形非対応型（例：抵当権登記だけのつもりが勝手に所有権移転に流用された等）はAの落ち度がやや軽いため、釣り合い上Cにも善意＋『無過失』が要求されます。",
                rampVerificationQuestion: "「本人の落ち度（帰責性）」と「第三者の調査義務（無過失）」がシーソーの関係にある理由を言葉にしてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 203),
                conceptId: c1,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "BがAの実印と印鑑証明書を金庫から盗み出して勝手に登記を移した場合、判例は94条2項類推の適用をどう判断しやすいですか？",
                hintExample: "盗まれた被害者Aに『ウソの登記を作った・放置した』という帰責性が認められるかが決め手です。",
                binaryChoiceOptions: [
                    "Aが長期間放置して黙認したなどの特段の事情がない限り、帰責性が欠けるため94条2項類推は原則否定されAが勝つ",
                    "登記簿には常に公信力があるため、Aに一切落ち度がなくても登記を信じたCが常に所有権を取得する"
                ],
                instantRevealAnswer: "日本の不動産登記にはドイツ法のような絶対的公信力がないため、真の所有者Aが関与していない単なる盗難・偽造登記だけでは『Aの帰責性』が認められず、Cは保護されません。",
                rampVerificationQuestion: "「不動産登記に公信力がない」穴を、日本の民法は何を使って部分的に埋めているか答えてみましょう。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 204),
                conceptId: c1,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "Cが94条2項類推でいったん保護されそうでも、もしBからさらに転得したDが悪意（事情を知っていた）だった場合、あるいはCが悪意でDが善意だった場合はどうなりますか？",
                hintExample: "一度でも完全な保護要件を備えた「絶対的構成」のCが登場した瞬間、その後の取引の安全性はどうなるでしょう。",
                binaryChoiceOptions: [
                    "一度善意（必要なら無過失）のCが権利を確定取得すれば、その後の転得者Dがたとえ悪意でもCから有効に承継できる（絶対的構成）",
                    "転得者Dに取引が移るたびに、AとDの間でゼロから全員の善意無過失をやり直さなければ無効になる"
                ],
                instantRevealAnswer: "判例通説では、保護要件を満たした第三者Cが登場した時点でCが確定的に権利を取得するため、その後の悪意の転得者Dも原則承継できます（ただしDがCを道具に利用したような背信的悪意の極端例等を除く）。逆にCが悪意でもD自身が善意ならDが新たに保護され得ます。",
                rampVerificationQuestion: "もしCから買ったDが1人でも悪意なら取引が巻き戻るルールだったら、不動産流通はどうなるか想像してください。"
            ),
            // 概念2: 不動産二重譲渡と対抗要件
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 211),
                conceptId: c2,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "AがBに土地を売った瞬間、契約だけで所有権はBへ移る（意思主義・176条）のに、なぜ後から買ったCが先に登記を入れるとCの勝ちになるのでしょうか？",
                hintExample: "『完全にゼロになったものをもう一度売る』と論理矛盾に見えますが、なぜ法はBへの確定を先延ばしにするのでしょう。",
                instantRevealAnswer: "当事者間では176条で移転しても、第三者から見れば契約書は見えないため、177条の『登記を先に備えた者を勝たせる』というルールにより、登記が入るまでは完全には排他的地位が確定しない（不完全物権変動説）ためです。",
                rampVerificationQuestion: "「当事者間の176条」と「対第三者の177条」が役割分担している構造を一文で言い表しましょう。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 212),
                conceptId: c2,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "後から買ったCが「AはすでにBへ売ったらしい」と知っていた（単なる悪意）だけなのに、登記さえ先に入れればなぜBに勝ててしまうのですか？",
                hintExample: "資本主義の自由競争では『Aの売り約束がまだ登記で固まっていないなら、より高い値をつけて先に登記を取るのは正当な競争』という見方をします。",
                instantRevealAnswer: "取引社会では『先に登記を備えた者が勝つ』という明確なルールの上での自由競争が許されており、単なる悪意者を排除すると取引の調査・争いが泥沼化するため、信義則に反する『背信的悪意者』だけが177条の保護対象（第三者）から外されます。",
                rampVerificationQuestion: "「単なる悪意者」と「背信的悪意者」の境界線を具体的な行動例で1つ挙げてみてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 213),
                conceptId: c2,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "背信的悪意者Cが先に登記を得たあと、事情を全く知らない善意の転得者Dにその土地を売ってDが登記を得た場合、最初の買主BとDはどちらが勝ちますか？",
                hintExample: "Bから見れば『登記を持たない間に別のルートで善意のDが登場した』関係になります。",
                binaryChoiceOptions: [
                    "Cが背信的悪意者でも、D自身が背信的悪意者でない限り、Bは登記なくしてDに対抗できずDが勝つ（相対的構成）",
                    "Cが無権利者であるため、善意のDも絶対に所有権を取得できず常にBが勝つ"
                ],
                instantRevealAnswer: "判例は『背信的悪意者だから所有権が絶対消える』のではなく『Bとの関係で信義則上登記の欠缺を主張できない（第三者に当たらない）』だけと解するため、背信性のない転得者Dには再びB・D間の対抗関係となり登記を持つDが勝ちます。",
                rampVerificationQuestion: "BがDに負けないために事前に取っておくべき唯一確実な対抗手段は何ですか？"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 214),
                conceptId: c2,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "「登記がなければ絶対に誰にも対抗できない」の例外として、全く関係のない不法占拠者に対して登記のないBが明け渡しを請求できるのはなぜですか？",
                hintExample: "177条が守ろうとしている『第三者』とは、どんな立場の人のことかを思い出してください。",
                binaryChoiceOptions: [
                    "不法占拠者は『登記の欠缺を主張する正当な利益を有する第三者』に当たらないため、登記なしでも所有権だけで追い出せる",
                    "不法占拠者には土地の占有権があるため、Bが登記を入れるまでは絶対に追い出すことができない"
                ],
                instantRevealAnswer: "177条の『第三者』は限定説（正当な利益を有する者に限る）と解されるため、無権限の不法占拠者や詐欺・強迫で売主から奪った者に対しては、Bは自分の所有権を証明するだけで登記なしに対抗できます。",
                rampVerificationQuestion: "「BがC（背信的悪意者）に勝った」あと、次の購入者D（善意）に負ける現象と同じ言葉（第三者の範囲）で説明してみてください。"
            ),
            // 概念3: 行政処分の取消訴訟における原告適格
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 221),
                conceptId: c3,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "工場やマンションの建築確認が出たとき、「すぐ隣に住んでいる人」が常に裁判（取消訴訟）を起こせるのではなく、なぜわざわざ「法律上の利益を有する者（行訴法9条）」という関所が設けられているのですか？",
                hintExample: "もし日本の誰からでも『景観や雰囲気が気に入らない』で訴訟できたら、行政と裁判所はどうなるでしょう。",
                instantRevealAnswer: "取消訴訟は個人の権利救済の仕組みであって行政監視の一般投票（民衆訴訟）ではないため、根拠法令が『誰のどんな具体的な利益を個別に守ろうとしているか』を篩にかけて原告適格を画定します。",
                rampVerificationQuestion: "「単なる反射的利益（事実上の恩恵）」と「法律上保護された利益」の違いを1行で例えてみてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 222),
                conceptId: c3,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "行政事件訴訟法9条2項は「条文の文字面だけでなく関連法令の趣旨・目的や侵害される利益の内容・性質も考慮せよ」と言います。これは実務でどんな人々を救うために2004年に新設されたのですか？",
                hintExample: "たとえば鉄道の高架化事業や大規模施設の周辺住民の「騒音・火災・生命身体への危険」を考えてみましょう。",
                instantRevealAnswer: "昔は『その許認可の直接の1条文』に周辺住民の名前が書いていないと訴えを門前払いされがちでしたが、9条2項により関連法令や生命・健康などの重大利益の性質まで広く読み込んで、周辺住民の原告適格を柔軟に認めやすくしました。",
                rampVerificationQuestion: "小田急線連続立体交差事業判決で「事業地周辺住民」に原告適格が認められた決め手となった利益は何ですか？"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 223),
                conceptId: c3,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "近所に新しい競合店が開業許可を受けたため売上が減った既存の商店主が、その開業許可の取消訴訟を起こしたとき、判例が原告適格を認めにくい典型的な理由はどちらですか？",
                hintExample: "風営法や薬機法・公衆浴場法などが「既存業者の儲け」を守りたいのか、それとも「利用者の安全・衛生」を守りたいのかを見ます。",
                binaryChoiceOptions: [
                    "許可制度の目的は原則として消費者の安全や公共秩序であって、既存業者の営業上の利益は法令が個別保護していない反射的利益とされやすいから",
                    "一度許可が出された処分の取消訴訟では、経済的損害を理由にすること自体が法律上すべて禁止されているから"
                ],
                instantRevealAnswer: "たとえば質屋営業許可や一般貨物事業などの距離制限・需給調整を伴わない許可制では、既存業者の商売上の利益は『事実上の反射的利益』にとどまり、過当競争による共倒れ防止を明示的に保護する公衆浴場法の例外などを除き原告適格が否定されます。",
                rampVerificationQuestion: "逆に『公衆浴場法』で既存業者に原告適格が認められた特殊事情を一言で説明しましょう。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 224),
                conceptId: c3,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "「同じ法律で原告適格が認められたとしても、建築物の『倒壊・火災』の危険を受ける隣人」と「遠くに住んでいて『歴史的街並みへの愛着』だけを主張する学術研究者」で判断が分かれるのはなぜですか？",
                hintExample: "行訴法9条2項が重視する『利益の性質（生命・健康 vs 単なる趣味的価値）』と距離・範囲の具体性に注目します。",
                binaryChoiceOptions: [
                    "法令が保護しようとする利益の性質・重大さと、処分の影響が及ぶ空間的範囲の中で『反復継続・直接的被害』を受ける個別性が分かれるから",
                    "学術研究者は個人ではなく大学法人に属しているため、行政事件訴訟法上は当事者能力がそもそもないから"
                ],
                instantRevealAnswer: "生命・身体や生活環境の直接的侵害を被る範囲の住民には個別的利益が認められやすい一方、誰にでも生じ得る一般公益や抽象的な鑑賞・研究上の関心だけでは特定人の法律上の利益（原告適格）には昇格しません。",
                rampVerificationQuestion: "「本案勝訴要件（処分が本当に違法か）」と「訴訟要件（門前払いされず審理に入れる原告適格）」を混ぜてはいけない理由は何ですか？"
            ),
            // 概念4: 不法行為の因果関係と過失相殺
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 231),
                conceptId: c4,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "「あれがなければこれも起きなかった（条件関係）」という事実上の鎖だけでは足りず、なぜ民法判例は「相当因果関係（通常生ずべき損害）」という枠で責任の範囲を切り取るのですか？",
                hintExample: "軽い追突事故のあと、渋滞に巻き込まれて乗るはずだった飛行機を逃し、別便が墜落したケースを想像してください。",
                instantRevealAnswer: "結果が無限に連鎖するすべてを加害者に背負わせると行動が委縮し社会生活が成り立たないため、『その行為から社会通念上通常起こり得る範囲の結果（予見可能な範囲）』に賠償範囲を画定しています（416条の類推）。",
                rampVerificationQuestion: "「条件関係」と「相当因果関係」の関係を『まずAを通過し、次にBで絞る』二段階として言葉にしてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 232),
                conceptId: c4,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "被害者の側にもうっかりした落ち度があったときに行う「過失相殺」と、そもそも被害者が持病（首の骨の狭窄など）を抱えていたときの「素因減額」は、減額する発想の何が違うのでしょう？",
                hintExample: "シートベルトを締め忘れたのは『行動の落ち度』ですが、生まれつき骨が細い・うつになりやすいのは本人の『落ち度』でしょうか。",
                instantRevealAnswer: "過失相殺（722条2項）は『被害者の不注意な行動による公平分担』であるのに対し、素因減額は被害者に落ち度（過失）がなくても『損害が拡大した原因のすべてを加害者のせいにするのは酷だ』という寄与度（722条2項の類推）の問題です。",
                rampVerificationQuestion: "したがって幼児を車にはねられた場面で『3歳児自身の不注意』と『親の監督の不注意（被害者側の過失）』をどう分けるか整理してみましょう。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 233),
                conceptId: c4,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "被害者が事故に遭う前の「単なる人より少し首が長い・標準体格の範囲内の痩せ型」という身体的特徴を、素因減額の理由にして良いでしょうか？",
                hintExample: "もし普通の体格差まで減額を認めると、加害者は『頑丈なスポーツ選手以外をはねたら常に割引される』という不条理が生まれます。",
                binaryChoiceOptions: [
                    "疾患には至らない単なる身体的特徴の個体差では原則素因減額できず、疾患・心因的要因に該当する場合に限られる",
                    "被害者の身長や年齢が平均値から外れていれば、いかなる場合でも損害額の2割が自動減額される"
                ],
                instantRevealAnswer: "最高裁判例は、身体的特徴が通常人の範囲内の単なる個体差（例：首が少し長い等）にとどまる限り素因減額を認めず、明確な疾患や心因的素因が損害発生・拡大に寄与した場合にのみ722条2項を類推して減額します。",
                rampVerificationQuestion: "「損害を被ったときの不法行為法は、加害者が被害者をありのまま引き受ける（卵殻の頭蓋骨ルール）」と素因減額の折り合いを一文で説明してください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 234),
                conceptId: c4,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "6歳の子どもが道路に飛び出して車にはねられた場合、子ども自身に「不法行為責任能力（12歳前後）」がなくても過失相殺ができる理由はなぜですか？",
                hintExample: "加害者が子どもに損害賠償請求する『責任を負わせる場面』と、被害者が貰う金額から『公平のため少し差し引く場面』の違いです。",
                binaryChoiceOptions: [
                    "過失相殺は他人に賠償責任を課すわけではなく損害の公平分担なので、危険をわきまえる『事理弁識能力（小学校入学前後程度）』があれば足りる",
                    "親が代わりに運転手へ不法行為責任能力を肩代わりするため、生後数か月の乳児自身の過失も常に50%以上相殺される"
                ],
                instantRevealAnswer: "不法行為責任能力（他人に賠償を払う重い能力＝約12歳）よりも、過失相殺に必要な能力は軽い『事理弁識能力（道路に飛び出せば車にぶつかって危ないと分かる力＝5〜6歳前後）』で足ります。さらに乳幼児本人にはそれがなくても『監護する親（被害者側の過失）』として相殺されることがあります。",
                rampVerificationQuestion: "「責任能力」と「事理弁識能力」のどちらが低い年齢から認められるか、その理由と一緒に言い切ってみてください。"
            )
        ]
    }
}
