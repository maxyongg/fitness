import SwiftUI
import WidgetKit

/// The session he's owed next (build 22): its name and day, and each lift's load and
/// sets × reps, as the app's Train has them. On the Home Screen (small, medium, large) and
/// the Lock Screen. A tap opens the app on Train.
struct SessionWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "session", provider: SessionTimeline()) { entry in
            SessionView(entry: entry)
                .containerBackground(for: .widget) { Look.ground }
                .widgetURL(URL(string: "matchday://train"))
        }
        .configurationDisplayName("Next session")
        .description("The session you’re owed next, with each lift’s load.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge,
                            .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

struct SessionEntry: TimelineEntry {
    let date: Date
    let plan: Plan?
}

struct SessionTimeline: TimelineProvider {
    func placeholder(in context: Context) -> SessionEntry { SessionEntry(date: Date(), plan: nil) }

    func getSnapshot(in context: Context, completion: @escaping (SessionEntry) -> Void) {
        Task { completion(await entries(Date()).first ?? placeholder(in: context)) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SessionEntry>) -> Void) {
        Task {
            let now = Date()
            // Read again in 45 minutes: a new prescription lands after a session.
            completion(Timeline(entries: await entries(now), policy: .after(now.addingTimeInterval(45 * 60))))
        }
    }

    /// Now, and the times the plan can change with no new file: midnight, and the end of
    /// tonight's match.
    private func entries(_ now: Date) async -> [SessionEntry] {
        let state = Store.decode(StateFile.self, await Store.get("state.json"))
        let cal = Calendar.current
        var times = [now]
        if let midnight = cal.nextDate(after: now, matching: DateComponents(hour: 0, minute: 0, second: 1), matchingPolicy: .nextTime) {
            times.append(midnight)
        }
        if let ten = cal.date(bySettingHour: 22, minute: 0, second: 1, of: now), ten > now,
           Plan.ball[cal.component(.weekday, from: now) - 1] != nil {
            times.append(ten)
        }
        return times.sorted().map { SessionEntry(date: $0, plan: Plan(state, now: $0)) }
    }
}

struct SessionView: View {
    let entry: SessionEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if let p = entry.plan {
            switch family {
            case .accessoryInline: inline(p)
            case .accessoryCircular: circular(p)
            case .accessoryRectangular: rectangular(p)
            case .systemSmall: small(p)
            case .systemMedium: medium(p)
            default: large(p)
            }
        } else {
            waiting
        }
    }

    private var waiting: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: "dumbbell")
            Text("Next session").font(.headline)
            Text("Loading").font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: Lock Screen

    private func matchTonight(_ p: Plan) -> Plan.Match? {
        if let m = p.match, m.inDays == 0 { return m }
        return nil
    }

    private func inline(_ p: Plan) -> some View {
        if let m = matchTonight(p) {
            return Label("Football tonight " + Plan.hours(m), systemImage: "soccerball")
        }
        return Label(p.name + " · " + p.when, systemImage: "dumbbell")
    }

    private func circular(_ p: Plan) -> some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                if matchTonight(p) != nil {
                    Image(systemName: "soccerball").font(.system(size: 16, weight: .semibold))
                    Text("8pm").font(.system(size: 12, weight: .semibold))
                } else {
                    Text(p.inDays == 1 ? "Tmrw" : p.when).font(.system(size: 11)).foregroundStyle(.secondary)
                        .lineLimit(1).minimumScaleFactor(0.6)
                    Text(p.short).font(.system(size: 16, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6)
                        .widgetAccentable()
                }
            }
            .padding(4)
        }
    }

    private func rectangular(_ p: Plan) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if let m = matchTonight(p) {
                Text("Football tonight").font(.headline).widgetAccentable()
                Text(Plan.hours(m) + " · " + m.kind)
                Text(m.venue).foregroundStyle(.secondary).privacySensitive()
            } else {
                Text(p.name + " · " + p.when).font(.headline).widgetAccentable()
                ForEach(Array(p.lifts.prefix(2).enumerated()), id: \.offset) { i, l in
                    Text(l.load + " " + l.name).foregroundStyle(i == 0 ? HierarchicalShapeStyle.primary : HierarchicalShapeStyle.secondary)
                }
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Home Screen

    /// The day and the session, and a line under it: loads waiting on tonight's review, or
    /// the next match.
    private func head(_ p: Plan, size: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Caps(p.inDays < 2 ? p.when + " · " + Plan.say(Plan.today(entry.date) + p.inDays, "d MMM") : p.date,
                 color: p.inDays == 0 ? Look.accent : Look.ink3)
            Text(p.name.uppercased())
                .font(Look.display(size))
                .foregroundStyle(Look.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .widgetAccentable()
        }
    }

    @ViewBuilder
    private func note(_ p: Plan) -> some View {
        if p.pending {
            Label("New loads after 10pm", systemImage: "arrow.triangle.2.circlepath")
                .font(.system(size: 11)).foregroundStyle(Look.amber).lineLimit(1)
        } else if let m = p.match, m.inDays < 2 {
            Label((m.inDays == 0 ? "Tonight " : "Tomorrow ") + Plan.hours(m), systemImage: "soccerball")
                .font(.system(size: 11)).foregroundStyle(Look.ink2).lineLimit(1)
        }
    }

    private func row(_ l: Plan.Lift, sets: Bool = true, size: CGFloat = 13) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(l.load)
                .font(Look.mono(size - 1, .semibold))
                .foregroundStyle(Look.accent)
                .frame(width: size * 4.6, alignment: .leading)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .widgetAccentable()
            Text(l.name)
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(Look.ink)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            if sets {
                Text(l.sets)
                    .font(Look.mono(size - 2))
                    .foregroundStyle(Look.ink3)
                    .lineLimit(1)
                    .fixedSize()
            }
        }
    }

    private func more(_ p: Plan, shown: Int) -> some View {
        Group {
            if p.lifts.count > shown {
                Text("+\(p.lifts.count - shown) more").font(Look.mono(10)).foregroundStyle(Look.ink3)
            }
        }
    }

    private func small(_ p: Plan) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            head(p, size: 28)
            Spacer(minLength: 0)
            ForEach(Array(p.lifts.prefix(3).enumerated()), id: \.offset) { _, l in
                VStack(alignment: .leading, spacing: 0) {
                    Text(l.name).font(.system(size: 12, weight: .semibold)).foregroundStyle(Look.ink).lineLimit(1)
                    Text(l.load + "  " + l.sets).font(Look.mono(10)).foregroundStyle(Look.ink2).lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func medium(_ p: Plan) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .lastTextBaseline) {
                head(p, size: 26)
                Spacer(minLength: 8)
                note(p)
            }
            Spacer(minLength: 0)
            ForEach(Array(p.lifts.prefix(4).enumerated()), id: \.offset) { _, l in row(l, size: 12) }
            more(p, shown: 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func large(_ p: Plan) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            head(p, size: 34)
            note(p).padding(.top, 2)
            Spacer(minLength: 10)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(p.lifts.prefix(8).enumerated()), id: \.offset) { i, l in
                    if i > 0 { Rectangle().fill(Look.ink3.opacity(0.25)).frame(height: 0.5) }
                    row(l, size: 14).padding(.vertical, 8)
                }
            }
            more(p, shown: 8)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
