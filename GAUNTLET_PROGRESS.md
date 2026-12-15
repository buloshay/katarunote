# KataruNote（語るノート）Gauntlet Loop 实时进度台账

- **目标**：面向日本用户的原生 iOS（iPhone + iPad）小众深度教育应用（買い切り ¥1,500・完全离线），双模式 UI（和紙・昼光 / 墨黒・深夜書斎），>80,000 行有中文注释的高复用解耦 Swift 代码，Release 0 错 0 警告，测试全绿，全视觉单元与 App Store 商店截图经独立严苛评审全部通过，达到 App Store 送审就绪状态。
- **实时看板**：[GAUNTLET_PROGRESS.html](file:///Users/xia/mobile_project/katarunote/GAUNTLET_PROGRESS.html)
- **上架清单**：[AppStore/SUBMISSION_CHECKLIST.md](file:///Users/xia/mobile_project/katarunote/AppStore/SUBMISSION_CHECKLIST.md)
- **当前状态**：**App Store 送审就绪（Ready for Submission）** — **Gauntlet 7 / 7 评审全胜通过**（vs MarginNote 5 × Bear）＋ **16 / 16 商店截图终审 `PASS`** ＋ **Release Archive `ARCHIVE SUCCEEDED`（0 Errors / 0 Warnings）** ＋ **全套单测 87 / 87 & UI 测试 iPhone 12 / 12 & iPad 2 / 2 全部通过**，有效应用代码 **99,061 LOC**（含测试总计 **104,306 LOC** / 152 文件）。

## 阶段进展
- [x] Unit 0：获取真实 MarginNote 5 & Bear App Store 截图与网页，建立项目目录、`AGENTS.md`、`DESIGN.md`、`project.yml`、资源与进度看板。
- [x] Wave 1（核心引擎、UI 骨架与合规底座）：
  - 四路引擎（日语 NLP 三眼诊断、2D 图解盘＋FSRS-5 记忆工学、Markdown/PDF/Anki/JSON 导出与 ASR 降级策略、SwiftData＋Widget＋设计系统）全量打通。
  - 修复 iPad 三栏 0/0/1 百分比Bug、内联工具栏避免遮挡 Undo/Redo、消除全部系统默认控件（100% 非标和纸墨色 UI）、接入 iPad 快捷键（`⌘1`–`⌘5`、`⌘L`、`⌘,`、`⌘Z`/`⇧⌘Z`）。
  - 补全 `PrivacyInfo.xcprivacy`（`CA92.1`/`1C8F.1`/`C617.1`，零追踪）、双目标 Entitlements（`group.jp.katarunote.shared`）、`LaunchBackground` 无白屏启动图、`CFBundleLocalizations = [ja]`、`ITSAppUsesNonExemptEncryption = false`、`SWIFT_STRICT_CONCURRENCY = complete`、`WidgetCenter.reloadAllTimelines()` 实时同步、以及 `StartBlankFeynmanIntent` AppIntent 路由桥接。
  - AppIcon 经 V1–V4 迭代最终通过独立 Harsh Critic 评审（`unit_appicon` V4 **PASS**）。
- [x] Wave 2（首次引导与法务支持闭环）：
  - 全新设计实现 3 步和纸首次引导 [KataruOnboardingFlowView.swift](file:///Users/xia/mobile_project/katarunote/Sources/Features/Onboarding/KataruOnboardingFlowView.swift)（学习循环・学科与四套双模式主题选择・完全离线隐私承诺）。
  - 实现纯正日语应用内法务与帮助弹窗 [LegalAndSupportSheetsView.swift](file:///Users/xia/mobile_project/katarunote/Sources/Features/Settings/LegalAndSupportSheetsView.swift)（プライバシーポリシー・利用規約と免責・サポートガイド・初始化重置），并新增 `AppStoreReadinessTests` 7 项测试与 Onboarding/法务端到端 XCUITest。
- [x] Wave 3（商店元数据、静态审计、原生 `ja_JP` 双端截图与 Round 5–8 Gauntlet 终审收敛）：
  - 完成 [METADATA.md](file:///Users/xia/mobile_project/katarunote/AppStore/METADATA.md)、[PRIVACY_POLICY.md](file:///Users/xia/mobile_project/katarunote/AppStore/PRIVACY_POLICY.md)、[PRIVACY_AND_REVIEW_NOTES.md](file:///Users/xia/mobile_project/katarunote/AppStore/PRIVACY_AND_REVIEW_NOTES.md) 与确定性审计脚本 [audit_release.py](file:///Users/xia/mobile_project/katarunote/AppStore/audit_release.py) + 双端自动化截屏脚本 [capture_store_screenshots.sh](file:///Users/xia/mobile_project/katarunote/AppStore/capture_store_screenshots.sh)。
  - **Round 5**：5/5 核心模块盲评初战全胜（`library` 8.0 vs 5.1、`studio` 8.4 vs 6.0、`graph` 7.9 vs 4.1、`workbench` 8.1 vs 3.9、`review_oral` 6.4 vs 4.7）。
  - **Round 6**：AppIcon V4 **PASS**，4 项主模块继续胜出（`library` 7.2 vs 5.9、`studio` 7.8 vs 6.3、`graph` 8.2 vs 3.8、`workbench` 7.6 vs 4.2、`review_oral` 84 vs 42），同时独立 Critic 诚实驳回 `unit_onboarding`（5.5/10）及 16 张商店截图中的 3 处隐患（设置预览泄漏 `RubyJapaneseTextView` 类名、复习盘面与队列卡片裁剪、`推敲Diff` 混用）。
  - **Round 7（全量精修与 16 张商店截图过审）**：
    - `unit_studio` 盲评：**WIN（8.0 vs 7.5）**（vs Bear），消除行内代码框行尾灰块残影、`Diff` 改为 `推敲差分`。
    - `unit_review_oral` 盲评：**WIN（96 / 100 vs 40 / 100）**（vs MarginNote 5），重构关系标签网格、防节点裁切自适应视口与 174pt 完整双行标题队列卡片。
    - `STORE_SCREENSHOTS_VERDICT`：**PASS（16 / 16 张全部过审）**，消除全部英文类名泄漏与截断。
  - **Round 8（Onboarding 终极收敛）**：
    - 使用 `ZStack` 物理绝对居中 `1 / 3` 进度条、`HiraginoSans` 消除 `60秒` 光学间隙、收紧 iPad 内圈虚线半径并删除 `2D`、延长 iPad 截图落稳等待。
    - **`unit_onboarding` 终审：`VERDICT: PASS（9.2 / 10）`**！至此 **7 / 7 Gauntlet 单元 + 16 / 16 商店截图全部通过**。
- [x] Wave 4（最终定稿后全量发布门禁验证）：
  - `xcodegen generate` + `python3 AppStore/audit_release.py`：**ALL CHECKS PASSED（0 failures）**，App+Widget **99,061 LOC**（143 Swift 文件，含测试共 104,306 LOC / 152 文件），公开类型 **630 / 630** 具备规范简体中文 `///` 文档注释。
  - `xcodebuild archive -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO`：**`ARCHIVE SUCCEEDED`（0 Errors / 0 Warnings）**，归档包内 `PrivacyInfo.xcprivacy` 双目标 `plutil -lint` 为 `OK`。
  - `KataruNoteTests`（iPhone 17）：**87 / 87 全部通过**（0 failures，19.958s）。
  - `KataruNoteUITests`（iPhone 17）：**12 / 12 全部通过**（0 failures，210.528s）。
  - `KataruNoteUITests` iPad 适配（iPad (A16)）：**2 / 2 全部通过**（0 failures，76.669s）。
  - 完成 [SUBMISSION_CHECKLIST.md](file:///Users/xia/mobile_project/katarunote/AppStore/SUBMISSION_CHECKLIST.md) 人工上架实操清单与模拟器清理。
