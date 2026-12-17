import SwiftUI
import WidgetKit

/// Last night (build 22): time asleep, bed to up, the stages, HRV and resting heart rate,
/// as the app's Sleep tab has them, from data/health.json; the medium and large ones draw
/// the night's stages over time from data/hr/sleep-YYYY-MM.json. A tap opens Sleep.
struct SleepWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "sleep", provider: SleepTimeline()) { entry in
            SleepView(entry: entry)
                .containerBackground(for: .widget) { Look.ground }
                .widgetURL(URL(string: "matchday://sleep"))
        }
        .configurationDisplayName("Last night")
        .description("How long you slept, and the stages, from your watch.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge,
                            .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

struct SleepEntry: TimelineEntry {
    let date: Date
    let night: Night?
    let spans: [Span]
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
                entries.append(SleepEntry(date: midnight, night: entry.night, spans: entry.spans))
            }
            completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(waiting ? 30 * 60 : 120 * 60))))
        }
    }

    private func read(_ now: Date) async -> SleepEntry {
        let health = Store.decode(HealthFile.self, await Store.get("data/health.json"))
        let night = (health?.nights ?? []).filter { ($0.date ?? "").count == 10 && ($0.asleep ?? 0) > 0 }
            .max { ($0.date ?? "") < ($1.date ?? "") }
        var spans: [Span] = []
        if let date = night?.date {
            let month = Store.decode(SleepMonth.self, await Store.get("data/hr/sleep-" + String(date.prefix(7)) + ".json"))
            spans = month?.nights?[date]?.stages ?? []
        }
        return SleepEntry(date: now, night: night, spans: spans)
    }
}

struct SleepView: View {
    let entry: SleepEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if let n = entry.night {
            switch family {
            case .accessoryInline: Label("Slept " + dur(n.asleep), systemImage: "bed.double")
            case .accessoryCircular: circular(n)
            case .accessoryRectangular: rectangular(n)
            case .systemSmall: small(n)
            case .systemMedium: medium(n)
            default: large(n)
            }
        } else {
            VStack(alignment: .leading, spacing: 4) {
                Image(systemName: "moon.zzz")
                Text("Last night").font(.headline)
                Text("No nights yet").font(.caption).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    // MARK: Words

    /// "7h 12m".
    private func dur(_ m: Double?) -> String {
        let t = Int((m ?? 0).rounded())
        return t >= 60 ? "\(t / 60)h \(String(format: "%02d", t % 60))m" : "\(t)m"
    }

    /// "Last night" for the night that ended this morning, else "Tue night" (dated by the
    /// morning it ended, so the night before that day).
    private func which(_ n: Night) -> String {
        guard let d = Plan.day(n.date) else { return "Last night" }
        let today = Plan.today(entry.date)
        if d == today { return "Last night" }
        return Plan.say(d - 1, "EEE") + " night"
    }

    private func stage(_ n: Night, _ k: String) -> Double {
        k == "awake" ? (n.awake ?? 0) : (n.stages?[k] ?? 0)
    }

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

    private func hero(_ n: Night, size: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Caps(which(n), color: which(n) == "Last night" ? Look.accent : Look.amber)
            Text(dur(n.asleep))
                .font(Look.display(size))
                .foregroundStyle(Look.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .widgetAccentable()
            Text((n.start ?? "") + " → " + (n.end ?? ""))
                .font(Look.mono(11))
                .foregroundStyle(Look.ink2)
                .lineLimit(1)
        }
    }

    /// Deep, core, REM and awake as one bar, each its share of the night.
    private func bar(_ n: Night) -> some View {
        let parts = ["deep", "core", "rem", "awake"].map { ($0, stage(n, $0)) }.filter { $0.1 > 0 }
        let whole = max(1, parts.reduce(0) { $0 + $1.1 })
        return GeometryReader { g in
            HStack(spacing: 2) {
                ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Look.stage(part.0))
                        .frame(width: max(2, (g.size.width - CGFloat(parts.count - 1) * 2) * CGFloat(part.1 / whole)))
                }
            }
        }
        .frame(height: 6)
    }

    private func key(_ n: Night) -> some View {
        HStack(spacing: 10) {
            ForEach(["deep", "core", "rem", "awake"], id: \.self) { k in
                HStack(spacing: 4) {
                    Circle().fill(Look.stage(k)).frame(width: 6, height: 6)
                    Text((k == "rem" ? "REM" : k.capitalized) + " " + dur(stage(n, k)))
                        .font(Look.mono(10))
                        .foregroundStyle(Look.ink2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
        }
    }

    private func small(_ n: Night) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            hero(n, size: 34)
            Spacer(minLength: 0)
            bar(n)
            Text(vitals(n)).font(Look.mono(10)).foregroundStyle(Look.ink3).lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func medium(_ n: Night) -> some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                hero(n, size: 32)
                Spacer(minLength: 0)
                Text(vitals(n)).font(Look.mono(10)).foregroundStyle(Look.ink3).lineLimit(1)
            }
            .frame(width: 112, alignment: .leading)
            VStack(alignment: .leading, spacing: 6) {
                if entry.spans.isEmpty {
                    Spacer(minLength: 0)
                    bar(n)
                    Spacer(minLength: 0)
                } else {
                    Stages(spans: entry.spans)
                }
                HStack(spacing: 8) {
                    ForEach(["deep", "rem", "awake"], id: \.self) { k in
                        Text((k == "rem" ? "REM" : k.capitalized) + " " + dur(stage(n, k)))
                            .font(Look.mono(9))
                            .foregroundStyle(Look.stage(k))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func large(_ n: Night) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            hero(n, size: 44)
            if entry.spans.isEmpty { bar(n) } else { Stages(spans: entry.spans).frame(maxHeight: .infinity) }
            key(n)
            Text(vitals(n)).font(Look.mono(11)).foregroundStyle(Look.ink3).lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// The night's stages over time, as the Sleep tab and Apple's Sleep draw them: a lane each,
/// awake at the top and deep at the bottom.
struct Stages: View {
    let spans: [Span]
    static let lanes = ["awake", "rem", "core", "deep"]

    var body: some View {
        Canvas { ctx, size in
            guard let first = spans.map(\.from).min(), let last = spans.map(\.to).max(), last > first else { return }
            let laneH = size.height / CGFloat(Stages.lanes.count)
            for i in 0..<Stages.lanes.count {
                let y = CGFloat(i) * laneH + laneH / 2
                var line = Path()
                line.move(to: CGPoint(x: 0, y: y))
                line.addLine(to: CGPoint(x: size.width, y: y))
                ctx.stroke(line, with: .color(Look.ink3.opacity(0.25)), lineWidth: 0.5)
            }
            for s in spans {
                // "asleep" (no stage written) sits with core.
                let lane = Stages.lanes.firstIndex(of: s.stage) ?? 2
                let x = CGFloat((s.from - first) / (last - first)) * size.width
                let w = max(1, CGFloat((s.to - s.from) / (last - first)) * size.width)
                let r = CGRect(x: x, y: CGFloat(lane) * laneH + 1, width: w, height: laneH - 2)
                ctx.fill(Path(roundedRect: r, cornerRadius: 2), with: .color(Look.stage(s.stage)))
            }
        }
        .frame(minHeight: 44)
    }
}
