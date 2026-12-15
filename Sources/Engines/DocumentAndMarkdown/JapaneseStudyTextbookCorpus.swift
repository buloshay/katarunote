import Foundation

/// 【职责说明】：程序化日语教材内部条文/重点框数据模型。
/// 【设计模式】：值对象 (Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约。
public struct JapaneseTextbookCallout: Sendable, Hashable {
    /// 【职责说明】：程序化日语教材重点框的视觉与教学分类枚举。
    /// 【设计模式】：枚举代数类型 (Tagged Enum)。
    /// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约。
    public enum Style: String, Sendable, Hashable {
        case keyPoint
        case boundaryRule
        case inquiryQuestion

        /// 地道日语框标题前缀。
        public var japaneseHeader: String {
            switch self {
            case .keyPoint: return "【重要要点・因果の核】"
            case .boundaryRule: return "【適用境界・例外条件】"
            case .inquiryQuestion: return "【ファインマン確認の問い】"
            }
        }
    }

    public let style: Style
    public let title: String
    public let body: String

    public init(style: Style, title: String, body: String) {
        self.style = style
        self.title = title
        self.body = body
    }
}

/// 【职责说明】：程序化日语教材单个小节（含条文/技术原文、段落正文与学术提示框）。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct JapaneseTextbookSection: Sendable, Hashable {
    public let sectionNumber: String
    public let heading: String
    public let primarySourceQuote: String?
    public let paragraphs: [String]
    public let callouts: [JapaneseTextbookCallout]
    public let keywords: [String]

    public init(
        sectionNumber: String,
        heading: String,
        primarySourceQuote: String? = nil,
        paragraphs: [String],
        callouts: [JapaneseTextbookCallout] = [],
        keywords: [String] = []
    ) {
        self.sectionNumber = sectionNumber
        self.heading = heading
        self.primarySourceQuote = primarySourceQuote
        self.paragraphs = paragraphs
        self.callouts = callouts
        self.keywords = keywords
    }
}

/// 【职责说明】：程序化日语教材章节结构。
/// 【设计模式】：组合模式节点 (Composite Chapter)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct JapaneseTextbookChapter: Sendable, Hashable {
    public let chapterLabel: String
    public let title: String
    public let learningObjective: String
    public let sections: [JapaneseTextbookSection]

    public init(
        chapterLabel: String,
        title: String,
        learningObjective: String,
        sections: [JapaneseTextbookSection]
    ) {
        self.chapterLabel = chapterLabel
        self.title = title
        self.learningObjective = learningObjective
        self.sections = sections
    }
}

/// 【职责说明】：离线日语教材完整蓝图（用于 `UIGraphicsPDFRenderer` 生成多页可划词摘录 PDF）。
/// 【设计模式】：蓝图聚合值对象 (Blueprint Aggregate)。
/// 【设计原则】：遵循开闭原则(OCP)，每个学科可独立提供多本离线日语原典教材。
public struct JapaneseTextbookBlueprint: Identifiable, Sendable, Hashable {
    public let id: String
    public let discipline: StudyDiscipline
    public let documentTitle: String
    public let subtitle: String
    public let authorCredit: String
    public let editionLabel: String
    public let chapters: [JapaneseTextbookChapter]

    public init(
        id: String,
        discipline: StudyDiscipline,
        documentTitle: String,
        subtitle: String,
        authorCredit: String,
        editionLabel: String,
        chapters: [JapaneseTextbookChapter]
    ) {
        self.id = id
        self.discipline = discipline
        self.documentTitle = documentTitle
        self.subtitle = subtitle
        self.authorCredit = authorCredit
        self.editionLabel = editionLabel
        self.chapters = chapters
    }
}

/// 【职责说明】：内置六大日本高价值备考与专业学科的真实日语教材原典语料库，供 PDF 生成器与划词摘录工作台离线使用。
/// 【设计模式】：只读目录策略源 (Catalog Provider)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)。
public enum JapaneseStudyTextbookCorpus {
    /// 获取所有六个学科的离线教材蓝图。
    ///
    /// 【业务意图】：为阅读器书架一次性装载全部内置日语原典教材目录。
    /// 【边界条件】：与 `StudyDiscipline.allCases` 一一对应，顺序稳定。
    /// 【副作用说明】：纯函数无副作用。
    public static func allBlueprints() -> [JapaneseTextbookBlueprint] {
        StudyDiscipline.allCases.map { blueprint(for: $0) }
    }

    /// 根据学科返回对应的代表性离线日语教材蓝图。
    ///
    /// 【业务意图】：保证用户在无外部网络和真机文档导入的模拟器环境下，也能立即打开高质量多页日语 PDF 进行划词摘录。
    /// 【边界条件】：所有 `StudyDiscipline` 均全覆盖，不存在空章节返回。
    /// 【副作用说明】：纯函数无副作用。
    public static func blueprint(for discipline: StudyDiscipline) -> JapaneseTextbookBlueprint {
        switch discipline {
        case .appliedIT: return appliedITBlueprint
        case .civilAdminLaw: return civilAdminLawBlueprint
        case .accountingFinance: return accountingFinanceBlueprint
        case .nursingPathology: return nursingPathologyBlueprint
        case .physicsStatistics: return physicsStatisticsBlueprint
        case .classicalJapaneseHistory: return classicalJapaneseHistoryBlueprint
        }
    }
}

// MARK: - 六大学科离线原典教材正文库

