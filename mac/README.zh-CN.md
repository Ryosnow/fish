[English](README.md)

# 下班倒计时 — 源码说明

一个 macOS 原生菜单栏 + 悬浮窗小应用，Swift 5 / SwiftUI + AppKit，最低 macOS 13。

> 整体架构（模块分层、数据流、生命周期、设计决策、技术债）见 [ARCHITECTURE.zh-CN.md](ARCHITECTURE.zh-CN.md)；本文偏构建与逐模块实现细节。
> 模块文档见 [docs/zh-CN/](docs/zh-CN/)，版本时间线见 [CHANGELOG.zh-CN.md](CHANGELOG.zh-CN.md)，许可见 [LICENSE](LICENSE)。

## 语言

界面默认跟随 macOS 首选语言：第一项以 `zh` 开头则为中文，否则英文。英文是回退语言，也是源语言。设置页可选跟随系统、English 或中文。`Prefs.language` 为 0 / 1 / 2，旧配置缺这个字段时为 0。`L10n.apply` 在面板和菜单刷新之前执行。

`Sources/Model/L10n.swift` 提供 `L10n.t(english, chinese)` 与 `L10n.lang`。语录中英各一套，条数与原先相同（11 类，周一至周五各 14 条）：英文池在 `Sources/Model/Quotes.swift`，中文池 `quotesZH` / `weekdayQuotesZH` 在 `Sources/Model/Time.swift`，由 `Quotes.swift` 按 `L10n.lang` 选用。语录、天气文案、菜单、设置、tooltip 和辅助功能标签会本地化。用户填写的方案名、休息段名（例如迁移来的 `午休`）保持存储原文。

显示名：英文 `Off Work`，中文 `下班倒计时`（`Resources/en.lproj/InfoPlist.strings`、`Resources/zh-Hans.lproj/InfoPlist.strings`）。构建出的包目录仍是 `下班倒计时.app`。

## 构建

```bash
cd 其他/OffWorkCountdown
./build.sh
```

产物：`其他/下班倒计时.app`（已 ad-hoc 签名，可直接双击）。
在本 git 仓库里，源码目录是 `mac/`，`./build.sh` 会把 `下班倒计时.app` 生成在仓库根目录。上面的命令仍是本文档一直记载的路径。
需要 Xcode 或 Command Line Tools（用到 `swiftc`、`iconutil`、`sips`、`codesign`、`plutil`）。

## 目录

| 文件 / 目录 | 作用 |
| --- | --- |
| `Sources/main.swift` | **只放顶层代码**：启动入口 + `--version-check` / `--hotkey-check` / `--selftest` 三个分支（Swift 规定顶层可执行语句只能出现在 `main.swift`） |
| `Sources/App/` | `HotKey.swift`（Carbon 全局热键）、`Store.swift`（数据仓库 / 登录自启同步）、`FloatingPanel.swift`、`AppDelegate.swift`（生命周期 / 菜单栏 / Popover）、`WeatherService.swift` |
| `Sources/Model/` | `Prefs.swift`（偏好模型与向后兼容解码）、`Time.swift`（时间工具、状态模型、班次与进度纯计算、中文语录池、语录挑选）、`Weather.swift`（天气文案）、`L10n.swift`（`L10n.t` / `L10n.lang`）、`Quotes.swift`（英文语录池，以及按语言切换的 `QUOTES` / `WEEKDAY_QUOTES`） |
| `Sources/MenuBar/` | `Ring.swift`（`RingStatusView` 自绘进度环、色点与百分比绘制参数） |
| `Sources/UI/` | `Theme.swift`（语义色）、`Components.swift`、`PanelRoot.swift`、`SettingsComponents.swift`、`MenuView.swift`（今天的菜单面板）、`SettingsView.swift`（设置窗口） |
| `Sources/Tests/` | `SelfTest.swift`（98 项纯函数回归自测，覆盖两种语言） |
| `Info.plist` | `LSUIElement = true`（不显示 Dock 图标）等 |
| `Resources/` | `en.lproj` 与 `zh-Hans.lproj` 的 `InfoPlist.strings`（显示名） |
| `make_icon.py` | 纯标准库生成 1024px PNG 图标（无第三方依赖） |
| `build.sh` | 生成图标 → 收集 `Sources/**/*.swift` 编译 → 打包 → 签名 → 三项自检 |
| `docs/` | 9 份模块级项目文档的英文主文件；中文副本在 [docs/zh-CN/](docs/zh-CN/README.md) |

