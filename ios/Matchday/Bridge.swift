import WebKit

/// What the page asks the app for that a web page can't do:
/// `window.matchdayApp.call(op, args)` returns a Promise (Page.swift injects it).
///
/// Each op is small and generic, and what to do with the answer is the page's, so the
/// logic changes with the page and not with a new build. Times are epoch ms both ways.
///   health.workouts {from, to}               → [{a, stats}]  (Health.workouts)
///   health.quantity {type, unit, from, to, watch} → [[ms, value]]
///   health.category {type, from, to}         → [[start ms, end ms, value]]
///   health.nights   {from, to}               → nights sent (build 19: Sync sends the new or changed ones)
///   keychain.set    {key, value}             → true  (key: pat or pin)
///   train.changed   {}                       → true  (build 12: the app's Train reads the page again)
///   settings.open   {}                       → true  (build 16: the app's settings sheet, not the page's)
/// An op this build doesn't have rejects with a message saying so.
@MainActor
final class Bridge: NSObject, WKScriptMessageHandlerWithReply {
    let health = Health()
    /// After the Keychain changes: the page's next load is handed the new values.
    var keychainChanged: @MainActor () -> Void = {}
    /// Something on the page's Train changed: the app's Train screen reads it again.
    var trainChanged: @MainActor () -> Void = {}
    /// The page asked for its settings: the app's own sheet (build 16).
    var openSettings: @MainActor () -> Void = {}

    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage) async -> (Any?, String?) {
        // Only the page itself, never a frame inside it.
        guard message.frameInfo.isMainFrame, message.frameInfo.securityOrigin.host == Page.address.host() else {
            return (nil, "Not from the page.")
        }
        guard let body = message.body as? [String: Any], let op = body["op"] as? String else {
            return (nil, "The app didn't understand that.")
        }
        let now = Date().timeIntervalSince1970 * 1000
        func date(_ key: String) -> Date {
            Date(timeIntervalSince1970: ((body[key] as? Double) ?? now) / 1000)
        }
        let text = { (key: String) in body[key] as? String ?? "" }
        do {
            switch op {
            case "health.workouts":
                return (try await health.workouts(from: date("from"), to: date("to")), nil)
            case "health.quantity":
                return (try await health.readings(type: text("type"), unit: text("unit"), from: date("from"),
                                                  to: date("to"), watch: body["watch"] as? Bool ?? false), nil)
            case "health.category":
                return (try await health.samples(type: text("type"), from: date("from"), to: date("to")), nil)
            case "health.nights":
                return (try await Sync.shared.sendNights(from: date("from"), to: date("to")), nil)
            case "keychain.set":
                guard Keychain.keys.contains(text("key")) else { return (nil, "No such key.") }
                guard Keychain.set(text("key"), text("value")) else { return (nil, "The Keychain refused it.") }
                keychainChanged()
                return (true, nil)
            case "train.changed":
                trainChanged()
                return (true, nil)
            case "settings.open":
                openSettings()
                return (true, nil)
            default:
                return (nil, "This build of the app has no \(op). A newer build may.")
            }
        } catch {
            return (nil, error.localizedDescription)
        }
    }
}
