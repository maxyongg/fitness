import UIKit
import WebKit

/// The phone page (index.html on GitHub Pages) in a full-screen web view.
///
/// The page is fetched with URLSession, saved, and shown with loadHTMLString under its
/// own address, so its origin stays https://maxyongg.github.io: localStorage, its fetches
/// of data/ and the GitHub API, and the debrief Worker's origin check work as in Safari,
/// and the saved copy opens with no signal. Coming back to the app checks for a newer
/// page and swaps it in unless a field has focus. The page keeps the sets being typed in a
/// draft (localStorage), so a swap loses nothing. Re-prescriptions are rx.json (since
/// 2026-12-17), which the page re-reads itself each time it comes to the front.
///
/// The page sees `window.matchdayApp` before its own script runs: the version and build
/// number, whether Health can be read, the token and PIN saved in the Keychain, and `call(op, args)`,
/// the bridge to the app (Bridge.swift), and `chrome`: the app draws the title and tab bars
/// (Shell.swift), so the page hides its own. `native` lists the screens the app draws
/// itself (build 12: "train", Train.swift; build 13: "own", the own workout there; build
/// 14: "sets", a row a set with a tick; build 15: "sets2", a tap on Previous and a swipe to
/// delete a set, and the page draws Train itself without it; build 16: "rest", the rest
/// timer's bar and its alert, and "settings", the settings sheet), each with the page as
/// its engine.
@MainActor
final class Page: NSObject {
    static let address = URL(string: "https://maxyongg.github.io/fitness/")!
    /// Coming back to the app checks for a newer page at most this often.
    static let checkEvery: TimeInterval = 5 * 60
    static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1"
    /// The build number: the ios workflow's run number, as TestFlight shows it.
    static let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
    private static let saved = URL.applicationSupportDirectory.appending(path: "index.html")

    let webView: WKWebView
    private let bridge = Bridge()
    private var scripts: WKUserContentController { webView.configuration.userContentController }
    /// The HTML on screen, and the ETag it came with.
    private var shown: String?
    private var etag: String?
    private var lastCheck = Date.distantPast
    private var checking = false
    /// Each time a page has loaded: Shell tells it which view is on screen.
    var loaded: @MainActor () -> Void = {}
    /// The page's Train changed (the bridge's train.changed).
    var trainChanged: @MainActor () -> Void = {}
    /// The page asked for its settings (its own links to them, as well as the cog).
    var openSettings: @MainActor () -> Void = {}