拆分要点：`main.swift` 曾 1798 行，顶层代码与库代码混放导致全局变量按源码顺序初始化、历史 `--selftest` 因此崩溃；拆分后各文件只放声明、`private` 顶层声明与使用者同文件，`build.sh` 用 `find` 收集全部 `.swift`（Swift 按文件名识别 `main.swift` 为入口，顺序无关）。详见 [项目结构](docs/zh-CN/项目结构.md)。

## 关键实现

> 架构全貌（分层、数据流、生命周期、设计决策）见 [ARCHITECTURE.zh-CN.md](ARCHITECTURE.zh-CN.md)；本节只列实现要点，模块细节见 [docs/zh-CN/](docs/zh-CN/)。

### 菜单栏

| 项 | 说明 |
| --- | --- |
| 宿主 | `NSStatusItem` → `NSStatusBarButton`；`RingStatusView` 作为子视图，`hitTest` 返回 nil 让事件穿透 |
| 三档 | `完整`（带时间）/ `精简`（到分钟，42pt）/ `进度环`（默认，带百分比 58pt、关掉 20pt） |
| 点击 / 高亮 | 系统 button 原生绘制；`NSPopoverDelegate` 调 `button.highlight(true/false)` 保持 |
| 降级 | `ringUnavailable`（button 创建失败）→ SF Symbol 三态图标 |

- 环从 12 点顺时针填充今日净工作进度；状态靠**形态编码**（进度弧 / 满环+中心点 / 虚线空环 / 极淡空心圈），色弱友好。
- 右下角色点四段纯色：0–25% 绿 `#5BAE84`、25–50% 黄 `#DFC25E`、50–75% 橙 `#E0A355`、75–100% 正红 `#FF2D2D`，仅「等下班」显示。
- 百分比 13.5pt 系统常规体、右对齐固定 2pt 边距；描边 `NSColor.controlTextColor` 适配深浅，仅值变化时 `needsDisplay`。
- 绘制参数由纯函数输出：`ringSegments` / `ringDotColor` / `ringDotGeometry` / `menuPercentText`。详见 [菜单栏进度环](docs/zh-CN/菜单栏进度环.md)。

### 设置面板

- 菜单面板（330×480）只放今天。设置是普通窗口，720×780，一组卡片整页滚动，没有折叠组。面板底栏是「立即隐身 / 设置… / 退出」。
- 设置里的文字是正文字号，和时间选择器、分段控件一样大。分组标题是正文加粗。
- Cursor 风格：分组标题在卡片外、白底细边框卡片 + `CardSeparator` 行间细线、黑白灰配色。
- `CheckRow` 用系统 `.toggleStyle(.checkbox)`；色板 / 工作日 / 迷你视图均为 `Button` + `.buttonStyle(.plain)`，带 VoiceOver label / value / `.isSelected`。
- `Store.timeError` 在菜单面板和设置窗口顶部各有一条可关闭的错误横幅。
- `PanelColor` 语义色：白底 `#FFFFFF`（深色 `#1C1C1E`）、卡片 `#F5F5F7`、次要文字 `#6E6E73`，由 `NSColor` dynamicProvider 适配深浅。

### 悬浮窗

- `NSPanel`：`.floating` / `.canJoinAllSpaces` / `.stationary` / `.fullScreenAuxiliary` / `.ignoresCycle`，`isMovableByWindowBackground = true`。
- 与设置面板统一为纯白底 + 细边框（不再用 `.ultraThinMaterial`）；`collapsed` 时变 46×30 迷你视图。
- 语义字体 `.caption / .footnote / .subheadline` + `@ScaledMetric` 跟随 Dynamic Type；高度由 `resizePanelToFit()` 自适应。
- 多显示器：`ensurePanelOnScreen()` 在恢复位置与屏幕参数变化时校验，避免拔掉外接屏后窗口跑丢。

