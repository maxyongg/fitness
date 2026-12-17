import ActivityKit
import Foundation

/// The rest timer on the Lock Screen and in the Dynamic Island (build 22): what the app
/// (Rest.swift, `RestLive`) hands the widget extension (Widgets/RestActivity.swift) to
/// draw. In both targets. The countdown runs by itself from the two times, so the app
/// sends nothing while it is in the background.
struct RestAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// When this rest began, and when it is up (+15 and −15 move both, as the page does).
        var starts: Date
        var ends: Date
        /// "After set 2 · Incline Bench Press (Barbell)", the page's line.
        var label: String
    }
}
