[中文](zh-CN/界面与可访问性.md)

# Interface and accessibility

> **Current implementation.** Architecture: [ARCHITECTURE.md](../ARCHITECTURE.md). Build: [README.md](../README.md).
> Source: `Sources/UI/*`, `Sources/App/Store.swift`, `Sources/UI/PanelRoot.swift`.

## Visual language

Black, white, gray, plus the system accent. The reference is Cursor and macOS System Settings.

- The accent is fixed `Color.primary` (near-black in light mode, near-white in dark). Digits, the progress bar, the percent, and the status dot are **flat, with no gradient**. There is no color picker.
- `PanelColor` (`UI/Theme.swift`) supplies light and dark semantic colors through an `NSColor` dynamic provider:

| Token | Light | Dark | Use |
| --- | --- | --- | --- |
| `background` | `#FFFFFF` | `#1C1C1E` | Settings panel and floating panel |
| `card` | `#F5F5F7` | `#2C2C2E` | Grouped cards, unselected buttons |
| `secondary` | `#6E6E73` | `#A1A1A6` | Secondary text, subtitles |

- The only other color is the system accent on a checked checkbox. The system draws it.
- `preferredScheme(theme)` maps `theme = 0/1/2` to follow the system, dark, or light.

## Settings panel

The menu popover (330×480) is **Today** only. **Settings** is its own window, 720×780, opened from the menu or the Settings button. The window is one scroll of cards. There is no disclosure group. Row titles, help text, and the system controls (segments, time pickers, checkboxes) all use the body size.

| Page | Contents |
| --- | --- |
| Today | Large countdown, progress bar and percent, status, today’s off time (always visible), shortcut hint |
| Settings | Language (System / English / 中文), hours and weekdays, unpaid breaks, week scope and totals, menu bar, floating panel, weather, presets, weekly rules, dates, sound and login |

`Prefs.language` is 0, 1, or 2. 0 follows the system and is the default, so an old save stays on the Mac’s language. English and 中文 keep those labels in both languages. The right-click Settings item, and the Settings button in the popover, open the settings window. The rule mechanism is in [Schedule rules](schedule.md).

Start and end sit side by side, each with a time picker. A break is one line: checkbox, name, start, “to”, end, and delete. Pickers use `.fixedSize()` so they keep their intrinsic width.

- **Type**: section titles are `.body` semibold, secondary color. Row titles, values, and help are `.body`, matching the system controls. Countdown digits in the popover stay on `ScaledMetric`.
- **Grouped cards**: the title sits outside the card. The card is white with a hairline border and a `CardSeparator` between rows. Cards are 20pt apart, with 24pt padding.
- **Switches**: `CheckRow` uses the macOS `.toggleStyle(.checkbox)` (rounded blue square, title, one line of help). Not the blue capsule `.switch`.
- **Popover bottom bar**: Hide now / Settings… / Quit.
- **Errors**: `Store.timeError` is a dismissible banner at the top of the popover and of the settings window (including a launch-at-login failure).

### Clickable controls

After the color picker was removed, the weekday buttons and the mini-view expand control are `Button` + `.buttonStyle(.plain)`, not `onTapGesture`. They expose `accessibilityLabel`, `accessibilityValue`, and `.isSelected`, so Tab focus and VoiceOver work. A selected weekday is both a background and a spoken value, not color alone. Menus, settings, tooltips, and these labels follow `L10n.t`. Language comes from Settings, or from the system when that choice is System.

## Floating panel

- Same `PanelColor.background` and hairline as settings. No `.ultraThinMaterial` (that material picks up the desktop wallpaper).
- Small type is semantic: the title is `.subheadline` semibold; help, the percent, and the quote are `.caption`; the collapse icon is `.caption`. No hard-coded 9.5 / 10 / 11pt.
- The large countdown (compact 30pt / full 42pt) is wrapped in `@ScaledMetric(relativeTo:)` and follows Dynamic Type. `DigitsText` still has `.minimumScaleFactor(0.7)` as a floor. Today’s large digits and percent use `ScaledMetric` too.
- The collapsed 🕕 emoji is a `clock` SF Symbol. Emoji stays in status copy, as a bit of character.
- `st.sub` may wrap to 2 lines with `fixedSize(horizontal: false, vertical: true)`, so a large type size wraps instead of truncating. Width is fixed at 200 / 300. Height comes from `resizePanelToFit()` via `NSHostingView.fittingSize`.

## Launch-at-login sync

`Store.syncLaunchAtLogin()` keeps the switch equal to the real system state:

- Read `SMAppService.mainApp.status`. `.enabled` counts as registered. Otherwise check that `~/Library/LaunchAgents/com.rumor.offwork-countdown.plist` exists.
- The pure function `launchAtLoginEnabled(systemRegistered:plistExists:)` is true if either is true.
- **When**: once in `applicationDidFinishLaunching`, and every time the settings panel opens (the user may have just edited Login Items).
- **Read only**: sync does not register or unregister. An unreadable plist counts as off. A failed registration surfaces in the `timeError` banner and the switch keeps its previous value.
- Writing `prefs.launchAtLogin` publishes, which calls `save()` / `applyPrefs`. That is idempotent with the `applyPrefs` that already ran at launch.

## Not covered yet

Tracked as debt in [ARCHITECTURE.md §14](../ARCHITECTURE.md): Reduce Motion (the progress-bar animation does not check `accessibilityReduceMotion`), a pixel pass of dark mode, and a confirm before Quit.

## Checks

- `--selftest` has 98 checks. One of them is “launch at login is on if either source is enabled”, which covers this module’s pure function. Language apply (English, Chinese, system, and an out-of-range value) is covered too.
- The build has no warnings. An offscreen render checks the white ground and type size. Launch and opening the panel do not crash, and user settings are kept.
