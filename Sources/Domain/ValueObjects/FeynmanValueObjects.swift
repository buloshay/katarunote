import Foundation

/// 【职责说明】：定义 KataruNote 支持的六大日本高价值专业/资格细分学习领域枚举。
/// 【设计模式】：枚举策略描述器 (Value Object + Metadata Mapping)。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)，将学科显示名、典型标签与诊断侧重统一收敛于领域值对象。
public enum StudyDiscipline: String, Codable, CaseIterable, Sendable, Identifiable, Hashable {
    /// 応用情報技術者・ITアーキテクチャ・セキュリティ設計。
    case appliedIT
    /// 民法・行政法・記述式論点構造。
    case civilAdminLaw
    /// 日商簿記・財務会計・原価構造。
    case accountingFinance
    /// 看護・病態生理・解剖メカニズム。
    case nursingPathology
    /// 物理・統計・確率直感モデル。
    case physicsStatistics
    /// 古文・日本史・思想史因果構造。
    case classicalJapaneseHistory

    public var id: String { rawValue }

    /// 地道日语学科全称。
    public var japaneseTitle: String {
        switch self {
        case .appliedIT: return "応用情報・IT設計"
        case .civilAdminLaw: return "民法・行政法記述"
        case .accountingFinance: return "簿記・財務会計"
        case .nursingPathology: return "看護・病態生理"
        case .physicsStatistics: return "物理・統計直感"
        case .classicalJapaneseHistory: return "古文・日本史因果"
        }
    }

    /// 学科简短日语标签（用于胶囊与小卡片）。
    public var shortJapaneseTitle: String {
        switch self {
        case .appliedIT: return "IT設計"
        case .civilAdminLaw: return "法学記述"
        case .accountingFinance: return "財務会計"
        case .nursingPathology: return "病態生理"
        case .physicsStatistics: return "物理統計"
        case .classicalJapaneseHistory: return "古文日本史"
        }
    }

    /// Bear 风格默认嵌套标签前缀。
    public var rootTagPath: String {
        switch self {
        case .appliedIT: return "#資格/応用情報"
        case .civilAdminLaw: return "#資格/法律記述"
        case .accountingFinance: return "#資格/会計財務"
        case .nursingPathology: return "#専門/病態生理"
        case .physicsStatistics: return "#理学/統計直感"
        case .classicalJapaneseHistory: return "#人文/歴史因果"
        }
    }

    /// SF Symbols 图标名称。
    public var symbolName: String {
        switch self {
        case .appliedIT: return "cpu.fill"
        case .civilAdminLaw: return "scale.3d"
        case .accountingFinance: return "yensign.circle.fill"
        case .nursingPathology: return "heart.text.square.fill"
        case .physicsStatistics: return "function"
        case .classicalJapaneseHistory: return "books.vertical.fill"
        }
    }

    /// 学科专属费曼诊断焦点说明（日语）。
    public var diagnosticFocusHint: String {
        switch self {
        case .appliedIT:
            return "略語やカタカナ語を日常の仕掛けに置き換え、データの流れと障害時の例外境界を語れるかが鍵です。"
        case .civilAdminLaw:
            return "条文の丸暗記ではなく「誰が何を請求でき、どの要件が欠けると結論が覆るか」の因果鎖を問います。"
        case .accountingFinance:
            return "仕訳の手順ではなく「資産・費用・キャッシュの増減がどう連動するか」を一本の流れで説明します。"
        case .nursingPathology:
            return "症状の羅列を避け「一次異常→代償反応→破綻兆候」の連鎖を患者さん向けの言葉へ翻訳します。"
        case .physicsStatistics:
            return "数式の変形に逃げず「なぜその式が直感と一致するのか・極限値でどう振る舞うか」を言葉にします。"
        case .classicalJapaneseHistory:
            return "年号や単語の暗記を超え「当時の人々の利害と制約がなぜその政変や表現を生んだか」を構造化します。"
        }
    }
}

/// 【职责说明】：定义费曼学习法四级掌握度 Rubric 评价阶梯。
/// 【设计模式】：值对象 (Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)，废除虚浮百分比打分，以可判定因果闭环等级统一驱动 UI 印章与 FSRS 稳定度加权。
public enum MasteryLevel: Int, Codable, CaseIterable, Comparable, Sendable, Identifiable {
    /// L0：未着手・仅摘录。
    case l0Unstarted = 0
    /// L1：机械复述・黑话堆砌。
    case l1JargonEcho = 1
    /// L2：因果闭环・通关基准线。
    case l2CausalClosure = 2
    /// L3：边界清晰・自由迁移（印章达成）。
    case l3TransferMastery = 3