    override init() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        webView = WKWebView(frame: .zero, configuration: config)
        super.init()
        scripts.addScriptMessageHandler(bridge, contentWorld: .page, name: "matchday")
        installScript()
        bridge.keychainChanged = { [weak self] in self?.installScript() }
        bridge.trainChanged = { [weak self] in self?.trainChanged() }
        bridge.openSettings = { [weak self] in self?.openSettings() }
        let ground = UIColor(named: "Ground") ?? .black
        webView.isOpaque = false
        webView.backgroundColor = ground
        webView.scrollView.backgroundColor = ground
        // The page lays itself out under the status bar and home indicator with
        // env(safe-area-inset-*), as it does from the Home Screen.
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.allowsLinkPreview = false
        webView.isInspectable = true
        webView.navigationDelegate = self
        webView.uiDelegate = self
        if let html = try? String(contentsOf: Page.saved, encoding: .utf8) { show(html) }
    }

    /// The app came to the front (also at launch).
    func becameActive() {
        if shown == nil || Date().timeIntervalSince(lastCheck) > Page.checkEvery {
            Task { await check() }
        }
    }

    /// Fetches the page, saves it, and shows it if it differs from what is on screen.
    func check() async {
        guard !checking else { return }
        checking = true
        defer { checking = false }
        lastCheck = Date()

        var request = URLRequest(url: Page.address, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        if let etag { request.setValue(etag, forHTTPHeaderField: "If-None-Match") }
        guard let reply = try? await URLSession.shared.data(for: request),
              let http = reply.1 as? HTTPURLResponse else {
            if shown == nil { showOffline() }
            return
        }
        let data = reply.0
        if http.statusCode == 304 { return }
        guard http.statusCode == 200, let html = String(data: data, encoding: .utf8), html.contains("<html") else {
            if shown == nil { showOffline() }
            return
        }
        let tag = http.value(forHTTPHeaderField: "ETag")
        if html == shown {
            etag = tag
            return
        }
        try? FileManager.default.createDirectory(
            at: Page.saved.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: Page.saved, options: .atomic)
        if shown != nil {
            // Typing a set: leave it. The ETag stays old, so the next check swaps it in.
            let typing = await fieldHasFocus()
            if typing { return }
        }
        etag = tag
        show(html)
    }

    /// window.matchdayApp, run before the page's own script on every load. Rebuilt when the
    /// Keychain changes, so a later load (a re-prescription swapped in) sees the new values.
    private func installScript() {
        var saved: [String: String] = [:]
        for key in Keychain.keys { saved[key] = Keychain.get(key) ?? "" }
        let json = (try? JSONSerialization.data(withJSONObject: saved)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        let source = """
            window.matchdayApp = {
              version: "\(Page.version)",
              build: "\(Page.build)",
              health: \(Health.available),
              sync: \(Health.available),
              chrome: true,
              native: ["train", "own", "sets", "sets2", "rest", "settings"],
              saved: \(json),
              call: function (op, args) {
                return window.webkit.messageHandlers.matchday.postMessage(Object.assign({ op: op }, args || {}));
              }
            };
            """
        scripts.removeAllUserScripts()
        scripts.addUserScript(WKUserScript(source: source, injectionTime: .atDocumentStart, forMainFrameOnly: true))
    }

    /// Has the page show one of its views (index.html's view-<id>), as its own nav did,
    /// and returns once the page has drawn it (two animation frames), or after half a
    /// second if it can't say. The tab keeps a still over the web view until then (build
    /// 18): moved into a tab, the web view went on showing its last view for a frame or
    /// two, the page's own Train when leaving Train.
    func show(view: String) async {
        let script = """
            if (window.matchdayChrome) window.matchdayChrome.show(v);
            await new Promise(function (r) { requestAnimationFrame(function () { requestAnimationFrame(r); }); });
            return true;
            """
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            let once = Once { done.resume() }
            webView.callAsyncJavaScript(script, arguments: ["v": view], in: nil, in: .page) { _ in
                Task { @MainActor in once.fire() }
            }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(500))
                once.fire()
            }
        }
    }

    func run(_ script: String) {
        webView.evaluateJavaScript(script, completionHandler: nil)
    }

    /// The app's Train screen as the page has it (index.html, "the app's own Train
    /// screen"), as JSON; nil before the page has loaded, or from a page without it.
    func trainState() async -> Data? {
        await json("window.matchdayTrain ? JSON.stringify(window.matchdayTrain.state()) : ''")
    }

    /// Hands the page a tap or a keystroke from the app's Train screen; the state after it.
    func trainAct(_ action: [String: Any]) async -> Data? {
        guard let body = try? JSONSerialization.data(withJSONObject: action),
              let args = String(data: body, encoding: .utf8) else { return nil }
        return await json("window.matchdayTrain ? JSON.stringify(window.matchdayTrain.act(\(args))) : ''")
    }

    /// Every exercise the page knows (the log, the history, the programme), newest first, for
    /// the picker: [{name, seen}].
    func trainExercises() async -> Data? {
        await json("window.matchdayTrain && window.matchdayTrain.exercises ? JSON.stringify(window.matchdayTrain.exercises()) : ''")
    }

    /// The settings as the page has them (build 16): {pat, pin, rest, choices}.
    func settings() async -> Data? {
        await json("window.matchdayTrain && window.matchdayTrain.settings ? JSON.stringify(window.matchdayTrain.settings()) : ''")
    }

    /// Saves the settings sheet's values on the page, which keeps them (and hands the token
    /// and PIN to the Keychain, as its own sheet does). False if the page couldn't.
    func saveSettings(pat: String, pin: String, rest: Int?) async -> Bool {
        var v: [String: Any] = ["pat": pat, "pin": pin]
        if let rest { v["rest"] = rest }
        guard let body = try? JSONSerialization.data(withJSONObject: v),
              let args = String(data: body, encoding: .utf8) else { return false }
        let out = await json("window.matchdayTrain && window.matchdayTrain.saveSettings ? String(window.matchdayTrain.saveSettings(\(args))) : ''")
        return out.flatMap { String(data: $0, encoding: .utf8) } == "true"
    }

    /// Runs a script that returns a string; nil for an empty one, an error or anything else.
    private func json(_ script: String) async -> Data? {
        await withCheckedContinuation { done in
            webView.evaluateJavaScript(script) { result, _ in
                let text = result as? String ?? ""
                done.resume(returning: text.isEmpty ? nil : text.data(using: .utf8))
            }
        }
    }

    private func show(_ html: String) {
        shown = html
        webView.loadHTMLString(html, baseURL: Page.address)
    }

    private func showOffline() {
        webView.loadHTMLString(Page.offline, baseURL: nil)
    }

    private func fieldHasFocus() async -> Bool {
        await withCheckedContinuation { done in
            webView.evaluateJavaScript(
                "(function () { var e = document.activeElement; return !!e && /^(INPUT|TEXTAREA|SELECT)$/.test(e.tagName); })()"
            ) { result, _ in
                done.resume(returning: (result as? Bool) == true)
            }
        }
    }

    private static let offline = """
        <!DOCTYPE html><html><head>
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <style>
          html, body { margin: 0; height: 100%; }
          body { box-sizing: border-box; display: grid; place-items: center; padding: 0 32px;
                 font: 17px/1.4 -apple-system, sans-serif; text-align: center;
                 background: #0b100f; color: #eef2ec; }
          @media (prefers-color-scheme: light) { body { background: #eef0ea; color: #131a18; } }
        </style></head><body>
        <p>Matchday needs a connection the first time it opens.<br>Open it again once you have signal.</p>
        </body></html>
        """
}