private extension JapaneseStudyTextbookCorpus {
    static let appliedITBlueprint = JapaneseTextbookBlueprint(
        id: "textbook-applied-it",
        discipline: .appliedIT,
        documentTitle: "応用情報・システム設計 原典精読テキスト",
        subtitle: "暗号プロトコル・耐障害分散合意・仮想メモリ機構の因果構造",
        authorCredit: "語るノート編集部 技術設計分科会",
        editionLabel: "改訂第3版・演習対応",
        chapters: [
            JapaneseTextbookChapter(
                chapterLabel: "第1章",
                title: "公開鍵暗号と電子署名における鍵の非対称性",
                learningObjective: "暗号化と署名検証で「どの鍵を誰が使うか」の向きが真逆になる必然性を因果鎖で理解する。",
                sections: [
                    JapaneseTextbookSection(
                        sectionNumber: "1.1",
                        heading: "共通鍵暗号の配送問題と鍵ペアの数学的非対称性",
                        primarySourceQuote: "定義1.1：公開鍵暗号方式においては、暗号化鍵 E と復号鍵 D が異なる値をとり、公開鍵 E の知識のみから秘密鍵 D を現実的な計算時間で導出できない計算量的困難性（素因数分解問題や離散対数問題）に安全性を依拠する。",
                        paragraphs: [
                            "離れた二者間で暗号通信を始める際、同じ鍵を共有する共通鍵方式だけでは、最初の鍵そのものを安全な経路で届ける手段が欠落する。この「鍵配送問題」を解消するため、鍵を「誰でも使える南京錠（公開鍵）」と「本人だけが持つ開錠鍵（秘密鍵）」の二つに分離したのが公開鍵暗号である。",
                            "機密性を守りたい送信者は、受信者が世間に配っている公開鍵でデータを施錠する。一度この公開鍵で閉じた箱は、施錠に使った公開鍵自身では開けられず、対になる受信者の秘密鍵だけで開く。ゆえに、盗聴者が通信経路上で公開鍵と暗号文の両方を手に入れても中身を復元できない。",
                            "ハイブリッド暗号方式では、公開鍵暗号の重い計算コストを避けるため、本文そのものは高速な共通鍵（セッション鍵）で暗号化し、その共通鍵だけを相手の公開鍵で包んで配送する。これにより、速度と鍵配送の安全性を同時に満たす。"
                        ],
                        callouts: [
                            JapaneseTextbookCallout(
                                style: .keyPoint,
                                title: "機密性のための鍵の向き",
                                body: "「秘密を守りたい相手の公開鍵で閉じ、相手自身の秘密鍵で開ける」。閉める人が多数で、開ける人が1人だけになるため秘密が保たれる。"
                            ),
                            JapaneseTextbookCallout(
                                style: .boundaryRule,
                                title: "中間者攻撃（MITM）という例外境界",
                                body: "公開鍵そのものが本物の受信者の所有物である保証が欠けると、攻撃者が偽の公開鍵を差し替えて復号と再暗号化を中継できてしまう。この前提を補う仕組みが認証局（CA）と公開鍵証明書である。"
                            )
                        ],
                        keywords: ["公開鍵暗号", "秘密鍵", "鍵配送問題", "ハイブリッド暗号", "中間者攻撃"]
                    ),
                    JapaneseTextbookSection(
                        sectionNumber: "1.2",
                        heading: "電子署名における「秘密鍵で署名・公開鍵で検証」の必然性",
                        primarySourceQuote: "原則1.2：デジタル署名では、送信者がメッセージダイジェストに対して自身の秘密鍵で署名値を生成し、任意の検証者は送信者の公開鍵を用いて当該署名値が正当な作成者によるものかを検証する。",
                        paragraphs: [
                            "電子署名の目的はデータを隠すことではなく、「本当に本人が作成したこと（本人性）」と「途中で書き換えられていないこと（完全性）」を誰に対しても証明することである。ここで鍵の役割は機密性の場合と完全に反転する。",
                            "送信者だけが持つ秘密鍵でハッシュ値に署名印を押せば、偽造できる者は原理上存在しない。そして、不特定多数の検証者が同じ公開鍵でその印を照合できるからこそ、社会的な証明として機能する。仮に公開鍵で署名を作れてしまえば誰でもなりすませるため、署名としては成立しない。",
                            "さらに原文全体ではなくハッシュ関数で固定長に圧縮した要約値（メッセージダイジェスト）へ署名するのは、計算負荷を下げるためだけではなく、長大な契約文の1ビットの変更すら雪崩効果で確実に検出するためである。"
                        ],
                        callouts: [
                            JapaneseTextbookCallout(
                                style: .inquiryQuestion,
                                title: "もし公開鍵で暗号化と署名の両方を済ませようとしたら何が起きるか？",
                                body: "公開鍵は全員に知られているため、公開鍵で作られた印章は誰でも複製でき、本人証明（否認防止）が即座に崩壊する。"
                            )
                        ],
                        keywords: ["電子署名", "ハッシュ値", "否認防止", "完全性", "メッセージダイジェスト"]
                    )
                ]
            ),
            JapaneseTextbookChapter(
                chapterLabel: "第2章",
                title: "ACID特性と排他制御・デッドロック回避設計",
                learningObjective: "トランザクション分離レベルが低下した際に発生する異常現象と、ロック順序規約によるデッドロック防止を説明する。",
                sections: [
                    JapaneseTextbookSection(
                        sectionNumber: "2.1",
                        heading: "直列化可能性とダーティリード／ファントムリードの境界",
                        primarySourceQuote: "規格2.1：トランザクションとは、複数のデータベース更新操作を論理的に分割不能な単一の作業単位（原子性）として扱い、障害発生時にも一貫した状態へ回復可能にする制御単位である。",
                        paragraphs: [
                            "銀行振込のように「A口座から1万円引き去り、B口座へ1万円足す」処理の途中で電源が落ちると、システム全体の通貨総量が狂う。WAL（先行書き込みログ）は、実際のデータページを書き換える前に必ず変更前後の記録をディスクへ永続化することで、ロールバックとロールフォワードの両方を可能にする。",
                            "一方で性能を高めるために同時実行を許すと、確定前の仮書き換えを他者が読んでしまう「ダーティリード」、同じ検索を2回行う間に他者が行を追加してしまう「ファントムリード」が生じる。すべてを直列化すれば異常は消えるが、待機時間が急増するため、業務要件に応じた分離レベルの選択が不可欠となる。"
                        ],
                        callouts: [
                            JapaneseTextbookCallout(
                                style: .boundaryRule,
                                title: "楽観的ロックが破綻する高競合境界",
                                body: "バージョン番号を照合して衝突時にやり直す楽観的ロックは、更新衝突が稀な環境では高速だが、人気チケットの同時予約のような高競合局面では再試行の嵐を起こし、かえって悲観的ロックよりスループットが劣化する。"
                            )
                        ],
                        keywords: ["トランザクション", "ACID", "WAL", "ダーティリード", "デッドロック"]
                    ),
                    JapaneseTextbookSection(
                        sectionNumber: "2.2",
                        heading: "2相コミットと分散合意の限界（CAP定理とネットワーク分断）",
                        paragraphs: [
                            "複数ノードに跨がる更新を原子的に確定させる2相コミット（2PC）では、第1相の「準備完了投票」の後に調停者がクラッシュすると、参加ノードがロックを握ったまま停止するブロッキング問題が起こる。",
                            "CAP定理が示す通り、ネットワーク分断（P）が現実の分散システムで避けられない以上、設計者は分断発生時に「最新データの一貫性（C）を守って一部要求を拒否するか」「応答の可用性（A）を優先して一時的な不整合を許容し、結果整合性で後から修復するか」を明確に選び取る必要がある。"
                        ],
                        callouts: [
                            JapaneseTextbookCallout(
                                style: .keyPoint,
                                title: "CとAを同時に捨てるのではなく分断時のみの二者択一",
                                body: "CAP定理は平常時の一貫性と可用性の両立を否定していない。ネットワークが切れた瞬間に停止か分岐かの選択を迫られる点が本質である。"
                            )
                        ],
                        keywords: ["2相コミット", "CAP定理", "結果整合性", "可用性", "ネットワーク分断"]
                    )
                ]
            ),
            JapaneseTextbookChapter(
                chapterLabel: "第3章",
                title: "仮想記憶とページ置換アルゴリズム（TLBとスラッシング）",
                learningObjective: "仮想アドレス空間の隔離と、主記憶不足時に起きるスラッシングの悪循環を解説できるようにする。",
                sections: [
                    JapaneseTextbookSection(
                        sectionNumber: "3.1",
                        heading: "ページテーブルとTLBヒット率が実効アクセス時間に与える影響",
                        paragraphs: [
                            "各プロセスに独立した仮想メモリ空間を与えることで、他プロセスのメモリ破壊を防ぎつつ物理メモリの断片化を隠蔽できる。しかしページテーブル自体も主記憶上に置かれるため、変換のために毎回主記憶へ2度アクセスすると処理速度は半減する。",
                            "そこでCPU内部の高速連想メモリであるTLB（Translation Lookaside Buffer）に直近の変換対をキャッシュする。空間的局所性と時間的局所性が高いプログラムではTLBヒット率が99%を超え、仮想化のオーバーヘッドをほぼゼロに抑え込める。"
                        ],
                        callouts: [
                            JapaneseTextbookCallout(
                                style: .boundaryRule,
                                title: "スラッシング発生の臨界点",
                                body: "同時に走るプロセス群のワーキングセット合計が物理メモリ容量をわずかでも上回ると、ページフォールトが連鎖し、CPUは処理ではなくディスクとのページ入出力ばかりを続けるスラッシング状態へ急落する。"
                            )
                        ],
                        keywords: ["仮想記憶", "ページテーブル", "TLB", "ワーキングセット", "スラッシング"]
                    )
                ]
            )
        ]
    )

