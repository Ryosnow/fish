[中文](zh-CN/README.md)

# Module docs

These files describe the **current implementation**, not old plans. When you change the code, update the matching doc.

| Doc | Topic | Source |
| --- | --- | --- |
| [Menu bar ring](menu-bar-ring.md) | Shape map, four-step dot, percent, system `NSStatusBarButton` highlight and fallback | `Sources/MenuBar/`, `Sources/App/AppDelegate.swift` |
| [Interface and accessibility](interface.md) | Black / white / gray, 4-tab panel, system checkboxes, white panel, Dynamic Type, launch-at-login sync | `Sources/UI/`, `Sources/App/Store.swift` |
| [Project structure](structure.md) | 19 Swift files, dependency rules, `main.swift`, build, persistence | `Sources/`, `build.sh` |
| [Schedule rules](schedule.md) | Presets, weekday rules, a today-only override, and priority | `Sources/Model/`, `Sources/UI/MenuView.swift`, `Sources/UI/SettingsView.swift` |
| [Week progress](week-progress.md) | Today vs this week, automatic weekly total, manual override, the Week tab | `Sources/Model/Time.swift`, `Sources/MenuBar/Ring.swift` |
| [Breaks](breaks.md) | Any number of spans that don’t count (lunch, dinner, …), clip and merge, migration | `Sources/Model/`, `Sources/UI/SettingsView.swift` |
| [Quotes](quotes.md) | Rotating lines: 11 categories, 182 lines, plus 5 weekday tones; picking rules. English and Chinese | `Sources/Model/Quotes.swift`, `Sources/Model/Time.swift` |
| [Weather](weather.md) | Optional weather: typed city, Open-Meteo, Overview and hover, privacy and fallback | `Sources/App/WeatherService.swift` |
| [Maintenance](maintenance.md) | Handoff: location, build and release, structure, tests, pitfalls, the doc set | The whole project |

## How the docs fit together

| Question | Doc |
| --- | --- |
| Layers, data flow, lifecycle, decisions, debt | [ARCHITECTURE.md](../ARCHITECTURE.md) |
| Build commands, layout, implementation notes, defaults | [README.md](../README.md) |
| Module detail | The 9 docs in this directory |
| Versions and timeline | [CHANGELOG.md](../CHANGELOG.md) |
| Handoff and pitfalls | [Maintenance](maintenance.md) |
| How to use it, shortcuts | [User guide](../../USER_GUIDE.md) |

Dated design plans (`-design.md`) were folded into these docs and into `ARCHITECTURE.md` §13. They are not kept separately. The timeline is `CHANGELOG.md`.
