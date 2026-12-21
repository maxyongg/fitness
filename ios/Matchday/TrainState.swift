import Foundation

/// The page's Train screen as data: what `window.matchdayTrain.state()` returns
/// (index.html, "the app's own Train screen"). Every field is optional, so a page that
/// adds, drops or renames one still reads; what is missing just isn't drawn.
struct TrainState: Decodable, Equatable {
    /// The adaptor's version: 3 from build 14's set rows. Anything older is a page this
    /// build can't draw (an offline copy from before), and the page's own Train shows.
    var v: Int?
    var native: Bool?
    var modal: Bool?
    var status: String?
    var cur: String?
    var tabs: [TrainTab]?
    var session: TrainSession?
    var football: TrainFootball?
    var own: TrainOwn?
    var save: TrainSave?
    var debrief: TrainDebrief?
    var toast: TrainToast?
    /// The rest timer, running or just up (build 16).
    var rest: TrainRest?
}

/// A rest after a tick: when it ends (epoch ms), how long it is in all, and after what.
struct TrainRest: Decodable, Equatable {
    var end: Double?
    var secs: Int?
    var label: String?
}

struct TrainTab: Decodable, Equatable {
    var id: String?
    var name: String?
    var day: String?
    var next: Bool?
}

struct TrainSession: Decodable, Equatable {
    var meta: String?
    var next: Bool?
    var name: String?
    var brief: String?
    var note: String?
    var slots: String?
    var sets: String?
    var mins: String?
    var logged: String?
    var of: String?
    var short: TrainShort?
    var ready: TrainReady?
    /// Last night in a few words, for its tile (build 16): "HRV 97 · 7h42".
    var readySum: TrainReadySum?
    var exercises: [TrainSlot]?
    var notes: String?
    var extra: String?
}

struct TrainReadySum: Decodable, Equatable {
    var text: String?
    var off: Bool?
}

struct TrainShort: Decodable, Equatable {
    var on: Bool?
    var label: String?
}

/// One slot, the programme's or one added today (an own workout's exercises are slots
/// too). `today` is the slot's `do` line in rx.json; `no` its number on screen.
struct TrainSlot: Decodable, Equatable {
    var i: Int?
    var no: Int?
    var anchor: Bool?
    var kick: String?
    var name: String?
    /// Added for today (a session's), or an own workout's.
    var added: Bool?
    var own: Bool?
    /// Out for today: drawn as a line to put back.
    var removed: Bool?
    /// The slot's own choices: its exercise (an anchor has only that), its alternatives, and
    /// today's swap. `free`: today's swap is none of them.
    var options: [TrainOption]?
    var free: Bool?
    var swapped: String?
    var target: String?
    var scheme: String?
    var total: String?
    var today: String?
    /// Last time, newest first: the coach's `last` line as rows, or the log's last run.
    var history: [TrainHistoryRow]?
    var why: String?
    var call: String?
    var review: TrainReview?
    var hidden: Bool?
    var done: Bool?
    /// Finished and folded to a line (build 16); `summary` is what was done, "30 × 12, 11, 10".
    var folded: Bool?
    var summary: String?
    /// "kg", or "+kg" for a bodyweight exercise's added load.
    var unit: String?
    var sets: [TrainSet]?
    /// Its superset (build 26); none for a slot out for today.
    var superset: TrainSuperset?
}

/// Exercises done back to back, round by round, with the rest after the round (build 26,
/// his ask 2026-12-21). For today only; the page keeps them and sits them together.
struct TrainSuperset: Decodable, Equatable {
    /// "first", "mid" or "last" in its superset; empty when it's in none.
    var pos: String?
    /// "Superset with Reverse Fly (Machine)".
    var label: String?
    var group: Int?
    /// Every other exercise on today's sheet it could be done with; `on`, in its superset.
    var options: [TrainSupersetOption]?
}

struct TrainSupersetOption: Decodable, Equatable {
    var i: Int?
    var no: Int?
    var name: String?
    var on: Bool?
}

/// A set row: what's typed, the grey numbers a tick takes, last time's set, and the tick.
struct TrainSet: Decodable, Equatable {
    var kg: String?
    var kgHint: String?
    var reps: String?
    var repsHint: String?
    var prev: String?
    /// A tap on `prev` fills the row with it (build 15).
    var fill: Bool?
    var done: Bool?
}

struct TrainHistoryRow: Decodable, Equatable {
    var date: String?
    var groups: [TrainHistoryGroup]?
    var note: String?
}

/// "70kg × 8, 8, 8": a load and its reps, or just a tag ("not run", "back-off").
struct TrainHistoryGroup: Decodable, Equatable {
    var load: String?
    var reps: String?
    var tag: String?
}

struct TrainReview: Decodable, Equatable {
    var status: String?
    var word: String?
    var top: Bool?
    var line: String?
}

struct TrainOption: Decodable, Equatable {
    var name: String?
    var seen: String?
    var prescribed: Bool?
    var active: Bool?
}

struct TrainReady: Decodable, Equatable {
    var title: String?
    var time: String?
    var stale: String?
    var rows: [TrainReadyRow]?
    var foot: String?
}

struct TrainReadyRow: Decodable, Equatable {
    var k: String?
    var v: String?
    var note: String?
    var off: Bool?
}

struct TrainFootball: Decodable, Equatable {
    var meta: String?
    var logged: Bool?
    var text: String?
    var games: Int?
    var minutes: Int?
    var load: String?
    var played: Bool?
    var effort: Int?
    var read: String?
    var notes: String?
    var watch: String?
}

struct TrainSave: Decodable, Equatable {
    var text: String?
    var enabled: Bool?
    var look: String?
}

/// The debrief card: `kind` is watch (waiting for the workout), loading, text (arriving),
/// thread (done: the coach's text and his replies) or error.
struct TrainDebrief: Decodable, Equatable {
    var kind: String?
    var text: String?
    var status: String?
    var ok: Bool?
    var thread: [TrainMessage]?
    var pending: Bool?
}

struct TrainMessage: Decodable, Equatable {
    var role: String?
    var text: String?
}

struct TrainToast: Decodable, Equatable {
    var id: Int?
    var text: String?
    var kind: String?
}

/// The own workout (build 13): a session he builds himself, a class or the gym with others.
struct TrainOwn: Decodable, Equatable {
    var meta: String?
    var name: String?
    var presets: [String]?
    var text: String?
    var exercises: [TrainSlot]?
    var logged: String?
    var of: String?
    var minutes: String?
    var effort: Int?
    var read: String?
    var notes: String?
    /// There is something to start over from.
    var clear: Bool?
}

/// One exercise in the picker: what `window.matchdayTrain.exercises()` lists.
struct TrainExercise: Decodable, Equatable {
    var name: String?
    var seen: String?
}
