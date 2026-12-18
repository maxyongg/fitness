import SwiftUI
import WidgetKit

/// Last night (build 22): time asleep, bed to up, the stages, HRV and resting heart rate,
/// as the app's Sleep tab has them, from data/health.json; the medium and large ones draw
/// the night's stages over time from data/hr/sleep-YYYY-MM.json. A tap opens Sleep. From
/// build 25 in the session widget's look: the system font, see-through tiles, and a ↻.
struct SleepWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "sleep", provider: SleepTimeline()) { entry in
            SleepView(entry: entry)
                .containerBackground(for: .widget) { Look.ground }
                .widgetURL(URL(string: "matchday://sleep"))
        }
        .configurationDisplayName("Last night")
        .description("How long you slept, and the stages, from your watch.")
        .supportedFamilies(Sizes.all)
    }
}

struct SleepEntry: TimelineEntry {
    let date: Date
    let night: Night?
    let spans: [Span]
    /// His usual, from the nights before this one (XL), and where the timeline starts in
    /// the day, in minutes, for the hour marks.
    var usual: Usual? = nil
    var base: Int? = nil
}

/// His usual night, as the Sleep tab works it out: the median of up to 28 nights before
/// this one, once there are 14 (index.html, NORMAL_NIGHTS and NORMAL_SPAN).
struct Usual {
    var asleep: Double?
    var awake: Double?
    var hrv: Double?
    var rhr: Double?
    var hr: Double?
    /// Each stage's share of the sleep; awake's of the whole night.
    var share: [String: Double]

    static func of(_ before: [Night]) -> Usual? {
        guard before.count >= 14 else { return nil }
        func med(_ f: (Night) -> Double?) -> Double? {
            let v = before.compactMap(f).sorted()
            guard !v.isEmpty else { return nil }
            let m = v.count / 2
            return v.count % 2 == 1 ? v[m] : (v[m - 1] + v[m]) / 2
        }
        var share: [String: Double] = [:]
        for k in ["deep", "core", "rem"] {
            share[k] = med { n in (n.asleep ?? 0) > 0 ? (n.stages?[k] ?? 0) / (n.asleep ?? 1) : nil }
        }
        share["awake"] = med { n in
            let whole = (n.asleep ?? 0) + (n.awake ?? 0)
            return whole > 0 ? (n.awake ?? 0) / whole : nil
        }
        return Usual(asleep: med { $0.asleep }, awake: med { $0.awake ?? 0 }, hrv: med { $0.hrv },
                     rhr: med { $0.rhr }, hr: med { $0.hr?.avg }, share: share)
    }
}

struct SleepTimeline: TimelineProvider {
    func placeholder(in context: Context) -> SleepEntry { SleepEntry(date: Date(), night: nil, spans: []) }

    func getSnapshot(in context: Context, completion: @escaping (SleepEntry) -> Void) {
        Task { completion(await read(Date())) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SleepEntry>) -> Void) {
        Task {
            let now = Date()
            let entry = await read(now)
            // In the morning, until last night is in, look every 30 minutes; else every 2 hours.
            let hour = Calendar.current.component(.hour, from: now)
            let waiting = entry.night?.date != Plan.say(Plan.today(now), "yyyy-MM-dd") && hour >= 4 && hour < 13
            var entries = [entry]
            // At midnight "last night" becomes "Tue night": the same night, said again.
            if let midnight = Calendar.current.nextDate(after: now, matching: DateComponents(hour: 0, minute: 0, second: 1),
                                                        matchingPolicy: .nextTime) {
                entries.append(SleepEntry(date: midnight, night: entry.night, spans: entry.spans,
                                          usual: entry.usual, base: entry.base))
            }
            completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(waiting ? 30 * 60 : 120 * 60))))
        }
    }

    private func read(_ now: Date) async -> SleepEntry {
        let health = Store.decode(HealthFile.self, await Store.get("data/health.json"))
        let all = (health?.nights ?? []).filter { ($0.date ?? "").count == 10 && ($0.asleep ?? 0) > 0 }
            .sorted { ($0.date ?? "") < ($1.date ?? "") }
        let night = all.last
        var spans: [Span] = []
        var base: Int?
        if let date = night?.date {
            let month = Store.decode(SleepMonth.self, await Store.get("data/hr/sleep-" + String(date.prefix(7)) + ".json"))
            spans = month?.nights?[date]?.stages ?? []
            base = SleepTimeline.minuteOfDay(month?.nights?[date]?.t0)
        }
        return SleepEntry(date: now, night: night, spans: spans,
                          usual: Usual.of(Array(all.dropLast().suffix(28))), base: base)
    }

    /// "2026-12-16T23:20" → 1400.
    static func minuteOfDay(_ t0: String?) -> Int? {
        guard let t0, t0.count >= 16 else { return nil }
        let c = Array(t0)
        guard let h = Int(String(c[11...12])), let m = Int(String(c[14...15])) else { return nil }
        return h * 60 + m
    }
}

