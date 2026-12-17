import Foundation

/// The session he's owed next, from state.json: review.py's rule ("THE PICKER"), as
/// index.html and the Claude-app widget (widget/claude/widget.js) run it. The weekly
/// template and the football nights are his settled ones (CLAUDE.md): constants here, as
/// in that widget.
struct Plan {
    struct Lift {
        var name: String
        var load: String
        var sets: String
        /// Last time, from the load review: "12 Dec · 30kg × 12, 10, 8".
        var last: String?
    }
    struct Match {
        var inDays: Int
        var day: Int
        var start: Int
        var end: Int
        var kind: String
        var venue: String
    }

    var sid: String
    var name: String
    var short: String
    /// Days from today: 0 today, 1 tomorrow.
    var inDays: Int
    /// "Today", "Tomorrow", "Sat".
    var when: String
    /// "Sat 19 Dec".
    var date: String
    var lifts: [Lift]
    var match: Match?
    /// For the week (XL): today, the planned day, and the day each lift was last done.
    var today: Int
    var day: Int
    var done: [String: Int]
    /// The last session is logged but tonight's review hasn't moved the loads yet.
    var pending: Bool

    static let order = ["upper_a", "upper_b", "upper_c", "lower"]
    static let names = ["upper_a": "Upper A", "upper_b": "Upper B", "upper_c": "Upper C", "lower": "Lower"]
    static let shorts = ["upper_a": "Up A", "upper_b": "Up B", "upper_c": "Up C", "lower": "Legs"]
    static let tags = ["upper_a": "A", "upper_b": "B", "upper_c": "C", "lower": "L"]
    /// Weekday of each lift, 0 Sunday.
    static let liftDay = ["upper_a": 1, "upper_b": 4, "upper_c": 6, "lower": 0]
    static let onDay = [1: "upper_a", 4: "upper_b", 6: "upper_c", 0: "lower"]
    static let ball: [Int: (start: Int, end: Int, kind: String, venue: String)] = [
        2: (20, 22, "7-a-side", "Shelton College"),
        5: (20, 22, "9-a-side", "ICS@Clementi"),
    ]

    // MARK: Days as numbers (days since 1970-01-01, a Thursday)

    static func day(_ y: Int, _ m: Int, _ d: Int) -> Int {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC") ?? .current
        let date = utc.date(from: DateComponents(year: y, month: m, day: d)) ?? Date(timeIntervalSince1970: 0)
        return Int((date.timeIntervalSince1970 / 86400).rounded(.down))
    }

    /// "2026-12-17" (or with a time after it).
    static func day(_ iso: String?) -> Int? {
        guard let iso, iso.count >= 10 else { return nil }
        let p = iso.prefix(10).split(separator: "-").compactMap { Int($0) }
        guard p.count == 3 else { return nil }
        return day(p[0], p[1], p[2])
    }

