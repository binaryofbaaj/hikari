import Foundation

// The Sun's altitude through a day, and the moments that matter to anyone who likes light.
struct Day {
    let start: Date                     // local midnight
    let altitude: [Double]              // every minute, 0..<1441
    let events: [Event]
    let length: Double                  // seconds of daylight

    struct Event { let name: String, time: Date, kind: Kind }
    enum Kind { case dawn, blueStart, goldenStart, sunrise, goldenEnd, noon, goldenEveningStart, sunset, blueEveningEnd, dusk }

    static func sunAltitude(_ date: Date, latitude: Double, longitude: Double) -> Double {
        let s = Planets.sunPosition(date)
        return Observer(latitude: latitude, longitude: longitude, date: date).horizontal(ra: s.ra, dec: s.dec).alt
    }

    init(_ day: Date, latitude: Double, longitude: Double, calendar: Calendar = .current) {
        let begin = calendar.startOfDay(for: day)
        let alt = (0...1440).map { Day.sunAltitude(begin.addingTimeInterval(Double($0) * 60), latitude: latitude, longitude: longitude) }
        start = begin; altitude = alt
        // The minute (interpolated) where altitude crosses `level` going up or down.
        func crossing(_ level: Double, rising: Bool) -> Date? {
            for i in 0..<1440 {
                let a = alt[i], b = alt[i + 1]
                if rising ? (a < level && b >= level) : (a >= level && b < level) {
                    let f = (level - a) / (b - a)
                    return begin.addingTimeInterval((Double(i) + f) * 60)
                }
            }
            return nil
        }
        var e: [Event] = []
        func add(_ name: String, _ d: Date?, _ k: Kind) { if let d { e.append(Event(name: name, time: d, kind: k)) } }
        add("first light", crossing(-12, rising: true), .dawn)
        add("blue hour", crossing(-6, rising: true), .blueStart)
        add("golden hour", crossing(-4, rising: true), .goldenStart)
        add("sunrise", crossing(-0.833, rising: true), .sunrise)
        add("golden hour ends", crossing(6, rising: true), .goldenEnd)
        if let peak = alt.indices.max(by: { alt[$0] < alt[$1] }), alt[peak] > -0.833 {
            add("solar noon", begin.addingTimeInterval(Double(peak) * 60), .noon)
        }
        add("golden hour", crossing(6, rising: false), .goldenEveningStart)
        add("sunset", crossing(-0.833, rising: false), .sunset)
        add("blue hour ends", crossing(-6, rising: false), .blueEveningEnd)
        add("last light", crossing(-12, rising: false), .dusk)
        events = e.sorted { $0.time < $1.time }
        if let rise = e.first(where: { $0.kind == .sunrise }), let set = e.first(where: { $0.kind == .sunset }), set.time > rise.time {
            length = set.time.timeIntervalSince(rise.time)   // exact, from the crossings
        } else {
            length = Double(alt.dropLast().filter { $0 > -0.833 }.count) * 60
        }
    }

    // The light at a given altitude, as a colour and a name.
    static func light(_ a: Double) -> (name: String, colour: (Double, Double, Double)) {
        switch a {
        case ..<(-18): return ("night", (12, 14, 30))
        case ..<(-12): return ("astronomical twilight", mix3((12, 14, 30), (28, 34, 78), (a + 18) / 6))
        case ..<(-6): return ("nautical twilight", mix3((28, 34, 78), (52, 74, 150), (a + 12) / 6))
        case ..<(-4): return ("blue hour", mix3((52, 74, 150), (92, 112, 186), (a + 6) / 2))
        case ..<6: return ("golden hour", a < 0 ? mix3((196, 118, 102), (238, 156, 88), (a + 4) / 4) : mix3((244, 176, 92), (246, 208, 132), a / 6))
        default: return ("daylight", mix3((186, 214, 236), (118, 172, 226), min(1, (a - 6) / 40)))
        }
    }
}