    public var id: Int { rawValue }

    public static func < (lhs: MasteryLevel, rhs: MasteryLevel) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    /// 短代码（L0 ~ L3）。
    public var code: String { "L\(rawValue)" }

    /// 地道日语掌握度名称。
    public var japaneseTitle: String {
        switch self {
        case .l0Unstarted: return "L0 未着手"
        case .l1JargonEcho: return "L1 用語暗記"
        case .l2CausalClosure: return "L2 因果閉環"
        case .l3TransferMastery: return "L3 自由自在"
        }
    }

    /// 掌握度具体判定标准说明（日语）。
    public var criteriaDescription: String {
        switch self {
        case .l0Unstarted:
            return "原典の抜粋のみ登録済みです。まずは専門用語を使わずに白紙へ書き出してみましょう。"
        case .l1JargonEcho:
            return "用語の言い換え不足や因果の飛び越えが残っています。比喩と接続詞で橋を架ける段階です。"
        case .l2CausalClosure:
            return "原因・仕組み・結論を一本の平易な言葉で説明できています。記述・口述の合格基準線です。"
        case .l3TransferMastery:
            return "例外的境界条件まで語り切り、60秒の口述講義でも淀みなく他者へ伝達できる熟達状態です。"
        }
    }

    /// 对 FSRS-5 记忆稳定度的调制系数（越靠前说明未真正理解，越需要密集复盘）。
    public var fsrsStabilityMultiplier: Double {
        switch self {
        case .l0Unstarted: return 0.65
        case .l1JargonEcho: return 0.78
        case .l2CausalClosure: return 1.05
        case .l3TransferMastery: return 1.28
        }
    }
}

/// 【职责说明】：定义费曼五阶段学习状态机的各阶段定义。
/// 【设计模式】：状态枚举值对象 (State Descriptor)。
/// 【设计原则】：遵循单一职责原则(SRP)与状态模式前置契约。
public enum FeynmanStage: Int, Codable, CaseIterable, Comparable, Sendable, Identifiable {
    /// S1：原典抜粋・問題意識の錨定。
    case s1SourceExcerpt = 1
    /// S2：平易素描執筆（対象読者選択＋初稿記述）。
    case s2NaiveDraft = 2
    /// S3：三眼照妖鏡診断（専門語逃げ・因果断層・境界脆弱）。
    case s3TripleAudit = 3
    /// S4：ソクラテス段階対話補完（T1-T3 脚手架）。
    case s4SocraticRepair = 4
    /// S5：60秒口述講義定着・図解接続。
    case s5OralRetention = 5

    public var id: Int { rawValue }

    public static func < (lhs: FeynmanStage, rhs: FeynmanStage) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    /// 阶段编码（S1 ~ S5）。
    public var code: String { "S\(rawValue)" }

    /// 地道日语阶段名称。
    public var japaneseTitle: String {
        switch self {
        case .s1SourceExcerpt: return "原典抜粋"
        case .s2NaiveDraft: return "素描執筆"
        case .s3TripleAudit: return "三眼診断"
        case .s4SocraticRepair: return "対話補完"
        case .s5OralRetention: return "口述定着"
        }
    }

    /// 阶段引导提示（日语）。
    public var promptInstruction: String {
        switch self {
        case .s1SourceExcerpt:
            return "教科書や条文から核となる一節を抜き出し、「結局なにを解決する知恵なのか」を定めます。"
        case .s2NaiveDraft:
            return "想定する聞き手を選び、専門用語に頼らず「なぜそうなるのか」を自分の言葉で書き切ります。"
        case .s3TripleAudit:
            return "三眼診断で「用語逃げ・因果の飛び越え・反例の弱さ」を可視化し、曖昧な箇所を特定します。"
        case .s4SocraticRepair:
            return "3段階の問いかけに答えて弱点を補強し、例え話カードで別分野の直感と結びつけます。"
        case .s5OralRetention:
            return "原稿を見ずに60秒で声に出して講義し、言葉の詰まりが消えたらL3印章を獲得します。"
        }
    }

