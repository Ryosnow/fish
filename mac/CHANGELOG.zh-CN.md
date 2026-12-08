[English](CHANGELOG.md)

# 更新日志

按时间倒序记录。`Info.plist` 的 `CFBundleShortVersionString` 当前为 **1.0**；这是个人小工具，不做语义化版本发布，改动以日期归档。模块级文档见 [docs/](docs/zh-CN/)，当前架构见 [ARCHITECTURE.md](ARCHITECTURE.zh-CN.md)。

## 2026-12-08

### 设置窗口
- 设置从菜单面板里挪出。菜单面板只留今天。设置是 720×780 的独立窗口，从菜单或「设置…」按钮打开。
- 窗口里的文字统一为正文字号，和系统时间选择器、分段控件一致。分组标题、行标题、说明和数值不再混用 caption 和 subheadline。

## 2026-12-08

### 设置页与语言开关
- 菜单面板改为两页：今天、设置。作息、周进度、悬浮窗、天气、方案、休息段和节假日都在「设置」里，按卡片摊开，不再用折叠组。行标题统一为 subheadline，说明文字仍是 caption。倒计时数字仍用大号。
- 设置 → 语言：跟随系统、English、中文。默认跟随系统，旧配置不会被改成另一种语言。`Prefs.language` 为 0 / 1 / 2，缺这个字段时解码为 0。English 和中文两个标签在两种语言里都保持原文。
- 右键「设置…」直接打开设置页。自测 94 → 98。

## 2026-12-08

### 界面语言与双语文档
- 界面跟随 macOS 首选语言：默认为英文；首选语言第一项以 `zh` 开头时为中文。这一轮还没有应用内语言切换；开关在同日稍后的设置页里补上。
- 文档以英文为主、中文为副本（`.zh-CN.md` 与 `mac/docs/zh-CN/`）。
- 包显示名本地化（英文 `Off Work` / 中文 `下班倒计时`），通过 `Resources/en.lproj/InfoPlist.strings` 与 `Resources/zh-Hans.lproj/InfoPlist.strings`；构建出的应用包目录仍是 `下班倒计时.app`。
- 语录池中英各一套（11 类，周一至周五各 14 条）。英文池在 `Sources/Model/Quotes.swift`，中文池 `quotesZH` / `weekdayQuotesZH` 在 `Sources/Model/Time.swift`，由 `Quotes.swift` 里的 `QUOTES` / `WEEKDAY_QUOTES` 按 `L10n.lang` 选用。`Sources/Model/L10n.swift` 提供 `L10n.t` / `L10n.lang`。Swift 文件数为 18。
- 自测覆盖两种语言（85 → 94）。用户填写的方案名、休息段名（例如迁移来的 `午休`）不自动翻译。

## 2026-12-08

### 文档整理（面向后续接手维护）
- 新增 [维护指南](docs/zh-CN/维护指南.md)：项目位置、构建 → 同步 `/Applications` → GitHub 发布流程、16 文件结构速览、测试手段、10 条真实踩过的坑、文档体系与「一次改动的标准流程」。
- 全面更新 [ARCHITECTURE.md](ARCHITECTURE.zh-CN.md)：技术栈加 URLSession/WeatherService、文件树与 mermaid 补 2 个新文件与天气链路、启动顺序补 `syncWeather()`、设计决策补最近 6 项（配置化作息 / 多段休息 / 周进度口径 / 天气方案 A / 星期语气等）、技术债补 `/Applications` 同步自动化、文档清单补全。
- 修正过时的计数与表述：14 → 16 个 Swift 文件、docs「3 份/8 份」→ 9 份模块文档、项目 12 → 13 份 Markdown、3 Tab → 4 Tab、历史评审措辞；[docs/README.md](docs/zh-CN/README.md) 索引加入天气与维护指南。

## 2026-12-08

### 新增：天气（可选，方案 A）
- 总览 Tab 标题下加一行天气（`SF Symbol + 26° 毛毛雨 · 深圳（23–28°）`），菜单栏 hover tooltip 追加「今天 …」。
- 方案 A：手填城市 + Open-Meteo 免费 API（geocoding 换经纬度并缓存、forecast 取当前温度 / WMO code / 最高最低），30 分钟刷新；**不需要定位权限 / 账号 / API key**。
- 默认关闭，「显示」Tab 加开关 + 城市输入（「应用」才写入，避免逐字请求）；失败 / 关闭 → 静默不显示，其它功能仍离线。
- 只发城市名与经纬度，不上传本地数据（会暴露 IP 给 open-meteo.com，已在文档说明）；URLSession 关闭磁盘缓存避免 Cache.db 噪音。
- 总览天气区加大：26pt 图标 + 18pt 主文案 + 副文案可多行，拆出 `weatherPrimary` / `weatherSecondary` 纯函数；离屏渲染确认布局完整。
- 纯函数自测 80 → 85 项（WMO 映射、文案格式、主/副文案、hover 文案、旧配置兼容）；实测两个 API 字段与端到端请求成功。