struct SleepView: View {
    let entry: SleepEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var mode

    var paint: Paint { Paint(mode) }

    var body: some View {
        if let n = entry.night {
            switch family {
            case .accessoryInline: Label("Slept " + dur(n.asleep), systemImage: "bed.double")
            case .accessoryCircular: circular(n)
            case .accessoryRectangular: rectangular(n)
            case .systemSmall: small(n)
            case .systemMedium: medium(n)
            case .systemLarge: large(n)
            // XL: the iPad's, and from iOS 27 the iPhone's (Sizes.all).
            default: xl(n)
            }
        } else {
            VStack(alignment: .leading, spacing: 2) {
                Image(systemName: "moon.zzz.fill").font(.system(size: 24)).foregroundStyle(paint.accent)
                Spacer(minLength: 0)
                Text("Last night").font(.system(size: 15)).foregroundStyle(paint.ink2)
                Text("No nights yet").font(.system(size: 20, weight: .bold)).foregroundStyle(paint.ink)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    // MARK: Words

    /// "7h 12m".
    func dur(_ m: Double?) -> String {
        let t = Int((m ?? 0).rounded())
        return t >= 60 ? "\(t / 60)h \(String(format: "%02d", t % 60))m" : "\(t)m"
    }

    /// "Last night" for the night that ended this morning, else "Tue night" (dated by the
    /// morning it ended, so the night before that day).
    func which(_ n: Night) -> String {
        guard let d = Plan.day(n.date) else { return "Last night" }
        let today = Plan.today(entry.date)
        if d == today { return "Last night" }
        return Plan.say(d - 1, "EEE") + " night"
    }

    func stage(_ n: Night, _ k: String) -> Double {
        k == "awake" ? (n.awake ?? 0) : (n.stages?[k] ?? 0)
    }

    func stageName(_ k: String) -> String { k == "rem" ? "REM" : k.capitalized }

    private func vitals(_ n: Night) -> String {
        var out: [String] = []
        if let v = n.hrv { out.append("HRV \(Int(v.rounded()))") }
        if let v = n.rhr { out.append("RHR \(Int(v.rounded()))") }
        return out.joined(separator: " · ")
    }

    // MARK: Lock Screen

    private func circular(_ n: Night) -> some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Image(systemName: "moon.zzz.fill").font(.system(size: 13)).widgetAccentable()
                Text(clock(n.asleep)).font(.system(size: 15, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6)
            }
            .padding(4)
        }
    }

    /// "7:12".
    private func clock(_ m: Double?) -> String {
        let t = Int((m ?? 0).rounded())
        return "\(t / 60):" + String(format: "%02d", t % 60)
    }

    private func rectangular(_ n: Night) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(which(n) + " · " + dur(n.asleep)).font(.headline).widgetAccentable()
            Text((n.start ?? "") + "–" + (n.end ?? ""))
            Text(["Deep " + dur(stage(n, "deep")), vitals(n)].filter { !$0.isEmpty }.joined(separator: " · "))
                .foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Home Screen

    /// Which night, the time asleep, bed to up (and his usual, on the XL), and ↻ at the
    /// right on the bigger sizes.
    func hero(_ n: Night, size: CGFloat, refresh: Bool = false, usual: Bool = false) -> some View {
        let minor: CGFloat = size >= 30 ? 15 : 13
        var span = (n.start ?? "") + " → " + (n.end ?? "")
        if usual, let u = entry.usual?.asleep { span += " · usual " + dur(u) }
        return HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(which(n))
                    .font(.system(size: minor))
                    .foregroundStyle(which(n) == "Last night" ? paint.ink2 : paint.amber)
                Text(dur(n.asleep))
                    .font(.system(size: size, weight: .bold).monospacedDigit())
                    .foregroundStyle(paint.ink)
                    .minimumScaleFactor(0.7)
                    .widgetAccentable()
                Text(span)
                    .font(.system(size: minor).monospacedDigit())
                    .foregroundStyle(paint.ink2)
                    .minimumScaleFactor(0.8)
            }
            .lineLimit(1)
            if refresh {
                Spacer(minLength: 0)
                RefreshButton(paint: paint).padding(.top, -4).padding(.trailing, -6)
            }
        }
    }

    /// Deep, core, REM and awake as one bar, each its share of the night.
    func bar(_ n: Night) -> some View {
        let parts = ["deep", "core", "rem", "awake"].map { ($0, stage(n, $0)) }.filter { $0.1 > 0 }
        let whole = max(1, parts.reduce(0) { $0 + $1.1 })
        return GeometryReader { g in
            HStack(spacing: 2) {
                ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                    RoundedRectangle(cornerRadius: 3)
                        .fill(paint.stage(part.0))
                        .frame(width: max(2, (g.size.width - CGFloat(parts.count - 1) * 2) * CGFloat(part.1 / whole)))
                }
            }
        }
        .frame(height: 8)
    }

    private func key(_ n: Night, _ stages: [String] = ["deep", "core", "rem", "awake"], size: CGFloat = 12) -> some View {
        HStack(spacing: 10) {
            ForEach(stages, id: \.self) { k in
                HStack(spacing: 4) {
                    Circle().fill(paint.stage(k)).frame(width: 7, height: 7)
                    Text(stageName(k) + " " + dur(stage(n, k)))
                        .font(.system(size: size).monospacedDigit())
                        .foregroundStyle(paint.ink2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
        }
    }

    private func small(_ n: Night) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            hero(n, size: 28)
            Spacer(minLength: 0)
            bar(n)
            Text(vitals(n)).font(.system(size: 12)).foregroundStyle(paint.ink3).lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func medium(_ n: Night) -> some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                hero(n, size: 28)
                Spacer(minLength: 0)
                Text(vitals(n)).font(.system(size: 12)).foregroundStyle(paint.ink3).lineLimit(1)
            }
            .frame(width: 118, alignment: .leading)
            VStack(alignment: .leading, spacing: 6) {
                if entry.spans.isEmpty {
                    Spacer(minLength: 0)
                    bar(n)
                    Spacer(minLength: 0)
                } else {
                    Stages(spans: entry.spans, paint: paint)
                }
                key(n, ["deep", "rem", "awake"], size: 11)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func large(_ n: Night) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            hero(n, size: 34, refresh: true, usual: true)
            if entry.spans.isEmpty { bar(n) } else {
                Stages(spans: entry.spans, paint: paint, base: entry.base).frame(maxHeight: .infinity)
            }
            key(n)
            Text(vitals(n)).font(.system(size: 13)).foregroundStyle(paint.ink3).lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

extension SleepView {
    // MARK: XL (build 23, the size he uses)

    /// Time asleep against his usual, the night's stages over time with the hours along the
    /// bottom, each stage's share against his usual share, and HRV, resting and sleeping
    /// heart rate and time awake, each with his usual. Side by side when the widget is wide,
    /// one under the other when it isn't.
    func xl(_ n: Night) -> some View {
        GeometryReader { g in
            if g.size.width > g.size.height * 1.3 {
                HStack(alignment: .top, spacing: 20) {
                    VStack(alignment: .leading, spacing: 10) {
                        hero(n, size: 34, usual: true)
                        Spacer(minLength: 8)
                        tiles(n)
                    }
                    .frame(width: g.size.width * 0.4, alignment: .leading)
                    VStack(alignment: .leading, spacing: 12) {
                        HStack { Spacer(minLength: 0); RefreshButton(paint: paint).padding(.top, -4).padding(.trailing, -6) }
                            .frame(height: 24)
                        chartXL(n)
                        stageRows(n)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 14) {
                    hero(n, size: 34, refresh: true, usual: true)
                    chartXL(n)
                    stageRows(n)
                    tiles(n)
                }
            }
        }
    }

    @ViewBuilder
    private func chartXL(_ n: Night) -> some View {
        if entry.spans.isEmpty {
            bar(n)
        } else {
            Stages(spans: entry.spans, paint: paint, base: entry.base).frame(maxHeight: .infinity)
        }
    }

    private func share(_ n: Night, _ k: String) -> Double {
        let whole = k == "awake" ? (n.asleep ?? 0) + (n.awake ?? 0) : (n.asleep ?? 0)
        return whole > 0 ? min(1, stage(n, k) / whole) : 0
    }

    /// Each stage: its minutes, its share as a bar, and a mark at his usual share.
    private func stageRows(_ n: Night) -> some View {
        VStack(spacing: 8) {
            ForEach(["deep", "core", "rem", "awake"], id: \.self) { k in
                stageRow(n, k)
            }
        }
    }

    private func stageRow(_ n: Night, _ k: String) -> some View {
        let part = share(n, k)
        return HStack(spacing: 8) {
            Circle().fill(paint.stage(k)).frame(width: 8, height: 8)
            Text(stageName(k))
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(paint.ink)
                .frame(width: 48, alignment: .leading)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(paint.well)
                    Capsule().fill(paint.stage(k)).frame(width: max(4, g.size.width * CGFloat(part)))
                    if let u = entry.usual?.share[k] {
                        Rectangle().fill(paint.ink)
                            .frame(width: 2, height: 12)
                            .offset(x: g.size.width * CGFloat(min(1, u)) - 1)
                    }
                }
            }
            .frame(height: 8)
            Text(dur(stage(n, k)) + (k == "awake" ? "" : " · \(Int((part * 100).rounded()))%"))
                .font(.system(size: 13).monospacedDigit())
                .foregroundStyle(paint.ink2)
                .lineLimit(1)
                .frame(width: 92, alignment: .trailing)
        }
        .frame(height: 14)
    }

    private func tiles(_ n: Night) -> some View {
        let u = entry.usual
        let int = { (v: Double?) -> String? in v.map { String(Int($0.rounded())) } }
        return Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 8) {
            GridRow {
                tile("HRV", int(n.hrv).map { $0 + " ms" }, int(u?.hrv))
                tile("Resting HR", int(n.rhr).map { $0 + " bpm" }, int(u?.rhr))
            }
            GridRow {
                tile("Sleeping HR", int(n.hr?.avg).map { $0 + " bpm" }, int(u?.hr))
                tile("Awake", dur(n.awake), u?.awake.map { dur($0) })
            }
        }
    }

    private func tile(_ label: String, _ value: String?, _ usual: String?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.system(size: 13)).foregroundStyle(paint.ink2)
            Text(value ?? "—")
                .font(.system(size: 22, weight: .bold).monospacedDigit())
                .foregroundStyle(paint.ink)
                .minimumScaleFactor(0.7)
            Text(usual.map { "usual " + $0 } ?? " ")
                .font(.system(size: 12).monospacedDigit())
                .foregroundStyle(paint.ink3)
        }
        .lineLimit(1)
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(paint.well))
    }
}

