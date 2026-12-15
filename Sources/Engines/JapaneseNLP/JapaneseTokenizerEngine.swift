import Foundation
import NaturalLanguage

/// 【职责说明】：标识日语分词引擎为每个词汇赋予的语言学与费曼教学领域标签。
/// 【设计模式】：值对象枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum TokenDomainTag: String, Codable, Hashable, Sendable {
    /// 普通日常词汇（平假名、基础动词/形容词/助词等）。
    case plainWord
    /// 3字及以上的复合抽象汉语（候选専門用語）。
    case compoundKango
    /// 専門領域で用いられる片仮名外来語（日常カタカナ語を除外）。
    case katakanaSpecialist
    /// 技術・学術分野の英字略語（ACID, TTL, PKI, COPD 等）。
    case technicalAcronym
    /// 日语因果、转折、条件或比喻逻辑连接词。
    case logicalConnector
    /// 虽为多字汉字或片假名但属日常高频词汇的豁免项。
    case everydayWhitelisted
    /// 标点、空白或独立符号。
    case punctuationOrSymbol
}

/// 【职责说明】：经过 `NLTagger` 与日语复合形态规则融合后的单个词法单元。
/// 【设计模式】：值对象 (Token Value Object)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 并发安全规范(`Sendable`)。
public struct JapaneseToken: Identifiable, Hashable, Sendable {
    public let id: Int
    public let surface: String
    public let lemma: String
    public let lexicalClassRaw: String
    public let scriptKind: JapaneseScriptKind
    public let domainTag: TokenDomainTag
    public let utf16Start: Int
    public let utf16Length: Int
    public let isAlreadyGlossed: Bool

    /// 构建单个日语词法单元值对象。
    ///
    /// 【业务意图】：记录分词表面形、词元原型、词性、文字脚本、领域标签及原文 UTF-16 范围。
    /// 【边界条件】：`utf16Start >= 0` 且 `utf16Length >= 0`。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        id: Int,
        surface: String,
        lemma: String,
        lexicalClassRaw: String,
        scriptKind: JapaneseScriptKind,
        domainTag: TokenDomainTag,
        utf16Start: Int,
        utf16Length: Int,
        isAlreadyGlossed: Bool = false
    ) {
        self.id = id
        self.surface = surface
        self.lemma = lemma
        self.lexicalClassRaw = lexicalClassRaw
        self.scriptKind = scriptKind
        self.domainTag = domainTag
        self.utf16Start = utf16Start
        self.utf16Length = utf16Length
        self.isAlreadyGlossed = isAlreadyGlossed
    }
}

/// 【职责说明】：一次日语文本分词、复合术语提取与自我释义上下文检查的完整输出报告。
/// 【设计模式】：值对象 (Analysis Snapshot)。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct TokenizationReport: Hashable, Sendable {
    public let normalizedText: String
    public let tokens: [JapaneseToken]
    public let compoundKangoTokens: [JapaneseToken]
    public let specialistKatakanaTokens: [JapaneseToken]
    public let technicalAcronymTokens: [JapaneseToken]
    public let logicalConnectorTokens: [JapaneseToken]
    public let unglossedTechnicalTokens: [JapaneseToken]

    /// 构建完整的日语分词与术语候选分析报告。
    ///
    /// 【业务意图】：汇总归一化文本、全量词元及按领域标签分类后的候选术语集合。
    /// 【边界条件】：默认参数全为空集合，适合空文本快速降级返回。
    /// 【副作用说明】：纯构造器无副作用。
    public init(
        normalizedText: String = "",
        tokens: [JapaneseToken] = [],
        compoundKangoTokens: [JapaneseToken] = [],
        specialistKatakanaTokens: [JapaneseToken] = [],
        technicalAcronymTokens: [JapaneseToken] = [],
        logicalConnectorTokens: [JapaneseToken] = [],
        unglossedTechnicalTokens: [JapaneseToken] = []
    ) {
        self.normalizedText = normalizedText
        self.tokens = tokens
        self.compoundKangoTokens = compoundKangoTokens
        self.specialistKatakanaTokens = specialistKatakanaTokens
        self.technicalAcronymTokens = technicalAcronymTokens
        self.logicalConnectorTokens = logicalConnectorTokens
        self.unglossedTechnicalTokens = unglossedTechnicalTokens
    }
}

/// 【职责说明】：结合 Apple `NaturalLanguage.NLTagger`（`.lexicalClass` 与 `.lemma`）与自定义日语形态规则的分词及专业术语候选提取引擎。
/// 【设计模式】：管道处理器 (Pipeline Processor) + 外观模式 (Facade)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 并发安全契约（每次调用局部创建 `NLTagger`，零共享可变状态）。
public final class JapaneseTokenizerEngine: Sendable {

    // MARK: - 日常複合漢字・日常カタカナ・日常略語の誤検知防止ホワイトリスト

