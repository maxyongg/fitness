import UIKit

// Plain UIKit, no SwiftUI. Build 5 hosted the web view in SwiftUI, and every tap crashed
// on iOS 27.3 inside UIKit's gesture handling
// (-[UIGestureRecognizer _delayTouchesForEvent:inPhase:] inserting nil). From build 11 the
// root is Shell, the system tab bar and title bars, with the web view inside (Shell.swift).
// Build 12's own Train screen (Train.swift) is UIKit too, for the same reason.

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
        window.tintColor = UIColor(named: "Accent")
        window.rootViewController = Shell(page: page)
        window.makeKeyAndVisible()
        self.page = page
        self.window = window
    }

    /// At launch and whenever the app comes back to the front.
    func sceneDidBecomeActive(_ scene: UIScene) {
        page?.becameActive()
    }
}
