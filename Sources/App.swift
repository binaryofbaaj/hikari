import Foundation

private func hm(_ d: Date) -> String { let f = DateFormatter(); f.dateFormat = "HH:mm"; return f.string(from: d) }

private func span(_ s: Double) -> String {
    let m = Int((s / 60).rounded())
    if m < 1 { return "less than a minute" }
    if m < 60 { return "\(m) min" }
    return "\(m / 60) h \(String(format: "%02d", m % 60)) m"
}

// What's happening with the light right now, and what's next.
private func message(_ day: Day, now: Date, latitude: Double, longitude: Double) -> String {
    let a = Day.sunAltitude(now, latitude: latitude, longitude: longitude)
    let here = Day.light(a).name
    let next = day.events.first { $0.time > now }
    let goldenNext = day.events.first { $0.time > now && ($0.kind == .goldenStart || $0.kind == .goldenEveningStart) }
    switch here {
    case "golden hour":
        if let end = day.events.first(where: { $0.time > now && ($0.kind == .goldenEnd || $0.kind == .blueEveningEnd || $0.kind == .sunset) }) {
            return "golden hour now · warm light for another \(span(end.time.timeIntervalSince(now)))"
        }
        return "golden hour now"
    case "blue hour":
        return "blue hour now" + (next.map { " · \($0.name) in \(span($0.time.timeIntervalSince(now)))" } ?? "")
    case "daylight":
        if let g = goldenNext { return "golden hour in \(span(g.time.timeIntervalSince(now)))  (\(hm(g.time)))" }
        return "daylight"
    default:
        if let n = next { return "\(here) · \(n.name) in \(span(n.time.timeIntervalSince(now)))  (\(hm(n.time)))" }
        return here + " · the light returns tomorrow"
    }
}

