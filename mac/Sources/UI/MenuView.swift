// 菜单面板：只放今天的状态。设置在单独窗口里。

import AppKit
import SwiftUI

struct MenuView: View {
    @EnvironmentObject var store: Store

    @ScaledMetric(relativeTo: .largeTitle) private var overviewDigits: CGFloat = 40
    @ScaledMetric(relativeTo: .title3) private var pctSize: CGFloat = 20
    @State private var todayEnd = dateFromHHMM("18:00")

    private func todaySourceText(_ now: Date, _ p: Prefs) -> String {
        if p.dateOverrides[dayKey(now)] != nil {
            return L10n.t("Adjusted for today only", "今天已临时调整，不影响其它日期")
        }
        let w = Calendar.current.component(.weekday, from: now) - 1
        if p.weekdayRules[String(w)] != nil {
            return L10n.t("From the weekly rule", "来自每周规则，自动生效")
        }
        return L10n.t("Using the default hours", "跟随全局默认作息")
    }

    var body: some View {
        let st = store.state
        let color = paletteColor(store.prefs)
        return VStack(spacing: 0) {
            if let err = store.timeError {
                errorBanner(err)
            }

            ScrollView(.vertical, showsIndicators: false) {
                todayPage(st: st, color: color)
                    .padding(16)
                    .frame(width: 298, alignment: .leading)
            }

            Divider()

            HStack(spacing: 8) {
                Button(store.isStealth ? L10n.t("Show again", "恢复显示") : L10n.t("Hide now", "立即隐身")) {
                    store.toggleStealth()
                }
                Spacer()
                Button(L10n.t("Settings…", "设置…")) {
                    NotificationCenter.default.post(name: .owOpenSettings, object: nil)
                }
                Button(L10n.t("Quit", "退出")) { NSApp.terminate(nil) }
            }
            .font(.body)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .frame(width: 330, height: 480)
        .background(PanelColor.background)
        .preferredColorScheme(preferredScheme(store.prefs.theme))
    }

    private func errorBanner(_ err: String) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.circle.fill").imageScale(.small)
                Text(err).font(.body).lineLimit(2)
                Spacer(minLength: 4)
                Button {
                    store.timeError = nil
                } label: {
                    Image(systemName: "xmark").font(.body)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.t("Dismiss", "关闭提示"))
            }
            .foregroundStyle(.red)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.red.opacity(0.06))
            Divider()
        }
    }

    private func todayPage(st: CountdownState, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(st.title).font(.subheadline.weight(.semibold))
                Spacer()
                Text("\(Calendar.current.component(.month, from: store.now))/\(Calendar.current.component(.day, from: store.now))")
                    .font(.caption)
                    .foregroundStyle(PanelColor.secondary)
            }

            if let w = store.weather {
                HStack(alignment: .center, spacing: 10) {
                    Image(systemName: w.symbolName)
                        .font(.system(size: 26))
                        .foregroundStyle(.primary)
                        .frame(width: 32, alignment: .center)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(weatherPrimary(w))
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(weatherSecondary(w))
                            .font(.subheadline)
                            .foregroundStyle(PanelColor.secondary)
                            .lineLimit(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
            }

            DigitsText(st: st, size: overviewDigits, color: color)
            Text(st.label)
                .font(.caption)
                .foregroundStyle(PanelColor.secondary)

            let progress = displayProgress(store.now, store.prefs, st)
            HStack(spacing: 10) {
                ProgressBar(value: progress, color: color)
                Text(menuPercentText(progress: progress, isStealth: false,
                                     weekMode: store.prefs.progressMode == 1) ?? "")
                    .font(.system(size: pctSize, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(color)
                    .frame(minWidth: 60, alignment: .trailing)
            }
            Text(st.sub)
                .font(.caption)
                .foregroundStyle(PanelColor.secondary)
                .lineLimit(2)
            if store.prefs.progressMode == 1 {
                Text(L10n.t("Scope: this week. The floating panel still shows today.", "进度口径：本周 · 悬浮窗仍显示当日进度"))
                    .font(.caption)
                    .foregroundStyle(PanelColor.secondary)
            }

            todayCard
            Text(L10n.t("⌃⌥⌘H hides or shows. Right-click the menu bar for the menu.", "⌃⌥⌘H 一键隐身 / 恢复 · 右键菜单栏可打开菜单"))
                .font(.caption)
                .foregroundStyle(PanelColor.secondary)
        }
        .onAppear {
            todayEnd = dateFromHHMM(schedule(for: store.now, store.prefs).end)
        }
    }

    private var todayCard: some View {
        let end = schedule(for: store.now, store.prefs).end
        let overridden = store.prefs.dateOverrides[dayKey(store.now)] != nil
        return SettingsCard(L10n.t("Off work today", "今天下班时间")) {
            SettingRow(L10n.t("Ends", "下班")) {
                Text(end).font(.body).monospacedDigit()
            }
            CardSeparator()
            SettingRow(L10n.t("Custom", "自定义")) {
                settingsClock($todayEnd)
            }
            HStack {
                Spacer()
                Button(L10n.t("Apply", "应用")) {
                    let s = schedule(for: store.now, store.prefs)
                    store.setTodaySchedule(DaySchedule(s.start, hhmmString(todayEnd)))
                }
            }
            .padding(.bottom, 6)
            if !store.prefs.schedules.isEmpty {
                CardSeparator()
                SettingRow(L10n.t("Preset", "方案")) {
                    Menu(L10n.t("Apply", "应用")) {
                        ForEach(store.prefs.schedules) { s in
                            Button(s.name) { store.setTodaySchedule(s.schedule) }
                        }
                    }
                    .menuStyle(.borderlessButton)
                }
            }
            if overridden {
                CardSeparator()
                HStack {
                    Spacer()
                    Button(L10n.t("Use the rule", "恢复规则")) { store.clearTodayOverride() }
                }
                .padding(.vertical, 6)
            }
            Text(todaySourceText(store.now, store.prefs))
                .settingsSecondary()
                .padding(.bottom, 8)
        }
    }
}