    static func today(_ now: Date) -> Int {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: now)
        return day(c.year ?? 1970, c.month ?? 1, c.day ?? 1)
    }

    static func weekday(_ day: Int) -> Int { ((day % 7) + 7 + 4) % 7 }
    /// Monday 0 … Sunday 6.
    static func off(_ wd: Int) -> Int { (wd + 6) % 7 }

    static func say(_ day: Int, _ format: String) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = format
        return f.string(from: Date(timeIntervalSince1970: Double(day) * 86400))
    }

    // MARK: The picker

    /// Lower on Sunday if not done that week; else the upper session due by that day and not
    /// done this week that has gone longest; on the first lift day with nothing due, the next
    /// one not done.
    static func pick(_ day: Int, _ done: [String: Int], forward: Bool) -> String? {
        let wd = weekday(day), monday = day - off(wd)
        let week = { (sid: String) in (done[sid] ?? Int.min) >= monday }
        let index = { (sid: String) in order.firstIndex(of: sid) ?? 0 }
        if onDay[wd] == "lower" && !week("lower") { return "lower" }
        let due = order.filter { $0 != "lower" && off(liftDay[$0] ?? 0) <= off(wd) && !week($0) }
            .sorted { a, b in
                let x = done[a] ?? Int.min, y = done[b] ?? Int.min
                return x != y ? x < y : index(a) < index(b)
            }
        if let first = due.first { return first }
        guard forward else { return nil }
        return order.filter { !week($0) }
            .sorted { a, b in
                let x = off(liftDay[a] ?? 0), y = off(liftDay[b] ?? 0)
                return x != y ? x < y : index(a) < index(b)
            }.first
    }

    init?(_ s: StateFile?, review: ReviewFile? = nil, now: Date) {
        guard let s, let slots = s.slots else { return nil }
        let today = Plan.today(now)
        var done: [String: Int] = [:]
        for sid in Plan.order { if let d = Plan.day(s.last_done?[sid]) { done[sid] = d } }
        let last = s.last_session
        if let type = last?.type, Plan.order.contains(type), let ls = Plan.day(last?.date), !((done[type] ?? Int.min) >= ls) {
            done[type] = ls
        }
        let lifted = Plan.order.contains { done[$0] == today }
        var sid = "upper_a", day = today
        for i in 0..<8 {
            let x = today + i
            if Plan.onDay[Plan.weekday(x)] == nil || (i == 0 && lifted) { continue }
            if let got = Plan.pick(x, done, forward: i == 0) {
                sid = got
                day = x
                break
            }
        }
        let name = Plan.names[sid] ?? sid, ahead = day - today
        self.sid = sid
        self.name = name
        short = Plan.shorts[sid] ?? name
        inDays = ahead
        when = ahead == 0 ? "Today" : ahead == 1 ? "Tomorrow" : Plan.say(day, "EEE")
        date = Plan.say(day, "EEE d MMM")
        let reviewed = review?.review?[sid] ?? []
        var lifts: [Lift] = []
        for (i, e) in (slots[sid] ?? []).enumerated() {
            guard let n = e.name, !n.isEmpty else { continue }
            let r = reviewed.first(where: { $0.slot == i + 1 && $0.name == n }) ?? reviewed.first(where: { $0.name == n })
            let lastText: String? = r?.last?.first
            lifts.append(Lift(name: Plan.shortName(n), load: Plan.loadOf(e), sets: Plan.setsOf(e),
                              last: lastText.map { Plan.lastLine($0) }))
        }
        self.lifts = lifts
        self.today = today
        self.day = day
        self.done = done
        let hour = Calendar.current.component(.hour, from: now)
        var match: Match?
        for k in 0..<8 {
            guard let m = Plan.ball[Plan.weekday(today + k)], !(k == 0 && hour >= m.end) else { continue }
            match = Match(inDays: k, day: today + k, start: m.start, end: m.end, kind: m.kind, venue: m.venue)
            break
        }
        self.match = match
        let after = s.rx_after ?? ""
        if let d = last?.date, !d.isEmpty, let n = last?.name {
            pending = d + " " + n != after && d >= String(after.prefix(10))
        } else {
            pending = false
        }
    }

    // MARK: How a lift reads

    /// "Incline Bench Press (Barbell)" → "Incline Bench Press"; "Bench Press (Dumbbell)" →
    /// "DB Bench Press"; "Row (Cable)" → "Cable Row".
    static func shortName(_ n: String) -> String {
        for tail in [" (Barbell)", " (Machine)", " (Plate Loaded)"] where n.hasSuffix(tail) {
            return String(n.dropLast(tail.count))
        }
        if n.hasSuffix(" (Dumbbell)") { return "DB " + n.dropLast(11) }
        if n.hasSuffix(" (Cable)") { return "Cable " + n.dropLast(8) }
        return n
    }

    static func num(_ x: Double) -> String {
        let r = (x * 100).rounded() / 100
        return r == r.rounded() ? String(Int(r)) : String(r)
    }

    static func loadOf(_ e: StateFile.Slot) -> String {
        let load = e.load ?? 0, unit = e.unit ?? "kg"
        if unit == "BW" { return load > 0 ? "BW+" + num(load) : "BW" }
        return num(load) + unit
    }

    /// "4 × 5–8": a dash between two numbers becomes an en dash.
    static func setsOf(_ e: StateFile.Slot) -> String {
        let reps = Array(e.reps ?? "")
        var out = ""
        for (i, ch) in reps.enumerated() {
            if ch == "-", i > 0, i < reps.count - 1, reps[i - 1].isNumber, reps[i + 1].isNumber { out.append("–") }
            else { out.append(ch) }
        }
        return "\(e.sets ?? 0) × " + out
    }

    /// "12-12 30kg × 12, 10, 8" → "12 Dec · 30kg × 12, 10, 8".
    static func lastLine(_ t: String) -> String {
        let parts = t.split(separator: " ", maxSplits: 1).map(String.init)
        let md = parts.first?.split(separator: "-").compactMap { Int($0) } ?? []
        guard parts.count == 2, md.count == 2, (1...12).contains(md[0]) else { return t }
        let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        return "\(md[1]) \(months[md[0] - 1]) · " + parts[1]
    }

    /// "7-a-side" → "7s".
    static func side(_ kind: String) -> String { String(kind.prefix(1)) + "s" }

    /// "8–10pm".
    static func hours(_ m: Match) -> String {
        "\(m.start % 12 == 0 ? 12 : m.start % 12)–\(m.end % 12 == 0 ? 12 : m.end % 12)" + (m.end >= 12 ? "pm" : "am")
    }
}
