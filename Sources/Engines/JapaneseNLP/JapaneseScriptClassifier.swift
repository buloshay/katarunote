import Foundation

/// 【职责说明】：标识日语文本中单个字符或音节片段所属的文字脚本类别。
/// 【设计模式】：枚举值对象 (Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)，为汉字密度计算、脚本切分与摩尔计数提供统一的原子分类依据。
public enum JapaneseScriptKind: String, Codable, CaseIterable, Sendable, Hashable {
    /// 汉字（含 CJK 统一表意文字、扩展区、兼容汉字及叠字符号「々」）。
    case kanji
    /// 平假名（含平假名浊音、半浊音、拗音小字及平假名叠字「ゝゞ」）。
    case hiragana
    /// 片假名（含全角・半角片假名、外来语扩展及长音符「ー」）。
    case katakana
    /// 拉丁字母（ASCII 与全角英文字母）。
    case alphabet
    /// 数字（ASCII 数字与全角数字）。
    case digit
    /// 标点符号（日文句读点「。、」、括弧「「」『』（）等」及半角标点）。
    case punctuation
    /// 空白与换行符（含全角空格「　」）。
    case whitespace
    /// 数学記号、矢印、図形記号、絵文字等その他記号。
    case symbol
}

/// 【职责说明】：定量统计日语文本各类文字脚本构成比例与难易汉字分布的直方图结构。
/// 【设计模式】：只读值对象 (Read-Only Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ScriptHistogram: Codable, Hashable, Sendable {
    public let totalCharacters: Int
    public let contentCharacters: Int
    public let kanjiCount: Int
    public let hiraganaCount: Int
    public let katakanaCount: Int
    public let alphabetCount: Int
    public let digitCount: Int
    public let punctuationCount: Int
    public let whitespaceCount: Int
    public let symbolCount: Int
    public let nonElementaryKanjiCount: Int

    /// 构建日语文字脚本直方图统计结果。
    ///
    /// 【业务意图】：汇总汉字、平假名、片假名、英数字、标点空白及高阶汉字数量。
    /// 【边界条件】：各计数字段默认初始化为 0，确保空文本下比值计算分母归零时安全返回 0.0。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        totalCharacters: Int = 0,
        contentCharacters: Int = 0,
        kanjiCount: Int = 0,
        hiraganaCount: Int = 0,
        katakanaCount: Int = 0,
        alphabetCount: Int = 0,
        digitCount: Int = 0,
        punctuationCount: Int = 0,
        whitespaceCount: Int = 0,
        symbolCount: Int = 0,
        nonElementaryKanjiCount: Int = 0
    ) {
        self.totalCharacters = totalCharacters
        self.contentCharacters = contentCharacters
        self.kanjiCount = kanjiCount
        self.hiraganaCount = hiraganaCount
        self.katakanaCount = katakanaCount
        self.alphabetCount = alphabetCount
        self.digitCount = digitCount
        self.punctuationCount = punctuationCount
        self.whitespaceCount = whitespaceCount
        self.symbolCount = symbolCount
        self.nonElementaryKanjiCount = nonElementaryKanjiCount
    }

    /// 汉字在实质内容字符（排除空白与标点）中的占比（0.0 ~ 1.0）。
    public var kanjiRatio: Double {
        guard contentCharacters > 0 else { return 0 }
        return Double(kanjiCount) / Double(contentCharacters)
    }

    /// 平假名在实质内容字符中的占比（0.0 ~ 1.0）。
    public var hiraganaRatio: Double {
        guard contentCharacters > 0 else { return 0 }
        return Double(hiraganaCount) / Double(contentCharacters)
    }

    /// 片假名在实质内容字符中的占比（0.0 ~ 1.0）。
    public var katakanaRatio: Double {
        guard contentCharacters > 0 else { return 0 }
        return Double(katakanaCount) / Double(contentCharacters)
    }

    /// 英数字在实质内容字符中的占比（0.0 ~ 1.0）。
    public var alphanumericRatio: Double {
        guard contentCharacters > 0 else { return 0 }
        return Double(alphabetCount + digitCount) / Double(contentCharacters)
    }

    /// 教育汉字以外的中高阶/抽象汉字在全部汉字中的比例（0.0 ~ 1.0）。
    public var advancedKanjiShare: Double {
        guard kanjiCount > 0 else { return 0 }
        return Double(nonElementaryKanjiCount) / Double(kanjiCount)
    }
}

/// 【职责说明】：从正文剥离《ふりがな》注音后保留的结构化注音映射记录。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ExtractedRubyAnnotation: Codable, Hashable, Sendable {
    public let baseText: String
    public let reading: String
    public let utf16Location: Int

    /// 构建单条被剥离的 Ruby 注音记录。
    ///
    /// 【业务意图】：保存被注音基准词、假名读音及正文中的 UTF-16 起始偏移。
    /// 【边界条件】：`utf16Location` 非负且不越出剥离后的纯文本范围。
    /// 【副作用说明】：纯构造器无副作用。
    public init(baseText: String, reading: String, utf16Location: Int) {
        self.baseText = baseText
        self.reading = reading
        self.utf16Location = utf16Location
    }
}

/// 【职责说明】：剥离注音符号与干扰格式后的纯净文本及其附带注音信息。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RubyStrippedText: Codable, Hashable, Sendable {
    public let plainText: String
    public let annotations: [ExtractedRubyAnnotation]

    /// 构建剥离 Ruby 注音后的纯文本与注音映射集合。
    ///
    /// 【业务意图】：将可统计的纯净日语正文与提取出的注音清单打包返回。
    /// 【边界条件】：无注音时 `annotations` 为空数组。
    /// 【副作用说明】：纯构造器无副作用。
    public init(plainText: String, annotations: [ExtractedRubyAnnotation]) {
        self.plainText = plainText
        self.annotations = annotations
    }
}

