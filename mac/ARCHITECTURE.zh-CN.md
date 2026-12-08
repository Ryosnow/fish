[English](ARCHITECTURE.md)

# 下班倒计时 — 项目架构

> 版本 1.0 · 更新 2026-11-11 · 面向后续维护与二次开发
>
> 本文描述「是什么、怎么组织、为什么这么设计」。构建与逐模块实现细节见 [README.md](README.zh-CN.md)，模块级文档见 [docs/zh-CN/](docs/zh-CN/)。

---

## 1. 系统定位与约束

一个 **macOS 菜单栏常驻的小工具**：在菜单栏显示下班倒计时，可选桌面悬浮窗，左键弹出今天的面板，设置在单独窗口，全局热键一键隐身。

| 约束 | 值 |
| --- | --- |
| 应用形态 | `LSUIElement = true`（无 Dock 图标）。打开设置时激活应用，窗口才能接收键盘 |
| UI 宿主 | 5 个相互独立的宿主：菜单栏项、今天的 Popover、设置窗口、悬浮窗、右键菜单 |
| 进程 / 数据 | 单进程、纯本地、无网络请求、无数据库、无第三方框架 |
| 持久化 | `UserDefaults` 单个 JSON 字符串 + 窗口位置 |
| 目标平台 | macOS 13.0+ / arm64 / Swift 5（`xcrun swiftc` 直接编译） |
| 签名 | ad-hoc（`codesign --sign - --identifier com.rumor.offwork-countdown`） |
| Bundle | 包目录仍是 `下班倒计时.app`（不改名）。`CFBundleExecutable` OffWorkCountdown，版本 1.0。显示名随语言：英文 `Off Work`、中文 `下班倒计时`（`Resources/en.lproj/InfoPlist.strings`、`Resources/zh-Hans.lproj/InfoPlist.strings`） |

**不做什么**：除天气（可选、默认关闭、手填城市）外不联网，不同步、不收集数据、不提供自动更新、不做工时统计报表。这些不是遗漏，是保持「轻量小工具」定位的主动取舍。

**界面语言**：设置里可以指定英文或中文。`Prefs.language` 为 0（跟随系统）、1（英文）或 2（中文）。默认 0：首选语言第一项以 `zh` 开头则为中文，否则英文（英文是回退，也是源语言）。`L10n.apply` 在 `Store` 里、界面刷新之前执行；`AppDelegate` 只在语言真的变化时重建 AppKit 菜单。`L10n.t(english, chinese)` / `L10n.lang` 在 `Model/L10n.swift`。语录、天气文案、菜单、设置、tooltip 和辅助功能标签本地化；用户填写的方案名与休息段名（例如迁移来的 `午休`）保持存储原文。

---

## 2. 技术栈

| 层 | 框架 / 工具 | 用途 |
| --- | --- | --- |
| 声明式视图 | SwiftUI | `MenuView`、`PanelRoot` 及全部 UI 组件 |
| 系统宿主 | AppKit | `NSStatusItem` / `NSStatusBarButton` / `NSPopover` / `NSPanel` / `NSMenu` |
| 自绘 | AppKit + CoreGraphics | `RingStatusView`（`NSView` + `CGContext` 画进度环） |
| 状态 | Combine | `ObservableObject` / `@Published` / `sink` |
| 全局热键 | Carbon | `RegisterEventHotKey`（⌃⌥⌘H，无需辅助功能权限） |
| 登录自启 | ServiceManagement | `SMAppService.mainApp`，失败回退 LaunchAgent plist |
| 天气（可选） | URLSession / Foundation | `WeatherService` → Open-Meteo；不用 CoreLocation、无需定位权限 |
| 构建 | bash + python3 | [build.sh](build.sh) / [make_icon.py](make_icon.py) / `iconutil` / `codesign` |

SwiftUI 与 AppKit 混用是**有意为之**：视图内容用 SwiftUI 写，但菜单栏项、Popover、无边框悬浮窗、全局热键只有 AppKit / Carbon 能提供。

---

## 3. 模块分层

