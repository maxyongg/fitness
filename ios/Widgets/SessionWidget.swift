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
        .supportedFamilies(Sizes.all)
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
        let data = await Store.get("state.json")
        let state = Store.decode(StateFile.self, data), review = Store.decode(ReviewFile.self, data)
        let cal = Calendar.current
        var times = [now]
        if let midnight = cal.nextDate(after: now, matching: DateComponents(hour: 0, minute: 0, second: 1), matchingPolicy: .nextTime) {
            times.append(midnight)
        }
        if let ten = cal.date(bySettingHour: 22, minute: 0, second: 1, of: now), ten > now,
           Plan.ball[cal.component(.weekday, from: now) - 1] != nil {
            times.append(ten)
        }
        return times.sorted().map { SessionEntry(date: $0, plan: Plan(state, review: review, now: $0)) }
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
            case .systemLarge: large(p)
            // XL: the iPad's, and from iOS 27 the iPhone's (Sizes.all).
            default: xl(p)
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

    // MARK: XL (build 23, the size he uses)

    /// The session, this week, and every lift with what he did last time. Side by side when
    /// the widget is wide (as on an iPad), one under the other when it isn't.
    private func xl(_ p: Plan) -> some View {
        GeometryReader { g in
            if g.size.width > g.size.height * 1.3 {
                HStack(alignment: .top, spacing: 20) {
                    VStack(alignment: .leading, spacing: 6) {
                        head(p, size: 40)
                        note(p)
                        Spacer(minLength: 10)
                        Week(plan: p).frame(height: 64)
                    }
                    .frame(width: g.size.width * 0.4, alignment: .leading)
                    liftsXL(p)
                }
            } else {
                // Upright: on an iPhone's XL (a Home Screen page) bigger, with the lifts
                // spread down the height.
                let big = g.size.height > 480
                VStack(alignment: .leading, spacing: big ? 16 : 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        head(p, size: big ? 48 : 40)
                        note(p)
                    }
                    Week(plan: p).frame(height: big ? 76 : 64)
                    liftsXL(p, big: big)
                }
            }
        }
    }

    /// With last time under each lift if they all fit, else without.
    private func liftsXL(_ p: Plan, big: Bool = false) -> some View {
        ViewThatFits(in: .vertical) {
            liftList(p, last: true, big: big)
            liftList(p, last: false, big: big)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func liftList(_ p: Plan, last: Bool, big: Bool) -> some View {
        let size: CGFloat = big ? 16 : 14
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(p.lifts.enumerated()), id: \.offset) { i, l in
                if i > 0 { Rectangle().fill(Look.ink3.opacity(0.25)).frame(height: 0.5) }
                VStack(alignment: .leading, spacing: big ? 4 : 2) {
                    row(l, size: size)
                    if last, let t = l.last {
                        Text(t)
                            .font(Look.mono(big ? 11 : 10))
                            .foregroundStyle(Look.ink3)
                            .lineLimit(1)
                            .padding(.leading, size * 4.6 + 8)
                    }
                }
                .padding(.vertical, last ? 6 : 8)
                .frame(maxHeight: big ? CGFloat.infinity : nil)
            }
        }
    }
}

/// This week, Monday first, as the Claude-app widget has it: each day's lift or match, a
/// tick on a lift done this week, the planned day lit, today outlined.
struct Week: View {
    let plan: Plan

    var body: some View {
        let monday = plan.today - Plan.off(Plan.weekday(plan.today))
        HStack(spacing: 5) {
            ForEach(0..<7, id: \.self) { i in
                cell(monday + i, monday: monday)
            }
        }
    }

    private func cell(_ x: Int, monday: Int) -> some View {
        let wd = Plan.weekday(x), next = x == plan.day, past = x < plan.today
        let lift: String? = next ? plan.sid : Plan.onDay[wd]
        let ball = lift == nil ? Plan.ball[wd] : nil
        let did = lift.map { !next && (plan.done[$0] ?? Int.min) >= monday } ?? false
        let tag = lift.map { Plan.tags[$0] ?? "" } ?? ball.map { Plan.side($0.kind) } ?? "–"
        let ink = next ? Look.ground : (past && !did ? Look.ink3 : Look.ink)
        return VStack(spacing: 2) {
            Text(Plan.say(x, "EEEEE"))
                .font(Look.mono(10))
                .foregroundStyle(next ? Look.ground : Look.ink3)
            Text(Plan.say(x, "d"))
                .font(Look.display(18))
                .foregroundStyle(ink)
            Spacer(minLength: 0)
            if did {
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Look.accent)
                    .widgetAccentable()
            } else {
                Text(tag)
                    .font(Look.mono(11, .semibold))
                    .foregroundStyle(ink)
            }
        }
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(next ? Look.accent : Look.surface2))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
            .stroke(x == plan.today ? Look.ink : Color.clear, lineWidth: 1.5))
    }
}