private func compose(w: Int, h: Int, place: Place, day: Day, yesterday: Day, now: Date, today: Bool, live: Bool) -> Canvas {
    var c = Canvas(w, h)
    let f = DateFormatter(); f.dateFormat = "EEEE d MMMM"
    c.text(2, 0, "光 hikari   \(place.name)   \(f.string(from: day.start))", 250)
    if live {
        let keys = "← → days   t today   q quit"
        if w > 70 { c.text(w - keys.count - 2, 0, keys, 239) }
    }

    // ------------------------------------------------ the Sun's arc over the day
    let left = 2, width = w - 4
    let top = 2, chartH = max(6, h - 16), base = top + chartH
    let maxAlt = max(10, day.altitude.max() ?? 10) + 6, minAlt = -22.0
    func col(_ minute: Double) -> Int { left + Int(minute / 1440 * Double(width - 1)) }
    func row(_ alt: Double) -> Int { top + Int((maxAlt - alt) / (maxAlt - minAlt) * Double(chartH - 1)) }
    let horizon = row(0)
    for x in 0..<width {
        let minute = Double(x) / Double(width - 1) * 1440
        let a = day.altitude[min(1440, Int(minute))]
        let light = Day.light(a).colour
        for y in top..<base {
            let k = y < horizon ? 0.55 + 0.45 * Double(y - top) / Double(max(1, horizon - top)) : 0.22
            c.sky(left + x, y, (light.0 * k, light.1 * k, light.2 * k))
        }
        c.put(left + x, horizon, "─", 240)
    }
    for x in 0..<width { // the path
        let minute = Double(x) / Double(width - 1) * 1440
        let a = day.altitude[min(1440, Int(minute))]
        let y = row(a)
        if y >= top && y < base { c.put(left + x, y, a > 0 ? "·" : ".", a > 0 ? 230 : 61) }
    }
    if today {
        let minute = now.timeIntervalSince(day.start) / 60
        if minute >= 0 && minute <= 1440 {
            let a = day.altitude[min(1440, Int(minute))], x = col(minute), y = row(a)
            if a > -0.833 {
                for (dx, dy) in [(-2, 0), (2, 0), (-1, -1), (1, -1), (-1, 1), (1, 1)] where c.inside(x + dx, y + dy) && y + dy < horizon {
                    c.put(x + dx, y + dy, dy == 0 ? "-" : dx * dy < 0 ? "/" : "\\", 222)
                }
                c.put(x, y, "O", 226)
            } else {
                c.put(x, max(top, min(base - 1, y)), "o", 61)
            }
        }
    }

    // ------------------------------------------------ the ribbon
    let ribbon = base + 1
    for x in 0..<width {
        let a = day.altitude[min(1440, Int(Double(x) / Double(width - 1) * 1440))]
        let light = Day.light(a).colour
        c.sky(left + x, ribbon, light); c.sky(left + x, ribbon + 1, light)
    }
    if today {
        let x = col(now.timeIntervalSince(day.start) / 60)
        c.put(x, ribbon, "▼", 255); c.put(x, ribbon + 1, "│", 255)
    }
    for hour in stride(from: 0, through: 24, by: width > 90 ? 2 : 3) {
        let x = col(Double(hour) * 60), label = String(format: "%02d", hour % 24)
        c.text(min(w - 3, x), ribbon + 2, label, hour == 12 ? 250 : 242)
    }

    // ------------------------------------------------ the moments
    var y = ribbon + 4
    let middle = day.events.first { $0.kind == .noon }?.time ?? day.start.addingTimeInterval(day.altitude.indices.max { day.altitude[$0] < day.altitude[$1] }.map { Double($0) * 60 } ?? 43200)
    let morning = day.events.filter { $0.time < middle }
    let evening = day.events.filter { $0.time >= middle }
    let next = today ? day.events.first { $0.time > now } : nil
    let colW = max(26, width / 3)
    for (i, list) in [morning, evening].enumerated() {
        for (j, e) in list.enumerated() where y + j < h - 3 {
            let isNext = next.map { $0.time == e.time } ?? false
            c.text(left + i * colW, y + j, hm(e.time), isNext ? 231 : 248)
            c.text(left + i * colW + 7, y + j, e.name, isNext ? 223 : 244)
        }
    }
    let rises = day.events.contains { $0.kind == .sunrise || $0.kind == .sunset }
    if !rises {
        let up = (day.altitude.min() ?? 0) > -0.833
        let note = up ? "midnight sun: the sun doesn't set today" : "polar night: the sun doesn't rise today"
        c.text(left, day.events.isEmpty ? y : h - 4, note, 223)
    }
    // day length, and the change since yesterday
    let change = day.length - yesterday.length
    let lengthText = (day.length < 60 ? "no daylight" : day.length > 86340 ? "24 hours of daylight" : "\(span(day.length)) of daylight") + (abs(change) >= 1 ? String(format: " · %d m %02d s %@ than yesterday", Int(abs(change)) / 60, Int(abs(change)) % 60, change > 0 ? "longer" : "shorter") : "")
    if w - left - colW * 2 > Canvas.width(lengthText) { c.text(left + colW * 2, y, lengthText, 245) }
    else { c.text(left, h - 3, lengthText, 245) }
    y = h - 1
    if today { c.text(left, y, message(day, now: now, latitude: place.latitude, longitude: place.longitude), 230) }
    if place.guessed == true && w > 100 {
        let hint = "(place guessed from your time zone: hikari --city NAME)"
        c.text(w - hint.count - 2, y, hint, 238)
    }
    return c
}

@main struct Hikari {
    static let usage = """
    hikari: today's light, from first light to last.

      hikari                         Today (← → other days, t today, q quit)
      hikari --line                  One line: what the light is doing and what's next
      hikari --city Lisbon           Set your place by name (saved)
      hikari --here 38.7,-9.1        Set your place by coordinates (saved, never sent anywhere)
      hikari --date 2027-06-21       Another day
      hikari --once                  Print once and exit
      hikari --forget                Forget your place
    """

