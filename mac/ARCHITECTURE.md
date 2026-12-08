[中文](ARCHITECTURE.zh-CN.md)

# Off Work — architecture

> Version 1.0 · updated 2026-11-11 · for later maintenance and further work
>
> This document says what the app is, how it is organized, and why. Build steps and per-module notes are in [README.md](README.md). Module docs are in [docs/](docs/).

---

## 1. What it is, and the constraints

A **small macOS menu-bar tool**: a countdown in the menu bar, an optional floating panel, a today popover on left-click, a separate settings window, and a global hotkey that hides it.

| Constraint | Value |
| --- | --- |
| App kind | `LSUIElement = true` (no Dock icon). Opening Settings activates the app so the window can take the keyboard |
| UI hosts | 5 independent hosts: status item, today popover, settings window, floating panel, context menu |
| Process / data | One process, local only, no database, no third-party frameworks. No network except optional weather |
| Persistence | One JSON string in `UserDefaults`, plus the window origin |
| Platform | macOS 13.0+ / arm64 / Swift 5 (`xcrun swiftc` directly) |
| Signature | ad-hoc (`codesign --sign - --identifier com.rumor.offwork-countdown`) |
| Bundle | The app folder stays `下班倒计时.app`. `CFBundleExecutable` is OffWorkCountdown, version 1.0. Display name follows the language: English `Off Work`, Chinese `下班倒计时` (`Resources/en.lproj/InfoPlist.strings`, `Resources/zh-Hans.lproj/InfoPlist.strings`) |

**What it does not do**: no network except weather (optional, off by default, city typed by hand), no sync, no data collection, no auto-update, no time-sheet reports. Those are choices, not gaps. The point is to stay a small tool.

**Language**: Settings can force English or Chinese. `Prefs.language` is 0 (system), 1 (English), or 2 (Chinese). The default is 0: if the first macOS preferred language starts with `zh`, Chinese; otherwise English. English is the fallback and the source language. `L10n.apply` runs in `Store` before the UI refreshes, and `AppDelegate` rebuilds the AppKit menus only when the language changes. `L10n.t(english, chinese)` and `L10n.lang` live in `Model/L10n.swift`. Quotes, weather phrases, menus, settings, tooltips, and accessibility labels are localized. Names the user types (preset names, break names such as the migrated `午休`) stay as stored.

---

## 2. Stack

| Layer | Framework / tool | Use |
| --- | --- | --- |
| Views | SwiftUI | `MenuView`, `PanelRoot`, and the rest of the UI |
| Hosts | AppKit | `NSStatusItem` / `NSStatusBarButton` / `NSPopover` / `NSPanel` / `NSMenu` |
| Custom drawing | AppKit + CoreGraphics | `RingStatusView` (`NSView` + `CGContext`) |
| State | Combine | `ObservableObject` / `@Published` / `sink` |
| Global hotkey | Carbon | `RegisterEventHotKey` (⌃⌥⌘H, no Accessibility permission) |
| Launch at login | ServiceManagement | `SMAppService.mainApp`, or a LaunchAgent plist if that fails |
| Weather (optional) | URLSession / Foundation | `WeatherService` → Open-Meteo. No CoreLocation, no location permission |
| Build | bash + python3 | [build.sh](build.sh) / [make_icon.py](make_icon.py) / `iconutil` / `codesign` |

Mixing SwiftUI and AppKit is **on purpose**. View content is SwiftUI. The status item, popover, borderless panel, and global hotkey only exist in AppKit / Carbon.

---

## 3. Layers

