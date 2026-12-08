[中文](zh-CN/休息时段.md)

# Breaks that don’t count (any number of them)

> **Current implementation.** Architecture: [ARCHITECTURE.md](../ARCHITECTURE.md). Schedule rules: [Schedule rules](schedule.md). Week progress: [Week progress](week-progress.md).
> Source: `Sources/Model/Prefs.swift`, `Sources/Model/Time.swift`, `Sources/App/Store.swift`, `Sources/UI/SettingsView.swift`.

## Goal

The old single lunch break is now **any number of spans that don’t count as work**: lunch, dinner, a tea break. Each has a name, a start, an end, and its own switch. Add and delete freely. Progress, countdown state, and weekly hours all use the same subtraction.

Same principle as the rest of the configuration: the product ships no times and no names. The user fills them in. The old “don’t count lunch” setting migrates into a first span named `午休`. That stored name is not translated.

## Model (`Model/Prefs.swift`)

```swift
struct BreakPeriod: Codable, Equatable, Identifiable {
    var id: String
    var name: String      // shown in status, e.g. lunch or dinner
    var start: String     // "HH:mm"
    var end: String
    var enabled: Bool = true
}
var breakPeriods: [BreakPeriod] = []
```

The old `breakEnabled` / `breakStart` / `breakEnd` **stay only for migration**. In `init(from:)`, if the old JSON has no `breakPeriods` key and `breakEnabled` is true, one span is created: `{ id: "legacy-lunch", name: "午休", start/end from the old values }`. After that, math and UI read only `breakPeriods`. The old fields are not read or written again.

`validated()` drops an illegal span (empty id, empty name, or a bad `HH:mm`). `end <= start` is allowed (it means the next day, same as an overnight shift).

## Math (`Model/Time.swift`)

`Shift` no longer has one break pair. It has `breaks: [BreakInterval]` (each with `start`, `end`, and `name`):

| Member | Behavior |
| --- | --- |
| `breakLength` | Sum of every span |
| `totalWork` | `max(0, end − start − breakLength)` |
| `breakElapsed(at:)` | Sum of the part of each span that is already past |
| `currentBreak(at:)` | The span you are in, with its name |
| `inBreak(_:)` | `currentBreak != nil` |

`dayShift(_:_:)` for each `enabled` span:

1. `align` the start and end into the shift (on an overnight shift a break may fall after midnight)
2. **Clip to `[shift start, shift end]`**: `cs = max(span start, shift start)`, `ce = min(span end, shift end)`. A dinner at 18:00 does nothing if Friday ends at 17:30. If you move the end to 18:10, only 18:00–18:10 is removed
3. Sort by start and **merge overlaps**, so one minute is not removed twice
4. Keep the span only if `ce > cs`

## State and copy (`computeState`)

On a break the title is `Break ({name}) 🍚`, the quote is the break pool, and the menu reads as on a break. `sub` says how many spans are excluded (the count of enabled spans). The countdown keeps running, same as the old lunch behavior. The name in the title is the stored name, not a translation. The surrounding words follow the system language.

## Week progress

`weekTargetSeconds` and `weekWorkedSeconds` both go through `dayShift`’s `totalWork` and `breakElapsed`, so several breaks **automatically** reduce both the week target and the net hours so far. Week-progress code does not need its own path.

## Interface (Settings)

Its own card, “spans that don’t count”:

- Each span: checkbox, name, start–end summary, delete. The next row has two time pickers
- The add row is always visible: name plus start and end
- Empty state is a short explanation. More spans make the card taller. The `ScrollView` scrolls

## Compatibility and edges

- Migration keeps the user’s 12:00–14:00 as a `午休` span. After one settings write, `breakPeriods` is saved and migration does not run again
- Deleting every span and relaunching does not resurrect them from the old fields (the JSON already has a `breakPeriods` key)
- A disabled span does nothing. A span entirely outside the shift does nothing. Overlaps merge
- An old save with `breakEnabled` false and no new field decodes to an empty list, same as before

## Checks

`--selftest` has 98 checks. The break ones: two spans subtracted, `currentBreak`’s name, `breakElapsed` adding up, overlap merge, clipping to the shift, a disabled span, migration of an old save, the week target subtracting every span, and the original “lunch reduces progress / status while at lunch” cases. An offscreen render with 2 breaks showed the full layout and the bottom bar. The card now sits on Settings.
