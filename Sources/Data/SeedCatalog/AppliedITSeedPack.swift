import Foundation

/// 【职责说明】：构造「応用情報・IT設計」学科的全套高质量日语种子课程（公開鍵暗号と電子署名、TCP輻輳制御とAIMD、トランザクション分離レベル、仮想記憶とTLB）。
/// 【设计模式】：具体抽象工厂 (Concrete Seed Factory)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)，所有日语教材抜粋、L1/L3对照稿、境界反例与图谱坐标高度自洽。
public struct AppliedITSeedPack: SeedPackProtocol {
    public let discipline: StudyDiscipline = .appliedIT
    private let ns: UInt32 = 100

    /// 初始化応用情報・IT設計学科种子包工厂。
    ///
    /// 【业务意图】：以无状态插件实例向 `SeedCatalogAssembler` 提供 IT 架构课程构建能力。
    /// 【边界条件】：无外部状态依赖，线程安全。
    /// 【副作用说明】：无副作用。
    public init() {}

    /// 构建応用情報・IT設計学科的学习合集元数据。
    ///
    /// 【业务意图】：生成面向日本应用情报技术者考试与系统架构设计的主题合集封面及标签路径。
    /// 【边界条件】：使用固定命名空间发号确保重启后 UUID 保持恒定。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public func buildDeck(referenceDate: Date) -> StudyDeck {
        StudyDeck(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 1, item: 1),
            title: "応用情報・IT設計 核心構造",
            subtitle: "暗号・通信・DB・OSを「仕組みの因果」から語り切る本質講義",
            discipline: .appliedIT,
            tags: [
                "#資格/応用情報",
                "#資格/応用情報/セキュリティ",
                "#資格/応用情報/ネットワーク",
                "#資格/応用情報/データベース",
                "#資格/応用情報/コンピュータシステム"
            ],
            coverSeed: 101,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -32),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
        )
    }

    /// 构建応用情報・IT設計学科的 4 个深度概念单元。
    ///
    /// 【业务意图】：提供公钥密码签名、TCP AIMD 拥塞控制、事务隔离级别 MVCC 与虚拟内存 TLB 深度教案。
    /// 【边界条件】：需传入所属 `deckId` 维持归属关联。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public func buildConcepts(deckId: UUID, referenceDate: Date) -> [ConceptUnit] {
        [
            buildPublicKeyCryptoConcept(deckId: deckId, referenceDate: referenceDate),
            buildTcpAimdConcept(deckId: deckId, referenceDate: referenceDate),
            buildTransactionIsolationConcept(deckId: deckId, referenceDate: referenceDate),
            buildVirtualMemoryTlbConcept(deckId: deckId, referenceDate: referenceDate)
        ]
    }

    /// 构建応用情報・IT設計学科的 12 节点无重叠概念图谱。
    ///
    /// 【业务意图】：在 4×3 安全网格铺排 IT 安全、网络协议、事务并发与内存分页的跨概念因果链。
    /// 【边界条件】：通过 `safe` 下标访问，不越界崩溃。
    /// 【副作用说明】：纯值对象构造，无副作用。
    public func buildGraph(deckId: UUID, concepts: [ConceptUnit], referenceDate: Date) -> ConceptGraph {
        let cryptoId = concepts[safe: 0]?.id
        let tcpId = concepts[safe: 1]?.id
        let txId = concepts[safe: 2]?.id
        let vmId = concepts[safe: 3]?.id

        let nodeCrypto = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 1),
            conceptId: cryptoId,
            title: "公開鍵暗号と電子署名",
            subtitle: "鍵の非対称性とハッシュ検証",
            positionX: SeedBuilderSupport.gridPoint(column: 0, row: 0).x,
            positionY: SeedBuilderSupport.gridPoint(column: 0, row: 0).y,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 1,
            isPinnedPosition: true,
            groupLabel: "セキュリティ"
        )
        let nodeHybrid = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 2),
            conceptId: nil,
            title: "ハイブリッド暗号方式",
            subtitle: "共通鍵の速度×公開鍵の配送",
            positionX: SeedBuilderSupport.gridPoint(column: 1, row: 0).x,
            positionY: SeedBuilderSupport.gridPoint(column: 1, row: 0).y,
            masteryLevel: .l2CausalClosure,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "セキュリティ"
        )
        let nodePKI = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 3),
            conceptId: nil,
            title: "認証局(CA)とデジタル証明書",
            subtitle: "公開鍵すり替え攻撃の防止",
            positionX: SeedBuilderSupport.gridPoint(column: 2, row: 0).x,
            positionY: SeedBuilderSupport.gridPoint(column: 2, row: 0).y,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: true,
            gapCount: 1,
            groupLabel: "セキュリティ"
        )
        let nodeTcp = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 4),
            conceptId: tcpId,
            title: "TCP輻輳制御とAIMD",
            subtitle: "線形増加と乗法減衰の安定性",
            positionX: SeedBuilderSupport.gridPoint(column: 0, row: 1).x,
            positionY: SeedBuilderSupport.gridPoint(column: 0, row: 1).y,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: true,
            gapCount: 3,
            groupLabel: "ネットワーク"
        )
        let nodeCwnd = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 5),
            conceptId: nil,
            title: "スロースタートと輻輳窓",
            subtitle: "ACK応答駆動の帯域探索",
            positionX: SeedBuilderSupport.gridPoint(column: 1, row: 1).x,
            positionY: SeedBuilderSupport.gridPoint(column: 1, row: 1).y,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: false,
            gapCount: 1,
            groupLabel: "ネットワーク"
        )
        let nodeWirelessLoss = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 6),
            conceptId: nil,
            title: "無線環境の非輻輳損失",
            subtitle: "電波干渉を混雑と誤認する境界",
            positionX: SeedBuilderSupport.gridPoint(column: 2, row: 1).x,
            positionY: SeedBuilderSupport.gridPoint(column: 2, row: 1).y,
            masteryLevel: .l0Unstarted,
            hasBlindSpotWarning: true,
            gapCount: 2,
            groupLabel: "反例境界"
        )
        let nodeTx = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 7),
            conceptId: txId,
            title: "トランザクション分離レベル",
            subtitle: "整合性と並列性能のトレードオフ",
            positionX: SeedBuilderSupport.gridPoint(column: 0, row: 2).x,
            positionY: SeedBuilderSupport.gridPoint(column: 0, row: 2).y,
            masteryLevel: .l3TransferMastery,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "データベース"
        )
        let nodeMvcc = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 8),
            conceptId: nil,
            title: "MVCC（多版同時実行制御）",
            subtitle: "読取と書込を待たせない世代管理",
            positionX: SeedBuilderSupport.gridPoint(column: 1, row: 2).x,
            positionY: SeedBuilderSupport.gridPoint(column: 1, row: 2).y,
            masteryLevel: .l3TransferMastery,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "データベース"
        )
        let nodeVm = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 9),
            conceptId: vmId,
            title: "仮想記憶とTLB",
            subtitle: "アドレス変換と局所性の高速化",
            positionX: SeedBuilderSupport.gridPoint(column: 3, row: 1).x,
            positionY: SeedBuilderSupport.gridPoint(column: 3, row: 1).y,
            masteryLevel: .l0Unstarted,
            hasBlindSpotWarning: true,
            gapCount: 2,
            groupLabel: "OS基礎"
        )
        let nodeThrashing = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 10),
            conceptId: nil,
            title: "スラッシング（ページ交換過多）",
            subtitle: "ワーキングセット超過による失速",
            positionX: SeedBuilderSupport.gridPoint(column: 3, row: 2).x,
            positionY: SeedBuilderSupport.gridPoint(column: 3, row: 2).y,
            masteryLevel: .l0Unstarted,
            hasBlindSpotWarning: false,
            gapCount: 1,
            groupLabel: "OS基礎"
        )
        let nodeQuantum = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 11),
            conceptId: nil,
            title: "耐量子暗号（格子暗号PQC）",
            subtitle: "ショアのアルゴリズムへの次世代備え",
            positionX: SeedBuilderSupport.gridPoint(column: 3, row: 0).x,
            positionY: SeedBuilderSupport.gridPoint(column: 3, row: 0).y,
            masteryLevel: .l1JargonEcho,
            hasBlindSpotWarning: false,
            gapCount: 1,
            groupLabel: "反例境界"
        )
        let nodeWriteSkew = GraphNode(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 20, item: 12),
            conceptId: nil,
            title: "ライトスキューとSSI直列化",
            subtitle: "別行の交差更新を見破る最終防波堤",
            positionX: SeedBuilderSupport.gridPoint(column: 2, row: 2).x,
            positionY: SeedBuilderSupport.gridPoint(column: 2, row: 2).y,
            masteryLevel: .l3TransferMastery,
            hasBlindSpotWarning: false,
            gapCount: 0,
            groupLabel: "データベース"
        )

        let nodes = [
            nodeCrypto, nodeHybrid, nodePKI,
            nodeTcp, nodeCwnd, nodeWirelessLoss,
            nodeTx, nodeMvcc, nodeVm, nodeThrashing,
            nodeQuantum, nodeWriteSkew
        ]

        let edges = [
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 1),
                sourceNodeId: nodeCrypto.id,
                targetNodeId: nodeHybrid.id,
                relationType: .causal,
                annotation: "計算負荷の高さゆえ共通鍵の配送のみを担当"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 2),
                sourceNodeId: nodePKI.id,
                targetNodeId: nodeCrypto.id,
                relationType: .prerequisite,
                annotation: "公開鍵の持ち主を第三者署名で保証"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 3),
                sourceNodeId: nodeCwnd.id,
                targetNodeId: nodeTcp.id,
                relationType: .component,
                annotation: "送信許可量を決める内部カウンタ"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 4),
                sourceNodeId: nodeTcp.id,
                targetNodeId: nodeWirelessLoss.id,
                relationType: .counterexample,
                annotation: "雑音損失で帯域を不必要に半減させる限界"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 5),
                sourceNodeId: nodeMvcc.id,
                targetNodeId: nodeTx.id,
                relationType: .causal,
                annotation: "スナップショット保持でファントム・不整合を低減"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 6),
                sourceNodeId: nodeTx.id,
                targetNodeId: nodeVm.id,
                relationType: .analogy,
                annotation: "階層キャッシュと汚れページ管理の設計思想が共通"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 7),
                sourceNodeId: nodeVm.id,
                targetNodeId: nodeThrashing.id,
                relationType: .causal,
                annotation: "物理メモリ不足時にページフォールトが連鎖"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 8),
                sourceNodeId: nodeCrypto.id,
                targetNodeId: nodeTcp.id,
                relationType: .contrast,
                annotation: "TLSハンドシェイクがTCP接続直後に暗号化層を確立"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 9),
                sourceNodeId: nodeHybrid.id,
                targetNodeId: nodePKI.id,
                relationType: .prerequisite,
                annotation: "TLS通信では証明書検証の後に鍵交換へ進む"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 10),
                sourceNodeId: nodeCwnd.id,
                targetNodeId: nodeTx.id,
                relationType: .analogy,
                annotation: "過負荷を検知して流量・同時実行数を抑える自律制御"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 11),
                sourceNodeId: nodeCrypto.id,
                targetNodeId: nodeQuantum.id,
                relationType: .counterexample,
                annotation: "素因数分解・離散対数の困難性が量子計算で崩れる将来境界"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 12),
                sourceNodeId: nodeMvcc.id,
                targetNodeId: nodeWriteSkew.id,
                relationType: .counterexample,
                annotation: "別行を同時参照更新した際にSIでも防げない不変条件破壊"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 13),
                sourceNodeId: nodeVm.id,
                targetNodeId: nodeWirelessLoss.id,
                relationType: .contrast,
                annotation: "局所性低下によるTLBミス連発と無線誤認の性能失速対比"
            ),
            GraphEdge(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 21, item: 14),
                sourceNodeId: nodePKI.id,
                targetNodeId: nodeQuantum.id,
                relationType: .prerequisite,
                annotation: "ルートCA証明書の署名鍵も耐量子アルゴリズムへ移行が必要"
            )
        ]

        return ConceptGraph(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 19, item: 1),
            deckId: deckId,
            title: "応用情報アーキテクチャ因果相関図",
            layoutMode: .hierarchicalCausal,
            nodes: nodes,
            edges: edges,
            inkDrawingData: nil,
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
        )
    }

    // MARK: - 1. 公開鍵暗号と電子署名（L2 / S4）

    private func buildPublicKeyCryptoConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 1)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 101),
            title: "鍵の向きが逆転する理由",
            causalQuestion: "なぜ「暗号化」では相手の公開鍵を使い、「電子署名」では自分の秘密鍵を使うのか説明できますか？",
            expectedKeywords: ["誰でも", "自分だけ", "公開鍵", "秘密鍵", "相手"],
            isSatisfied: true
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 102),
            title: "ハッシュ関数の役割",
            causalQuestion: "なぜ本文そのものではなくハッシュ値に対して秘密鍵で署名を施すのでしょうか？",
            expectedKeywords: ["改ざん", "要約", "固定長", "計算", "高速"],
            isSatisfied: true
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 103),
            title: "なりすまし防止の前提限界",
            causalQuestion: "公開鍵暗号と電子署名だけでは防げない攻撃は何で、誰がその穴を埋めますか？",
            expectedKeywords: ["認証局", "中間者", "証明書", "すり替え"],
            isSatisfied: false
        )

        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 104),
            title: "ハイブリッド暗号が選ばれる計算量の必然",
            causalQuestion: "公開鍵暗号だけで長い動画やWebページを暗号化せず、最初だけ公開鍵を使って途中から共通鍵に切り替えるのはなぜですか？",
            expectedKeywords: ["計算", "重い", "共通鍵", "高速", "セッション鍵"],
            isSatisfied: true
        )

        let draft = """
        ### 鍵のペアが持つ「開け方と閉め方の非対称性」
        公開鍵暗号は、**鍵を「南京錠（公開鍵）」と「専用の解錠キー（秘密鍵）」に分ける仕組み**です。

        1. **秘密を守る（暗号化）**：
           受信者の南京錠（公開鍵）は街中に配っておきます。送る人はその南京錠をパチンと閉めるだけで中身を隠せます。閉めた本人でも開けられず、**秘密鍵を持つ本人だけが箱を開けられる**ため安全に届きます。

        2. **本人証明をする（電子署名）**：
           今度は目的が逆です。「確実に私が書いた」と示したいので、文書を短い要約（ハッシュ値）に圧縮し、**私しか持っていない秘密鍵で封印（署名）**します。受け取った側は、誰でも入手できる私の公開鍵で封印が開くかを確かめます。もし私の公開鍵で開いて、計算し直した要約と一致すれば「本人作・改ざんなし」が証明できます。

        ただし、そもそも「その公開鍵が本当に相手本人のものか」という土台までは数学だけでは保証できません。
        """

        let modelDraft = """
        ### 1分でわかる公開鍵暗号と電子署名の本質
        共通鍵暗号の最大の弱点は、「暗号化と復号に同じ鍵を使うため、最初に鍵を安全に渡す方法がない」ことでした。公開鍵暗号は、**「ロックをかける鍵」と「ロックを外す鍵」を数学的に切り離す**ことでこの難題を解決しました。

        #### ① 暗号化＝「受信者の公開鍵」でロックする理由
        誰かに秘密の手紙を送りたいとき、**受信者が配っているオープンな南京錠（公開鍵）**で箱を閉じます。一度閉じたら鍵穴が違うため、送信者本人すら二度と開けられません。開けられるのは**手元に秘密鍵を握っている受信者だけ**です。だから盗聴されても中身は読まれません。

        #### ② 電子署名＝「送信者の秘密鍵」で封印する理由
        電子署名は「中身を隠す」のではなく**「誰が作ったか・書き換えられていないか」を証明する仕組み**です。まず長い本文から指紋のような固定長の要約（ハッシュ値）を作ります。公開鍵暗号は計算が重いため、本文丸ごとではなくこの要約に対して**送信者しか持たない秘密鍵**で暗号化（署名）します。
        受信者は、公開されている送信者の公開鍵で署名を復号し、手元で計算し直した本文のハッシュ値と一致するかを比べます。一致すれば、「この秘密鍵の持ち主が書いたのであり、途中で1文字も変わっていない」と論理的に確定します。

        #### ③ 境界・弱点：公開鍵すり替え攻撃
        もし攻撃者が通信の途中で受信者の公開鍵を自分の偽物にすり替えたら（中間者攻撃）、暗号も署名も騙されてしまいます。そのため実運用では**認証局（CA）が「この公開鍵は間違いなく本人」と署名したデジタル証明書**で入口を固める必要があります。

        #### ④ 記述・口頭試問での典型的な落とし穴
        - **誤答例**：「公開鍵暗号で全文を暗号化して送る（計算速度が共通鍵の数百倍遅い理由を見落とす）」
        - **合格表現**：まず共通鍵を相手の公開鍵で守って届け、実データ通信は共通鍵へ引き継ぐ**ハイブリッド暗号**とセットで説明する。また「デジタル証明書は認証局の秘密鍵で署名されており、ブラウザはあらかじめ内蔵したルートCAの公開鍵で検証する」連鎖の向きまで言い切る。
        """

        let l1Revision = DraftRevision(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 101),
            versionNumber: 1,
            content: "公開鍵暗号は非対称鍵暗号方式であり、RSAや楕円曲線暗号により機密性を確保する。電子署名はメッセージダイジェストを秘密鍵で暗号化して送信し、受信者が公開鍵で復号して完全性と否認防止を検証するプロトコルである。",
            audience: .highSchoolPeer,
            jargonCount: 6,
            readabilityScore: 44.0,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -12)
        )
        let l2Revision = DraftRevision(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 102),
            versionNumber: 2,
            content: draft,
            audience: .highSchoolPeer,
            jargonCount: 1,
            readabilityScore: 81.5,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3)
        )

        let metrics = ReadabilityMetrics(
            totalCharacters: 392,
            sentenceCount: 10,
            averageSentenceLength: 39.2,
            kanjiRatio: 0.31,
            katakanaTermCount: 2,
            compoundKangoCount: 2,
            causalConnectorCount: 4,
            analogyMarkerCount: 2,
            boundaryMarkerCount: 1,
            plainJapaneseScore: 81.5
        )
        let report = GapDiagnosticReport(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 5, item: 101),
            conceptId: cid,
            evaluatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3),
            audience: .highSchoolPeer,
            readability: metrics,
            jargonSuggestions: [
                JargonRewriteSuggestion(
                    term: "ハッシュ値",
                    readingKana: "はっしゅち",
                    plainReplacements: ["文章の指紋となる短い要約コード", "変更があれば別物になる要約値"],
                    everydayAnalogyHint: "本の全ページを数桁のチェック番号に圧縮した指紋に例えると直感的です。",
                    occurrenceRangeStart: 224,
                    occurrenceRangeLength: 5
                )
            ],
            gaps: [
                DetectedGap(
                    category: .boundaryFragility,
                    severity: 2,
                    title: "公開鍵の真偽を誰が保証するか（PKI連携）が未完結",
                    explanation: "「数学だけでは保証できない」と触れていますが、実際にどうやって公開鍵すり替えを防ぐのかの受け皿（認証局・証明書連鎖）が抜けています。",
                    actionablePrompt: "第三者である認証局（CA）がどう信頼の連鎖を作るか、2文で書き足してみましょう。",
                    highlightedSnippet: "数学だけでは保証できません。"
                )
            ],
            satisfiedCheckpointIds: [cp1.id, cp2.id],
            recommendedMastery: .l2CausalClosure,
            clarityScore: 84.0,
            causalClosureScore: 86.0,
            boundaryCompletenessScore: 62.0,
            overallFeynmanScore: 79.0,
            summaryFeedback: "南京錠の比喩により「鍵の向きが逆転する理由」は非常に明快です。最後に中間者攻撃を防ぐ認証局の役割を補えば L3 達人印に到達します。"
        )

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "公開鍵暗号と電子署名",
            rubyTitle: "公開鍵暗号《こうかいかぎあんごう》と電子署名《でんししょめい》",
            discipline: .appliedIT,
            tags: ["#資格/応用情報/セキュリティ", "#暗号技術/非対称鍵", "#記述重点"],
            currentStage: .s4SocraticRepair,
            masteryLevel: .l2CausalClosure,
            targetAudience: .highSchoolPeer,
            coreThesis: "「誰でも閉じられるが本人しか開けられない鍵」で秘匿し、「本人しか作れない封印を誰でも検証できる」向きへ反転させて改ざんと偽装を防ぐ。",
            markdownDraft: draft,
            modelPlainDraft: modelDraft,
            boundaryCounterexample: "中間者攻撃（MITM）により通信開始時の公開鍵そのものが攻撃者の鍵にすり替えられた場合、署名検証すら攻撃者の鍵で成功してしまう。また量子コンピュータ実用化（ショアのアルゴリズム）下では素因数分解や離散対数問題の計算量仮定が崩壊する。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 101),
                    documentTitle: "情報処理安全確保支援士・応用情報 教本 第4章",
                    chapterLabel: "4.2 公開鍵暗号基盤（PKI）とデジタル署名",
                    pageNumber: 148,
                    highlightedText: "公開鍵暗号方式では暗号化鍵と復号鍵が異なるため、鍵配送問題を回避できる。デジタル署名では送信者がハッシュ値に対して自身の秘密鍵で署名を生成し、受信者は送信者の公開鍵を用いて検証することで完全性と認証性を確認する。",
                    userMarginNote: "暗号化と署名で「誰のどの鍵を使うか」が真逆になる仕組みを、必ず自分の言葉で図解する。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -14)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 102),
                    documentTitle: "CRYPTREC 暗号技術ガイドライン",
                    chapterLabel: "第2部 署名アルゴリズムとハッシュの安全性",
                    pageNumber: 62,
                    highlightedText: "署名対象データの衝突発見困難性が破られた場合、正当な署名付き文書と同一ハッシュ値を持つ偽造文書が生成される恐れがある。",
                    userMarginNote: "SHA-1が廃止された理由は「同じ要約値を作る別文書」が見つかったから（衝突耐性破綻）。",
                    accentCategory: .counterexample,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -10)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 103),
                    documentTitle: "RFC 8446 TLS 1.3 ハンドシェイク仕様",
                    chapterLabel: "CertificateVerify と公開鍵所有証明",
                    pageNumber: 46,
                    highlightedText: "サーバはCertificateメッセージに続きCertificateVerifyメッセージを送信し、直前までの全ハンドシェイク転写ハッシュに対して自身の秘密鍵で署名を行うことで、証明書内の公開鍵の正当な所持者であることを証明する。",
                    userMarginNote: "ただ証明書を送るだけでは他人の公開鍵コピーも送れてしまうため、その場で秘密鍵署名させるのが核心。",
                    accentCategory: .prerequisite,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -6)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [l1Revision, l2Revision],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 101),
                    sourceDomainThing: "開いた状態で配られる南京錠（公開鍵）と1本の鍵（秘密鍵）",
                    mappingExplanation: "誰でも南京錠を掛けて荷物を保護できるが、開錠キーを持つ受取人しか箱を開けられない点が暗号化の仕組みと一致する。",
                    breakingBoundary: "南京錠の比喩では「秘密鍵で署名を作り公開鍵で開く」という逆方向の操作が物理的に想像しづらくなるため、署名には「公証人の実印」の比喩へ切り替える必要がある。",
                    resonanceScore: 0.91
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 102),
                    sourceDomainThing: "特殊なインクの蝋印（シーリングワックス）と検証用ルーペ",
                    mappingExplanation: "差出人本人の指輪（秘密鍵）でしか押せない蝋印を、公開されている鑑定マニュアル（公開鍵）で誰でも真贋判定できる。",
                    breakingBoundary: "物理的な蝋印は文書そのものとは独立しているため、文書の一部書き換えを検知するにはハッシュ（指紋）の概念を別途組み合わせる必要がある。",
                    resonanceScore: 0.87
                )
            ],
            oralSessions: [
                OralSession(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 9, item: 101),
                    conceptId: cid,
                    recordedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3),
                    durationSeconds: 47.2,
                    transcript: "公開鍵暗号では暗号化するときは相手の公開鍵で箱を閉めて、本人だけが開けられる秘密鍵で開けます。逆に電子署名は自分が書いたと証明したいので、ハッシュという要約に自分の秘密鍵で印を押し、相手の公開鍵で確認してもらいます。ただ、えっと、その公開鍵がそもそも偽物だったときの防ぎ方は、認証局の証明書を使うのですが具体的な手順が少し詰まりました。",
                    moraePerMinute: 292.0,
                    normalizedWaveformSamples: SeedBuilderSupport.makeOralWaveform(seed: 101, hesitationSeconds: [31.5, 40.2], duration: 47.2),
                    hesitationMarkers: [
                        OralHesitationMarker(
                            id: SeedBuilderSupport.uuid(namespace: ns, category: 8, item: 101),
                            secondOffset: 31.5,
                            durationSeconds: 1.4,
                            reasonLabel: "PKI証明書の境界で言い淀み"
                        )
                    ],
                    detectedJargonCount: 2,
                    fluencyScore: 76.5
                )
            ],
            lastReport: report,
            isPinned: true,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -14),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -3)
        )
    }

    // MARK: - 2. TCP輻輳制御とAIMD（L1 / S3 — 暴露术语堆砌与因果跳跃）

    private func buildTcpAimdConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 2)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 201),
            title: "輻輳の検知メカニズム",
            causalQuestion: "ルータから直接「混んでいます」と通知されない環境で、送信側はどうやって回線渋滞に気づきますか？",
            expectedKeywords: ["パケットロス", "重複ACK", "タイムアウト", "返事"],
            isSatisfied: false
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 202),
            title: "なぜ加算増・乗算減（AIMD）なのか",
            causalQuestion: "なぜ増やすときは少しずつ（+1）、減らすときは一気に半分（×0.5）にするのでしょうか？",
            expectedKeywords: ["公平", "安定", "渋滞", "急ブレーキ", "収束"],
            isSatisfied: false
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 203),
            title: "高速回復とスロースタートの違い",
            causalQuestion: "「タイムアウト」と「3回の重複ACK」では、混雑の深刻度がなぜ異なり、窓サイズの戻し方が変わるのですか？",
            expectedKeywords: ["後続", "届いている", "半分", "1から", "深刻"],
            isSatisfied: false
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 204),
            title: "BDP（帯域遅延積）と無線損失境界",
            causalQuestion: "電波干渉でパケットが失われる無線環境では、なぜ従来の損失ベースTCPが極端に遅くなり、BBRなどが使われるのですか？",
            expectedKeywords: ["無線", "干渉", "誤認", "半減", "RTT"],
            isSatisfied: false
        )

        // 意図的に L1 用語羅列・因果飛躍の典型初稿を配置し、三眼診断の実戦的デモとする。
        let l1Draft = """
        TCPの輻輳制御はcwndとssthreshを用いてフロー制御とは独立にネットワークの輻輳を回避する。スロースタートフェーズではRTTごとにcwndが指数関数的に増加し、ssthresh到達後は輻輳回避フェーズとしてAIMDに移行する。
        パケットロスが発生するとタイムアウトや3重複ACKにより輻輳を検知し、cwndを乗法的に半減させることでスループットを最適化する。
        """

        let modelDraft = """
        ### 「見えない高速道路」の渋滞を譲り合いで解消する仕組み
        インターネットの途中にある中継機（ルータ）は、世界中の送信者に「今混んでいるよ」と一斉放送する余裕がありません。そこでTCPは**「届いた返事（ACK）の返り方」だけで道路の混雑を推測する**という賢いルールを採ります。

        #### ① どうやって渋滞に気づくのか？（原因の特定）
        ルータの待ち行列があふれると、入りきらない荷物（パケット）が捨てられます。すると送信側では次のどちらかが起きます。
        - **軽い渋滞（3回の重複ACK）**：「3番が来ないけど4・5・6番は届いたよ！」という返事が続く状態。道路はまだ流れているが一部がこぼれたサインなので、送信速度を**半分に落とす**だけで済みます。
        - **深刻な渋滞（タイムアウト）**：いつまで経っても返事が来ない状態。道路が完全に詰まっている恐れがあるため、速度を**最小（1台分）までリセット**して最初から探り直します。

        #### ② なぜ「少しずつ増やし（AI）、一気に半分へ減らす（MD）」のか？
        もし全員が「空いたから倍速で送ろう！」と急発進すると、道路は一瞬で再びパンクします。逆に全員が少しずつ（1往復ごとに1台分ずつ）増やし、詰まりを検知した瞬間だけ一気に半分へ急ブレーキをかけると、**遅れて参加した通信と昔から繋いでいる通信の使用帯域が自然と50%ずつ（公平な配分）へ収束**していきます。

        #### ③ 限界・反例：無線LANや5G環境での誤作動
        このアルゴリズムは「荷物が消えた＝道路が渋滞した」と決めつけています。そのため電車の中など**電波ノイズでパケットが壊れただけの状態でも「大渋滞だ！」と勘違いし、速度を半分に落としてしまい通信が遅くなる**弱点があります。

        #### ④ 記述・口頭試問での典型的な落とし穴
        - **誤答例**：「フロー制御と輻輳制御を混同し、『受信側のバッファが溢れないようにするのが輻輳制御』と答える」
        - **合格表現**：フロー制御は「受信者1人の受け取り能力（rwnd）に合わせる仕組み」、輻輳制御は「途中のインターネット道路全体（ルータ群）がパンクしないよう送信側が自律ブレーキを踏む仕組み（cwnd）」と**守る対象の違い**から切り出す。
        """

        let rev1 = DraftRevision(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 201),
            versionNumber: 1,
            content: l1Draft,
            audience: .highSchoolPeer,
            jargonCount: 8,
            readabilityScore: 31.0,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5)
        )

        let metrics = ReadabilityMetrics(
            totalCharacters: 208,
            sentenceCount: 3,
            averageSentenceLength: 69.3,
            kanjiRatio: 0.43,
            katakanaTermCount: 7,
            compoundKangoCount: 6,
            causalConnectorCount: 0,
            analogyMarkerCount: 0,
            boundaryMarkerCount: 0,
            plainJapaneseScore: 31.0
        )

        let report = GapDiagnosticReport(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 5, item: 201),
            conceptId: cid,
            evaluatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5),
            audience: .highSchoolPeer,
            readability: metrics,
            jargonSuggestions: [
                JargonRewriteSuggestion(
                    term: "輻輳制御",
                    readingKana: "ふくそうせいぎょ",
                    plainReplacements: ["回線の混雑に合わせて送信量を調整する仕組み", "道路渋滞を避ける速度調整"],
                    everydayAnalogyHint: "料金所手前の合流車線で通行台数を調整する交通整理に例えられます。",
                    occurrenceRangeStart: 4,
                    occurrenceRangeLength: 4
                ),
                JargonRewriteSuggestion(
                    term: "cwnd",
                    readingKana: "しーだぶりゅーえぬでぃー",
                    plainReplacements: ["一度に返事待ちで送り出せるデータ上限", "送信許可枠"],
                    everydayAnalogyHint: "「返事が来る前に道路へ出してよいトラックの最大台数」と言い換えてみましょう。",
                    occurrenceRangeStart: 9,
                    occurrenceRangeLength: 4
                ),
                JargonRewriteSuggestion(
                    term: "AIMD",
                    readingKana: "えーあいえむでぃー",
                    plainReplacements: ["少しずつ増やして詰まったら一気に半減させる調整法"],
                    everydayAnalogyHint: "アクセルは1mmずつ踏み、前が詰まったらブレーキを半分踏む運転です。",
                    occurrenceRangeStart: 109,
                    occurrenceRangeLength: 4
                )
            ],
            gaps: [
                DetectedGap(
                    category: .jargonCopOut,
                    severity: 3,
                    title: "略語と専門語の未翻訳（cwnd・ssthresh・AIMD・RTT）",
                    explanation: "高校生向けに説明する場合、英語略語と漢字熟語が1文に密集しており、意味を知らない読者には動作イメージが全く湧きません。",
                    actionablePrompt: "「cwnd」を「返事なしで送り出せる荷物の数」のように身近な言葉へ置き換えてみてください。",
                    highlightedSnippet: "cwndとssthreshを用いて"
                ),
                DetectedGap(
                    category: .causalLeap,
                    severity: 3,
                    title: "「なぜ少しずつ増やし、半分に減らすのか」の因果歯車が欠落",
                    explanation: "現象の暗記手順は書かれていますが、なぜ乗法減衰だと複数ユーザー間で帯域が公平に収束するのかの因果が抜けています。",
                    actionablePrompt: "「もし増やすときも倍々にしていたら何が起きるか？」を接続詞（そのため・なぜなら）で繋ぎましょう。",
                    highlightedSnippet: "cwndを乗法的に半減させることでスループットを最適化する。"
                ),
                DetectedGap(
                    category: .boundaryFragility,
                    severity: 2,
                    title: "前提が崩れる環境（無線損失・高遅延回線）が未記述",
                    explanation: "「パケット損失＝渋滞」という前提が崩れるとどう誤作動するかが触れられていません。",
                    actionablePrompt: "Wi-Fiやモバイル回線で電波が乱れたとき、AIMDがどう振る舞うかを最後に追記しましょう。",
                    highlightedSnippet: "パケットロスが発生すると"
                )
            ],
            satisfiedCheckpointIds: [],
            recommendedMastery: .l1JargonEcho,
            clarityScore: 29.0,
            causalClosureScore: 25.0,
            boundaryCompletenessScore: 15.0,
            overallFeynmanScore: 24.0,
            summaryFeedback: "現在は典型的なL1（専門用語の丸暗記リレー）の状態です。まず略語を日本語の動作へ訳し、「なぜ半減させるのか」を1つの比喩で説明しましょう。"
        )

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "TCP輻輳制御とAIMD",
            rubyTitle: "TCP輻輳制御《ふくそうせいぎょ》とAIMD",
            discipline: .appliedIT,
            tags: ["#資格/応用情報/ネットワーク", "#トランスポート層", "#要補強"],
            currentStage: .s3TripleAudit,
            masteryLevel: .l1JargonEcho,
            targetAudience: .highSchoolPeer,
            coreThesis: "中継ルータからの明示通知に頼らず、ACK返答の途絶と重複から混雑を推測し、「少しずつ加算・詰まれば乗算半減」で複数通信の公平性と安定性を自律維持する。",
            markdownDraft: l1Draft,
            modelPlainDraft: modelDraft,
            boundaryCounterexample: "無線LAN・LTE/5G環境では、回線混雑ではなく電波干渉やフェージングによってビット誤り・パケット損失が発生する。損失＝輻輳と解釈する従来型AIMD（Tahoe/Reno）は、実際には空いている回線の送信レートまで半減させてしまい深刻なスループット低下を招く（TCP BBR等が帯域・RTT直接計測へ移行した理由）。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 201),
                    documentTitle: "マスタリングTCP/IP 入門編",
                    chapterLabel: "第6章 TCPの輻輳制御とウィンドウ管理",
                    pageNumber: 214,
                    highlightedText: "送信側はネットワーク内の輻輳状態を輻輳ウィンドウ（cwnd）によって自律的に制御する。スロースタートで指数的に帯域を探った後、閾値を超えると1RTTあたり1MSSずつ線形増加させ、パケット損失検知時にはウィンドウサイズを半減させる（AIMD）。",
                    userMarginNote: "「指数増加→線形増加→半減」という鋸歯状（ノコギリ型）のグラフがなぜ公平性を生むか？",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -8)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 202),
                    documentTitle: "RFC 5681 TCP Congestion Control",
                    chapterLabel: "Section 3.1 Slow Start and Congestion Avoidance",
                    pageNumber: 6,
                    highlightedText: "Fast Retransmit / Fast Recoveryは3回の重複ACK受信をもって単発パケット損失と判断し、cwndを1まで落とさず半減値（ssthresh）から再開することで回線利用率の急落を防ぐ。",
                    userMarginNote: "後続パケットが届いている＝パイプは詰まりきっていない、という論理判断が美しい。",
                    accentCategory: .contrast,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -6)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 203),
                    documentTitle: "Chiu & Jain (1989) AIMD Fair Convergence 論文",
                    chapterLabel: "相空間ベクトルによる公平性収束証明",
                    pageNumber: 12,
                    highlightedText: "2本のフローの帯域座標点 (x1, x2) において、加算増加は傾き45度の直線に沿って総帯域線へ向かい、乗法減少は原点へ向かって縮小移動するため、反復により必ず公平線 x1 = x2 へ収束する。",
                    userMarginNote: "「+1（45度平行移動）」と「×0.5（原点縮小）」の幾何学が公平性を自動生成する美しさ。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -4)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [rev1],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 201),
                    sourceDomainThing: "合図なしで走るナイトハイウェイの車間調整",
                    mappingExplanation: "前車のブレーキランプ（重複ACK）が見えたら速度を半分に落とし、道が空いている間は1秒ごとに少しずつアクセルを踏み直す運転に似ている。",
                    breakingBoundary: "高速道路では視界内で減速できるが、インターネットでは光速遅延（RTT）のせいで「渋滞が起きた数十ミリ秒後にしか減速サインが届かない」点が大きく異なる。",
                    resonanceScore: 0.85
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 202),
                    sourceDomainThing: "2人で同時に共有水道管へ水を流すバケツリレー",
                    mappingExplanation: "蛇口を少しずつ開き、溢れたら両方とも開度を半分に絞ると、最初多く使っていた側の減り幅が大きいため、やがて2人の水量が同じ半分ずつに揃う。",
                    breakingBoundary: "バケツの溢れは即座に見えるが、TCPでは「溢れた後に返事の遅延として気づく」時間差が生じる。",
                    resonanceScore: 0.89
                )
            ],
            oralSessions: [
                OralSession(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 9, item: 201),
                    conceptId: cid,
                    recordedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5),
                    durationSeconds: 38.6,
                    transcript: "TCPの輻輳制御では、えっと、cwnd と ssthresh を使ってスロースタートから AIMD へ移行します。パケットロスが起きたら…その、乗法的に半分に減らすんですが、えーと、なぜ乗法なのかと無線での問題は今うまく言えません。",
                    moraePerMinute: 235.0,
                    normalizedWaveformSamples: SeedBuilderSupport.makeOralWaveform(seed: 102, hesitationSeconds: [9.5, 22.0, 31.0], duration: 38.6),
                    hesitationMarkers: [
                        OralHesitationMarker(
                            id: SeedBuilderSupport.uuid(namespace: ns, category: 8, item: 201),
                            secondOffset: 9.5,
                            durationSeconds: 1.8,
                            reasonLabel: "略語の言い換え探索"
                        ),
                        OralHesitationMarker(
                            id: SeedBuilderSupport.uuid(namespace: ns, category: 8, item: 202),
                            secondOffset: 22.0,
                            durationSeconds: 2.1,
                            reasonLabel: "AIMDの公平性根拠で停止"
                        )
                    ],
                    detectedJargonCount: 4,
                    fluencyScore: 54.0
                )
            ],
            lastReport: report,
            isPinned: true,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -8),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -5)
        )
    }

    // MARK: - 3. トランザクション分離レベル（L3 / S5 — 完整达人印章 + 口述波形记录）

    private func buildTransactionIsolationConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 3)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 301),
            title: "3大異常現象の因果差",
            causalQuestion: "ダーティリード、ノンリピータブルリード、ファントムリードは、それぞれ相手の「どんな操作」を覗いたときに起きますか？",
            expectedKeywords: ["未確定", "更新", "新規追加", "範囲", "2回"],
            isSatisfied: true
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 302),
            title: "MVCCによる性能と整合性の両立",
            causalQuestion: "なぜ強いロックをかけなくても、読み取りと書き込みが邪魔し合わずに済む実装があるのですか？",
            expectedKeywords: ["世代", "スナップショット", "コピー", "版", "待たない"],
            isSatisfied: true
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 303),
            title: "ライトスキューの盲点",
            causalQuestion: "Snapshot Isolation（スナップショット分離）でも防げず、直列化可能との決定的な差になる異常とは何ですか？",
            expectedKeywords: ["ライトスキュー", "別々の行", "交差", "制約", "直列"],
            isSatisfied: true
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 304),
            title: "楽観的制御と悲観的ロックの使い分け",
            causalQuestion: "競合が滅多に起きない参照中心システムと、人気チケット奪い合いのように更新競合が激しい場面では、どちらの制御が有利ですか？",
            expectedKeywords: ["リトライ", "競合", "ロック待ち", "悲観", "楽観"],
            isSatisfied: true
        )

        let modelAndCurrentDraft = """
        ### 「全員同時に書き換えたい」と「絶対ミスを許さない」の綱引き
        銀行口座や在庫管理を扱うデータベースでは、安全第一で**全員を1列に並ばせれば（Serializable）**間違いは起きません。しかし、それだと1人が残高を確認している間、世界中の他のお客さんが全員待たされてシステムが止まってしまいます。
        そこで「どこまでのズレなら許すか」を4段階で選ぶのが**トランザクション分離レベル**です。

        #### 3種類の「読み取り事故」を順番に整理する
        1. **ダーティリード（未確定の下書きを盗み見る）**
           相手がまだ保存ボタンを押す前（ロールバックするかもしれない途中値）を読んでしまう事故。例えば「1万円振り込む途中」の数字を見て、相手がキャンセルしたのに残高が増えたと思い込む状態です。**Read Committed** 以上で禁止されます。
        2. **ノンリピータブルリード（同じ行を読み直したら中身が変わっていた）**
           自分の作業中に、他人がその行を書き換えて確定してしまった状態。1回目と2回目で同じ商品の値段が違って見えます。**Repeatable Read** で防ぎます。
        3. **ファントムリード（さっき数えたはずの幽霊行が急に現れる）**
           特定の行の中身ではなく「条件に合う行の数」が変わる事故です。「在庫ありの商品一覧」を数えている最中に、他人が新しい商品を1件追加して確定すると、範囲検索の結果が増えてしまいます。

        #### なぜ遅くならずに整合性を守れるのか？（MVCCの工夫）
        昔のデータベースは「私が読む間は誰も書くな」と鍵（共有ロック）を掛けていたため渋滞しました。現代の多くのDBは**MVCC（世代別スナップショット）**を使います。書き換えが起きても元のデータを上書き消去せず、「新しい世代の版」を横に作ります。読み取り側は「自分が作業を始めた時刻の版」だけを見続けるため、**読み手と書込み手が互いに待ち合わせせず並列に動ける**のです。

        #### 境界条件：Snapshot Isolation でも防げない「ライトスキュー」
        ただし「自分の見た過去の版」を基準にして、Aさんが1号室の予約を、Bさんが2号室の予約を同時に取るような**別々の行への交差更新**では、「最低1人は当直を残す」という全体制約が2人同時に破られる事故（ライトスキュー）が起こり得ます。これだけは厳密な直列化（Serializable）か明示的な行ロックが必要です。

        #### 記述・設計面接での典型的な落とし穴
        - **誤答例**：「MySQL のデフォルト（Repeatable Read）だから、同時更新の残高引き落としも絶対に二重払いにならないはず」
        - **合格表現**：通常の `SELECT` は過去の版を読む（Non-locking read）ため、更新前の読み取り（Read-Modify-Write）に `SELECT ... FOR UPDATE` 等の排他ロックか CAS（楽観的バージョン番号比較）を組み合わせないとロストアップデートが起きる点まで区別して語る。
        """

        let rev1 = DraftRevision(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 301),
            versionNumber: 1,
            content: "ACID特性のIsolationを担保するためANSI SQLは4段階の分離レベルを定義する。ロックベース制御やMVCCによりダーティリード・ファントムリード等を抑止し、スループットと直列可能性のトレードオフを制御する。",
            audience: .domainNovice,
            jargonCount: 6,
            readabilityScore: 41.0,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -22)
        )
        let rev2 = DraftRevision(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 4, item: 302),
            versionNumber: 2,
            content: modelAndCurrentDraft,
            audience: .domainNovice,
            jargonCount: 1,
            readabilityScore: 89.0,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -9)
        )

        let oralTranscript = """
        トランザクション分離レベルとは、データベースに同時に人がアクセスしたときに「正確さ」と「速さ」のどこで折り合いをつけるかを決める4段階のルールです。全員を一列に並ばせれば絶対に計算ミスは起きませんが、待ち行列でシステムが止まります。そのため段階的に緩めます。防ぎたい事故は3つあります。1つ目はまだ確定していない他人の下書きを見てしまうダーティリード。2つ目は同じ行を二度読んだら中身が書き換わっている再現不能読取。3つ目は条件に合うリストを数えている間に新しい行が増えるファントムリードです。現代のデータベースはデータを上書きせず「開始時点のコピー版」を見せる工夫によって、読む人と書く人が待たずに済むようにしています。ただし別々の行を同時に書き換えて全体のルールを破る「ライトスキュー」だけは、厳密な直列化か明示的ロックでないと防げない点に注意が必要です。
        """

        let oralHesitations = [
            OralHesitationMarker(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 8, item: 301),
                secondOffset: 34.5,
                durationSeconds: 1.1,
                reasonLabel: "例示の言い換え間"
            )
        ]

        let oralSession = OralSession(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 9, item: 301),
            conceptId: cid,
            recordedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -7),
            durationSeconds: 56.4,
            transcript: oralTranscript,
            moraePerMinute: 312.0,
            normalizedWaveformSamples: SeedBuilderSupport.makeOralWaveform(seed: 31, hesitationSeconds: [34.5], duration: 56.4),
            hesitationMarkers: oralHesitations,
            detectedJargonCount: 1,
            fluencyScore: 93.5
        )

        let metrics = ReadabilityMetrics(
            totalCharacters: 742,
            sentenceCount: 19,
            averageSentenceLength: 39.1,
            kanjiRatio: 0.30,
            katakanaTermCount: 4,
            compoundKangoCount: 2,
            causalConnectorCount: 7,
            analogyMarkerCount: 3,
            boundaryMarkerCount: 3,
            plainJapaneseScore: 89.0
        )
        let report = GapDiagnosticReport(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 5, item: 301),
            conceptId: cid,
            evaluatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -7),
            audience: .domainNovice,
            readability: metrics,
            jargonSuggestions: [],
            gaps: [],
            satisfiedCheckpointIds: [cp1.id, cp2.id, cp3.id],
            recommendedMastery: .l3TransferMastery,
            clarityScore: 92.0,
            causalClosureScore: 94.0,
            boundaryCompletenessScore: 90.0,
            overallFeynmanScore: 92.3,
            summaryFeedback: "3種の読み取り異常が日常の業務フローに正確に翻訳されており、MVCCの仕組みからライトスキューの境界条件まで一本の因果で繋がっています。L3 達人印を維持できています。"
        )

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "トランザクション分離レベル",
            rubyTitle: "トランザクション分離《ぶんり》レベルとMVCC",
            discipline: .appliedIT,
            tags: ["#資格/応用情報/データベース", "#同時実行制御", "#L3達人"],
            currentStage: .s5OralRetention,
            masteryLevel: .l3TransferMastery,
            targetAudience: .domainNovice,
            coreThesis: "同時アクセスの「並列速度」と「データ整合性」のトレードオフを4段階で設計し、MVCCのスナップショット世代管理によって読取と書込の衝突を極小化する。",
            markdownDraft: modelAndCurrentDraft,
            modelPlainDraft: modelAndCurrentDraft,
            boundaryCounterexample: "PostgreSQL等のRepeatable Readは実際にはSnapshot Isolation（SI）実装であり、ファントムリードは防げても、2つのトランザクションが互いに異なる行を同時更新してビジネス上の不変条件を破る「ライトスキュー（Write Skew）」は防げない。防ぐにはSerializable（SSI）またはSELECT FOR UPDATEによる行ロックが必要。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 301),
                    documentTitle: "データ指向アプリケーションデザイン",
                    chapterLabel: "第7章 トランザクション — 弱い分離レベルとスナップショット分離",
                    pageNumber: 242,
                    highlightedText: "スナップショット分離の基本原理は、各トランザクションがデータベースの一貫性のあるスナップショット（トランザクション開始時点でコミット済みのデータ）からのみ読み取るという点にある。読み取りは書き込みをブロックせず、書き込みも読み取りをブロックしない。",
                    userMarginNote: "「Reader never blocks Writer」がなぜ達成できるのか？版管理の仕組みを対比する。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -24)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 302),
                    documentTitle: "ANSI/ISO SQL-92 標準仕様",
                    chapterLabel: "4.28 SQL-transactions — Isolation levels",
                    pageNumber: 74,
                    highlightedText: "Read Uncommitted, Read Committed, Repeatable Read, Serializableの4階層は、許容される異常現象（Dirty Read, Non-repeatable Read, Phantom）の有無によって定義される。",
                    userMarginNote: "ただしDBMS固有のMVCC実装ではSQL-92の表そのままの挙動とズレる場合がある点に注意。",
                    accentCategory: .counterexample,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -20)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 303),
                    documentTitle: "Berenson et al. (1995) A Critique of ANSI SQL Isolation Levels",
                    chapterLabel: "Snapshot Isolation と Write Skew 異常",
                    pageNumber: 6,
                    highlightedText: "SQL-92の標準表はロックベース制御のみを前提としていたため、多版型スナップショット分離がファントムを防ぎつつも直列化可能性に届かない『ライトスキュー』を記述できなかった。",
                    userMarginNote: "教科書暗記と実務DBMS（PostgreSQL / Oracle / InnoDB）のギャップを埋める古典論文。",
                    accentCategory: .contrast,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -15)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [rev1, rev2],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 301),
                    sourceDomainThing: "Gitのブランチ作成とタイムスタンプ付き台帳",
                    mappingExplanation: "誰かが最新ファイルを編集中でも、読取担当者は自分が開いた瞬間のコミット済みスナップショットを見続けるため、編集の完了を待たずに作業できる。",
                    breakingBoundary: "Gitでは後で人間がコンフリクト解消できるが、DBのライトスキューでは2人が異なるファイル（別行）を編集しているため自動マージが成功したように見えて業務ルールが壊れる。",
                    resonanceScore: 0.94
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 302),
                    sourceDomainThing: "病院の当直シフト表の別々の欄を2人の医師が同時に消すケース（ライトスキュー）",
                    mappingExplanation: "「常に最低1人当直を残す」ルールなのに、医師Aは「Bがいる」と書かれた10時時点の表を見て自分を休みへ変更し、医師Bも10時時点の表を見て自分を休みへ変更すると、結果として当直ゼロ人の事故が起きる。",
                    breakingBoundary: "同じ1行（同じ医師の欄）を書き換えれば DB が衝突を検知して止められるが、別行への交差更新は行単位のロックや SSI がないと見抜けない。",
                    resonanceScore: 0.96
                )
            ],
            oralSessions: [oralSession],
            lastReport: report,
            isPinned: false,
            createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -24),
            updatedAt: SeedBuilderSupport.date(referenceDate, offsetDays: -7)
        )
    }

    // MARK: - 4. 仮想記憶とTLB（L0 / S1 — 待手写初稿的新鲜概念）

    private func buildVirtualMemoryTlbConcept(deckId: UUID, referenceDate: Date) -> ConceptUnit {
        let cid = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 4)
        let cp1 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 401),
            title: "なぜ物理アドレスを直接渡さないのか",
            causalQuestion: "各アプリに「仮想アドレス」という架空の番地を持たせることで、OSはどんな2つの難題を同時に解いていますか？",
            expectedKeywords: ["保護", "隔離", "断片化", "メモリ不足", "独立"],
            isSatisfied: false
        )
        let cp2 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 402),
            title: "TLBが存在する理由",
            causalQuestion: "ページテーブルもメモリ上に置かれているのに、TLBがないと1回のデータ読み書きが何倍も遅くなるのはなぜですか？",
            expectedKeywords: ["2回", "多段", "キャッシュ", "変換表", "高速"],
            isSatisfied: false
        )
        let cp3 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 403),
            title: "ページフォールトとスラッシングの境界",
            causalQuestion: "「今使っているページ群」が物理メモリ総量を超えたとき、なぜCPU使用率が急落してシステムが固まるのですか？",
            expectedKeywords: ["ディスク", "入れ替え", "スラッシング", "待ち時間"],
            isSatisfied: false
        )
        let cp4 = CausalCheckpoint(
            id: SeedBuilderSupport.uuid(namespace: ns, category: 3, item: 404),
            title: "多段ページテーブルとHugePagesのトレードオフ",
            causalQuestion: "なぜページテーブルを1枚の巨大な配列にせず多段ツリーに分割し、さらに巨大配列向けには2MBページ（HugePages）を使うのですか？",
            expectedKeywords: ["隙間", "メモリ節約", "TLB範囲", "断片化", "多段"],
            isSatisfied: false
        )

        let modelDraft = """
        ### 「全アプリに専用マンション1棟を錯覚させる」仕掛け
        もしすべてのアプリが物理メモリの番地を直接使ったら、「隣のアプリのデータ（パスワードなど）を勝手に書き換える危険」と「空き隙間だらけで大きな配列が置けない問題」が起きます。そこでCPUとOSは、アプリごとに**0番地から始まる自分専用の仮想空間（架空の住所録）**を見せます。実際のメモリ（物理フレーム）上のバラバラな空き部屋へは、裏方の変換表（ページテーブル）を使って自動的に橋渡しします。

        #### なぜ変換表だけでは遅く、TLBが必要になるのか？
        変換表自体もメインメモリの中に保存されているため、もし毎回変換表を引きに行くと、「住所を調べるために1〜4回メモリへ行き、そのあとやっとデータ本体を取りに行く」という**2倍以上の無駄足**が発生します。そこでCPUのすぐ隣に「さっき調べた番地ペアだけを超高速で覚えておく付箋メモ＝**TLB**」を貼ります。プログラムは同じ領域を繰り返し読む性質（局所性）が強いため、99%近くがこの付箋だけで即座に変換完了します。

        #### 限界・反例：スラッシングの発生
        物理メモリに入りきらないページはSSD/HDDへ一時退避されますが、同時に開いたアプリが「今まさに必要な作業ページ数（ワーキングセット）」だけで物理メモリを溢れさせると、1つ読み込むたびに別の必須ページを追い出す悪循環（**スラッシング**）が起き、CPUがディスク待ちで完全に停止同然になります。

        #### ④ 記述・口頭試問での典型的な落とし穴
        - **誤答例**：「仮想記憶を使えば物理メモリの容量そのものが増えたのと同じ速さで動く」
        - **合格表現**：あくまで「遅い補助記憶装置への退避で容量の上限見かけを広げている」だけであり、局所性が崩れるかワーキングセットが物理RAMを超えた瞬間、SSD待ちによって数百〜数千倍の速度低下（スラッシング）を起こす点を明確にする。
        """

        return ConceptUnit(
            id: cid,
            deckId: deckId,
            title: "仮想記憶とTLB",
            rubyTitle: "仮想記憶《かそうきおく》とTLB（高速変換《こうそくへんかん》）",
            discipline: .appliedIT,
            tags: ["#資格/応用情報/コンピュータシステム", "#OS設計", "#未着手"],
            currentStage: .s1SourceExcerpt,
            masteryLevel: .l0Unstarted,
            targetAudience: .highSchoolPeer,
            coreThesis: "ページ単位の住所変換によってプロセス隔離と断片化解消を実現しつつ、変換表参照のメモリアクセス倍増をCPU直近のTLBキャッシュで相殺する。",
            markdownDraft: "",
            modelPlainDraft: modelDraft,
            boundaryCounterexample: "ランダムアクセスが広範囲に散らばり空間的局所性が極端に低いワークロード（巨大ハッシュ表のランダム探索等）ではTLBミスが連発（TLBシュートダウン／スラッシュ）して大幅な性能劣化を起こす。HugePages（2MB/1GBページ）はこのTLBエントリ枯渇を緩和する。",
            excerpts: [
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 401),
                    documentTitle: "コンピュータの構成と設計 第5版",
                    chapterLabel: "第5章 記憶階層の利用 — 仮想記憶とTLB",
                    pageNumber: 468,
                    highlightedText: "ページテーブルは主記憶上に置かれるため、TLB（Translation Lookaside Buffer）によるアドレス変換キャッシュがない場合、命令やデータの1回の主記憶アクセスにつき、ページテーブル参照を含め最低2回以上の主記憶アクセスが必要となる。",
                    userMarginNote: "「変換表が主記憶にある」こと自体がボトルネックになる因果を必ず説明に入れる。",
                    accentCategory: .causal,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -2)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 402),
                    documentTitle: "応用情報技術者 重点対策ノート",
                    chapterLabel: "OSの記憶管理とページ置換アルゴリズム",
                    pageNumber: 94,
                    highlightedText: "多重度を過度に上げると各プロセスに割り当てられる物理ページ枠がワーキングセットを下回り、ページフォールトとスワップが連鎖するスラッシングが発生する。",
                    userMarginNote: "Beladyの異常（FIFOでは枠を増やしてもフォールトが増える例外）も余裕があれば触れる。",
                    accentCategory: .counterexample,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
                ),
                SourceExcerpt(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 6, item: 403),
                    documentTitle: "Linux カーネルとメモリ管理（Transparent Huge Pages）",
                    chapterLabel: "巨大ページによるTLBカバレッジ拡大と内部断片化",
                    pageNumber: 128,
                    highlightedText: "4KBページを2MBページ（HugePage）へ引き上げると、1つのTLBエントリが覆うアドレス範囲が512倍となりTLBミスを激減させる一方、小容量メモリ割り当て時の内部断片化やCoW複製負荷が増大するトレードオフを抱える。",
                    userMarginNote: "DBサーバ（PostgreSQL等）で HugePages を設定する実務的理由が直感で繋がる。",
                    accentCategory: .contrast,
                    createdAt: SeedBuilderSupport.date(referenceDate, offsetDays: -1)
                )
            ],
            checkpoints: [cp1, cp2, cp3, cp4],
            revisions: [],
            analogies: [
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 401),
                    sourceDomainThing: "ホテルの「部屋番号カード（仮想）」とフロントの「実際の清掃済空き室台帳（物理）」＋コンシェルジュの手元メモ（TLB）",
                    mappingExplanation: "宿泊客には毎回101号室という固定の番号に見せかけつつ、裏では空いている別棟に割り振れる。いちいち地下倉庫の台帳を取りに行くと遅いため、よく使う客の部屋だけフロントの付箋（TLB）に控えておく。",
                    breakingBoundary: "ホテルの例えでは1フロア丸ごと引っ越す必要があるが、OSのページングは4KB単位で細かくバラバラに散らして置けるため連続空き地が要らない。",
                    resonanceScore: 0.88
                ),
                AnalogyCard(
                    id: SeedBuilderSupport.uuid(namespace: ns, category: 7, item: 402),
                    sourceDomainThing: "電話帳全体を引く手間を省くスマートフォンの「最近の通話履歴（TLB）」",
                    mappingExplanation: "同じ相手と何度も連絡する（時間的局所性）なら履歴からワンタップで繋がるが、無作為な新規番号へ連続発信すると毎回分厚い電話帳（多段ページテーブル）を最初から捲る羽目になる。",
                    breakingBoundary: "電話帳は人間が1回捲るだけだが、マルチコアCPUではプロセス切り替えやメモリ解放時に全コアのTLB付箋を一斉破棄・同期するTLBシュートダウンのコストが生じる。",
                    resonanceScore: 0.85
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
    /// 【业务意图】：为「執筆工房」与「復習」提供紧贴信息安全、网络拥塞、事务并发与虚拟内存核心难点的渐进追问。
    /// 【边界条件】：为每个概念生成 4 个阶梯（共 16 题）确定性 UUID，绝不与其他学科冲突。
    /// 【副作用说明】：纯内存值对象构造，无副作用。
    public func buildSocraticLadders() -> [SocraticPrompt] {
        let c1 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 1)
        let c2 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 2)
        let c3 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 3)
        let c4 = SeedBuilderSupport.uuid(namespace: ns, category: 2, item: 4)

        return [
            // 概念1: 公開鍵暗号と電子署名
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 101),
                conceptId: c1,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "「暗号化」と「電子署名」では、使う鍵のペア（送信者・受信者のどちらの公開鍵／秘密鍵か）が真逆になります。なぜ同じ鍵の使い回しでは目的を果たせないのですか？",
                hintExample: "誰が『読んでよい人』で、誰が『書いた本人』なのかをそれぞれ1人に絞る必要があります。",
                instantRevealAnswer: "暗号化は『受け取る特定1人だけに読ませたい』ため受信者の公開鍵で閉じ受信者の秘密鍵で開きます。対して電子署名は『送った特定1人が書いたと世界中の誰でも確認したい』ため送信者の秘密鍵で封印し送信者の公開鍵で検証します。",
                rampVerificationQuestion: "「鍵で特定する相手が受信者か送信者か」を一文で言い切ってみましょう。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 102),
                conceptId: c1,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "公開鍵暗号だけで 1GB の動画を暗号化せず、現場で「ハッシュ値」や「共通鍵（セッション鍵）」を組み合わせるのはなぜでしょうか？",
                hintExample: "南京錠や分厚い金庫の開閉スピード（計算重さ）と、宅配便の簡易段ボール箱を比べてみましょう。",
                instantRevealAnswer: "公開鍵暗号の大きな素数ベキ剰余計算は共通鍵暗号（AES等）より数百〜数千倍遅いため、巨大な本文は高速な共通鍵で処理し、その共通鍵や文書の短い要約（ハッシュ値）だけを公開鍵方式で保護するハイブリッド設計をとります。",
                rampVerificationQuestion: "「ハッシュ値」を専門語を使わずに『文書の〇〇』と例えて説明してください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 103),
                conceptId: c1,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "ハッシュ値に秘密鍵で署名したメッセージが改ざんを検知できる直接の仕組みはどちらですか？",
                hintExample: "受信者が計算したものと、署名を検証して取り出したものを突き合わせます。",
                binaryChoiceOptions: [
                    "受信者が本文から計算し直したハッシュ値と、送信者の公開鍵で署名を戻したハッシュ値の一致を比べる",
                    "暗号化された本文全体を公開鍵で元のテキストへ戻して、日本語として意味が通るか目視で確認する"
                ],
                instantRevealAnswer: "本文が1ビットでも変わると受信者側で計算したハッシュ値が別物になるため、送信者の公開鍵で復元した署名ハッシュ値と一致せず即座に改ざんが発覚します。",
                rampVerificationQuestion: "一致確認に失敗したとき、「改ざん」以外に考えられるもう1つの異常は何ですか？"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 104),
                conceptId: c1,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "もし攻撃者が「最初から自分の公開鍵を『田中さんの公開鍵です』と偽って受信者に渡していた」としたら、完璧な電子署名検証はどう壊れますか？",
                hintExample: "攻撃者は自分の秘密鍵で正しく署名を作れるため、数学的な検算そのものは 100% 通ってしまいます。",
                binaryChoiceOptions: [
                    "数学的検証は成功してしまい偽者が田中さんになりすませるため、認証局（CA）のデジタル証明書が不可欠になる",
                    "ハッシュアルゴリズムが自動的に鍵の持ち主のIPアドレスを照合して通信を遮断してくれる"
                ],
                instantRevealAnswer: "暗号と署名は『手元の公開鍵とペアの秘密鍵で操作した』ことしか保証せず、『その公開鍵が本当に田中さんのものか』までは保証しません。これを閉じるのが認証局（PKI）の署名付き証明書です。",
                rampVerificationQuestion: "CAの公開鍵自体はどうやって安全に手元のスマホへ入っているのか一言で答えてみましょう。"
            ),
            // 概念2: TCP輻輳制御とAIMD
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 201),
                conceptId: c2,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "ネットワークの途中のルータがどれくらい混んでいるか直接教えてくれないのに、なぜ送信側端末だけで「道が混み始めた」と気づけるのですか？",
                hintExample: "高速道路の料金所から手紙が戻ってくるまでの遅れや、そもそも届かなかった事実をヒントにします。",
                instantRevealAnswer: "途中のルータのバッファ（待ち行列）が満杯になるとパケットが捨てられる（パケットロス）ため、確認応答（ACK）がタイムアウトするか同じ番号の重複ACKが3回連続で届き、それを混雑の信号として読み取ります。",
                rampVerificationQuestion: "「タイムアウト」と「3重複ACK」で混雑の深刻さがどう違うか説明してみてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 202),
                conceptId: c2,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "「スロースタート」という名前なのに最初は倍々（指数的）で送信量を増やし、ある線を超えると「1個ずつ（加法的）」へ切り替えるのはなぜですか？",
                hintExample: "真っ暗な部屋の広さを調べるときと、壁に触れそうになってからの歩き方を想像してみてください。",
                instantRevealAnswer: "最初は回線の余裕が全く分からないため `1→2→4→8` と素早く空き帯域を探り（スロースタート）、過去の混雑上限（閾値 ssthresh）に近づいてからは壁にぶつからないよう `1RTTごとに+1` と慎重に上積みします。",
                rampVerificationQuestion: "「窓サイズ（cwnd）」をトラックや車線数に例えるとどう表現できますか？"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 203),
                conceptId: c2,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "混雑（ロス）を検知したとき「少しずつ増やし、減らすときは一気に半分にする（AIMD）」という非対称なルールが守る本質は何ですか？",
                hintExample: "もし2台の車が異なる車線から合流しているとき、両方が同じ1ずつ減らしたらどうなるでしょうか。",
                binaryChoiceOptions: [
                    "大勢の通信者が同時に使っても帯域が特定の1台に独占されず、時間とともに公平（50:50）へ収束し渋滞崩壊も防げる",
                    "1台の送信速度を限界まで落とすことで、CPUの消費電力を最小限に抑えるため"
                ],
                instantRevealAnswer: "加算増・乗算減（AIMD）をすると、たくさん枠を持っていた通信ほど大きく削られ（半減）、少ししか使っていなかった通信の減少は小さいため、自然と公平なシェアへ収束しつつ輻輳崩壊を防ぎます。",
                rampVerificationQuestion: "もし『増やすのも乗算（毎回2倍）、減らすのも加算（-1）』だったらネットワークはどうなりますか？"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 204),
                conceptId: c2,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "新幹線内のWi-Fiやモバイル回線で、道がガラ空きなのに電波干渉でパケットが1個落ちた場合、従来のロス基準TCPはどう誤解してしまいますか？",
                hintExample: "TCPは「パケットが落ちた＝ルータが大渋滞している」としか区別できません。",
                binaryChoiceOptions: [
                    "無線エラーを大渋滞と勘違いして毎回ウィンドウを半減させ、通信速度が極端に頭打ちになる",
                    "電波障害を自動補正してウィンドウサイズを通常の4倍へ引き上げて回復させる"
                ],
                instantRevealAnswer: "古典的TCPは『ロス＝輻輳』と仮定しているため無線区間のビット誤りでも送信速度を半減し続けます。これが BBR のように RTT（遅延）と帯域幅の積を測る方式が生まれた背景です。",
                rampVerificationQuestion: "「BBRがロスの代わりに何を見張っているのか」を1行でまとめましょう。"
            ),
            // 概念3: トランザクション分離レベルとMVCC
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 301),
                conceptId: c3,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "なぜデータベースは安全のためにすべての取引を「完全に順番待ち（Serializable）」にせず、わざわざ複数の分離レベルを用意しているのですか？",
                hintExample: "銀行の窓口が1つしかない店舗と、読み取り客と書き込み客を分ける店舗の処理量を比べます。",
                instantRevealAnswer: "完全な直列化（ロックや競合検知）をすると同時アクセス時に待ち時間とやり直し（ロールバック）が激増しスループットが落ちるため、業務上許せる不整合の範囲に応じて『安全と速さのトレードオフ』を切り替えられるようにしています。",
                rampVerificationQuestion: "ECサイトの『在庫引き当て』と『閲覧数ランキング集計』で適した分離レベルの違いを一言で答えてください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 302),
                conceptId: c3,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "「ファントムリード」と「ノンリピータブルリード（反復不能読み取り）」の違いを、本棚のカードを見るイメージで区別できますか？",
                hintExample: "同じ1枚の本の中身が書き換わるのか、それとも『条件に合う本の一覧』に新しい本が増えるのかを考えます。",
                instantRevealAnswer: "ノンリピータブルリードは同じ1行（既にある本）の値が途中で書き換わる現象です。対してファントムリードは『価格1000円以下の本』のような範囲条件で再検索した際、別の人が新規挿入したせいで以前はなかった新しい行が幽霊のように現れる現象です。",
                rampVerificationQuestion: "既存の行に鍵（行ロック）を掛けるだけではファントムリードを防げない理由は何ですか？"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 303),
                conceptId: c3,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "MVCC（多版同時実行制御）では「読み取り処理が書き込み処理をブロックせず、しかも一貫したスナップショットが見える」理由は何ですか？",
                hintExample: "古いデータを直接上書き消去する代わりに、タイムスタンプ付きの世代データを残します。",
                binaryChoiceOptions: [
                    "更新のたびに古い行を残したまま新バージョンの行を追加し、開始時刻に応じた世代だけを読むから",
                    "読み取りトランザクションが走る間だけ、メモリ上にデータベース丸ごとのコピーを毎回複製するから"
                ],
                instantRevealAnswer: "MVCCでは更新前の行（版）を保持して新バージョンを作るため、読み取り側は自身のトランザクション開始時点で見えるべき世代を読むだけで済み、読み書き同士のロック待ちが起きません。",
                rampVerificationQuestion: "MVCCで古いバージョンが増え続けたときの後片付け（PostgreSQLのVACUUM等）がなぜ要るのか一文で書きましょう。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 304),
                conceptId: c3,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "スナップショット分離（REPEATABLE READ相当）で「医師Aと医師Bが『残りの当直医が1人以上いる』を確認してから同時に休みを登録すると、当直医が0人になる（Write Skew）」が起きるのはなぜですか？",
                hintExample: "医師Aが書き換えた行（Aのレコード）と医師Bが書き換えた行（Bのレコード）は別の行です。",
                binaryChoiceOptions: [
                    "互いに読んだ行は共有していても『更新する行が別々』なため書き込み競合検知に引っかからず両方確定してしまう",
                    "MVCCではトランザクション開始時にすべての行に排他ロックが掛からないと常にダーティリードが起きるため"
                ],
                instantRevealAnswer: "通常の行単位ロックやFirst-Committer-Winsは『同じ行への同時書き込み』しか止められないため、別の行を書き換えながら共通の前提条件を壊す Write Skew を防ぐには SSI（Serializable Snapshot Isolation）が必要です。",
                rampVerificationQuestion: "なぜ銀行の『当座残高＋普通残高の合計が0以上』という複数行にまたがる制約でも同じ罠が起きるか答えてください。"
            ),
            // 概念4: 仮想記憶とTLB
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 401),
                conceptId: c4,
                tier: .t0Initial,
                targetGap: .causalLeap,
                questionText: "もしプログラムに物理メモリの番地をそのまま渡して実行させたら、2つのアプリを同時に動かしたとき何が困りますか？",
                hintExample: "AアプリとBアプリが同じ番地『1000番』を使いたがったら、あるいは他人の領域を覗き見したらどうなるでしょう。",
                instantRevealAnswer: "物理番地が直出しだとアドレス衝突で同時起動できず、しかも悪意ある・バグのあるアプリが他アプリやOS領域のメモリを自由に書き換えられてしまいます。仮想記憶はアプリごとに独立した仮想住所空間と隔離を与えます。",
                rampVerificationQuestion: "仮想記憶が解決している2大課題を『衝突』と『隔離』という言葉を使って1行で表現してください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 402),
                conceptId: c4,
                tier: .t1MicroClue,
                targetGap: .jargonCopOut,
                questionText: "仮想住所から物理住所へ翻訳するだけなのに、なぜ変換表（ページテーブル）を1枚の大きな表にせず「多段ページテーブル」に分割し、さらに「TLB」という専用キャッシュをCPUの真横に置くのですか？",
                hintExample: "64bit空間全体の表を1つ作ると何GBもメモリを食い、しかも変換のたびに遅い主記憶へ何回も行くことになります。",
                instantRevealAnswer: "全仮想空間を1枚表にすると巨大すぎて無駄になるため使う枝だけ割り当てる『多段構造』にしますが、すると1回のメモリアクセスで3〜4回も表を辿る羽目になります。そのため直近の変換結果を高速な連想メモリ（TLB）に貼って1サイクルで引けるようにします。",
                rampVerificationQuestion: "「TLBヒット率が99%から90%へ落ちるとシステム全体が劇的に遅くなる」理由を具体的に説明してください。"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 403),
                conceptId: c4,
                tier: .t2StructureChoice,
                targetGap: .causalLeap,
                questionText: "プログラムがまだ実メモリ上に置かれていない仮想ページへ初めてアクセスしたとき（ページフォールト）、何がハードウェアとOSの間で起きますか？",
                hintExample: "エラーのような名前ですが、実際はOSがデータを裏から用意する正常な仕組みにも使われています。",
                binaryChoiceOptions: [
                    "MMUが例外割り込みを発生させてOSを呼び出し、OSが空き枠へ必要な4KBページを読み込んで表を書き換えたあと命令を再実行する",
                    "CPUが自動的にプログラムを強制終了させ、開発者が配列サイズを書き直すまで再起動を拒否する"
                ],
                instantRevealAnswer: "未割当（Present=0）ページの参照でMMUがページフォールト例外を起こすと、OSがディスクやゼロ初期化ページから物理枠へ準備し、ページテーブルを更新して元の命令をやり直す（デマンドページング）ことで無傷に続行できます。",
                rampVerificationQuestion: "デマンドページングのせいで、アプリ起動直後に『100MB確保』した瞬間は物理メモリ消費がほぼゼロに見える理由は何ですか？"
            ),
            SocraticPrompt(
                id: SeedBuilderSupport.uuid(namespace: ns, category: 10, item: 404),
                conceptId: c4,
                tier: .t3Reductio,
                targetGap: .boundaryFragility,
                questionText: "物理メモリが 8GB しかないマシンで 20GB 分のプロセスたちがランダムな順番で交互に動き回り始めると、なぜCPU使用率より先に「ディスクアクセスランプだけが点きっぱなしでフリーズ同然（スラッシング）」になるのですか？",
                hintExample: "あと1ページ読むために今まさに他で使っているページを追い出し、次の瞬間に追い出したばかりのページをまた読み直す連鎖です。",
                binaryChoiceOptions: [
                    "各プロセスの作業セットが物理メモリに収まらず、実行1命令ごとにページアウトとページインを互いに奪い合う悪循環に陥るため",
                    "仮想メモリ容量の上限に達すると、CPUのクロック周波数が省電力モードで1MHzに固定されるため"
                ],
                instantRevealAnswer: "必要なワーキングセット総量が物理メモリを超えるとページフォールト率が急騰し、OSは『さっき追い出したばかりのページ』を直後に読み戻すために数百万倍遅いストレージI/Oばかり行う『スラッシング』を起こします。",
                rampVerificationQuestion: "TLBシュートダウンとスラッシングを『どの階層で起きる詰まりか』で対比させてみましょう。"
            )
        ]
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
