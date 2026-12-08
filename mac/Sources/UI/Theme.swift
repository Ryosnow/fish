// 语义色、动态深浅配色与主题映射

import Foundation
import AppKit
import SwiftUI

extension Notification.Name {
    static let owOpenSettings = Notification.Name("com.rumor.offwork-countdown.openSettings")
}

func preferredScheme(_ theme: Int) -> ColorScheme? {
    if theme == 1 { return .dark }
    if theme == 2 { return .light }
    return nil
}

func nsAppearance(_ theme: Int) -> NSAppearance? {
    if theme == 1 { return NSAppearance(named: .darkAqua) }
    if theme == 2 { return NSAppearance(named: .aqua) }
    return nil
}

/// 设置窗口顶栏 Tab 枚举（与 AppKit NSToolbar `.preference` 一一对应）
enum SettingsTab: Int, CaseIterable, Identifiable {
    case general = 0
    case schedule = 1
    case rules = 2
    case week = 3
    case display = 4

    var id: Int { rawValue }

    var symbolName: String {
        switch self {
        case .general: return "gearshape"
        case .schedule: return "clock"
        case .rules: return "calendar"
        case .week: return "chart.bar"
        case .display: return "eye"
        }
    }

    var title: String {
        switch self {
        case .general: return L10n.t("General", "通用")
        case .schedule: return L10n.t("Schedule", "作息")
        case .rules: return L10n.t("Rules", "规则")
        case .week: return L10n.t("Week", "周进度")
        case .display: return L10n.t("Display", "显示")
        }
    }

    var toolbarIdentifier: NSToolbarItem.Identifier {
        NSToolbarItem.Identifier("settings.tab.\(rawValue)")
    }
}

struct RGB {
    var r: Double, g: Double, b: Double

    init(_ r: Double, _ g: Double, _ b: Double) {
        self.r = min(max(r, 0), 1); self.g = min(max(g, 0), 1); self.b = min(max(b, 0), 1)
    }

    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        if s.count == 6, let v = UInt32(s, radix: 16) {
            self.init(Double((v >> 16) & 0xFF) / 255,
                      Double((v >> 8) & 0xFF) / 255,
                      Double(v & 0xFF) / 255)
        } else {
            self.init(0.486, 0.576, 0.659) // 默认雾蓝 #7C93A8
        }
    }

    init(_ color: Color) {
        if let cg = color.cgColor,
           let ns = NSColor(cgColor: cg)?.usingColorSpace(.deviceRGB) {
            self.init(Double(ns.redComponent), Double(ns.greenComponent), Double(ns.blueComponent))
        } else {
            self.init(hex: "#7C93A8")
        }
    }

    var color: Color { Color(red: r, green: g, blue: b) }

    var hex: String {
        String(format: "#%02X%02X%02X", UInt32(r * 255), UInt32(g * 255), UInt32(b * 255))
    }

}

/// apple.com 官网风格的克制配色：近黑 / 次要灰 / 官网蓝 + 低饱和金属色，纯色无渐变。
/// 每色都有浅色、深色两套值（官网深色模式会把文字反相），两种外观下都保证可读。
/// 索引 0-4 保持不变以兼容旧设置。
func appleColor(light: String, dark: String) -> Color {
    Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
        let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        let c = RGB(hex: isDark ? dark : light)
        return NSColor(srgbRed: CGFloat(c.r), green: CGFloat(c.g),
                       blue: CGFloat(c.b), alpha: 1)
    }))
}

/// 界面语义色：浅色 / 深色两套值，贴近 macOS 原生设置与简洁弹窗
enum PanelColor {
    static let background = appleColor(light: "#FFFFFF", dark: "#242426")
    static let window     = appleColor(light: "#F5F5F7", dark: "#1E1E20")
    static let card       = appleColor(light: "#FFFFFF", dark: "#2C2C2E")
    static let secondary  = appleColor(light: "#6E6E73", dark: "#98989D")
    static let border     = Color.primary.opacity(0.08)
}

/// 固定主色：近黑（浅色）/ 近白（深色），与设置面板一样走系统黑白灰，不再提供配色自定义。
func paletteColor(_ p: Prefs) -> Color { Color.primary }