    static let civilAdminLawBlueprint = JapaneseTextbookBlueprint(
        id: "textbook-civil-admin-law",
        discipline: .civilAdminLaw,
        documentTitle: "民法・行政法 記述論点原典ハンドブック",
        subtitle: "取消後の第三者・債務不履行の帰責構造・行政処分性の要件連鎖",
        authorCredit: "語るノート編集部 公法私法論点研究会",
        editionLabel: "令和改正民法・行政事件訴訟法準拠",
        chapters: [
            JapaneseTextbookChapter(
                chapterLabel: "第1章",
                title: "詐欺取消しと登記を備えた第三者（民法96条3項と177条の交錯）",
                learningObjective: "取消前の第三者と取消後の第三者で適用条文と保護要件（善意無過失か登記先後か）が分かれる理由を説明する。",
                sections: [
                    JapaneseTextbookSection(
                        sectionNumber: "1.1",
                        heading: "取消前の第三者に対する善意無過失要件の根拠",
                        primarySourceQuote: "民法第96条第3項：前二項の規定による詐欺による意思表示の取消しは、善意でかつ過失がない第三者に対抗することができない。",
                        paragraphs: [
                            "AがBに騙されて土地を売却し、登記がBに移った後、Aが詐欺に気付いて契約を取り消す前に、Bが事情を知らないCへ転売した場面を考える。民法121条により取消しには遡及効があり、契約は最初から無効だったことになる。",
                            "本来であれば無権利者Bから買ったCも所有権を得られないはずだが、騙されたAにも取引相手を信じ込んだ軽率さ（帰責性）が多少認められる。そこで法は「何も知らず落ち度もないC（善意無過失）」を取引安全のために優先して保護し、Aの遡及無効を制限した。"
                        ],
                        callouts: [
                            JapaneseTextbookCallout(
                                style: .keyPoint,
                                title: "強迫との決定的な分岐",
                                body: "詐欺と異なり、強迫（96条1項）による被害者には落ち度がないため、96条3項のような第三者保護規定が存在せず、強迫被害者は善意無過失の第三者にも取消しを主張できる。"
                            )
                        ],
                        keywords: ["詐欺取消し", "遡及効", "善意無過失", "民法96条3項", "取引安全"]
                    ),
                    JapaneseTextbookSection(
                        sectionNumber: "1.2",
                        heading: "取消後の第三者と二重譲渡類似の対抗問題（民法177条）",
                        primarySourceQuote: "民法第177条：不動産に関する物権の得喪及び変更は、不動産登記法その他の登記に関する法律の定めるところに従いその登記をしなければ、第三者に対抗することができない。",
                        paragraphs: [
                            "これに対し、Aが詐欺を取り消した「後」に、まだ登記名義を保持していたBがDへ土地を売却した場合は構造がまったく異なる。取消しの瞬間に所有権はBからAへ復帰するため、法律構成としては「Bを起点としてAへの復帰的物権変動とDへの売却が並存する二重譲渡類似の関係」となる。",
                            "そのため96条3項は適用されず、177条の対抗関係として処理される。したがってDは善意無過失であっても、Aより先に所有権移転登記を備えなければAに勝てない。逆に言えば、Aも取り消した後に登記を戻さず放置していた落ち度があるため、先に登記を備えたDが原則として所有権を確定的に取得する。"
                        ],
                        callouts: [
                            JapaneseTextbookCallout(
                                style: .boundaryRule,
                                title: "背信的悪意者の排除境界",
                                body: "177条の「第三者」には悪意者も含まれるが、単に登記の欠缺を主張するだけでは信義則に反する「背信的悪意者」（不当な嫌がらせ目的の取得者など）は第三者から除外され、Aは登記なしでも対抗できる。"
                            )
                        ],
                        keywords: ["取消後の第三者", "復帰的物権変動", "二重譲渡", "民法177条", "背信的悪意者"]
                    )
                ]
            ),
            JapaneseTextbookChapter(
                chapterLabel: "第2章",
                title: "契約不適合責任における買主の4つの救済手段と要件構造",
                learningObjective: "修補請求・代金減額請求・解除・損害賠償請求が「帰責事由」と「催告」の有無によってどう使い分けられるかを整理する。",
                sections: [
                    JapaneseTextbookSection(
                        sectionNumber: "2.1",
                        heading: "追完請求・解除における無過失責任化と損害賠償の帰責事由",
                        primarySourceQuote: "民法第562条第1項：引き渡された目的物が種類、品質又は数量に関して契約の内容に適合しないものであるときは、買主は、売主に対し、目的物の修補、代替物の引渡し又は不足分の引渡しによる履行の追完を請求することができる。",
                        paragraphs: [
                            "改正民法は従来の瑕疵担保責任を契約不適合責任へ再構成し、特定物か不特定物かを問わず「契約の約束通りに履行されていない」という債務不履行の一種として統一した。",
                            "注目すべきは救済手段ごとの要件の差である。売主に落ち度（帰責事由）がなくても、買主は追完請求・代金減額請求・契約解除を行使できる。約束通りの品を受け取っていない以上、代金を減らし、あるいは契約から解放されるべきだからである。これに対し、逸失利益などの損害賠償請求（415条）だけは、売主の帰責事由が必要となる。"
                        ],
                        callouts: [
                            JapaneseTextbookCallout(
                                style: .inquiryQuestion,
                                title: "なぜ買主に帰責事由がある場合に追完や解除が制限されるのか？",
                                body: "買主自身が目的物を破損させて不適合を生じさせた場合にまで売主へ修補や代金返還を認めれば、危険の公平な分担に反するためである（562条2項・543条）。"
                            )
                        ],
                        keywords: ["契約不適合責任", "追完請求", "代金減額請求", "帰責事由", "債務不履行"]
                    )
                ]
            ),
            JapaneseTextbookChapter(
                chapterLabel: "第3章",
                title: "行政処分性の判断枠組みと公定力・取消訴訟の排他的管轄",
                learningObjective: "行政庁の行為が抗告訴訟の対象たる「処分」に該当するための3要素（公権力性・直接具体的法効果・法的救済の必要性）を説明する。",
                sections: [
                    JapaneseTextbookSection(
                        sectionNumber: "3.1",
                        heading: "公権力の行使と事実行為・行政指導の境界線",
                        primarySourceQuote: "行政事件訴訟法第3条第2項：この法律において「処分の取消しの訴え」とは、行政庁の処分その他公権力の行使に当たる行為（次項に規定する裁決、決定その他の行為を除く。）の取消しを求める訴訟をいう。",
                        paragraphs: [
                            "行政庁が国民に対して行う行為のすべてが取消訴訟の対象になるわけではない。たとえば単なる道路工事や任意の行政指導は、相手方の法的権利義務を一方的に変動させないため、原則として処分性が否定される。",
                            "しかし近年の最高裁判例は、病院開設中止の勧告や土地区画整理事業の事業計画決定のように、形式上は行政指導や計画段階に見えても、後続の不利益措置が事実上確実に連動し、その段階で争う途を閉ざすと実効的な権利救済が図れない場合には、紛争の成熟性を認めて処分性を肯定する傾向にある。"
                        ],
                        callouts: [
                            JapaneseTextbookCallout(
                                style: .boundaryRule,
                                title: "公定力と国家賠償請求の独立性",
                                body: "違法な行政処分であっても、権限ある機関に取り消されるまでは一応有効として扱われる（公定力）。ただし国家賠償訴訟において違法性を主張する場面では、事前に取消訴訟を経ていなくとも違法判断を求めることができる。"
                            )
                        ],
                        keywords: ["処分性", "公権力の行使", "公定力", "行政指導", "実効的権利救済"]
                    )
                ]
            )
        ]
    )