/// 【职责说明】：日语断句引擎输出的单个句子切片，携带原文索引、平衡括号状态与摩尔数。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct JapaneseSentenceSegment: Identifiable, Hashable, Sendable {
    public let id: Int
    public let text: String
    public let trimmedText: String
    public let utf16Start: Int
    public let utf16Length: Int
    public let characterCount: Int
    public let contentCharacterCount: Int
    public let moraCount: Int
    public let endedWithDelimiter: Bool
    public let hasBalancedBrackets: Bool

    /// 构建单个日语断句切片。
    ///
    /// 【业务意图】：完整记录句子原文、去空白文本、UTF-16 跨度、实质字数、摩尔拍数与括号平衡标志。
    /// 【边界条件】：调用方保证 `utf16Start >= 0` 且 `utf16Length >= 0`。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        id: Int,
        text: String,
        trimmedText: String,
        utf16Start: Int,
        utf16Length: Int,
        characterCount: Int,
        contentCharacterCount: Int,
        moraCount: Int,
        endedWithDelimiter: Bool,
        hasBalancedBrackets: Bool
    ) {
        self.id = id
        self.text = text
        self.trimmedText = trimmedText
        self.utf16Start = utf16Start
        self.utf16Length = utf16Length
        self.characterCount = characterCount
        self.contentCharacterCount = contentCharacterCount
        self.moraCount = moraCount
        self.endedWithDelimiter = endedWithDelimiter
        self.hasBalancedBrackets = hasBalancedBrackets
    }
}

/// 【职责说明】：日语摩尔（拍）计数与口述语速诊断结果结构。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MoraAnalysisResult: Codable, Hashable, Sendable {
    public let totalMorae: Int
    public let kanaMorae: Int
    public let kanjiEstimatedMorae: Int
    public let acronymAndDigitMorae: Int
    public let moraePerMinute: Double
    public let paceAssessmentLabel: String

    /// 构建日语摩尔拍数与口述语速分析结果。
    ///
    /// 【业务意图】：聚合总拍数、各脚本拍数分布、每分钟摩尔数（MPM）及日语语速建议标签。
    /// 【边界条件】：未提供录音时长或时长过短时 `moraePerMinute` 为 `0`。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        totalMorae: Int,
        kanaMorae: Int,
        kanjiEstimatedMorae: Int,
        acronymAndDigitMorae: Int,
        moraePerMinute: Double,
        paceAssessmentLabel: String
    ) {
        self.totalMorae = totalMorae
        self.kanaMorae = kanaMorae
        self.kanjiEstimatedMorae = kanjiEstimatedMorae
        self.acronymAndDigitMorae = acronymAndDigitMorae
        self.moraePerMinute = moraePerMinute
        self.paceAssessmentLabel = paceAssessmentLabel
    }
}

/// 【职责说明】：日语文本底层语言学预处理引擎，提供文字脚本判定、汉字密度演算、括弧感知断句及音韵摩尔计数。
/// 【设计模式】：无状态策略与算法工具集合 (Stateless Linguistic Engine)。
/// 【设计原则】：遵循单一职责原则(SRP)与纯函数并发安全原则（零可变全局状态）。
public enum JapaneseScriptClassifier {

    // MARK: - 1. 教育漢字（小学1〜6年 1,026字）基準辞書

    /// 文部科学省学習指導要領に基づく教育漢字集合（語彙平易度および対象読者適合性の判定に使用）。
    private static let elementaryKanjiSet: Set<Character> = {
        let joined =
            // 小学1年 (80字)
            "一右雨円王音下火花貝学気九休玉金空月犬見五口校左三山子四糸字耳七車手十出女小上森人水正生青夕石赤千川先早草足村大男竹中虫町天田土二日入年白八百文木本名目立力林六" +
            // 小学2年 (160字)
            "引羽雲園遠何科夏家歌画回会海絵外角楽活間丸岩顔汽記帰弓牛魚京強教近兄形計元言原戸古午後語工公広交光考行高黄合谷国黒今才細作算止市矢姉思紙寺自時室社弱首秋週春書少場色食心新親図数西声星晴切雪船線前組走多太体台地池知茶昼長鳥朝直通弟店点電刀冬当東答頭同道読内南肉馬売買麦半番父風分聞米歩母方北毎妹万明鳴毛門夜野友用曜来里理話" +
            // 小学3年 (200字)
            "悪安暗医委意育員院飲運泳駅央横屋温化荷界開階寒感漢館岸起期客究急級宮球去橋業曲局銀区苦具君係軽血決研県庫湖向幸港号根祭皿仕死使始指歯詩次事持式実写者主守取酒受州拾終習集住重宿所暑助昭消商章勝乗植申身神真深進世整昔全相送想息速族他打対待代第題炭短談着注柱丁帳調追定庭笛鉄転都度投豆島湯登等動童農波配倍箱畑発反坂板皮悲美鼻筆氷表秒病品負部服福物平返勉放味命面問役薬由油有遊予羊洋葉陽様落流旅両緑礼列練路和" +
            // 小学4年 (202字)
            "愛案以衣位茨印英栄媛塩岡億加果貨課芽賀改械害街各覚潟完官管関観願岐希季紀喜旗器機議求救給挙漁共協鏡競極熊訓軍郡群径景芸欠結建健験固功好香候康佐差菜最埼材崎昨札刷察参産散残氏司試児治辞失借種周祝順初松笑唱焼象照賞臣信成省清静席積折節説浅戦選然争倉巣束側続卒孫帯隊達単置仲沖兆低底的典伝徒努灯堂働特得毒熱念敗梅博飯飛費必票標不夫付府副粉兵別辺変便包法望牧末満未脈民無約勇要養浴利陸良料量輪類令冷例歴連老労録" +
            // 小学5年 (193字)
            "圧囲移因永営衛易益液演応往桜可仮価河過快解格確額刊幹慣眼紀基寄規喜技義逆久旧居許境均禁句群経潔件券険検限現減故個護効厚耕鉱構興講混査再災妻採際在財罪雑酸賛支志枝師資飼示似識質舎謝授修述術準序招承証条状常情織職制性政勢精製税責績接設舌絶銭善祖素総造像増則測属率損退貸態団断築張提程適敵統銅導徳独任燃能破犯判版比肥非備俵評貧布婦富武復複仏編弁保墓報豊防貿暴務迷綿輸余容略留領" +
            // 小学6年 (191字)
            "異遺域宇映延沿我灰拡革閣割株干巻看簡危机揮貴疑吸供胸郷勤筋系敬警劇激穴絹権憲源厳己呼誤后孝皇紅降鋼刻穀骨困砂座済裁策冊蚕至私姿視詞誌磁射捨尺若樹収宗就衆従縦縮熟純処署諸除将傷障城蒸針仁垂推寸盛聖誠宣専泉洗染銭善奏窓創装層操蔵臓存尊宅担探誕段暖値宙忠著庁頂腸潮賃痛敵展討党糖届難乳認納脳派拝肺背俳班晩否批秘腹奮並陛閉片補暮宝訪亡忘棒枚幕密盟模訳郵優幼羊欲翌乱卵覧裏律臨朗論"
        return Set(joined)
    }()