```
OffWorkCountdown/
├── Sources/
│   ├── main.swift                  launch + 3 CLI checks (the only file with top-level code)
│   ├── App/
│   │   ├── AppDelegate.swift       lifecycle, the four hosts, prefs wiring, context menu
│   │   ├── Store.swift             prefs, derived state, launch-at-login sync
│   │   ├── FloatingPanel.swift     borderless NSPanel
│   │   ├── HotKey.swift            Carbon hotkey (3 file-private globals)
│   │   └── WeatherService.swift    Open-Meteo, 30-minute refresh, silent failure
│   ├── Model/
│   │   ├── Prefs.swift             prefs, backward-compatible decode, validation
│   │   ├── Time.swift              time helpers, state, Chinese quote pools, shift and progress math, quote picking
│   │   ├── Weather.swift           weather data + WMO mapping / copy
│   │   ├── L10n.swift              L10n.t(english, chinese), L10n.lang
│   │   └── Quotes.swift            English quote pools; QUOTES / WEEKDAY_QUOTES follow L10n.lang
│   ├── MenuBar/
│   │   └── Ring.swift              custom ring + 4 pure drawing-parameter functions
│   ├── UI/
│   │   ├── Theme.swift             semantic colors, light/dark, theme mapping
│   │   ├── Components.swift         DigitsText / ProgressBar
│   │   ├── PanelRoot.swift          panel content (full / collapsed / context menu)
│   │   ├── SettingsComponents.swift CardSeparator / SettingsCard / CheckRow
│   │   ├── MenuView.swift           today popover
│   │   └── SettingsView.swift       settings window
│   └── Tests/
│       └── SelfTest.swift           98 pure-function checks
├── Info.plist
├── make_icon.py
├── build.sh
├── README.md
├── ARCHITECTURE.md                 ← this file
└── docs/                           9 module docs (see docs/README.md); Chinese copies in docs/zh-CN/
```

