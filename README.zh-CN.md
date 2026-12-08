[English](README.md)

# fish

一个 macOS 原生的下班倒数计时器（摸鱼专用 🐟）。

常驻菜单栏 + 可置顶的悬浮小窗。纯 Swift / SwiftUI + AppKit，离线运行、不上传任何数据；天气为可选联网功能（手填城市，默认关闭）。

## 语言

界面默认跟随 macOS 的首选语言：第一项以 `zh` 开头时为中文，否则为英文。英文是回退语言，也是源语言。设置页可以改成跟随系统、English 或中文。English 和中文这两个标签始终原文显示，方便切回去。

包显示名：英文 `Off Work`，中文 `下班倒计时`，分别在 `mac/Resources/en.lproj/InfoPlist.strings` 与 `mac/Resources/zh-Hans.lproj/InfoPlist.strings`。构建出的应用包目录仍是 `下班倒计时.app`，没有改名。

语录、天气文案、菜单、设置、tooltip 和辅助功能标签会本地化。用户自己填写的名称（作息方案名、休息段名，例如迁移来的 `午休`）保持原样，不会自动翻译。

文档以英文为默认文件名，中文是副本：本文件对应 [README.md](README.md)，模块文档在 `mac/docs/zh-CN/`。

![早期进度环与四段色点](archive/进度环色点示意.png)

> 上图是历史归档的早期预览。当前界面为黑白灰固定配色、无自定义颜色。

## 快速开始

```bash
git clone https://github.com/Ryosnow/fish.git
cd fish/mac
./build.sh
```

构建产物为仓库根目录的 `下班倒计时.app`，双击即可运行（已 ad-hoc 签名）。**不入库**：`.gitignore` 已忽略 `*.app/` 与 `*.icns`。

**要求**：macOS 13+，Xcode 或 Command Line Tools（`swiftc`、`iconutil`、`sips`、`codesign`、`plutil`）。

## 功能

- **菜单栏进度环**（默认）：14pt 细圆环按今日净工作进度填充，右下角四段纯色色点——0–25% 绿 `#5BAE84`、25–50% 黄 `#DFC25E`、50–75% 橙 `#E0A355`、75–100% 正红 `#FF2D2D`；右侧可选百分比。也可切到「精简」/「完整」文字档
- **悬浮窗**：纯白底、`NSFloatingWindowLevel` + 跨所有桌面空间，全屏应用下也可见；可拖动、位置自动记住、可收缩成 46×30 小图标
- **四种状态**：上班前 / 工作中 / 已下班 / 休息日（显示距下次上班还有多久）
- **作息**：上下班时间、任意工作日、**跨零点班次**、午休不计入进度、**节假日 / 调休按日期覆盖**
- **外观**：黑白灰固定配色（自动适配深浅模式），系统原生复选框。今天留在菜单面板，设置是单独窗口。语言开关在设置窗口里。
- **隐私**：⌃⌥⌘H 一键隐身（悬浮窗消失、菜单栏只剩极淡空心环），另有「隐身 30 分钟」自动恢复
- **通用作息规则**（零硬编码时间）：可自定义命名作息方案、给任意星期绑定规则，或在「今天」页调整「今天下班时间」；优先级「今天 > 星期 > 全局默认」，与补班 / 放假正交。详见 [mac/docs/zh-CN/作息规则.md](mac/docs/zh-CN/作息规则.md)
- **周进度**：设置页里的「本周」卡片。菜单栏圆环与百分比可在「当日 / 本周」口径间切换；每周总工时默认按本周作息自动求和、也可手填固定小时数，右键菜单一键切换。悬浮窗始终显示当日进度。详见 [mac/docs/zh-CN/周进度.md](mac/docs/zh-CN/周进度.md)
- **不计入工时的时段**：可任意添加午休 / 晚饭等休息段，每段独立开关与起止，进度、倒计时状态、周工时一并扣除；旧版午休设置自动迁移。详见 [mac/docs/zh-CN/休息时段.md](mac/docs/zh-CN/休息时段.md)
- **场景化语录**：悬浮窗按休息日 / 上班前 / 距下班各阶段 / 休息中 / 深夜等 11 类共 182 条短句每分钟轮换，工作日白天另按星期几给 5 组不同语气，详见 [mac/docs/zh-CN/语录.md](mac/docs/zh-CN/语录.md)。中英各一套，条数相同
- **天气（可选）**：「今天」页一行当前天气，菜单栏 hover 也显示；设置页手填城市后走 Open-Meteo 免费 API，无需定位权限 / 账号 / API key，默认关闭、失败静默降级。详见 [mac/docs/zh-CN/天气.md](mac/docs/zh-CN/天气.md)
- 登录时启动（自动与系统设置同步）、下班提示音、透明度

