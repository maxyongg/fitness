import UIKit

// Plain UIKit, no SwiftUI. Build 5 hosted the web view in SwiftUI, and every tap crashed
// on iOS 27.3 inside UIKit's gesture handling
// (-[UIGestureRecognizer _delayTouchesForEvent:inPhase:] inserting nil). From build 11 the
// root is Shell, the system tab bar and title bars, with the web view inside (Shell.swift).
// Build 12's own Train screen (Train.swift) is UIKit too, for the same reason.

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    /// Every launch, the ones Health makes in the background too (build 19): the observers
    /// that let it wake the app must be set up again each time (Sync.swift).
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        Sync.shared.start()
        return true
    }
}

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
        window.tintColor = UIColor(named: "Accent")
        window.rootViewController = Shell(page: page)
        window.makeKeyAndVisible()
        // Health has news while the app is in front: the page reads it now (Sync.swift).
        Sync.shared.onNew = { [weak page] in
            page?.run("window.matchdayWatchNew && window.matchdayWatchNew()")
        }
        self.page = page
        self.window = window
    }

    /// At launch and whenever the app comes back to the front.
    func sceneDidBecomeActive(_ scene: UIScene) {
        page?.becameActive()
    }
}
