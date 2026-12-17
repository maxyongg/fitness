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
///
/// From build 12 Train is the app's own screen (Train.swift), drawn over the web view with
/// the page as its engine; the other tabs are still the page. Titles are in the page's
/// Barlow Condensed.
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
            let holder: Holder = tab.view == "train" ? TrainScreen(page: page) : Holder(pageView: tab.view)
            holder.navigationItem.title = tab.title.uppercased()
            holder.navigationItem.largeTitleDisplayMode = .never
            holder.navigationItem.rightBarButtonItems = barButtons(add: tab.add)
            holder.tabBarItem = UITabBarItem(title: tab.title, image: UIImage(systemName: tab.symbol), selectedImage: nil)
            return holder
        }
        viewControllers = holders.map { holder in
            let nav = UINavigationController(rootViewController: holder)
            nav.tabBarItem = holder.tabBarItem      // the tab bar reads the navigation controller's
            Shell.styleTitles(nav.navigationBar)
            return nav
        }
        // Each time the page loads (at launch, or a newer page swapped in), it opens on
        // Train: tell it what is on screen.
        page.loaded = { [weak self] in
            self?.showCurrent()
            self?.train?.refresh()
        }
        page.trainChanged = { [weak self] in self?.train?.refresh() }
        page.openSettings = { [weak self] in self?.openSettings() }
        attach(to: holders[0])
    }

    /// The title bar's buttons. With the +, both are one item drawn as a row: as two items,
    /// the Duo's inner screen stacked them in a column in landscape (builds 11 and 12; making
    /// the width compact in build 12 changed nothing).
    private func barButtons(add: Bool) -> [UIBarButtonItem] {
        guard add else {
            let cog = UIBarButtonItem(image: UIImage(systemName: "gearshape"), style: .plain,
                                      target: self, action: #selector(openSettings))
            cog.accessibilityLabel = "Settings"
            return [cog]
        }
        let row = UIStackView(arrangedSubviews: [
            Shell.barButton("plus", "Import", UIAction { [weak self] _ in self?.openImport() }),
            Shell.barButton("gearshape", "Settings", UIAction { [weak self] _ in self?.openSettings() }),
        ])
        row.axis = .horizontal
        row.spacing = 0
        return [UIBarButtonItem(customView: row)]
    }

    private static func barButton(_ symbol: String, _ label: String, _ action: UIAction) -> UIButton {
        let b = UIButton(type: .system)
        b.setImage(UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(pointSize: 17, weight: .medium)),
                   for: .normal)
        b.tintColor = .label
        b.accessibilityLabel = label
        b.addAction(action, for: .touchUpInside)
        b.widthAnchor.constraint(equalToConstant: 44).isActive = true
        b.heightAnchor.constraint(equalToConstant: 36).isActive = true
        return b
    }

    private var train: TrainScreen? { holders.first { $0 is TrainScreen } as? TrainScreen }

    /// Title bar titles in the page's heading face, Barlow Condensed, spaced like its
    /// headings. Backgrounds stay the system's.
    static func styleTitles(_ bar: UINavigationBar) {
        let title: [NSAttributedString.Key: Any] = [.font: Style.display(21), .kern: 1.4]
        let standard = UINavigationBarAppearance()
        standard.configureWithDefaultBackground()
        standard.titleTextAttributes = title
        let edge = UINavigationBarAppearance()
        edge.configureWithTransparentBackground()
        edge.titleTextAttributes = title
        bar.standardAppearance = standard
        bar.compactAppearance = standard
        bar.scrollEdgeAppearance = edge
        bar.compactScrollEdgeAppearance = edge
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

    /// Settings (build 16): the app's own sheet, over whatever is up (Import, say), with
    /// the page's values; the page keeps them. A saved page from before build 16 has no
    /// settings() and still opens its own sheet.
    @objc private func openSettings() {
        Task { await presentSettings() }
    }

    private func presentSettings() async {
        var top: UIViewController = self
        while let up = top.presentedViewController { top = up }
        if ((top as? UINavigationController)?.viewControllers.first) is SettingsSheet { return }
        guard let data = await page.settings(), let now = try? JSONDecoder().decode(PageSettings.self, from: data) else {
            page.run("window.matchdayTrain && window.matchdayTrain.settings ? 0 : typeof openSettings === 'function' && openSettings()")
            return
        }
        let sheet = SettingsSheet(now) { [weak self] pat, pin, rest in
            guard let self else { return }
            Task {
                guard await self.page.saveSettings(pat: pat, pin: pin, rest: rest) else {
                    let alert = UIAlertController(title: "Settings not saved", message: "The page didn’t take them. Try again once it has loaded.", preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    var top: UIViewController = self
                    while let up = top.presentedViewController { top = up }
                    top.present(alert, animated: true)
                    return
                }
                self.train?.refresh()
            }
        }
        SettingsSheet.present(sheet, from: top)
    }

    @objc private func openImport() {
        guard presentedViewController == nil else { return }
        holders[selectedIndex].leaveSnapshot(of: page.webView)
        let holder = Holder(pageView: "import")
        holder.navigationItem.title = "IMPORT"
        holder.navigationItem.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .close, target: self,
                                                                  action: #selector(closeImport))
        let nav = UINavigationController(rootViewController: holder)
        Shell.styleTitles(nav.navigationBar)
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
/// TrainScreen is one with the app's own Train drawn over it.
class Holder: UIViewController {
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