    /// 高頻度漢字の代表音訓に基づく推定モーラ数辞書（ふりがな未付与時の口述時間・語速推定精度を向上）。
    private static let commonKanjiMoraLookup: [Character: Int] = [
        "一": 2, "二": 1, "三": 2, "四": 2, "五": 1, "六": 2, "七": 2, "八": 2, "九": 2, "十": 2,
        "百": 2, "千": 2, "万": 2, "億": 2, "人": 2, "子": 1, "手": 1, "目": 1, "耳": 2, "口": 2,
        "足": 2, "力": 3, "水": 2, "火": 1, "木": 1, "金": 2, "土": 2, "日": 2, "月": 2, "年": 2,
        "時": 2, "分": 2, "間": 2, "前": 2, "後": 2, "上": 2, "下": 2, "中": 2, "外": 2, "内": 2,
        "大": 2, "小": 2, "長": 2, "短": 2, "高": 2, "低": 2, "多": 2, "少": 2, "新": 2, "古": 2,
        "化": 1, "性": 2, "的": 2, "法": 2, "権": 2, "率": 2, "値": 2, "額": 2, "量": 2, "満": 2,
        "度": 1, "数": 2, "式": 2, "論": 2, "学": 2, "系": 2, "制": 2, "因": 2, "果": 2, "理": 1,
        "由": 2, "事": 2, "物": 2, "者": 1, "所": 2, "場": 2, "点": 2, "線": 2, "面": 2, "体": 2,
        "心": 2, "脳": 2, "血": 2, "脈": 2, "圧": 2, "熱": 2, "痛": 2, "病": 2, "症": 2, "患": 2,
        "機": 1, "構": 2, "造": 2, "作": 2, "用": 2, "動": 2, "変": 2, "換": 2, "処": 2, "置": 2,
        "決": 2, "定": 2, "判": 2, "断": 2, "推": 2, "測": 2, "計": 2, "算": 2, "検": 2, "証": 2,
        "認": 2, "知": 1, "識": 2, "思": 2, "考": 2, "説": 2, "明": 2, "解": 2, "釈": 2, "意": 1,
        "味": 1, "義": 1, "語": 1, "言": 2, "葉": 2, "文": 2, "字": 1, "書": 2, "記": 1, "録": 2,
        "伝": 2, "達": 2, "通": 2, "信": 2, "情": 2, "報": 2, "資": 1, "料": 2, "原": 2, "則": 2,
        "例": 2, "限": 2, "界": 2, "条": 2, "件": 2, "要": 2, "素": 1, "効": 2, "益": 2, "損": 2,
        "害": 2, "危": 1, "険": 2, "安": 2, "全": 2, "保": 1, "護": 1, "防": 2, "止": 1, "責": 2,
        "任": 2, "務": 1, "債": 2, "契": 2, "約": 2, "取": 2, "引": 2, "売": 2, "買": 2, "貸": 2,
        "借": 2, "払": 2, "収": 2, "支": 1, "出": 2, "入": 2, "増": 2, "減": 2, "残": 2, "余": 1,
        "欠": 2, "過": 1, "剰": 2, "均": 2, "衡": 2, "対": 2, "比": 1, "差": 1, "異": 1, "同": 2,
        "類": 2, "似": 1, "関": 2, "連": 2, "結": 2, "合": 2, "割": 2, "配": 2, "布": 1, "移": 1,
        "転": 2, "流": 2, "滞": 2, "停": 2, "開": 2, "閉": 2, "始": 1, "終": 2, "続": 2, "絶": 2,
        "破": 1, "壊": 2, "崩": 2, "整": 2, "乱": 2, "平": 2, "和": 1, "戦": 2, "争": 2, "政": 2,
        "治": 1, "経": 2, "済": 2, "社": 2, "会": 2, "民": 2, "国": 2, "家": 2, "公": 2, "私": 1,
        "共": 2, "有": 2, "無": 1, "非": 1, "不": 1, "未": 1, "再": 2, "反": 2, "逆": 2, "副": 2,
        "主": 2, "従": 2, "極": 2, "端": 2, "微": 1, "巨": 1, "複": 2, "雑": 2, "単": 2, "純": 2,
        "密": 2, "疎": 1, "強": 2, "弱": 2, "重": 2, "軽": 2, "速": 2, "遅": 2, "早": 2, "深": 2,
        "浅": 2, "広": 2, "狭": 2
    ]

    /// 拗音など直前仮名と融合して1モーラを構成する小書き仮名集合（「っ・ッ」と「ヶ・ヵ」は独立1モーラのため除外）。
    private static let combiningSmallKanaSet: Set<UnicodeScalar> = [
        "ゃ", "ゅ", "ょ", "ぁ", "ぃ", "ぅ", "ぇ", "ぉ", "ゎ",
        "ャ", "ュ", "ョ", "ァ", "ィ", "ゥ", "ェ", "ォ", "ヮ"
    ]

    /// 拗音・外来音の小書き仮名と結合可能な直前仮名（平仮名・片仮名基底文字）。
    private static let combinableOnsetKanaSet: Set<UnicodeScalar> = Set((
        "きしちにひみりぎじぢびぴゐ" +
        "キシチニヒミリギジヂビピヰ" +
        "いてでふうくぐつすずとどぬぶぷゔ" +
        "イテデフウクグツスズトドヌブプヴ" +
        "せぜち" +
        "セゼチ"
    ).unicodeScalars)

