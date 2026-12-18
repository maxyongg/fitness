import SwiftUI
import WidgetKit

/// The session he's owed next (build 22): its name and day, and each lift's load and
/// sets × reps, as the app's Train has them. On the Home Screen (small to extra large) and
/// the Lock Screen. A tap opens the app on Train. From build 25 it looks like the
/// Claude-app widget (widget/claude/), his pick of the two: the system font in sentence
/// case, each load on a chip, this week as cells, and a ↻ to read it again.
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
    @Environment(\.widgetRenderingMode) private var mode

    private var paint: Paint { Paint(mode) }

    var body: some View {
        if let p = entry.plan {
            switch family {
            case .accessoryInline: inline(p)
            case .accessoryCircular: circular(p)
            case .accessoryRectangular: rectangular(p)
            case .systemSmall: small(p)
            case .systemMedium: medium(p)
            case .systemLarge: whole(p, week: false)
            // XL: the iPad's, and from iOS 27 the iPhone's (Sizes.all).
            default: whole(p, week: true)
            }
        } else {
            waiting
        }
    }

    private var waiting: some View {
        VStack(alignment: .leading, spacing: 2) {
            Image(systemName: "dumbbell.fill").font(.system(size: 24)).foregroundStyle(paint.accent)
            Spacer(minLength: 0)
            Text("Next session").font(.system(size: 15)).foregroundStyle(paint.ink2)
            Text("Loading").font(.system(size: 22, weight: .bold)).foregroundStyle(paint.ink)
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

    /// "Tomorrow, 19 Dec"; further off, "Saturday, 20 Dec".
    private func label(_ p: Plan) -> String {
        p.inDays < 2 ? p.when + ", " + Plan.say(p.day, "d MMM") : Plan.say(p.day, "EEEE, d MMM")
    }

    /// The line under the session: loads waiting on tonight's review, else the next match.
    private func info(_ p: Plan) -> (icon: String, text: String, warn: Bool)? {
        if p.pending { return ("arrow.triangle.2.circlepath", "New loads after 10pm", true) }
        guard let m = p.match else { return nil }
        let at = m.inDays == 0 ? "Tonight" : m.inDays == 1 ? "Tomorrow" : Plan.say(m.day, "EEE")
        return ("soccerball", at + " " + Plan.hours(m), false)
    }

    @ViewBuilder
    private func infoLine(_ p: Plan) -> some View {
        if let i = info(p) {
            HStack(spacing: 6) {
                Image(systemName: i.icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(i.warn ? paint.amber : paint.accent)
                Text(i.text).font(.system(size: 15)).foregroundStyle(paint.ink2)
            }
            .lineLimit(1)
        }
    }

    /// The day, the session, the line under it, and ↻ at the right.
    private func top(_ p: Plan) -> some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label(p)).font(.system(size: 15)).foregroundStyle(paint.ink2).lineLimit(1)
                Text(p.name)
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(paint.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .widgetAccentable()
                infoLine(p)
            }
            Spacer(minLength: 0)
            RefreshButton(paint: paint).padding(.top, -4).padding(.trailing, -6)
        }
    }

    /// A load on its chip, the width fixed so the names line up.
    private func chip(_ load: String, size: CGFloat, width: CGFloat, height: CGFloat) -> some View {
        Text(load)
            .font(.system(size: size, weight: .bold).monospacedDigit())
            .foregroundStyle(paint.accent)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 4)
            .widgetAccentable()
            .frame(width: width, height: height)
            .background(RoundedRectangle(cornerRadius: height * 0.3, style: .continuous).fill(paint.well))
    }

    /// A lift on one line: the load on its chip, the name, sets × reps at the right edge;
    /// last time under the name when there's room for it.
    private func line(_ l: Plan.Lift, size: CGFloat, last: Bool, two: Bool) -> some View {
        HStack(spacing: 10) {
            chip(l.load, size: size, width: size * 5.8, height: size * 2)
            VStack(alignment: .leading, spacing: 2) {
                Text(l.name)
                    .font(.system(size: size, weight: .semibold))
                    .foregroundStyle(paint.ink)
                    .lineLimit(two && !last ? 2 : 1)
                    .minimumScaleFactor(0.85)
                if last, let t = l.last {
                    Text(t)
                        .font(.system(size: size - 2))
                        .foregroundStyle(paint.ink3)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(l.sets)
                .font(.system(size: size))
                .foregroundStyle(paint.ink2)
                .lineLimit(1)
                .fixedSize()
        }
    }

    private func small(_ p: Plan) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(p.when).font(.system(size: 13)).foregroundStyle(paint.ink2)
            Text(p.name)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(paint.ink)
                .minimumScaleFactor(0.7)
                .widgetAccentable()
            Spacer(minLength: 6)
            VStack(alignment: .leading, spacing: 5) {
                ForEach(Array(p.lifts.prefix(3).enumerated()), id: \.offset) { _, l in
                    HStack(spacing: 6) {
                        chip(l.load, size: 11, width: 48, height: 20)
                        Text(l.name)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(paint.ink)
                            .minimumScaleFactor(0.8)
                    }
                }
            }
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// The session on one line with ↻, then as many lifts as fit.
    private func medium(_ p: Plan) -> some View {
        GeometryReader { g in
            let fit = max(1, min(p.lifts.count, Int((g.size.height - 32) / 26)))
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .center, spacing: 6) {
                    Text(p.name)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(paint.ink)
                        .widgetAccentable()
                    Text(p.when).font(.system(size: 15)).foregroundStyle(paint.ink2)
                    Spacer(minLength: 0)
                    RefreshButton(paint: paint).padding(.vertical, -6).padding(.trailing, -6)
                }
                .lineLimit(1)
                VStack(spacing: 0) {
                    ForEach(Array(p.lifts.prefix(fit).enumerated()), id: \.offset) { _, l in
                        line(l, size: 12, last: false, two: false).frame(maxHeight: .infinity)
                    }
                }
            }
        }
    }

    /// Large and XL: the session, this week (XL), then every lift, spread down the height.
    /// Side by side when the widget is much wider than tall (an iPad's XL, the Duo open on
    /// its side), else one under the other.
    private func whole(_ p: Plan, week: Bool) -> some View {
        GeometryReader { g in
            if week && g.size.width > g.size.height * 1.3 {
                HStack(alignment: .top, spacing: 20) {
                    VStack(alignment: .leading, spacing: 12) {
                        top(p)
                        Spacer(minLength: 0)
                        Week(plan: p, paint: paint).frame(height: min(150, g.size.height * 0.6))
                    }
                    .frame(width: g.size.width * 0.42)
                    lifts(p, height: g.size.height)
                }
            } else {
                let weekH: CGFloat = week ? min(150, max(124, g.size.height * 0.26)) : 0
                VStack(alignment: .leading, spacing: 10) {
                    top(p)
                    if week { Week(plan: p, paint: paint).frame(height: weekH) }
                    lifts(p, height: g.size.height - 94 - (week ? weekH + 10 : 0))
                }
            }
        }
    }

    /// Each lift gets an even share of the height, up to 64 points: bigger type from 44,
    /// and last time under the name from 58.
    private func lifts(_ p: Plan, height: CGFloat) -> some View {
        let h = min(64, height / CGFloat(max(p.lifts.count, 1)))
        let size: CGFloat = h >= 44 ? 15 : 13
        let last = h >= 58
        return VStack(spacing: 0) {
            ForEach(Array(p.lifts.enumerated()), id: \.offset) { _, l in
                line(l, size: size, last: last, two: h >= 40).frame(height: max(h, 1))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

/// This week, Monday first, as the Claude-app widget has it: each day's lift or match, a
/// tick on a lift done this week, the day he's owed lit, today outlined. See-through cells,
/// so they read on a clear Home Screen too (Paint).
struct Week: View {
    let plan: Plan
    let paint: Paint

    var body: some View {
        let monday = plan.today - Plan.off(Plan.weekday(plan.today))
        VStack(alignment: .leading, spacing: 8) {
            Text("This week").font(.system(size: 15)).foregroundStyle(paint.ink2).lineLimit(1)
            HStack(spacing: 6) {
                ForEach(0..<7, id: \.self) { i in
                    cell(monday + i, monday: monday)
                }
            }
            .frame(maxHeight: .infinity)
        }
    }

    private func cell(_ x: Int, monday: Int) -> some View {
        let wd = Plan.weekday(x), next = x == plan.day, past = x < plan.today
        let lift: String? = next ? plan.sid : Plan.onDay[wd]
        let ball = lift == nil ? Plan.ball[wd] : nil
        let did = lift.map { !next && (plan.done[$0] ?? Int.min) >= monday } ?? false
        let tag = lift.map { Plan.tags[$0] ?? "" } ?? ball.map { Plan.side($0.kind) } ?? "–"
        let fg = next ? paint.onLit : paint.ink
        return VStack(spacing: 4) {
            Text(Plan.say(x, "EEEEE"))
                .font(.system(size: 13))
                .foregroundStyle(next ? paint.onLit : paint.ink2)
            Text(Plan.say(x, "d"))
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(fg)
            Spacer(minLength: 0)
            if did {
                Image(systemName: "checkmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(paint.accent)
                    .widgetAccentable()
            } else if ball != nil {
                Image(systemName: "soccerball")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(past ? paint.ink3 : paint.ink2)
            }
            Text(tag)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(past && !did ? paint.ink3 : fg)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(next ? paint.lit : paint.well))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
            .strokeBorder(x == plan.today ? paint.ink : Color.clear, lineWidth: 2))
    }
}
