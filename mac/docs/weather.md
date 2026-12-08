[中文](zh-CN/天气.md)

# Weather (optional, plan A)

> **Current implementation.** Architecture: [ARCHITECTURE.md](../ARCHITECTURE.md).
> Source: `Sources/Model/Weather.swift`, `Sources/App/WeatherService.swift`, `Sources/UI/MenuView.swift` (today), `Sources/UI/SettingsView.swift` (the switch), `Sources/App/AppDelegate.swift`.

## Principle

The app was “offline, no network, no data collection.” Weather is the **only exception**: off by default, and it goes online only after you turn it on and type a city. No location permission, no account, no API key. On failure it shows nothing. Everything else still works offline.

- **Source**: Open-Meteo (geocoding + forecast), no key
- **City**: typed in settings (for example `深圳`). The first request geocodes it to coordinates and caches them in memory. No automatic location, so there is no permission prompt
- **Privacy**: only the city name and the coordinates go to `open-meteo.com`. No local data is uploaded. The request does expose your IP (an approximate location). This doc says so
- **Refresh**: every 30 minutes. Disk cache is off (`urlCache = nil`) so Cache.db stays quiet

Weather phrases follow the system language. The city string is whatever you typed.

## Model (`Model/Weather.swift`)

```swift
struct Weather: Equatable {
    var temperature: Double
    var code: Int        // WMO weather code
    var city: String
    var high: Double?
    var low: Double?
    var symbolName: String { weatherSymbol(code) }
    var text: String { weatherText(self) }
}
```

Pure functions: `weatherSymbol(_:)` (WMO code → SF Symbol, still black / white / gray, **no emoji**), `weatherDescription(_:)` (Clear / Cloudy / Drizzle / Thunderstorm, …), `weatherPrimary(_:)` (`26° Drizzle`), `weatherSecondary(_:)` (`深圳 (23–28°)`), `weatherText(_:)` (both, `26° Drizzle · 深圳 (23–28°)`), `weatherTooltip(_:)` (`Today 26° Drizzle · 深圳 (23–28°)`). Chinese uses the matching phrases (`晴` / `多云` / `毛毛雨` / `雷雨`, and `今天`).

`Prefs` gained `weatherEnabled` (default `false`) and `weatherCity` (default empty), decoded with `decodeIfPresent`.

## Data flow

```
Settings: turn on weather and type a city
  → Store.prefs didSet → syncWeather()
  → WeatherService.start(city:)
  → geocoding-api.open-meteo.com/v1/search (city → coordinates, once per city change)
  → api.open-meteo.com/v1/forecast (current=temperature_2m,weather_code + daily high/low, timezone=auto, forecast_days=1)
  → Weather → @Published weather → Store.weather
  → one line on Today + the menu-bar hover tooltip
```

Every 30 minutes `WeatherService` refetches the forecast with the cached coordinates. A new city geocodes again. Failure, no city, or the switch off → `weather = nil`. The UI shows no weather (**no error, the countdown is not interrupted**).

## Interface

| Where | Behavior |
| --- | --- |
| **Today** | Under the title, two lines: a 26pt SF Symbol, 18pt medium primary text (`26° Drizzle`), and a `.subheadline` secondary line (`深圳 (23–28°)`). Both may wrap (`lineLimit` + `fixedSize(vertical: true)`) |
| **Menu-bar hover** | The tooltip appends today’s weather between the status title and the click hint, for example `Today 26° Drizzle · 深圳 (23–28°)`. Both the ring style and the text styles do this |
| **Settings** | A Weather card: the switch, a city field (written only when you press Apply, so it does not request on every keystroke), and the current weather or “Loading…” |
| **Floating panel** | No weather line. Today and the hover were the request |

## Checks

- The two API payloads matched the code for Shenzhen (`26.2°`, code `53`, high `28.2`, low `23.4`)
- An end-to-end request from the built binary succeeded: `weather ok: 26° 毛毛雨 · 深圳（23–28°）`
- `--selftest` has 98 checks, including WMO mapping, copy format, primary and secondary lines, the hover line, and old saves
- An offscreen render of Overview with the larger two-line weather block is complete, and the bottom bar is visible