## 2026-12-07

### 修复：「隐身 30 分钟」需要点两次才生效
- 根因：Combine 的 `@Published` 在 **willSet** 发布，而 `applyPrefs` 里读 `store.isStealth`（此时还是旧值）；`stealthFor` 又拆成 `stealth = false`、`stealthUntil = ...` 两次赋值，第一次点击时联动拿到滞后一拍的隐身状态，悬浮窗没被隐藏，第二次点击才生效。
- 修复：`toggleStealth` / `reveal` / `stealthFor` 统一走 `set(stealth:until:)` 一次性写入；`applyPrefs` 与 `refreshMenuStates` 改用 sink 传来的新值 `p` 判断隐身，不再读 `store.isStealth`。
- `Store` 支持注入 `UserDefaults`（默认 `.standard`），自测用隔离 suite 覆盖「一次调用即生效 / 可恢复」；纯函数自测 78 → 80 项。

## 2026-11-17

### 语录扩充
- 悬浮窗轮换短句从 9 类 29 条扩到 **11 类 182 条**；其中**上班中**的 `far/mid/hour/minutes/final/night` 六类各 18–26 条，主题覆盖会议、需求、代码、邮件、提交、犯困、喝水、收尾、摸鱼，沿用「温和打工人幽默、一句一 emoji」的风格。
- 新增 `break`（休息段进行中）与 `night`（21:00–06:00 仍在工作）两类；`late` 由固定单句改为轮换。
- 所有分支统一走 `pick` 按分钟轮换，池子变大后循环周期从 3–4 分钟延长到 5–10 分钟。
- 新增**按星期几给不同语气**：周一缓启动、周二按部就班、周三偏文艺、周四有盼头、周五轻快，各 14 条共 70 条；工作日白天（距下班 ≥1h）优先，深夜/周末/临下班保持原逻辑。风格选偏文艺的轻幽默，emoji 未改动。
- 纯函数自测 67 → 78 项（池子完整性、工作时段每类不少于 18 条、星期语气生效与边界、各时段非空、深夜与白天分池、休息中取自 break 池）；详见 [语录](docs/zh-CN/语录.md)。

## 2026-11-16

### 新增：通用多段不计入工时的休息
- 原「午休不计入进度」泛化为 `breakPeriods`：每段有名称 / 起止 / 开关，可任意增删（午休、晚饭、下午茶…），零预置时间。
- `Shift` 改为多段 `breaks`，`dayShift` 按班次裁剪、合并重叠段；`totalWork` / `breakElapsed` / `currentBreak` 同步支持。
- 状态文案 `休息中（{段名}）🍚`，`sub` 显示已扣段数；周目标与周累计净工时自动跟随扣除。
- 旧配置 `breakEnabled/breakStart/breakEnd` 自动迁移成第一段「午休」，用户现有 12:00–14:00 不丢；删段后重启不会复活。
- 「作息」Tab 新增「不计入工时的时段」卡片（增删 / 编辑起止 / 开关），离屏渲染确认布局完整。
- 纯函数自测 58 → 67 项；详见 [休息时段](docs/zh-CN/休息时段.md)。

## 2026-11-13

### 修复
- 作息 Tab「上下班时间」行：`Text("上班")` / `Text("下班")` 曾被 HStack 压缩成竖排（看起来像乱码、挤占页面），改为两行布局 + `.lineLimit(1).fixedSize()`。
- 所有 `DatePicker` 去掉强制 `.frame(width:)`，改用 `.fixedSize()` 保留内在宽度，避免时间/日期字段被裁切。
- 设置面板高度 420pt → 480pt，适配两行布局与新增卡片后两个 Tab 都不需滚动。

