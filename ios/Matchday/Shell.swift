import UIKit
import WebKit

/// The app's own iPhone chrome around the page (build 11): the system tab bar and a title
/// bar on each tab, with the page's content in between.
///
/// There is one web view. It moves into whichever tab is showing, and the page is told
/// which of its views to show (`window.matchdayChrome.show`), so every screen's content is
/// still the page and still changes without a build. The page hides its own header, bottom
/// nav and big titles when `window.matchdayApp.chrome` is set, and lays itself out between
/// the bars with env(safe-area-inset-*). Import isn't a tab: the + button opens it as a sheet.
@MainActor
final class Shell: UITabBarController, UITabBarControllerDelegate, UIAdaptivePresentationControllerDelegate {
    struct Tab {
        let view: String, title: String, symbol: String
        /// Whether its title bar has the + (Import).
        var add = false
    }

    static let tabs = [
        Tab(view: "train", title: "Train", symbol: "dumbbell", add: true),
        Tab(view: "history", title: "History", symbol: "clock.arrow.circlepath", add: true),
        Tab(view: "progress", title: "Progress", symbol: "chart.line.uptrend.xyaxis"),
        Tab(view: "sleep", title: "Sleep", symbol: "moon.zzz"),
        Tab(view: "info", title: "Info", symbol: "info.circle"),
    ]

    private let page: Page
    private var holders: [Holder] = []
    /// The Import sheet's holder while it is open.
    private var importing: Holder?

    init(page: Page) {
        self.page = page
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { return nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        delegate = self
        view.backgroundColor = UIColor(named: "Ground")
        holders = Shell.tabs.map { tab in
            let holder = Holder(pageView: tab.view)
            holder.navigationItem.title = tab.title
            holder.navigationItem.largeTitleDisplayMode = .never
            let cog = UIBarButtonItem(image: UIImage(systemName: "gearshape"), style: .plain,
                                      target: self, action: #selector(openSettings))
            cog.accessibilityLabel = "Settings"
            var items = [cog]
            if tab.add {
                let plus = UIBarButtonItem(image: UIImage(systemName: "plus"), style: .plain,
                                           target: self, action: #selector(openImport))
                plus.accessibilityLabel = "Import"
                items.append(plus)
            }
            holder.navigationItem.rightBarButtonItems = items
            holder.tabBarItem = UITabBarItem(title: tab.title, image: UIImage(systemName: tab.symbol), selectedImage: nil)
            return holder
        }
        viewControllers = holders.map { holder in
            let nav = UINavigationController(rootViewController: holder)
            nav.tabBarItem = holder.tabBarItem      // the tab bar reads the navigation controller's
            return nav
        }
        // Each time the page loads (at launch, or a newer page swapped in), it opens on
        // Train: tell it what is on screen.
        page.loaded = { [weak self] in self?.showCurrent() }
        attach(to: holders[0])
    }

    /// The page view on screen: Import while its sheet is open, else the selected tab's.
    private var current: Holder { importing ?? holders[selectedIndex] }

    private func attach(to holder: Holder) {
        holder.hold(page.webView)
        page.show(view: holder.pageView)
    }

    private func showCurrent() { page.show(view: current.pageView) }

    func tabBarController(_ tabBarController: UITabBarController, didSelect viewController: UIViewController) {
        attach(to: holders[selectedIndex])
    }

    @objc private func openSettings() { page.run("openSettings()") }

    @objc private func openImport() {
        guard presentedViewController == nil else { return }
        holders[selectedIndex].leaveSnapshot(of: page.webView)
        let holder = Holder(pageView: "import")
        holder.navigationItem.title = "Import"
        holder.navigationItem.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .close, target: self,
                                                                  action: #selector(closeImport))
        let nav = UINavigationController(rootViewController: holder)
        nav.presentationController?.delegate = self
        importing = holder
        attach(to: holder)
        present(nav, animated: true)
    }

    @objc private func closeImport() {
        dismiss(animated: true) { [weak self] in self?.importClosed() }
    }

    /// Swiped down.
    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        importClosed()
    }

    private func importClosed() {
        guard importing != nil else { return }
        importing = nil
        attach(to: holders[selectedIndex])
    }

    // No status bar when the screen is wider than tall, as on any iPhone in landscape. The
    // Duo's inner screen otherwise keeps it in landscape as a floating cluster in the top
    // right corner, over the title bar's buttons, with no safe-area inset to avoid it by.
    private var wide = false {
        didSet { if wide != oldValue { setNeedsStatusBarAppearanceUpdate() } }
    }

    override var prefersStatusBarHidden: Bool { wide }
    override var childForStatusBarHidden: UIViewController? { nil }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        wide = view.bounds.width > view.bounds.height
    }
}

/// One screen's place for the web view: a tab's, or the Import sheet's. While the web view
/// is elsewhere (under the Import sheet) it shows a still of the page instead of a blank.
final class Holder: UIViewController {
    /// The page's view id for this screen (index.html's view-<id>).
    let pageView: String
    private var still: UIView?

    init(pageView: String) {
        self.pageView = pageView
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { return nil }

    override func loadView() {
        view = UIView()
        view.backgroundColor = UIColor(named: "Ground")
    }

    func hold(_ web: WKWebView) {
        still?.removeFromSuperview()
        still = nil
        guard web.superview !== view else { return }
        web.removeFromSuperview()
        web.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(web)
        NSLayoutConstraint.activate([
            web.topAnchor.constraint(equalTo: view.topAnchor),
            web.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            web.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            web.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
    }

    func leaveSnapshot(of web: WKWebView) {
        guard web.superview === view, let snap = web.snapshotView(afterScreenUpdates: false) else { return }
        snap.frame = view.bounds
        snap.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(snap)
        still = snap
    }
}