    /// アルファベット1文字を日本語で読み上げた際のモーラ数マップ（例：A=エー(2), H=エイチ(3), W=ダブリュー(4)）。
    private static let letterMoraMap: [Character: Int] = [
        "A": 2, "B": 2, "C": 2, "D": 2, "E": 2, "F": 2, "G": 2, "H": 3, "I": 2, "J": 3,
        "K": 2, "L": 2, "M": 2, "N": 2, "O": 2, "P": 2, "Q": 3, "R": 3, "S": 2, "T": 2,
        "U": 2, "V": 2, "W": 4, "X": 4, "Y": 2, "Z": 4
    ]

    /// 半角数字を日本語で標準読みした際のモーラ数マップ。
    private static let digitMoraMap: [Character: Int] = [
        "0": 2, "1": 3, "2": 1, "3": 2, "4": 2,
        "5": 1, "6": 2, "7": 2, "8": 2, "9": 3
    ]

    /// 括弧の開始文字と対応する終了文字の対応表。
    private static let bracketPairs: [Character: Character] = [
        "「": "」", "『": "』", "（": "）", "(": ")",
        "【": "】", "〈": "〉", "《": "》", "〔": "〕",
        "［": "］", "[": "]", "｛": "｝", "{": "}",
        "“": "”", "‘": "’"
    ]

    /// 括弧の終了文字集合。
    private static let closingBrackets: Set<Character> = Set(bracketPairs.values)

    /// 文末と誤認しやすい代表的な英語略語・番号接頭辞。
    private static let nonSentencePeriodSuffixes: [String] = [
        "e.g", "i.e", "etc", "vs", "Ver", "ver", "No", "no", "Fig", "fig", "Dr", "Mr", "Ms", "p", "pp", "Vol", "vol"
    ]

    // MARK: - 2. 文字スクリプト判定

    /// 指定 Unicode スカラーが属する日本語文字スクリプトを判定する。
    ///
    /// 【业务意图】：精确区分汉字、平假名、片假名、拉丁字母、数字与标点符号，为语言学量化分析奠基。
    /// 【边界条件】：长音符「ー」在前驱脚本为平假名时归为平假名，其余情况归为片假名；反覆符号「々」归为汉字。
    /// 【副作用说明】：纯函数无副作用。
    public static func classifyScalar(
        _ scalar: UnicodeScalar,
        previousScript: JapaneseScriptKind? = nil
    ) -> JapaneseScriptKind {
        let v = scalar.value

        // 空白・改行
        if CharacterSet.whitespacesAndNewlines.contains(scalar) || v == 0x3000 {
            return .whitespace
        }

        // 漢字（CJK統合漢字 + 拡張 + 互換漢字 + 々〆〇）
        if (0x4E00...0x9FFF).contains(v) ||
            (0x3400...0x4DBF).contains(v) ||
            (0xF900...0xFAFF).contains(v) ||
            (0x20000...0x2EBEF).contains(v) ||
            (0x2F800...0x2FA1F).contains(v) ||
            v == 0x3005 || v == 0x3006 || v == 0x3007 {
            return .kanji
        }

        // 長音符「ー」は直前の仮名スクリプトに追従（既定は片仮名）
        if v == 0x30FC {
            return previousScript == .hiragana ? .hiragana : .katakana
        }

        // 平仮名
        if (0x3041...0x3096).contains(v) || (0x309D...0x309F).contains(v) {
            return .hiragana
        }

        // 片仮名（全角・拡張・半角）
        if (0x30A1...0x30FA).contains(v) ||
            (0x30FD...0x30FF).contains(v) ||
            (0x31F0...0x31FF).contains(v) ||
            (0xFF66...0xFF9F).contains(v) {
            return .katakana
        }

        // 数字（ASCII / 全角）
        if (0x0030...0x0039).contains(v) || (0xFF10...0xFF19).contains(v) {
            return .digit
        }

        // 英字（ASCII / 全角）
        if (0x0041...0x005A).contains(v) ||
            (0x0061...0x007A).contains(v) ||
            (0xFF21...0xFF3A).contains(v) ||
            (0xFF41...0xFF5A).contains(v) {
            return .alphabet
        }

        // 和文約物・句読点・括弧および一般句読点
        if isPunctuationScalar(scalar) {
            return .punctuation
        }

        return .symbol
    }

    /// 単一 `Character` の日本語スクリプトを判定する。
    ///
    /// 【业务意图】：处理由多个 Unicode 标量组合而成的合字（如带浊点组合字符、绘文字）并归类到主导脚本。
    /// 【边界条件】：空标量防御返回 `.symbol`。
    /// 【副作用说明】：纯函数无副作用。
    public static func classifyCharacter(
        _ character: Character,
        previousScript: JapaneseScriptKind? = nil
    ) -> JapaneseScriptKind {
        guard let first = character.unicodeScalars.first else {
            return .symbol
        }
        return classifyScalar(first, previousScript: previousScript)
    }

    /// 判定某汉字是否属于日本文部省小学 6 年级教育汉字（用于评估难读汉字负担）。
    ///
    /// 【业务意图】：区分「水・人・道」等基础日常汉字与「蓋然・齟齬・遡及」等高阶学术汉字。
    /// 【边界条件】：非汉字字符传入返回 `false`。
    /// 【副作用说明】：纯函数无副作用。
    public static func isElementaryKanji(_ character: Character) -> Bool {
        elementaryKanjiSet.contains(character)
    }

    private static func isPunctuationScalar(_ scalar: UnicodeScalar) -> Bool {
        let v = scalar.value
        if (0x3001...0x303F).contains(v) {
            // 0x3000 は空白、0x3005〜0x3007 は漢字系記号として既に除外済み
            return true
        }
        if (0xFF01...0xFF0F).contains(v) ||
            (0xFF1A...0xFF20).contains(v) ||
            (0xFF3B...0xFF40).contains(v) ||
            (0xFF5B...0xFF65).contains(v) {
            return true
        }
        if CharacterSet.punctuationCharacters.contains(scalar) {
            return true
        }
        return false
    }

    // MARK: - 3. ルビ・Markdown 前処理と正規化

    /// 将文本中的半角片假名・全角英数字归一化为标准形式。
    ///
    /// 【业务意图】：统一半角片假名（ﾃﾞｰﾀ → データ）和全角英数（ＡＰＩ → API），防止词典匹配遗漏。
    /// 【边界条件】：保留原本的换行符、标点与汉字形态；空串直接返回 `""`。
    /// 【副作用说明】：纯函数无副作用，返回新的标准化字符串。
    public static func normalizeTextForAnalysis(_ text: String) -> String {
        guard !text.isEmpty else { return "" }
        var buffer = String()
        buffer.reserveCapacity(text.count)
        for ch in text {
            buffer.append(normalizeCharacter(ch))
        }
        return buffer
    }

