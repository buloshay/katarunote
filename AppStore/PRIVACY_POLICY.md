# 語るノート（KataruNote）プライバシーポリシー

**最終改定日**: 2026年12月14日  
**対象アプリ**: 語るノート（KataruNote / バンドルID: `jp.katarunote.app` および `jp.katarunote.app.widgets`）

---

あなたの思考と学習記録は、すべて端末の中だけにとどまります。

「語るノート（KataruNote）」は、アカウント登録・外部クラウド送信・広告トラッキングを一切行わない、端末内完結型の買い切りオフライン学習アプリです。アプリ内のプライバシー定義（`PrivacyInfo.xcprivacy`）および App Store プライバシー表示においても、個人データの収集および追跡は**「なし（Data Not Collected）」**として設計されています。

---

## 第1条　基本方針（データ収集なし・トラッキングなし）

1. 本アプリは、氏名・メールアドレス・電話番号・位置情報・広告識別子（IDFA）その他の個人データを一切収集しません。
2. アプリ横断トラッキング（App Tracking Transparency 対象行為）および第三者製の行動分析 SDK・クラッシュ解析 SDK・広告配信 SDK は一切組み込んでいません。
3. アカウント登録やログインは不要であり、機内モードなどの完全オフライン環境でもすべての学習機能をご利用いただけます。

---

## 第2条　端末内保存（SwiftData によるローカル保管）

1. お客様が作成した概念カード、原典抜粋、取り込んだ PDF、マークダウン解説、2D 概念図解盤のノード配置・Apple Pencil（PencilKit）手書きメモ、60秒口述記録、FSRS-5 復習履歴、およびテーマ・組版設定は、すべてお使いの端末内のローカルデータベース（SwiftData）にのみ保存されます。
2. 端末内の動作設定（`UserDefaults`）や内蔵教材 PDF キャッシュのサイズ確認用ファイル情報（`FileTimestamp`）は、端末内での設定維持・キャッシュ整合性確認・ローカルバックアップ書き出しの目的のみに使用され、外部へ送信されることはありません。

---

## 第3条　マイクと音声認識の利用（60秒口述セッション時のみ）

1. 「白紙講義（60秒口述スタジオ）」を開始し、お客様ご自身で OS の権限ダイアログを許可した場合に限り、端末のマイク（`NSMicrophoneUsageDescription`）および音声認識機能（`NSSpeechRecognitionUsageDescription`）を使用します。
2. 日本語の文字起こしおよび話速（モーラ）・詰まり箇所解析では、Apple の**端末内（オンデバイス）音声認識処理（`requiresOnDeviceRecognition`）を優先利用**します。語るノート独自の外部サーバーへ音声データや文字起こしテキストを送信・保管することは一切ありません。
3. マイクや音声認識を許可しない場合、または非対応環境・静音環境でも、手入力による 60 秒口述練習モードへ自動的に切り替わり学習を継続できます。
4. マイクおよび音声認識の許可は、iOS / iPadOS の「設定」＞「プライバシーとセキュリティ」からいつでも変更・取り消しできます。

---

## 第4条　ウィジェットと App Group 共有領域

1. ホーム画面ウィジェット（Small / Medium / Large）および Siri / ショートカット（AppIntents）で今日の学習状況を表示・案内するため、端末内の App Group 共有領域（`group.jp.katarunote.shared`）には最小限の要約スナップショットのみを保存します。
2. 共有される情報は「本日の復習待ち件数」「L3 達人到達数」「概念総数」「連続学習日数」「本日の注目概念タイトル・問いかけ・習得レベル」などの要約値に限られ、ノートの全文や学習ログ全体が共有領域へ書き出されることはありません。

---

## 第5条　バックアップとデータの削除権

1. 設定画面の「完全バックアップと復元（JSON）」から書き出した FNV-64 改ざん検知チェックサム付き JSON ファイルや、Markdown / HTML / PDF / Anki TSV エクスポートファイルは、標準の共有シートまたは「ファイル」アプリを通じてお客様ご自身の管理責任のもとで保管してください。
2. 端末内のすべての学習記録と設定を完全に消去したい場合は、本アプリを端末から削除するか、設定画面内の「初期学習データへリセット」を実行して個人の書き込み内容を消去できます。

---

## 第6条　独立学習支援ツールとしての位置づけ

本アプリは独立した自己学習支援ソフトウェアであり、IPA（情報処理推進機構）・法務省・厚生労働省・日本商工会議所などの公式試験実施機関とは一切関係ありません。各専門分野の最新法令・試験要項・医療ガイドラインは必ず公式一次資料をご確認ください。

---

## 第7条　お問い合わせ窓口

本プライバシーポリシーやデータの取り扱いに関するご質問・ご要望は、下記のサポート窓口までご連絡ください。アプリ内の「設定」＞「サポート・使い方ガイド」からは、端末の個人名やノート本文を一切含まない非 PII の診断メタ情報（バージョン・OS・機種識別子・分野/概念件数のみ）をコピーできます。

- **サポート連絡先メールアドレス**: `support@katarunote.jp`

---

## English Summary for App Review & International Users

- **App**: KataruNote (`語るノート`, Bundle ID: `jp.katarunote.app`)
- **Privacy Posture**: **100% Offline · Data Not Collected (`NSPrivacyCollectedDataTypes = []`, `NSPrivacyTracking = false`)**. No user accounts, no cloud backend, no third-party analytics or ad SDKs.
- **Local Storage**: All study decks, notes, 2D concept graphs, PencilKit ink, FSRS-5 review logs, and typography settings are stored strictly on-device in SwiftData.
- **App Group (`group.jp.katarunote.shared`)**: Only minimal daily summary counters (due count, L3 mastery count, streak days, featured prompt title/question) are shared locally with `KataruNoteWidgets` (`jp.katarunote.app.widgets`) and AppIntents.
- **Microphone & Speech Recognition**: Requested strictly on demand when the user starts a 60-second Oral Teach-Back session. On-device speech recognition (`requiresOnDeviceRecognition = true`) is prioritized whenever supported; no audio or transcript is ever sent to any developer server. If permissions are denied or unavailable, the app automatically falls back to silent text/pacing practice.
- **Required Reason APIs (`Resources/PrivacyInfo.xcprivacy`)**:
  - `NSPrivacyAccessedAPICategoryUserDefaults` (`CA92.1`, `1C8F.1`) — App Group widget snapshot sync (`SharedWidgetStore`).
  - `NSPrivacyAccessedAPICategoryFileTimestamp` (`C617.1`) — Local sandbox textbook PDF cache validation (`PDFStudyDocumentEngine`).
- **User Control & Deletion**: Users can export FNV-64 checksum-verified JSON backups anytime, reset workspace data via Settings, or delete all data by uninstalling the app.
- **Support Contact**: `support@katarunote.jp`