    /// SF Symbols 图标。
    public var symbolName: String {
        switch self {
        case .s1SourceExcerpt: return "book.pages.fill"
        case .s2NaiveDraft: return "pencil.and.outline"
        case .s3TripleAudit: return "eye.trianglebadge.exclamationmark.fill"
        case .s4SocraticRepair: return "bubble.left.and.text.bubble.right.fill"
        case .s5OralRetention: return "waveform.and.mic"
        }
    }
}

/// 【职责说明】：定义费曼讲解时的假想听众层级，决定日语可读性与汉字容忍度阈值。
/// 【设计模式】：值对象 + 参数配置策略源。
/// 【设计原则】：遵循开闭原则(OCP)，每个听众层级内聚自己的最大汉字率、平均句长与用语严格度。
public enum AudienceLevel: String, Codable, CaseIterable, Sendable, Identifiable {
    /// 小学生にも伝わる具体例レベル。
    case elementaryChild
    /// 高校生・大学初年次レベル。
    case highSchoolPeer
    /// 他分野の社会人（異業種）レベル。
    case domainNovice
    /// 口述試験官・実務面接官レベル（平易かつ精密）。
    case interviewPanel

    public var id: String { rawValue }

    /// 地道日语听众标签（可用于胶囊与选择器）。
    public var japaneseTitle: String {
        switch self {
        case .elementaryChild: return "小学生に話す"
        case .highSchoolPeer: return "高校生に教える"
        case .domainNovice: return "他分野の友人へ"
        case .interviewPanel: return "口述面接官へ"
        }
    }

    /// 纯名词形式听众称谓，用于「〜向け」「〜相手に」「〜の想定」等助词拼接模板避免助词冲突。
    ///
    /// 【业务意图】：保证 `FeynmanPedagogy` 与 UI 提示拼接助词时 100% 符合日语语法，不产生「へ相手に」病句。
    /// 【边界条件】：覆盖全部 4 档听众层级。
    /// 【副作用说明】：纯只读计算属性无副作用。
    public var audienceNoun: String {
        switch self {
        case .elementaryChild: return "小学生"
        case .highSchoolPeer: return "高校生"
        case .domainNovice: return "他分野の友人"
        case .interviewPanel: return "口述面接官"
        }
    }

    /// 完整动词短语形式，用于「〜つもりで」模板避免缺动词。
    ///
    /// 【业务意图】：保证「を〜つもりで書く」等引导文案语法自然通顺。
    /// 【边界条件】：覆盖全部 4 档听众层级。
    /// 【副作用说明】：纯只读计算属性无副作用。
    public var speakingRolePhrase: String {
        switch self {
        case .elementaryChild: return "小学生に話す"
        case .highSchoolPeer: return "高校生に教える"
        case .domainNovice: return "他分野の友人に話す"
        case .interviewPanel: return "口述面接官に説明する"
        }
    }

    /// 允许的最大推荐汉字占比（超过则在可读性检查中告警）。
    public var maxRecommendedKanjiRatio: Double {
        switch self {
        case .elementaryChild: return 0.24
        case .highSchoolPeer: return 0.34
        case .domainNovice: return 0.38
        case .interviewPanel: return 0.44
        }
    }

    /// 推荐单句最大字符长度（日语全角基准）。
    public var maxRecommendedSentenceLength: Int {
        switch self {
        case .elementaryChild: return 42
        case .highSchoolPeer: return 58
        case .domainNovice: return 65
        case .interviewPanel: return 75
        }
    }
}

/// 【职责说明】：定义 2D 概念图谱节点之间的语义关系边类型。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)，使 MarginNote 级别的多关系连线拥有清晰语义、日语标签与线型特征。
public enum EdgeRelationType: String, Codable, CaseIterable, Sendable, Identifiable {
    /// 因果関係（A ゆえに B が起きる）。
    case causal
    /// 前提条件（A を理解しないと B が成り立たない）。
    case prerequisite
    /// 比喩・アナロジー（A は B に似ている）。
    case analogy
    /// 反例・例外境界（B は A が崩れる極端条件）。
    case counterexample
    /// 対比・トレードオフ（A と B は背反・比較関係）。
    case contrast
    /// 構成要素（B は A の内部パーツ）。
    case component

