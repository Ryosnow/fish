// 设置窗口：比菜单面板宽，配置按卡片铺开，字号与系统控件一致

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: Store

    private let dayOrder = [1, 2, 3, 4, 5, 6, 0]
    @State private var pickedDate = Date()
    @State private var newScheduleName = ""
    @State private var newScheduleStart = dateFromHHMM("09:00")
    @State private var newScheduleEnd = dateFromHHMM("18:00")
    @State private var newRuleWeekday = 1
    @State private var newRuleScheduleId = ""
    @State private var newRuleStart = dateFromHHMM("09:00")
    @State private var newRuleEnd = dateFromHHMM("18:00")
    @State private var newBreakName = ""
    @State private var newBreakStart = dateFromHHMM("12:00")
    @State private var newBreakEnd = dateFromHHMM("13:00")
    @State private var weatherCityInput = ""

    var body: some View {
        let color = paletteColor(store.prefs)
        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let err = store.timeError {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.circle.fill")
                        Text(err).lineLimit(3)
                        Spacer(minLength: 4)
                        Button {
                            store.timeError = nil
                        } label: {
                            Image(systemName: "xmark")
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L10n.t("Dismiss", "关闭提示"))
                    }
                    .font(.body)
                    .foregroundStyle(.red)
                }
                languageCard
                hoursCard(color: color)
                breaksCard
                weekCard(color: color)
                menuCard
                panelCard
                weatherCard
                presetsCard
                rulesCard
                datesCard
                systemCard
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(.body)
        .background(PanelColor.background)
        .preferredColorScheme(preferredScheme(store.prefs.theme))
    }

    private var languageCard: some View {
        SettingsCard(L10n.t("Language", "语言")) {
            Picker("", selection: $store.prefs.language) {
                Text(L10n.t("System", "系统")).tag(0)
                Text("English").tag(1)
                Text("中文").tag(2)
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .font(.body)
            .padding(.vertical, 10)
            .accessibilityLabel(L10n.t("Language", "语言"))
        }
    }

    private func hoursCard(color: Color) -> some View {
        SettingsCard(L10n.t("Hours", "作息")) {
            HStack(spacing: 16) {
                SettingRow(L10n.t("Start", "上班")) {
                    settingsClock(Binding(
                        get: { dateFromHHMM(store.prefs.start) },
                        set: { store.setStart(hhmmString($0)) }
                    ))
                }
                SettingRow(L10n.t("End", "下班")) {
                    settingsClock(Binding(
                        get: { dateFromHHMM(store.prefs.end) },
                        set: { store.setEnd(hhmmString($0)) }
                    ))
                }
            }
            if scheduleCrossesMidnight(for: store.now, store.prefs) {
                let todaySched = schedule(for: store.now, store.prefs)
                Text(L10n.t("Overnight: \(todaySched.start) → \(todaySched.end) next day", "跨零点班次：\(todaySched.start) → 次日 \(todaySched.end)"))
                    .settingsSecondary()
                    .padding(.bottom, 8)
            }
            CardSeparator()
            Text(L10n.t("Workdays", "工作日"))
                .padding(.top, 8)
            weekdayChips(color: color)
        }
    }

    private func weekdayChips(color: Color) -> some View {
        HStack(spacing: 8) {
            ForEach(dayOrder, id: \.self) { d in
                let on = store.prefs.workdays.contains(d)
                Button {
                    store.toggleDay(d)
                } label: {
                    Text(L10n.weekdayMark(d))
                        .font(.body.weight(.medium))
                        .frame(maxWidth: .infinity, minHeight: 32)
                        .background(on ? color : Color.primary.opacity(0.08))
                        .foregroundStyle(on ? Color.white : Color.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.weekdayName(d))
                .accessibilityValue(on ? L10n.t("Selected", "已选") : L10n.t("Not selected", "未选"))
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(.bottom, 10)
    }

    private var breaksCard: some View {
        SettingsCard(L10n.t("Unpaid breaks", "不计入工时的时段")) {
            let periods = store.prefs.breakPeriods
            if periods.isEmpty {
                Text(L10n.t("No breaks yet. Add lunch, dinner, or anything else that should not count.", "还没有休息段。可添加午休、晚饭等不计入工时的时段。"))
                    .settingsSecondary()
                    .padding(.vertical, 8)
            } else {
                ForEach(periods) { bp in
                    let i = periods.firstIndex(where: { $0.id == bp.id })!
                    HStack(spacing: 8) {
                        Toggle(isOn: Binding(
                            get: { store.prefs.breakPeriods[i].enabled },
                            set: { store.prefs.breakPeriods[i].enabled = $0 }
                        )) {
                            Text(bp.name).lineLimit(1)
                        }
                        .toggleStyle(.checkbox)
                        Spacer(minLength: 8)
                        settingsClock(Binding(
                            get: { dateFromHHMM(store.prefs.breakPeriods[i].start) },
                            set: { store.prefs.breakPeriods[i].start = hhmmString($0) }
                        ))
                        Text(L10n.t("to", "至")).foregroundStyle(PanelColor.secondary)
                        settingsClock(Binding(
                            get: { dateFromHHMM(store.prefs.breakPeriods[i].end) },
                            set: { store.prefs.breakPeriods[i].end = hhmmString($0) }
                        ))
                        Button {
                            store.removeBreakPeriod(id: bp.id)
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(PanelColor.secondary)
                        .accessibilityLabel(L10n.t("Delete \(bp.name)", "删除\(bp.name)"))
                    }
                    .padding(.vertical, 8)
                    if bp.id != periods.last?.id { CardSeparator() }
                }
                CardSeparator()
            }
            TextField(L10n.t("Name, e.g. Dinner", "名称，如 晚饭"), text: $newBreakName)
                .textFieldStyle(.roundedBorder)
            HStack(spacing: 16) {
                SettingRow(L10n.t("From", "从")) { settingsClock($newBreakStart) }
                SettingRow(L10n.t("To", "至")) { settingsClock($newBreakEnd) }
            }
            HStack {
                Spacer()
                Button(L10n.t("Add", "添加")) { addBreak() }
                    .disabled(newBreakName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.bottom, 10)
        }
    }

    private func addBreak() {
        let name = newBreakName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        store.addBreakPeriod(name: name, start: hhmmString(newBreakStart), end: hhmmString(newBreakEnd))
        newBreakName = ""
    }

    private func weekCard(color: Color) -> some View {
        let p = store.prefs
        let target = weekTargetSeconds(store.now, p)
        let worked = weekWorkedSeconds(store.now, p)
        let progress = weekProgress(store.now, p)
        return SettingsCard(L10n.t("Week", "本周")) {
            Picker("", selection: $store.prefs.progressMode) {
                Text(L10n.t("Today", "当日")).tag(0)
                Text(L10n.t("This week", "本周")).tag(1)
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .font(.body)
            .padding(.vertical, 10)
            .accessibilityLabel(L10n.t("Progress scope", "进度口径"))
            Text(L10n.t("The menu bar follows this. The floating panel always shows today.", "菜单栏按这里切换。悬浮窗始终显示当天。"))
                .settingsSecondary()
                .padding(.bottom, 8)
            CardSeparator()
            CheckRow(title: L10n.t("Set a fixed total", "手动指定固定工时"),
                     subtitle: L10n.t("Off: add up this week's schedule", "关闭时按本周作息规则自动求和"),
                     isOn: Binding(
                        get: { store.prefs.weeklyTargetHours != nil },
                        set: { store.prefs.weeklyTargetHours = $0 ? 45 : nil }
                     ))
            if let hours = p.weeklyTargetHours {
                Stepper(value: Binding(
                    get: { store.prefs.weeklyTargetHours ?? 45 },
                    set: { store.prefs.weeklyTargetHours = $0 }
                ), in: 1...80, step: 0.5) {
                    Text(L10n.t(String(format: "%.1f hr", hours), String(format: "%.1f 小时", hours)))
                        .monospacedDigit()
                }
                .padding(.bottom, 8)
            } else {
                Text(L10n.t("Automatic this week: \(String(format: "%.1f", target / 3600)) hr.", "本周自动合计 \(String(format: "%.1f", target / 3600)) 小时。"))
                    .settingsSecondary()
                    .padding(.bottom, 8)
            }
            CardSeparator()
            statRow(L10n.t("Worked", "累计净工时"), human(worked))
            CardSeparator()
            statRow(L10n.t("Target", "目标"), human(target))
            CardSeparator()
            statRow(L10n.t("Left", "剩余"), human(max(0, target - worked)))
            CardSeparator()
            statRow(L10n.t("Progress", "进度"), String(format: "%.1f%%", progress * 100))
            ProgressBar(value: progress, color: color)
                .padding(.bottom, 10)
        }
    }

    private func statRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).monospacedDigit()
        }
        .padding(.vertical, 8)
    }

    private var menuCard: some View {
        SettingsCard(L10n.t("Menu bar", "菜单栏")) {
            Picker("", selection: $store.prefs.menuStyle) {
                Text(L10n.t("Full", "完整")).tag(0)
                Text(L10n.t("Short", "精简")).tag(1)
                Text(L10n.t("Ring", "进度环")).tag(2)
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .font(.body)
            .padding(.vertical, 10)
            .accessibilityLabel(L10n.t("Menu bar style", "菜单栏样式"))
            CardSeparator()
            CheckRow(title: L10n.t("Show percent", "显示百分比"),
                     subtitle: L10n.t("Work progress beside the ring", "菜单栏显示工作进度百分比"),
                     isOn: $store.prefs.menuPercent)
            .disabled(store.prefs.menuStyle != 2)
        }
    }

    private var panelCard: some View {
        SettingsCard(L10n.t("Floating panel", "悬浮窗")) {
            CheckRow(title: L10n.t("Show panel", "显示悬浮窗"),
                     subtitle: L10n.t("Countdown window on the desktop", "在桌面上显示倒计时小窗"),
                     isOn: $store.prefs.showPanel)
            CardSeparator()
            CheckRow(title: L10n.t("Compact", "紧凑模式"),
                     subtitle: L10n.t("Countdown only. Hides progress and quotes", "只保留倒计时，隐藏进度与语录"),
                     isOn: $store.prefs.compact)
            CardSeparator()
            CheckRow(title: L10n.t("Always on top", "总在最前"),
                     subtitle: L10n.t("Keep the panel above other windows", "悬浮窗始终位于其他窗口之上"),
                     isOn: $store.prefs.alwaysOnTop)
            CardSeparator()
            Picker("", selection: $store.prefs.theme) {
                Text(L10n.t("Auto", "跟随系统")).tag(0)
                Text(L10n.t("Dark", "深色")).tag(1)
                Text(L10n.t("Light", "浅色")).tag(2)
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .font(.body)
            .padding(.vertical, 10)
            .accessibilityLabel(L10n.t("Theme", "主题"))
            CardSeparator()
            HStack(spacing: 12) {
                Text(L10n.t("Opacity", "透明度")).lineLimit(1)
                Slider(value: $store.prefs.panelOpacity, in: 0.4...1.0)
                Text("\(Int(store.prefs.panelOpacity * 100))%")
                    .monospacedDigit()
                    .frame(width: 48, alignment: .trailing)
            }
            .padding(.vertical, 8)
        }
    }

    private var weatherCard: some View {
        SettingsCard(L10n.t("Weather", "天气")) {
            CheckRow(title: L10n.t("Show weather", "显示天气"),
                     subtitle: L10n.t("Type a city. Open-Meteo, no other data uploaded", "手填城市，用 Open-Meteo 免费服务（不上传其它数据）"),
                     isOn: $store.prefs.weatherEnabled)
            HStack(spacing: 8) {
                TextField(L10n.t("City, e.g. Shenzhen", "城市，如 深圳"), text: $weatherCityInput)
                    .textFieldStyle(.roundedBorder)
                    .onAppear { weatherCityInput = store.prefs.weatherCity }
                Button(L10n.t("Apply", "应用")) {
                    store.prefs.weatherCity = weatherCityInput.trimmingCharacters(in: .whitespacesAndNewlines)
                }
                .disabled(!store.prefs.weatherEnabled)
            }
            .padding(.bottom, 10)
            if store.prefs.weatherEnabled, !store.prefs.weatherCity.isEmpty {
                if let w = store.weather {
                    HStack(spacing: 6) {
                        Image(systemName: w.symbolName)
                        Text(w.text).settingsSecondary()
                    }
                    .padding(.bottom, 10)
                } else {
                    Text(L10n.t("Loading…", "正在获取…"))
                        .settingsSecondary()
                        .padding(.bottom, 10)
                }
            }
        }
    }

    private var presetsCard: some View {
        SettingsCard(L10n.t("Presets", "作息方案")) {
            if store.prefs.schedules.isEmpty {
                Text(L10n.t("No presets yet. Add hours you reuse, then pick them for a weekday or for today.", "还没有方案。添加常用作息后，可绑到某一天或只用于今天。"))
                    .settingsSecondary()
                    .padding(.vertical, 8)
            } else {
                ForEach(store.prefs.schedules) { s in
                    HStack(spacing: 8) {
                        Text(s.name).lineLimit(1)
                        Spacer(minLength: 8)
                        Text("\(s.start)–\(s.end)").monospacedDigit()
                        Button {
                            store.removeSchedule(id: s.id)
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(PanelColor.secondary)
                        .accessibilityLabel(L10n.t("Delete preset \(s.name)", "删除方案 \(s.name)"))
                    }
                    .padding(.vertical, 8)
                }
                CardSeparator()
            }
            TextField(L10n.t("Name, e.g. Early out", "名称，如 早收工"), text: $newScheduleName)
                .textFieldStyle(.roundedBorder)
            HStack(spacing: 16) {
                SettingRow(L10n.t("Start", "上班")) { settingsClock($newScheduleStart) }
                SettingRow(L10n.t("End", "下班")) { settingsClock($newScheduleEnd) }
            }
            HStack {
                Spacer()
                Button(L10n.t("Add", "添加")) { addSchedule() }
                    .disabled(newScheduleName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.bottom, 10)
        }
    }

    private func addSchedule() {
        let name = newScheduleName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        store.addSchedule(name: name, start: hhmmString(newScheduleStart), end: hhmmString(newScheduleEnd))
        newScheduleName = ""
    }

    private var rulesCard: some View {
        SettingsCard(L10n.t("Weekly rules", "每周规则")) {
            let keys = store.prefs.weekdayRules.keys.sorted()
            if keys.isEmpty {
                Text(L10n.t("None yet. Pin a weekday to other hours. The rest use the default.", "未配置。可让某几天用另一套作息，其余跟随上面的默认时间。"))
                    .settingsSecondary()
                    .padding(.vertical, 8)
            } else {
                ForEach(keys, id: \.self) { k in
                    let rule = store.prefs.weekdayRules[k]!
                    HStack(spacing: 8) {
                        Text(L10n.weekdayName(Int(k) ?? 0))
                        Spacer()
                        Text("\(rule.start)–\(rule.end)").monospacedDigit()
                        Button {
                            store.removeWeekdayRule(Int(k) ?? 0)
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(PanelColor.secondary)
                        .accessibilityLabel(L10n.t("Delete the \(L10n.weekdayName(Int(k) ?? 0)) rule", "删除\(L10n.weekdayName(Int(k) ?? 0))规则"))
                    }
                    .padding(.vertical, 8)
                }
                CardSeparator()
            }
            HStack(spacing: 16) {
                SettingRow(L10n.t("Day", "星期")) {
                    Picker("", selection: $newRuleWeekday) {
                        ForEach(dayOrder, id: \.self) { d in
                            Text(L10n.weekdayName(d)).tag(d)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 120)
                }
                SettingRow(L10n.t("Preset", "方案")) {
                    Picker("", selection: $newRuleScheduleId) {
                        Text(L10n.t("Custom", "自定义")).tag("")
                        ForEach(store.prefs.schedules) { s in
                            Text(s.name).tag(s.id)
                        }
                    }
                    .labelsHidden()
                    .frame(maxWidth: 220)
                }
            }
            if newRuleScheduleId.isEmpty {
                HStack(spacing: 16) {
                    SettingRow(L10n.t("Start", "上班")) { settingsClock($newRuleStart) }
                    SettingRow(L10n.t("End", "下班")) { settingsClock($newRuleEnd) }
                }
            }
            HStack {
                Spacer()
                Button(L10n.t("Add rule", "添加规则")) { addRule() }
            }
            .padding(.bottom, 10)
        }
    }

    private func addRule() {
        let s: DaySchedule
        if let picked = store.prefs.schedules.first(where: { $0.id == newRuleScheduleId }) {
            s = picked.schedule
        } else {
            s = DaySchedule(hhmmString(newRuleStart), hhmmString(newRuleEnd))
        }
        store.setWeekdayRule(newRuleWeekday, s)
    }

    private var datesCard: some View {
        SettingsCard(L10n.t("Dates", "日期")) {
            HStack(spacing: 8) {
                DatePicker("", selection: $pickedDate, displayedComponents: .date)
                    .labelsHidden()
                    .fixedSize()
                Spacer(minLength: 8)
                Button(L10n.t("Makeup", "设为补班")) { store.prefs.dayOverrides[dayKey(pickedDate)] = 1 }
                Button(L10n.t("Off", "设为放假")) { store.prefs.dayOverrides[dayKey(pickedDate)] = 0 }
            }
            .padding(.vertical, 8)
            if store.prefs.dayOverrides.isEmpty {
                Text(L10n.t("Makeup days and holidays beat the weekly workdays.", "补班和放假优先于每周工作日。"))
                    .settingsSecondary()
                    .padding(.bottom, 10)
            } else {
                ForEach(store.prefs.dayOverrides.keys.sorted(), id: \.self) { key in
                    HStack(spacing: 8) {
                        Text(key).monospacedDigit()
                        Text(store.prefs.dayOverrides[key] == 1 ? L10n.t("Work", "补班") : L10n.t("Off", "放假"))
                            .foregroundStyle(PanelColor.secondary)
                        Spacer()
                        Button(L10n.t("Remove", "移除")) { store.prefs.dayOverrides.removeValue(forKey: key) }
                    }
                    .padding(.vertical, 6)
                }
                .padding(.bottom, 6)
            }
        }
    }

    private var systemCard: some View {
        SettingsCard(L10n.t("System", "系统")) {
            CheckRow(title: L10n.t("Off-work sound", "下班提示音"),
                     subtitle: L10n.t("Play a sound at clock-out", "到点播放提示音"),
                     isOn: $store.prefs.sound)
            CardSeparator()
            CheckRow(title: L10n.t("Launch at login", "登录时启动"),
                     subtitle: L10n.t("Open when you log in to macOS", "登录 macOS 后自动启动"),
                     isOn: Binding(
                        get: { store.prefs.launchAtLogin },
                        set: { store.setLaunchAtLogin($0) }
                     ))
            HStack(spacing: 8) {
                Button(store.prefs.collapsed ? L10n.t("Expand panel", "展开悬浮窗") : L10n.t("Collapse panel", "收缩悬浮窗")) {
                    store.prefs.collapsed.toggle()
                }
                Button(L10n.t("Hide 30 min", "隐身 30 分")) { store.stealthFor(minutes: 30) }
                Spacer(minLength: 0)
            }
            .padding(.bottom, 10)
        }
    }
}