    /// 3字以上の漢字語であっても子ども〜一般向けに自然に通じる日常語彙（用語逃げ誤爆を防ぐ）。
    private static let everydayCompoundKanjiWhitelist: Set<String> = [
        "小学生", "中学生", "高校生", "大学生", "幼稚園", "保育園", "小学校", "中学校", "高等学校",
        "図書館", "体育館", "運動場", "美術館", "博物館", "水族館", "動物園", "映画館", "遊園地",
        "自動車", "自転車", "新幹線", "飛行機", "高速道路", "横断歩道", "信号機", "交差点", "歩道橋",
        "駐車場", "郵便局", "市役所", "警察署", "消防署", "病院食", "薬局方", "自動販売機", "携帯電話",
        "冷蔵庫", "冷凍庫", "洗濯機", "掃除機", "電子レンジ", "炊飯器", "扇風機", "目覚まし時計", "腕時計",
        "天気予報", "交通機関", "日常生活", "家族全員", "お父さん", "お母さん", "おじいちゃん", "おばあちゃん",
        "お兄ちゃん", "お姉ちゃん", "友達", "先生方", "男の子", "女の子", "子ども達", "子供たち",
        "日曜日", "月曜日", "火曜日", "水曜日", "木曜日", "金曜日", "土曜日", "お正月", "誕生日", "夏休み",
        "冬休み", "春休み", "今日中", "今年中", "毎日朝", "朝ご飯", "昼ご飯", "晩ご飯", "お弁当", "お小遣い",
        "買い物", "一生懸命", "一所懸命", "日本中", "世界中", "日本全国", "東京駅", "改札口", "乗車券",
        "教科書", "参考書", "問題集", "時間割", "卒業式", "入学式", "運動会", "文化祭", "音楽会", "遠足日",
        "修学旅行", "家庭教師", "料理屋", "本屋さん", "花屋さん", "八百屋", "魚屋さん", "お医者さん", "看護師さん",
        "消防車", "救急車", "パトカー", "電車内", "満員電車", "通勤時間", "通学路", "待ち時間", "制限時間",
        "仕組み", "考え方", "やり方", "話し方", "見分け方", "使い方", "作り方", "動き方", "決め方", "まとめ方",
        "落とし穴", "思い違い", "勘違い", "手抜き", "先送り", "裏返し", "引き換え", "順番待ち", "通り道",
        "一人前", "二人三脚", "二人組", "三人組", "十人十色", "半分以上", "最初期", "最後尾", "真ん中",
        "手元資金", "持ち物", "預かり証", "身分証", "領収書", "請求書", "注文書", "説明書", "案内所", "窓口係",
        "共通点", "出発点", "問題点", "注意点", "出来事", "持ち主", "受け取り", "取り組み", "話し合い", "助け合い",
        "人間関係", "信頼関係", "交通整理", "部屋分け", "片付け", "引き出し", "ゴミ袋", "空き箱", "水道管", "排水口",
        "冷蔵庫", "食料品", "日用品", "文房具", "買い物袋", "貯金箱", "お財布", "通帳", "定期券", "割引券",
        "身勝手", "相手方", "行き先", "置き場所", "見回り", "早起き", "夜更かし", "お年玉", "夏祭り", "雪景色"
    ]

    /// 日常会話や比喩例えで頻出する一般的なカタカナ語（未知専門外来語としての誤検知を防ぐ）。
    private static let everydayKatakanaWhitelist: Set<String> = [
        "コーヒー", "コップ", "ガラス", "ノート", "メモ", "ペン", "ボールペン", "スマホ", "スマートフォン",
        "テレビ", "パソコン", "タブレット", "ラジオ", "カメラ", "ビデオ", "マイク", "スピーカー", "イヤホン",
        "ヘッドホン", "アプリ", "メール", "メッセージ", "ページ", "ボタン", "クリック", "タップ", "スイッチ",
        "ケーブル", "コンセント", "バッテリー", "電池", "テスト", "クイズ", "ゲーム", "スポーツ", "サッカー",
        "バス", "タクシー", "トラック", "バイク", "エレベーター", "エスカレーター", "ドア", "テーブル", "ベッド",
        "ソファ", "キッチン", "トイレ", "シャワー", "タオル", "ハンカチ", "ティッシュ", "シャンプー", "ホテル",
        "レストラン", "カフェ", "メニュー", "パン", "ケーキ", "ジュース", "ミルク", "バナナ", "リンゴ", "トマト",
        "サラダ", "カレー", "ラーメン", "スープ", "ステーキ", "ハンバーグ", "チーズ", "バター", "チョコレート",
        "アイスクリーム", "スーパー", "コンビニ", "デパート", "レジ", "レシート", "カード", "ポイント", "チケット",
        "プレゼント", "グループ", "チーム", "メンバー", "リーダー", "クラス", "ルール", "サイズ", "カラー",
        "デザイン", "イメージ", "バランス", "パターン", "チャンス", "スタート", "ストップ", "ゴール", "スピード",
        "パワー", "エネルギー", "リズム", "テンポ", "ヒント", "アイデア", "ステップ", "レベル", "ミス", "エラー",
        "トラブル", "チェック", "リスト", "マニュアル", "ファイル", "フォルダ", "コピー", "ペースト", "データ",
        "バケツ", "ホース", "スポンジ", "フィルター", "パイプ", "ポンプ", "タンク", "ダム", "バルブ", "ブレーキ",
        "アクセル", "ハンドル", "タイヤ", "エンジン", "ガソリン", "トンネル", "ベルトコンベア", "リモコン",
        "カレンダー", "スケジュール", "アルバイト", "バイト", "イベント", "パーティー", "クリスマス", "ペット",
        "ドラマ", "アニメ", "マンガ", "ピアノ", "ギター", "コンサート", "パスポート", "スーツケース", "シャツ",
        "ズボン", "コート", "スニーカー", "バッグ", "ポケット", "ブラシ", "プラス", "マイナス", "ゼロ", "パーセント",
        "メートル", "センチ", "キロ", "グラム", "リットル", "ミリ", "セット", "ペア", "ブロック", "コース",
        "ルート", "ライン", "マーク", "サイン", "シール", "ラベル", "ポスター", "チラシ", "ニュース", "ネット",
        "インターネット", "サイト", "リンク", "ホーム", "フロア", "マンション", "アパート", "ビル", "スタジオ",
        "センター", "コーナー", "スペース", "エリア", "ゾーン", "ジャンル", "タイプ", "スタイル", "モデル",
        "ケース", "ベース", "トータル", "シンプル", "クリア", "スムーズ", "リアルタイム", "オート", "フル"
    ]