    /// 在归一化的同时构造逐边界 UTF-16 反向索引表，用于半角浊音片假名（ﾃﾞ→デ）等长度变化后的原文精确定位。
    ///
    /// 【业务意图】：使基于归一化文本进行的词典与分词偏移能够无损还原至原始字符串 UTF-16 坐标。
    /// 【边界条件】：返回数组 `normalizedToOriginalUTF16` 长度严格等于 `normalized.utf16.count + 1` 且单调非递减。
    /// 【副作用说明】：纯函数无副作用。
    public static func normalizeTextWithUTF16Map(
        _ text: String
    ) -> (normalized: String, normalizedToOriginalUTF16: [Int]) {
        guard !text.isEmpty else { return ("", [0]) }
        var buffer = String()
        buffer.reserveCapacity(text.count)
        var map: [Int] = []
        map.reserveCapacity(text.utf16.count + 1)

        var origOffset = 0
        for ch in text {
            let origLen = ch.utf16.count
            let converted = normalizeCharacter(ch)
            let convLen = converted.utf16.count
            if convLen == origLen {
                for offset in 0..<convLen {
                    map.append(origOffset + offset)
                }
            } else {
                for _ in 0..<convLen {
                    map.append(origOffset)
                }
            }
            buffer.append(converted)
            origOffset += origLen
        }
        map.append(origOffset)
        return (buffer, map)
    }

    /// 对单个字符执行半角片假名全角化与全角英数半角化。
    private static func normalizeCharacter(_ ch: Character) -> String {
        guard let scalar = ch.unicodeScalars.first else {
            return String(ch)
        }
        let v = scalar.value
        if (0xFF61...0xFF9F).contains(v) {
            let str = String(ch)
            return str.applyingTransform(.fullwidthToHalfwidth, reverse: true) ?? str
        } else if (0xFF10...0xFF19).contains(v), let ascii = UnicodeScalar(v - 0xFF10 + 0x0030) {
            return String(Character(ascii))
        } else if (0xFF21...0xFF3A).contains(v), let ascii = UnicodeScalar(v - 0xFF21 + 0x0041) {
            return String(Character(ascii))
        } else if (0xFF41...0xFF5A).contains(v), let ascii = UnicodeScalar(v - 0xFF41 + 0x0061) {
            return String(Character(ascii))
        }
        return String(ch)
    }

    /// 统一校验《ふりがな》注音内容是否为有效假名读音（允许复合词中点「・」分隔）。
    private static func isValidRubyReading(_ reading: String) -> Bool {
        !reading.isEmpty && reading.count <= 24 && reading.allSatisfy { ch in
            let kind = classifyCharacter(ch)
            return kind == .hiragana || kind == .katakana || ch == "・"
        }
    }

    /// `漢字《ふりがな》` 形式のルビ注釈を検出し、読み仮名リストとルビ除去済み本文を返す。
    ///
    /// 【业务意图】：防止 Ruby 注音假名稀释汉字率统计，同时提取确切的汉字读音供摩尔计算使用。
    /// 【边界条件】：遇到不成对的 `《` 时保守保留原文，防止截断用户正文。
    /// 【副作用说明】：纯函数无副作用。
    public static func stripRubyAnnotations(from text: String) -> RubyStrippedText {
        guard text.contains("《") else {
            return RubyStrippedText(plainText: text, annotations: [])
        }
        var output = String()
        output.reserveCapacity(text.count)
        var annotations: [ExtractedRubyAnnotation] = []
        var idx = text.startIndex

        while idx < text.endIndex {
            let ch = text[idx]
            if ch == "《" {
                let afterOpen = text.index(after: idx)
                if let closeIdx = text[afterOpen...].firstIndex(of: "》") {
                    let reading = String(text[afterOpen..<closeIdx])
                    // ルビの中身が概ね仮名（「・」を含む複合読み可）かつ妥当な長さの場合のみ剥離
                    if isValidRubyReading(reading) {
                        // 直前の漢字群またはベース語を特定
                        let base = trailingRubyBase(in: output)
                        let utf16Loc = output.utf16.count
                        annotations.append(
                            ExtractedRubyAnnotation(
                                baseText: base,
                                reading: reading,
                                utf16Location: max(0, utf16Loc - base.utf16.count)
                            )
                        )
                        idx = text.index(after: closeIdx)
                        continue
                    }
                }
            }
            output.append(ch)
            idx = text.index(after: idx)
        }
        return RubyStrippedText(plainText: output, annotations: annotations)
    }

    /// 直前に書かれた漢字連（または｜区切り直後の語）をルビ対象語として抽出する。
    private static func trailingRubyBase(in text: String) -> String {
        var collected: [Character] = []
        for ch in text.reversed() {
            if ch == "｜" || ch == "|" {
                break
            }
            let kind = classifyCharacter(ch)
            if kind == .kanji || (collected.isEmpty == false && (kind == .hiragana || kind == .katakana)) {
                if kind == .kanji {
                    collected.append(ch)
                } else {
                    break
                }
            } else {
                break
            }
        }
        return String(collected.reversed())
    }