### 新增：周进度（当日 / 本周口径切换）
- 新增第 4 个 Tab「周进度」：口径分段控件、每周总工时（自动求和 / 手动固定 Stepper）、本周累计净工时 / 目标 / 剩余 / 进度条。
- `weekTargetSeconds` / `weekWorkedSeconds` / `weekProgress` / `displayProgress` 四个纯函数；周目标默认从本周作息规则自动求和，允许手动覆盖。
- 菜单栏圆环与百分比可在两种口径切换：周模式环改为纯周进度弧、百分比 1 位小数、项宽 58→68pt；右键菜单可一键切换；悬浮窗保持当日进度不变。
- 纯函数自测 46 → 58 项；详见 [周进度](docs/zh-CN/周进度.md)。

### 新增：通用作息规则
- 做成**零硬编码时间、零预设星期**的配置化机制，任何人都能按自己的班表配置（否决了写死「周五 17:30」等个人化快捷按钮的方案）。
- `WorkSchedule`（命名方案，纯模板）+ 三类绑定规则：全局默认 / 星期规则 / 日期覆盖；优先级「日期 > 星期 > 默认」，与现有补班 / 放假正交。
- 界面：「作息」Tab 新增「作息方案」「每周规则」（默认折叠），总览 Tab 新增「今天下班时间」（默认收起，标题行显示当前下班时间；展开后可调整）。
- 旧配置无新字段 → 解码为空，行为完全不变；纯函数自测 38 → 46 项。详见 [作息规则](docs/zh-CN/作息规则.md)。

## 2026-11-11

### 结构与工程
- `main.swift`（1798 行）拆为 14 个按职责分层的 Swift 文件（`App/` / `Model/` / `MenuBar/` / `UI/` / `Tests/`）；`build.sh` 改为 `find Sources -name '*.swift'` 收集全部文件编译。顶层可执行代码只留在 `main.swift`，根除全局变量按源码顺序初始化导致的 `--selftest` segfault。
- 新增 [ARCHITECTURE.md](ARCHITECTURE.zh-CN.md)、[CHANGELOG.md](CHANGELOG.zh-CN.md)、LICENSE；README「关键实现」重写为结构化小节；3 份设计文档标注为历史决策记录。
- 归档早期网页版与旧色点预览到 `../archive/`。

### 界面
- 设置面板按 Cursor / macOS 系统设置风格重做：分组标题在卡片外、白底细边框卡片、行间细线、黑白灰配色、每 Tab 大标题。
- 所有开关改为系统复选框（`CheckRow`），取消蓝色胶囊 `.switch`。
- 取消配色自定义：主色固定 `Color.primary`，语义色 `PanelColor` 提供浅/深两套值；数字、进度条、百分比、状态点全部单色无渐变。
- 悬浮窗与设置面板统一为纯白底（不再用 `.ultraThinMaterial`）；小字改语义字体 + `@ScaledMetric` 支持 Dynamic Type；收缩态 emoji 换 `clock` SF Symbol。

### 修复
- `Store.timeError` 改为跨 Tab 统一可关闭错误横幅（此前登录自启失败在「显示」Tab 看不到反馈）。
- 色板 / 工作日按钮 / 迷你视图由 `onTapGesture` 改为 `Button` + `.buttonStyle(.plain)`，补 VoiceOver label / value / `.isSelected`。
- `Store.syncLaunchAtLogin()` 启动时与每次打开面板校正登录自启开关，与系统设置真实状态同步。
- 纯函数自测 37 → **38 项**（新增登录自启状态同步断言）。

## 2026-11-10

- 菜单栏新增「进度环」档：自绘细圆环 + 右下四段阶段色点 + 右侧百分比；环从 12 点顺时针填充净工作进度，状态靠形态编码（色弱友好）。
- 点击高亮回归系统原生 `NSStatusBarButton`（`RingStatusView` 作为子视图、`hitTest` 穿透），删掉自绘高亮与 `mouseDown` 接管，编译废弃警告消失。
- 时间模型完善：跨零点班次、午休扣除净工时、节假日 / 调休按日期覆盖、周五下班后跨周末倒数修正。
- 配色经历多轮迭代（低饱和预设 → apple.com 风格 → 系统强调色 → 最终固定黑白灰）。
- 设置面板收敛为 3 个 Tab + 分组卡片 + 「高级」折叠（渐进式披露）。

## 2026-11-02 ~ 11-05

- 从早期 HTML 网页版改为 macOS 原生菜单栏应用：`LSUIElement`（无 Dock 图标）、悬浮窗、隐身 / 收缩、全局热键 ⌃⌥⌘H、单实例、`UserDefaults` 持久化。
- 早期网页版保留在 `../archive/下班倒数计时器.html`，可在别的电脑当备用。