    /// 専門略語と誤認しやすい一般的な英字略号・評価段階記号。
    private static let everydayAcronymWhitelist: Set<String> = [
        "OK", "NG", "NO", "YES", "TV", "CD", "DVD", "PC", "SNS", "QR", "ID", "AM", "PM",
        "VS", "NO1", "L0", "L1", "L2", "L3", "S1", "S2", "S3", "S4", "S5", "T0", "T1", "T2", "T3",
        "EX", "FAQ", "PR", "CM", "KM", "CM2", "KG", "ML", "MG", "HR"
    ]

    /// 複合漢語の末尾に付きやすく抽象名詞化しやすい接尾形態素。
    private static let kangoAbstractSuffixes: Set<String> = [
        "性", "化", "的", "率", "値", "額", "法", "権", "論", "学", "系", "症", "病",
        "説", "制", "度", "力", "量", "式", "費", "損", "益", "金", "債", "圧", "感",
        "反応", "機構", "処理", "制御", "責任", "制度", "現象", "効果", "構造", "状態",
        "原則", "法則", "理論", "定理", "分析", "計算", "管理", "指標", "条件", "要件",
        "障害", "不全", "疾患", "症候群", "政治", "体制", "改革", "戦争", "条約", "主義"
    ]

    /// 複合漢語の先頭に付きやすい限定・否定・度合い接頭辞。
    private static let kangoPrefixes: Set<Character> = [
        "非", "不", "未", "無", "再", "超", "反", "準", "擬", "多", "単", "過", "高", "低", "最", "極", "重", "軽", "総", "純"
    ]

    /// 直近の文脈に「自分で噛み砕いて説明し直した」ことを示す言い換え指標。
    private static let inlineGlossMarkers: [String] = [
        "とは", "というのは", "っていうのは", "つまり", "すなわち", "言い換えると",
        "言い換えれば", "平たく言うと", "平たく言えば", "わかりやすく言うと",
        "簡単に言うと", "要するに", "のこと", "という意味", "という仕組み", "というルール",
        "という性質", "という状態", "のようなもの", "みたいなもの", "に例えると", "たとえば"
    ]

    /// 日本語の論理接続詞・談話標識セット（`CausalAndBoundaryScanner` とも整合）。
    private static let logicalConnectorSet: Set<String> = [
        "なぜなら", "そのため", "したがって", "ゆえに", "よって", "その結果", "結果として",
        "つまり", "すなわち", "言い換えると", "要するに", "ただし", "しかし", "一方で",
        "ところが", "反面", "逆に", "たとえば", "例えば", "さらに", "しかも", "あるいは",
        "それゆえ", "だからこそ", "というのも", "ちなみに", "要は", "まずは"
    ]

    private let registry: DisciplineLexiconRegistry

    /// 使用默认或注入的学科词典注册表初始化日语分词引擎。
    ///
    /// 【业务意图】：支持依赖注入以便在单测或定制领域词包场景下替换术语查重依赖，消除对全局单例的硬编码耦合。
    /// 【边界条件】：默认使用 `DisciplineLexiconRegistry.shared` 不可变只读实例。
    /// 【副作用说明】：纯构造器无副作用。
    public init(registry: DisciplineLexiconRegistry = .shared) {
        self.registry = registry
    }

    // MARK: - 公開解析 API

    /// 入力された日本語テキストを形態素解析＋複合専門語抽出＋自己釈義コンテキスト判定にかけて構造化レポートを返す。
    ///
    /// 【业务意图】：结合 Apple `NLTagger` 词性标注与日语专业复合词合成规则，准确分离出未做平易翻译的复合汉字、片假名外来语与英文字母缩略语。
    /// 【边界条件】：
    /// 1. 每次调用局部构造 `NLTagger` 实例，严禁共享可变状态；
    /// 2. 空串或纯空白直接返回空的 `TokenizationReport`；
    /// 3. 准确计算 UTF-16 字符范围，保障在包含 Emoji 或混合半全角字符时不越界。
    /// 【副作用说明】：纯函数无副作用。
    public func tokenize(_ text: String, discipline: StudyDiscipline? = nil) -> TokenizationReport {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return TokenizationReport()
        }

