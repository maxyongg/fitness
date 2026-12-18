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

/// The sizes both widgets offer. XL on an iPhone is its own size from iOS 27, "extra large
/// portrait", most of a Home Screen page (build 24; build 23 offered only the iPad's XL,
/// which an iPhone never shows). Both XLs draw the same view, laid out by its shape.
enum Sizes {
    static var all: [WidgetFamily] {
        var f: [WidgetFamily] = [.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge,
                                 .accessoryRectangular, .accessoryCircular, .accessoryInline]
        if #available(iOS 27.2, *) { f.append(.systemExtraLargePortrait) }
        return f
    }
}
