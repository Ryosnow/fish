[中文](zh-CN/维护指南.md)

# Maintenance guide (for the next agent)

> **For later development.** Architecture: [ARCHITECTURE.md](../ARCHITECTURE.md). Build: [README.md](../README.md). Timeline: [CHANGELOG.md](../CHANGELOG.md).

## 0. Where the project is

| Use | Path |
| --- | --- |
| Working directory (Obsidian vault root) | `/Users/rumor/Desktop/mine/obsidian` |
| Source root in those notes | `其他/OffWorkCountdown/` (the directory this guide is about) |
| Build product there | `其他/下班倒计时.app` |
| The copy the user actually double-clicks | `/Applications/下班倒计时.app` |
| User note | `其他/下班倒数计时器.md` |
| Early web page / old preview | `其他/archive/` |
| GitHub | `https://github.com/Ryosnow/fish.git`. Source in the repo is under `mac/` |

In this git repo the English docs are the primary filenames (`mac/docs/*.md`, `mac/README.md`). Chinese copies are `mac/docs/zh-CN/` and the `.zh-CN.md` siblings. The user note in the repo is `下班倒数计时器.md`; its English pair is `USER_GUIDE.md`.

**Important**: `build.sh` only updates the `.app` in the workspace. It does not sync `/Applications`. The user has seen an old version because `/Applications` was still the old binary. After a code change, sync and relaunch (§1).

## 1. Build → this Mac → publish

```bash
cd /Users/rumor/Desktop/mine/obsidian/其他/OffWorkCountdown
pkill -f "下班倒计时.app/Contents/MacOS/OffWorkCountdown"   # stop it first
./build.sh          # icon → compile Sources/**/*.swift → copy Info.plist → ad-hoc sign → 3 checks
```

The four steps in `build.sh`: `make_icon.py` plus `sips` / `iconutil` for `AppIcon.icns`, `xcrun swiftc -O -target arm64-apple-macosx13.0`, `codesign --force --sign - --identifier com.rumor.offwork-countdown`.

Sync to `/Applications` (needs permission to write outside the workspace):

```bash
SRC="/Users/rumor/Desktop/mine/obsidian/其他/下班倒计时.app"
DST="/Applications/下班倒计时.app"
rm -rf "$DST" && ditto "$SRC" "$DST"
codesign --force --sign - --identifier com.rumor.offwork-countdown "$DST"
open -a "$DST"
```

Check: `lsof -p $(pgrep -f "下班倒计时.app/Contents/MacOS/OffWorkCountdown" | head -1)` should show the `/Applications` copy. The two binaries match under `shasum -a 256`. `codesign -v` passes. `defaults read com.rumor.offwork-countdown` still has the user’s settings.

**Publish to GitHub**: the local Obsidian vault sits inside a larger git repo at `/Users/rumor`. **Do not `git init` or commit there.** Use a temporary clone: `mktemp -d /tmp/fish-push.XXXXXX` → `git clone https://github.com/Ryosnow/fish.git` → sync `其他/OffWorkCountdown/` into the clone’s `mac/` (the notes map `OffWorkCountdown/` → `mac/`) → `git add -A` → commit → `git push origin main` → delete the temp directory.

## 2. Code at a glance (19 Swift files)

```
Sources/
  main.swift              launch + 3 CLI branches (the only file with top-level executable code)
  App/       AppDelegate / Store / WeatherService / FloatingPanel / HotKey
  Model/     Prefs / Time / Weather / L10n / Quotes   (pure; import Foundation only)
  MenuBar/   Ring.swift (custom ring + pure drawing parameters)
  UI/        MenuView / SettingsView / PanelRoot / Theme / Components / SettingsComponents
  Tests/     SelfTest.swift (98 pure-function checks, both languages)
```

Language: `Prefs.language` is 0 (system), 1 (English), or 2 (Chinese). System is the default: `L10n.lang` is Chinese when the first macOS preferred language starts with `zh`, otherwise English. English is the fallback and the source language. `L10n.apply` runs before the UI refreshes. Copy goes through `L10n.t(english, chinese)`. Names the user types (preset names, break names such as the migrated `午休`) stay as stored. The display name is `Off Work` / `下班倒计时` in `Resources/en.lproj/InfoPlist.strings` and `Resources/zh-Hans.lproj/InfoPlist.strings`. The built app folder stays `下班倒计时.app`.

English quotes are in `Quotes.swift`. Chinese quotes (`quotesZH` / `weekdayQuotesZH`) are in `Time.swift`. `Quotes.swift` selects `QUOTES` / `WEEKDAY_QUOTES` from `L10n.lang`. Counts match: 11 categories, and 14 lines for each of Monday–Friday.

Layers and the dependency graph: [ARCHITECTURE.md §3](../ARCHITECTURE.md).

