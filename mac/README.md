[中文](README.zh-CN.md)

# Off Work — source notes

A native macOS menu-bar app with a floating panel. Swift 5, SwiftUI + AppKit, macOS 13 or later.

> Architecture (layers, data flow, lifecycle, decisions, debt) is in [ARCHITECTURE.md](ARCHITECTURE.md). This file is the build and the per-module notes.
> Module docs: [docs/](docs/). Timeline: [CHANGELOG.md](CHANGELOG.md). License note: [LICENSE](LICENSE).

## Language

The UI follows the macOS preferred-language list unless Settings chooses a language. System is the default: Chinese when the first language starts with `zh`, otherwise English. English is the fallback and the source language. The choices are System, English, and 中文. `Prefs.language` is 0 / 1 / 2. A missing key stays 0. `L10n.apply` runs before the panel and the menus refresh.

`Sources/Model/L10n.swift` provides `L10n.t(english, chinese)` and `L10n.lang`. Quotes exist in both languages, with the same counts as before (11 categories; Monday–Friday pools of 14). The English pools are in `Sources/Model/Quotes.swift`. The Chinese pools `quotesZH` / `weekdayQuotesZH` are in `Sources/Model/Time.swift`. `Quotes.swift` picks `QUOTES` / `WEEKDAY_QUOTES` from `L10n.lang`. Quotes, weather phrases, menus, settings, tooltips, and accessibility labels are localized. Names the user types (schedule names, break names such as the migrated `午休`) stay as stored.

Display name: `Off Work` in English, `下班倒计时` in Chinese (`Resources/en.lproj/InfoPlist.strings`, `Resources/zh-Hans.lproj/InfoPlist.strings`). The built app folder stays `下班倒计时.app`.

## Build

```bash
cd 其他/OffWorkCountdown
./build.sh
```

Product: `其他/下班倒计时.app` (ad-hoc signed; double-click to run).
In this git repo the source directory is `mac/`, and `./build.sh` writes `下班倒计时.app` at the repo root. The commands above are the paths this file has always documented.
Needs Xcode or the Command Line Tools (`swiftc`, `iconutil`, `sips`, `codesign`, `plutil`).

## Layout

| Path | Role |
| --- | --- |
| `Sources/main.swift` | **Top-level code only**: launch, plus `--version-check`, `--hotkey-check`, and `--selftest`. Swift allows top-level executable statements only in `main.swift` |
| `Sources/App/` | `HotKey.swift` (Carbon global hotkey), `Store.swift` (prefs and launch-at-login sync), `FloatingPanel.swift`, `AppDelegate.swift` (lifecycle, menu bar, popover), `WeatherService.swift` |
| `Sources/Model/` | `Prefs.swift` (model and backward-compatible decode), `Time.swift` (time helpers, state, Chinese quote pools, shift and progress math, quote picking), `Weather.swift` (weather copy), `L10n.swift` (`L10n.t` / `L10n.lang`), `Quotes.swift` (English pools, and `QUOTES` / `WEEKDAY_QUOTES` switched by language) |
| `Sources/MenuBar/` | `Ring.swift` (`RingStatusView`, dot and percent drawing parameters) |
| `Sources/UI/` | `Theme.swift` (semantic colors), `Components.swift`, `PanelRoot.swift`, `SettingsComponents.swift`, `MenuView.swift` (today popover), `SettingsView.swift` (settings window) |
| `Sources/Tests/` | `SelfTest.swift` (98 pure-function checks, both languages) |
| `Info.plist` | `LSUIElement = true` (no Dock icon), and the rest of the bundle keys |
| `Resources/` | `en.lproj` and `zh-Hans.lproj` `InfoPlist.strings` (display name) |
| `make_icon.py` | 1024px PNG from the standard library |
| `build.sh` | Icon, compile `Sources/**/*.swift`, package, sign, three self-checks |
| `docs/` | 9 English module docs. Chinese copies are under [docs/zh-CN/](docs/zh-CN/README.md) |

Why it was split: `main.swift` used to be 1798 lines. Top-level code mixed with library code made globals initialize in source order, and `--selftest` crashed. After the split, other files only declare things, a `private` top-level name stays in the file that uses it, and `build.sh` collects every `.swift` with `find`. Swift treats the file named `main.swift` as the entry point, whatever the argument order. See [Project structure](docs/structure.md).

## Implementation notes

> The full picture is [ARCHITECTURE.md](ARCHITECTURE.md). This section is only the implementation points. Module detail is in [docs/](docs/).

### Menu bar

| Item | Notes |
| --- | --- |
| Host | `NSStatusItem` → `NSStatusBarButton`. `RingStatusView` is a subview. `hitTest` returns nil so events pass through |
| Three styles | Full (with the time) / short (to the minute, 42pt) / ring (default; 58pt with the percent, 20pt without) |
| Click / highlight | Drawn by the system button. `NSPopoverDelegate` calls `button.highlight(true/false)` so the highlight stays while the panel is open |
| Fallback | `ringUnavailable` (button failed to create) → a three-state SF Symbol |