```
OffWorkCountdown/
├── Sources/
│   ├── main.swift                  启动入口 + 3 个 CLI 自检分支（唯一含顶层代码的文件）
│   ├── App/
│   │   ├── AppDelegate.swift       生命周期、四大宿主组装、设置联动、右键菜单
│   │   ├── Store.swift             数据仓库：偏好发布、状态派生、登录自启同步
│   │   ├── FloatingPanel.swift     无边框 NSPanel
│   │   ├── HotKey.swift            Carbon 全局热键（含 3 个文件私有全局变量）
│   │   └── WeatherService.swift    Open-Meteo 请求、30 分钟刷新、失败静默降级
│   ├── Model/
│   │   ├── Prefs.swift             偏好模型、向后兼容解码、校验
│   │   ├── Time.swift              时间工具、状态模型、中文语录池、班次与进度纯计算、语录挑选
│   │   ├── Weather.swift           天气数据 + WMO 映射 / 文案纯函数
│   │   ├── L10n.swift              L10n.t(english, chinese)、L10n.lang
│   │   └── Quotes.swift            英文语录池；QUOTES / WEEKDAY_QUOTES 按 L10n.lang 切换
│   ├── MenuBar/
│   │   └── Ring.swift              进度环自绘视图 + 4 个绘制参数纯函数
│   ├── UI/
│   │   ├── Theme.swift             语义色、动态深浅配色、主题映射
│   │   ├── Components.swift         DigitsText / ProgressBar
│   │   ├── PanelRoot.swift          悬浮窗内容（完整态 / 收缩态 / 右键菜单）
│   │   ├── SettingsComponents.swift CardSeparator / SettingsCard / CheckRow
│   │   ├── MenuView.swift           今天的菜单面板
│   │   └── SettingsView.swift       设置窗口
│   └── Tests/
│       └── SelfTest.swift           98 项纯函数回归自测
├── Info.plist
├── make_icon.py
├── build.sh
├── README.md
├── ARCHITECTURE.md                 ← 本文
└── docs/                           模块级项目文档 9 份（见 docs/README.md）
```

```mermaid
graph TD
    main[main.swift<br/>启动 + CLI] --> AD[App/AppDelegate]
    AD --> Store[App/Store]
    Store --> WS[App/WeatherService]
    WS --> WModel[Model/Weather]
    WS --> Net[(Open-Meteo)]
    AD --> HotKey[App/HotKey]
    AD --> FP[App/FloatingPanel]
    AD --> Menu[MenuBar/Ring]
    AD --> MV[UI/MenuView]
    AD --> PR[UI/PanelRoot]
    Store --> Model[Model/Prefs + Time]
    MV --> Store
    PR --> Store
    MV --> Theme[UI/Theme]
    PR --> Theme
    MV --> SC[UI/SettingsComponents]
    PR --> C[UI/Components]
    WS --> Store
    Tests[Tests/SelfTest] --> Model
    Tests --> WModel
    Menu --> Model
```

### 依赖规则

- **Model 层是纯的**：`Prefs.swift` / `Time.swift` / `Weather.swift` / `L10n.swift` / `Quotes.swift` 只 `import Foundation`，不依赖任何 UI 框架；时间计算、天气文案、作息优先级、多段休息裁剪全部是可单测的纯函数。
- **UI 层不碰宿主**：SwiftUI 视图只通过 `@EnvironmentObject var store` 读写数据，不直接创建 / 操作 `NSWindow` / `NSStatusItem`。
- **AppDelegate 是唯一组装者**：创建四大宿主、绑定 `$prefs` sink、注册热键、监听通知，其他模块不互相持有。
- **Store 是唯一数据源**：持有 `WeatherService` 并把 `@Published weather` 转发给视图；天气服务只在开关开启且有城市时启动。
- **MenuBar/Ring.swift 只服务菜单栏**：被 `AppDelegate` 独占使用。
- **Tests/SelfTest.swift 只依赖 Model 纯函数**（另外用 `NSFont` 测百分比文字宽度，因此额外 `import AppKit`）。自测覆盖两种语言。
- 3 个热键全局变量与 `registerGlobalHotKey` 同在 `App/HotKey.swift`。英文语录在 `Model/Quotes.swift`，中文语录在 `Model/Time.swift`；`Quotes.swift` 里的 `QUOTES` / `WEEKDAY_QUOTES` 按 `L10n.lang` 选用。`workingQuote` / `computeState` 在 `Model/Time.swift`。

---

## 4. 构建与运行入口

