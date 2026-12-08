// 设置与弹窗通用组件：原生 macOS 分区、列表容器、复选框行与表单控件

import SwiftUI

/// 行间细分隔线
struct CardSeparator: View {
    var body: some View {
        Rectangle()
            .fill(PanelColor.border)
            .frame(height: 1)
    }
}

/// 无边框分区（参考 macOS 原生设置：标题 + 均匀间距内容 + 可选底部分隔线）
struct SettingsSection<Content: View>: View {
    let title: String
    var showDivider: Bool = true
    let content: Content

    init(_ title: String, showDivider: Bool = true, @ViewBuilder content: () -> Content) {
        self.title = title
        self.showDivider = showDivider
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(PanelColor.secondary)

            VStack(alignment: .leading, spacing: 14) {
                content
            }

            if showDivider {
                Divider()
                    .padding(.top, 6)
            }
        }
    }
}

/// 轻量内嵌卡片容器：仅用于列表项或汇总指标，避免全页卡片嵌套堆砌
struct SettingsInsetCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content
        }
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(PanelColor.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(PanelColor.border, lineWidth: 1)
        )
    }
}

/// 兼容旧命名：用于需要轻量卡片包裹的区域
struct SettingsCard<Content: View>: View {
    let title: String
    let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(PanelColor.secondary)
                .padding(.leading, 2)

            SettingsInsetCard {
                content
            }
        }
    }
}

/// macOS 原生复选框：标题 + 缩进说明（参考图 1 / 图 3 样式）
struct CheckRow: View {
    let title: String
    var subtitle: String? = nil
    @Binding var isOn: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle(isOn: $isOn) {
                Text(title)
                    .font(.body)
                    .foregroundStyle(.primary)
            }
            .toggleStyle(.checkbox)

            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(PanelColor.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, 20)
            }
        }
    }
}

/// 标准设置行：左侧标题 + 可选说明，右侧控件居中对齐（参考图 1 / 图 3 样式）
struct SettingControlRow<Trailing: View>: View {
    let title: String
    var subtitle: String? = nil
    let trailing: Trailing

    init(_ title: String, subtitle: String? = nil, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing()
    }

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.body)
                    .foregroundStyle(.primary)
                if let subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(PanelColor.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 12)
            trailing
        }
    }
}

/// 紧凑单行键值（用于统计表或弹窗行）
struct SettingRow<Trailing: View>: View {
    let title: String
    let trailing: Trailing

    init(_ title: String, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.body)
                .lineLimit(1)
            Spacer(minLength: 8)
            trailing
        }
        .padding(.vertical, 9)
    }
}

/// 快捷键徽章（参考图 1 右下角样式）
struct ShortcutBadge: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.body)
            .tracking(1)
            .foregroundStyle(.primary)
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(PanelColor.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .stroke(PanelColor.border, lineWidth: 1)
            )
    }
}

extension Text {
    func settingsSecondary() -> some View {
        font(.subheadline)
            .foregroundStyle(PanelColor.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

func settingsClock(_ date: Binding<Date>) -> some View {
    DatePicker("", selection: date, displayedComponents: .hourAndMinute)
        .labelsHidden()
        .font(.body)
        .fixedSize()
}