- The ring fills clockwise from 12 o’clock with today’s net progress. State is **shape** (arc, full ring plus center dot, dashed empty ring, faint empty circle), so it still reads without color.
- Four flat colors at the lower right: 0–25% green `#5BAE84`, 25–50% yellow `#DFC25E`, 50–75% orange `#E0A355`, 75–100% red `#FF2D2D`. Only while waiting to leave.
- Percent: 13.5pt system regular, right-aligned, 2pt margin. Stroke is `NSColor.controlTextColor`. `needsDisplay` only when the value changes.
- Drawing parameters are pure functions: `ringSegments`, `ringDotColor`, `ringDotGeometry`, `menuPercentText`. See [Menu bar ring](docs/menu-bar-ring.md).

### Settings panel

- The popover (330×480) is Today only. Settings is a normal window, 720×780, one scroll of cards, no disclosure groups. The popover bottom bar is Hide now / Settings… / Quit.
- Settings text is body size, the same size as the time pickers and segmented controls. Section titles are body semibold.
- Cursor-style: titles outside the cards, white cards with a hairline border, `CardSeparator` between rows, black / white / gray.
- `CheckRow` uses `.toggleStyle(.checkbox)`. Weekday buttons and the mini view are `Button` + `.buttonStyle(.plain)`, with VoiceOver label, value, and `.isSelected`.
- `Store.timeError` is a dismissible banner at the top of the popover and of the settings window.
- `PanelColor`: background `#FFFFFF` (dark `#1C1C1E`), card `#F5F5F7`, secondary text `#6E6E73`, from an `NSColor` dynamic provider.

### Floating panel

- `NSPanel`: `.floating`, `.canJoinAllSpaces`, `.stationary`, `.fullScreenAuxiliary`, `.ignoresCycle`, `isMovableByWindowBackground = true`.
- Same plain white and hairline as settings (no `.ultraThinMaterial`). `collapsed` becomes a 46×30 mini view.
- Semantic fonts (`.caption`, `.footnote`, `.subheadline`) and `@ScaledMetric` follow Dynamic Type. Height comes from `resizePanelToFit()`.
- `ensurePanelOnScreen()` checks the saved origin when it is restored and when screen parameters change, so unplugging a display does not lose the window.

### Time and state

- `shifts(around:)` builds the neighboring shifts. `end <= start` means the shift ends the next day.
- `isWorkday()` checks `dayOverrides` first (`yyyy-MM-dd` → 1 makeup / 0 day off), then the weekly weekdays. Enabled breaks are subtracted from net time.
- `computeState(now, prefs)` is the only data SwiftUI reads. The panel quote rotates once a minute: 11 categories, 182 lines, plus 5 weekday tones (70 lines), in both languages. See [Quotes](docs/quotes.md).
- **Weather (optional)**: a typed city, Open-Meteo, one line on Overview and on the menu-bar hover. Off by default; failure shows nothing. See [Weather](docs/weather.md).
- **Breaks**: `breakPeriods` is any number of spans that don’t count (lunch, dinner, …), clipped to the shift and merged when they overlap, then subtracted from today and from the week. The old lunch setting migrates. See [Breaks](docs/breaks.md).
- **Week progress**: `weekTargetSeconds`, `weekWorkedSeconds`, and `weekProgress` are net time this week divided by the weekly total. The target is the sum of the schedule unless overridden. `displayProgress` switches the ring and the percent from `progressMode`. The panel stays on today. See [Week progress](docs/week-progress.md).
- **Schedule rules**: `schedule(for:_:)` resolves today as date override > weekday rule > global default. `shifts` and `nextWorkStart` both use it. Presets, weekday rules, and the today override are all user data. No hard-coded clock time. See [Schedule rules](docs/schedule.md).

### Color and theme

- Accent is fixed `Color.primary` (near-black, or near-white in dark mode). Digits, the bar, the percent, and the status dot are flat. There is no color picker.
- `Prefs.palette` and `customHex` remain only so old JSON still decodes. The UI does not read or write them.
- `preferredScheme(theme)` maps 0 follow / 1 dark / 2 light.

### System

| Capability | How |
| --- | --- |
| Launch at login | `SMAppService.mainApp.register()`, or `~/Library/LaunchAgents/com.rumor.offwork-countdown.plist` if that fails |
| Sync | `Store.syncLaunchAtLogin()` at launch and each time the panel opens |
| Global hotkey | Carbon `RegisterEventHotKey` (⌃⌥⌘H). No Accessibility permission |
| Hide | `stealth` / `stealthUntil`. `tick()` clears an expired timer. A manual hide does not survive relaunch |
| Single instance | If a bundle with the same name is already running, this process exits |
| Persistence | One JSON value in `UserDefaults` (key `com.rumor.offwork-countdown.prefs.v1`). `Prefs.init(from:)` uses `decodeIfPresent`. The window origin is saved too |
| Self-check | `--version-check`, `--hotkey-check`, `--selftest` (98 pure-function checks, both languages, non-zero on failure). `build.sh` runs all three |

## Changing defaults

Edit the `Prefs` struct in `Sources/Model/Prefs.swift`:

```swift
var start: String = "09:00"
var end: String = "18:00"
var workdays: [Int] = [1, 2, 3, 4, 5]  // 0=Sunday ... 6=Saturday
var showPanel: Bool = true
```

Run `./build.sh` again. Saved user settings override the defaults. To wipe them:

`defaults delete com.rumor.offwork-countdown` (this deletes every personal setting).
