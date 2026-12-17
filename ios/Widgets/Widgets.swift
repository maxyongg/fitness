import SwiftUI
import WidgetKit

/// The app's widget extension (build 22, version 1.3): the next session and last night on
/// the Home and Lock Screens, and the rest timer as a Live Activity. SwiftUI, as WidgetKit
/// needs; the app itself stays UIKit (AppDelegate.swift says why).
@main
struct MatchdayWidgets: WidgetBundle {
    var body: some Widget {
        SessionWidget()
        SleepWidget()
        RestLiveActivity()
    }
}