    public var id: String { rawValue }

    /// 地道日语关系名称。
    public var japaneseLabel: String {
        switch self {
        case .causal: return "因果・導出"
        case .prerequisite: return "前提基盤"
        case .analogy: return "比喩結合"
        case .counterexample: return "例外・反例"
        case .contrast: return "対比・背反"
        case .component: return "構成要素"
        }
    }

    /// 连线虚线样式描述（供 Canvas 与 SwiftUI Path 统一复用）。
    public var dashPattern: [Double] {
        switch self {
        case .causal: return []
        case .prerequisite: return [6, 4]
        case .analogy: return [2, 4]
        case .counterexample: return [10, 3, 2, 3]
        case .contrast: return [8, 5]
        case .component: return [4, 3]
        }
    }
}

/// 【职责说明】：定义沃顿商学院 Ethan Mollick 动态渐进脚手架（T0 ~ T3）层级。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum ScaffoldingTier: Int, Codable, CaseIterable, Comparable, Sendable, Identifiable {
    /// T0：初始因果探询。
    case t0Initial = 0
    /// T1：生活具体类比微观线索。
    case t1MicroClue = 1
    /// T2：结构拆解二选一。
    case t2StructureChoice = 2
    /// T3：归谬悖论反问。
    case t3Reductio = 3

    public var id: Int { rawValue }

    public static func < (lhs: ScaffoldingTier, rhs: ScaffoldingTier) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    /// 阶梯代码。
    public var code: String { "T\(rawValue)" }

    /// 地道日语阶梯标题。
    public var japaneseTitle: String {
        switch self {
        case .t0Initial: return "T0 核心問診"
        case .t1MicroClue: return "T1 日常比喩ヒント"
        case .t2StructureChoice: return "T2 二択構造分解"
        case .t3Reductio: return "T3 帰謬パラドックス"
        }
    }
}

/// 【职责说明】：定义三眼照妖镜（Triple-Filter）的三类认知漏洞类别。
/// 【设计模式】：枚举分类值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum GapCategory: String, Codable, CaseIterable, Sendable, Identifiable {
    /// 用語逃げ（未作通俗翻译直接甩出复合汉字术语或片假名缩略语）。
    case jargonCopOut
    /// 因果断層（仅有事实堆砌或结论断言，缺少“なぜ／そのため”机制衔接）。
    case causalLeap
    /// 境界脆弱（缺少例外条件、适用前提或反例/トレードオフ论述）。
    case boundaryFragility

    public var id: String { rawValue }

    /// 地道日语诊断维度名。
    public var japaneseTitle: String {
        switch self {
        case .jargonCopOut: return "用語逃げ検知"
        case .causalLeap: return "因果断層検知"
        case .boundaryFragility: return "境界・反例不足"
        }
    }

    /// 简短日语诊断提示语。
    public var diagnosticTagline: String {
        switch self {
        case .jargonCopOut: return "専門語を日常の動作へ言い換えましょう"
        case .causalLeap: return "「なぜそうなるか」の中間歯車が抜けています"
        case .boundaryFragility: return "成り立たない極端条件や例外を書き添えましょう"
        }
    }
}

/// 【职责说明】：定义 2D 概念图谱的三大自动排版算法模式。
/// 【设计模式】：策略键枚举。
/// 【设计原则】：遵循开闭原则(OCP)。
public enum GraphLayoutMode: String, Codable, CaseIterable, Sendable, Identifiable {
    /// Fruchterman-Reingold 力导向力学布局。
    case forceDirected
    /// Sugiyama 分层有向因果布局（从前因到后果自上而下/自左向右）。
    case hierarchicalCausal
    /// 放射状中心概念思维导图布局。
    case radialMindMap

    public var id: String { rawValue }

    /// 地道日语模式名称。
    public var japaneseTitle: String {
        switch self {
        case .forceDirected: return "力学バランス"
        case .hierarchicalCausal: return "因果階層ツリー"
        case .radialMindMap: return "放射マインド"
        }
    }

    /// SF Symbols 图标名。
    public var symbolName: String {
        switch self {
        case .forceDirected: return "atom"
        case .hierarchicalCausal: return "arrow.down.right.and.arrow.up.left"
        case .radialMindMap: return "circle.hexagongrid.fill"
        }
    }
}