```mermaid
graph TD
    main[main.swift<br/>launch + CLI] --> AD[App/AppDelegate]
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

### Dependency rules

- **Model is pure.** `Prefs.swift`, `Time.swift`, `Weather.swift`, `L10n.swift`, and `Quotes.swift` only `import Foundation`. Time math, weather copy, schedule priority, and break clipping are pure functions.
- **UI does not touch hosts.** SwiftUI reads and writes through `@EnvironmentObject var store`. It does not create or operate `NSWindow` / `NSStatusItem`.
- **AppDelegate is the only assembler.** It creates the four hosts, sinks `$prefs`, registers the hotkey, and observes notifications. Other modules do not hold each other.
- **Store is the only data source.** It owns `WeatherService` and forwards `@Published weather` to the views. The service starts only when the switch is on and a city is set.
- **`MenuBar/Ring.swift` serves only the menu bar.** Only `AppDelegate` uses it.
- **`Tests/SelfTest.swift` depends on Model pure functions** (it also measures percent width with `NSFont`, so it `import`s AppKit). The self-test covers both languages.
- The three hotkey globals live next to `registerGlobalHotKey` in `App/HotKey.swift`. English quotes are in `Model/Quotes.swift`. Chinese quotes are in `Model/Time.swift`. `QUOTES` / `WEEKDAY_QUOTES` in `Quotes.swift` follow `L10n.lang`. `workingQuote` / `computeState` stay in `Model/Time.swift`.

---

## 4. Build and the entry point

`Sources/main.swift` is about 28 lines and **holds only top-level executable code**:

| Branch | Role |
| --- | --- |
| `--version-check` | Print the app and OS versions. Confirms the binary and dynamic libraries load |
| `--hotkey-check` | Register the global hotkey once and see if it is taken |
| `--selftest` | Run the 98 assertions in `runSelfTest()`. Non-zero on failure |
| default | `NSApplication.shared` → `AppDelegate` → `setActivationPolicy(.accessory)` → `app.run()` |

> **Why the entry is thin**: Swift allows top-level executable statements only in `main.swift`. The old file mixed 1798 lines of library code with the entry point. Globals initialized in source order, and `--selftest` segfaulted because `QUOTES` was not ready. After the split, globals initialize lazily. See [Project structure](docs/structure.md).

[build.sh](build.sh), four steps:

1. `make_icon.py` writes a 1024px PNG → `sips` cuts 10 sizes → `iconutil` packs `AppIcon.icns`
2. `find Sources -name '*.swift' | sort` collects **every** Swift file → `xcrun swiftc -O -target arm64-apple-macosx13.0` into `.app/Contents/MacOS/`
3. Copy `Info.plist` → `plutil -lint` → `codesign --force --sign -`
4. `codesign -v`, then the 3 CLI checks

Product: `../下班倒计时.app` (sibling of this source directory). `main.swift` is the entry point **by file name**. Argument order does not matter.

---

## 5. Domain model

### 5.1 `Prefs` (`Model/Prefs.swift`)

The only persisted struct. `Codable`, 22 fields. `init(from:)` uses `decodeIfPresent` on every field, so **an old save missing a field does not fail**. `validated()` clamps ranges.

| Group | Fields |
| --- | --- |
| Hours | `start` / `end` (HH:mm, global default), `workdays` (0=Sun … 6=Sat), `breakEnabled` / `breakStart` / `breakEnd`, `dayOverrides` (`yyyy-MM-dd` → 1 makeup / 0 day off), `schedules` / `weekdayRules` / `dateOverrides` (schedule rules), `progressMode` / `weeklyTargetHours` (which progress), `breakPeriods` (breaks), `weatherEnabled` / `weatherCity` (see [Weather](docs/weather.md)) |
| Panel | `showPanel`, `compact`, `alwaysOnTop`, `panelOpacity`, `panelOrigin`, `collapsed` |
| Menu bar | `menuStyle` (0 full / 1 short / 2 ring), `menuPercent` |
| Appearance | `theme` (0 follow / 1 dark / 2 light) |
| System | `launchAtLogin`, `sound` |
| Hide | `stealth`, `stealthUntil` |
| **Obsolete** | `palette`, `customHex` — the color picker is gone. The fields remain so old JSON still decodes. The UI does not read or write them |

### 5.2 State types

| Type | Meaning |
| --- | --- |
| `Phase` | `before` / `working` / `off` / `rest` |
| `Shift` | One shift’s interval, from `shifts(around:)` |
| `CountdownState` | The only view model: `title` / `digits` / `label` / `sub` / `quote` / `progress` / `menu` / `menuShort` |

### 5.3 Timeline (all pure, `Model/Time.swift`)

- `shifts(around:)`: neighboring shifts. `end <= start` is **overnight** (ends the next day)
- `isWorkday()`: `dayOverrides` first, otherwise the weekly `workdays`
- `nextWorkStart()`: look up to 14 days ahead (the countdown after Friday, across the weekend)
- `workdaysThisWeek()`: this week’s hours
- `computeState(now, prefs)`: builds `CountdownState`. Enabled breaks are removed from net time
- `workingQuote()`: picks a line from the `QUOTES` pool in `Quotes.swift` by time left (date modulo, stable, not random; English or Chinese)
- `statusIconName()`: the three-state SF Symbol used by the text styles and the fallback

### 5.4 Ring drawing parameters (`MenuBar/Ring.swift`)

| Function | Output |
| --- | --- |
| `ringSegments(phase:progress:isStealth:)` | Track alpha, progress, dashed or solid arc, center dot |
| `ringDotColor(phase:progress:isStealth:)` | Four flat colors: 0–25% green, 25–50% yellow, 50–75% orange, 75–100% red. Only while waiting to leave |
| `ringDotGeometry(ringCenter:ringRadius:)` | Dot position and radius (overlaps a short bit of the lower right) |
| `menuPercentText(progress:isStealth:)` | `41%`. `nil` while hidden. `100%` stays right-aligned inside the item |

Drawing parameters are plain data so the 98 checks can cover shape and edges without rendering a view.

---

## 6. Data flow

```mermaid
graph LR
    T[Timer 0.5s] -->|tick| Now[Store.now @Published]
    Now --> State[Store.state<br/>computeState derived]
    State --> UI[SwiftUI views refresh]
    W[write prefs] -->|didSet| Save[save → UserDefaults JSON]
    W -->|@Published sink| Apply[AppDelegate.applyPrefs]
    Apply --> Rebuild[rebuild menu bar / panel visibility / appearance]
    Apply --> Sync[launch-at-login sync]
    WSvc[WeatherService 30min] -->|@Published| WState[Store.weather]
    WState --> WUI[Overview weather + menu-bar hover]