extension Page: WKNavigationDelegate, WKUIDelegate {
    /// Only the page itself stays in the app. Anything else (shortcuts://, GitHub, a link
    /// in a debrief) opens in its own app or in Safari, so there is never a page here
    /// without a way back.
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard let url = navigationAction.request.url else { return .cancel }
        if navigationAction.targetFrame?.isMainFrame == false { return .allow }
        if ["about", "blob", "data"].contains(url.scheme ?? "") { return .allow }
        if url.host() == Page.address.host(), ["/fitness", "/fitness/", "/fitness/index.html"].contains(url.path()) {
            return .allow
        }
        _ = await UIApplication.shared.open(url)
        return .cancel
    }

    /// target="_blank" and window.open: open outside too.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url { UIApplication.shared.open(url) }
        return nil
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        loaded()
    }

    /// The page's alert() and confirm(), as the system's alerts. Without these a web view
    /// shows nothing and confirm() answers no (debriefing before the watch data is in asks).
    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo) async {
        _ = await ask(message, cancel: false)
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo) async -> Bool {
        await ask(message, cancel: true)
    }

    private func ask(_ message: String, cancel: Bool) async -> Bool {
        guard var top = webView.window?.rootViewController else { return false }
        while let shown = top.presentedViewController { top = shown }
        let host = top
        return await withCheckedContinuation { done in
            let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            if cancel {
                alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in done.resume(returning: false) })
            }
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in done.resume(returning: true) })
            host.present(alert, animated: true)
        }
    }

    /// iOS ended the page's process (memory, while in the background): show it again
    /// rather than a blank screen.
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        if let shown { webView.loadHTMLString(shown, baseURL: Page.address) } else { showOffline() }
    }
}

/// Runs its action the first time it fires: a continuation resumed by whichever comes first.
@MainActor
final class Once {
    private var action: (() -> Void)?

    init(_ action: @escaping () -> Void) { self.action = action }

    func fire() {
        let a = action
        action = nil
        a?()
    }
}
