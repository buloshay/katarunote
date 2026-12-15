# KataruNote（語るノート）— Apple App Store 上架最终检查清单（Submission Checklist）

> **版本**：`1.0.0 (Build 1)` ｜ **主 Bundle ID**：`jp.katarunote.app` ｜ **Widget Bundle ID**：`jp.katarunote.app.widgets`  
> **App Group**：`group.jp.katarunote.shared` ｜ **商业模式**：買い切り ¥1,500（Paid Upfront・零内购・零订阅・完全离线）  
> **最低系统要求**：iOS / iPadOS 17.0（Universal iPhone + iPad，`TARGETED_DEVICE_FAMILY: "1,2"`，Swift 6.0 严格并发 `complete`）

---

## 一、已完成且实证通过的自动化与视觉门禁（全部于最终代码定稿后复验）

| 门禁项目 | 实测结果 | 证据 / 工件路径 |
|---|---|---|
| **Release Archive 编译归档** | **`ARCHIVE SUCCEEDED`（0 Errors / 0 Warnings）** | `xcodebuild archive -scheme KataruNote -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO` |
| **Swift 6 严格并发模式** | **`SWIFT_STRICT_CONCURRENCY = complete` 零警告通过** | [project.yml](file:///Users/xia/mobile_project/katarunote/project.yml) |
| **静态工程与防 4.3 审计** | **`ALL CHECKS PASSED (0 failures)`** | [audit_release.py](file:///Users/xia/mobile_project/katarunote/AppStore/audit_release.py) |
| **代码规模与中文文档覆盖率** | `Sources`+`WidgetExtension` **99,061 LOC（143 Swift 文件）**；含测试总计 **104,306 LOC（152 文件）**；公开类型 **630 / 630** 具备规范简体中文 `///` 文档注释；UI 零原始系统控件、零 PC 用语、零内部术语泄漏 | [Sources/](file:///Users/xia/mobile_project/katarunote/Sources) ・ [WidgetExtension/](file:///Users/xia/mobile_project/katarunote/WidgetExtension) |
| **App Store 隐私清单 (`PrivacyInfo.xcprivacy`)** | 主应用与 Widget 双目标内嵌且 `plutil -lint` 均为 `OK`；`NSPrivacyTracking = false`；`NSPrivacyCollectedDataTypes = []`；已声明 Required Reason API：`CA92.1`, `1C8F.1`, `C617.1` | [PrivacyInfo.xcprivacy](file:///Users/xia/mobile_project/katarunote/Resources/PrivacyInfo.xcprivacy) |
| **App Group 共享权限与加密免除** | 双目标配置 `group.jp.katarunote.shared`；`ITSAppUsesNonExemptEncryption = false` 写入 `Info.plist` 与归档包；`CFBundleLocalizations = [ja]` | [KataruNote.entitlements](file:///Users/xia/mobile_project/katarunote/Config/KataruNote.entitlements) ・ [KataruNoteWidgets.entitlements](file:///Users/xia/mobile_project/katarunote/Config/KataruNoteWidgets.entitlements) |
| **AppIcon 全家族规范** | Light / Dark / Tinted 三套 1024×1024 无 Alpha（`hasAlpha: no`）图标，Harsh Critic V4 **PASS** | [AppIcon.appiconset](file:///Users/xia/mobile_project/katarunote/Resources/Assets.xcassets/AppIcon.appiconset/Contents.json) |
| **单元测试套件 (`KataruNoteTests`)** | **87 / 87 全部通过（0 failures，19.958s）**（iPhone 17） | [Tests/KataruNoteTests/](file:///Users/xia/mobile_project/katarunote/Tests/KataruNoteTests) |
| **iPhone UI 自动化测试 (`KataruNoteUITests`)** | **12 / 12 全部通过（0 failures，210.528s）**（iPhone 17，含 Light/Dark 三步引导、五大核心路由、法务弹窗） | [KataruNoteUITests.swift](file:///Users/xia/mobile_project/katarunote/Tests/KataruNoteUITests/KataruNoteUITests.swift) |
| **iPad 双端适配校验** | **2 / 2 全部通过（0 failures，76.669s）**（iPad (A16)：冷启动 + 双模式引导走通） | [KataruNoteUITests.swift](file:///Users/xia/mobile_project/katarunote/Tests/KataruNoteUITests/KataruNoteUITests.swift) |
| **Gauntlet 独立 Harsh Critic 盲评 / 视觉评审** | **7 / 7 全部通过 / 胜出**（vs MarginNote 5 × Bear，见下方细目） | [GAUNTLET_PROGRESS.md](file:///Users/xia/mobile_project/katarunote/GAUNTLET_PROGRESS.md) |
| **线上官网・隐私・支持静态页 (`demo2b.com`)** | **`HTTP/2 200` 全部就绪**：产品主页 `/KataruNote/`、隐私 `/KataruNote/privacy.html`、支持 `/KataruNote/support.html` | [AppStore/web/](file:///Users/xia/mobile_project/katarunote/AppStore/web) ・ [deploy_demo2b.sh](file:///Users/xia/mobile_project/katarunote/scripts/deploy_demo2b.sh) |
| **App Store 商店展示截图 (`ja_JP`)** | **16 / 16 张 Critic 终审 `PASS`**：iPhone 6.9"（`1320×2868` × 8）+ iPad 13" 横屏（`2752×2064` × 8），清洁 `9:41` / `12月14日(月)` 状态栏 | [iPhone_6.9/](file:///Users/xia/mobile_project/katarunote/AppStore/Screenshots/iPhone_6.9) ・ [iPad_13/](file:///Users/xia/mobile_project/katarunote/AppStore/Screenshots/iPad_13) |

### 独立 Harsh Critic 7/7 收敛矩阵
- **`unit_appicon` (V4)**：**PASS**（高辨识负空间笔尖＋三节点三角镂空，Light / Dark / Tinted 全 29px 清晰可辨）
- **`unit_library` (Round 6)**：**WIN — 7.2 vs 5.9**（vs Bear）
- **`unit_studio` (Round 7)**：**WIN — 8.0 vs 7.5**（vs Bear）
- **`unit_graph` (Round 6)**：**WIN — 8.2 vs 3.8**（vs MarginNote 5）
- **`unit_workbench` (Round 6)**：**WIN — 7.6 vs 4.2**（vs MarginNote 5 × Bear）
- **`unit_review_oral` (Round 7)**：**WIN — 96 / 100 vs 40 / 100**（vs MarginNote 5）
- **`unit_onboarding` (Round 8)**：**PASS — 9.2 / 10**（iPhone 一屏无裁切 + iPad 三栏等高 + 双端 `HiraginoSans` 间距统一 + 绝对居中进度指示）
- **`STORE_SCREENSHOTS_VERDICT` (Round 7)**：**PASS — 16 / 16 张全部过审**（Round 8 同步刷新重采全部 16 张 `1320×2868` & `2752×2064` PNG 并复核无退化）

---

## 二、人工操作阶段：Apple Developer Portal · Xcode · App Store Connect 上架清单

以下事项涉及开发者账号签名与 Apple 后台配置，请按顺序勾选完成：

### Step A — Apple Developer Portal（Certificates, Identifiers & Profiles）
- [ ] **1. 注册 App Group**：创建 Identifier `group.jp.katarunote.shared`（Type: App Groups）。
- [ ] **2. 注册主应用 Bundle ID**：`jp.katarunote.app`，开启 Capability：`App Groups`（勾选 `group.jp.katarunote.shared`）与 `Siri`（可选，AppIntents 已原生支持）。
- [ ] **3. 注册 Widget Extension Bundle ID**：`jp.katarunote.app.widgets`，开启 Capability：`App Groups`（勾选 `group.jp.katarunote.shared`）。

### Step B — Xcode 签名与正式归档上传
- [ ] **4. 绑定开发团队 (`DEVELOPMENT_TEAM`)**：用 Xcode 打开 `KataruNote.xcodeproj`，分别为 `KataruNote` 与 `KataruNoteWidgets`（以及按需测试 Target）选择您的 Apple Developer Team，确认 Automatic Signing 无红色报错且两个 Target 均关联 `group.jp.katarunote.shared`。
- [ ] **5. 实机真机自检（可选但强烈建议）**：连接真实 iPhone / iPad，实测一次「60秒・白紙口述スタジオ」麦克风与日文 `SFSpeechRecognizer`（`requiresOnDeviceRecognition`）权限弹窗与波形识别、PencilKit 墨迹落盘、主屏 Widget 跳转 `katarunote://recall` 与 `katarunote://review`。
- [ ] **6. 正式归档与上传**：Scheme 选 `KataruNote`，Destination 选 `Any iOS Device (arm64)`，执行 `Product -> Archive`，在 Organizer 中选择 `Distribute App -> App Store Connect -> Upload`。

### Step C — 静态法务与支持页面托管（✅ 已部署上线）
- [x] **7. 上线官网・隐私政策・支持页面**：已将 [AppStore/web/](file:///Users/xia/mobile_project/katarunote/AppStore/web) 经 [deploy_demo2b.sh](file:///Users/xia/mobile_project/katarunote/scripts/deploy_demo2b.sh) 发布至 `demo2b.com` 并实测返回 HTTP/2 200：
  - Marketing URL：`https://demo2b.com/KataruNote/`
  - Privacy Policy URL：`https://demo2b.com/KataruNote/privacy.html`
  - Support URL：`https://demo2b.com/KataruNote/support.html`

### Step D — App Store Connect 元数据、截图与送审
- [ ] **8. 新建 App 记录**：平台 iOS（含 iPad），主语言 **日本語 (`ja`)**，名称 `語るノート：概念図解＆口述トレーニング`，Bundle ID 选 `jp.katarunote.app`。
- [ ] **9. 填入日本区商店文案与分类**：对照 [METADATA.md](file:///Users/xia/mobile_project/katarunote/AppStore/METADATA.md) 粘贴：
  - アプリ名（19/30字）、サブタイトル（18/30字）、プロモーションテキスト（118/170字）、キーワード（93/100字）、概要（1,828/4,000字）、このバージョンの新機能（1.0.0）
  - 分类：プライマリ **教育 (Education)** ／ セカンダリ **仕事効率化 (Productivity)**
  - 年龄分级 (Age Rating)：全项选 No → **4+**
  - 版权 (Copyright)：`© 2026 [您的法人/个人开发者名]`
- [ ] **10. 上传双端商店截图（无需再裁切，尺寸已原生达标）**：
  - **iPhone 6.9" Display (`1320×2868`)**：按文件名顺序 `01` ~ `08` 上传 [AppStore/Screenshots/iPhone_6.9/](file:///Users/xia/mobile_project/katarunote/AppStore/Screenshots/iPhone_6.9) 内全部 8 张 PNG。
  - **iPad 13" Display (`2752×2064`)**：按文件名顺序 `01` ~ `08` 上传 [AppStore/Screenshots/iPad_13/](file:///Users/xia/mobile_project/katarunote/AppStore/Screenshots/iPad_13) 内全部 8 张 PNG。
- [ ] **11. 设定买断价格与交付区域**：Pricing and Availability 设 **¥1,500**（Paid Upfront），开启 **Family Sharing（ファミリー共有）**；零 IAP / 订阅。
- [ ] **12. 填写 App Privacy 营养标签与出口合规**：
  - App Privacy → **No, we do not collect data from this app**（显示「データ収集なし / Data Not Collected」）。
  - Export Compliance：`Info.plist` 已含 `ITSAppUsesNonExemptEncryption = false`，上传构建版本时自动通过免除判定（如提示选择“No”）。
- [ ] **13. 填写 App Review Information**：
  - 取消勾选 **Sign-In required**（应用无需任何登录与账号）。
  - 填写您的开发者审核联系人姓名、电话、邮箱。
  - 将 [PRIVACY_AND_REVIEW_NOTES.md](file:///Users/xia/mobile_project/katarunote/AppStore/PRIVACY_AND_REVIEW_NOTES.md) 第 4 节英文＋日文双语 Review Notes 完整粘贴至 Review Notes。
- [ ] **14. 提交审核（Add for Review -> Submit to App Review）**。