`Sources/main.swift` 只有约 28 行，**只放顶层可执行代码**：

| 分支 | 作用 |
| --- | --- |
| `--version-check` | 打印版本与系统版本，验证可执行文件 / 动态库可加载 |
| `--hotkey-check` | 注册一次全局热键，检测是否被占用 |
| `--selftest` | 跑 `runSelfTest()` 的 98 项纯函数断言，失败退出非 0 |
| 默认 | `NSApplication.shared` → `AppDelegate` → `setActivationPolicy(.accessory)` → `app.run()` |

> **为什么入口这么瘦**：Swift 规定顶层可执行语句只能出现在 `main.swift`。旧版把 1798 行库代码和入口混在一起，全局变量按源码顺序初始化，`--selftest` 曾因 `QUOTES` 未初始化而 segfault。拆分后全局常量由编译器按需惰性初始化，该陷阱消失。详见 [项目结构](docs/zh-CN/项目结构.md)。

[build.sh](build.sh) 四步：

1. `make_icon.py` 生成 1024px PNG → `sips` 切 10 个尺寸 → `iconutil` 打包 `AppIcon.icns`
2. `find Sources -name '*.swift' | sort` 收集**全部** Swift 文件 → `xcrun swiftc -O -target arm64-apple-macosx13.0` 编译到 `.app/Contents/MacOS/`
3. 复制 `Info.plist` → `plutil -lint` → `codesign --force --sign -`
4. `codesign -v` + 依次跑 3 个 CLI 自检

产物：`../下班倒计时.app`（与本源码目录同级）。`main.swift` 由**文件名**被识别为入口，与其他文件的传入顺序无关。

---

## 5. 领域模型

### 5.1 `Prefs`（`Model/Prefs.swift`）

唯一持久化结构，`Codable`，22 个字段。`init(from:)` 对每个字段用 `decodeIfPresent`，**旧配置缺字段不报错**；`validated()` 做范围收敛。

| 分组 | 字段 |
| --- | --- |
| 作息 | `start` / `end`（HH:mm，全局默认）、`workdays`（0=日…6=六）、`breakEnabled` / `breakStart` / `breakEnd`、`dayOverrides`（`yyyy-MM-dd` → 1 补班 / 0 放假）、`schedules` / `weekdayRules` / `dateOverrides`（作息规则）、`progressMode` / `weeklyTargetHours`（进度口径）、`breakPeriods`（休息段）、`weatherEnabled` / `weatherCity`（天气，见 [天气](docs/zh-CN/天气.md)） |
| 悬浮窗 | `showPanel`、`compact`、`alwaysOnTop`、`panelOpacity`、`panelOrigin`、`collapsed` |
| 菜单栏 | `menuStyle`（0 完整 / 1 精简 / 2 进度环）、`menuPercent` |
| 外观 | `theme`（0 跟随 / 1 深 / 2 浅） |
| 系统 | `launchAtLogin`、`sound` |
| 隐身 | `stealth`、`stealthUntil` |
| **已废弃** | `palette`、`customHex` — 界面已移除配色自定义，字段保留仅为兼容旧 JSON，不再被 UI 读写 |

### 5.2 状态类型

| 类型 | 含义 |
| --- | --- |
| `Phase` | `before`（上班前）/ `working`（工作中）/ `off`（已下班）/ `rest`（休息日） |
| `Shift` | 一次班次的起止区间，由 `shifts(around:)` 生成 |
| `CountdownState` | 视图唯一数据源：`title` / `digits` / `label` / `sub` / `quote` / `progress` / `menu` / `menuShort` |

### 5.3 时间线（全部纯函数，`Model/Time.swift`）

- `shifts(around:)`：生成前后班次区间；`end <= start` 视为**跨零点**（次日下班）
- `isWorkday()`：先查 `dayOverrides`，未覆盖再回落到每周 `workdays`
- `nextWorkStart()`：向后最多 14 天找下次上班（解决周五下班后跨周末的倒数）
- `workdaysThisWeek()`：本周工时
- `computeState(now, prefs)`：聚合出 `CountdownState`；启用的休息段从净工时中扣除
- `workingQuote()`：按剩余时长从 `Quotes.swift` 的 `QUOTES` 池挑文案（纯按日期取模，稳定不随机；中英各一套）
- `statusIconName()`：文字档 / 降级路径用的 SF Symbol 三态映射