    /// Markdown の装飾記号（見出し `#`、箇条書き `- `、強調 `**`、引用 `> `、コードバッククォート）を計測用に除去する。
    ///
    /// 【业务意图】：避免 Markdown 排版符号污染句子长度、字符总数和汉字占比统计。
    /// 【边界条件】：保留括弧「」『』与正文内的连字符和数学符号，只剥离行首与成对格式标记。
    /// 【副作用说明】：纯函数无副作用。
    public static func stripMarkdownDecorations(from text: String) -> String {
        guard !text.isEmpty else { return "" }
        let lines = text.components(separatedBy: .newlines)
        var cleanedLines: [String] = []
        cleanedLines.reserveCapacity(lines.count)

        for rawLine in lines {
            var line = rawLine
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            // 見出し記号の除去 (#, ##, ### ...)
            if trimmed.hasPrefix("#") {
                var dropCount = 0
                for c in trimmed {
                    if c == "#" { dropCount += 1 } else { break }
                }
                if dropCount > 0 && dropCount <= 6 {
                    let rest = trimmed.dropFirst(dropCount)
                    if rest.first == " " || rest.first == "　" || rest.isEmpty {
                        line = String(rest).trimmingCharacters(in: .whitespaces)
                    }
                }
            } else if trimmed.hasPrefix("> ") {
                line = String(trimmed.dropFirst(2))
            } else if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") || trimmed.hasPrefix("・") {
                if trimmed.hasPrefix("・") {
                    line = String(trimmed.dropFirst(1)).trimmingCharacters(in: .whitespaces)
                } else {
                    line = String(trimmed.dropFirst(2)).trimmingCharacters(in: .whitespaces)
                }
            }

            // インライン装飾 `**`, `__`, `` ` `` の除去
            line = line
                .replacingOccurrences(of: "**", with: "")
                .replacingOccurrences(of: "__", with: "")
                .replacingOccurrences(of: "`", with: "")
            cleanedLines.append(line)
        }

