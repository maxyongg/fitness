import BackgroundTasks
import HealthKit
import UIKit

/// The watch's workouts and nights, sent without opening the app (build 19, version 1.2).
///
/// Health wakes the app, even when it isn't running, when the watch hands the phone a new
/// workout, a new night or the day's resting heart rate (HKObserverQuery and background
/// delivery, set up at launch by AppDelegate). The app then has a few seconds: no page, so
/// this sends by itself, straight to the repo with the token in the Keychain, as an upload
/// in inbox/ for the Watch upload Action (watch.py):
///   - each workout Health hasn't handed over before (an anchored query) as Apple's own
///     record with the watch's readings in it, one JSON line under "workouts:", which
///     watch.py reads the way the page's healthWorkout() does;
///   - each night that is new or changed, in the shortcut's format (freshNights).
/// While the phone is locked Health can't be read; it asks iOS for another try later
/// (a background app refresh), and opening the app reads as before.
///
/// In front, the page does the reading as it always has (it saves a workout at once, for
/// the debrief): Health's news just tells it to read now (onNew), and the workouts it will
/// see are marked seen here so they don't go up twice. The nights are always sent from here,
/// in front through the bridge (health.nights), so one list says which have gone up.
///
/// Each wake is noted in a short log, shown in Settings, so what iOS actually does can be seen.
@MainActor
final class Sync {
    static let shared = Sync()

    /// The repo the page saves to (rx.json's repo).
    static let repo = "maxyongg/fitness"
    static let refreshID = "com.maxyongg.matchday.sync"
    private static let days = 3                      // the page's APP_DAYS
    private static let nightGap: Double = 2 * 3600e3  // the page's APP_NIGHT_GAP, watch.py's NIGHT_GAP_H
    private static let keepNights: Double = 10 * 864e5

    /// Health tells the app something new arrived while it is in front.
    var onNew: (@MainActor () -> Void)?

    private let store = HKHealthStore()
    private let health = Health(asking: false)
    private var started = false
    private var waiting: [() -> Void] = []
    private var reasons: [String] = []
    private var running = false
    private var again = false

    private static let watched: [(HKSampleType, String)] = [
        (HKObjectType.workoutType(), "workout"),
        (HKCategoryType(.sleepAnalysis), "sleep"),
        (HKQuantityType(.restingHeartRate), "resting HR"),
    ]

    // MARK: Launch

    /// From application(_:didFinishLaunchingWithOptions:), on every launch, the background
    /// ones too: Health only wakes an app whose observers are set up again each time.
    func start() {
        guard Health.available, !started else { return }
        started = true
        _ = BGTaskScheduler.shared.register(forTaskWithIdentifier: Sync.refreshID, using: nil) { task in
            Task { @MainActor in Sync.shared.refresh(task) }
        }
        for (type, name) in Sync.watched {
            let query = HKObserverQuery(sampleType: type, predicate: nil) { _, done, _ in
                Task { @MainActor in Sync.shared.wake(name, done) }
            }
            store.execute(query)
            Task {
                do {
                    try await store.enableBackgroundDelivery(for: type, frequency: .immediate)
                    Sync.delivery[name] = nil
                } catch {
                    Sync.delivery[name] = error.localizedDescription
                }
            }
        }
    }

    /// Background delivery that Health refused, by what it watches (Settings shows it).
    static var delivery: [String: String] = [:]

    private func refresh(_ task: BGTask) {
        let finish = Once { task.setTaskCompleted(success: true) }
        task.expirationHandler = { Task { @MainActor in finish.fire() } }
        wake("retry") { finish.fire() }
    }

