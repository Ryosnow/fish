[中文](CHANGELOG.zh-CN.md)

# Changelog

Newest first. `CFBundleShortVersionString` in `Info.plist` is **1.0**. This is a personal tool, not a semver release. Changes are filed by date. Module docs: [docs/](docs/). Current architecture: [ARCHITECTURE.md](ARCHITECTURE.md).

## 2026-12-08

### Settings window
- Settings left the menu popover. The popover is today only. Settings is a 720×780 window, from the menu or the Settings button.
- Text in that window is one size, the body size used by the system time picker and segmented control. Section titles, row labels, help, and values no longer mix caption and subheadline.

## 2026-12-08

### Settings page and language switch
- The popover is two pages, Today and Settings. Hours, week progress, the panel, weather, presets, breaks, and holidays sit on Settings as cards. Disclosure groups are gone. Row titles are subheadline; help text stays caption. The countdown digits stay large.
- Settings → Language: System, English, or 中文. Default is System, so an existing save keeps the Mac’s language. `Prefs.language` is 0 / 1 / 2. A missing key decodes as 0. English and 中文 keep those labels in both languages.
- The right-click Settings item opens the Settings page. Self-test 94 → 98.

## 2026-12-08

### UI language and bilingual docs
- The UI follows the macOS preferred language: English by default, Chinese when the first preferred language starts with `zh`. This pass had no in-app language picker; the switch landed later the same day.
- Docs are English-primary, with Chinese copies (`.zh-CN.md` siblings and `mac/docs/zh-CN/`).
- The bundle display name is localized (`Off Work` / `下班倒计时`) via `Resources/en.lproj/InfoPlist.strings` and `Resources/zh-Hans.lproj/InfoPlist.strings`. The built app folder stays `下班倒计时.app`.
- Quote pools exist in both languages (11 categories; Monday–Friday pools of 14). English pools are in `Sources/Model/Quotes.swift`. Chinese pools `quotesZH` / `weekdayQuotesZH` are in `Sources/Model/Time.swift`. `QUOTES` / `WEEKDAY_QUOTES` in `Quotes.swift` follow `L10n.lang`. `Sources/Model/L10n.swift` provides `L10n.t` / `L10n.lang`. There are 18 Swift files.
- The self-test covers both languages (85 → 94). Names the user types (preset names, break names such as the migrated `午休`) are not translated.

## 2026-12-08

### Docs, for the next maintainer
- Added [Maintenance](docs/maintenance.md): where the project lives, build → sync `/Applications` → GitHub, a 16-file map, how to test, 10 real pitfalls, the doc set, and the standard change loop.
- Rewrote [ARCHITECTURE.md](ARCHITECTURE.md): URLSession / WeatherService in the stack, the file tree and mermaid diagram gain the two new files and the weather path, startup calls `syncWeather()`, six recent decisions (configurable hours, many breaks, week progress, weather plan A, weekday tone, and so on), debt for automating the `/Applications` sync, and a complete doc list.
- Corrected stale counts: 14 → 16 Swift files, docs “3 / 8” → 9 module docs, the project 12 → 13 Markdown files, 3 tabs → 4, and old review wording. [docs/README.md](docs/README.md) indexes weather and maintenance.

## 2026-12-08

### Added: weather (optional, plan A)
- One weather line under the Overview title (`SF Symbol + 26° Drizzle · Shenzhen (23–28°)`). The menu-bar hover tooltip appends “Today …”.
- Plan A: a typed city and the free Open-Meteo API (geocoding to coordinates, cached; forecast for the current temperature, WMO code, and high/low). Refresh every 30 minutes. **No location permission, account, or API key.**
- Off by default. Display gains a switch and a city field (written only on Apply, so it does not request per keystroke). Failure or off → nothing shown. The rest stays offline.
- Only the city name and coordinates are sent. No local data is uploaded (the request does expose your IP to open-meteo.com; the docs say so). `URLSession` has no disk cache, so Cache.db stays quiet.
- The Overview weather block is larger: a 26pt icon, 18pt primary text, and a secondary line that can wrap. Split into pure functions `weatherPrimary` / `weatherSecondary`. An offscreen render confirmed the layout.
- Pure-function checks 80 → 85 (WMO mapping, copy format, primary/secondary, hover copy, old saves). Both API payloads and an end-to-end request succeeded.