        return cleanedLines.joined(separator: "\n")
    }

    // MARK: - 4. 文字脚本ヒストグラム・漢字密度計算

    /// テキスト全体の文字脚本ヒストグラムと漢字率を算出する。
    ///
    /// 【业务意图】：精确计算日本语文本的汉字占比与高阶汉字比例，以对应不同听众的易读性门槛。
    /// 【边界条件】：空文字列はすべての項目が 0 の `ScriptHistogram` を返しゼロ除算を行わない。
    /// 【副作用说明】：纯函数无副作用。
    public static func analyzeHistogram(in text: String, stripMarkdownAndRuby: Bool = true) -> ScriptHistogram {
        guard !text.isEmpty else { return ScriptHistogram() }

        let workingText: String
        if stripMarkdownAndRuby {
            let rubyCleaned = stripRubyAnnotations(from: text).plainText
            workingText = stripMarkdownDecorations(from: rubyCleaned)
        } else {
            workingText = text
        }

        var total = 0
        var kanji = 0
        var hiragana = 0
        var katakana = 0
        var alphabet = 0
        var digit = 0
        var punctuation = 0
        var whitespace = 0
        var symbol = 0
        var nonElementaryKanji = 0
        var previous: JapaneseScriptKind?

        for ch in workingText {
            total += 1
            let kind = classifyCharacter(ch, previousScript: previous)
            switch kind {
            case .kanji:
                kanji += 1
                if ch != "々" && ch != "〇" && !isElementaryKanji(ch) {
                    nonElementaryKanji += 1
                }
            case .hiragana:
                hiragana += 1
            case .katakana:
                katakana += 1
            case .alphabet:
                alphabet += 1
            case .digit:
                digit += 1
            case .punctuation:
                punctuation += 1
            case .whitespace:
                whitespace += 1
            case .symbol:
                symbol += 1
            }
            previous = kind
        }

        let contentCount = kanji + hiragana + katakana + alphabet + digit
        return ScriptHistogram(
            totalCharacters: total,
            contentCharacters: contentCount,
            kanjiCount: kanji,
            hiraganaCount: hiragana,
            katakanaCount: katakana,
            alphabetCount: alphabet,
            digitCount: digit,
            punctuationCount: punctuation,
            whitespaceCount: whitespace,
            symbolCount: symbol,
            nonElementaryKanjiCount: nonElementaryKanji
        )
    }

    /// テキストの標準漢字密度（実質文字中の漢字割合 0.0〜1.0）を返す。
    ///
    /// 【业务意图】：对外提供直接的汉字率查询接口。
    /// 【边界条件】：空字符串或纯标点字符串返回 `0.0`。
    /// 【副作用说明】：纯函数无副作用。
    public static func kanjiDensity(in text: String) -> Double {
        analyzeHistogram(in: text, stripMarkdownAndRuby: true).kanjiRatio
    }

    // MARK: - 5. 日本語括弧感知・高精度文分割エンジン

    /// 「」『』（）等の入れ子括弧内の句点を誤分割しない日本語断句エンジン。
    ///
    /// 【业务意图】：将日文讲解稿切分为语义完整的句子单元，避免引用括弧内的句号导致误判短句或切碎因果链。
    /// 【边界条件】：
    /// 1. 遇到未闭合的孤立括弧时，在连续空行或超过 280 字安全阈值后强制回收闭合，防止整篇文章粘连成一句。
    /// 2. 正确识别小数点（3.14）与英字缩写（Ver.1、e.g.），不把半角小数点误判为句尾。
    /// 3. 保留连续句尾符号（！？、。」）于同一句末尾。
    /// 【副作用说明】：纯函数无副作用。
    public static func segmentSentences(in text: String) -> [JapaneseSentenceSegment] {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return []
        }

        var segments: [JapaneseSentenceSegment] = []
        var bracketStack: [Character] = []
        var sentenceStart = text.startIndex
        var idx = text.startIndex
        var charsSinceBracketPush = 0

        func flushSentence(upTo endIndex: String.Index, endedWithDelimiter: Bool, balanced: Bool) {
            guard sentenceStart < endIndex else { return }
            let rawSlice = String(text[sentenceStart..<endIndex])
            let trimmed = rawSlice.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                sentenceStart = endIndex
                return
            }

            let utf16Start = text.utf16.distance(from: text.startIndex, to: sentenceStart)
            let utf16Len = text.utf16.distance(from: sentenceStart, to: endIndex)
            let hist = analyzeHistogram(in: trimmed, stripMarkdownAndRuby: true)
            let mora = countMorae(in: trimmed)

            segments.append(
                JapaneseSentenceSegment(
                    id: segments.count,
                    text: rawSlice,
                    trimmedText: trimmed,
                    utf16Start: utf16Start,
                    utf16Length: utf16Len,
                    characterCount: trimmed.count,
                    contentCharacterCount: hist.contentCharacters,
                    moraCount: mora,
                    endedWithDelimiter: endedWithDelimiter,
                    hasBalancedBrackets: balanced
                )
            )
            sentenceStart = endIndex
        }

        while idx < text.endIndex {
            let ch = text[idx]

            // 対称型二重引用符の扱い
            if ch == "\"" || ch == "'" {
                if let last = bracketStack.last, last == ch {
                    bracketStack.removeLast()
                    charsSinceBracketPush = 0
                } else {
                    bracketStack.append(ch)
                    charsSinceBracketPush = 0
                }
                idx = text.index(after: idx)
                continue
            }

            // 開き括弧プッシュ
            if let expectedClose = bracketPairs[ch] {
                // 半角括弧が入れ子深すぎにならないよう上限保護
                if bracketStack.count < 8 {
                    bracketStack.append(expectedClose)
                    charsSinceBracketPush = 0
                }
                idx = text.index(after: idx)
                continue
            }

            // 閉じ括弧ポップ
            if closingBrackets.contains(ch) {
                if let matchPos = bracketStack.lastIndex(of: ch) {
                    bracketStack.removeSubrange(matchPos..<bracketStack.endIndex)
                    charsSinceBracketPush = 0
                }
                // 直前が句点等で、閉じ括弧の直後が改行またはスペースなし継続でない場合でもここではまだ切り離さず次の文字を確認
                idx = text.index(after: idx)
                continue
            }

            if !bracketStack.isEmpty {
                charsSinceBracketPush += 1
            }

            // 改行処理：段落改行や見出し・箇条書きの区切りとして文を閉じる
            if ch == "\n" || ch == "\r" {
                let nextIdx = text.index(after: idx)
                let currentSlice = text[sentenceStart..<idx].trimmingCharacters(in: .whitespaces)
                // 未閉括弧の緊急リセット（段落またぎ）
                let wasBalanced = bracketStack.isEmpty
                if !currentSlice.isEmpty {
                    let isDoubleNewline = (nextIdx < text.endIndex && text[nextIdx] == "\n")
                    if isDoubleNewline || !wasBalanced && charsSinceBracketPush > 120 || wasBalanced {
                        if isDoubleNewline || !wasBalanced {
                            bracketStack.removeAll()
                            charsSinceBracketPush = 0
                        }
                        flushSentence(upTo: nextIdx, endedWithDelimiter: false, balanced: wasBalanced)
                    }
                } else {
                    sentenceStart = nextIdx
                }
                idx = nextIdx
                continue
            }

            // 括弧の深さが 0（または閉じ忘れ安全閾値超過）の場合のみ文末判定を実施
            let canBreak = bracketStack.isEmpty || charsSinceBracketPush > 280
            if canBreak && isSentenceEndMarker(at: idx, in: text) {
                if !bracketStack.isEmpty {
                    bracketStack.removeAll()
                    charsSinceBracketPush = 0
                }
                // 連続する終端記号（！？、！！）および直後の閉じ括弧「」』）を文末に同梱
                var endIdx = text.index(after: idx)
                while endIdx < text.endIndex {
                    let lookahead = text[endIdx]
                    if lookahead == "。" || lookahead == "！" || lookahead == "？" ||
                        lookahead == "!" || lookahead == "?" || closingBrackets.contains(lookahead) {
                        endIdx = text.index(after: endIdx)
                    } else if lookahead == " " || lookahead == "　" {
                        endIdx = text.index(after: endIdx)
                    } else {
                        break
                    }
                }
                flushSentence(upTo: endIdx, endedWithDelimiter: true, balanced: true)
                idx = endIdx
                continue
            }

            idx = text.index(after: idx)
        }

        if sentenceStart < text.endIndex {
            flushSentence(upTo: text.endIndex, endedWithDelimiter: false, balanced: bracketStack.isEmpty)
        }

        return segments
    }

    private static func isSentenceEndMarker(at index: String.Index, in text: String) -> Bool {
        let ch = text[index]
        if ch == "。" || ch == "！" || ch == "？" || ch == "!" || ch == "?" {
            return true
        }
        guard ch == "." else { return false }

        // 小数点ガード (例: 3.14)
        let nextIdx = text.index(after: index)
        if index > text.startIndex && nextIdx < text.endIndex {
            let prev = text[text.index(before: index)]
            let next = text[nextIdx]
            if prev.isNumber && next.isNumber {
                return false
            }
            if prev.isASCII && prev.isLetter && next.isASCII && next.isLetter {
                // ドメイン・短縮 (e.g., node.js)
                return false
            }
        }

        // 代表的英略語ガード
        let prefixSlice = String(text[..<index])
        for abbr in nonSentencePeriodSuffixes {
            if prefixSlice.hasSuffix(abbr) {
                return false
            }
        }
        return true
    }

    // MARK: - 6. 日本語モーラ（拍）カウント・音韻解析エンジン

    /// 日本語の音韻規則（拗音結合・促音「っ」・撥音「ん」・長音「ー」・漢字音訓推定・英字略語読み）に基づきモーラ数を算出する。
    ///
    /// 【业务意图】：精准计算日语口述或文本朗读的拍数（Mora），驱动 60 秒口述训练语速（MPM）评估。
    /// 【边界条件】：
    /// - `きょ/しゃ/てぃ/ふぁ` 等拗音・外来音组合仅计 1 拍；
    /// - 促音 `っ/ッ`、拨音 `ん/ン`、长音 `ー` 与助数词 `ヶ/ヵ` 各独立计 1 拍；
    /// - 标注了 `《ふりがな》` 的汉字词精确采用注音拍数；
    /// - 空串返回 0。
    /// 【副作用说明】：纯函数无副作用。
    public static func countMorae(in text: String) -> Int {
        analyzeMorae(in: text).totalMorae
    }

    /// テキストのモーラ内訳および指定録音時間に対する話速（MPM: Morae Per Minute）を解析する。
    ///
    /// 【业务意图】：不仅输出总拍数，还拆分假名/汉字/英数字各部分贡献，并在提供时长时给出日语口述节奏评价。
    /// 【边界条件】：`durationSeconds` 为空或 `<= 0.5` 秒时不计算 MPM，返回标准语速预估时长。
    /// 【副作用说明】：纯函数无副作用。
    public static func analyzeMorae(in text: String, durationSeconds: Double? = nil) -> MoraAnalysisResult {
        guard !text.isEmpty else {
            return MoraAnalysisResult(
                totalMorae: 0,
                kanaMorae: 0,
                kanjiEstimatedMorae: 0,
                acronymAndDigitMorae: 0,
                moraePerMinute: 0,
                paceAssessmentLabel: "発話データがまだありません"
            )
        }

        // ルビが振られた箇所は「漢字＋《よみ》」を「よみ」へ置換して正確なモーラを計測する
        let resolvedText = expandRubyForMoraCounting(text)
        let normalized = normalizeTextForAnalysis(resolvedText)

        var kanaMorae = 0
        var kanjiMorae = 0
        var acronymDigitMorae = 0
        var previousScalar: UnicodeScalar?
        var previousKind: JapaneseScriptKind?

        let scalars = Array(normalized.unicodeScalars)
        var i = 0
        while i < scalars.count {
            let scalar = scalars[i]
            let ch = Character(scalar)
            let kind = classifyScalar(scalar, previousScript: previousKind)

            switch kind {
            case .hiragana, .katakana:
                // 拗音などの小書き仮名は直前音節と融合可能なら +0 モーラ
                if combiningSmallKanaSet.contains(scalar),
                   let prev = previousScalar,
                   combinableOnsetKanaSet.contains(prev) {
                    // ただし「いぇ/イェ」「てぃ/ティ」等の正当な結合をすでにカバー済み
                    kanaMorae += 0
                } else {
                    // 通常の仮名、促音(っ/ッ)、撥音(ん/ン)、長音(ー)、助数詞(ヶ/ヵ)はいずれも 1 モーラ
                    kanaMorae += 1
                }
                previousScalar = scalar
                previousKind = kind

            case .kanji:
                if ch == "々" {
                    // 畳語記号は直前漢字と同等の拍（標準2拍）
                    kanjiMorae += 2
                } else if let known = commonKanjiMoraLookup[ch] {
                    kanjiMorae += known
                } else {
                    // 一般的な音読み漢字の平均（約1.85拍 -> 連語内で交互に2/2/1相当となるよう位置で丸め）
                    kanjiMorae += (i % 5 == 0) ? 1 : 2
                }
                previousScalar = scalar
                previousKind = kind

            case .alphabet:
                // 連続する英字塊を切り出して「大文字略語」か「通常英単語」かでモーラを推定
                var end = i
                var letters: [Character] = []
                while end < scalars.count {
                    let s = scalars[end]
                    let k = classifyScalar(s)
                    if k == .alphabet {
                        letters.append(Character(s))
                        end += 1
                    } else {
                        break
                    }
                }
                let word = String(letters)
                let uppercaseCount = letters.filter { $0.isUppercase }.count
                if letters.count <= 6 && uppercaseCount >= max(1, letters.count - 1) {
                    // 技術略語（ACID, PKI, TTL 等）はアルファベット1文字ずつ発音
                    for letter in letters {
                        let upper = Character(letter.uppercased())
                        acronymDigitMorae += letterMoraMap[upper] ?? 2
                    }
                } else {
                    acronymDigitMorae += estimateEnglishWordMorae(word)
                }
                previousScalar = scalars[end - 1]
                previousKind = .alphabet
                i = end
                continue

            case .digit:
                acronymDigitMorae += digitMoraMap[ch] ?? 2
                previousScalar = scalar
                previousKind = kind

            case .punctuation, .whitespace, .symbol:
                previousScalar = nil
                previousKind = kind
            }

            i += 1
        }

        let total = kanaMorae + kanjiMorae + acronymDigitMorae
        let mpm: Double
        if let duration = durationSeconds, duration > 0.5 {
            mpm = (Double(total) / duration) * 60.0
        } else {
            mpm = 0
        }

        let paceLabel: String
        if mpm == 0 {
            paceLabel = "目安 \(Int(ceil(Double(total) / 5.2)))秒（標準310拍/分換算）"
        } else if mpm < 210 {
            paceLabel = "ゆっくり丁寧（噛み砕き型）"
        } else if mpm <= 360 {
            paceLabel = "聴き取りやすい理想テンポ"
        } else if mpm <= 430 {
            paceLabel = "やや早口（要点間の間を意識）"
        } else {
            paceLabel = "早口すぎ（専門語を急いで通過傾向）"
        }

        return MoraAnalysisResult(
            totalMorae: total,
            kanaMorae: kanaMorae,
            kanjiEstimatedMorae: kanjiMorae,
            acronymAndDigitMorae: acronymDigitMorae,
            moraePerMinute: mpm,
            paceAssessmentLabel: paceLabel
        )
    }

    private static func expandRubyForMoraCounting(_ text: String) -> String {
        let stripped = stripRubyAnnotations(from: text)
        guard !stripped.annotations.isEmpty else { return text }

        // 注釈がある場合はベース語をルビ文字列へ差し替え、モーラ精度を最大化する
        // 後ろから置換せず、順次再構築してインデックスずれを防ぐ
        var result = String()
        result.reserveCapacity(text.count)
        var idx = text.startIndex
        while idx < text.endIndex {
            let ch = text[idx]
            if ch == "《" {
                let afterOpen = text.index(after: idx)
                if let closeIdx = text[afterOpen...].firstIndex(of: "》") {
                    let reading = String(text[afterOpen..<closeIdx])
                    if isValidRubyReading(reading) {
                        // result の末尾漢字列を削除し、代わりに reading を挿入
                        let base = trailingRubyBase(in: result)
                        if !base.isEmpty {
                            result.removeLast(base.count)
                        }
                        if result.last == "｜" || result.last == "|" {
                            result.removeLast()
                        }
                        result.append(reading)
                        idx = text.index(after: closeIdx)
                        continue
                    }
                }
            }
            result.append(ch)
            idx = text.index(after: idx)
        }
        return result
    }

    private static func estimateEnglishWordMorae(_ word: String) -> Int {
        let lower = word.lowercased()
        let vowels: Set<Character> = ["a", "e", "i", "o", "u", "y"]
        var vowelGroups = 0
        var prevVowel = false
        for ch in lower {
            let isV = vowels.contains(ch)
            if isV && !prevVowel {
                vowelGroups += 1
            }
            prevVowel = isV
        }
        let syllables = max(1, vowelGroups)
        // 日本語カタカナ発音では英語の1音節が概ね 1.7〜2 モーラに展開される
        return max(2, Int((Double(syllables) * 1.8).rounded()))
    }
}