```

- **Read**: views take `Store` from the environment. `store.state` is computed every refresh. It is not cached.
- **Write**: two paths today — Store methods (`setStart`, `setEnd`, `toggleDay`, `setLaunchAtLogin`, `syncLaunchAtLogin`) and direct `store.prefs.xxx` writes in views (about 30). **Unifying that is known debt** (§14).
- **Persistence**: `prefs.didSet` calls `save()` into `UserDefaults` (key `com.rumor.offwork-countdown.prefs.v1`). Changes apply immediately and survive a restart.
- **Weather**: its own path (`WeatherService` → `Store.weather`). `nil` on failure. It does not enter the countdown.
- **Menu-bar ring**: `updateStatusItem()` compares the last values and sets `needsDisplay` only on a change, so the 0.5s tick does not redraw for nothing.
- **Panel height**: `resizePanelToFit()` uses `NSHostingView.fittingSize`, with `@ScaledMetric` for Dynamic Type.

---

## 7. Launch and lifecycle

The order inside `AppDelegate.applicationDidFinishLaunching` has dependencies. Don’t reshuffle it:

| # | Step | Why |
| --- | --- | --- |
| 1 | Single instance | If a bundle with the same name is running, activate it and exit, so the menu bar does not grow extra icons |
| 2 | Clear hide state | A manual `stealth` does not survive relaunch. `stealthUntil` (a timed hide) is kept until it expires |
| 3 | `syncLaunchAtLogin()` | Read `SMAppService.mainApp.status` and the LaunchAgent plist, then correct the switch |
| 4 | `setActivationPolicy(.accessory)` | No Dock icon |
| 5 | `buildContextMenu()` / `setupStatusItem()` / `setupPanel()` / `setupPopover()` | Assemble the four hosts |
| 6 | `$prefs.sink { applyPrefs }` | React to prefs |
| 7 | `Timer` (0.5s, `RunLoop.common`) and an immediate `tick()` | Drive the countdown |
| 8 | `registerGlobalHotKey` | ⌃⌥⌘H. Failure is logged. The other ways in still work |
| 9 | Notifications | `windowDidMove` (remember origin), `owOpenSettings`, `didChangeScreenParameters` |
| 10 | `resizePanelToFit()` after 0.4s and 1.2s | Tighten the size once SwiftUI has laid out once (idempotent) |

`Store.init` finishes before the table above. After `syncLaunchAtLogin()`, `syncWeather()` starts the weather service from `weatherEnabled` / `weatherCity`. Weather refreshes every 30 minutes and is not tied to the countdown tick.

`applyPrefs` rebuilds the status item when the style or the percent switch changes, sets `panel.setIsVisible(p.showPanel && !isStealth)`, closes an open popover while hidden, and syncs theme and opacity.

`ensurePanelOnScreen()` checks that the window is still on a visible screen when screen parameters change, so unplugging a display does not lose it.

---

## 8. The five UI hosts

| Host | AppKit type | Content | Level / traits | Interaction |
| --- | --- | --- | --- | --- |
| Status item | `NSStatusItem` → `NSStatusBarButton` | `RingStatusView` as a subview of the button | `layer 25`, always there | Left-click opens the popover, right-click opens `NSMenu`, hover shows detail |
| Today popover | `NSPopover` (330×480) | `MenuView` | Transient, closes when it resigns | Today, plus Hide / Settings… / Quit |
| Settings window | `NSWindow` (720×780, min 640×520) | `SettingsView` | Normal key window. One instance; `orderFrontRegardless` because the app is an agent | All settings cards. Opened from the menu, the panel, or the popover button |
| Floating panel | `NSPanel` (`FloatingPanel`) | `PanelRoot` | `.floating` / `.canJoinAllSpaces` / `.nonactivatingPanel` / `isMovableByWindowBackground` | Drag, context menu, collapse to 46×30 |
| Context menu | `NSMenu` | System menu items | Built by `buildContextMenu()` | Hide, collapse, settings, quit |

### Why `NSStatusBarButton` instead of `statusItem.view`

An early version drew into the deprecated `statusItem.view`. The system **did not** draw highlight or click feedback, so we faked color, corner radius, and opacity, and it never matched the neighbors. Now:

- `NSStatusBarButton` owns click, highlight, and the menu
- `RingStatusView.hitTest` returns `nil`, so the mouse reaches the button. The view only draws
- `NSPopoverDelegate.popoverDidShow` / `DidClose` call `button.highlight(true/false)` so the highlight stays while the panel is open
- If the button cannot be created, `ringUnavailable` falls back to a three-state SF Symbol

---

## 9. Settings layout

`MenuView` is the today popover. `SettingsView` is a separate window. There are no disclosure groups. Settings text is body size, matching the system controls.

| Page | Contents |
| --- | --- |
| Today | Large countdown, bar and percent, status, **off work today (always visible)**, shortcut hint |
| Settings | Language, hours and weekdays, unpaid breaks, week scope and totals, menu bar, floating panel (including theme and opacity), weather, presets, weekly rules, dates, sound and login |

- Titles sit outside the cards. Cards are white with a hairline and a `CardSeparator` between rows (the Cursor settings look).
- Every switch is a `CheckRow` (macOS `.toggleStyle(.checkbox)`, blue square, title, one line of help).
- Weekday buttons and the mini view are `Button` + `.buttonStyle(.plain)`, with `accessibilityLabel`, `accessibilityValue`, and `.isSelected`, so the keyboard and VoiceOver work. Those labels follow the system language.
- `Store.timeError` is one dismissible banner under the tab bar (visible from every tab).

---

## 10. Color and theme

- `PanelColor` (`UI/Theme.swift`): `background` is white, or `#1C1C1E` in dark mode; `card` is `#F5F5F7`; `secondary` is `#6E6E73`. `appleColor(light:dark:)` supplies both through an `NSColor` dynamic provider.
- `paletteColor(_:)` always returns `Color.primary` (near-black, or near-white in dark mode). Digits, the bar, the percent, and the status dot are **flat**. There is no color picker.
- `preferredScheme(theme)` maps 0/1/2 to `.none` / `.dark` / `.light`.
- The only other color is the system accent on a checked checkbox.