    private func scheduleRetry() {
        let request = BGAppRefreshTaskRequest(identifier: Sync.refreshID)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)
        try? BGTaskScheduler.shared.submit(request)
    }

    // MARK: A wake

    /// Each call from Health, or the retry, with what it must be told when done. Calls that
    /// come together (a launch fires every observer once) are handled as one.
    func wake(_ reason: String, _ done: @escaping () -> Void) {
        waiting.append(done)
        if !reasons.contains(reason) { reasons.append(reason) }
        if running { again = true; return }
        running = true
        Task { await drain() }
    }

    private func drain() async {
        try? await Task.sleep(for: .milliseconds(400))
        repeat {
            again = false
            let why = reasons.joined(separator: ", ")
            reasons = []
            await check(why)
        } while again
        running = false
        let done = waiting
        waiting = []
        // Always: Health stops waking an app that fails to answer three times.
        done.forEach { $0() }
    }

    private func check(_ why: String) async {
        let app = UIApplication.shared
        if app.applicationState != .background {
            _ = try? await newWorkouts(markSeen: true)
            onNew?()
            return
        }
        let task = app.beginBackgroundTask(withName: "Matchday upload")
        defer { if task != .invalid { app.endBackgroundTask(task) } }
        guard app.isProtectedDataAvailable else {
            note(why, "phone locked, Health can't be read: tries again later")
            scheduleRetry()
            return
        }
        guard let token = Keychain.get("pat"), !token.isEmpty else {
            note(why, "no GitHub token in the app: open it once")
            return
        }
        do {
            let now = Date()
            let (workouts, anchor) = try await newWorkouts(markSeen: false)
            var lines: [String] = []
            for w in workouts {
                // Whole seconds, as the page asks (its hkTime of the record's dates).
                let from = Date(timeIntervalSince1970: w.startDate.timeIntervalSince1970.rounded(.down))
                let to = Date(timeIntervalSince1970: w.endDate.timeIntervalSince1970.rounded(.down))
                let hr = try await health.readings(type: HKQuantityTypeIdentifier.heartRate.rawValue, unit: "count/min",
                                                   from: from, to: to, watch: true)
                var rec = Health.record(w)
                rec["hr"] = hr.map { [$0[0], min(255, $0[1].rounded())] }
                if let data = try? JSONSerialization.data(withJSONObject: rec), let line = String(data: data, encoding: .utf8) {
                    lines.append(line)
                }
            }
            let nights = try await freshNights(from: now.addingTimeInterval(-Double(Sync.days) * 86400), to: now)
            if lines.isEmpty && nights.isEmpty {
                if let anchor { Sync.saveAnchor(anchor) }
                note(why, "nothing new")
                return
            }
            var text = Sync.nightText(nights, sent: now)
            if !lines.isEmpty { text += "workouts:\n" + lines.joined(separator: "\n") + "\n" }
            try await put("inbox/watch-\(Sync.fileStamp.string(from: now))-bg.txt", text,
                          message: "watch upload (background)", token: token)
            if let anchor { Sync.saveAnchor(anchor) }
            markSent(nights)
            note(why, "sent " + Sync.count(workouts.count, "workout") + (lines.isEmpty || nights.isEmpty ? "" : ", ")
                 + (nights.isEmpty ? "" : Sync.count(nights.count, "night")))
        } catch {
            let locked = (error as? HKError)?.code == .errorDatabaseInaccessible
            note(why, locked ? "phone locked, Health can't be read: tries again later"
                             : "didn't send: \(error.localizedDescription)")
            scheduleRetry()
        }
    }

    // MARK: Workouts

    /// Workouts from the last few days that Health hasn't handed this app before, and the
    /// anchor to save once they have gone up. markSeen: save it now (the page has them).
    private func newWorkouts(markSeen: Bool) async throws -> ([HKWorkout], HKQueryAnchor?) {
        let since = Date().addingTimeInterval(-Double(Sync.days) * 86400)
        let query = HKAnchoredObjectQueryDescriptor(
            predicates: [.workout(HKQuery.predicateForSamples(withStart: since, end: nil, options: .strictStartDate))],
            anchor: Sync.loadAnchor())
        let result = try await query.result(for: store)
        if markSeen { Sync.saveAnchor(result.newAnchor) }
        return (result.addedSamples, result.newAnchor)
    }

    private static let anchorKey = "sync.workoutAnchor"

    private static func loadAnchor() -> HKQueryAnchor? {
        guard let data = UserDefaults.standard.data(forKey: anchorKey) else { return nil }
        return try? NSKeyedUnarchiver.unarchivedObject(ofClass: HKQueryAnchor.self, from: data)
    }

    private static func saveAnchor(_ anchor: HKQueryAnchor) {
        if let data = try? NSKeyedArchiver.archivedData(withRootObject: anchor, requiringSecureCoding: true) {
            UserDefaults.standard.set(data, forKey: anchorKey)
        }
    }

    // MARK: Nights (the page's sendNights, the same rules)

    struct Night {
        var start: Double, end: Double
        var samples: [[Double]] = []
        var hr: [[Double]] = [], hrv: [[Double]] = [], rhr: [[Double]] = []
        var key: String { String(Int64(start)) }
        /// What says it changed: its samples, how many heart-rate and HRV readings it has,
        /// and the day's resting heart rate (often written later in the day).
        var digest: String {
            let last = samples.map { $0[1] }.max() ?? 0
            let resting = rhr.last.map { String(Int(($0[1] * 10).rounded())) } ?? "-"
            return "\(samples.count)|\(Int64(last.rounded()))|\(hr.count)|\(hrv.count)|\(resting)"
        }
    }

    private static let sentKey = "sync.nightsSent"

    /// Nights that end in [from, to] and haven't gone up as they are now. Sleep is read
    /// from a day earlier, so a night across `from` comes whole.
    private func freshNights(from: Date, to: Date) async throws -> [Night] {
        let sleep = try await health.samples(type: HKCategoryTypeIdentifier.sleepAnalysis.rawValue,
                                             from: from.addingTimeInterval(-86400), to: to)
        var spans: [Night] = []
        for s in sleep.sorted(by: { $0[0] < $1[0] }) {
            if var last = spans.last, s[0] - last.end <= Sync.nightGap {
                last.end = max(last.end, s[1])
                last.samples.append(s)
                spans[spans.count - 1] = last
            } else {
                spans.append(Night(start: s[0], end: s[1], samples: [s]))
            }
        }
        let edge = from.timeIntervalSince1970 * 1000
        let sent = UserDefaults.standard.dictionary(forKey: Sync.sentKey) as? [String: String] ?? [:]
        var fresh: [Night] = []
        for var n in spans where n.end >= edge {
            let a = Date(timeIntervalSince1970: n.start / 1000), b = Date(timeIntervalSince1970: n.end / 1000)
            let day = Calendar.current.startOfDay(for: b)
            n.hr = try await health.readings(type: HKQuantityTypeIdentifier.heartRate.rawValue, unit: "count/min",
                                             from: a, to: b, watch: true)
            n.hrv = try await health.readings(type: HKQuantityTypeIdentifier.heartRateVariabilitySDNN.rawValue, unit: "ms",
                                              from: a, to: b, watch: false)
            n.rhr = try await health.readings(type: HKQuantityTypeIdentifier.restingHeartRate.rawValue, unit: "count/min",
                                              from: day, to: day.addingTimeInterval(86400), watch: false)
            if sent[n.key] != n.digest { fresh.append(n) }
        }
        return fresh
    }

    private func markSent(_ nights: [Night]) {
        guard !nights.isEmpty else { return }
        var sent = UserDefaults.standard.dictionary(forKey: Sync.sentKey) as? [String: String] ?? [:]
        for n in nights { sent[n.key] = n.digest }
        let old = Date().timeIntervalSince1970 * 1000 - Sync.keepNights
        sent = sent.filter { (Double($0.key) ?? 0) >= old }
        UserDefaults.standard.set(sent, forKey: Sync.sentKey)
    }

    /// The page asked (health.nights, in front): send the nights that are new or changed.
    func sendNights(from: Date, to: Date) async throws -> Int {
        guard let token = Keychain.get("pat"), !token.isEmpty else {
            throw Problem("The app has no GitHub token yet. Save it in Settings.")
        }
        let nights = try await freshNights(from: from, to: to)
        if nights.isEmpty { return 0 }
        try await put("inbox/watch-\(Sync.fileStamp.string(from: to))-app.txt", Sync.nightText(nights, sent: to),
                      message: "watch upload (app)", token: token)
        markSent(nights)
        note("in front", "sent " + Sync.count(nights.count, "night"))
        return nights.count
    }

    /// The upload, in the shortcut's format (watch.py's read_all). With no nights, only the
    /// heart-rate labels watch.py needs, so it doesn't report an empty night.
    static func nightText(_ nights: [Night], sent: Date) -> String {
        var lines = ["matchday-watch 1", "sent: " + iso.string(from: sent)]
        func put(_ label: String, _ rows: [[Double]], _ col: Int, _ fmt: (Double) -> String) {
            lines.append(label + ":")
            lines += rows.map { fmt($0[col]) }
        }
        let all = { (k: KeyPath<Night, [[Double]]>) in nights.flatMap { $0[keyPath: k] } }
        let time = { (ms: Double) in iso.string(from: Date(timeIntervalSince1970: ms / 1000)) }
        let hr = all(\.hr)
        put("hr", hr, 1, num)
        put("times", hr, 0, time)
        if !nights.isEmpty {
            let samples = all(\.samples), rhr = all(\.rhr), hrv = all(\.hrv)
            put("sleep", samples, 2) { String(Int($0)) }
            put("sleep start", samples, 0, time)
            put("sleep end", samples, 1, time)
            put("rhr", rhr, 1, num)
            put("rhr times", rhr, 0, time)
            put("hrv", hrv, 1, num)
            put("hrv times", hrv, 0, time)
        }
        return lines.joined(separator: "\n") + "\n"
    }

    /// The page's num(): one decimal, none when it is whole.
    private static func num(_ v: Double) -> String {
        let r = (v * 10).rounded() / 10
        return r == r.rounded() ? String(Int(r)) : String(r)
    }

    /// "2026-12-17T07:03:05+08:00", the phone's time with its offset (the page's isoLocal).
    private static let iso: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        f.dateFormat = "yyyy-MM-dd'T'HH:mm:ssxxx"
        return f
    }()

    private static let fileStamp: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        f.dateFormat = "yyyyMMdd-HHmmss"
        return f
    }()

    private static func count(_ n: Int, _ what: String) -> String {
        n == 0 ? "" : "\(n) \(what)\(n == 1 ? "" : "s")"
    }

    // MARK: GitHub

    /// A new file in the repo, as the page's ghPut does it (the name is new, so no sha).
    private func put(_ path: String, _ text: String, message: String, token: String) async throws {
        guard let url = URL(string: "https://api.github.com/repos/\(Sync.repo)/contents/\(path)") else {
            throw Problem("Bad path \(path).")
        }
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.httpMethod = "PUT"
        request.setValue("token \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "message": message, "content": Data(text.utf8).base64EncodedString(),
        ])
        let (_, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 401 || status == 403 { throw Problem("GitHub refused the token (\(status)).") }
        guard (200..<300).contains(status) else { throw Problem("GitHub answered \(status).") }
    }

    // MARK: The log

    private static let logKey = "sync.log"
    private static let logStamp: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB")
        f.timeZone = .current
        f.dateFormat = "EEE d MMM HH:mm"
        return f
    }()

    /// Newest first: "Thu 17 Dec 07:42 · sleep · sent 1 night".
    static var log: [String] { UserDefaults.standard.stringArray(forKey: logKey) ?? [] }

    private func note(_ why: String, _ what: String) {
        var entries = Sync.log
        let tail = " · " + why + " · " + what
        // The same news again (several "nothing new" in a row): keep the newest only.
        if let first = entries.first, first.hasSuffix(tail) { entries.removeFirst() }
        entries.insert(Sync.logStamp.string(from: Date()) + tail, at: 0)
        UserDefaults.standard.set(Array(entries.prefix(40)), forKey: Sync.logKey)
    }
}