### 5.4 进度环绘制参数（`MenuBar/Ring.swift`）

| 函数 | 输出 |
| --- | --- |
| `ringSegments(phase:progress:isStealth:)` | 底环透明度 / 进度 / 虚线 / 实色弧 / 中心点 |
| `ringDotColor(phase:progress:isStealth:)` | 四段纯色：0–25% 绿 / 25–50% 黄 / 50–75% 橙 / 75–100% 正红；仅「等下班」显示 |
| `ringDotGeometry(ringCenter:ringRadius:)` | 色点位置与半径（压住环右下角一小段） |
| `menuPercentText(progress:isStealth:)` | `41%` 文案，隐身时 `nil`，`100%` 右对齐不越界 |

把绘制参数抽成纯数据，是为了让 98 项自测能覆盖形态与边界，而不必渲染视图。

---

## 6. 数据流

```mermaid
graph LR
    T[Timer 0.5s] -->|tick| Now[Store.now @Published]
    Now --> State[Store.state<br/>computeState 派生]
    State --> UI[SwiftUI 视图重算]
    W[写入 prefs] -->|didSet| Save[save → UserDefaults JSON]
    W -->|@Published sink| Apply[AppDelegate.applyPrefs]
    Apply --> Rebuild[重建菜单栏 / 面板可见性 / 外观]
    Apply --> Sync[登录自启状态同步]
    WSvc[WeatherService 30min] -->|@Published| WState[Store.weather]
    WState --> WUI[总览天气区 + 菜单栏 hover]
```

- **读**：视图通过 `@EnvironmentObject` 拿 `Store`，`store.state` 是每帧派生的计算属性，不缓存。
- **写**：目前有两条路径 —— `Store` 方法（`setStart` / `setEnd` / `toggleDay` / `setLaunchAtLogin` / `syncLaunchAtLogin`）与视图里直接写 `store.prefs.xxx`（约 30 处）。**这是已知的待统一点**（见 §14）。
- **持久化**：`prefs` 的 `didSet` 直接 `save()` 写 `UserDefaults`（key `com.rumor.offwork-countdown.prefs.v1`），改动即时生效、重启保留。
- **天气**：独立链路（`WeatherService` → `Store.weather`），失败时 `nil`，不进入倒计时计算。
- **菜单栏环**：`updateStatusItem()` 比较上次值，仅变化时 `needsDisplay`，避免 0.5s 无意义重绘。
- **悬浮窗高度**：`resizePanelToFit()` 用 `NSHostingView.fittingSize` 重算，配合 `@ScaledMetric` 适配 Dynamic Type。

---

## 7. 启动与生命周期

`AppDelegate.applicationDidFinishLaunching` 的顺序是有依赖的，不要随意调整：

| # | 步骤 | 说明 |
| --- | --- | --- |
| 1 | 单实例检测 | 同名 bundle 已运行则激活对方并自退，避免菜单栏出现多个图标 |
| 2 | 隐身状态清理 | 手动 `stealth` 不跨重启；`stealthUntil`（临时隐身）按到期时间保留 |
| 3 | `syncLaunchAtLogin()` | 读 `SMAppService.mainApp.status` + LaunchAgent plist，校正开关 |
| 4 | `setActivationPolicy(.accessory)` | 无 Dock 图标 |
| 5 | `buildContextMenu()` / `setupStatusItem()` / `setupPanel()` / `setupPopover()` | 组装四大宿主 |
| 6 | `$prefs.sink { applyPrefs }` | 偏好变化联动 |
| 7 | `Timer`（0.5s，`RunLoop.common`）+ 立即 `tick()` | 驱动倒计时 |
| 8 | `registerGlobalHotKey` | ⌃⌥⌘H，失败只记日志、不影响其他入口 |
| 9 | 通知监听 | `windowDidMove`（记位置）、`owOpenSettings`、`didChangeScreenParameters` |
| 10 | 延迟 0.4s / 1.2s `resizePanelToFit()` | 等 SwiftUI 首次布局完成后精修窗口尺寸（幂等） |

`Store.init` 在所附表之前完成：`syncLaunchAtLogin()` 之后由 `syncWeather()` 依据 `weatherEnabled` / `weatherCity` 启动天气服务；天气每 30 分钟刷新，与倒计时 tick 无关。