        let normalized = JapaneseScriptClassifier.normalizeTextForAnalysis(text)
        let tagger = NLTagger(tagSchemes: [.lexicalClass, .lemma])
        tagger.string = normalized
        let fullRange = normalized.startIndex..<normalized.endIndex
        tagger.setLanguage(.japanese, range: fullRange)

        /// 【职责说明】：记录 `NLTagger` 单次枚举产出的原始词法切片与脚本类别。
        /// 【设计模式】：内部临时值对象。
        /// 【设计原则】：遵循单一职责原则(SRP)。
        struct RawTagToken {
            let surface: String
            let lemma: String
            let lexicalClassRaw: String
            let range: Range<String.Index>
            let script: JapaneseScriptKind
        }

        var rawTokens: [RawTagToken] = []
        tagger.enumerateTags(in: fullRange, unit: .word, scheme: .lexicalClass, options: [.omitWhitespace]) { tag, tokenRange in
            let surface = String(normalized[tokenRange])
            let lemmaTag = tagger.tag(at: tokenRange.lowerBound, unit: .word, scheme: .lemma).0
            let lemma = lemmaTag?.rawValue ?? surface
            let lexClass = tag?.rawValue ?? "Other"
            let script = dominantScript(of: surface)
            rawTokens.append(
                RawTagToken(
                    surface: surface,
                    lemma: lemma,
                    lexicalClassRaw: lexClass,
                    range: tokenRange,
                    script: script
                )
            )
            return true
        }

        // 1. NLTagger による接続詞・一般語トークン生成と、隣接する漢字名詞の複合語統合候補収集
        var mergedSpans: [(surface: String, lemma: String, lexClass: String, script: JapaneseScriptKind, range: Range<String.Index>, domainTag: TokenDomainTag)] = []
        var occupiedUTF16 = Array(repeating: false, count: normalized.utf16.count)

        func markOccupied(_ range: Range<String.Index>) {
            let start = normalized.utf16.distance(from: normalized.startIndex, to: range.lowerBound)
            let len = normalized.utf16.distance(from: range.lowerBound, to: range.upperBound)
            guard start >= 0, len > 0, start + len <= occupiedUTF16.count else { return }
            for i in start..<(start + len) {
                occupiedUTF16[i] = true
            }
        }

        func isRangeOccupied(_ range: Range<String.Index>) -> Bool {
            let start = normalized.utf16.distance(from: normalized.startIndex, to: range.lowerBound)
            let len = normalized.utf16.distance(from: range.lowerBound, to: range.upperBound)
            guard start >= 0, len > 0, start + len <= occupiedUTF16.count else { return true }
            for i in start..<(start + len) {
                if occupiedUTF16[i] { return true }
            }
            return false
        }

        // Pass A: NLTagger 隣接複合漢語の結合 (「不法」「行為」「責任」 -> 「不法行為責任」)
        var idx = 0
        while idx < rawTokens.count {
            let current = rawTokens[idx]
            if isKangoMergeCandidate(surface: current.surface, lexClass: current.lexicalClassRaw, script: current.script) {
                var endIdx = idx
                var combinedEnd = current.range.upperBound
                var pieceCount = 1

                while endIdx + 1 < rawTokens.count {
                    let next = rawTokens[endIdx + 1]
                    // 元のテキスト上で隙間なく隣接している場合のみ結合
                    if combinedEnd == next.range.lowerBound &&
                        isKangoMergeCandidate(surface: next.surface, lexClass: next.lexicalClassRaw, script: next.script) {
                        combinedEnd = next.range.upperBound
                        endIdx += 1
                        pieceCount += 1
                    } else {
                        break
                    }
                }

                let mergedRange = current.range.lowerBound..<combinedEnd
                let mergedSurface = String(normalized[mergedRange])
                if pieceCount > 1 || mergedSurface.count >= 3 {
                    let tag = classifyCompoundKango(mergedSurface, discipline: discipline)
                    if tag == .compoundKango || tag == .everydayWhitelisted {
                        mergedSpans.append((mergedSurface, mergedSurface, "Noun", .kanji, mergedRange, tag))
                        markOccupied(mergedRange)
                        idx = endIdx + 1
                        continue
                    }
                }
            }
            idx += 1
        }

