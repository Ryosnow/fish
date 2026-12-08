---
title: Off Work (Mac app)
tags:
  - tool
  - macOS
created: 2026-11-02
updated: 2026-11-11
---

[中文](下班倒数计时器.md)

# 🕕 Off Work · a small native macOS app

> [!tip] Open it
> In Finder, double-click `其他/下班倒计时.app` (the folder this note lives in).

> [!info] Source and architecture
> Source is in [OffWorkCountdown](mac/): [source notes](mac/README.md) · [architecture](mac/ARCHITECTURE.md) (layers, data flow, lifecycle, and design decisions). After a code change, run `OffWorkCountdown/build.sh` to rebuild the `.app`.
> Drag it into Applications if you want Spotlight or Launchpad to find it.
> If macOS blocks the first open: right-click → Open, or use System Settings → Privacy & Security → Open Anyway.

**No Dock icon, no browser.** The menu bar shows the time left, and a small panel stays above other windows and can be dragged. Native, offline (weather is optional and off by default).

The app follows the macOS preferred language unless you pick one under Settings → Language: System, English, or 中文. System is the default. If the first language starts with Chinese, System means Chinese. Otherwise it is English. English and 中文 stay labeled that way in both languages, so you can switch back. Finder shows the name Off Work or 下班倒计时; the app file itself stays `下班倒计时.app`.

## Interface

| Where | What you see |
| --- | --- |
| Menu bar | Default is the progress ring: a 14pt ring fills with today’s work progress, and a four-step dot (green → yellow → orange → red) sits at the lower right. **A percent such as `41%` sits to the right** (one color, the system regular face, follows light and dark, same stroke weight as neighboring items). The percent is right-aligned with a fixed right margin, so it does not leave a wide gap. Click highlight is the system `NSStatusBarButton`, same as every other status item. With the percent on, the item is 58pt; off, it is a 20pt ring (measured menu-bar windows 74px / 36px). Hover for details, click to open the panel. Switch to short or full text if you want the clock for a while |
| Floating panel | Large countdown, today’s progress bar, and a quote. Drag it; the position is remembered |
| **Left-click** the menu bar | Today’s countdown. Settings opens in its own window. Hide now and Quit stay at the bottom |
| **Right-click** the menu bar or the panel | Shortcut menu: show or hide the panel, compact mode, settings, quit |

The panel uses `NSFloatingWindowLevel` and joins all spaces, so it stays visible over full-screen apps and when you switch desktops.

## Hiding and collapsing

- **Collapse**: a `−` at the panel’s top right shrinks it to a 46×30 icon 🕕 and **shows no numbers or text**. Click the icon (or right-click → expand) to restore it.
- **Hide completely**: press **`⌃⌥⌘H`** (Control + Option + Command + H). It works no matter which app is in front. The panel disappears, the ring drops to a very faint empty circle that does not give away the state, and all text hides. Press it again to restore. The hotkey is registered with the system and does not need Accessibility permission.
- **Other ways in**: right-click the menu bar or the panel → collapse / expand, Hide now, Hide for 30 minutes. The bottom of the settings panel has the same buttons.
- **Hide for 30 minutes**: temporary. It comes back on its own when someone walks over.
- Clicking the ring while hidden also restores the app. The off-work sound stays quiet while hidden.
- While hidden, right-clicking the ring only offers Show again. It does not pop the full menu with the app name. **A manual hide is cleared when the app launches again** (so you are not left hunting a gray icon). A timed hide such as 30 minutes is kept until it expires.

## Four phases

- Before work → time until the shift starts
- Working → time until you’re off (the quote changes 🐟)
- After work → how long you have been off, plus a sound you can turn off
- Day off → no shift today 🎉, and how long until the next one

## Settings (left-click the menu bar)

> [!tip] The menu panel is today only. Settings is a separate window (menu bar → Settings, or the Settings button). One column of cards, nothing hidden behind a disclosure. Text in that window is one size, the same as the system controls.
> - **Today**: large countdown, progress bar and percent, status, today’s off time, shortcut
> - **Settings window**: language, hours and weekdays, unpaid breaks, week scope, menu bar, floating panel, weather, presets, weekly rules, dates, sound and login

