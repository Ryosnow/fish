[中文](zh-CN/菜单栏进度环.md)

# Menu bar progress ring

> **Current implementation.** Architecture: [ARCHITECTURE.md](../ARCHITECTURE.md). Build notes: [README.md](../README.md).
> Source: `Sources/MenuBar/Ring.swift`, `Sources/App/AppDelegate.swift`, `Sources/UI/SettingsView.swift` (the style switch).

## Overview

`menuStyle = 2` is the default menu-bar style: a 14pt ring for **today’s net work progress**, readable without digits. The other two styles are full (with the clock) and short (to the minute).

| Style | `menuStyle` | Width | Contents |
| --- | --- | --- | --- |
| Full | 0 | grows | `🕕 02:32:30`, state plus time |
| Short | 1 | 42pt | `2:32` / off / rest |
| **Ring (default)** | 2 | 58pt (today) / 68pt (week) / 20pt (percent off) | ring + lower-right dot + optional percent |

Shape carries the state (readable without color). Color only marks how far the shift has gone. The stroke is `NSColor.controlTextColor` and follows light and dark mode.

> **Week mode**: when `weekMode` is on, the ring is only week progress (track + arc). It does not draw the “off for the day” full ring or the dashed day-off ring. The dot uses the week progress. See [Week progress](week-progress.md).

## Visual spec

| Item | Value |
| --- | --- |
| Diameter | 14pt (radius 7) |
| Stroke | 2.5pt |
| Center | `x = 10` (centered in the 20pt ring; left-aligned when text is shown) |
| Direction | Clockwise from 12 o’clock |
| Fill | `st.progress` (today’s net progress, breaks already removed), clamped to 0–1 |
| Track | `controlTextColor` alpha 0.20 |
| Arc | `controlTextColor` alpha 0.95, round caps |

It is a custom `NSView`, not an SF Symbol, so diameter, stroke, and visual weight stay under our control. Early attempts to set `NSImage.size` did nothing because a symbol has its own size.

## Shape by state

| State | `phase` | Shape |
| --- | --- | --- |
| Waiting to leave | `.working` / `.before` (including a break) | Light track + solid arc. During a break, a small dot at the end of the arc means paused |
| Off for the day | `.off` | Full ring + a solid center dot |
| Day off | `.rest` | Dashed empty ring of 8 short arcs |
| Hidden | any | Very faint empty circle (alpha 0.10). No state |

## Lower-right dot

- **Geometry**: `ringDotGeometry(ringCenter:ringRadius:)` places it at the lower right (`dist = r + 1.5`), diameter 6pt (radius 3.0), overlapping a short bit of the ring. It does not widen the item. The self-test checks it stays inside a 20×22 view.
- **Color**: `ringDotColor(phase:progress:isStealth:)` returns RGB. Four flat colors, a hard switch at each boundary, no gradient.

| Progress | Color | Notes |
| --- | --- | --- |
| 0–25% | Green `#5BAE84` | Low saturation |
| 25–50% | Yellow `#DFC25E` | Low saturation |
| 50–75% | Orange `#E0A355` | Low saturation |
| 75–100% | Red `#FF2D2D` | R=255, G=B=45. Not orange, not pink. Brighter on purpose |

- **When it shows**: only `.working` / `.before`. Hidden for `.off`, `.rest`, and stealth, so a red dot does not linger after the shift like a warning.
- The ring itself stays one color. Shape still carries the state.

## Percent on the right

- `menuPercentText(progress:isStealth:weekMode:)` returns flat text: an integer `41%` for today, one decimal `6.7%` for the week. `13.5pt` system regular, `NSColor.controlTextColor`.
- **Right-aligned**: `x = round(width - 2 - textWidth)`, 2pt margin. `y` is rounded too, so it does not sit on a half pixel. `100%` is 35pt wide, `x = 21`, and `21 + 35 = 56 ≤ 58`.
- When the number of digits changes, the gap moves between the ring and the text. The right edge stays at 2pt.
- **Width**: 58pt for today, 68pt for the week (`100.0%` needs the extra room), 20pt with the percent off. `currentPercentShown` / `currentProgressMode` rebuild the item when they change.
- **Value**: `st.progress` clamped to 0–1 (0% on a day off, 100% after the shift). While hidden the text is `nil` but the width stays, so neighboring icons do not jump.
- The switch is under Display → menu bar, and only for the ring style. Other styles disable it.

## Architecture and data flow

- All three styles use **`NSStatusBarButton`** (system click, highlight, and menu). The deprecated `statusItem.view` is gone.
- `RingStatusView: NSView` is a **subview** of the button. `hitTest` returns `nil` so the mouse reaches the button. The view only draws.
- `AppDelegate` implements `NSPopoverDelegate` and calls `button.highlight(true/false)` from `popoverDidShow` / `popoverDidClose`.
- `tick()` writes `(phase, displayProgress, isStealth, weekMode)` every 0.5s and sets `needsDisplay` **only when a value changes**.
- `viewDidChangeEffectiveAppearance()` redraws.
- Drawing parameters are pure functions: `ringSegments`, `ringDotColor`, `ringDotGeometry`, `menuPercentText`.

## Edges and fallback

- `progress` is clamped to 0–1. An unknown `phase` draws only the track.
- `ringUnavailable`: if the system button cannot be created, the effective style drops to text, instead of rebuilding every frame.
- The two text styles still use `CountdownState.menu` / `menuShort`. `currentIconName` is kept for the hidden icon on those styles.

## What the self-test covers

`--selftest` has 98 checks. The ones for this module: ring clamp and the three shapes, the hidden fallback, the four dot colors and the boundaries (0.249 / 0.25 / 0.499 / 0.5 / 0.749 / 0.75), hidden state, geometry inside the view, red that is not pink, and the percent clamp / hidden text / `100%` staying inside the item.

After a build, also check: switching all three styles, light and dark, hide and restore, left-click panel and right-click menu, menu-item and panel sizes, and popover placement.

## Out of scope

Custom colors (removed), animated transitions, several rings, a Notification Center widget, time-sheet reports.