---

## 11. Hide and collapse

| State | Field | What you see |
| --- | --- | --- |
| Manual hide | `stealth = true` | Panel hidden, popover closed, ring dropped to a faint empty circle, text styles forced to an icon only. **Does not survive relaunch** |
| Timed hide | `stealthUntil` timestamp | Same, until `tick()` calls `clearExpiredStealth()`. Kept across relaunch until the time passes |
| Collapsed | `collapsed = true` | The panel becomes a 46×30 `clock` + `plus` icon. No digits |

`isStealth` is derived: `prefs.stealth || (stealthUntil ?? 0) > now`. ⌃⌥⌘H toggles the manual hide. Clicking the menu-bar clock while hidden also restores the app.

---

## 12. Persistence and compatibility

- One key: `com.rumor.offwork-countdown.prefs.v1`, the value being `Prefs` as JSON.
- New fields always use `decodeIfPresent`, so an old save upgrades cleanly. `palette` / `customHex` are kept and unused.
- `panelOrigin` is stored on its own and updated from `windowDidMove`. `ensurePanelOnScreen()` checks it at launch and when screen parameters change.
- Launch at login has two homes: `SMAppService.mainApp` (preferred) and `~/Library/LaunchAgents/com.rumor.offwork-countdown.plist` (fallback). `syncLaunchAtLogin()` treats either as on, so the switch does not drift from System Settings → General → Login Items.

---

## 13. Decisions (short)

| Decision | Why | What was rejected |
| --- | --- | --- |
| `NSStatusBarButton` + a subview | System highlight, click, and menu. Nothing to fake | The deprecated `statusItem.view` and a hand-drawn highlight |
| Plain white settings, grouped cards | Matches Cursor and System Settings. A material shows the wallpaper | `.ultraThinMaterial` |
| Checkboxes instead of blue capsule switches | Preference, and it matches System Settings | `.toggleStyle(.switch)` |
| No custom colors | Restraint, less to maintain. Fixed black, white, and gray | 7 swatches and a color picker |
| Today + Settings, cards, no disclosures | One place for configuration, one type size for rows | Four tabs and collapsed groups |
| Semantic fonts + `@ScaledMetric` | Dynamic Type, no type under 12pt | Hard-coded `.system(size:)` |
| `main.swift` is only the entry | Removes the selftest segfault from source-order init | One 1798-line file |
| One `build.sh` that calls swiftc | Light. No Xcode project, no SwiftPM. A double-clickable `.app` | An Xcode project or a SwiftPM bundle |
| Schedule rules as general config | Anyone can enter their own shift | A hard-coded “Friday 17:30” and other personal presets |
| Breaks as a list | Lunch, dinner, tea, added and removed. No preset times | One extra `dinnerEnabled` field |
| A week-progress mode switch | Today or this week, directly. The target is the sum of the schedule, or a manual number | Two rings at once |
| Weather plan A (typed city + Open-Meteo) | Free, no key, no location permission. Off by default, silent on failure | Automatic location (a permission) or WeatherKit (a paid account) |
| A weekday tone for quotes | The week has a rhythm. Light, a little literary. Emoji unchanged | A sharp voice that would not sit next to the existing lines |
| Language switch, system by default | `Prefs.language` 0 / 1 / 2. English and 中文 stay labeled. Typed names are not translated | Translating names the user typed |