`applyPrefs` 负责：重建状态栏（档位 / 百分比开关变化时）、`panel.setIsVisible(p.showPanel && !isStealth)`、隐身时关闭已打开的 Popover、主题与透明度同步。

`ensurePanelOnScreen()` 在屏幕参数变化时校验窗口位置是否仍在任一可见屏幕内，避免拔掉外接屏后窗口跑丢。

---

## 8. 五个 UI 宿主

| 宿主 | AppKit 类型 | 内容 | 层级 / 特性 | 交互 |
| --- | --- | --- | --- | --- |
| 菜单栏项 | `NSStatusItem` → `NSStatusBarButton` | `RingStatusView` 作为 button 子视图 | `layer 25`，常驻 | 左键开 Popover，右键开 `NSMenu`，悬停显示详情 |
| 今天的面板 | `NSPopover`（330×480） | `MenuView` | 瞬时、失焦自动关闭 | 今天，加上立即隐身 / 设置… / 退出 |
| 设置窗口 | `NSWindow`（720×780，最小 640×520） | `SettingsView` | 普通可获焦窗口。只开一个；因为是菜单栏应用，用 `orderFrontRegardless` 放到前面 | 全部设置卡片。从菜单、悬浮窗或面板上的按钮打开 |
| 悬浮窗 | `NSPanel`（`FloatingPanel`） | `PanelRoot` | `.floating` / `.canJoinAllSpaces` / `.nonactivatingPanel` / `isMovableByWindowBackground` | 可拖动、右键菜单、可收缩成 46×30 |
| 右键菜单 | `NSMenu` | 系统菜单项 | 由 `buildContextMenu()` 构建 | 隐身 / 收缩 / 设置 / 退出 |

### 为什么用 `NSStatusBarButton` 而不是 `statusItem.view`

早期版本用已废弃的 `statusItem.view` 自绘，系统**完全不接管**高亮与点击反馈，只能自己仿颜色、圆角、透明度，怎么都对不齐相邻图标。现在：

- 系统 `NSStatusBarButton` 负责点击 / 高亮 / 菜单；
- `RingStatusView` 的 `hitTest` 返回 `nil`，鼠标事件穿透到 button，它只负责画内容；
- `NSPopoverDelegate.popoverDidShow/DidClose` 调 `button.highlight(true/false)` 保持面板打开期间的高亮；
- 若 button 创建失败，`ringUnavailable` 降级到 SF Symbol 三态图标档。

---

## 9. 设置面板结构

`MenuView` 是今天的菜单面板。`SettingsView` 是单独的设置窗口，整页滚动，没有折叠组。设置里的文字是正文字号，和系统控件一致。

| 页 | 内容 |
| --- | --- |
| 今天 | 大号倒计时、进度条 + 百分比、状态说明、**今天下班时间（始终可见）**、快捷键提示 |
| 设置 | 语言、上下班与工作日、不计入工时的时段、本周口径与工时、菜单栏、悬浮窗（含主题和透明度）、天气、作息方案、每周规则、日期、提示音与登录自启 |

- 分组标题在卡片外，卡片白底细边框 + `CardSeparator` 行间细线（Cursor 设置页风格）。
- 所有开关是 `CheckRow`（macOS 原生 `.toggleStyle(.checkbox)`，蓝色方块 + 标题 + 一行说明）。
- 色板 / 工作日按钮 / 迷你视图均用 `Button` + `.buttonStyle(.plain)`，带 `accessibilityLabel` / `accessibilityValue` / `.isSelected`，支持键盘与 VoiceOver。
- `Store.timeError` 在菜单面板和设置窗口顶部各有一条可关闭的错误横幅。

---

## 10. 配色与主题

- `PanelColor`（`UI/Theme.swift`）：`background` 纯白 / 深色 `#1C1C1E`，`card` `#F5F5F7`，`secondary` `#6E6E73`；全部由 `appleColor(light:dark:)` 通过 `NSColor` dynamicProvider 提供深浅两套值。
- `paletteColor(_:)` 固定返回 `Color.primary`（近黑 / 深色近白）。数字、进度条、百分比、状态点全部**单色、无渐变**，界面不再提供配色自定义。
- `preferredScheme(theme)` 映射 0/1/2 到 `.none / .dark / .light`。
- 唯一彩色来自系统强调色（复选框选中态），由系统控制、自动适配。

