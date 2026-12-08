// 设置窗口：多 Tab 原生 macOS 风格（通用 / 作息 / 规则 / 周进度 / 显示）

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
        ScrollView(.vertical, showsIndicators: true) {
            VStack(alignment: .leading, spacing: 20) {
                if let err = store.timeError {
                    errorBanner(err)
                }

                switch store.settingsTab {
                case .general:
                    generalTab
                case .schedule:
                    scheduleTab
                case .rules:
                    rulesTab
                case .week:
                    weekTab
                case .display:
                    displayTab
                }
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 22)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(.body)
        .background(PanelColor.window)
        .preferredColorScheme(preferredScheme(store.prefs.theme))
        .onAppear {
            weatherCityInput = store.prefs.weatherCity
        }
    }

    private func errorBanner(_ err: String) -> some View {
        HStack(spacing: 8) {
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
        .font(.subheadline)
        .foregroundStyle(.red)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.red.opacity(0.08))
        )
    }

    // MARK: - 1. 通用

    private var generalTab: some View {
        VStack(alignment: .leading, spacing: 20) {
            SettingsSection(L10n.t("System", "系统")) {
                SettingControlRow(
                    L10n.t("Language", "语言"),
                    subtitle: L10n.t("Choose the display language for settings and menu popover.", "选择设置窗口和状态栏弹窗的显示语言。")
                ) {
                    Picker("", selection: $store.prefs.language) {
                        Text(L10n.t("System", "跟随系统")).tag(0)
                        Text("English").tag(1)
                        Text("中文").tag(2)
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .frame(width: 136)
                    .accessibilityLabel(L10n.t("Language", "语言"))
                }

                CheckRow(
                    title: L10n.t("Launch at login", "开机启动"),
                    subtitle: L10n.t("Open automatically when you log in to macOS.", "登录 macOS 后自动启动下班倒计时。"),
                    isOn: Binding(
                        get: { store.prefs.launchAtLogin },
                        set: { store.setLaunchAtLogin($0) }
                    )
                )

                CheckRow(
                    title: L10n.t("Off-work sound", "下班提示音"),
                    subtitle: L10n.t("Play a gentle chime when clock-out time arrives.", "到点下班时播放提示音。"),
                    isOn: $store.prefs.sound
                )
            }

            SettingsSection(L10n.t("Weather", "天气")) {
                CheckRow(
                    title: L10n.t("Show weather", "显示天气"),
                    subtitle: L10n.t("Fetch forecast from Open-Meteo by city name. No other data is sent.", "按填写城市从 Open-Meteo 获取天气（不上传其它数据）。"),
                    isOn: $store.prefs.weatherEnabled
                )

                SettingControlRow(
                    L10n.t("City", "城市"),
                    subtitle: weatherStatusSubtitle
                ) {
                    HStack(spacing: 8) {
                        TextField(L10n.t("e.g. Shenzhen", "如 深圳"), text: $weatherCityInput)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 150)
                            .disabled(!store.prefs.weatherEnabled)
                            .onSubmit { applyWeatherCity() }
                        Button(L10n.t("Apply", "应用")) {
                            applyWeatherCity()
                        }
                        .disabled(!store.prefs.weatherEnabled)
                    }
                }
            }

            SettingsSection(L10n.t("Shortcuts & Actions", "快捷键与快捷操作"), showDivider: false) {
                SettingControlRow(
                    L10n.t("Hide or show", "一键隐身 / 恢复"),
                    subtitle: L10n.t("Toggle visibility of the panel and menu bar countdown anywhere.", "从任意位置快速隐藏或恢复悬浮窗与菜单栏倒计时。")
                ) {
                    ShortcutBadge(text: "⌃⌥⌘H")
                }

                SettingControlRow(
                    L10n.t("Quick actions", "快捷操作"),
                    subtitle: L10n.t("Temporarily hide the countdown or collapse the floating panel.", "临时隐身 30 分钟或收缩桌面悬浮窗。")
                ) {
                    HStack(spacing: 8) {
                        Button(store.prefs.collapsed ? L10n.t("Expand panel", "展开悬浮窗") : L10n.t("Collapse panel", "收缩悬浮窗")) {
                            store.prefs.collapsed.toggle()
                        }
                        Button(L10n.t("Hide 30 min", "隐身 30 分钟")) {
                            store.stealthFor(minutes: 30)
                        }
                    }
                }
            }
        }
    }

    private var weatherStatusSubtitle: String? {
        guard store.prefs.weatherEnabled, !store.prefs.weatherCity.isEmpty else {
            return L10n.t("Type a city name and click Apply.", "输入城市名称后点击应用。")
        }
        if let w = store.weather {
            return w.text
        }
        return L10n.t("Loading forecast…", "正在获取天气…")
    }

    private func applyWeatherCity() {
        store.prefs.weatherCity = weatherCityInput.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - 2. 作息

    private var scheduleTab: some View {
        VStack(alignment: .leading, spacing: 20) {
            SettingsSection(L10n.t("Default Hours", "默认作息")) {
                SettingControlRow(
                    L10n.t("Start time", "上班时间"),
                    subtitle: L10n.t("Default daily clock-in time when no rule overrides it.", "未配置特殊规则时的默认上班时间。")
                ) {
                    settingsClock(Binding(
                        get: { dateFromHHMM(store.prefs.start) },
                        set: { store.setStart(hhmmString($0)) }
                    ))
                }

                SettingControlRow(
                    L10n.t("End time", "下班时间"),
                    subtitle: endTimeSubtitle
                ) {
                    settingsClock(Binding(
                        get: { dateFromHHMM(store.prefs.end) },
                        set: { store.setEnd(hhmmString($0)) }
                    ))
                }

                SettingControlRow(
                    L10n.t("Workdays", "工作日"),
                    subtitle: L10n.t("Regular working days each week.", "每周默认需要上班的日期。")
                ) {
                    weekdayChips
                }
            }

            SettingsSection(L10n.t("Unpaid Breaks", "不计入工时的时段"), showDivider: false) {
                Text(L10n.t("Breaks like lunch or dinner are deducted from daily progress and weekly hours.", "午休、晚饭等不计入工时的时段，会自动从当日进度与周工时中扣除。"))
                    .settingsSecondary()

                SettingsInsetCard {
                    let periods = store.prefs.breakPeriods
                    if periods.isEmpty {
                        Text(L10n.t("No breaks configured yet.", "还没有休息时段。"))
                            .settingsSecondary()
                            .padding(.vertical, 12)
                    } else {
                        ForEach(periods) { bp in
                            if let i = periods.firstIndex(where: { $0.id == bp.id }) {
                                HStack(spacing: 10) {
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
                                    Text("–").foregroundStyle(PanelColor.secondary)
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
                                    .padding(.leading, 4)
                                    .accessibilityLabel(L10n.t("Delete \(bp.name)", "删除\(bp.name)"))
                                }
                                .padding(.vertical, 10)
                                CardSeparator()
                            }
                        }
                    }

                    HStack(spacing: 10) {
                        TextField(L10n.t("Name, e.g. Dinner", "名称，如 晚饭"), text: $newBreakName)
                            .textFieldStyle(.roundedBorder)
                            .onSubmit { addBreak() }
                        settingsClock($newBreakStart)
                        Text("–").foregroundStyle(PanelColor.secondary)
                        settingsClock($newBreakEnd)
                        Button(L10n.t("Add", "添加")) { addBreak() }
                            .disabled(newBreakName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    .padding(.vertical, 10)
                }
            }
        }
    }

    private var endTimeSubtitle: String {
        if scheduleCrossesMidnight(for: store.now, store.prefs) {
            let todaySched = schedule(for: store.now, store.prefs)
            return L10n.t("Overnight shift: \(todaySched.start) → \(todaySched.end) next day.", "跨零点班次：\(todaySched.start) → 次日 \(todaySched.end)。")
        }
        return L10n.t("Earlier than start time is treated as an overnight shift.", "早于上班时间将自动视为跨零点班次。")
    }

    private var weekdayChips: some View {
        HStack(spacing: 5) {
            ForEach(dayOrder, id: \.self) { d in
                let on = store.prefs.workdays.contains(d)
                Button {
                    store.toggleDay(d)
                } label: {
                    Text(L10n.weekdayMark(d))
                        .font(.subheadline.weight(on ? .semibold : .regular))
                        .frame(width: 28, height: 28)
                        .background(
                            Circle()
                                .fill(on ? Color.accentColor.opacity(0.14) : PanelColor.card)
                        )
                        .overlay(
                            Circle()
                                .stroke(on ? Color.accentColor.opacity(0.45) : PanelColor.border, lineWidth: 1)
                        )
                        .foregroundStyle(on ? Color.accentColor : PanelColor.secondary)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.weekdayName(d))
                .accessibilityValue(on ? L10n.t("Selected", "已选") : L10n.t("Not selected", "未选"))
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }

    private func addBreak() {
        let name = newBreakName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        store.addBreakPeriod(name: name, start: hhmmString(newBreakStart), end: hhmmString(newBreakEnd))
        newBreakName = ""
    }

    // MARK: - 3. 规则

    private var rulesTab: some View {
        VStack(alignment: .leading, spacing: 20) {
            SettingsSection(L10n.t("Presets", "作息方案")) {
                Text(L10n.t("Save reusable shifts to assign to weekdays or apply for today.", "保存常用上下班模板，方便在每周规则或当天快速选用。"))
                    .settingsSecondary()

                SettingsInsetCard {
                    if store.prefs.schedules.isEmpty {
                        Text(L10n.t("No presets yet.", "还没有保存作息方案。"))
                            .settingsSecondary()
                            .padding(.vertical, 12)
                    } else {
                        ForEach(store.prefs.schedules) { s in
                            HStack(spacing: 10) {
                                Text(s.name).lineLimit(1)
                                Spacer(minLength: 8)
                                Text("\(s.start) – \(s.end)")
                                    .monospacedDigit()
                                    .foregroundStyle(PanelColor.secondary)
                                Button {
                                    store.removeSchedule(id: s.id)
                                } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.plain)
                                .foregroundStyle(PanelColor.secondary)
                                .padding(.leading, 4)
                                .accessibilityLabel(L10n.t("Delete preset \(s.name)", "删除方案 \(s.name)"))
                            }
                            .padding(.vertical, 10)
                            CardSeparator()
                        }
                    }

                    HStack(spacing: 10) {
                        TextField(L10n.t("Name, e.g. Early out", "名称，如 早收工"), text: $newScheduleName)
                            .textFieldStyle(.roundedBorder)
                            .onSubmit { addSchedule() }
                        settingsClock($newScheduleStart)
                        Text("–").foregroundStyle(PanelColor.secondary)
                        settingsClock($newScheduleEnd)
                        Button(L10n.t("Add", "添加")) { addSchedule() }
                            .disabled(newScheduleName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    .padding(.vertical, 10)
                }
            }

            SettingsSection(L10n.t("Weekly Rules", "每周规则")) {
                Text(L10n.t("Override default hours on specific weekdays.", "为每周固定几天指定另一套作息，其余跟随默认。"))
                    .settingsSecondary()

                SettingsInsetCard {
                    let keys = store.prefs.weekdayRules.keys.sorted()
                    if keys.isEmpty {
                        Text(L10n.t("No weekly rules configured.", "尚未配置每周规则。"))
                            .settingsSecondary()
                            .padding(.vertical, 12)
                    } else {
                        ForEach(keys, id: \.self) { k in
                            if let rule = store.prefs.weekdayRules[k] {
                                HStack(spacing: 10) {
                                    Text(L10n.weekdayName(Int(k) ?? 0))
                                    Spacer()
                                    Text("\(rule.start) – \(rule.end)")
                                        .monospacedDigit()
                                        .foregroundStyle(PanelColor.secondary)
                                    Button {
                                        store.removeWeekdayRule(Int(k) ?? 0)
                                    } label: {
                                        Image(systemName: "trash")
                                    }
                                    .buttonStyle(.plain)
                                    .foregroundStyle(PanelColor.secondary)
                                    .padding(.leading, 4)
                                    .accessibilityLabel(L10n.t("Delete the \(L10n.weekdayName(Int(k) ?? 0)) rule", "删除\(L10n.weekdayName(Int(k) ?? 0))规则"))
                                }
                                .padding(.vertical, 10)
                                CardSeparator()
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 10) {
                            Picker("", selection: $newRuleWeekday) {
                                ForEach(dayOrder, id: \.self) { d in
                                    Text(L10n.weekdayName(d)).tag(d)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 96)

                            Picker("", selection: $newRuleScheduleId) {
                                Text(L10n.t("Custom hours", "自定义时间")).tag("")
                                ForEach(store.prefs.schedules) { s in
                                    Text(s.name).tag(s.id)
                                }
                            }
                            .labelsHidden()
                            .frame(maxWidth: 180)

                            Spacer(minLength: 8)

                            Button(L10n.t("Add rule", "添加规则")) { addRule() }
                        }

                        if newRuleScheduleId.isEmpty {
                            HStack(spacing: 10) {
                                Text(L10n.t("Hours", "时段"))
                                    .foregroundStyle(PanelColor.secondary)
                                settingsClock($newRuleStart)
                                Text("–").foregroundStyle(PanelColor.secondary)
                                settingsClock($newRuleEnd)
                                Spacer()
                            }
                        }
                    }
                    .padding(.vertical, 10)
                }
            }

            SettingsSection(L10n.t("Holidays & Makeup Days", "节假日与调休"), showDivider: false) {
                Text(L10n.t("Date overrides take priority over weekly workdays.", "按具体日期标记补班或放假，优先级高于每周工作日。"))
                    .settingsSecondary()

                HStack(spacing: 10) {
                    DatePicker("", selection: $pickedDate, displayedComponents: .date)
                        .labelsHidden()
                        .fixedSize()
                    Spacer()
                    Button(L10n.t("Set Makeup", "设为补班")) {
                        store.prefs.dayOverrides[dayKey(pickedDate)] = 1
                    }
                    Button(L10n.t("Set Off", "设为放假")) {
                        store.prefs.dayOverrides[dayKey(pickedDate)] = 0
                    }
                }

                if !store.prefs.dayOverrides.isEmpty {
                    let keys = store.prefs.dayOverrides.keys.sorted()
                    SettingsInsetCard {
                        ForEach(keys, id: \.self) { key in
                            HStack(spacing: 10) {
                                Text(key).monospacedDigit()
                                Text(store.prefs.dayOverrides[key] == 1 ? L10n.t("Makeup", "补班") : L10n.t("Off", "放假"))
                                    .font(.subheadline)
                                    .foregroundStyle(PanelColor.secondary)
                                Spacer()
                                Button(L10n.t("Remove", "移除")) {
                                    store.prefs.dayOverrides.removeValue(forKey: key)
                                }
                                .buttonStyle(.borderless)
                            }
                            .padding(.vertical, 9)
                            if key != keys.last { CardSeparator() }
                        }
                    }
                }
            }
        }
    }

    private func addSchedule() {
        let name = newScheduleName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        store.addSchedule(name: name, start: hhmmString(newScheduleStart), end: hhmmString(newScheduleEnd))
        newScheduleName = ""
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

    // MARK: - 4. 周进度

    private var weekTab: some View {
        let p = store.prefs
        let target = weekTargetSeconds(store.now, p)
        let worked = weekWorkedSeconds(store.now, p)
        let progress = weekProgress(store.now, p)

        return VStack(alignment: .leading, spacing: 20) {
            SettingsSection(L10n.t("Progress Scope", "进度口径")) {
                SettingControlRow(
                    L10n.t("Menu bar progress", "菜单栏统计口径"),
                    subtitle: L10n.t("Menu bar ring and percentage follow this setting. The floating panel always shows today.", "菜单栏圆环与百分比按所选口径显示；悬浮窗始终显示当天。")
                ) {
                    Picker("", selection: $store.prefs.progressMode) {
                        Text(L10n.t("Today", "当日")).tag(0)
                        Text(L10n.t("This week", "本周")).tag(1)
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                    .frame(width: 170)
                    .accessibilityLabel(L10n.t("Progress scope", "进度口径"))
                }
            }

            SettingsSection(L10n.t("Weekly Target", "每周总工时")) {
                CheckRow(
                    title: L10n.t("Set fixed weekly hours", "手动指定固定工时"),
                    subtitle: L10n.t(
                        "When off, automatically sums this week's schedule (\(String(format: "%.1f", target / 3600)) hr).",
                        "关闭时按本周作息规则与调休自动求和（当前 \(String(format: "%.1f", target / 3600)) 小时）。"
                    ),
                    isOn: Binding(
                        get: { store.prefs.weeklyTargetHours != nil },
                        set: { store.prefs.weeklyTargetHours = $0 ? 45 : nil }
                    )
                )

                if let hours = p.weeklyTargetHours {
                    SettingControlRow(L10n.t("Target hours", "目标工时")) {
                        Stepper(value: Binding(
                            get: { store.prefs.weeklyTargetHours ?? 45 },
                            set: { store.prefs.weeklyTargetHours = $0 }
                        ), in: 1...80, step: 0.5) {
                            Text(L10n.t(String(format: "%.1f hr", hours), String(format: "%.1f 小时", hours)))
                                .monospacedDigit()
                        }
                    }
                }
            }

            SettingsSection(L10n.t("This Week Summary", "本周统计"), showDivider: false) {
                SettingsInsetCard {
                    statRow(L10n.t("Worked", "累计净工时"), human(worked))
                    CardSeparator()
                    statRow(L10n.t("Target", "目标"), human(target))
                    CardSeparator()
                    statRow(L10n.t("Remaining", "剩余"), human(max(0, target - worked)))
                    CardSeparator()
                    statRow(L10n.t("Progress", "进度"), String(format: "%.1f%%", progress * 100))
                    ProgressBar(value: progress, color: Color.accentColor)
                        .padding(.top, 2)
                        .padding(.bottom, 12)
                }
            }
        }
    }

    private func statRow(_ title: String, _ value: String) -> some View {
        SettingRow(title) {
            Text(value).monospacedDigit()
        }
    }

    // MARK: - 5. 显示

    private var displayTab: some View {
        VStack(alignment: .leading, spacing: 20) {
            SettingsSection(L10n.t("Menu Bar", "菜单栏")) {
                SettingControlRow(
                    L10n.t("Display style", "显示样式"),
                    subtitle: L10n.t("Choose progress ring, compact time, or full countdown.", "选择在菜单栏显示进度环、精简时间或完整倒计时。")
                ) {
                    Picker("", selection: $store.prefs.menuStyle) {
                        Text(L10n.t("Ring", "进度环")).tag(2)
                        Text(L10n.t("Short", "精简")).tag(1)
                        Text(L10n.t("Full", "完整")).tag(0)
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                    .frame(width: 196)
                    .accessibilityLabel(L10n.t("Menu bar style", "菜单栏样式"))
                }

                CheckRow(
                    title: L10n.t("Show percentage", "显示百分比"),
                    subtitle: L10n.t("Display work progress beside the menu bar ring.", "在菜单栏进度环右侧显示工作进度百分比。"),
                    isOn: $store.prefs.menuPercent
                )
                .disabled(store.prefs.menuStyle != 2)
            }

            SettingsSection(L10n.t("Floating Panel", "悬浮窗")) {
                CheckRow(
                    title: L10n.t("Show floating panel", "显示悬浮窗"),
                    subtitle: L10n.t("Display a minimal countdown window on your desktop.", "在桌面上显示倒计时小窗。"),
                    isOn: $store.prefs.showPanel
                )

                CheckRow(
                    title: L10n.t("Compact mode", "紧凑模式"),
                    subtitle: L10n.t("Countdown only; hides progress bar and quotes.", "只保留倒计时数字，隐藏进度条与语录。"),
                    isOn: $store.prefs.compact
                )

                CheckRow(
                    title: L10n.t("Always on top", "总在最前"),
                    subtitle: L10n.t("Keep the floating panel above other windows.", "悬浮窗始终位于其他窗口之上。"),
                    isOn: $store.prefs.alwaysOnTop
                )
            }

            SettingsSection(L10n.t("Appearance", "外观"), showDivider: false) {
                SettingControlRow(
                    L10n.t("Theme", "外观主题"),
                    subtitle: L10n.t("Applies to settings, menu popover, and floating panel.", "同时应用于设置窗口、菜单弹窗与桌面悬浮窗。")
                ) {
                    Picker("", selection: $store.prefs.theme) {
                        Text(L10n.t("System", "跟随系统")).tag(0)
                        Text(L10n.t("Dark", "深色")).tag(1)
                        Text(L10n.t("Light", "浅色")).tag(2)
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .frame(width: 136)
                    .accessibilityLabel(L10n.t("Theme", "主题"))
                }

                SettingControlRow(
                    L10n.t("Panel opacity", "悬浮窗透明度"),
                    subtitle: L10n.t("Adjust transparency of the desktop floating panel.", "调节桌面悬浮窗的不透明度。")
                ) {
                    HStack(spacing: 10) {
                        Slider(value: $store.prefs.panelOpacity, in: 0.4...1.0)
                            .frame(width: 140)
                        Text("\(Int(store.prefs.panelOpacity * 100))%")
                            .monospacedDigit()
                            .foregroundStyle(PanelColor.secondary)
                            .frame(width: 40, alignment: .trailing)
                    }
                }
            }
        }
    }
}
