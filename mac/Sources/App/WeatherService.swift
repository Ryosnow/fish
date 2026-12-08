// 天气服务：Open-Meteo 免费 API（无需账号 / API key / 定位权限），设置里手填城市名
// 只发送城市名与经纬度，不上传任何本地数据；失败时静默降级，不影响离线功能

import Foundation
import Combine

final class WeatherService: ObservableObject {
    @Published private(set) var weather: Weather?

    private lazy var session: URLSession = {
        let c = URLSessionConfiguration.default
        c.urlCache = nil   // 不使用磁盘缓存，避免沙箱 / 命令行下的 Cache.db 噪音
        return URLSession(configuration: c)
    }()
    private var timer: Timer?
    private var city: String = ""
    private var coords: (lat: Double, lon: Double)?

    func start(city: String) {
        guard !city.isEmpty else { stop(); return }
        guard city != self.city || timer == nil else { return }
        self.city = city
        coords = nil
        weather = nil
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1800, repeats: true) { [weak self] _ in
            self?.refresh()
        }
        refresh()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        city = ""
        coords = nil
        weather = nil
    }

    private func refresh() {
        let target = city
        guard !target.isEmpty else { return }
        if let c = coords {
            fetch(lat: c.lat, lon: c.lon, city: target)
            return
        }
        geocode(target) { [weak self] lat, lon in
            guard let self = self, self.city == target, let lat = lat, let lon = lon else { return }
            DispatchQueue.main.async {
                guard self.city == target else { return }
                self.coords = (lat, lon)
                self.fetch(lat: lat, lon: lon, city: target)
            }
        }
    }

    /// 城市名 → 经纬度（只在城市变化或重启后请求一次）
    private func geocode(_ city: String, done: @escaping (Double?, Double?) -> Void) {
        guard var c = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search") else {
            done(nil, nil); return
        }
        c.queryItems = [
            URLQueryItem(name: "name", value: city),
            URLQueryItem(name: "count", value: "1"),
            URLQueryItem(name: "language", value: "zh"),
            URLQueryItem(name: "format", value: "json")
        ]
        guard let url = c.url else { done(nil, nil); return }
        session.dataTask(with: url) { data, _, _ in
            guard let data = data,
                  let j = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let r = (j["results"] as? [[String: Any]])?.first,
                  let lat = r["latitude"] as? Double, let lon = r["longitude"] as? Double
            else { done(nil, nil); return }
            done(lat, lon)
        }.resume()
    }

    private func fetch(lat: Double, lon: Double, city: String) {
        guard var c = URLComponents(string: "https://api.open-meteo.com/v1/forecast") else { return }
        c.queryItems = [
            URLQueryItem(name: "latitude", value: String(lat)),
            URLQueryItem(name: "longitude", value: String(lon)),
            URLQueryItem(name: "current", value: "temperature_2m,weather_code"),
            URLQueryItem(name: "daily", value: "temperature_2m_max,temperature_2m_min"),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "forecast_days", value: "1")
        ]
        guard let url = c.url else { return }
        session.dataTask(with: url) { [weak self] data, _, err in
            guard err == nil, let data = data,
                  let j = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let cur = j["current"] as? [String: Any],
                  let temp = cur["temperature_2m"] as? Double,
                  let code = cur["weather_code"] as? Int
            else { return }
            let daily = j["daily"] as? [String: Any]
            let hi = (daily?["temperature_2m_max"] as? [Double])?.first
            let lo = (daily?["temperature_2m_min"] as? [Double])?.first
            let w = Weather(temperature: temp, code: code, city: city, high: hi, low: lo)
            DispatchQueue.main.async {
                guard let self = self, self.city == city else { return }
                self.weather = w
            }
        }.resume()
    }
}
