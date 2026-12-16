import SwiftUI
import WebKit

@main
struct MatchdayApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var page = Page()

    var body: some Scene {
        WindowGroup {
            PageView(page: page)
                .ignoresSafeArea()
                .background(Color("Ground").ignoresSafeArea())
                .onChange(of: scenePhase, initial: true) { _, phase in
                    if phase == .active { page.becameActive() }
                }
        }
    }
}

struct PageView: UIViewRepresentable {
    let page: Page

    func makeUIView(context: Context) -> WKWebView { page.webView }
    func updateUIView(_ webView: WKWebView, context: Context) {}
}
