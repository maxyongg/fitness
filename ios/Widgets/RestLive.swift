import ActivityKit
import SwiftUI
import WidgetKit

/// The rest timer on the Lock Screen and in the Dynamic Island (build 22), while a rest
/// counts down on Train. The app starts it at a tick, moves it at −15 or +15 and ends it at
/// Skip or once the rest is over and the app is open again (Rest.swift, `RestLive`). The
/// numbers count down by themselves; once it's up it says so until then.
struct RestLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RestAttributes.self) { context in
            RestBanner(state: context.state, up: context.isStale)
                .activityBackgroundTint(Look.ground)
                .activitySystemActionForegroundColor(Look.accent)
                .widgetURL(URL(string: "matchday://train"))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label("Rest", systemImage: "timer")
                        .font(Look.mono(14, .semibold))
                        .foregroundStyle(Look.accent)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    RestClock(state: context.state, up: context.isStale, size: 30)
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(context.state.label)
                            .font(.system(size: 14))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        RestProgress(state: context.state, up: context.isStale)
                    }
                    .padding(.horizontal, 4)
                }
            } compactLeading: {
                Image(systemName: "timer").foregroundStyle(Look.accent)
            } compactTrailing: {
                RestClock(state: context.state, up: context.isStale, size: 15)
                    .frame(maxWidth: 46)
            } minimal: {
                Image(systemName: context.isStale ? "checkmark" : "timer").foregroundStyle(Look.accent)
            }
            .widgetURL(URL(string: "matchday://train"))
            .keylineTint(Look.accent)
        }
    }
}

/// Time left, counting down by itself; "Go" once it's up.
struct RestClock: View {
    let state: RestAttributes.ContentState
    let up: Bool
    var size: CGFloat

    var body: some View {
        Group {
            if up || state.ends <= state.starts {
                Text("Go").foregroundStyle(Look.accent)
            } else {
                Text(timerInterval: state.starts...state.ends, countsDown: true, showsHours: false)
                    .foregroundStyle(Look.ink)
            }
        }
        .font(Look.mono(size, .semibold))
        .monospacedDigit()
        .multilineTextAlignment(.trailing)
        .lineLimit(1)
    }
}

/// What's left of the rest, draining.
struct RestProgress: View {
    let state: RestAttributes.ContentState
    let up: Bool

    var body: some View {
        Group {
            if up || state.ends <= state.starts {
                ProgressView(value: 0).tint(Look.accent)
            } else {
                ProgressView(timerInterval: state.starts...state.ends, countsDown: true, label: { EmptyView() },
                             currentValueLabel: { EmptyView() })
                    .tint(Look.accent)
            }
        }
        .progressViewStyle(.linear)
    }
}

/// The Lock Screen's: Rest, after what, the time left and the bar.
struct RestBanner: View {
    let state: RestAttributes.ContentState
    let up: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Caps(up ? "Rest’s up" : "Rest", size: 12, color: Look.accent)
                    Text(up ? "Next set" : state.label)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Look.ink)
                        .lineLimit(2)
                }
                Spacer(minLength: 8)
                RestClock(state: state, up: up, size: 34)
            }
            RestProgress(state: state, up: up)
        }
        .padding(16)
    }
}