### 时间与状态

- `shifts(around:)` 生成前后班次；`end <= start` 视为次日下班（跨零点）。
- `isWorkday()` 先查 `dayOverrides`（`yyyy-MM-dd` → 1 补班 / 0 放假）再回落每周工作日；启用的休息段从净工时扣除。
- `computeState(now, prefs)` 派生 `CountdownState`，是 SwiftUI 视图唯一数据源；悬浮窗语录按场景每分钟轮换，11 类 182 条 + 工作日按星期几的 5 组语气（70 条），中英各一套，详见 [语录](docs/zh-CN/语录.md)。
- **天气（可选）**：手填城市 → Open-Meteo 免费 API 取当前天气，总览一行 + 菜单栏 hover 显示；默认关闭、失败静默降级，详见 [天气](docs/zh-CN/天气.md)
- **多段休息**：`breakPeriods` 定义任意多段不计入工时的休息（午休、晚饭…），按班次裁剪、合并重叠后扣减当日进度与周工时；旧版午休设置自动迁移，详见 [休息时段](docs/zh-CN/休息时段.md)
- **周进度**：`weekTargetSeconds` / `weekWorkedSeconds` / `weekProgress` 按「本周累计净工时 ÷ 每周总工时」算进度，目标默认从作息规则自动求和、可手动覆盖；`displayProgress` 按 `progressMode` 给菜单栏环与百分比切换口径，悬浮窗保持当日。详见 [周进度](docs/zh-CN/周进度.md)
- **通用作息规则**：`schedule(for:_:)` 按「当天日期覆盖 > 星期规则 > 全局默认」解析当天作息，`shifts` 与 `nextWorkStart` 都走它。方案库 / 星期规则 / 今天调整全部由用户配置，无任何硬编码时间，详见 [作息规则](docs/zh-CN/作息规则.md)。

### 配色与主题

- 主色固定 `Color.primary`（近黑 / 深色近白）；数字、进度条、百分比、状态点全部单色无渐变，界面不再提供配色自定义。
- `Prefs.palette` / `customHex` 保留只为兼容旧配置，不再暴露 UI。
- `preferredScheme(theme)` 映射 0 跟随 / 1 深色 / 2 浅色。

### 系统能力

| 能力 | 实现 |
| --- | --- |
| 登录自启 | `SMAppService.mainApp.register()`，失败回退 `~/Library/LaunchAgents/com.rumor.offwork-countdown.plist` |
| 状态同步 | `Store.syncLaunchAtLogin()` 启动时 + 每次开面板校正，避免与系统设置脱节 |
| 全局热键 | Carbon `RegisterEventHotKey`（⌃⌥⌘H），无需辅助功能权限 |
| 隐身 | `stealth` / `stealthUntil`；`tick()` 到期自动恢复，手动隐身不跨重启 |
| 单实例 | 启动时检测同名 bundle 已运行则自退 |
| 持久化 | `UserDefaults` 单个 JSON（key `com.rumor.offwork-countdown.prefs.v1`），`Prefs.init(from:)` 用 `decodeIfPresent` 向后兼容；窗口位置一并保存 |
| 自检 | `--version-check` / `--hotkey-check` / `--selftest`（98 项纯函数回归，覆盖两种语言，失败退出非 0），`build.sh` 自动跑三项 |

## 修改默认值

编辑 `Sources/Model/Prefs.swift` 里的 `Prefs` 结构体：

```swift
var start: String = "09:00"
var end: String = "18:00"
var workdays: [Int] = [1, 2, 3, 4, 5]  // 0=周日 ... 6=周六
var showPanel: Bool = true
```

改完重新运行 `./build.sh`。已保存的用户设置会覆盖默认值，如需完全重置可执行
`defaults delete com.rumor.offwork-countdown`（会清除所有个人设置）。
