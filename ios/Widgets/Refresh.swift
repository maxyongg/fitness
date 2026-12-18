import AppIntents
import SwiftUI

/// The ↻ at a widget's top right (build 25, as the Claude-app widget has it). It does
/// nothing itself: after a button's intent runs, iOS asks the widget for its timeline
/// again, which reads state.json and the nights afresh.
struct RefreshIntent: AppIntent {
    static let title: LocalizedStringResource = "Refresh"
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult { .result() }
}

struct RefreshButton: View {
    let paint: Paint

    var body: some View {
        Button(intent: RefreshIntent()) {
            Image(systemName: "arrow.clockwise")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(paint.ink2)
                .frame(width: 32, height: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Refresh")
    }
}
