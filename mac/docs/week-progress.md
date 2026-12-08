[中文](zh-CN/周进度.md)

# Week progress (today or this week)

> **Current implementation.** Architecture: [ARCHITECTURE.md](../ARCHITECTURE.md). Schedule rules: [Schedule rules](schedule.md). Drawing: [Menu bar ring](menu-bar-ring.md).
> Status: **shipped** (2026-11-13).

## Goal

Beside today’s net progress, **week progress** is net hours so far this week divided by the weekly total.

Example: a 45h week, Monday 15:00, 3h worked (lunch excluded) → about 6.7%.

The menu-bar **ring and percent** can switch between today and this week. **The draggable panel does not** (it still shows today).

## Principles

- No hard-coded hours. The weekly total is computed from the schedule. Nothing ships as “45h”.
- Same idea as the schedule rules: the automatic target follows weekday rules, date overrides, and makeup days / days off.
- A manual override is allowed. If the contract is a fixed 45h, that number replaces the automatic total.
- The panel deliberately does not take the new mode (that was the request). The menu bar and the panel can disagree. The tooltip says which one you are looking at.

## Model (`Prefs`, all `decodeIfPresent`, old saves unchanged)

```swift
var progressMode: Int = 0             // 0 today / 1 this week
var weeklyTargetHours: Double? = nil  // nil = sum the schedule; >0 = a fixed target
```

`validated()` clamps `progressMode` to 0 or 1. A non-positive or illegal `weeklyTargetHours` becomes nil.

## Pure functions (`Model/Time.swift`)

| Function | What it does |
| --- | --- |
| `weekTargetSeconds(_ now: Date, _ p: Prefs) -> Double` | Manual value × 3600. Otherwise walk Monday–Sunday, and for each `isWorkday()` add that day’s net hours from `schedule(for:)` |
| `weekWorkedSeconds(_ now: Date, _ p: Prefs) -> Double` | Net hours from Monday 00:00 until now. Each day uses that day’s schedule. Today counts only up to `min(now, end of shift)` and subtracts breaks already past. Future days count 0 |
| `weekProgress(_ now: Date, _ p: Prefs) -> Double` | `clamp(worked / target, 0...1)`. Returns 0 if the target is 0 |
| `displayProgress(_ now: Date, _ p: Prefs, _ state: CountdownState) -> Double` | `progressMode == 1 ? weekProgress : state.progress` |

A day’s net hours match `Shift.totalWork`: `(end − start) − breaks`. Overnight (`end <= start` means the next day) is treated the same way. `dayOverrides` (makeup / day off) apply through `isWorkday()`, so the week target moves with them. The week starts on **Monday** (`Calendar.current`), in the local time zone.

## Data flow

```
computeState → st.progress (today)
                    │
displayProgress(now, prefs, state)   ← picks the mode
        ├── AppDelegate.updateStatusItem → ringView.progress
        │        ├── ringSegments(phase:progress:) draws the ring
        │        └── menuPercentText(progress:) draws the percent
        └── MenuView Overview bar + percent (kept in agreement)
```

**The panel (`PanelRoot`) does not call `displayProgress`.** It still uses `st.progress`.

## Ring shape in week mode

`ringSegments` encodes today’s `phase`: off for the day is a full ring plus a center dot, a day off is a dashed ring. Those are about today, and they fight a week number (a full ring at 60% week progress means nothing).

So **in week mode the ring is only the week arc**: a track plus a solid arc of `weekProgress`. No center dot, no dashed ring. Today’s state stays on the panel and in the tooltip. Hidden mode still uses the existing fallback (faint empty circle, percent hidden).

Today mode is unchanged. No existing drawing path is rewritten for it.

## Percent precision

Today stays an integer, `41%`. Week mode shows **one decimal** (`6.7%`, or a small fraction disappears into an integer). `100.0%` measured 47pt, so the week-mode item grows from 58pt to **68pt**. The self-test checks the right edge.

## How you switch

Week settings are the Week card in the settings window (not a separate Week tab, and not a page inside the menu popover).

| Entry | Behavior |
| --- | --- |
| **Week card** | (1) A segmented control, today or this week. (2) Where the weekly total comes from (sum, or a fixed number of hours on a Stepper). (3) Net hours so far, target, remaining, and a bar |
| Right-click menu | “Switch progress” toggles 0/1. Left-click still opens the panel |
| Today page | The bar and percent follow the mode. In week mode one line says which mode you are in, so a mismatch with the panel is not a surprise |

## Edges and compatibility

- An old save with no `progressMode` / `weeklyTargetHours` defaults to 0 (today) and nil (automatic target). **Behavior matches the previous app.**
- A target of 0 (the whole week off, no schedule, no weekdays) → 0%.
- Progress past 100% clamps to 100%. An overnight shift that crosses the week boundary counts on the day the shift belongs to.
- A makeup day or a day off changes both “hours worked” and the week target, so the ratio stays meaningful.
- A manual target ignores the automatic sum. Hours actually worked are still clamped.

## What was planned to verify

12 new `--selftest` checks (46 → 58): the Monday 15:00 example of 3h/45h, an automatic week target, a manual override, makeup / day off, lunch removed, overnight, clamp and a zero target, an old save falling back.

Also: an offscreen render of the week-mode ring and the width of `100.0%`; build, sign, and launch; after a switch, the menu bar and Overview agree, and the panel stays on today.

## Implementation steps (three, self-test after each)

1. **Functions and model**: two `Prefs` fields, `validated()`, the 4 functions, and the tests.
2. **Menu-bar drawing**: `displayProgress` into `AppDelegate` / `RingStatusView`, the week-mode shape, one decimal, and the item width.
3. **Switching UI**: the Week tab (mode, target, this week’s summary), the context-menu item, and Overview’s mode label and bar.

## Shipped check

- 3 tabs became 4. The tab bar still fits 4 segments.
- The panel still shows today. The menu bar and Overview follow the mode.
- `100.0%` stays right-aligned inside the 68pt week item (today is still 58pt).
- All 98 pure-function checks pass. An offscreen render of the week controls and the week-mode ring (`6.7%`) was done when that tab existed. The controls now sit in the settings window.

## Not doing

Changing the floating panel, showing two rings at once, a history chart, time-sheet reports, or exporting weekly hours.