---

## 11. 隐身与收缩

| 状态 | 字段 | 表现 |
| --- | --- | --- |
| 手动隐身 | `stealth = true` | 悬浮窗隐藏、Popover 关闭、菜单栏环降为极淡空心圈、文字档强制只留图标；**不跨重启** |
| 临时隐身 | `stealthUntil` 时间戳 | 同上，`tick()` 到期自动 `clearExpiredStealth()`；跨重启按时间判断 |
| 收缩 | `collapsed = true` | 悬浮窗变 46×30 的 `clock` + `plus` 小图标，完全不显示数字 |

`isStealth` 是派生属性：`prefs.stealth || (stealthUntil ?? 0) > 现在`。⌃⌥⌘H 切换手动隐身；隐身时点击菜单栏时钟图标也能恢复。

---

## 12. 持久化与兼容性

- 单一 key：`com.rumor.offwork-countdown.prefs.v1`，值为 `Prefs` 的 JSON。
- 新增字段一律走 `decodeIfPresent`，旧配置可平滑升级；`palette` / `customHex` 保留但不使用。
- 窗口位置 `panelOrigin` 单独记录，`windowDidMove` 更新；启动时与屏幕参数变化时由 `ensurePanelOnScreen()` 校验。
- 登录自启有两套落点：`SMAppService.mainApp`（优先）与 `~/Library/LaunchAgents/com.rumor.offwork-countdown.plist`（回退）。`syncLaunchAtLogin()` 任一启用即视为开，避免与「系统设置 → 通用 → 登录项」脱节。

---

## 13. 设计决策记录（摘要）

| 决策 | 原因 | 被否掉的替代 |
| --- | --- | --- |
| 用 `NSStatusBarButton` + 子视图 | 系统原生高亮 / 点击 / 菜单，无需自己仿 | 已废弃的 `statusItem.view` 自绘高亮 |
| 设置面板纯白底 + 分组卡片 | 统一 Cursor / macOS 系统设置观感，避免材质透出壁纸 | `.ultraThinMaterial` 半透明 |
| 复选框替代蓝色胶囊开关 | 用户偏好；与系统设置一致 | `.toggleStyle(.switch)` |
| 取消配色自定义 | 克制、减少维护面；固定黑白灰 | 7 色板 + 取色器 |
| 今天 + 设置，卡片，不折叠 | 配置集中在一页，行字号统一 | 四个 Tab 和折叠组 |
| 语义字体 + `@ScaledMetric` | 支持 Dynamic Type、去掉 <12pt 小字 | 写死 `.system(size:)` |
| `main.swift` 只放入口 | 根除全局变量按源码顺序初始化导致的 selftest segfault | 单文件 1798 行 |
| 一键 `build.sh` 直接 swiftc | 轻量、无需 Xcode / SwiftPM，产出可直接双击的 .app | Xcode 工程 / SwiftPM bundle |
| 作息规则通用配置化 | 别人也能按自己班表配，不针对某个人写死 | 硬编码「周五 17:30」等个人化预设 |
| 休息段通用多段 | 午休 / 晚饭 / 下午茶任意增删，零预置时间 | 只加一个 `dinnerEnabled` 字段 |
| 周进度口径切换 | 当日 / 本周可直接切；周目标自动从作息求和、可手动覆盖 | 双环同时显示 |
| 天气方案 A（手填城市 + Open-Meteo） | 免费无 key、无需定位权限；默认关闭、失败静默 | 自动定位（要权限）/ WeatherKit（要付费账号）|
| 语录按星期给语气 | 一周节奏渐变，偏文艺轻幽默、不动 emoji | 毒舌风格（与既有文案割裂）|
| 语言开关，默认跟随系统 | `Prefs.language` 0 / 1 / 2。English 与中文保持原文。不翻译用户填写的名称 | 翻译用户自己填的名称 |

模块级细节见 [docs/zh-CN/](docs/zh-CN/) 下 9 份项目文档（索引 [docs/zh-CN/README.md](docs/zh-CN/README.md)）。

---

## 14. 已知技术债与后续路线

