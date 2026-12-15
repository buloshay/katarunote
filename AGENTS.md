# AGENTS.md — KataruNote（語るノート）智能体工程宪章

> **项目定位**：面向日本用户的原生 iPhone & iPad 深度教育与费曼思维解构工作台。  
> **细分领域**：難関資格・専門書・記述式＆口述試験対策のための「ファインマン概念解体＆因果推論トレーニング工房」。  
> **对标基准**：MarginNote 5（深度知识图谱与概念拆解密度） × Bear（克制原生的暗黑/浅色排版美学）。

---

## 一、 绝对不可妥协的产品与工程红线

1. **原生日语体验红线（100% Native Japanese UI）**
   - 所有界面文案、按钮、标签、弹窗、错误提示、空状态、Widget 文案、种子课程数据、NLP 词典与苏格拉底反问必须使用地道自然的日本語（です／ます 与 専門文体分层得体），**严禁出现中文或机翻英文泄漏**。
   - 数字、日语日期/时间、计数与评分必须使用适合日语组版与 `.monospacedDigit()` 的规范格式。

2. **反平庸与暗黑/浅色双模式红线**
   - 严禁在主界面直接使用默认系统灰色分组 `List` / `Form` 外观。
   - 所有页面、自定义组件、Canvas 绘制、Chart 图表与 Widget 必须从架构底层原生支持 **Light Mode（和紙・昼光）** 与 **Dark Mode（墨黒・深夜書斎）**，并在 4 套可切换双色主题（和紙と墨 / 藍染と月 / 苔寺と玄 / 書斎セピア）下保持 WCAG AA 级对比度与高雅纸墨质感。
   - 必须同时适配 **iPhone（单手触控＋悬浮定制底栏）** 与 **iPad（MarginNote × Bear 级三栏联动工作台：文献抜粋 ＋ 2D 概念図解盤 ＋ ファインマン執筆／三眼診断インスペクタ）**。

3. **严格反注水与规模红线**
   - 全仓库有效 Swift 源码规模必须 **> 80,000 行**，且每一行都必须承载真实算法、领域逻辑、图形布局数学、语言学分析、真实日语教材数据、精细 UI 交互或完整单元测试。
   - **绝对禁止**：复制粘贴充数、空壳 Stub 类、无意义重复 getter/setter、冗长空白注释堆砌或无调用死代码。所有新功能必须通过编译并被实际调用或单测覆盖。

4. **全量简体中文源码注释规范**
   - 遵循工作区根 `AGENTS.md`，所有公开及核心内部 `class`、`struct`、`enum`、`protocol`、`actor`、核心方法及复杂算法分支**必须**使用规范简体中文 `///` 文档注释：
     - **类/协议/结构体注释**必须包含：`【职责说明】`、`【设计模式】`、`【设计原则】`。
     - **核心方法注释**必须包含：`【业务意图】`、`【边界条件】`、`【副作用说明】`。

---

## 二、 六大设计原则（SOLID + LoD）强制落地标准

1. **单一职责原则 (SRP)**：SwiftUI View 仅负责声明式渲染与交互转发；`@Observable @MainActor` ViewModel 仅负责状态编排；算法引擎（NLP、费曼状态机、图谱布局、FSRS-5、Markdown AST、音频分析）全部为独立纯净类型；Persistence Repository 独占 SwiftData 读写。
2. **开闭原则 (OCP)**：主题配色、三眼照妖镜诊断规则、图谱布局算法（力学/分层/放射）、学科种子课程包、导出格式（Markdown/HTML/PDF/Anki/JSON/PNG）均通过协议注册扩展，禁止用巨型 `switch` 硬编码耦合。
3. **里氏替换原则 (LSP)**：模拟器与真机的音频/语音识别实现、不同触觉策略、不同图谱布局引擎必须完全可替换，在无麦克风/无语音权限的模拟器环境自动优雅降级，绝不抛出未捕获崩溃。
4. **接口隔离原则 (ISP)**：禁止万能大协议。严格拆分为 `IJapaneseTextAnalyzer`、`IFeynmanTripleFilter`、`ISocraticCoach`、`IGraphLayoutEngine`、`IFSRSScheduler`、`IMarkdownAstParser`、`ISpeechCoachingService`、`IConceptRepository`、`IExportService`、`IHapticFeedbackEngine`。
5. **依赖倒置原则 (DIP)**：领域层 `Sources/Domain` 零 UI/数据库/系统框架依赖；高层用例与 ViewModel 仅依赖 `Domain/Protocols`；由 `Sources/App/DependencyContainer.swift` 在入口统一装配注入。
6. **迪米特法则 (LoD)**：严禁 `a.b.c.doSomething()` 跨层链式穿透。跨模块联动统一通过 `DomainEventBus`（发布/订阅）与 Facade 用例协调。

---

## 三、 核心设计模式映射表

| 设计模式 | 本项目强制应用场景 |
| :--- | :--- |
| **抽象工厂 (Abstract Factory)** | `ThemeFactoryProtocol` 生成 4 套兼顾 Dark/Light 语义令牌的完整主题视觉族（和紙、墨黒、朱印、藍染、常磐、排版度量）。 |
| **策略 (Strategy)** | 图谱布局策略（力学/階層/放射）、FSRS 记忆调度策略、触觉波形策略、三眼照妖镜学科诊断策略、多格式导出策略。 |
| **状态 (State)** | 费曼五阶段学习流转状态机（`S1_原典抜粋` → `S2_素描執筆` → `S3_三眼診断` → `S4_対話補完` → `S5_口述定着`）与 L0–L3 掌握度跃迁守卫。 |
| **观察者 (Observer)** | `DomainEventBus` 解耦文档编辑、三眼诊断完成、节点掌握度突破、FSRS 复盘提交、口述录制完成与 Widget/统计刷新。 |
| **装饰器 (Decorator)** | `WashiPaperDecorator`（和纸纹理噪点）、`SumiCardDecorator`（纸墨卡片边框与明暗阴影）、`FocusBloomDecorator`（焦点光晕）、`VernierSealDecorator`（印章认证标记）。 |
| **命令 (Command)** | `UndoableCommandStack` 封装图谱节点拖拽、连线增删、排版迁移与笔记修改，支持完整 Undo/Redo 与历史回放。 |

---

## 四、 编译、测试与 Gauntlet 质量门禁

1. 工程配置由 `project.yml` 单一真相源通过 `xcodegen generate` 生成。
2. 严禁跨并发边界传递非 `Sendable` 类型；UI 状态容器严格 `@MainActor`。
3. 每次波次完成后必须通过：
   - `xcodebuild build`（iPhone 17 与 iPad A16 模拟器均 0 Errors）
   - `xcodebuild test -only-testing:KataruNoteTests`（100% Pass，0 Failures）
   - 盲评 Critic 对照真实 MarginNote 5 与 Bear 截图检查 Dark/Light 实机画面，直至盲评选出 KataruNote。