Module detail is the 9 docs under [docs/](docs/) (index: [docs/README.md](docs/README.md)).

---

## 14. Known debt

From a review of the old structure. Item 1 is done. The rest are not:

- ✅ **1 (high)**: split `main.swift` and teach `build.sh` to compile many files
- ⬜ **2 (medium)**: split `AppDelegate.swift` (384 lines / 28 methods) with `extension`s into StatusItem / Popover / Panel / Menu / Prefs, and fix MARK names that no longer match
- ⬜ **3 (medium)**: one write path — views only call `Store` methods, and fold in the ~30 direct `prefs` writes. Rename `timeError` (it only carries launch-at-login errors). Mark obsolete fields `deprecated`
- ⬜ **4 (low)**: add `Package.swift` and `Tests/`, move `SelfTest.swift` out of the product binary, support `swift test`
- ⬜ **5 (engineering)**: have `build.sh` sync the `/Applications` copy (manual today; it has shown the user an old version). Steps are in [Maintenance](docs/maintenance.md)

**Explicitly not recommended**: Swift 6 / strict concurrency (many AppKit callbacks, little gain), third-party frameworks, forcing the AppKit hosts into SwiftUI, or time-sheet charts (that would stop being a small tool).

---

## 15. Related docs

English filenames are primary. Each doc has a Chinese copy (`.zh-CN.md`, or `docs/zh-CN/` for module docs). One fact should live in one place. When it changes, update both languages.

| Question | Source of truth |
| --- | --- |
| Layers, data flow, lifecycle, decisions, debt | **This file (ARCHITECTURE.md)** |
| Build, layout, per-module notes, defaults | [README.md](README.md) |
| Module detail | The 9 docs under `docs/` ([docs/README.md](docs/README.md)) |
| How to use it, shortcuts, what a setting means | [USER_GUIDE.md](../USER_GUIDE.md) (Chinese note: [下班倒数计时器.md](../下班倒数计时器.md)) |
| Versions | [CHANGELOG.md](CHANGELOG.md) |
| Handoff, pitfalls, build and release | [docs/maintenance.md](docs/maintenance.md) |

| Doc | Use |
| --- | --- |
| [README.md](README.md) | Build, layout, implementation notes, defaults |
| [ARCHITECTURE.md](ARCHITECTURE.md) | This file |
| [USER_GUIDE.md](../USER_GUIDE.md) | User guide. Chinese original: [下班倒数计时器.md](../下班倒数计时器.md) |
| [docs/README.md](docs/README.md) | Module index |
| [docs/menu-bar-ring.md](docs/menu-bar-ring.md) | Ring shape, dot, percent, system highlight, fallback |
| [docs/interface.md](docs/interface.md) | Semantic colors, today popover and settings window, checkboxes, Dynamic Type, launch-at-login sync |
| [docs/schedule.md](docs/schedule.md) | Presets, weekday rules, date overrides, priority |
| [docs/structure.md](docs/structure.md) | 18 files, dependency rules, `main.swift`, build |
| [docs/week-progress.md](docs/week-progress.md) | Today vs this week, automatic total, manual override |
| [docs/breaks.md](docs/breaks.md) | Many breaks, clip and merge, migration |
| [docs/quotes.md](docs/quotes.md) | 11 categories, 182 lines, plus 5 weekday tones, both languages |
| [docs/weather.md](docs/weather.md) | Typed city, Open-Meteo, Overview and hover, privacy |
| [docs/maintenance.md](docs/maintenance.md) | Handoff, build and release, pitfalls, the doc set |