        // Pass B: 連続する漢字塊の直接走査（NLTaggerが動詞語幹や接辞として取りこぼした3字以上の漢字語を補完）
        extractContiguousKanjiRuns(in: normalized).forEach { range in
            if !isRangeOccupied(range) {
                // 送り仮名を1〜2文字含めて日常複合語ホワイトリストに一致する場合（例：「順番待ち」「受け取り」）は除外
                var extendedRange: Range<String.Index>?
                for extra in 1...2 {
                    if let extEnd = normalized.index(range.upperBound, offsetBy: extra, limitedBy: normalized.endIndex) {
                        let candidate = String(normalized[range.lowerBound..<extEnd])
                        if Self.everydayCompoundKanjiWhitelist.contains(candidate) {
                            extendedRange = range.lowerBound..<extEnd
                            break
                        }
                    }
                }
                if let ext = extendedRange, !isRangeOccupied(ext) {
                    let extSurface = String(normalized[ext])
                    mergedSpans.append((extSurface, extSurface, "Noun", .kanji, ext, .everydayWhitelisted))
                    markOccupied(ext)
                    return
                }

                // NLTagger が「漢字＋送り仮名」の1語（例：「待ち」「取り」「違い」）として認識した部分を途中で切り裂かない
                var effectiveEnd = range.upperBound
                if let lastCharIdx = normalized.index(effectiveEnd, offsetBy: -1, limitedBy: range.lowerBound),
                   let overlappingToken = rawTokens.first(where: {
                       $0.range.lowerBound <= lastCharIdx && $0.range.upperBound > range.upperBound
                   }) {
                    let tailSlice = normalized[range.upperBound..<overlappingToken.range.upperBound]
                    if tailSlice.allSatisfy({ JapaneseScriptClassifier.classifyCharacter($0) == .hiragana }) {
                        effectiveEnd = overlappingToken.range.lowerBound
                    }
                }

                guard effectiveEnd > range.lowerBound else { return }
                let effectiveRange = range.lowerBound..<effectiveEnd
                let surface = String(normalized[effectiveRange])
                if surface.count >= 3 && !isRangeOccupied(effectiveRange) {
                    let tag = classifyCompoundKango(surface, discipline: discipline)
                    mergedSpans.append((surface, surface, "Noun", .kanji, effectiveRange, tag))
                    markOccupied(effectiveRange)
                }
            }
        }

        // Pass C: 専門片仮名外来語の抽出（中黒「・」で繋がれた複合カタカナ語も含む）
        extractKatakanaCompounds(in: normalized).forEach { range in
            if !isRangeOccupied(range) {
                let surface = String(normalized[range])
                let cleanForWhitelist = surface.replacingOccurrences(of: "・", with: "")
                let isEveryday = Self.everydayKatakanaWhitelist.contains(surface) ||
                    Self.everydayKatakanaWhitelist.contains(cleanForWhitelist)
                let tag: TokenDomainTag = isEveryday ? .everydayWhitelisted : .katakanaSpecialist
                mergedSpans.append((surface, surface, "Noun", .katakana, range, tag))
                markOccupied(range)
            }
        }

        // Pass D: 英字技術略語（ACID, TTL, PKI, SpO2, B/S, OAuth 等）の抽出
        extractTechnicalAcronyms(in: normalized, discipline: discipline).forEach { range in
            if !isRangeOccupied(range) {
                let surface = String(normalized[range])
                mergedSpans.append((surface, surface.uppercased(), "Noun", .alphabet, range, .technicalAcronym))
                markOccupied(range)
            }
        }

        // Pass E: 未占有の NLTagger 基本トークン（論理接続詞・一般語・句読点）を合流
        for raw in rawTokens {
            if !isRangeOccupied(raw.range) {
                let domainTag: TokenDomainTag
                if raw.script == .punctuation || raw.script == .symbol || raw.script == .whitespace {
                    domainTag = .punctuationOrSymbol
                } else if Self.logicalConnectorSet.contains(raw.surface) || raw.lexicalClassRaw == NLTag.conjunction.rawValue {
                    domainTag = .logicalConnector
                } else {
                    domainTag = .plainWord
                }
                mergedSpans.append((raw.surface, raw.lemma, raw.lexicalClassRaw, raw.script, raw.range, domainTag))
            }
        }

        // 位置順にソートし、各専門候補トークンが近傍で自己釈義されているか判定する
        mergedSpans.sort { $0.range.lowerBound < $1.range.lowerBound }

        var finalTokens: [JapaneseToken] = []
        finalTokens.reserveCapacity(mergedSpans.count)

        for (index, item) in mergedSpans.enumerated() {
            let utf16Start = normalized.utf16.distance(from: normalized.startIndex, to: item.range.lowerBound)
            let utf16Length = normalized.utf16.distance(from: item.range.lowerBound, to: item.range.upperBound)
            let isTechnicalCandidate = item.domainTag == .compoundKango ||
                item.domainTag == .katakanaSpecialist ||
                item.domainTag == .technicalAcronym
            let glossed = isTechnicalCandidate ? isRangeAlreadyGlossed(item.range, in: normalized) : false

            finalTokens.append(
                JapaneseToken(
                    id: index,
                    surface: item.surface,
                    lemma: item.lemma,
                    lexicalClassRaw: item.lexClass,
                    scriptKind: item.script,
                    domainTag: item.domainTag,
                    utf16Start: utf16Start,
                    utf16Length: utf16Length,
                    isAlreadyGlossed: glossed
                )
            )
        }

