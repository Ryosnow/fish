// 天气数据与展示纯函数（不含网络请求，便于自测）

import Foundation

struct Weather: Equatable {
    var temperature: Double
    var code: Int                 // WMO weather code
    var city: String
    var high: Double?
    var low: Double?

    var symbolName: String { weatherSymbol(code) }
    var text: String { weatherText(self) }
}

/// WMO weather code → SF Symbol（保持黑白灰风格，不用 emoji）
func weatherSymbol(_ code: Int) -> String {
    switch code {
    case 0: return "sun.max.fill"
    case 1, 2: return "cloud.sun.fill"
    case 3: return "cloud.fill"
    case 45, 48: return "cloud.fog.fill"
    case 51...57: return "cloud.drizzle.fill"
    case 61...67, 80...82: return "cloud.rain.fill"
    case 71...77, 85, 86: return "cloud.snow.fill"
    case 95, 96, 99: return "cloud.bolt.rain.fill"
    default: return "cloud.fill"
    }
}

func weatherDescription(_ code: Int) -> String {
    switch code {
    case 0: return "晴"
    case 1: return "晴间多云"
    case 2: return "多云"
    case 3: return "阴"
    case 45, 48: return "雾"
    case 51...57: return "毛毛雨"
    case 61...67: return "雨"
    case 80...82: return "阵雨"
    case 71...77, 85, 86: return "雪"
    case 95, 96, 99: return "雷雨"
    default: return "多云"
    }
}

/// 总览主文案（大字）与副文案（可多行）
func weatherPrimary(_ w: Weather) -> String {
    "\(Int(w.temperature.rounded()))° \(weatherDescription(w.code))"
}

func weatherSecondary(_ w: Weather) -> String {
    let city = w.city.isEmpty ? "当前位置" : w.city
    if let hi = w.high, let lo = w.low {
        return "\(city)（\(Int(lo.rounded()))–\(Int(hi.rounded()))°）"
    }
    return city
}

func weatherText(_ w: Weather) -> String {
    weatherPrimary(w) + " · " + weatherSecondary(w)
}

func weatherTooltip(_ w: Weather) -> String { "今天 " + weatherText(w) }
