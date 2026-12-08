// 菜单面板：展示今日状态、快速调整今日下班时间，以及隐身/设置/退出入口

import AppKit
import SwiftUI

struct MenuView: View {
    @EnvironmentObject var store: Store

    @ScaledMetric(relativeTo: .largeTitle) private var overviewDigits: CGFloat = 38
    @ScaledMetric(relativeTo: .title3) private var pctSize: CGFloat = 18
    @State private var todayEnd = dateFromHHMM("18:00")

    private func todaySourceShort(_ now: Date, _ p: Prefs) -> String {
        if p.dateOverrides[dayKey(now)] != nil {
            return L10n.t("Today only", "今日临时")
        }
        let w = Calendar.current.component(.weekday, from: now) - 1
        if p.weekdayRules[String(w)] != nil {
            return L10n.t("Weekly rule", "每周规则")
        }
        return L10n.t("Default", "默认作息")
    }

    var body: some View {
        let st = store.state
        let color = paletteColor(store.prefs)
        return VStack(spacing: 0) {
            if let err = store.timeError {
                errorBanner(err)
            }

            VStack(alignment: .leading, spacing: 14) {
                headerRow(st: st)

                if let w = store.weather {
                    weatherRow(w)
                }

                countdownBlock(st: st, color: color)

                Divider()

                todayAdjustSection
            }
            .padding(16)

            Divider()

            HStack(spacing: 8) {
                Button(store.isStealth ? L10n.t("Show again", "恢复显示") : L10n.t("Hide now", "立即隐身")) {
                    store.toggleStealth()
                }
                .help(L10n.t("Shortcut: ⌃⌥⌘H", "快捷键：⌃⌥⌘H"))

                Spacer()

                Button(L10n.t("Settings…", "设置…")) {
                    NotificationCenter.default.post(name: .owOpenSettings, object: nil)
                }
                Button(L10n.t("Quit", "退出")) {
                    NSApp.terminate(nil)
                }
            }
            .font(.body)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .frame(width: 320)
        .background(PanelColor.background)
        .preferredColorScheme(preferredScheme(store.prefs.theme))
        .onAppear {
            todayEnd = dateFromHHMM(schedule(for: store.now, store.prefs).end)
        }
    }

    private func errorBanner(_ err: String) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.circle.fill").imageScale(.small)
                Text(err).font(.subheadline).lineLimit(2)
                Spacer(minLength: 4)
                Button {
                    store.timeError = nil
                } label: {
                    Image(systemName: "xmark").font(.caption)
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

    private func headerRow(st: CountdownState) -> some View {
        HStack(spacing: 7) {
            Circle()
                .fill(st.phase == .off ? Color.green : Color.accentColor)
                .frame(width: 7, height: 7)
            Text(st.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
            Spacer()
            Text("\(Calendar.current.component(.month, from: store.now))/\(Calendar.current.component(.day, from: store.now))")
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(PanelColor.secondary)
        }
    }

    private func weatherRow(_ w: Weather) -> some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: w.symbolName)
                .font(.system(size: 22))
                .foregroundStyle(.primary)
                .frame(width: 28, alignment: .center)
            VStack(alignment: .leading, spacing: 1) {
                Text(weatherPrimary(w))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                Text(weatherSecondary(w))
                    .font(.caption)
                    .foregroundStyle(PanelColor.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(PanelColor.window)
        )
    }

    private func countdownBlock(st: CountdownState, color: Color) -> some View {
        let progress = displayProgress(store.now, store.prefs, st)
        return VStack(alignment: .leading, spacing: 6) {
            DigitsText(st: st, size: overviewDigits, color: color)

            Text(st.label)
                .font(.caption)
                .foregroundStyle(PanelColor.secondary)

            HStack(spacing: 10) {
                ProgressBar(value: progress, color: Color.accentColor)
                Text(menuPercentText(progress: progress, isStealth: false,
                                     weekMode: store.prefs.progressMode == 1) ?? "")
                    .font(.system(size: pctSize, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
                    .frame(minWidth: 56, alignment: .trailing)
            }
            .padding(.top, 2)

            Text(st.sub)
                .font(.caption)
                .foregroundStyle(PanelColor.secondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            if store.prefs.progressMode == 1 {
                Text(L10n.t("Scope: this week · Floating panel shows today", "口径：本周 · 悬浮窗始终显示当日"))
                    .font(.caption)
                    .foregroundStyle(PanelColor.secondary)
            }
        }
    }

    private var todayAdjustSection: some View {
        let end = schedule(for: store.now, store.prefs).end
        let overridden = store.prefs.dateOverrides[dayKey(store.now)] != nil
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Text(L10n.t("Off work today", "今天下班时间"))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                Spacer()
                Text(todaySourceShort(store.now, store.prefs))
                    .font(.caption)
                    .foregroundStyle(PanelColor.secondary)
                Text(end)
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
            }

            HStack(spacing: 8) {
                settingsClock($todayEnd)
                Button(L10n.t("Apply", "应用")) {
                    let s = schedule(for: store.now, store.prefs)
                    store.setTodaySchedule(DaySchedule(s.start, hhmmString(todayEnd)))
                }

                Spacer(minLength: 0)

                if !store.prefs.schedules.isEmpty {
                    Menu(L10n.t("Preset", "方案")) {
                        ForEach(store.prefs.schedules) { s in
                            Button("\(s.name) (\(s.end))") {
                                store.setTodaySchedule(s.schedule)
                            }
                        }
                    }
                    .fixedSize()
                }

                if overridden {
                    Button(L10n.t("Reset", "恢复")) {
                        store.clearTodayOverride()
                    }
                }
            }
        }
    }
}