    static let accountingFinanceBlueprint = JapaneseTextbookBlueprint(
        id: "textbook-accounting-finance",
        discipline: .accountingFinance,
        documentTitle: "財務会計・原価構造 概念解体テキスト",
        subtitle: "発生主義とキャッシュフローの乖離・CVP分析・減損会計の因果連動",
        authorCredit: "語るノート編集部 会計構造ラボ",
        editionLabel: "日商簿記・企業会計原則準拠",
        chapters: [
            JapaneseTextbookChapter(
                chapterLabel: "第1章",
                title: "黒字倒産はなぜ起きるのか：発生主義利益と営業キャッシュフローの差",
                learningObjective: "損益計算書の当期純利益がプラスでも現金が尽きる仕組みを、売掛金・棚卸資産・減価償却費の連動から説明する。",
                sections: [
                    JapaneseTextbookSection(
                        sectionNumber: "1.1",
                        heading: "費用収益対応の原則と運転資本（ワーキングキャピタル）の拘束",
                        primarySourceQuote: "企業会計原則・損益計算書原則一A：すべての費用及び収益は、その支出及び収入に基づいて計上し、その発生した期間に正しく割当てられるように処理しなければならない。",
                        paragraphs: [
                            "商品を顧客に引き渡した瞬間に売上（収益）が立つのが実現主義であり、現金の回収とはタイミングがずれる。もし掛売上で1億円を販売し、仕入代金6,000万円を先に現金で支払っていれば、帳簿上は4,000万円の黒字でありながら、手元の現金は6,000万円減っている。",
                            "さらに急成長中の企業ほど次の仕入れのために在庫（棚卸資産）を積み増し、売上債権（売掛金）も膨らむため、利益が増えるほどキャッシュが吸い取られる現象が起きる。これが「勘定合って銭足らず」、すなわち黒字倒産のメカニズムである。"
                        ],
                        callouts: [
                            JapaneseTextbookCallout(
                                style: .keyPoint,
                                title: "減価償却費がキャッシュを生むのではなく流出を伴わないだけ",
                                body: "間接法キャッシュフロー計算書で減価償却費を利益に足し戻すのは、償却費が現金を生み出すからではない。設備購入時に過去のキャッシュ支出が終わっており、当期の利益計算から差し引かれた非資金費用を中立化するためである。"
                            )
                        ],
                        keywords: ["発生主義", "運転資本", "営業キャッシュフロー", "黒字倒産", "減価償却費"]
                    ),
                    JapaneseTextbookSection(
                        sectionNumber: "1.2",
                        heading: "CVP分析（損益分岐点）と営業レバレッジの二面性",
                        paragraphs: [
                            "原価を変動費と固定費に分解すると、売上が1単位増えるごとに固定費の回収に充てられる「貢献利益（限界利益）」が見える。損益分岐点売上高とは、この貢献利益の累計がちょうど固定費に追いつき、営業利益がゼロになる境界点である。",
                            "固定費比率が高い設備産業やソフトウェア企業は、損益分岐点を超えた後は限界利益率の高さがそのまま利益急拡大（高い営業レバレッジ）をもたらすが、逆に売上が分岐点をわずかに下回っただけで巨額の赤字へ転落する下振れリスクを併せ持つ。"
                        ],
                        callouts: [
                            JapaneseTextbookCallout(
                                style: .boundaryRule,
                                title: "関連操業度範囲という前提条件",
                                body: "CVP分析の直線モデルは、工場の生産能力増強による階段状の固定費増加や、大量仕入による変動費率の低下が起きない一定の範囲（関連範囲）内でのみ近似として成り立つ。"
                            )
                        ],
                        keywords: ["貢献利益", "損益分岐点", "固定費", "変動費", "営業レバレッジ"]
                    )
                ]
            ),
            JapaneseTextbookChapter(
                chapterLabel: "第2章",
                title: "のれん・減損会計と将来キャッシュフローの現在価値割引",
                learningObjective: "固定資産やのれんの帳簿価額が回収不能となったときに即座に損失処理する論理と、割引前・割引後の2段階判定を説明する。",
                sections: [
                    JapaneseTextbookSection(
                        sectionNumber: "2.1",
                        heading: "減損認識の2段階テストと過大資産計上の防止",
                        paragraphs: [
                            "店舗や製造機械に10億円を投じたものの、市場環境の変化で将来の儲けが見込めなくなった場合、元の簿価のまま貸借対照表に載せ続けると投資家に誤った資産価値を伝えることになる。減損会計は、回収見込額まで簿価を切り下げる手続きである。",
                            "日本の減損会計基準では、まず割引前の将来キャッシュフロー総額が帳簿価額を下回るか（減損の認識）を判定し、下回った場合に初めて割引現在価値（使用価値）または正味売却価額の高い方（回収可能価額）まで評価を切り下げる。"
                        ],
                        callouts: [
                            JapaneseTextbookCallout(
                                style: .inquiryQuestion,
                                title: "なぜ日本では割引前の総額テストを先に行うのか？",
                                body: "将来のキャッシュ予測には不確実性が伴うため、金利設定のわずかな差で一時的な評価損が乱発されるのを防ぎ、確実に回収不能と見込まれる場合に限定して減損を認識するためである。"
                            )
                        ],
                        keywords: ["減損会計", "回収可能価額", "使用価値", "現在価値", "のれん"]
                    )
                ]
            )
        ]
    )

