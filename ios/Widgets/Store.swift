import Foundation

/// The repo's files the widgets read, as the Claude-app widget does: from main on GitHub,
/// with no login, so the widgets need nothing from the app. Each good copy is kept in the
/// extension's caches, so a widget with no signal still shows the last one it had.
///
/// If the repo goes private (ios/README.md, Next builds 6), this needs the app's token:
/// a keychain group shared with the app.
enum Store {
    static let base = "https://raw.githubusercontent.com/maxyongg/fitness/main/"

    static func get(_ path: String) async -> Data? {
        if let url = URL(string: base + path) {
            var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
            req.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
            if let got = try? await URLSession.shared.data(for: req),
               (got.1 as? HTTPURLResponse)?.statusCode == 200, !got.0.isEmpty {
                try? got.0.write(to: kept(path), options: .atomic)
                return got.0
            }
        }
        return try? Data(contentsOf: kept(path))
    }

    private static func kept(_ path: String) -> URL {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent(path.replacingOccurrences(of: "/", with: "_"))
    }

    static func decode<T: Decodable>(_ type: T.Type, _ data: Data?) -> T? {
        guard let data else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}

// MARK: - state.json (the slots, and what was done when)

struct StateFile: Decodable {
    struct Slot: Decodable {
        var name: String?
        var sets: Int?
        var reps: String?
        var load: Double?
        var unit: String?
        var type: String?
    }
    struct Last: Decodable {
        var date: String?
        var type: String?
        var name: String?
    }
    var slots: [String: [Slot]]?
    var last_done: [String: String]?
    var last_session: Last?
    var rx_after: String?
}

/// state.json's load review (review.py), read on its own so that a field it adds or
/// changes can only cost the XL widget its "last time" lines, never the session.
struct ReviewFile: Decodable {
    struct Entry: Decodable {
        var slot: Int?
        var name: String?
        /// Newest first: "12-12 30kg × 12, 10, 8".
        var last: [String]?
    }
    var review: [String: [Entry]]?
}

// MARK: - data/health.json's nights and data/hr/sleep-YYYY-MM.json's timelines

struct HealthFile: Decodable {
    var nights: [Night]?
}

/// One night as watch.py writes it: dated by the morning it ended, minutes asleep and awake,
/// each stage's minutes, HRV (ms) and Apple's resting heart rate.
struct Night: Decodable {
    struct HR: Decodable {
        var avg: Double?
        var low: Double?
    }
    var date: String?
    var start: String?
    var end: String?
    var asleep: Double?
    var awake: Double?
    var stages: [String: Double]?
    var hrv: Double?
    var rhr: Double?
    var hr: HR?
}

struct SleepMonth: Decodable {
    var nights: [String: NightTimeline]?
}

/// A night's stages as the watch wrote them, in minutes from t0.
struct NightTimeline: Decodable {
    var t0: String?
    var stages: [Span]?
}

/// [from, to, stage]: two numbers and a word, in one array.
struct Span: Decodable {
    var from: Double
    var to: Double
    var stage: String

    init(from decoder: Decoder) throws {
        var c = try decoder.unkeyedContainer()
        from = try c.decode(Double.self)
        to = try c.decode(Double.self)
        stage = try c.decode(String.self)
    }

    init(_ from: Double, _ to: Double, _ stage: String) {
        self.from = from
        self.to = to
        self.stage = stage
    }
}
