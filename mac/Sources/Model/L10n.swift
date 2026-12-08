// swiftc 打包，没有 String Catalog。英文是源语言。
// Prefs.language：0 跟随系统（首选语言以 zh 开头则中文），1 英文，2 中文。

import Foundation

enum L10n {
    enum Lang { case en, zh }

    static var lang: Lang = {
        (Locale.preferredLanguages.first ?? "en").hasPrefix("zh") ? .zh : .en
    }()

    /// 按偏好切换界面语言。0 重新读取系统首选语言。
    static func apply(_ pref: Int) {
        switch pref {
        case 1: lang = .en
        case 2: lang = .zh
        default:
            lang = (Locale.preferredLanguages.first ?? "en").hasPrefix("zh") ? .zh : .en
        }
    }

    static func t(_ en: String, _ zh: String) -> String {
        lang == .zh ? zh : en
    }

    /// 0 = 周日 … 6 = 周六。七日按钮用单字，避免英文撑破一行。
    static func weekdayMark(_ index: Int) -> String {
        let zh = ["日", "一", "二", "三", "四", "五", "六"]
        let en = ["S", "M", "T", "W", "T", "F", "S"]
        let i = min(max(index, 0), 6)
        return lang == .zh ? zh[i] : en[i]
    }

    static func weekdayName(_ index: Int) -> String {
        let zh = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
        let en = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        let i = min(max(index, 0), 6)
        return lang == .zh ? zh[i] : en[i]
    }
}
