import Foundation

/// 【职责说明】：描述特定学科的典型认知失误模式、因果链期望骨架、边界陷阱及苏格拉底教学引导策略素材。
/// 【设计模式】：策略配置画像 (Diagnostic Profile Strategy)。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)，使六大专业领域拥有高度贴合日本考纲与实务的诊断语义。
public struct DisciplineDiagnosticProfile: Sendable, Hashable {

    /// 【职责说明】：描述特定学科内代表性的因果推导步骤模板，供无专属检查点概念的 S2/S3 因果完整性检查参照。
    /// 【设计模式】：值对象模板。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public struct CanonicalCausalStep: Sendable, Hashable {
        public let stepTitle: String
        public let guidancePrompt: String
        public let signalKeywords: [String]

        /// 构建单条学科标准因果步骤模板。
        ///
        /// 【业务意图】：定义该步骤的日语标题、引导提示词及预期语义信号关键词集合。
        /// 【边界条件】：`signalKeywords` 为空时不触发匹配扣分。
        /// 【副作用说明】：纯构造器无副作用。
        public init(stepTitle: String, guidancePrompt: String, signalKeywords: [String]) {
            self.stepTitle = stepTitle
            self.guidancePrompt = guidancePrompt
            self.signalKeywords = signalKeywords
        }
    }

    /// 【职责说明】：描述特定学科常见的术语逃避、因果跳步或绝对断言陷阱警戒模式。
    /// 【设计模式】：规则陷阱描述值对象。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public struct DisciplineTrapPattern: Sendable, Hashable {
        public let trapName: String
        public let triggerKeywords: [String]
        public let warningMessage: String
        public let repairPrompt: String

        /// 构建单条学科典型认知陷阱警戒规则。
        ///
        /// 【业务意图】：在三眼扫描命中常见空洞口号或绝对断定词时，提供直击痛点的日语告警与修正引导。
        /// 【边界条件】：`triggerKeywords` 命中任一关键词即触发警告提示。
        /// 【副作用说明】：纯构造器无副作用。
        public init(trapName: String, triggerKeywords: [String], warningMessage: String, repairPrompt: String) {
            self.trapName = trapName
            self.triggerKeywords = triggerKeywords
            self.warningMessage = warningMessage
            self.repairPrompt = repairPrompt
        }
    }

    /// 【职责说明】：学科专属 T2 二选一辨析模板（供无特定词条命中时按脆弱维度动态实例化苏格拉底选项）。
    /// 【设计模式】：模板值对象 (Prompt Template)。
    /// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)。
    public struct T2ChoiceTemplate: Sendable, Hashable {
        public let gapCategory: GapCategory
        public let questionStem: String
        public let soundOption: String
        public let flawedOption: String
        public let revealExplanation: String
        public let rampQuestion: String

        /// 构建单条学科专属 T2 二选一脚手架模板。
        ///
        /// 【业务意图】：封装题干、正确机理选项、常见误区选项、即时释惑答案与低门槛确认微提问。
        /// 【边界条件】：供上层按 `concept.id` 奇偶性决定 A/B 顺序展示。
        /// 【副作用说明】：纯构造器无副作用。
        public init(
            gapCategory: GapCategory,
            questionStem: String,
            soundOption: String,
            flawedOption: String,
            revealExplanation: String,
            rampQuestion: String
        ) {
            self.gapCategory = gapCategory
            self.questionStem = questionStem
            self.soundOption = soundOption
            self.flawedOption = flawedOption
            self.revealExplanation = revealExplanation
            self.rampQuestion = rampQuestion
        }
    }

    public let discipline: StudyDiscipline
    public let canonicalSteps: [CanonicalCausalStep]
    public let mechanismActionVerbs: [String]
    public let boundaryConditionHints: [String]
    public let jargonTraps: [DisciplineTrapPattern]
    public let causalLeapTraps: [DisciplineTrapPattern]
    public let boundaryTraps: [DisciplineTrapPattern]
    public let fallbackEverydayAnalogies: [String]
    public let t2Templates: [T2ChoiceTemplate]
    public let t3ReductioTemplates: [String]

    /// 构建完整学科诊断画像配置。
    ///
    /// 【业务意图】：聚合该学科的标准因果步骤、机制动作动词、边界提示、三大陷阱表与 T2/T3 苏格拉底模板。
    /// 【边界条件】：所有集合均为不可变只读数组，保证多线程安全访问。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        discipline: StudyDiscipline,
        canonicalSteps: [CanonicalCausalStep],
        mechanismActionVerbs: [String],
        boundaryConditionHints: [String],
        jargonTraps: [DisciplineTrapPattern],
        causalLeapTraps: [DisciplineTrapPattern],
        boundaryTraps: [DisciplineTrapPattern],
        fallbackEverydayAnalogies: [String],
        t2Templates: [T2ChoiceTemplate],
        t3ReductioTemplates: [String]
    ) {
        self.discipline = discipline
        self.canonicalSteps = canonicalSteps
        self.mechanismActionVerbs = mechanismActionVerbs
        self.boundaryConditionHints = boundaryConditionHints
        self.jargonTraps = jargonTraps
        self.causalLeapTraps = causalLeapTraps
        self.boundaryTraps = boundaryTraps
        self.fallbackEverydayAnalogies = fallbackEverydayAnalogies
        self.t2Templates = t2Templates
        self.t3ReductioTemplates = t3ReductioTemplates
    }

    /// 根据学科返回对应的内置深度诊断画像。
    ///
    /// 【业务意图】：为三眼照妖镜和苏格拉底教练提供与日本六大学科高度匹配的诊断参照系。
    /// 【边界条件】：覆盖全部 `StudyDiscipline.allCases`，无遗漏分支。
    /// 【副作用说明】：纯查找无副作用。
    public static func profile(for discipline: StudyDiscipline) -> DisciplineDiagnosticProfile {
        switch discipline {
        case .appliedIT: return appliedITProfile
        case .civilAdminLaw: return civilAdminLawProfile
        case .accountingFinance: return accountingFinanceProfile
        case .nursingPathology: return nursingPathologyProfile
        case .physicsStatistics: return physicsStatisticsProfile
        case .classicalJapaneseHistory: return classicalHistoryProfile
        }
    }

    // MARK: - 1. 応用情報・IT設計

    private static let appliedITProfile = DisciplineDiagnosticProfile(
        discipline: .appliedIT,
        canonicalSteps: [
            CanonicalCausalStep(
                stepTitle: "解きたい事故・制約の特定",
                guidancePrompt: "この技術がなかったら「データ破損・渋滞・乗っ取り」の何が起きて困るのかを起点に置きます。",
                signalKeywords: ["防ぐ", "困る", "壊れ", "遅く", "守る", "狙わ", "同時", "ぶつか"]
            ),
            CanonicalCausalStep(
                stepTitle: "データと制御の通り道（動き）",
                guidancePrompt: "入力がどこを通り、何を検査・ロック・変換して処理されるのかを順番に辿ります。",
                signalKeywords: ["順番", "受け取り", "確認", "鍵", "分け", "控え", "暗号", "書き換え"]
            ),
            CanonicalCausalStep(
                stepTitle: "性能・安全性・運用コストとの背反",
                guidancePrompt: "安全や正しさを取る代わりに、何が遅くなったり重くなったりするかを語ります。",
                signalKeywords: ["待ち時間", "遅く", "負担", "コスト", "トレードオフ", "詰ま", "溢れ"]
            )
        ],
        mechanismActionVerbs: ["防ぐ", "防げる", "待つ", "待たせる", "書き換える", "検証する", "切り離す", "振り分ける", "巻き戻す", "詰まる", "溢れる", "守る"],
        boundaryConditionHints: [
            "アクセスが1万倍に急増したときのボトルネック・ロック競合",
            "通信回線が途切れた・相手が壊れたときの整合性やタイムアウト",
            "鍵や認証機関そのものが漏洩・停止したときの限界"
        ],
        jargonTraps: [
            DisciplineTrapPattern(
                trapName: "略語・カタカナ語のスローガン並べ",
                triggerKeywords: ["最適化", "担保", "可用性", "スケーラブル", "セキュリティ対策"],
                warningMessage: "「可用性を担保する」「最適化を行う」といったITの万能語が説明を曖昧にしています。",
                repairPrompt: "「壊れたときに予備へどう切り替わって何秒で戻るか」という具体的な動きに言い換えましょう。"
            )
        ],
        causalLeapTraps: [
            DisciplineTrapPattern(
                trapName: "仕組み抜きの「安全・高速になる」断言",
                triggerKeywords: ["安全になる", "高速化する", "防げる", "矛盾しない"],
                warningMessage: "「なぜそれで防げるのか・速くなるのか」の中間メカニズム（確認手順や退避の仕組み）が省略されています。",
                repairPrompt: "攻撃者や同時アクセスが来た瞬間に「どこで誰が止めるのか」を1文足してみてください。"
            )
        ],
        boundaryTraps: [
            DisciplineTrapPattern(
                trapName: "正常時前提のみ・障害や負荷急増の欠落",
                triggerKeywords: ["常に", "必ず", "絶対", "確実に"],
                warningMessage: "ネットワーク遅延・同時アクセス集中・一部故障が起きた極端な状況の考察が抜けています。",
                repairPrompt: "「ただし回線が切れたとき／アクセスが集中したときは…」という限界条件を1つ付け加えましょう。"
            )
        ],
        fallbackEverydayAnalogies: [
            "銀行の窓口で2人が同じ口座から同時に引き落とすときの順番待ち伝票",
            "交差点の信号機と渋滞時の交通整理員",
            "宅配便の受け取りサインと、届かないときの再配達メモ"
        ],
        t2Templates: [
            T2ChoiceTemplate(
                gapCategory: .causalLeap,
                questionStem: "このITの仕組みが問題を防ぐ「一番の急所」として、より本質に近いのはどちらですか？",
                soundOption: "A: 衝突や改ざんが起きる手前に「確認・隔離・記録」の関所を挟み、被害が確定する前に止めるから",
                flawedOption: "B: 最新の高性能な機械や暗号名を導入すれば、どんな設計でも自動的に安全かつ高速になるから",
                revealExplanation: "IT設計の核心は名前ではなく「どの関所で何を検査し、失敗時にどう元へ戻すか」のメカニズムにあります。安全性を強めるほど待ち時間や手間が増えるため、どこで折り合いを付けるかが設計の腕前です。",
                rampQuestion: "いまお答えいただいた「手前の関所」は、あなたのテーマでは具体的に何を確認して何を止めていますか？"
            ),
            T2ChoiceTemplate(
                gapCategory: .boundaryFragility,
                questionStem: "この仕組みが「うまく働かなくなる限界」を1つ挙げるとしたら、どちらが現実的ですか？",
                soundOption: "A: 通信途絶・極端なアクセス集中・鍵管理のミスなど、前提となる資源や接続が飽和・破綻したとき",
                flawedOption: "B: ルール通りにプログラムを一度動かせば、負荷が100倍になっても例外は一切起きない",
                revealExplanation: "どんな優秀な仕組みにも「計算量の壁」「ロック待ちの渋滞」「単一障害点」という限界があります。限界条件を知ってこそ代替策（フェイルセーフや緩和）を語れます。",
                rampQuestion: "その限界に達しそうなとき、システム全体が共倒れしないよう何を手放す・制限する必要がありますか？"
            )
        ],
        t3ReductioTemplates: [
            "もし本当に「常に安全で待ち時間ゼロ」だとしたら、なぜ世界中の大企業のシステムでも年に数回は障害や二重引き落としのトラブルが起きてしまうのでしょうか？どこに無理がかかりますか？",
            "もし「どんな状況でもこの方式一択が最強」なら、なぜ現場ではあえて別の遅い方式や単純な仕組みと使い分けているのでしょうか？この方式が裏目に出る場面を考えてみましょう。"
        ]
    )

    // MARK: - 2. 民法・行政法記述

    private static let civilAdminLawProfile = DisciplineDiagnosticProfile(
        discipline: .civilAdminLaw,
        canonicalSteps: [
            CanonicalCausalStep(
                stepTitle: "対立する当事者と守りたい利益の確定",
                guidancePrompt: "「誰が損をしていて、誰の信用や生活を守りたいのか」の利害構図を最初に置きます。",
                signalKeywords: ["買主", "売主", "第三者", "被害者", "相手", "国民", "役所", "本人", "守る", "損"]
            ),
            CanonicalCausalStep(
                stepTitle: "成立要件・落ち度の切り分け",
                guidancePrompt: "「知っていたか（悪意）」「不注意があったか（過失）」「外形を作ったか」の要件を繋ぎます。",
                signalKeywords: ["要件", "条件", "落ち度", "知ら", "知って", "不注意", "期限", "手続き", "根拠"]
            ),
            CanonicalCausalStep(
                stepTitle: "法的効果と例外の歯止め",
                guidancePrompt: "結果として「何が請求でき・取り消せるか」と「例外的に負ける・覆る境界」を結びます。",
                signalKeywords: ["請求", "取り消", "無効", "勝つ", "負ける", "例外", "ただし", "対抗"]
            )
        ],
        mechanismActionVerbs: ["守る", "取り消せる", "主張できる", "請求できる", "認める", "許さない", "引き継ぐ", "補う", "バランスを取る", "覆る"],
        boundaryConditionHints: [
            "善意・無過失の第三者が登場したときの取引安全との天秤",
            "本人側の重大な落ち度（重過失）や背信的悪意がある例外",
            "出訴期間経過や回復不能による権利行使の打ち切りライン"
        ],
        jargonTraps: [
            DisciplineTrapPattern(
                trapName: "「対抗できない」「無効である」の丸投げ記載",
                triggerKeywords: ["対抗できない", "無効", "公定力", "処分性"],
                warningMessage: "法律結論の専門語だけを並べると、「誰と誰のケンカで、結局どちらの言い分が通るのか」が伝わりません。",
                repairPrompt: "「自分の権利を第三者に堂々と主張できない」「最初からなかったことになる」と平易に言い換えてみましょう。"
            )
        ],
        causalLeapTraps: [
            DisciplineTrapPattern(
                trapName: "「可哀想だから勝つ」型の道徳短絡・要件飛ばし",
                triggerKeywords: ["かわいそう", "当然", "許されない", "不公平だから"],
                warningMessage: "単なる道徳感情や結論だけで、なぜ法律が「AよりBの信頼を優先する」と決めたかの天秤理由が飛んでいます。",
                repairPrompt: "「どちらに落ち度があり、どちらを守らないと世の中の取引や行政が止まるか」の比較理由を1文入れましょう。"
            )
        ],
        boundaryTraps: [
            DisciplineTrapPattern(
                trapName: "「原則こうなる」で終わり例外条件の欠落",
                triggerKeywords: ["原則として", "すべて", "いつでも", "誰でも"],
                warningMessage: "民法・行政法記述の最大の失点源は「ただし〜という例外要件のときは逆転する」の落とし穴です。",
                repairPrompt: "「ただし相手が事情を知っていた場合／期限を過ぎた場合は…」という逆転条件を書き添えましょう。"
            )
        ],
        fallbackEverydayAnalogies: [
            "フリーマーケットで買った自転車を巡る「元の持ち主」と「何も知らず買った客」の権利の天秤",
            "市役所の窓口で営業許可を断られたときの不服申立てルート",
            "約束の期限までに修理してもらえないときの代金値引き交渉"
        ],
        t2Templates: [
            T2ChoiceTemplate(
                gapCategory: .causalLeap,
                questionStem: "法律がAとBのどちらを勝たせるかを決めるとき、判断の決定打になっている構造はどちらですか？",
                soundOption: "A: 「嘘や外観を作った落ち度は誰にあるか」と「取引や社会全体の安心を損なわないか」という2つの利益の天秤",
                flawedOption: "B: 法律の条文の順番どおりに先に出てきた人や、声の大きい被害者を感情的に無条件で保護する仕組み",
                revealExplanation: "法律は常に「真実の権利者の保護（静的保護）」と「知らずに取引へ入った人の安心（動的保護・取引安全）」の綱引きです。どちらに落ち度（帰責性）があるかで天秤が傾きます。",
                rampQuestion: "いま説明している場面では、「守られるべき信頼」と「責任を負うべき落ち度」はそれぞれ誰にありますか？"
            ),
            T2ChoiceTemplate(
                gapCategory: .boundaryFragility,
                questionStem: "原則どおりの結論が「ひっくり返る」典型的な境界条件として適切なのはどちらですか？",
                soundOption: "A: 保護されるはずの第三者が実は事情を知っていた（悪意）・確認を怠った（過失）、または請求期限を過ぎたとき",
                flawedOption: "B: 原則として正しい主張であれば、どれほど特殊な事情や悪だくみがあっても例外は一切認められない",
                revealExplanation: "記述式では「原則の結論」だけで半分、「要件が欠けたり悪意・期限超過がある例外でどう逆転するか」で残りの配点が決まります。",
                rampQuestion: "もし相手が「実は裏事情を知っていた（または期限が切れていた）」としたら、結論はどう変わりますか？"
            )
        ],
        t3ReductioTemplates: [
            "もし「本人が望んでいなかった約束は100%例外なくいつでも無効にできる」としたら、世の中のスーパーや不動産の買主は怖くて誰も買い物できなくなりませんか？どこで取引の安心を守る線を引きますか？",
            "もし「役所が少しでもルールミスをしたら市民はいつでも無視して逆らってよい」としたら、税金も道路規制も誰1人従わなくなってしまいませんか？なぜ一定の手続きや期限という歯止めが必要なのでしょう？"
        ]
    )

    // MARK: - 3. 簿記・財務会計

    private static let accountingFinanceProfile = DisciplineDiagnosticProfile(
        discipline: .accountingFinance,
        canonicalSteps: [
            CanonicalCausalStep(
                stepTitle: "現金のタイミング vs 経済実態のズレ",
                guidancePrompt: "「お金が出入りした日」と「商品・サービスが実際に動いた日」のどこにズレがあるかを特定します。",
                signalKeywords: ["現金", "キャッシュ", "実際", "時期", "ズレ", "先払い", "後払い", "ツケ"]
            ),
            CanonicalCausalStep(
                stepTitle: "財務3表（PL・BS・CF）への連動波及",
                guidancePrompt: "利益（儲け）が増減するとき、資産・負債と手元の現金が同時にどう動くかを1本で繋ぎます。",
                signalKeywords: ["利益", "費用", "資産", "負債", "残高", "減る", "増える", "差し引く"]
            ),
            CanonicalCausalStep(
                stepTitle: "見かけの数値操作を防ぐ保守・限界視点",
                guidancePrompt: "なぜこのルールがないと「利益の水増し」や「黒字倒産」が起きてしまうのかを説明します。",
                signalKeywords: ["水増し", "先送り", "黒字倒産", "保守", "回収", "見込み", "価値"]
            )
        ],
        mechanismActionVerbs: ["小分けにする", "差し引く", "足し戻す", "先送り", "前倒し", "枯渇する", "一致する", "切り下げる", "回収する", "目減りする"],
        boundaryConditionHints: [
            "利益が出ていても現金が尽きる運転資本増加・黒字倒産パターン",
            "将来の稼ぐ力が消えて帳簿価値を強制切り下げする減損・回収可能性限界",
            "インフレ局面かデフレ局面かによる在庫・償却数値の見え方の違い"
        ],
        jargonTraps: [
            DisciplineTrapPattern(
                trapName: "「借方・貸方に仕訳する」だけの手順説明",
                triggerKeywords: ["借方", "貸方", "計上する", "繰延", "償却する"],
                warningMessage: "「借方に計上する」と手順を唱えるだけでは、なぜそれが利益や現金・財産の状態を正しく映すのかが伝わりません。",
                repairPrompt: "「なぜ今年の経費から外して将来のために預けておくのか」を家計簿の言葉に翻訳しましょう。"
            )
        ],
        causalLeapTraps: [
            DisciplineTrapPattern(
                trapName: "利益と現金（キャッシュ）の混同",
                triggerKeywords: ["儲かったから現金が増える", "赤字だから現金がない", "利益＝お金"],
                warningMessage: "「利益が増える＝そのまま現金が増える」と直結させる飛躍があります。ツケ（売掛金）・在庫・減価償却によるズレの視点が不可欠です。",
                repairPrompt: "「現金はもう減っている（またはまだ入っていない）のに、なぜ帳簿上の利益だけこう動くのか」を1文補いましょう。"
            )
        ],
        boundaryTraps: [
            DisciplineTrapPattern(
                trapName: "前提条件（回復可能性・関連範囲）の欠落",
                triggerKeywords: ["毎年同じ", "必ず回収", "ずっと一定", "利益になる"],
                warningMessage: "市場価格の下落や赤字定着で前提が崩れたとき、会計ルールがいつ「強制損切り（減損・低価法）」へ切り替わるかが抜けています。",
                repairPrompt: "「もし売れ残って値崩れしたり、将来の稼ぎが見込めなくなったりしたらどう処理が変わるか」を足しましょう。"
            )
        ],
        fallbackEverydayAnalogies: [
            "100万円のトラックを6年使うから毎年少しずつ家計簿の経費に小分けする仕組み",
            "「今月ツケで売れて儲かった」と喜んでいたら、今日の仕入れ代金の現金が足りなくなるラーメン屋",
            "1万円で買った洋服が流行遅れで3,000円に値下げしたときの正直な棚卸し評価"
        ],
        t2Templates: [
            T2ChoiceTemplate(
                gapCategory: .causalLeap,
                questionStem: "会計ルールがこの特別な処理を求める「一番の目的」はどちらでしょうか？",
                soundOption: "A: 現金を払った日だけの偏りや都合の良い先送りを防ぎ、その期間の本来の稼ぎと財産の実力を正直に測るため",
                flawedOption: "B: 税務署への書類を難しくして、毎年できるだけ利益の数字を大きく見せて安心させるため",
                revealExplanation: "会計の本質は「現金の出入りのタイミング」に騙されず、経済活動の実態（発生・対応）と将来の回収不能リスクを正直に財務諸表へ映し出すことです。",
                rampQuestion: "もしこの調整をサボって「現金が入った日・払った日だけ」で計算すると、今年の成績表はどう歪んでしまいますか？"
            ),
            T2ChoiceTemplate(
                gapCategory: .boundaryFragility,
                questionStem: "この会計処理や財務指標が「当てにならなくなる・逆転する」落とし穴はどちらですか？",
                soundOption: "A: 不良在庫や回収不能の売掛金が増えたときや、前提となる事業規模・回収見込みが崩れたとき",
                flawedOption: "B: 複式簿記の左右の合計さえ一致していれば、資産の中身や現金の流れがどうであっても経営は安全",
                revealExplanation: "左右の合計一致は計算ミスの有無しか教えてくれません。資産が本当に現金化できるか（減損・流動性）とキャッシュの回転こそが生命線です。",
                rampQuestion: "いま語っている仕組みで「帳簿上は順調に見えるのに、実は現場が危ない」状態を見抜くならどこをチェックしますか？"
            )
        ],
        t3ReductioTemplates: [
            "もし「買った年の決算で3億円の工場代を一括で経費にする（減価償却なし）」としたら、工場を建てた年だけ大赤字で、実際に工場が稼ぐ2年目〜10年目は機械コストゼロの爆益に見えておかしくなりませんか？",
            "もし「損益計算書の利益さえ黒字なら絶対に会社は潰れない」としたら、なぜ毎年黒字のまま資金ショートして倒産する会社が絶えないのでしょうか？どこにズレがありますか？"
        ]
    )

    // MARK: - 4. 看護・病態生理

    private static let nursingPathologyProfile = DisciplineDiagnosticProfile(
        discipline: .nursingPathology,
        canonicalSteps: [
            CanonicalCausalStep(
                stepTitle: "一次異常（引き金）の特定",
                guidancePrompt: "体の中で「最初に何が詰まった・漏れた・足りなくなった・暴走した」のかを1つ決めます。",
                signalKeywords: ["詰ま", "足り", "漏れ", "傷つ", "感染", "下が", "上が", "出すぎ", "欠乏"]
            ),
            CanonicalCausalStep(
                stepTitle: "体の代償反応と中間チェーン",
                guidancePrompt: "一次異常をカバーしようとして神経・ホルモン・心臓や肺がどう反応するかを繋ぎます。",
                signalKeywords: ["補う", "カバー", "縮め", "速め", "溜め", "押し", "流れ", "酸素", "届か"]
            ),
            CanonicalCausalStep(
                stepTitle: "臨床サインと破綻（非代償）境界",
                guidancePrompt: "患者に表れる症状の理由と、「ここを超えると一気に急変・禁忌になる」警戒ラインを示します。",
                signalKeywords: ["むくみ", "息苦し", "冷汗", "意識", "破綻", "限界", "急変", "禁止", "禁忌"]
            )
        ],
        mechanismActionVerbs: ["滞る", "押し出す", "引き留める", "届かなくなる", "酸欠になる", "代償する", "縮む", "広がる", "漏れる", "壊死する", "圧迫する"],
        boundaryConditionHints: [
            "代償期（バイタルが保たれている）から非代償期（急変ショック）への転落ライン",
            "良かれと思った処置（過剰酸素・急速Na補正・下肢マッサージ・急激な減圧）が逆効果になる禁忌",
            "高齢者や糖尿病患者などで典型的症状（発熱・胸痛）が隠れる非典型パターン"
        ],
        jargonTraps: [
            DisciplineTrapPattern(
                trapName: "症状や検査値の羅列（患者さんに伝わらないカタカナ・漢字並記）",
                triggerKeywords: ["亢進", "低下", "貯留", "代償不全", "不均等"],
                warningMessage: "「浸透圧低下で貯留が生じる」といった教科書の漢字並びをそのまま使うと、体内で何が起きているか映像が消えます。",
                repairPrompt: "患者さんへ説明するつもりで「血管の中に水を引き留める力が弱って、お肉の隙間へ水が溢れ出している」と言い換えてみましょう。"
            )
        ],
        causalLeapTraps: [
            DisciplineTrapPattern(
                trapName: "「〇〇病だから〇〇症状が出る」の中間機序スキップ",
                triggerKeywords: ["症状が出る", "危険である", "悪化する", "引き起こす"],
                warningMessage: "「元の病気」と「目の前の苦しさ」が直結しており、間の「血圧・血管・酸素・臓器の渋滞リレー」が抜けています。",
                repairPrompt: "「心臓（または肺・腎臓）で何が詰まった結果、その手前と先で何が起きて息が苦しくなるのか」を順を追って繋ぎましょう。"
            )
        ],
        boundaryTraps: [
            DisciplineTrapPattern(
                trapName: "「いつも同じ症状・同じ処置で良い」の禁忌見落とし",
                triggerKeywords: ["必ず上がる", "常に投与", "どんなときも", "まず下げる"],
                warningMessage: "急変の隠れサイン（代償期の正常血圧や無痛性発作）や、良かれと思った看護介入が危険に変わる禁忌境界が抜けています。",
                repairPrompt: "「ただし高齢者や慢性期の人では〇〇のサインが隠れる／〇〇をしすぎると逆効果になる」という境界を1つ書き添えましょう。"
            )
        ],
        fallbackEverydayAnalogies: [
            "水やりホースの途中が詰まってポンプ手前が水浸しになる渋滞",
            "ダムの水位が下がったときに下流の出口を絞って水を確保する自動バルブ",
            "酸素を運ぶ宅配トラックの台数不足や道路渋滞"
        ],
        t2Templates: [
            T2ChoiceTemplate(
                gapCategory: .causalLeap,
                questionStem: "この病態で患者さんに苦しい症状が現れる「真ん中の繋がり」として正しい流れはどちらですか？",
                soundOption: "A: 臓器の働きや通り道が損なわれた結果、手前での渋滞（うっ血）か先での酸素・栄養不足が起き、体が補おうと反応する流れ",
                flawedOption: "B: 病名がつくと体全体がランダムに弱るため、臓器ごとの血流や圧力の流れは症状の出方とは直接関係しない",
                revealExplanation: "病態生理はほとんどが「供給不足（先が枯れる）」か「渋滞・逆流（手前が溢れる）」と、それを必死にカバーしようとする体の代償反応の因果鎖で説明できます。",
                rampQuestion: "いまのテーマでは、体の中の「詰まり・漏れ・不足」のどれが最初に起き、その結果どこが渋滞・酸欠になっていますか？"
            ),
            T2ChoiceTemplate(
                gapCategory: .boundaryFragility,
                questionStem: "看護・医療の現場で「良かれと思ってやると逆に危険になる」警戒境界はどちらですか？",
                soundOption: "A: 代償が切れる直前の見かけの正常値を見逃したり、急激な補正・高濃度投与で体の適応バランスを壊してしまうこと",
                flawedOption: "B: 検査値が基準値から外れていれば、常にできるだけ速く最大の強さで正常値まで押し戻すのが安全",
                revealExplanation: "慢性の低ナトリウム血症の急速補正（ODS）やCO2ナルコーシス、熱中症への解熱薬のように、「急に戻しすぎる・一律に標準処置をする」ことが致命傷になる境界を見極めるのが臨床判断です。",
                rampQuestion: "あなたの概念で「数字だけ見て急いで戻したり、一律のケアをすると危ない」境界条件は何ですか？"
            )
        ],
        t3ReductioTemplates: [
            "もし「血圧さえ正常範囲（110〜120mmHg）にあれば体の中は完全に安全で出血やショックではない」としたら、なぜ脈拍が120に跳ね上がり冷や汗をかいている患者さんが数分後に突然心停止してしまうのでしょうか？",
            "もし「酸素濃度（SpO2）が低い人には誰でも迷わず100%全開の酸素を流し続ければよい」としたら、なぜ長年のCOPD患者さんでは意識を失ってしまう危険が生じるのでしょうか？"
        ]
    )

    // MARK: - 5. 物理・統計直感

    private static let physicsStatisticsProfile = DisciplineDiagnosticProfile(
        discipline: .physicsStatistics,
        canonicalSteps: [
            CanonicalCausalStep(
                stepTitle: "現実の仕組み・仮定の明示",
                guidancePrompt: "何が一定（保存）で、何がバラついたり押し合ったりしている世界なのか前提を置きます。",
                signalKeywords: ["前提", "仮定", "独立", "摩擦", "保存", "バラつき", "偶然", "平均"]
            ),
            CanonicalCausalStep(
                stepTitle: "数式を日本語の「比例・反比例・相殺」に翻訳",
                guidancePrompt: "「Aを2倍にすると何がどう増減して、なぜその形になるか」を言葉で語ります。",
                signalKeywords: ["2倍", "増える", "減る", "打ち消", "集まる", "近づく", "面積", "傾き", "勢い"]
            ),
            CanonicalCausalStep(
                stepTitle: "極限値（0・∞）・外れ値での崩壊チェック",
                guidancePrompt: "「もし回数や人数を極端に増やしたら・ゼロにしたら・異常値が入ったらどう壊れるか」を確認します。",
                signalKeywords: ["極端", "ゼロ", "無限", "外れ値", "偏り", "崩れ", "成り立たない", "交絡"]
            )
        ],
        mechanismActionVerbs: ["打ち消し合う", "釣り合う", "保存される", "近づく", "発散する", "薄まる", "引き戻す", "歪む", "引っ張られる", "増幅する"],
        boundaryConditionHints: [
            "独立性の仮定が壊れる連動・クラスター・フィードバック現象",
            "極端な外れ値やべき乗則（パワーロー）による平均値・正規分布の破綻",
            "摩擦・空気抵抗・非線形領域に入ったときの理想式の限界"
        ],
        jargonTraps: [
            DisciplineTrapPattern(
                trapName: "「公式より求まる」「有意である」の数式逃げ",
                triggerKeywords: ["公式に代入", "定義より", "有意差がある", "相関がある"],
                warningMessage: "「公式で計算できる」「統計的に有意」と書くだけでは、なぜ自然やデータがその振る舞いをするかの直感が消えています。",
                repairPrompt: "数式を使わずに「何が大きくなると何がどう動いて、どういうメカニズムでその結論になるか」を1文で表現しましょう。"
            )
        ],
        causalLeapTraps: [
            DisciplineTrapPattern(
                trapName: "相関と因果の混同・平均への盲信",
                triggerKeywords: ["関係があるから原因", "平均が高いからみんな高い", "確率が上がる"],
                warningMessage: "「数字が一緒に動く＝原因である」または「平均＝普通の姿」と短絡していませんか？背後の黒幕（交絡）やバラつきが必要です。",
                repairPrompt: "「偶然のブレがどう打ち消し合うか（またはなぜ見かけの相関が起きてしまうか）」の仕組みを1ステップ補いましょう。"
            )
        ],
        boundaryTraps: [
            DisciplineTrapPattern(
                trapName: "極限値・非線形・外れ値検証の欠如",
                triggerKeywords: ["常に比例", "どんなデータでも", "必ず正規分布", "直線になる"],
                warningMessage: "理想条件（無摩擦・独立・正規分布・標本十分）が崩れる極端ケースのチェックが見当たりません。",
                repairPrompt: "「もし極端な外れ値（億万長者）が1人混ざったら／摩擦や飽和が起きたらどう成り立たなくなるか」を加えましょう。"
            )
        ],
        fallbackEverydayAnalogies: [
            "クラスのテスト点数に1人だけ1万点の人が混ざったときの平均点の壊れ方",
            "氷の上でスケート靴を履いた2人が押し合う実験",
            "コインを10回投げたときの偏りと1万回投げたときの落ち着き"
        ],
        t2Templates: [
            T2ChoiceTemplate(
                gapCategory: .causalLeap,
                questionStem: "この物理法則・統計原理が成り立つ「本質的なからくり」に一番近いのはどちらですか？",
                soundOption: "A: 要素同士の相殺や対称性（または独立した揺らぎの打ち消し合い）によって、全体のバランスや収束先が自然に決まるから",
                flawedOption: "B: 宇宙やサイコロが「そろそろ平均に戻るべきだ」と過去の履歴を記憶して、次の動きを意識的に調整しているから",
                revealExplanation: "自然法則にも確率にも「記憶して帳尻を合わせる意思」はありません。多数の揺らぎが相殺されたり、エネルギーと勢いのやり取りが均衡したりする統計的・力学的必然から法則が現れます。",
                rampQuestion: "いま説明している法則で、プラスとマイナスが「打ち消し合う」または「保存される」主役は何ですか？"
            ),
            T2ChoiceTemplate(
                gapCategory: .boundaryFragility,
                questionStem: "このモデルや公式を現実へそのまま当てはめて「大失敗する」典型的な極端条件はどちらですか？",
                soundOption: "A: 「独立・無摩擦・正規分布・線形」という理想の前提が崩れ、外れ値や相互作用・非線形効果が支配的になったとき",
                flawedOption: "B: 理論上の綺麗な数式である以上、現実の人数が少なくても極端な偏りがあっても誤差は一切出ない",
                revealExplanation: "物理の公式も統計手法も「理想化した仮定の上の地図」です。仮定が壊れる極限（0や∞、べき乗則、交絡、データ数不足）を知って初めて正しく道具を使い分けられます。",
                rampQuestion: "もし変数の1つを極端にゼロや無限大に近づけたり、1個だけ桁違いの外れ値を混ぜたら、この式や判断はどう壊れますか？"
            )
        ],
        t3ReductioTemplates: [
            "もし「どんなデータも平均値さえ見れば集団の特徴が完璧に分かる」としたら、1部屋に年収400万円の人が9人と年収10億円の人が1人いるグループの『平均年収1億360万円』を見て、この部屋の標準的な暮らしがイメージできますか？",
            "もし「p値が0.05未満になりさえすれば必ず現実世界でも重要で大発見の因果効果がある」としたら、1,000万人調査で見つけた『靴のサイズと読書速度の0.01%差』にも巨額の政策予算を投じるべきになってしまいませんか？"
        ]
    )

    // MARK: - 6. 古文・日本史因果

    private static let classicalHistoryProfile = DisciplineDiagnosticProfile(
        discipline: .classicalJapaneseHistory,
        canonicalSteps: [
            CanonicalCausalStep(
                stepTitle: "当時の制約・困りごとの構造",
                guidancePrompt: "その制度や出来事が起きる直前に、誰がどんな経済的・軍事的・身分的困りごとを抱えていたかを置きます。",
                signalKeywords: ["困り", "足り", "不満", "危機", "借金", "重税", "対立", "身分", "争い"]
            ),
            CanonicalCausalStep(
                stepTitle: "関係者の利害計算と制度・表現の選択",
                guidancePrompt: "「誰が何を得て、誰に負担を押し付けたか」（古文なら「誰から誰への感情・敬意か」）を結びます。",
                signalKeywords: ["得", "見返り", "引き換え", "守る", "取り上げ", "反発", "利用", "敬意", "主語"]
            ),
            CanonicalCausalStep(
                stepTitle: "思わぬ副作用と次の時代への崩壊・変化",
                guidancePrompt: "その対策や仕組みが、数十年後にどんな皮肉な抜け道や反発を生んで次へ移ったかを描きます。",
                signalKeywords: ["裏目", "抜け道", "崩れ", "空洞", "不満が爆発", "例外", "変わっ", "しかし"]
            )
        ],
        mechanismActionVerbs: ["見返りに与える", "押し付ける", "抜け道にする", "反発を招く", "崩れる", "独占する", "取り戻す", "引き立てる", "補う", "変質する"],
        boundaryConditionHints: [
            "法律や命令を出しても現地の事情・抜け道（荘園・徳政担保・株仲間）で貫徹できなかった限界",
            "改革の恩恵を受けた層と逆に没落・反発した層の利害対立",
            "古文文法で同じ形でも直前の活用形や文脈（肯定／否定・自発／受身）で意味が反転する条件"
        ],
        jargonTraps: [
            DisciplineTrapPattern(
                trapName: "年号・出来事名・文法用語の丸暗記スローガン",
                triggerKeywords: ["成立した", "発布された", "衰退した", "係り結びである"],
                warningMessage: "「〜が制定されて〜が崩壊した」と歴史用語を並べるだけでは、なぜ当時の人々がそう動いたかの人間ドラマが見えません。",
                repairPrompt: "「誰が何のお金や土地を欲しがり、誰がそれを嫌がったのか」という生身の利害関係で語り直しましょう。"
            )
        ],
        causalLeapTraps: [
            DisciplineTrapPattern(
                trapName: "「悪政だったから滅んだ」の単純善悪評価",
                triggerKeywords: ["ひどい政治", "無能", "突然始まった", "当たり前になった"],
                warningMessage: "当時の人々が最初から悪意や無能で失敗したのではなく、「その時点での合理的な解決策」がどんな矛盾を孕んでいたかの因果が飛んでいます。",
                repairPrompt: "「当時の権力者としては何を解決しようとしてこの手を選んだのに、なぜ裏目に出たのか」を1文繋ぎましょう。"
            )
        ],
        boundaryTraps: [
            DisciplineTrapPattern(
                trapName: "「全国一斉・全員同じだった」の過度な単純化",
                triggerKeywords: ["全国すべて", "全員が", "完全に消えた", "例外なく"],
                warningMessage: "歴史上の制度転換も古文の文法法則も、「どの階層・どの地域・どの活用形では例外や残存があったか」の境界が重要です。",
                repairPrompt: "「ただし〜の地域や階層（または接続・文脈）では例外的にこう残った／別ルートがあった」と境界を添えましょう。"
            )
        ],
        fallbackEverydayAnalogies: [
            "重い税金から逃れるため有力政治家の傘下に名義を貸す商店主の防衛術",
            "借金棒引き令を出したら「どうせ踏み倒される」と誰も金を貸さなくなる信用崩壊",
            "カギ括弧がない台本で敬語の向きから喋っている人物を割り出す推理"
        ],
        t2Templates: [
            T2ChoiceTemplate(
                gapCategory: .causalLeap,
                questionStem: "この歴史的転換（または古文文法）を動かす本当の原動力になっている因果はどちらですか？",
                soundOption: "A: 当時の人々が直面した「土地・お金・安全・感情」の具体的な制約と、立場ごとの利害のぶつかり合い",
                flawedOption: "B: 時代区分のカレンダーが変わったから、当時の人々も一斉に古い習慣を全部捨てて次の制度を始めた",
                revealExplanation: "歴史は年号で区切られるのではなく、「前の仕組みが抱えていた困りごとや矛盾」を解消しようとした結果、新しい仕組みと次の矛盾が生まれる連続ドラマです。",
                rampQuestion: "いまのテーマの直前まで、当事者たちは「何に一番困っていて」それをどう解決しようとしたのでしょう？"
            ),
            T2ChoiceTemplate(
                gapCategory: .boundaryFragility,
                questionStem: "歴史の解釈や古文読解で陥りやすい「やりすぎ単純化」を見抜く視点はどちらですか？",
                soundOption: "A: 対策が裏目に出た副作用や、制度の外に置かれた階層・例外文脈（活用や敬意の向きが変わる条件）まで確認すること",
                flawedOption: "B: 一度新しい法律や文化が生まれたら、全国どの身分・どの文脈でも例外なく100%置き換わったと考えること",
                revealExplanation: "制度改革には必ず「得をした人と損をして抜け道を探した人」がおり、古文の単語・助動詞も文脈次第でプラスにもマイナスにも反転する境界を持ちます。",
                rampQuestion: "この制度や表現において「例外として当てはまらない場面」や「思わぬ裏目・副作用」は何でしょうか？"
            )
        ],
        t3ReductioTemplates: [
            "もし「殿様や将軍が法律1本を出せばどんな無理な命令でも全員100%黙って従う」としたら、なぜ借金をチャラにする徳政令を出した直後からかえって武士たちの暮らしが悪化し不満が爆発したのでしょうか？",
            "もし「古文の同じ形の言葉はいつもたった1つの意味しか持たない」としたら、なぜ現代語と同じ響きの言葉をそのまま当てはめると物語の登場人物の感情や主語が180度ねじれてしまうのでしょう？"
        ]
    )
}