## 2026-12-07

### Fixed: “hide for 30 minutes” took two clicks
- Cause: Combine `@Published` fires on **willSet**, and `applyPrefs` read `store.isStealth` (still the old value). `stealthFor` also wrote `stealth = false` and `stealthUntil = ...` as two assignments. The first click saw a hide state one step behind, so the panel stayed up. The second click worked.
- Fix: `toggleStealth`, `reveal`, and `stealthFor` all go through one `set(stealth:until:)`. `applyPrefs` and `refreshMenuStates` use the new value `p` from the sink, not `store.isStealth`.
- `Store` can take a `UserDefaults` (default `.standard`). The self-test uses an isolated suite for “one call hides / can restore”. Pure-function checks 78 → 80.

## 2026-11-17

### More quotes
- The rotating lines grew from 9 categories / 29 lines to **11 categories / 182 lines**. The six working-time categories `far` / `mid` / `hour` / `minutes` / `final` / `night` have 18–26 each, covering meetings, requests, code, mail, commits, drowsiness, water, wrapping up, and slacking, in the same “mild office humor, one emoji” voice.
- New categories: `break` (during a break) and `night` (still working 21:00–06:00). `late` is a rotating pool instead of one fixed line.
- Every branch uses `pick` and rotates by the minute. A larger pool stretches the cycle from 3–4 minutes to 5–10 minutes.
- **A different tone per weekday**: a slow Monday, a steady Tuesday, a more literary Wednesday, a Thursday with Friday in sight, a light Friday. 14 each, 70 in all. Preferred on a weekday in the daytime (an hour or more left). Late night, the weekend, and the last hour keep the old path. The tone is light and a little literary. Emoji were not changed.
- Pure-function checks 67 → 78 (pool completeness, at least 18 lines in each working category, weekday tone and its edges, a non-empty line in every slot, night vs day pools, a break taken from the break pool). See [Quotes](docs/quotes.md).

## 2026-11-16

### Added: any number of breaks that don’t count
- The old “don’t count lunch” became `breakPeriods`: each span has a name, a start, an end, and a switch. Add and delete freely (lunch, dinner, a tea break). No preset times.
- `Shift` holds many `breaks`. `dayShift` clips them to the shift and merges overlaps. `totalWork`, `breakElapsed`, and `currentBreak` follow.
- Status copy is “on a break ({name}) 🍚”. `sub` shows how many spans were removed. The week target and net weekly hours follow.
- Old `breakEnabled` / `breakStart` / `breakEnd` migrate into a first span named `午休`. An existing 12:00–14:00 is kept. Deleting the span and relaunching does not bring it back.
- The Hours tab has a card for these spans (add, delete, edit, switch). An offscreen render confirmed the layout.
- Pure-function checks 58 → 67. See [Breaks](docs/breaks.md).

## 2026-11-13

### Fixes
- On Hours, the start/end row: `Text("上班")` / `Text("下班")` were crushed into a vertical stack by an `HStack` (it looked garbled and ate the page). Two rows, plus `.lineLimit(1).fixedSize()`.
- Every `DatePicker` dropped a forced `.frame(width:)` and uses `.fixedSize()` so the intrinsic width is kept. Times and dates are no longer clipped.
- Panel height 420pt → 480pt, so the two-row layout and the new cards don’t make either tab scroll.