/// The night's stages over time, as the Sleep tab and Apple's Sleep draw them: a lane each,
/// awake at the top and deep at the bottom.
struct Stages: View {
    let spans: [Span]
    let paint: Paint
    /// The timeline's start as minutes into the day: with it, the hours along the bottom.
    var base: Int? = nil
    static let lanes = ["awake", "rem", "core", "deep"]

    var body: some View {
        Canvas { ctx, size in
            guard let first = spans.map(\.from).min(), let last = spans.map(\.to).max(), last > first else { return }
            let labelH: CGFloat = base == nil ? 0 : 16
            let laneH = (size.height - labelH) / CGFloat(Stages.lanes.count)
            if let base {
                // A mark on each hour, or every other one when they would crowd.
                let span = last - first, start = Double(base)
                let step: Double = size.width / CGFloat(max(1, span / 60)) >= 44 ? 60 : 120
                var m = (start + first) / step
                m = m.rounded(.up) * step - start
                while m <= last {
                    let x = CGFloat((m - first) / span) * size.width
                    var mark = Path()
                    mark.move(to: CGPoint(x: x, y: 0))
                    mark.addLine(to: CGPoint(x: x, y: size.height - labelH))
                    ctx.stroke(mark, with: .color(paint.rule), lineWidth: 0.5)
                    if x > 16 && x < size.width - 16 {
                        let hour = Int((start + m).truncatingRemainder(dividingBy: 1440)) / 60
                        ctx.draw(Text(String(format: "%02d:00", hour)).font(.system(size: 10).monospacedDigit())
                                    .foregroundColor(paint.ink3),
                                 at: CGPoint(x: x, y: size.height - labelH / 2), anchor: .center)
                    }
                    m += step
                }
            }
            for i in 0..<Stages.lanes.count {
                let y = CGFloat(i) * laneH + laneH / 2
                var line = Path()
                line.move(to: CGPoint(x: 0, y: y))
                line.addLine(to: CGPoint(x: size.width, y: y))
                ctx.stroke(line, with: .color(paint.rule), lineWidth: 0.5)
            }
            for s in spans {
                // "asleep" (no stage written) sits with core.
                let lane = Stages.lanes.firstIndex(of: s.stage) ?? 2
                let x = CGFloat((s.from - first) / (last - first)) * size.width
                let w = max(1, CGFloat((s.to - s.from) / (last - first)) * size.width)
                let r = CGRect(x: x, y: CGFloat(lane) * laneH + 1, width: w, height: laneH - 2)
                ctx.fill(Path(roundedRect: r, cornerRadius: 2), with: .color(paint.stage(s.stage)))
            }
        }
        .frame(minHeight: 44)
    }
}
