[中文](README.zh-CN.md)

# fish

A native macOS countdown to the end of the workday.

It lives in the menu bar, with an optional floating panel you can keep above other windows. Swift / SwiftUI + AppKit. It runs offline and does not upload data. Weather is an optional network feature (you type the city; it is off by default).

## Language

The UI follows the macOS preferred-language list unless Settings chooses a language. System is the default: Chinese when the first language starts with `zh`, otherwise English. English is the fallback and the source language. The choices are System, English, and 中文. Those last two labels stay as written, so you can switch back.

The bundle display name is `Off Work` in English and `下班倒计时` in Chinese, from `mac/Resources/en.lproj/InfoPlist.strings` and `mac/Resources/zh-Hans.lproj/InfoPlist.strings`. The built app folder stays `下班倒计时.app`.

Quotes, weather phrases, menus, settings, tooltips, and accessibility labels are localized. Names you type (schedule names, break names such as the migrated `午休`) stay as stored and are not translated.

Docs are English by default. Chinese copies use a `.zh-CN.md` suffix, or `mac/docs/zh-CN/` for the module docs. This file’s Chinese copy is [README.zh-CN.md](README.zh-CN.md).

![Early ring and four-step dot](archive/进度环色点示意.png)

> That image is an archived early preview. The current UI is fixed black, white, and gray, with no custom colors.

## Quick start

```bash
git clone https://github.com/Ryosnow/fish.git
cd fish/mac
./build.sh
```

The build writes `下班倒计时.app` at the repo root. Double-click to run (ad-hoc signed). **Not committed**: `.gitignore` ignores `*.app/` and `*.icns`.

**Requires**: macOS 13+, plus Xcode or the Command Line Tools (`swiftc`, `iconutil`, `sips`, `codesign`, `plutil`).

## Features

- **Menu-bar ring** (default): a 14pt ring fills with today’s net work progress. A four-step dot sits at the lower right — 0–25% green `#5BAE84`, 25–50% yellow `#DFC25E`, 50–75% orange `#E0A355`, 75–100% red `#FF2D2D`. An optional percent sits to the right. You can switch to a short or full text style instead.
- **Floating panel**: plain white, `NSFloatingWindowLevel`, visible on all desktop spaces, including over full-screen apps. Drag it; the position is remembered. It can collapse to a 46×30 icon.
- **Four phases**: before work, working, off for the day, and a day off (shows how long until the next shift).
- **Hours**: start and end, any set of weekdays, **overnight shifts**, lunch excluded from progress, and **per-date holiday / makeup-work overrides**.
- **Appearance**: fixed black, white, and gray (follows light and dark mode), system checkboxes. Today stays in the menu popover. Settings is a separate window. Language is in that window.
- **Privacy**: ⌃⌥⌘H hides everything at once (the panel goes away and the menu bar keeps only a very faint ring). “Hide for 30 minutes” restores itself.
- **Schedule rules** (no hard-coded times): name your own presets, bind a weekday to one, or override “off work today” from the Today page. Priority is today > weekday > global default, orthogonal to makeup-work / day-off marks. See [mac/docs/schedule.md](mac/docs/schedule.md).
- **Week progress**: a Week card on Settings. The menu-bar ring and percent can show today or this week. The weekly total defaults to the sum of this week’s schedule, or you can type a fixed number of hours. The right-click menu switches the mode. The floating panel always shows today. See [mac/docs/week-progress.md](mac/docs/week-progress.md).
- **Breaks that don’t count**: add as many as you want (lunch, dinner, …), each with its own switch and times. Progress, countdown state, and weekly hours all subtract them. The old lunch setting migrates automatically. See [mac/docs/breaks.md](mac/docs/breaks.md).
- **Quotes**: the floating panel rotates one line a minute across 11 categories (182 lines) for day off, before work, slices of the shift, a break, and late night. Weekday daytime adds 5 tones (14 each). English and Chinese pools have the same counts. See [mac/docs/quotes.md](mac/docs/quotes.md).
- **Weather (optional)**: one line on Today, and on the menu-bar tooltip. Type a city on the Settings page. Open-Meteo, no location permission, account, or API key. Off by default; failure shows nothing. See [mac/docs/weather.md](mac/docs/weather.md).
- Launch at login (kept in sync with System Settings), an off-work sound, and panel opacity.

## Controls

| Action | What it does |
| --- | --- |
| Left-click the menu bar | Open the panel |
| Right-click the menu bar or the panel | Shortcut menu (collapse, hide, compact, …) |
| `⌃⌥⌘H` | Hide or show (system hotkey; no Accessibility permission) |
| Drag the panel | Move it; the position survives a restart |
| `−` on the panel | Collapse to the small icon; click to expand |

## Layout

| Path | What it is |
| --- | --- |
| `mac/Sources/` | 19 Swift files by role, including `Model/L10n.swift`, `Model/Quotes.swift`, and `UI/SettingsView.swift`. `main.swift` is only the launch path and the CLI branches |
| [mac/ARCHITECTURE.md](mac/ARCHITECTURE.md) | **Architecture**: layers, data flow, lifecycle, decisions, debt |
| [mac/README.md](mac/README.md) | Source notes: build, layout, module notes, changing defaults |
| [mac/CHANGELOG.md](mac/CHANGELOG.md) | Versions and timeline |
| [USER_GUIDE.md](USER_GUIDE.md) | How to use it (Chinese note: [下班倒数计时器.md](下班倒数计时器.md)) |
| `mac/Info.plist` | App config (`LSUIElement`, no Dock icon) |
| `mac/build.sh` | Icon, compile every `.swift`, package, ad-hoc sign, self-check |
| `mac/make_icon.py` | App icon from the Python standard library |
| `mac/docs/` | 9 module docs (ring, interface, structure, schedule, week progress, breaks, quotes, weather, maintenance) plus the [index](mac/docs/README.md) |
| [mac/docs/maintenance.md](mac/docs/maintenance.md) | Handoff: where the project lives, build and release, tests, pitfalls |
| [mac/docs/weather.md](mac/docs/weather.md) | Optional weather: typed city, Open-Meteo, Overview and hover, privacy |
| [mac/docs/quotes.md](mac/docs/quotes.md) | Rotating lines: 11 categories, 182 lines, how a line is picked |
| [mac/docs/breaks.md](mac/docs/breaks.md) | Many breaks excluded from work time, clipping, migration |
| [mac/docs/week-progress.md](mac/docs/week-progress.md) | Today vs this week, automatic weekly total, manual override |
| [mac/docs/schedule.md](mac/docs/schedule.md) | Presets, weekday rules, today-only override |
| `archive/` | Early web page and old color preview. Not the current app |

## Self-check

`build.sh` runs three checks:

```bash
./下班倒计时.app/Contents/MacOS/OffWorkCountdown --version-check
./下班倒计时.app/Contents/MacOS/OffWorkCountdown --hotkey-check
./下班倒计时.app/Contents/MacOS/OffWorkCountdown --selftest   # 98 pure-function checks
```

They cover overnight shifts, lunch, makeup work, weekends, Friday clock-out, ring shapes, the four dot steps and their boundaries, the menu-bar percent, launch-at-login sync, and old prefs. A failure exits non-zero. The self-test covers both languages.

## Notes

- Settings live in one JSON blob in `UserDefaults` (`com.rumor.offwork-countdown`). New fields stay compatible with old saves.
- The app does not ship unverified holiday dates. Mark makeup days and days off yourself (a few days a year).
- If you move the `.app`, turn “launch at login” off and on once so the path refreshes.
- Private project. The license note is [mac/LICENSE](mac/LICENSE) (no open-source license chosen).
