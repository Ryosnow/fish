// 纯函数回归自测（--selftest）

import Foundation
import AppKit

func runSelfTest() {
    let cal = Calendar.current
    func d(_ y: Int, _ m: Int, _ day: Int, _ h: Int, _ mi: Int = 0, _ s: Int = 0) -> Date {
        var c = DateComponents()
        c.calendar = cal; c.timeZone = cal.timeZone
        c.year = y; c.month = m; c.day = day; c.hour = h; c.minute = mi; c.second = s
        return cal.date(from: c)!
    }
    func cfg(_ modify: (inout Prefs) -> Void = { _ in }) -> Prefs {
        var x = Prefs(); modify(&x); return x.validated()
    }
    var failures = 0
    var cases = 0
    func check(_ name: String, _ ok: Bool, _ detail: String = "") {
        cases += 1
        if ok { print("  ✓ \(name) \(detail)") }
        else { print("  ✗ \(name) \(detail)"); failures += 1 }
    }

    let a = computeState(d(2026, 11, 2, 15, 27, 30), cfg()) // 周一
    check("工作日倒计时", a.phase == .working && a.digits == "02:32:30", a.digits)
    check("工作日进度", abs(a.progress - 0.7176) < 0.002, String(format: "%.4f", a.progress))

    let b = computeState(d(2026, 11, 1, 11, 0), cfg()) // 周日
    check("休息日", b.phase == .rest && b.digits == "22:00:00", b.digits)

    let c = computeState(d(2026, 11, 2, 8, 0), cfg())
    check("上班前", c.phase == .before && c.digits == "01:00:00", c.digits)

    let e = computeState(d(2026, 11, 2, 20, 15), cfg())
    check("下班后", e.phase == .off && e.digits == "02:15:00" && e.progress == 1, e.digits)

    let withBreak = cfg {
        $0.breakPeriods = [BreakPeriod(id: "lunch", name: "午休", start: "12:00", end: "13:00", enabled: true)]
    }
    let f = computeState(d(2026, 11, 2, 15, 27, 30), withBreak)
    check("午休扣减进度", abs(f.progress - 0.6823) < 0.002, String(format: "%.4f", f.progress))
    let g = computeState(d(2026, 11, 2, 12, 30), withBreak)
    check("午休中状态", g.title.contains("午休") && QUOTES["break"]!.contains(g.quote), g.title)

    let night = cfg { $0.start = "22:00"; $0.end = "06:00" }
    let h = computeState(d(2026, 11, 4, 2, 0), night) // 周三凌晨，属于周二的夜班
    check("跨零点班次进行中", h.phase == .working && h.digits == "04:00:00", h.digits)
    let i = computeState(d(2026, 11, 4, 7, 0), night)
    check("跨零点下班后", i.phase == .off && i.digits == "01:00:00", "\(i.phase) \(i.digits)")

    let holiday = cfg { $0.dayOverrides = ["2026-11-02": 0] }
    let j = computeState(d(2026, 11, 2, 15, 0), holiday)
    check("标记放假覆盖工作日", j.phase == .rest, j.title)
    let makeup = cfg { $0.dayOverrides = ["2026-11-01": 1] }
    let k = computeState(d(2026, 11, 1, 15, 0), makeup)
    check("标记补班覆盖休息日", k.phase == .working, k.title)

    let n = nextWorkStart(d(2026, 11, 7, 10, 0), cfg()) // 周六 → 周一
    check("跨周末下次上班", n.map { dayKey($0) == "2026-11-09" && hhmmString($0) == "09:00" } ?? false,
          n.map { dayKey($0) + " " + hhmmString($0) } ?? "nil")

    let none = cfg { $0.workdays = [] }
    let l = computeState(d(2026, 11, 2, 15, 0), none)
    check("无工作日", l.phase == .rest && l.label == L10n.t("No shifts scheduled", "永远不用上班"), l.label)

    // 跨周末：周五下班瞬间必须仍是「已下班」，不能误判成休息日
    let fri = computeState(d(2026, 11, 6, 18, 0), cfg())
    check("周五下班瞬间仍是已下班", fri.phase == .off && fri.digits == "00:00:00",
          "\(fri.phase) \(fri.title)")
    let sat = computeState(d(2026, 11, 7, 6, 1), cfg())
    check("周末凌晨切为倒数到周一", sat.phase == .rest && sat.digits == "50:59:00",
          "\(sat.phase) \(sat.digits)")

    check("精简菜单栏只到分钟", a.menuShort == "2:32" && a.menu == "🕕 02:32:30", a.menuShort)
    check("精简菜单栏下班", e.menuShort == L10n.t("Off", "下班"), e.menuShort)
    check("精简菜单栏休息日", b.menuShort == L10n.t("Rest", "休息") && shortMinutes("00:03:12") == "0:03", b.menuShort)
    let iconNames = ["clock.fill", "checkmark.circle.fill", "moon.fill"]
    check("三态图标映射",
          statusIconName(a.phase) == iconNames[0] &&
          statusIconName(e.phase) == iconNames[1] &&
          statusIconName(b.phase) == iconNames[2], "")
    check("状态图标可加载且互不相同",
          Set(iconNames).count == 3 &&
          iconNames.allSatisfy { NSImage(systemSymbolName: $0, accessibilityDescription: nil) != nil }, "")
    let sizedCfg = NSImage.SymbolConfiguration(pointSize: 17, weight: .regular)
    let sized = NSImage(systemSymbolName: "clock.fill", accessibilityDescription: nil)?
        .withSymbolConfiguration(sizedCfg)
    check("SF Symbol 尺寸配置生效", (sized?.size.width ?? 0) >= 19,
          "\(sized?.size.width ?? 0)pt")

    check("进度环 clamp 0...1",
          ringSegments(phase: .working, progress: 1.8, isStealth: false).progress == 1 &&
          ringSegments(phase: .working, progress: -0.3, isStealth: false).progress == 0, "")
    let rsW = ringSegments(phase: .working, progress: 0.4, isStealth: false)
    let rsO = ringSegments(phase: .off, progress: 0, isStealth: false)
    let rsR = ringSegments(phase: .rest, progress: 0, isStealth: false)
    check("进度环三态形态",
          rsW.filled && !rsW.dashed && !rsW.centerDot && rsW.progress == 0.4 &&
          rsO.centerDot && rsO.progress == 1 && rsR.dashed, "")
    let rsH = ringSegments(phase: .working, progress: 0.9, isStealth: true)
    check("进度环隐身降级", !rsH.filled && !rsH.dashed && rsH.baseAlpha < 0.15, "")

    let d0   = ringDotColor(phase: .working, progress: 0,    isStealth: false)
    let d25  = ringDotColor(phase: .working, progress: 0.25, isStealth: false)
    let d50  = ringDotColor(phase: .working, progress: 0.5,  isStealth: false)
    let d75  = ringDotColor(phase: .working, progress: 0.75, isStealth: false)
    let d100 = ringDotColor(phase: .working, progress: 1,    isStealth: false)
    check("色点 0–25% 绿", d0.map { $0.g > $0.r && $0.g > $0.b } ?? false, "")
    check("色点 25–50% 黄",
          d25.map { $0.r > $0.g && $0.g > (d50?.g ?? 1) } ?? false && d25 != d0, "")
    check("色点 50–75% 橙",
          d50 != nil && d50 != d25 && d50 != d0 &&
          ringDotColor(phase: .working, progress: 0.749, isStealth: false) == d50, "")
    check("色点 75–100% 红",
          (d100.map { $0.r > $0.g && $0.r > $0.b } ?? false) &&
          d75 == d100 && d75 != d50, "")
    // 正红：G/B 相等（不偏橙也不偏粉），且与 R 差距足够大
    check("红色为正红不偏粉",
          d100.map { abs($0.g - $0.b) < 0.01 && $0.r - $0.g > 0.7 } ?? false, "")
    check("色点四档边界",
          ringDotColor(phase: .working, progress: 0.249, isStealth: false) == d0 &&
          ringDotColor(phase: .working, progress: 0.25,  isStealth: false) == d25 &&
          ringDotColor(phase: .working, progress: 0.499, isStealth: false) == d25 &&
          ringDotColor(phase: .working, progress: 0.5,   isStealth: false) == d50 &&
          ringDotColor(phase: .working, progress: 0.749, isStealth: false) == d50 &&
          ringDotColor(phase: .working, progress: 0.75,  isStealth: false) == d75, "")
    check("色点 clamp 与状态隐藏",
          ringDotColor(phase: .working, progress: 2, isStealth: false) != nil &&
          ringDotColor(phase: .rest, progress: 0.5, isStealth: false) == nil &&
          ringDotColor(phase: .off, progress: 1, isStealth: false) == nil &&
          ringDotColor(phase: .working, progress: 0.5, isStealth: true) == nil, "")

    // 20x22 的菜单栏视图内，放大后的色点不越界且与环外缘(8pt)有重叠
    let geo = ringDotGeometry(ringCenter: CGPoint(x: 10, y: 11), ringRadius: 7)
    let gdx = geo.center.x - 10, gdy = geo.center.y - 11
    check("色点放大后不越界且压住环",
          geo.center.x - geo.radius >= 0 && geo.center.x + geo.radius <= 20 &&
          geo.center.y - geo.radius >= 0 && geo.center.y + geo.radius <= 22 &&
          sqrt(gdx * gdx + gdy * gdy) - geo.radius < 8,
          "r=\(geo.radius)")

    check("菜单栏百分比 clamp",
          menuPercentText(progress: 0.42, isStealth: false) == "42%" &&
          menuPercentText(progress: 2, isStealth: false) == "100%" &&
          menuPercentText(progress: -1, isStealth: false) == "0%", "")
    check("菜单栏隐身隐藏百分比", menuPercentText(progress: 0.5, isStealth: true) == nil, "")
    // 58pt 项宽下右对齐的 "100%" 不能侵入左侧环区域（环右缘约 18pt）
    let pctFont = NSFont.systemFont(ofSize: 13.5, weight: .regular)
    let pctWidth = ("100%" as NSString).size(withAttributes: [.font: pctFont]).width
    let pctX = round(58 - 2 - pctWidth)
    check("百分比文字右对齐不越界", pctX >= 19 && pctX + pctWidth <= 57,
          "x=\(Int(pctX)) w=\(Int(pctWidth))")
    let weekWidth = ("100.0%" as NSString).size(withAttributes: [.font: pctFont]).width
    let weekX = round(68 - 2 - weekWidth)
    check("周进度 100.0% 右对齐不越界 68pt", weekX >= 19 && weekX + weekWidth <= 67,
          "x=\(Int(weekX)) w=\(Int(weekWidth))")

    let oldJSON = "{\"start\":\"09:30\",\"end\":\"19:00\",\"compact\":true}".data(using: .utf8)!
    let decoded = try? JSONDecoder().decode(Prefs.self, from: oldJSON)
    check("旧配置向后兼容", decoded?.start == "09:30" && decoded?.palette == 0
          && decoded?.dayOverrides.isEmpty == true && decoded?.stealth == false
          && decoded?.schedules.isEmpty == true && decoded?.weekdayRules.isEmpty == true
          && decoded?.dateOverrides.isEmpty == true
          && decoded?.progressMode == 0 && decoded?.weeklyTargetHours == nil
          && decoded?.weatherEnabled == false && decoded?.weatherCity.isEmpty == true
          && decoded?.language == 0, "")

    check("登录自启状态同步 任一启用即为开",
          launchAtLoginEnabled(systemRegistered: true, plistExists: false)
          && launchAtLoginEnabled(systemRegistered: false, plistExists: true)
          && !launchAtLoginEnabled(systemRegistered: false, plistExists: false), "")

    // 通用作息规则：日期覆盖 > 星期规则 > 全局默认
    let aDay = d(2026, 11, 13, 12)
    let wd = cal.component(.weekday, from: aDay) - 1
    let base = cfg { $0.start = "10:00"; $0.end = "19:40"; $0.workdays = [0,1,2,3,4,5,6] }
    check("作息规则 空规则回落全局默认", schedule(for: aDay, base) == DaySchedule("10:00", "19:40"), "")

    var withWeek = base
    withWeek.weekdayRules[String(wd)] = DaySchedule("10:00", "17:30")
    check("作息规则 星期规则覆盖默认", schedule(for: aDay, withWeek).end == "17:30", "")

    var withDate = withWeek
    withDate.dateOverrides[dayKey(aDay)] = DaySchedule("10:00", "18:40")
    check("作息规则 日期覆盖优先于星期", schedule(for: aDay, withDate).end == "18:40", "")

    let nextDay = cal.date(byAdding: .day, value: 1, to: aDay)!
    check("作息规则 日期覆盖不串到明天", schedule(for: nextDay, withDate).end == "19:40", "")

    check("作息规则 跨零点作息",
          scheduleCrossesMidnight(for: aDay, cfg { $0.start = "22:00"; $0.end = "06:00" }), "")

    var withHoliday = withDate
    withHoliday.dayOverrides[dayKey(aDay)] = 0
    check("作息规则 放假仍优先于作息", !isWorkday(aDay, withHoliday), "")

    let todayShift = shifts(around: aDay, withDate).first { cal.isDate($0.start, inSameDayAs: aDay) }
    check("作息规则 shifts 使用日期覆盖的下班时间",
          todayShift?.end == dateAt("18:40", on: aDay), "")

    let encoded = try? JSONEncoder().encode(DaySchedule("10:00", "18:40"))
    let decodedDay = encoded.flatMap { try? JSONDecoder().decode(DaySchedule.self, from: $0) }
    check("作息规则 DaySchedule Codable 往返", decodedDay == DaySchedule("10:00", "18:40"), "")

    // 周进度：周一 2026-11-09
    let mon = d(2026, 11, 9, 15)   // 周一 15:00
    let base9 = cfg { $0.start = "09:00"; $0.end = "18:00"; $0.workdays = [1,2,3,4,5] }
    check("周进度 周目标自动求和 45h", abs(weekTargetSeconds(mon, base9) - 45 * 3600) < 1, "")

    var manual = base9; manual.weeklyTargetHours = 40
    check("周进度 手动目标覆盖自动值", abs(weekTargetSeconds(mon, manual) - 40 * 3600) < 1, "")

    let p3 = cfg {
        $0.start = "10:00"; $0.end = "19:00"; $0.workdays = [1,2,3,4,5]
        $0.breakPeriods = [BreakPeriod(id: "lunch", name: "午休", start: "12:00", end: "14:00", enabled: true)]
        $0.weeklyTargetHours = 45
    }
    check("周进度 周一15点净工作3h", abs(weekWorkedSeconds(mon, p3) - 3 * 3600) < 1, "")
    check("周进度 3h/45h 约6.7%", abs(weekProgress(mon, p3) - 3.0 / 45.0) < 0.0001, "")

    var withExtra = base9; withExtra.dayOverrides["2026-11-14"] = 1
    check("周进度 补班增加周目标", abs(weekTargetSeconds(mon, withExtra) - 54 * 3600) < 1, "")
    var withOff = base9; withOff.dayOverrides["2026-11-09"] = 0
    check("周进度 放假减少周目标", abs(weekTargetSeconds(mon, withOff) - 36 * 3600) < 1, "")

    let cross = cfg { $0.start = "22:00"; $0.end = "06:00"; $0.workdays = [1,2,3,4,5] }
    check("周进度 跨零点班次计入目标", abs(weekTargetSeconds(mon, cross) - 40 * 3600) < 1, "")

    let noWork = cfg { $0.workdays = [] }
    check("周进度 零目标返回0", weekProgress(mon, noWork) == 0, "")
    check("周进度 超100% clamp", weekProgress(d(2026, 11, 13, 23), p3) <= 1, "")

    let st = computeState(mon, p3)
    var modeP = p3; modeP.progressMode = 1
    check("周进度 displayProgress 按口径切换",
          abs(displayProgress(mon, p3, st) - st.progress) < 0.0001 &&
          abs(displayProgress(mon, modeP, st) - weekProgress(mon, modeP)) < 0.0001, "")
    check("周进度 周起点为周一", cal.component(.weekday, from: weekStart(d(2026, 11, 13, 12))) == 2, "")

    // 通用多段休息
    let bpDay = d(2026, 11, 9, 9)
    let twoBreaks = cfg {
        $0.start = "09:00"; $0.end = "19:00"; $0.workdays = [1,2,3,4,5]
        $0.breakPeriods = [
            BreakPeriod(id: "a", name: "午休", start: "12:00", end: "13:00", enabled: true),
            BreakPeriod(id: "b", name: "晚饭", start: "18:00", end: "18:30", enabled: true)
        ]
    }
    let sh = dayShift(bpDay, twoBreaks)!
    check("多段休息 总工时扣两段", abs(sh.totalWork - (10 * 3600 - 3600 - 1800)) < 1, "")
    check("多段休息 段数", sh.breaks.count == 2, "")
    check("多段休息 currentBreak 返回名称", sh.currentBreak(at: d(2026, 11, 9, 18, 10))?.name == "晚饭", "")
    check("多段休息 breakElapsed 累加", abs(sh.breakElapsed(at: d(2026, 11, 9, 18, 10)) - (3600 + 600)) < 1, "")

    let overlap = cfg {
        $0.start = "09:00"; $0.end = "19:00"; $0.workdays = [1,2,3,4,5]
        $0.breakPeriods = [
            BreakPeriod(id: "a", name: "午休", start: "12:00", end: "13:00", enabled: true),
            BreakPeriod(id: "b", name: "下午茶", start: "12:30", end: "14:00", enabled: true)
        ]
    }
    let sh2 = dayShift(bpDay, overlap)!
    check("多段休息 重叠合并", sh2.breaks.count == 1 && abs(sh2.breakLength - 2 * 3600) < 1, "")

    let clipped = cfg {
        $0.start = "09:00"; $0.end = "18:10"; $0.workdays = [1,2,3,4,5]
        $0.breakPeriods = [BreakPeriod(id: "d", name: "晚饭", start: "18:00", end: "19:00", enabled: true)]
    }
    check("多段休息 裁剪到班次", abs(dayShift(bpDay, clipped)!.breakLength - 600) < 1, "")

    var disabled = twoBreaks; disabled.breakPeriods[1].enabled = false
    check("多段休息 禁用段不生效", dayShift(bpDay, disabled)!.breaks.count == 1, "")

    let legacyJSON = "{\"start\":\"09:00\",\"end\":\"18:00\",\"breakEnabled\":true,\"breakStart\":\"12:00\",\"breakEnd\":\"14:00\"}".data(using: .utf8)!
    let legacy = (try? JSONDecoder().decode(Prefs.self, from: legacyJSON)).map { $0.validated() }
    check("多段休息 旧配置迁移为午休段",
          legacy?.breakPeriods.count == 1 && legacy?.breakPeriods[0].name == "午休"
          && legacy?.breakPeriods[0].end == "14:00", "")

    let weekTwo = cfg {
        $0.start = "09:00"; $0.end = "19:00"; $0.workdays = [1,2,3,4,5]
        $0.breakPeriods = [
            BreakPeriod(id: "a", name: "午休", start: "12:00", end: "13:00", enabled: true),
            BreakPeriod(id: "b", name: "晚饭", start: "18:00", end: "18:30", enabled: true)
        ]
    }
    check("多段休息 周目标扣除所有段",
          abs(weekTargetSeconds(mon, weekTwo) - 5 * (10 * 3600 - 3600 - 1800)) < 1, "")

    // 语录池
    check("语录 11 类且每类不少于 5 条",
          QUOTES.count == 11 && QUOTES.values.allSatisfy { $0.count >= 5 }, "")
    check("语录 工作时段每类不少于 18 条",
          ["far", "mid", "hour", "minutes", "final", "night"].allSatisfy {
              (QUOTES[$0]?.count ?? 0) >= 18
          }, "")
    check("语录 各时段返回非空",
          [5 * 3600.0, 3 * 3600.0, 1.5 * 3600.0, 900.0, 300.0].allSatisfy {
              !workingQuote($0, d(2026, 11, 13, 15, 0)).isEmpty
          }, "")
    check("语录 深夜与白天走不同池",
          pick(QUOTES["night"]!, d(2026, 11, 13, 23, 0)) != pick(QUOTES["far"]!, d(2026, 11, 13, 23, 0)), "")
    check("语录 休息中取自 break 池",
          QUOTES["break"]!.contains(computeState(d(2026, 11, 13, 12, 30), p3).quote), "")

    // 按星期几的语气
    check("语录 工作日语气池 5 组各 14 条",
          WEEKDAY_QUOTES.count == 5 && WEEKDAY_QUOTES.values.allSatisfy { $0.count == 14 }, "")
    check("语录 周一取自周一池",
          WEEKDAY_QUOTES[2]!.contains(workingQuote(5 * 3600, d(2026, 11, 16, 10))), "")
    check("语录 周五取自周五池",
          WEEKDAY_QUOTES[6]!.contains(workingQuote(5 * 3600, d(2026, 11, 20, 10))), "")
    check("语录 周末走原时长池",
          QUOTES["far"]!.contains(workingQuote(5 * 3600, d(2026, 11, 21, 10))), "")
    check("语录 深夜优先于星期语气",
          QUOTES["night"]!.contains(workingQuote(5 * 3600, d(2026, 11, 16, 23))), "")
    check("语录 临下班不按星期",
          QUOTES["minutes"]!.contains(workingQuote(900, d(2026, 11, 16, 10))), "")

    // 隐身一次性写入（用隔离 suite，避免污染真实偏好）
    let suite = UserDefaults(suiteName: "ow-selftest-stealth")!
    let s = Store(defaults: suite)
    s.reveal()
    s.stealthFor(minutes: 30)
    check("隐身30分钟 一次调用即生效", s.isStealth, "")
    s.reveal()
    check("隐身30分钟 可恢复显示", !s.isStealth, "")

    // 天气纯函数
    check("天气 WMO 代码映射",
          weatherSymbol(0) == "sun.max.fill" && weatherSymbol(95) == "cloud.bolt.rain.fill"
          && weatherDescription(0) == L10n.t("Clear", "晴")
          && weatherDescription(95) == L10n.t("Thunderstorm", "雷雨"), "")
    let wx = Weather(temperature: 22.4, code: 2, city: "深圳", high: 26, low: 17)
    check("天气 文案格式", weatherText(wx) == L10n.t("22° Cloudy · 深圳 (17–26°)", "22° 多云 · 深圳（17–26°）"), weatherText(wx))
    check("天气 hover 文案", weatherTooltip(wx) == L10n.t("Today ", "今天 ") + weatherText(wx), "")
    check("天气 主文案", weatherPrimary(wx) == L10n.t("22° Cloudy", "22° 多云"), weatherPrimary(wx))
    check("天气 副文案", weatherSecondary(wx) == L10n.t("深圳 (17–26°)", "深圳（17–26°）"), weatherSecondary(wx))

    let savedLang = L10n.lang
    for lang in [L10n.Lang.en, L10n.Lang.zh] {
        L10n.lang = lang
        let off = computeState(d(2026, 11, 2, 20, 15), cfg())
        let restDay = computeState(d(2026, 11, 1, 11, 0), cfg())
        let noWork = computeState(d(2026, 11, 2, 15, 0), cfg { $0.workdays = [] })
        if lang == .en {
            check("en 下班文案", off.menuShort == "Off" && off.menu == "✅ Off", off.menu)
            check("en 休息文案", restDay.menuShort == "Rest" && restDay.menu == "🎉 Day off", restDay.menu)
            check("en 无班文案", noWork.label == "No shifts scheduled", noWork.label)
            check("en 天气文案", weatherText(wx) == "22° Cloudy · 深圳 (17–26°)", weatherText(wx))
        } else {
            check("zh 下班文案", off.menuShort == "下班" && off.menu == "✅ 下班啦", off.menu)
            check("zh 休息文案", restDay.menuShort == "休息" && restDay.menu == "🎉 休息日", restDay.menu)
            check("zh 无班文案", noWork.label == "永远不用上班", noWork.label)
            check("zh 天气文案", weatherText(wx) == "22° 多云 · 深圳（17–26°）", weatherText(wx))
        }
        let longKeys = ["far", "mid", "hour", "minutes", "final", "night"]
        check("\(lang) 语录池形状",
              QUOTES.count == quotesZH.count && QUOTES.count == 11
              && longKeys.allSatisfy { (QUOTES[$0]?.count ?? 0) >= 18 && QUOTES[$0]?.count == quotesZH[$0]?.count }
              && WEEKDAY_QUOTES.count == 5
              && WEEKDAY_QUOTES.allSatisfy { weekdayQuotesZH[$0.key]?.count == $0.value.count && $0.value.count == 14 },
              QUOTES.map { "\($0.key):\($0.value.count)" }.sorted().joined(separator: " "))
    }
    L10n.lang = savedLang

    let langBefore = L10n.lang
    L10n.apply(1)
    check("语言 强制英文", L10n.lang == .en && L10n.t("Off", "下班") == "Off", "")
    L10n.apply(2)
    check("语言 强制中文", L10n.lang == .zh && L10n.t("Off", "下班") == "下班", "")
    L10n.apply(0)
    let systemZh = (Locale.preferredLanguages.first ?? "en").hasPrefix("zh")
    check("语言 跟随系统", L10n.lang == (systemZh ? .zh : .en), "")
    var clamped = Prefs()
    clamped.language = 9
    var round = Prefs()
    round.language = 2
    let back = (try? JSONEncoder().encode(round)).flatMap { try? JSONDecoder().decode(Prefs.self, from: $0) }
    check("语言 越界回落", clamped.validated().language == 0 && back?.language == 2, "")
    L10n.lang = langBefore

    if failures > 0 { print("SELFTEST FAILED: \(failures) case(s)"); exit(1) }
    print("SELFTEST PASSED (\(cases) cases)")
}

