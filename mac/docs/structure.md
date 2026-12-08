[中文](zh-CN/项目结构.md)

# Project structure

> **Current layout.** Architecture (layers, data flow, lifecycle, decisions): [ARCHITECTURE.md](../ARCHITECTURE.md). Build commands: [README.md](../README.md).

## File layout

```
OffWorkCountdown/
├── Sources/
│   ├── main.swift                   launch + 3 CLI self-check branches (the only top-level code)
│   ├── App/
│   │   ├── AppDelegate.swift        lifecycle, the four UI hosts, prefs wiring
│   │   ├── Store.swift              prefs, derived state, launch-at-login sync
│   │   ├── FloatingPanel.swift      borderless NSPanel
│   │   ├── HotKey.swift             Carbon global hotkey
│   │   └── WeatherService.swift     Open-Meteo, refresh every 30 minutes, silent failure
│   ├── Model/
│   │   ├── Prefs.swift              prefs model, backward-compatible decode, validation
│   │   ├── Time.swift               time helpers, state, Chinese quote pools, shift and progress math, quote picking
│   │   ├── Weather.swift            weather data + WMO mapping / copy
│   │   ├── L10n.swift               L10n.t(english, chinese), L10n.lang
│   │   └── Quotes.swift             English quote pools; QUOTES / WEEKDAY_QUOTES switch on L10n.lang
│   ├── MenuBar/
│   │   └── Ring.swift               custom ring + pure drawing parameters
│   ├── UI/
│   │   ├── Theme.swift              semantic colors, light/dark, theme mapping
│   │   ├── Components.swift         DigitsText / ProgressBar
│   │   ├── PanelRoot.swift          panel content (full / collapsed / context menu)
│   │   ├── SettingsComponents.swift CardSeparator / SettingsCard / CheckRow
│   │   ├── MenuView.swift           today popover
│   │   └── SettingsView.swift       settings window
│   └── Tests/
│       └── SelfTest.swift           98 pure-function checks
├── Info.plist
├── build.sh
├── make_icon.py
├── README.md / ARCHITECTURE.md / CHANGELOG.md / LICENSE
├── Resources/                       en.lproj and zh-Hans.lproj InfoPlist.strings (display name)
└── docs/                            English module docs; Chinese copies in docs/zh-CN/
```

**19 Swift files** (`Weather.swift` / `WeatherService.swift`, then `L10n.swift` / `Quotes.swift`, then `SettingsView.swift`, landed on 2026-12-08). Split on 2026-11-11 from a 1798-line `main.swift`. Timeline: [CHANGELOG.md](../CHANGELOG.md).

## Layers and dependencies

| Rule | What it means |
| --- | --- |
| Model is pure | `Model/Prefs.swift`, `Model/Time.swift`, `Model/Weather.swift`, `Model/L10n.swift`, and `Model/Quotes.swift` only `import Foundation`. Time math is pure and testable |
| UI does not touch hosts | SwiftUI views read and write through `@EnvironmentObject var store`. They do not create or operate `NSWindow` / `NSStatusItem` |
| AppDelegate is the only assembler | It creates the status item, popover, floating panel, and context menu, sinks `$prefs`, registers the hotkey, and observes notifications |
| MenuBar serves only the menu bar | `AppDelegate` is the only user of `Ring.swift` |
| Tests depend only on Model | `SelfTest.swift` tests pure functions (it also measures percent width with `NSFont`, so it `import`s AppKit) |

The three hotkey globals live next to `registerGlobalHotKey` in `App/HotKey.swift`. English quotes are in `Model/Quotes.swift`. Chinese quotes `quotesZH` / `weekdayQuotesZH` are in `Model/Time.swift`. `QUOTES` / `WEEKDAY_QUOTES` follow `L10n.lang`. `workingQuote` / `computeState` stay in `Model/Time.swift`. The 2026-11-11 split did not change access control.

## `main.swift` rules

Swift allows **top-level executable statements only in `main.swift`**, so that file is about 28 lines:

| Branch | Role |
| --- | --- |
| `--version-check` | Print the app and OS versions. Confirms the binary and dynamic libraries load |
| `--hotkey-check` | Register the global hotkey once and see if it is taken |
| `--selftest` | Run the 98 assertions in `runSelfTest()`. Non-zero on failure |
| default | `NSApplication.shared` → `AppDelegate` → `.accessory` → `app.run()` |

Other files only declare. Globals initialize lazily, on demand. There is no “initialize in source order” trap (the old single file segfaulted in `--selftest` that way). Later changelog entries count 98 assertions. The self-test covers both languages.

## Build

[build.sh](../build.sh) is four steps. The product is `../下班倒计时.app` (sibling of this source directory):

1. `make_icon.py` writes a 1024px PNG → `sips` cuts 10 sizes → `iconutil` packs `AppIcon.icns`
2. `find Sources -name '*.swift' | sort` collects **every** Swift file → `xcrun swiftc -O -target arm64-apple-macosx13.0` into `.app/Contents/MacOS/`
3. Copy `Info.plist` → `plutil -lint` → `codesign --force --sign -` (ad-hoc, identifier `com.rumor.offwork-countdown`)
4. `codesign -v`, then the 3 CLI checks

Swift recognizes `main.swift` **by file name**. Argument order does not matter. The `.app` and `.icns` are not committed (`.gitignore`).

## Persistence

One `UserDefaults` key, `com.rumor.offwork-countdown.prefs.v1`, holding `Prefs` as JSON. `Prefs.init(from:)` uses `decodeIfPresent` for every field, so an old save that lacks a field does not fail. `palette` and `customHex` are obsolete and kept only for that old JSON. `panelOrigin` is stored separately and checked by `ensurePanelOnScreen()`.

## Known debt

In priority order (see [ARCHITECTURE.md §14](../ARCHITECTURE.md)): split `AppDelegate` with extensions, one data-flow path (views only call Store methods), rename `timeError` and mark obsolete fields, a SwiftPM `Tests/` target, and have `build.sh` sync `/Applications` on its own.
