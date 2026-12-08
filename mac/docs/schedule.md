[中文](zh-CN/作息规则.md)

# Schedule rules (general configuration)

> **Current design.** Architecture: [ARCHITECTURE.md](../ARCHITECTURE.md). Interface: [Interface and accessibility](interface.md).
> Source: `Sources/Model/Prefs.swift`, `Sources/Model/Time.swift`, `Sources/App/Store.swift`, `Sources/UI/MenuView.swift` (today), `Sources/UI/SettingsView.swift` (presets and rules), `Sources/Tests/SelfTest.swift`.

## Principle

**No hard-coded times, no preset weekdays.** The product is one general rule mechanism. Times, exceptions, and named presets are all the user’s. A fixed shift, a rotating shift, and an early day are instances of that mechanism, not special cases.

An early idea, hard-coded shortcuts for 19:40 / 18:40 / 17:30, was rejected because it only fit one person.

## Two ideas

| Idea | Meaning |
| --- | --- |
| `WorkSchedule` (a preset) | `id` + `name` + `start` + `end`. A template the user names, such as “regular 10:00–19:40”. Any number. Add, edit, delete. **A template only.** It is not used in the time math |
| Three bindings | Global default (the existing `start` / `end`), by weekday, by date |

A rule stores a **schedule value** (`DaySchedule`), not a preset id. Choosing a preset copies the value into the rule. Editing a preset later does not change rules already saved, and a one-off time does not pollute the preset list. Preset names are user text. They are not translated.

## Model

```swift
struct DaySchedule: Codable, Equatable {
    var start: String   // "HH:mm"
    var end: String
}
struct WorkSchedule: Codable, Equatable, Identifiable {
    var id: String
    var name: String
    var start: String
    var end: String
    var schedule: DaySchedule { DaySchedule(start, end) }  // computed, not Codable
}

// New on Prefs (all decodeIfPresent; old saves are untouched)
var schedules:     [WorkSchedule]        = []   // presets
var weekdayRules:  [String: DaySchedule] = [:]  // "0"=Sun ... "6"=Sat → value
var dateOverrides: [String: DaySchedule] = [:]  // "yyyy-MM-dd" → that day's value
// existing start / end stay the global default. Not migrated, not renamed
```

## Priority (`schedule(for:_:)`)

```
date override (dateOverrides)  >  weekday rule (weekdayRules)  >  global default (start/end)
```

`dayOverrides` (`yyyy-MM-dd` → 1 makeup / 0 day off) still wins inside `isWorkday()` for “is this a workday at all”. The two mechanisms are orthogonal. A day off means no shift. A makeup day uses whatever schedule resolves for that date. Overnight (`end <= start` means the next day) is handled in `shifts(around:)` and applies to every schedule the same way.

## Interface

Three blocks. Presets and weekly rules are cards on Settings. Today is a card on the Today page. All of them are generic controls. None ship a clock time:

| Block | Contents |
| --- | --- |
| Presets | Name, times, delete. An inline form adds one (name + start and end) |
| Weekly rules | Weekday, times, delete. An inline form adds one (pick a weekday, then a preset or a custom time) |
| Today | The end time that is actually in effect, and where it came from. Pick a preset, type a one-off time, or restore the rule. Writes only today’s date. Does not touch templates |

Presets, weekly rules, and today’s off time are always visible. Presets and rules scroll in the settings window. Today shows the end time in effect, a custom time, a preset when one exists, and restore-the-rule when today is overridden.

Global start and end, weekdays, spans that don’t count (see [Breaks](breaks.md)), and holidays / makeup days stay their own settings.

## Typical setups

| Person | What they configure |
| --- | --- |
| Fixed hours | Global default only. Same behavior as the old app |
| Early Friday, plus an occasional early day | 3 presets and one Friday rule. A normal week needs nothing. The odd day uses Today |
| Rotating | A different rule for each weekday |
| Makeup day | The existing holiday / makeup control. A makeup day uses that day’s resolved schedule |

## Compatibility and edges

- An old save has none of the 3 new fields, so they decode empty and behavior does not change. `start` / `end`, `workdays`, and `dayOverrides` stay.
- `validated()` checks every `HH:mm`. An illegal value falls back to the global default.
- A date override applies only to that key. It does not leak into the shifts before or after.
- There is no cap on presets or rules. The add forms sit in the cards, and the settings window scrolls.

## Checks

`--selftest` covers the priority chain (date > weekday > default), an empty rule falling back, overnight, a date override that does not leak into tomorrow, coexistence with makeup days and days off, and a `DaySchedule` Codable round trip. After a build: the settings window renders, presets and rules can be added and removed, today can be overridden and restored, and an old save still launches.