- `Model` is pure. Time math, WMO codes, schedule priority, break clipping and merging, and quote picking live here. Change logic in `Model` first. The self-test covers it.
- `Store` (`@Published prefs`) is the only data source. Views use `@EnvironmentObject`.
- `AppDelegate` is the only assembler: five UI hosts (status item, today popover, settings window, floating panel, context menu), the `$prefs` sink, the hotkey, and notification observers.
- `main.swift` holds only top-level code. Swift allows top-level executable statements only in that file. Other files only declare.
- Hotkey globals live in `HotKey.swift`. Quote picking (`workingQuote` / `computeState`) lives in `Time.swift`.

## 3. Tests

| How | What it is for |
| --- | --- |
| `./build.sh` (runs the 3 CLI checks at the end) | `--version-check`, `--hotkey-check`, `--selftest` (98, both languages) |
| `./build/OffWorkCountdown --selftest` | Pure functions: workday / day off / overnight / lunch / makeup days / weekends / Friday clock-out / ring shape / four dot steps / menu-bar percent / launch-at-login sync / week progress / several breaks / quote pools (both languages) / weather copy / old saves |
| Offscreen render | Temporarily add a `--panelcheck` branch to `main.swift` (render `MenuView` / `RingStatusView` to PNG and measure row bands with PIL, to confirm nothing is clipped or overlapping). **Restore `main.swift` when you are done.** |
| CGWindow scan | `CGWindowListCopyWindowInfo` by PID for the status item, popover, and panel size and origin (used to check 58/68pt items and a 330×480 panel). A small Swift tool compiled to `/tmp` is enough. |

After a UI change, do at least one offscreen render and a launch check.

## 4. Pitfalls (all real)

1. **`@Published` fires on willSet.** Reading `store.isStealth` inside the sink sees the old value. Hide logic must use the new value `p` from the sink. `toggleStealth` / `reveal` / `stealthFor` already write once. Don’t split them into two writes of `prefs` again.
2. **Top-level code in `main.swift` and global init order.** An early `--selftest` segfaulted because `QUOTES` was not initialized. Keep branches at the end of the file. Globals initialize lazily.
3. **`NSStatusItem.view` is deprecated.** Use `NSStatusBarButton` plus a `RingStatusView` subview (`hitTest` returns nil so events pass through). Highlighting belongs to `button.highlight`.
4. **SwiftUI wraps in a narrow `HStack`.** Add `.lineLimit(1).fixedSize()` on labels. Use `.fixedSize()` on `DatePicker`, not a forced `frame(width:)`. Put menu rows on two lines.
5. **Window size.** `resizePanelToFit()` recomputes the floating panel idempotently at 0.4s and 1.2s after launch. The today popover is 330×480. The settings window opens at 720×780. `@ScaledMetric` follows Dynamic Type.
6. **Prefs compatibility.** `Prefs.init(from:)` uses `decodeIfPresent` on every field. A new field needs a default. Old `breakEnabled` / `Start` / `End` migrate into a first span named `午休`. `palette` / `customHex` are obsolete but kept. Don’t auto-translate stored names.
7. **Weather** is the only network path, and it is off by default. Failure is silent. `URLSession` has no disk cache. Don’t add network anywhere else (no location permission, no account).
8. **Single instance.** If a bundle with the same name is already running, the new process exits. “Opening the other `.app`” activates the existing process.
9. **A synthesized `CGEvent` click** can fail because of screen state or permission and still not be a regression. Cross-check with `lsof` and CGWindow.
10. **`/Applications` sync**: see §0 and §1.

## 5. Docs (one source of truth per fact)

| Question | Doc |
| --- | --- |
| Layers, data flow, lifecycle, decisions, debt | [ARCHITECTURE.md](../ARCHITECTURE.md) |
| Build, layout, implementation notes, defaults | [README.md](../README.md) |
| Module detail | The 9 docs indexed by [docs/README.md](README.md): `menu-bar-ring.md`, `interface.md`, `structure.md`, `schedule.md`, `week-progress.md`, `breaks.md`, `quotes.md`, `weather.md`, `maintenance.md`. Chinese copies keep the old filenames under `docs/zh-CN/` |
| Versions | [CHANGELOG.md](../CHANGELOG.md) |
| How to use it | [User guide](../../USER_GUIDE.md) (Chinese note: `下班倒数计时器.md`) |
| Handoff | This file |

After a code change, update **both languages** of the module doc, the file tree and counts in `ARCHITECTURE.md` and `ARCHITECTURE.zh-CN.md`, both changelogs, and the self-test count (many docs say “98”; replace it everywhere if the count changes), plus the feature list and doc counts on the GitHub `README.md` / `README.zh-CN.md`. English is the primary filename. Chinese is `.zh-CN.md` or `docs/zh-CN/`. English docs link to English docs. Chinese docs link to Chinese docs. Every markdown link should resolve (check relative paths with a script).

## 6. One change, start to finish

1. Edit `Sources/` → compile (`xcrun swiftc` or `./build.sh`) → `--selftest` all green
2. If the UI changed: offscreen render, then restore `main.swift`
3. Update the docs (both languages of the module doc, ARCHITECTURE, CHANGELOG, and the counts)
4. Replace the `/Applications` copy, relaunch, and check `lsof` / `codesign` / `defaults`
5. Sync a temp clone to GitHub’s `mac/`, commit, push, delete the temp directory