    static let nursingPathologyBlueprint = JapaneseTextbookBlueprint(
        id: "textbook-nursing-pathology",
        discipline: .nursingPathology,
        documentTitle: "病態生理・臨床看護 メカニズム原典ノート",
        subtitle: "ショックの代償と破綻・酸塩基平衡・心不全のうっ血連鎖",
        authorCredit: "語るノート編集部 臨床病態分科会",
        editionLabel: "看護基礎・臨床推論統合版",
        chapters: [
            JapaneseTextbookChapter(
                chapterLabel: "第1章",
                title: "循環不全（ショック）の一次異常・代償反応・不可逆的破綻",
                learningObjective: "血圧低下だけを見るのではなく「組織への酸素供給不足」という本質から、冷汗・頻脈・乏尿が生じる連鎖を説明する。",
                sections: [
                    JapaneseTextbookSection(
                        sectionNumber: "1.1",
                        heading: "交感神経亢進による代償と「血圧がまだ保たれている危険な時期」",
                        primarySourceQuote: "病態生理原則1.1：ショックの本態は単なる低血圧ではなく、全身の重要臓器および末梢組織における有効循環血液量の低下と、それに伴う細胞レベルの酸素需給バランスの破綻である。",
                        paragraphs: [
                            "大量出血や脱水などで心臓に戻る血液（前負荷）が減ると、まず1回拍出量が落ちる。この瞬間、頸動脈洞や大動脈弓の圧受容器が危険を察知し、即座に交感神経を強く作動させる。",
                            "体は命に直結する脳と心臓へ血液を優先配分するため、皮膚や消化管、腎臓の血管を強く収縮させるとともに心拍数を上げる。その結果、初期の代償期には血圧の数値自体は正常範囲に保たれることがある。しかし皮膚は冷たく湿り（冷汗）、脈は速く触れにくくなり（頻脈）、尿量が減り始める。すなわち「血圧が下がってから動く」のでは手遅れであり、代償サインの段階で異常を捉えることが看護観察の核心となる。"
                        ],
                        callouts: [
                            JapaneseTextbookCallout(
                                style: .keyPoint,
                                title: "組織低灌流の初期サイン",
                                body: "血圧低下の前に「頻脈・末梢冷感・ツルゴール低下・尿量減少・不穏」が現れるのは、生体が血圧を維持しようと末梢を切り捨てている代償反応の証拠である。"
                            ),
                            JapaneseTextbookCallout(
                                style: .boundaryRule,
                                title: "敗血症性ショック（Warm Shock）の逆転境界",
                                body: "出血性ショックとは異なり、敗血症性ショックの初期では炎症性サイトカインにより末梢血管が異常に拡張するため、初期段階では手足が温かく紅潮して見える（Warm Shock）点に注意が必要である。"
                            )
                        ],
                        keywords: ["ショック", "圧受容器反射", "代償反応", "有効循環血液量", "Warm Shock"]
                    ),
                    JapaneseTextbookSection(
                        sectionNumber: "1.2",
                        heading: "左心不全と右心不全のうっ血方向（上流へ水が溢れる原理）",
                        paragraphs: [
                            "心臓を「直列につながった2台のポンプ」と捉えると、右心不全と左心不全の症状は暗記せずとも上流への渋滞として導き出せる。全身から帰ってきた血液を肺へ送り出すのが右心室であり、肺から酸素を受け取った血液を全身へ押し出すのが左心室である。",
                            "したがって左心室が弱れば、そのすぐ上流である肺の毛細血管に血液が渋滞し（肺うっ血）、息苦しさ・起座呼吸・ピンク色の泡沫痰が現れる。一方、右心室が弱れば全身の静脈側へ渋滞が波及し、頸静脈の怒張、肝腫大、下腿浮腫が生じる。"
                        ],
                        callouts: [
                            JapaneseTextbookCallout(
                                style: .inquiryQuestion,
                                title: "なぜ左心不全の患者は横になると息苦しくなり、座ると楽になるのか（起座呼吸）？",
                                body: "仰臥位では下肢の血液が重力に逆らわず心臓へ一気に戻り、弱った左心の上流である肺の渋滞（肺うっ血）がさらに悪化するためである。座位をとると血液が下肢へ留まり、肺の負担が軽くなる。"
                            )
                        ],
                        keywords: ["左心不全", "肺うっ血", "起座呼吸", "右心不全", "頸静脈怒張"]
                    )
                ]
            ),
            JapaneseTextbookChapter(
                chapterLabel: "第2章",
                title: "酸塩基平衡と呼吸性・代謝性代償メカニズム",
                learningObjective: "二酸化炭素の換気による即時調節と腎臓による緩徐な重炭酸イオン調節の時間軸の違いを説明する。",
                sections: [
                    JapaneseTextbookSection(
                        sectionNumber: "2.1",
                        heading: "pH 7.35〜7.45 を守る肺と腎臓の二段構え",
                        paragraphs: [
                            "生体の酵素反応はきわめて狭いpH範囲でしか正常に働かない。血中に酸が溜まる代謝性アシドーシス（糖尿病性ケトアシドーシスや腎不全など）に陥ると、呼吸中枢が刺激され、酸のもとである二酸化炭素を急速に吐き出そうとする深い速い呼吸（クスマウル大呼吸）が出現する。",
                            "肺による調節は数分で立ち上がるが、腎臓が重炭酸イオンを再吸収し水素イオンを尿へ捨てる代謝性代償は数時間から数日を要する。この応答速度の差が、急性の呼吸不全と慢性の呼吸不全で血液ガス値（PaCO2とHCO3-）のバランスが大きく異なる理由である。"
                        ],
                        callouts: [
                            JapaneseTextbookCallout(
                                style: .boundaryRule,
                                title: "CO2ナルコーシスにおける高濃度酸素投与の危険境界",
                                body: "慢性閉塞性肺疾患（COPD）などで常に高二酸化炭素血症が続いている患者では、CO2への化学受容器が鈍麻し、低酸素刺激だけで呼吸を保っている。そこに高濃度酸素を急激に与えると呼吸ドライブが消失し、重篤な呼吸抑制（CO2ナルコーシス）を招く。"
                            )
                        ],
                        keywords: ["酸塩基平衡", "アシドーシス", "クスマウル呼吸", "CO2ナルコーシス", "重炭酸イオン"]
                    )
                ]
            )
        ]
    )