## 操作

| 操作 | 说明 |
| --- | --- |
| 左键点菜单栏 | 打开详情与设置面板 |
| 右键点菜单栏 / 悬浮窗 | 快捷菜单（收缩、隐身、紧凑模式等） |
| `⌃⌥⌘H` | 一键隐身 / 恢复（系统级热键，无需辅助功能权限） |
| 拖动悬浮窗 | 移动位置，重启后保留 |
| 悬浮窗右上角 `−` | 收缩成小图标，点一下展开 |

## 目录

| 路径 | 说明 |
| --- | --- |
| `mac/Sources/` | 18 个按职责分层的 Swift 文件（含 `Model/L10n.swift`、`Model/Quotes.swift`）；`main.swift` 只放启动入口与 CLI 分支 |
| [mac/ARCHITECTURE.zh-CN.md](mac/ARCHITECTURE.zh-CN.md) | **项目架构**：分层、数据流、生命周期、设计决策、技术债 |
| [mac/README.zh-CN.md](mac/README.zh-CN.md) | 源码说明：构建、目录、逐模块实现、改默认值 |
| [mac/CHANGELOG.zh-CN.md](mac/CHANGELOG.zh-CN.md) | 版本与时间线 |
| [下班倒数计时器.md](下班倒数计时器.md) | 使用说明（英文版为 [USER_GUIDE.md](USER_GUIDE.md)） |
| `mac/Info.plist` | 应用配置（`LSUIElement`，不显示 Dock 图标） |
| `mac/build.sh` | 生成图标 → 收集全部 `.swift` 编译 → 打包 → ad-hoc 签名 → 自检 |
| `mac/make_icon.py` | 纯 Python 标准库生成 App 图标 |
| `mac/docs/zh-CN/` | 9 份模块级项目文档（进度环 / 界面与可访问性 / 项目结构 / 作息规则 / 周进度 / 休息时段 / 语录 / 天气 / 维护指南）+ [索引](mac/docs/zh-CN/README.md) |
| [mac/docs/zh-CN/维护指南.md](mac/docs/zh-CN/维护指南.md) | 接手流程：项目位置、构建发布、代码结构、测试、常见坑、文档体系 |
| [mac/docs/zh-CN/天气.md](mac/docs/zh-CN/天气.md) | 可选天气：手填城市、Open-Meteo、总览与 hover、隐私与降级 |
| [mac/docs/zh-CN/语录.md](mac/docs/zh-CN/语录.md) | 悬浮窗轮换短句：11 类 182 条、挑选逻辑与风格约定 |
| [mac/docs/zh-CN/休息时段.md](mac/docs/zh-CN/休息时段.md) | 通用多段不计入工时的休息、裁剪合并与旧配置迁移 |
| [mac/docs/zh-CN/周进度.md](mac/docs/zh-CN/周进度.md) | 当日 / 本周进度口径切换、周工时自动求和与手动覆盖 |
| [mac/docs/zh-CN/作息规则.md](mac/docs/zh-CN/作息规则.md) | 通用配置化作息：方案库 / 星期规则 / 今天调整 |
| `archive/` | 早期网页版与旧配色预览，非当前交付物 |

## 自检

`build.sh` 会自动运行三项：

```bash
./下班倒计时.app/Contents/MacOS/OffWorkCountdown --version-check
./下班倒计时.app/Contents/MacOS/OffWorkCountdown --hotkey-check
./下班倒计时.app/Contents/MacOS/OffWorkCountdown --selftest   # 98 项纯函数回归测试
```

覆盖跨零点 / 午休 / 调休 / 跨周末 / 周五下班 / 进度环形态 / 色点四档与边界 / 菜单栏百分比 / 登录自启状态同步 / 旧配置兼容等，失败直接退出非 0。自测同时覆盖中英两种语言。

## 备注

- 设置保存在 `UserDefaults`（`com.rumor.offwork-countdown`）的单个 JSON，新增字段对旧配置向后兼容
- 应用不联网，**法定节假日与调休日期需在设置里逐日手动标记**（不内置未经核实的数据）
- 移动 `.app` 后请把「登录时启动」关掉再打开一次以刷新路径
- 本人私有项目，许可见 [mac/LICENSE](mac/LICENSE)（未选开源协议）