### Added: week progress (today or this week)
- A 4th tab, Week: a segmented mode control, the weekly total (automatic sum or a manual Stepper), and net hours / target / remaining / bar.
- Four pure functions: `weekTargetSeconds`, `weekWorkedSeconds`, `weekProgress`, `displayProgress`. The target defaults to the sum of this week’s rules and can be overridden.
- The menu-bar ring and percent switch modes. In week mode the ring is only the week arc, the percent has one decimal, and the item grows from 58pt to 68pt. The context menu toggles it. The floating panel stays on today.
- Pure-function checks 46 → 58. See [Week progress](docs/week-progress.md).

### Added: general schedule rules
- A mechanism with **no hard-coded times and no preset weekdays**, so anyone can enter their own shift. Rejected: personal shortcuts such as a hard-coded “Friday 17:30”.
- `WorkSchedule` (a named preset, a template only) plus three bindings: global default, weekday rule, date override. Priority is date > weekday > default, orthogonal to makeup work / days off.
- UI: Hours gains Presets and Weekly rules (collapsed by default). Overview gains “off work today” (collapsed by default; the title row shows the current end; expand it to change it).
- An old save with none of the new fields decodes empty and behaves the same. Pure-function checks 38 → 46. See [Schedule rules](docs/schedule.md).

## 2026-11-11

### Structure
- `main.swift` (1798 lines) became 14 Swift files by role (`App/`, `Model/`, `MenuBar/`, `UI/`, `Tests/`). `build.sh` compiles whatever `find Sources -name '*.swift'` returns. Top-level executable code stays in `main.swift`, which removed the `--selftest` segfault from globals initializing in source order.
- Added [ARCHITECTURE.md](ARCHITECTURE.md), [CHANGELOG.md](CHANGELOG.md), and LICENSE. The README “implementation” section was rewritten as structured subsections. Three design docs were marked as historical decisions.
- The early web page and the old dot preview moved to `../archive/`.

### Interface
- Settings rebuilt in the Cursor / macOS System Settings style: titles outside the cards, white cards with a hairline, hairlines between rows, black / white / gray, a large title per tab.
- Every switch is a system checkbox (`CheckRow`). The blue capsule `.switch` is gone.
- No custom colors. The accent is `Color.primary`. `PanelColor` has a light set and a dark set. Digits, the bar, the percent, and the status dot are flat.
- The floating panel and settings are plain white (no `.ultraThinMaterial`). Small type is semantic, with `@ScaledMetric` for Dynamic Type. The collapsed emoji is a `clock` SF Symbol.

### Fixes
- `Store.timeError` is one dismissible banner on every tab (a launch-at-login failure used to be invisible off the Display tab).
- Palette, weekday, and mini-view controls moved from `onTapGesture` to `Button` + `.buttonStyle(.plain)`, with VoiceOver label, value, and `.isSelected`.
- `Store.syncLaunchAtLogin()` corrects the launch-at-login switch at startup and whenever the panel opens, against the real system state.
- Pure-function checks 37 → **38** (the new launch-at-login sync assertion).

## 2026-11-10

- A ring style in the menu bar: a thin ring, a four-step dot at the lower right, and a percent. The ring fills clockwise from 12 o’clock with net progress. State is shape (readable without color).
- Click highlight is the system `NSStatusBarButton` again (`RingStatusView` is a subview, `hitTest` passes events through). The hand-drawn highlight and the `mouseDown` takeover are gone, and so is the deprecation warning.
- Time model: overnight shifts, lunch removed from net time, per-date holiday / makeup overrides, and the Friday-across-the-weekend countdown.
- Color went through several rounds (low-saturation presets → an apple.com look → the system accent → fixed black, white, and gray).
- Settings settled on 3 tabs, grouped cards, and a collapsed Advanced section.

## 2026-11-02 ~ 11-05

- The early HTML page became a native menu-bar app: `LSUIElement` (no Dock icon), a floating panel, hide / collapse, the global hotkey ⌃⌥⌘H, a single instance, and `UserDefaults`.
- The early page is kept at `../archive/下班倒数计时器.html` as a spare for another computer.