按历史代码结构评审的优先级，第 1 项已完成；其余尚未做：

- ✅ **1（高）**：拆分 `main.swift` + 改 `build.sh` 多文件编译
- ⬜ **2（中）**：`AppDelegate.swift`（384 行 / 28 方法）按 `extension` 拆成 StatusItem / Popover / Panel / Menu / Prefs 分组；修正失真的 MARK 分区名
- ⬜ **3（中）**：统一数据流 —— 视图只调 `Store` 方法，收敛那 30 处直接写 `prefs`；`timeError` 改名（实际只承载登录自启错误）；给废弃字段加 `deprecated` 说明
- ⬜ **4（低）**：加 `Package.swift` + `Tests/`，把 `SelfTest.swift` 移出产品二进制，支持 `swift test`
- ⬜ **5（工程）**：`build.sh` 自动同步 `/Applications` 副本（目前需手动，曾导致用户看到旧版本；步骤见 [维护指南](docs/zh-CN/维护指南.md)）。

**明确不建议**：升级 Swift 6 / strict concurrency（AppKit 回调多、收益低）、引入第三方框架、把 AppKit 宿主强行 SwiftUI 化、加工时统计 / 图表（破坏「简洁小工具」定位）。

---

## 15. 相关文档与唯一可信源

英文是文档的主文件名，中文是副本（本文件为中文副本）。按**用途**分工，避免同一事实多处维护；改一处时中英一起改。

| 场景 | 唯一可信源 |
| --- | --- |
| 模块分层、数据流、生命周期、设计决策、技术债 | **本文（ARCHITECTURE.zh-CN.md）** |
| 构建命令、目录、逐模块实现要点、改默认值 | [README.zh-CN.md](README.zh-CN.md) |
| 模块级实现细节 | `docs/zh-CN/` 下 9 份项目文档（见 [docs/zh-CN/README.md](docs/zh-CN/README.md)） |
| 怎么用、快捷键、设置项含义 | [Obsidian 使用笔记](../下班倒数计时器.md)（英文 [USER_GUIDE.md](../USER_GUIDE.md)） |
| 版本与时间线 | [CHANGELOG.md](CHANGELOG.zh-CN.md) |
| 接手流程、常见坑、构建发布步骤 | [docs/zh-CN/维护指南.md](docs/zh-CN/维护指南.md) |

| 文档 | 用途 |
| --- | --- |
| [README.md](README.zh-CN.md) | 构建方法、目录说明、逐模块实现要点、修改默认值 |
| [ARCHITECTURE.md](ARCHITECTURE.zh-CN.md) | 本文：整体架构与决策 |
| [下班倒数计时器.md](../下班倒数计时器.md) | Obsidian 使用笔记（面向用户）；英文为 [USER_GUIDE.md](../USER_GUIDE.md) |
| [docs/zh-CN/README.md](docs/zh-CN/README.md) | 模块文档索引 |
| [docs/zh-CN/菜单栏进度环.md](docs/zh-CN/菜单栏进度环.md) | 环的形态、色点、百分比、系统高亮与降级 |
| [docs/zh-CN/界面与可访问性.md](docs/zh-CN/界面与可访问性.md) | 语义色、4 Tab、复选框、Dynamic Type、登录自启同步 |
| [docs/zh-CN/作息规则.md](docs/zh-CN/作息规则.md) | 方案库 / 星期规则 / 日期覆盖与优先级 |
| [docs/zh-CN/项目结构.md](docs/zh-CN/项目结构.md) | 18 文件分层、依赖规则、`main.swift` 规则、构建 |
| [docs/zh-CN/周进度.md](docs/zh-CN/周进度.md) | 当日 / 本周口径、周工时自动求和与手动覆盖 |
| [docs/zh-CN/休息时段.md](docs/zh-CN/休息时段.md) | 通用多段休息、裁剪合并、旧配置迁移 |
| [docs/zh-CN/语录.md](docs/zh-CN/语录.md) | 11 类 182 条 + 5 组星期语气 |
| [docs/zh-CN/天气.md](docs/zh-CN/天气.md) | 手填城市、Open-Meteo、总览与 hover、隐私与降级 |
| [docs/zh-CN/维护指南.md](docs/zh-CN/维护指南.md) | 接手流程、构建发布、常见坑、文档体系 |
