import Foundation

/// The page's Train screen as data: what `window.matchdayTrain.state()` returns
/// (index.html, "the app's own Train screen"). Every field is optional, so a page that
/// adds, drops or renames one still reads; what is missing just isn't drawn.
struct TrainState: Decodable, Equatable {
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
    var exercises: [TrainSlot]?
    var notes: String?
    var extra: String?
}

struct TrainShort: Decodable, Equatable {
    var on: Bool?
    var label: String?
}

/// One slot. `today` is the slot's `do` line in rx.json.
struct TrainSlot: Decodable, Equatable {
    var i: Int?
    var anchor: Bool?
    var kick: String?
    var name: String?
    var swapped: String?
    var target: String?
    var scheme: String?
    var total: String?
    var today: String?
    var last: String?
    var why: String?
    var call: String?
    var review: TrainReview?
    var hidden: Bool?
    var done: Bool?
    var bw: Bool?
    var weight: String?
    var reps: [String]?
    var hint: String?
    /// The slot's own choices: its exercise (an anchor has only that), its alternatives, and
    /// today's swap. `free`: today's swap is none of them (build 13).
    var options: [TrainOption]?
    var free: Bool?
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
    var exercises: [TrainOwnExercise]?
    var logged: String?
    var of: String?
    var minutes: String?
    var effort: Int?
    var read: String?
    var notes: String?
    /// There is something to start over from.
    var clear: Bool?
}

struct TrainOwnExercise: Decodable, Equatable {
    var i: Int?
    var name: String?
    var last: String?
    var weight: String?
    var reps: [String]?
    var done: Bool?
}

/// One exercise in the picker: what `window.matchdayTrain.exercises()` lists.
struct TrainExercise: Decodable, Equatable {
    var name: String?
    var seen: String?
}
