import UIKit

// Plain UIKit, no SwiftUI: the web view is the root view controller's view, the way
// Safari and other web-view apps host it. Build 5 hosted it in SwiftUI, and every tap
// crashed on iOS 27.3 inside UIKit's gesture handling
// (-[UIGestureRecognizer _delayTouchesForEvent:inPhase:] inserting nil).

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {}

/// The window (Info.plist names this class under UIApplicationSceneManifest).
final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var page: Page?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let page = Page()
        let window = UIWindow(windowScene: scene)
        window.backgroundColor = UIColor(named: "Ground")
        window.rootViewController = PageController(page: page)
        window.makeKeyAndVisible()
        self.page = page
        self.window = window
    }

    /// At launch and whenever the app comes back to the front.
    func sceneDidBecomeActive(_ scene: UIScene) {
        page?.becameActive()
    }
}

final class PageController: UIViewController {
    private let page: Page

    init(page: Page) {
        self.page = page
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { return nil }

    override func loadView() {
        view = page.webView
    }

    /// No status bar when the screen is wider than tall, as on any iPhone in landscape. The
    /// Duo's inner screen otherwise keeps it in landscape as a floating cluster in the top
    /// right corner, over the page's date and cog, with no safe-area inset to avoid it by.
    private var wide = false {
        didSet { if wide != oldValue { setNeedsStatusBarAppearanceUpdate() } }
    }

    override var prefersStatusBarHidden: Bool { wide }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        wide = view.bounds.width > view.bounds.height
    }
}