- Start, end, and any subset of Sunday–Saturday. **If the end is earlier than the start, the shift crosses midnight** (for example 22:00 → 06:00 the next day).
- **Spans that don’t count**: add as many as you want. Each has a name, a start, an end, and its own switch. The bar, “time worked”, week progress, and the week target all use net time after those spans. During one, the status is “on a break (name) 🍚”. The old lunch setting migrates on its own. See [Breaks](mac/docs/breaks.md).
- **Holidays / makeup days**: on Settings, pick a date and mark it as makeup work or a day off. That beats the weekly weekdays. Use it for weekend makeup days and public holidays. A few dates a year is enough.
- Show the panel, compact mode, always on top, off-work sound, **launch at login**, **menu-bar percent** (ring style only; off returns to the 20pt ring).
- Appearance (follow the system / dark / light) and panel opacity.
- **Menu bar**, three styles: full (`🕕 02:32:30`), short (`2:32`, `Off`, fixed 42pt), and **ring (default)**: percent on the right, no clock on the ring itself.
  - Shapes: working = progress arc (a small dot at the end during a break), off = full ring plus a center dot, day off = dashed empty ring, hidden = very faint empty circle. Net progress fills clockwise from 12 o’clock.
  - Four dot colors, only while you are waiting to leave: 0–25% green `#5BAE84`, 25–50% yellow `#DFC25E`, 50–75% orange `#E0A355`, 75–100% red `#FF2D2D`.
  - Width: 58pt with the percent, 20pt without. The stroke follows light and dark. Hover for details, left-click for the panel, right-click for the menu.
- **Color**: customization is gone. The UI is system black, white, and gray (white ground, near-black text, light gray cards). `Color.primary` flips with appearance. Digits, the bar, the percent, and the status dot are flat. No gradient, and nothing to pick.
- **Weather (optional)**: turn it on under Settings and type a city (for example Shenzhen). Today, under the title, and the menu-bar hover then show today’s weather. Open-Meteo. Only the city name and coordinates are sent. Failure shows nothing. See [Weather](mac/docs/weather.md).
- **Week progress**: the Week card on Settings switches the menu-bar ring and percent between today and this week. The weekly total defaults to the sum of this week’s schedule, or you can type a fixed number of hours. The right-click menu switches it in one step. The floating panel always shows today. See [Week progress](mac/docs/week-progress.md).
- **Flexible hours** (general config, no preset times): on Settings, presets and weekly rules are always visible. Define presets (for example “regular 10:00–19:40” or “early 10:00–18:40”) and bind some weekdays. “Off work today” on Today shows the end time, a custom time, a preset when you have one, and restore-the-rule when today is overridden. Priority: today > weekday rule > global default. Makeup work and days off still win. See [Schedule rules](mac/docs/schedule.md).
- Quotes at the bottom of the panel rotate by situation (day off, before work, slices until clock-out, on a break, late night: 11 categories, 182 lines, plus a tone for each weekday Monday–Friday, 70 lines). One new line a minute. See [Quotes](mac/docs/quotes.md).
- Changes apply immediately, save on this Mac, and survive a restart.

> [!tip] The layout follows Cursor and macOS System Settings: group titles outside the cards, hairlines between rows, white ground, black text. You do not pick a color. Light and dark mode is enough.

> [!tip] Launch at login
> Turn on Launch at login in settings. The app tries `SMAppService` first and falls back to a LaunchAgent. The switch is checked against the real system state at launch and whenever the panel opens, so it does not drift from System Settings.
> If you move the `.app` later, turn the switch off and on once to refresh the path.

## Quit

Right-click the menu bar → Quit, or the Quit button at the bottom right of the settings panel.

## Source and rebuild

Source is in `mac/` (Swift 5, SwiftUI/AppKit, 14 files under `Sources/` split by role).
Run `./mac/build.sh` to regenerate the `.app`. See [source notes](mac/README.md) and [architecture](mac/ARCHITECTURE.md).

> [!note] Old files (in `archive/`)
> The early [下班倒数计时器.html](archive/下班倒数计时器.html) still works on another computer (boss key `B`). `archive/进度环色点示意.png` is an early color preview. Neither is the current app.

> [!note] Holiday data
> The app does not go online by default (weather is optional) and does not ship unverified holiday dates. Mark makeup days and days off in settings.
> Time math has a pure-function self-test (`build.sh` runs `--selftest`): overnight shifts, lunch, makeup days, weekends, Friday clock-out, menu-bar copy, ring shapes and the hidden state, the four dot steps and their edges, red that does not drift pink, percent clamp / hidden percent / 100% staying inside the item, and launch-at-login sync.