        let kango = finalTokens.filter { $0.domainTag == .compoundKango }
        let katakana = finalTokens.filter { $0.domainTag == .katakanaSpecialist }
        let acronyms = finalTokens.filter { $0.domainTag == .technicalAcronym }
        let connectors = finalTokens.filter { $0.domainTag == .logicalConnector }
        let unglossed = finalTokens.filter {
            ($0.domainTag == .compoundKango || $0.domainTag == .katakanaSpecialist || $0.domainTag == .technicalAcronym) &&
                !$0.isAlreadyGlossed
        }

        return TokenizationReport(
            normalizedText: normalized,
            tokens: finalTokens,
            compoundKangoTokens: kango,
            specialistKatakanaTokens: katakana,
            technicalAcronymTokens: acronyms,
            logicalConnectorTokens: connectors,
            unglossedTechnicalTokens: unglossed
        )
    }

    /// 対象範囲の前後文脈で学習者がすでに「〜とは〜のこと／つまり〜」と平易に言い換え解説しているか判定する。
    ///
    /// 【业务意图】：避免对“明确出现术语名但立刻用白话解释清楚”的优质费曼讲稿误报「用語逃げ」。
    /// 【边界条件】：仅在当前句子及紧邻后文小窗口内（前 36 字不跨句末「。！？\n\n」、后 56 字不跨空行）检索日常化引导标志词与实质平易释义；仅挂「いわゆる」或空洞标记不判为已解释。
    /// 【副作用说明】：纯函数无副作用。
    public func isRangeAlreadyGlossed(_ range: Range<String.Index>, in text: String) -> Bool {
        // 前方 36 文字（不跨句）・後方 56 文字（不跨空行）ウィンドウを構築
        let lookBehindStart = text.index(range.lowerBound, offsetBy: -36, limitedBy: text.startIndex) ?? text.startIndex
        let lookAheadEnd = text.index(range.upperBound, offsetBy: 56, limitedBy: text.endIndex) ?? text.endIndex

        let afterSliceRaw = String(text[range.upperBound..<lookAheadEnd])
        let afterParagraph = afterSliceRaw.components(separatedBy: "\n\n").first ?? afterSliceRaw
        let afterSlice = afterParagraph.components(separatedBy: CharacterSet(charactersIn: "。！？")).first ?? afterParagraph
        let beforeSliceRaw = String(text[lookBehindStart..<range.lowerBound])
        let beforeParagraph = beforeSliceRaw.components(separatedBy: "\n\n").last ?? beforeSliceRaw
        let beforeSlice = beforeParagraph.components(separatedBy: CharacterSet(charactersIn: "。！？")).last ?? beforeParagraph

        // 1. 直後に「とは」「というのは」「つまり〜」が続き、かつ質問形（「〜とは何か？」）や困惑・未理解表明（「〜のことがよく分かりません」）ではなく実質的な平易解説が続く場合
        for marker in Self.inlineGlossMarkers {
            if let markerRange = afterSlice.range(of: marker) {
                // 標識が別用語の後ろに離れて出現している場合は誤帰属を防ぐ（直後〜10字以内のみ対象）
                let gapBeforeMarker = afterSlice.distance(from: afterSlice.startIndex, to: markerRange.lowerBound)
                guard gapBeforeMarker <= 10 else { continue }

                let explanationBody = String(afterSlice[markerRange.upperBound...])
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                // 「とは何か」「とは何」「とは？」「よく分かりません」等の疑問・未理解文は釈義完了とみなさない
                let ignoranceSignals = [
                    "分から", "わから", "分かりませ", "わかりませ", "分かりかね", "わかりかね",
                    "理解できな", "理解できま", "理解しがた", "よく知ら", "知りませ", "知らな",
                    "謎", "なぞ", "難しい", "むずかし", "ピンとこな", "ぴんとこな",
                    "イメージできな", "イメージできま", "説明できな", "説明できま",
                    "覚えられな", "覚えられま", "意味不明"
                ]
                let hasIgnoranceSignal = ignoranceSignals.contains { explanationBody.contains($0) }
                // ただし「知らない人にも」等の聴衆指定修飾を除き、困惑・未理解述語が続く場合は必ず遮断する
                let isConfusionStub: Bool
                if hasIgnoranceSignal {
                    let isAudienceModifier = explanationBody.contains("知らない人") ||
                        explanationBody.contains("分からない人") ||
                        explanationBody.contains("わからない人") ||
                        explanationBody.contains("難しい言葉") ||
                        explanationBody.contains("難しい話")
                    isConfusionStub = !isAudienceModifier
                } else {
                    isConfusionStub = false
                }
                let isQuestionStub = explanationBody.isEmpty ||
                    explanationBody.hasPrefix("？") ||
                    explanationBody.hasPrefix("?") ||
                    explanationBody.hasPrefix("何") ||
                    explanationBody.hasPrefix("なに") ||
                    explanationBody.hasPrefix("どう") ||
                    explanationBody.contains("？") ||
                    explanationBody.contains("?") ||
                    isConfusionStub
                if !isQuestionStub {
                    let hiraganaInExplanation = explanationBody.filter {
                        JapaneseScriptClassifier.classifyCharacter($0) == .hiragana
                    }.count
                    if explanationBody.count >= 8 && hiraganaInExplanation >= 6 {
                        return true
                    }
                }
            }
        }

        // 2. 直前に「つまり」「言い換えると」がある場合でも、「いわゆるACID」等の丸投げは許さず、
        //    直後または標識〜用語間に平易な日本語釈義括弧や日常語による説明句が実在する場合のみ解説済みと判定する
        let trimmedAfter = afterSlice.trimmingCharacters(in: .whitespaces)
        for marker in ["つまり", "言い換えると"] {
            if let markerRange = beforeSlice.range(of: marker, options: .backwards) {
                let betweenMarkerAndTerm = String(beforeSlice[markerRange.upperBound...])
                    .trimmingCharacters(in: CharacterSet(charactersIn: "、, 「『（(").union(.whitespacesAndNewlines))
                let betweenHist = JapaneseScriptClassifier.analyzeHistogram(in: betweenMarkerAndTerm)
                let hasPlainBetween = betweenHist.contentCharacters >= 6 && betweenHist.hiraganaCount >= 4
                let hasParentheticalBetween = hasPlainParentheticalGloss(in: String(beforeSlice[markerRange.upperBound...]))
                let hasParentheticalAfter = hasPlainParentheticalGloss(in: trimmedAfter)
                let hasAppositiveAfter = hasPlainAppositiveDefinition(in: trimmedAfter)
                if hasPlainBetween || hasParentheticalBetween || hasParentheticalAfter || hasAppositiveAfter {
                    return true
                }
            }
        }

        // 3. 専門語の直後に括弧「（...）」や「(...)」で4文字以上の平仮名中心の噛み砕き注釈が付いている場合
        if hasPlainParentheticalGloss(in: trimmedAfter) {
            return true
        }

        return false
    }

    /// 检查文本片段开头（或内部）是否包含 5 字以上且含 4 个以上平假名的平易括弧注释。
    private func hasPlainParentheticalGloss(in slice: String) -> Bool {
        for (open, close): (Character, Character) in [("（", "）"), ("(", ")")] {
            if let openIdx = slice.firstIndex(of: open) {
                // 仅考察紧邻开头或短引导后的括弧注释，防止跨越无关长句
                let prefixDistance = slice.distance(from: slice.startIndex, to: openIdx)
                guard prefixDistance <= 12 else { continue }
                let afterOpen = slice.index(after: openIdx)
                if let closeIdx = slice[afterOpen...].firstIndex(of: close) {
                    let inner = String(slice[afterOpen..<closeIdx])
                    let hiraganaCount = inner.filter { JapaneseScriptClassifier.classifyCharacter($0) == .hiragana }.count
                    if inner.count >= 5 && hiraganaCount >= 4 {
                        return true
                    }
                }
            }
        }
        return false
    }

    /// 检查术语后是否紧跟「＝／：」引导的平易日语同位语释义。
    private func hasPlainAppositiveDefinition(in trimmedAfter: String) -> Bool {
        guard let first = trimmedAfter.first, ["=", "＝", ":", "："].contains(first) else {
            return false
        }
        let body = String(trimmedAfter.dropFirst()).trimmingCharacters(in: .whitespacesAndNewlines)
        guard body.count >= 8 else { return false }
        let hiraganaCount = body.filter { JapaneseScriptClassifier.classifyCharacter($0) == .hiragana }.count
        return hiraganaCount >= 6
    }

    // MARK: - 内部形態素抽出ロジック

    private func isKangoMergeCandidate(surface: String, lexClass: String, script: JapaneseScriptKind) -> Bool {
        guard script == .kanji, !surface.isEmpty else { return false }
        let isPureKanji = surface.allSatisfy { JapaneseScriptClassifier.classifyCharacter($0) == .kanji }
        guard isPureKanji else { return false }

        return lexClass == NLTag.noun.rawValue ||
            lexClass == NLTag.adjective.rawValue ||
            lexClass == NLTag.otherWord.rawValue ||
            lexClass == NLTag.other.rawValue ||
            (surface.count == 1 && Self.kangoPrefixes.contains(surface.first!))
    }

    private func classifyCompoundKango(_ surface: String, discipline: StudyDiscipline?) -> TokenDomainTag {
        if Self.everydayCompoundKanjiWhitelist.contains(surface) {
            return .everydayWhitelisted
        }
        // 専門辞書に登録済みの複合語なら確実に専門漢語
        if let discipline, registry.lookup(termOrAlias: surface, discipline: discipline) != nil {
            return .compoundKango
        }
        // 4文字以上の純漢語、または3文字以上で抽象接尾辞・接頭辞を含む漢語は専門候補
        if surface.count >= 4 {
            return .compoundKango
        }
        if surface.count == 3 {
            if let first = surface.first, Self.kangoPrefixes.contains(first) {
                return .compoundKango
            }
            if let last = surface.last, Self.kangoAbstractSuffixes.contains(String(last)) {
                return .compoundKango
            }
            let hasAdvancedKanji = surface.contains { $0 != "々" && !JapaneseScriptClassifier.isElementaryKanji($0) }
            if hasAdvancedKanji {
                return .compoundKango
            }
            // 小学漢字3字のみで抽象接頭・接尾辞も持たない語（例：身勝手、雪景色、男の子）は日常語扱い
            return .plainWord
        }
        return .plainWord
    }

    private func extractContiguousKanjiRuns(in text: String) -> [Range<String.Index>] {
        var ranges: [Range<String.Index>] = []
        var runStart: String.Index?
        var idx = text.startIndex

        while idx < text.endIndex {
            let ch = text[idx]
            let isKanji = JapaneseScriptClassifier.classifyCharacter(ch) == .kanji
            if isKanji {
                if runStart == nil { runStart = idx }
            } else if let start = runStart {
                ranges.append(start..<idx)
                runStart = nil
            }
            idx = text.index(after: idx)
        }
        if let start = runStart {
            ranges.append(start..<text.endIndex)
        }
        return ranges
    }

    private func extractKatakanaCompounds(in text: String) -> [Range<String.Index>] {
        var ranges: [Range<String.Index>] = []
        var runStart: String.Index?
        var idx = text.startIndex

        func flush(upTo end: String.Index) {
            guard let start = runStart else { return }
            // 末尾の「・」は削る
            var adjustedEnd = end
            while adjustedEnd > start && text[text.index(before: adjustedEnd)] == "・" {
                adjustedEnd = text.index(before: adjustedEnd)
            }
            let slice = String(text[start..<adjustedEnd])
            if slice.count >= 3 && slice.contains(where: { $0 != "ー" && $0 != "・" }) {
                ranges.append(start..<adjustedEnd)
            }
            runStart = nil
        }

        while idx < text.endIndex {
            let ch = text[idx]
            let kind = JapaneseScriptClassifier.classifyCharacter(ch)
            if kind == .katakana {
                if runStart == nil { runStart = idx }
            } else if ch == "・" && runStart != nil {
                // 次文字もカタカナなら複合外来語として連結を継続（例: キャッシュ・フロー）
                let nextIdx = text.index(after: idx)
                if nextIdx < text.endIndex && JapaneseScriptClassifier.classifyCharacter(text[nextIdx]) == .katakana {
                    idx = nextIdx
                    continue
                } else {
                    flush(upTo: idx)
                }
            } else {
                flush(upTo: idx)
            }
            idx = text.index(after: idx)
        }
        flush(upTo: text.endIndex)
        return ranges
    }

    private func extractTechnicalAcronyms(in text: String, discipline: StudyDiscipline?) -> [Range<String.Index>] {
        var ranges: [Range<String.Index>] = []
        var idx = text.startIndex

        while idx < text.endIndex {
            let ch = text[idx]
            if ch.isASCII && ch.isLetter {
                let start = idx
                var end = text.index(after: idx)
                while end < text.endIndex {
                    let c = text[end]
                    if c.isASCII && (c.isLetter || c.isNumber || c == "/" || c == "-") {
                        // 末尾のハイフン・スラッシュは含めないように先読み
                        if (c == "/" || c == "-") {
                            let after = text.index(after: end)
                            if after < text.endIndex && text[after].isASCII && (text[after].isLetter || text[after].isNumber) {
                                end = after
                                continue
                            } else {
                                break
                            }
                        }
                        end = text.index(after: end)
                    } else {
                        break
                    }
                }

                let token = String(text[start..<end])
                if isTechnicalAcronymToken(token, discipline: discipline) {
                    ranges.append(start..<end)
                }
                idx = end
                continue
            }
            idx = text.index(after: idx)
        }

        return ranges
    }

    private func isTechnicalAcronymToken(_ token: String, discipline: StudyDiscipline?) -> Bool {
        guard token.count >= 2 && token.count <= 12 else { return false }
        let upper = token.uppercased()
        if Self.everydayAcronymWhitelist.contains(upper) {
            return false
        }
        // `PDF` は日常語だが統計分野では確率密度関数として専門用語扱い
        if upper == "PDF" && discipline != .physicsStatistics {
            return false
        }
        // 辞書に登録されている記号・略語なら無条件で技術略語
        if let discipline, registry.lookup(termOrAlias: token, discipline: discipline) != nil {
            return true
        }
        // 混合大文字技術略語 (SpO2, HbA1c, OAuth, pH, mRNA, qSOFA, eGFR, NaCl, CO2 等)
        let knownMixed: Set<String> = ["OAuth", "SpO2", "HbA1c", "qSOFA", "mRNA", "tRNA", "pH", "NaCl", "CO2", "PaO2", "PaCO2", "eGFR"]
        if knownMixed.contains(token) {
            return true
        }
        // 2文字以上の全大文字（または大文字+数字/スラッシュ）英字略語
        let uppercaseLetters = token.filter { $0.isUppercase }.count
        let lowercaseLetters = token.filter { $0.isLowercase }.count
        return uppercaseLetters >= 2 && lowercaseLetters == 0
    }

    private func dominantScript(of text: String) -> JapaneseScriptKind {
        var counts: [JapaneseScriptKind: Int] = [:]
        var prev: JapaneseScriptKind?
        for ch in text {
            let kind = JapaneseScriptClassifier.classifyCharacter(ch, previousScript: prev)
            counts[kind, default: 0] += 1
            prev = kind
        }
        return counts.max(by: { $0.value < $1.value })?.key ?? .symbol
    }
}
