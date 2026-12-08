[中文](zh-CN/语录.md)

# Floating-panel quotes

> **Current implementation.** Source: `Sources/Model/Quotes.swift` (English pools `quotesEN` / `weekdayQuotesEN`, and `QUOTES` / `WEEKDAY_QUOTES` switched by `L10n.lang`), `Sources/Model/Time.swift` (Chinese pools `quotesZH` / `weekdayQuotesZH`, plus `pick` / `workingQuote`), `Sources/UI/PanelRoot.swift` (display).

## What it is

The line at the bottom of the floating panel (`CountdownState.quote`). It is not a scrolling animation. **It changes once a minute**: `pick(_:_:)` takes `Int(now.timeIntervalSince1970 / 60) % count`, so each category cycles through its own array (8–26 lines each; the six working-time categories have 18–26, so a cycle is about 8–26 minutes, not a few seconds).

There is an English pool and a Chinese pool, with the same categories and the same counts. `QUOTES` and `WEEKDAY_QUOTES` in `Quotes.swift` pick the pool from `L10n.lang`. Names the user typed are not quotes and are not translated.

## Categories and counts

**11 categories, 182 lines, plus 5 weekday tones, 70 lines** (252 in each language):

| Category | Count | When |
| --- | --- | --- |
| `rest` | 12 | Day off, or no weekdays configured |
| `before` | 12 | Before the shift |
| `far` | 26 | Working, 4 hours or more left |
| `mid` | 24 | 2–4 hours |
| `hour` | 22 | 1–2 hours |
| `minutes` | 20 | 10 minutes to 1 hour |
| `final` | 18 | Last 10 minutes |
| `off` | 12 | Just finished |
| `late` | 8 | More than 4 hours after the shift (late night) |
| `break` | 10 | During a break (lunch, dinner, …) |
| `night` | 18 | Still working between 21:00 and 06:00 |

## Weekday tone (weekday daytime)

`WEEKDAY_QUOTES`: 14 lines each, Monday through Friday, shifting with the week:

| Day | Tone |
| --- | --- |
| Monday | Slow start, a little self-deprecating (boot the brain first) |
| Tuesday | Steady, one thing at a time |
| Wednesday | Halfway, a bit literary (the week open to the middle page) |
| Thursday | Looking toward Friday |
| Friday | Light, leave on time |

`workingQuote` prefers that day’s set on a **weekday, in the daytime, with at least 1 hour left**, and rotates by the minute. Otherwise the old path stays: 21:00–06:00 uses `night` (the late tone is not split by weekday), a weekend or a missing weekday pool uses `far` / `mid` / `hour`, and less than 1 hour left uses `minutes` / `final` (the closing context wins over the weekday tone).

The tone is **light and a little literary**, not sharp, so it sits next to the other 182 lines. Each line still ends with one emoji. Existing emoji were not changed when the pools grew.

## Picking order

`workingQuote(remain:now:)`: the hour first (late night takes `night`) → weekday daytime and `remain >= 3600` takes `WEEKDAY_QUOTES[weekday]` → otherwise `far / mid / hour / minutes / final` by time remaining. `computeState` uses `break` during a break, `late` more than 4 hours after the shift, `rest` on a day off, and `before` before the shift. Every branch goes through `pick`. No branch is a single hard-coded line.

## Style (keep this when you add or remove lines)

The Chinese pool:

- Chinese, one sentence, about 15–25 characters, so it fits in two lines on the panel
- Spread the working-time topics: meetings, requests, code, mail, commits, drowsiness, water, wrapping up, slacking. Don’t let several lines in a row say the same thing
- Mild humor about work. Not oily, not a pep talk, not a push to grind
- One emoji at the end, not a pile
- Use 「」 for quotation marks, so a half-width `"` does not break the Swift string
- No specific clock time, weekday, person’s name, or company name

The English pool mirrors those categories, counts, and that tone: one short sentence, one emoji, no names or clock times. Keep the two pools the same length.

## How to add or remove a line

Edit `quotesEN` / `weekdayQuotesEN` in `Sources/Model/Quotes.swift`, and `quotesZH` / `weekdayQuotesZH` in `Sources/Model/Time.swift`. Keep the counts aligned. Then run `./build.sh`. `--selftest` covers both languages and checks “11 categories, at least 5 lines each”, “every slot returns a non-empty line”, “night and daytime use different pools”, and “a break comes from the break pool”. Don’t delete a category key (`workingQuote` / `computeState` force-unwrap). A new category means updating the picker too.

## Related

While the app is hidden, the panel is hidden, so no quote is shown. Overview does not show a quote. Only the floating panel does.