    static func main() {
        Place.app = "hikari"
        var args = Array(CommandLine.arguments.dropFirst())
        if args.contains("--help") || args.contains("-h") { print(usage); return }
        func take(_ flag: String) -> String? {
            guard let i = args.firstIndex(of: flag) else { return nil }
            guard i + 1 < args.count else { fail("\(flag) needs a value") }
            let v = args[i + 1]; args.removeSubrange(i...i + 1); return v
        }
        if args == ["--forget"] { Place.forget(); print("Forgotten."); return }
        var place = Place.load()
        if let city = take("--city") {
            guard let p = Place.find(city: city) else { fail("Couldn't find \(city). Try --here LAT,LON instead.") }
            place = p; try? place.save(); print("Saved \(p.name).")
        }
        if let here = take("--here") {
            guard let p = Place.parse(coordinates: here) else { fail("Use --here LAT,LON, for example --here 38.7,-9.1") }
            place = p; try? place.save(); print("Saved \(p.name).")
        }
        var now = Date(), fixedDay: Date?
        if let d = take("--date") {
            let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
            guard let p = f.date(from: d) else { fail("Use --date YYYY-MM-DD") }
            fixedDay = p
        }
        if let at = take("--at") { // for pictures: pretend it's this time
            let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd HH:mm"
            guard let p = f.date(from: at) else { fail("Use --at \"YYYY-MM-DD HH:MM\"") }
            now = p
        }
        let once = args.contains("--once"), line = args.contains("--line")
        args.removeAll { $0 == "--once" || $0 == "--line" }
        guard args.isEmpty else { fail(usage) }
        let lat = place.latitude, lon = place.longitude
        let cal = Calendar.current

        if line {
            let day = Day(now, latitude: lat, longitude: lon)
            var text = message(day, now: now, latitude: lat, longitude: lon)
            if let set = day.events.first(where: { $0.kind == .sunset && $0.time > now }) { text += " · sunset \(hm(set.time))" }
            print("☀ " + text)
            return
        }

        let env = ProcessInfo.processInfo.environment
        let tty = isatty(STDOUT_FILENO) == 1
        let color = env["NO_COLOR"] == nil && (tty || env["FORCE_COLOR"] != nil)
        var shown = fixedDay ?? now
        func frame(_ w: Int, _ h: Int, live: Bool) -> String {
            let day = Day(shown, latitude: lat, longitude: lon)
            let before = Day(cal.date(byAdding: .day, value: -1, to: shown)!, latitude: lat, longitude: lon)
            let today = cal.isDate(shown, inSameDayAs: now)
            return compose(w: w, h: h, place: place, day: day, yesterday: before, now: now, today: today, live: live).render(color: color)
        }
        if once || !tty || isatty(STDIN_FILENO) != 1 {
            var (w, h) = tty ? terminalSize() : (100, 30)
            if let c = env["COLUMNS"].flatMap(Int.init), let l = env["LINES"].flatMap(Int.init) { (w, h) = (c, l) }
            print(frame(w, h - 1, live: false))
            return
        }

        signal(SIGINT) { _ in quitFlag = 1 }
        signal(SIGTERM) { _ in quitFlag = 1 }
        signal(SIGHUP) { _ in quitFlag = 1 }
        let terminal = Terminal()
        terminal.open()
        defer { terminal.close() }
        var size = (0, 0), lastDraw = Date.distantPast, dirty = true
        while quitFlag == 0 {
            for key in terminal.keys() {
                switch key {
                case 113, 81, 3: quitFlag = 1
                case 62, 108, 110: shown = cal.date(byAdding: .day, value: 1, to: shown)!; dirty = true
                case 60, 104, 98: shown = cal.date(byAdding: .day, value: -1, to: shown)!; dirty = true
                case 116, 84: shown = Date(); dirty = true
                default: break
                }
            }
            now = Date()
            let s = terminalSize()
            if s != size || dirty || now.timeIntervalSince(lastDraw) > 20 { // the light changes slowly
                write((s != size ? "\u{1b}[2J" : "") + "\u{1b}[H" + frame(s.0, s.1, live: true))
                size = s; dirty = false; lastDraw = now
            }
            usleep(60_000)
        }
    }

    static func fail(_ message: String) -> Never {
        FileHandle.standardError.write(Data("hikari: \(message)\n".utf8))
        exit(1)
    }
}