    static let physicsStatisticsBlueprint = JapaneseTextbookBlueprint(
        id: "textbook-physics-statistics",
        discipline: .physicsStatistics,
        documentTitle: "物理直感・確率統計 構造読解テキスト",
        subtitle: "ベイズ更新の基準率・大数の法則と中心極限定理・保存則の対称性",
        authorCredit: "語るノート編集部 数理直感分科会",
        editionLabel: "直感重視・極限検証版",
        chapters: [
            JapaneseTextbookChapter(
                chapterLabel: "第1章",
                title: "ベイズ推論と基準率錯誤（事前確率の重み）",
                learningObjective: "検査精度99%でも希少疾患の陽性適中率が低くなる構造を、面積比（自然頻度）で直感的に導き出す。",
                sections: [
                    JapaneseTextbookSection(
                        sectionNumber: "1.1",
                        heading: "条件付き確率の非対称性と自然頻度による可視化",
                        primarySourceQuote: "定理1.1（ベイズの定理）：事象 B が観測された下での仮説 A の事後確率 P(A|B) は、事前確率 P(A) と尤度 P(B|A) の積を周辺尤度 P(B) で正規化した値に等しい。",
                        paragraphs: [
                            "「病気である人を見抜く確率99%、健康な人を誤って陽性と判定する確率（偽陽性率）1%」の優秀な検査を考える。しかし対象となる病気の発症率が1,000人に1人（0.1%）と非常に稀な場合、陽性と出た人が本当に病気である確率は99%ではなく約9%にすぎない。",
                            "直感と反する理由は、人数母数の圧倒的な偏りにある。10,000人を検査すると、真の患者10人のうち約10人が陽性になる一方、残りの9,990人の健康者の1%、すなわち約100人も偽陽性として陽性グループへ紛れ込む。陽性者110人の中で真の患者は10人に過ぎないため、確率は10/110≒9.1%へ急落する。"
                        ],
                        callouts: [
                            JapaneseTextbookCallout(
                                style: .keyPoint,
                                title: "条件付き確率の逆転を混同しない（検察官の誤謬）",
                                body: "「病気のときに陽性になる確率 P(陽性|病気)」と「陽性だったときに病気である確率 P(病気|陽性)」は分母が全く異なる。事前確率（基準率）を無視して両者を同一視することが多くの判断ミスを生む。"
                            ),
                            JapaneseTextbookCallout(
                                style: .boundaryRule,
                                title: "事前確率が極端に0または1に張り付く境界",
                                body: "事前確率が0（絶対に起こらない）と置かれた仮説は、どれほど強力な証拠データ（尤度）を掛けても事後確率が0のまま動かない（クロムウェルの法則）。実務の推論では極端な0・1断定を避ける必要がある。"
                            )
                        ],
                        keywords: ["ベイズ更新", "基準率錯誤", "事前確率", "偽陽性", "陽性適中率"]
                    ),
                    JapaneseTextbookSection(
                        sectionNumber: "1.2",
                        heading: "中心極限定理と大数の法則の違い（収束対象と揺らぎの幅）",
                        paragraphs: [
                            "サイコロを振る回数 n を増やすと標本平均が真の期待値3.5へ近づくのが「大数の法則」である。しかし、1回ごとの結果のばらつきそのものが消えるわけではない。また、平均値が3.5に集まるだけでなく、「何回か繰り返した平均値のズレ方」自体が、元のサイコロの一様分布とは無関係に釣鐘型の正規分布へ近づいていくのが「中心極限定理」である。",
                            "標本数 n が増えるとき、標本平均の標準偏差（標準誤差）は √n に反比例して縮む。ゆえに誤差を半分にしたければ、データ数を2倍ではなく4倍集めなければならない。"
                        ],
                        callouts: [
                            JapaneseTextbookCallout(
                                style: .boundaryRule,
                                title: "中心極限定理が崩れる裾の重い分布（コーシー分布）",
                                body: "平均や分散が有限値として定まらないほど極端な外れ値が頻出する裾の重い分布（コーシー分布や一部の冪乗則現象）では、どれだけ標本を増やしても平均値が1点に収束せず正規分布にも近づかない。"
                            )
                        ],
                        keywords: ["中心極限定理", "大数の法則", "標準誤差", "正規分布", "裾の重い分布"]
                    )
                ]
            ),
            JapaneseTextbookChapter(
                chapterLabel: "第2章",
                title: "運動量保存とエネルギー保存が切り分ける衝突現象",
                learningObjective: "弾性衝突と非弾性衝突で「一方が保存され、他方が熱へ逃げる」条件の差を説明する。",
                sections: [
                    JapaneseTextbookSection(
                        sectionNumber: "2.1",
                        heading: "内力と外力の区別による保存則の適用境界",
                        paragraphs: [
                            "氷上で2人のスケーターが互いに押し合って離れるとき、お互いに及ぼす力は作用・反作用の法則によって常に大きさが等しく向きが逆になるため、2人全体の運動量の和は変化しない。ここで筋肉の化学エネルギーが運動エネルギーへ変わっているため、運動エネルギーは保存されないが、運動量は厳密に保存される。",
                            "逆に壁にボールをぶつけて跳ね返る場面では、壁（地球）から巨大な外力積を受けるため、ボール単体の運動量は保存されない。保存則を使う前に「系に外からの力積が働いていないか」「非保存力（摩擦や変形熱）が仕事をしていないか」の境界を最初に切り分けることが物理思考の要諦である。"
                        ],
                        callouts: [
                            JapaneseTextbookCallout(
                                style: .inquiryQuestion,
                                title: "粘土の塊同士がぶつかって合体したとき、消えた運動エネルギーはどこへ行ったのか？",
                                body: "消滅したのではなく、粘土を変形させる仕事や分子の熱運動・衝突音へと姿を変えた。外力がない限り運動量ベクトル和は合体前後で完全に一致する。"
                            )
                        ],
                        keywords: ["運動量保存則", "力学的エネルギー", "作用反作用", "非弾性衝突", "外力"]
                    )
                ]
            )
        ]
    )