/// 【职责说明】：定义 FSRS 理解导向复盘的三种主动召回练习模式。
/// 【设计模式】：策略枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum ReviewPracticeMode: String, Codable, CaseIterable, Sendable, Identifiable {
    /// 白紙口述再現：完全隐藏笔记从空白纸上重写或口述因果链。
    case blankSheetRecall
    /// 穴埋め図解再構築：隐藏知识图谱中的关键连接或节点要求补全。
    case brokenGraphFill
    /// 境界反例テスト：给出极端假设挑战概念成立边界。
    case boundaryCounterChallenge

    public var id: String { rawValue }

    /// 地道日语模式名。
    public var japaneseTitle: String {
        switch self {
        case .blankSheetRecall: return "白紙ゼロ再現"
        case .brokenGraphFill: return "欠損図解の補完"
        case .boundaryCounterChallenge: return "境界・反例テスト"
        }
    }
}

/// 【职责说明】：定义应用内置的四套明暗双模式纸墨主题风格。
/// 【设计模式】：抽象工厂选择键。
/// 【设计原则】：遵循开闭原则(OCP)。
public enum ThemeFlavor: String, Codable, CaseIterable, Sendable, Identifiable {
    case wasiSumi
    case aizomeMoon
    case mossObsidian
    case sepiaArchive

    public var id: String { rawValue }

    /// 地道日语主题名称。
    public var japaneseTitle: String {
        switch self {
        case .wasiSumi: return "和紙と墨"
        case .aizomeMoon: return "藍染と月"
        case .mossObsidian: return "苔寺と玄"
        case .sepiaArchive: return "書斎セピア"
        }
    }

    /// 日语副标题描述。
    public var japaneseSubtitle: String {
        switch self {
        case .wasiSumi: return "越前和紙と松煙墨の標準紙面"
        case .aizomeMoon: return "阿波藍と月白による集中配色"
        case .mossObsidian: return "深緑の静寂で目への負担を軽減"
        case .sepiaArchive: return "古典籍と羊皮紙の温もりある書斎"
        }
    }
}

/// 【职责说明】：定义外观明暗偏好（跟随系统 / 强制浅色 / 强制暗黑）。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum AppearancePreference: String, Codable, CaseIterable, Sendable, Identifiable {
    case system
    case light
    case dark

    public var id: String { rawValue }

    /// 地道日语选项名称。
    public var japaneseTitle: String {
        switch self {
        case .system: return "システム連動"
        case .light: return "ライト（和紙・昼光）"
        case .dark: return "ダーク（墨黒・夜）"
        }
    }
}

/// 【职责说明】：定义 FSRS-5 复盘主观＋客观联动评分等级。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum ReviewRating: Int, Codable, CaseIterable, Sendable, Identifiable {
    case again = 1
    case hard = 2
    case good = 3
    case easy = 4

    public var id: Int { rawValue }

    /// 地道日语按钮名。
    public var japaneseTitle: String {
        switch self {
        case .again: return "詰まった・再挑戦"
        case .hard: return "あいまい・要補強"
        case .good: return "因果を説明できた"
        case .easy: return "60秒で完璧に語れた"
        }
    }
}

/// 【职责说明】：定义支持 DeepLink 与 Gauntlet 自动化截屏直达的应用核心路由枚举。
/// 【设计模式】：路由值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum AppDestination: String, Codable, CaseIterable, Sendable, Identifiable {
    case library
    case studio
    case graph
    case oral
    case review
    case settings
    case workbench

    public var id: String { rawValue }

    /// 地道日语页签标题。
    public var japaneseTitle: String {
        switch self {
        case .library: return "書斎"
        case .studio: return "執筆工房"
        case .graph: return "図解盤"
        case .oral: return "口述講義"
        case .review: return "復習分析"
        case .settings: return "設定"
        case .workbench: return "統合盤"
        }
    }

    /// SF Symbols 图标名。
    public var symbolName: String {
        switch self {
        case .library: return "books.vertical"
        case .studio: return "pencil.line"
        case .graph: return "point.3.connected.trianglepath.dotted"
        case .oral: return "mic.badge.plus"
        case .review: return "chart.xyaxis.line"
        case .settings: return "slider.horizontal.3"
        case .workbench: return "rectangle.split.3x1"
        }
    }
}