    static let classicalJapaneseHistoryBlueprint = JapaneseTextbookBlueprint(
        id: "textbook-classical-japanese-history",
        discipline: .classicalJapaneseHistory,
        documentTitle: "古文・日本史 制度変容と因果構造読解",
        subtitle: "荘園公領制から御恩と奉公へ・兵農分離と幕藩体制・敬語と助動詞の視点",
        authorCredit: "語るノート編集部 歴史言語探究会",
        editionLabel: "史料因果・文脈解釈統合版",
        chapters: [
            JapaneseTextbookChapter(
                chapterLabel: "第1章",
                title: "墾田永年私財法から荘園公領制・武士の台頭への因果鎖",
                learningObjective: "単なる土地制度の暗記を超え、「租税回避と現地治安維持」がどのように中央貴族と地方武士を結びつけたかを構造化する。",
                sections: [
                    JapaneseTextbookSection(
                        sectionNumber: "1.1",
                        heading: "班田収授の行き詰まりと寄進地系荘園の成立論理",
                        primarySourceQuote: "史料要旨1.1：口分田の不足と重税による農民の浮浪・逃亡が相次ぐ中、743年の墾田永年私財法は開墾地の永代私有を認めることで耕地拡大を図ったが、結果として公地公民制の根幹を揺るがす契機となった。",
                        paragraphs: [
                            "律令国家の財政基盤は戸籍に基づく人頭課税と班田収授であった。しかし人口増加による口分田不足と労役負担の重さから農民が逃げ出し、国司による徴税が困難となった。そこで政府は自ら土地を開墾した者に永代私有を許す墾田永年私財法へ舵を切る。",
                            "その後、地方の有力農民（開発領主）は国司の厳しい取り立てを免れるため、都の有力貴族や大寺社（本家・領家）へ形式上土地を寄進して「不輸・不入の権」を得て、自らは現地の荘官として実質支配を続けた。ここに中央の権威と現地の武力・管理力が縦に結びつく荘園公領制が完成する。"
                        ],
                        callouts: [
                            JapaneseTextbookCallout(
                                style: .keyPoint,
                                title: "武士はなぜ「頼朝」を必要としたのか",
                                body: "現地で実力をつけた武士団にとって最大の不安は、領地境界の争いや都の政変で自分の所領権を保証してくれる存在がいない点にあった。鎌倉殿による「本領安堵」と「新恩給与」こそ、武士が求める法的な後ろ盾だったのである。"
                            )
                        ],
                        keywords: ["墾田永年私財法", "寄進地系荘園", "不輸不入", "開発領主", "御恩と奉公"]
                    ),
                    JapaneseTextbookSection(
                        sectionNumber: "1.2",
                        heading: "太閤検地・刀狩と「兵農分離」が江戸の長期安定を生んだ構造",
                        paragraphs: [
                            "中世の荘園では一つの土地に領家・地頭・名主など何重もの権利（職の体系）が重なり、紛争と下剋上の温床となっていた。豊臣秀吉による太閤検地は「一地一作人」の原則を打ち立て、中間搾取層を整理して耕作者と年貢負担者を直接結びつけた。",
                            "さらに刀狩によって農民から武器を取り上げ、武士を城下町へ集住させた（兵農分離）。武士は土地から切り離されたことで領地基盤の独立反乱を起こしにくくなり、農民は身分固定の代償として耕作権と平和を得るという幕藩体制の安定構造が確立した。"
                        ],
                        callouts: [
                            JapaneseTextbookCallout(
                                style: .boundaryRule,
                                title: "商品経済の浸透による石高制の綻び（境界崩壊）",
                                body: "幕藩体制は米の収穫量（石高）を基準に設計されたため、江戸中期以降に綿・菜種などの商品作物と貨幣経済が拡大すると、固定的な米年貢に頼る武士階級が財政窮乏に陥り、体制そのものが内側から揺らぎ始めた。"
                            )
                        ],
                        keywords: ["太閤検地", "一地一作人", "兵農分離", "石高制", "幕藩体制"]
                    )
                ]
            ),
            JapaneseTextbookChapter(
                chapterLabel: "第2章",
                title: "古文における敬語の方向と「をば／に／が」による主語転換の読解",
                learningObjective: "主語が省略されやすい古文で、尊敬・謙譲・丁寧の3軸と接続助詞から誰の行動かを精密に特定する方法を理解する。",
                sections: [
                    JapaneseTextbookSection(
                        sectionNumber: "2.1",
                        heading: "尊敬語（動作主への敬意）と謙譲語（受け手への敬意）の交差点",
                        paragraphs: [
                            "古文では主語が頻繁に省略されるが、それは文脈が曖昧なのではなく、敬語の種類と接続助詞が人間関係の位置座標を常に示しているからである。「給ふ（四段）」のような尊敬語が付けば動作主が身分の高い人物であり、「聞こゆ」「奉る」のような謙譲語が付けば、動作の受け手が敬うべき人物であると一意に絞り込める。",
                            "また「〜をば」「〜て」「〜ば」といった接続の仕組みを見れば、前後の文で主語が維持されるのか反転するのかを見抜くことができる。単なる単語暗記ではなく、誰から誰への視線と敬意の矢印かを追うことが古文読解の本質である。"
                        ],
                        callouts: [
                            JapaneseTextbookCallout(
                                style: .inquiryQuestion,
                                title: "会話文中の「給ふ（下二段）」は誰に対する敬意か？",
                                body: "下二段活用の「給ふ（たまふ）」は謙譲語ではなく、話し手が聞き手に対して自己の動作をへりくだって述べる丁寧語的ニュアンス（謙譲語II）であり、「見る・聞く・思ふ」などの限られた動詞の下にのみ接続する点が四段活用との決定的な見分け目である。"
                            )
                        ],
                        keywords: ["尊敬語", "謙譲語", "主語特定", "接続助詞", "下二段給ふ"]
                    )
                ]
            )
        ]
    )
}
