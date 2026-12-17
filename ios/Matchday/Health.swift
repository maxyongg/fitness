import HealthKit

/// Health, read for the page through the bridge (Bridge.swift).
///
/// Thin on purpose: it hands over Apple's own records and readings as they are, and the page
/// does the rest (index.html, "the watch, read in the app"), so changing what is done with
/// them needs no new build. Workouts come in the shape the Health export writes them, so the
/// page's healthWorkout() reads both the same way.
@MainActor
final class Health {
    static var available: Bool { HKHealthStore.isHealthDataAvailable() }

    private let store = HKHealthStore()
    private var asked = false
    /// false for Sync (build 19): it reads in the background, where no permission sheet
    /// can show, and only once the page has asked.
    private let asking: Bool

    init(asking: Bool = true) { self.asking = asking }

    /// Everything the page reads. iOS shows the permission sheet the first time only.
    private static let reads: Set<HKObjectType> = [
        HKObjectType.workoutType(),
        HKQuantityType(.heartRate),
        HKQuantityType(.restingHeartRate),
        HKQuantityType(.heartRateVariabilitySDNN),
        HKQuantityType(.activeEnergyBurned),
        HKQuantityType(.distanceWalkingRunning),
        HKQuantityType(.distanceCycling),
        HKQuantityType(.distanceSwimming),
        HKCategoryType(.sleepAnalysis),
    ]

    /// Units the page may ask for. HKUnit(from:) raises on a string it can't read, and a
    /// reading in the wrong kind of unit raises too, so only these, and only when they fit.
    private static let units: Set<String> = ["count/min", "ms", "kcal", "km", "count"]

    private static let bpm = HKUnit.count().unitDivided(by: .minute())

    /// "2026-10-30 20:05:12 +0800", as export.xml writes dates (the page's hkTime reads it).
    private static let stamp: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        f.dateFormat = "yyyy-MM-dd HH:mm:ss Z"
        return f
    }()

    private func ask() async throws {
        guard Health.available else { throw Problem("Health isn't available on this phone.") }
        if asked || !asking { return }
        try await store.requestAuthorization(toShare: [], read: Health.reads)
        asked = true
    }

    /// Workouts that start in [from, to], oldest first, each as {a, stats}: a holds the
    /// <Workout> attributes and stats the <WorkoutStatistics> the Health export would write.
    func workouts(from: Date, to: Date) async throws -> [[String: Any]] {
        try await ask()
        let found = try await HKSampleQueryDescriptor(
            predicates: [.workout(HKQuery.predicateForSamples(withStart: from, end: to, options: .strictStartDate))],
            sortDescriptors: [SortDescriptor(\.startDate)]
        ).result(for: store)
        return found.map { Health.record($0) }
    }

    /// One workout as {a, stats}. Sync sends the same shape from the background (build 19).
    static func record(_ w: HKWorkout) -> [String: Any] {
        var a: [String: Any] = [
            "workoutActivityType": "HKWorkoutActivityType" + Health.name(w.workoutActivityType),
            "startDate": Health.stamp.string(from: w.startDate),
            "endDate": Health.stamp.string(from: w.endDate),
            "duration": w.duration / 60,
            "durationUnit": "min",
            "sourceName": w.sourceRevision.source.name,
        ]
        if let model = w.device?.model { a["device"] = "model:" + model }

        var stats: [String: Any] = [:]
        if let s = w.statistics(for: HKQuantityType(.heartRate)) {
            var hr: [String: Any] = ["unit": "count/min"]
            if let q = s.averageQuantity() { hr["average"] = q.doubleValue(for: Health.bpm) }
            if let q = s.minimumQuantity() { hr["minimum"] = q.doubleValue(for: Health.bpm) }
            if let q = s.maximumQuantity() { hr["maximum"] = q.doubleValue(for: Health.bpm) }
            stats[HKQuantityTypeIdentifier.heartRate.rawValue] = hr
        }
        if let q = w.statistics(for: HKQuantityType(.activeEnergyBurned))?.sumQuantity() {
            stats[HKQuantityTypeIdentifier.activeEnergyBurned.rawValue] =
                ["sum": q.doubleValue(for: .kilocalorie()), "unit": "kcal"] as [String: Any]
        }
        for id in [HKQuantityTypeIdentifier.distanceWalkingRunning, .distanceCycling, .distanceSwimming] {
            if let q = w.statistics(for: HKQuantityType(id))?.sumQuantity() {
                stats[id.rawValue] = ["sum": q.doubleValue(for: .meterUnit(with: .kilo)), "unit": "km"] as [String: Any]
            }
        }
        return ["a": a, "stats": stats]
    }

    /// Every reading of a quantity type (an HKQuantityTypeIdentifier) in [from, to] as
    /// [epoch ms, value], oldest first. Series samples are opened up: the watch stores a
    /// workout's heart rate that way. watch: only readings the watch took.
    func readings(type: String, unit: String, from: Date, to: Date, watch: Bool) async throws -> [[Double]] {
        try await ask()
        guard let kind = HKObjectType.quantityType(forIdentifier: HKQuantityTypeIdentifier(rawValue: type)) else {
            throw Problem("Health has no \(type).")
        }
        guard Health.units.contains(unit) else { throw Problem("The app can't read \(unit).") }
        let u = HKUnit(from: unit)
        guard kind.is(compatibleWith: u) else { throw Problem("\(type) isn't measured in \(unit).") }

        var parts = [HKQuery.predicateForSamples(withStart: from, end: to)]
        if watch {
            parts.append(HKQuery.predicateForObjects(withDeviceProperty: HKDevicePropertyKeyModel, allowedValues: ["Watch"]))
        }
        let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: parts)
        let box = Rows(), store = self.store
        let rows: [[Double]] = try await withCheckedThrowingContinuation { done in
            let query = HKQuantitySeriesSampleQuery(quantityType: kind, predicate: predicate) { _, quantity, interval, _, finished, error in
                if box.over { return }
                if let error {
                    box.over = true
                    // No readings of that type at all comes back as an error: it is just none.
                    if (error as? HKError)?.code == .errorNoData { done.resume(returning: []) }
                    else { done.resume(throwing: error) }
                    return
                }
                if let quantity, let interval {
                    box.rows.append([interval.start.timeIntervalSince1970 * 1000, quantity.doubleValue(for: u)])
                }
                if finished {
                    box.over = true
                    done.resume(returning: box.rows)
                }
            }
            store.execute(query)
        }
        return rows.sorted { $0[0] < $1[0] }
    }

    /// Category samples (an HKCategoryTypeIdentifier: sleep) in [from, to] as
    /// [start ms, end ms, value], oldest first. Sleep values are Apple's: 0 in bed,
    /// 1 asleep, 2 awake, 3 core, 4 deep, 5 REM (watch.py's SLEEP_CODES).
    func samples(type: String, from: Date, to: Date) async throws -> [[Double]] {
        try await ask()
        guard let kind = HKObjectType.categoryType(forIdentifier: HKCategoryTypeIdentifier(rawValue: type)) else {
            throw Problem("Health has no \(type).")
        }
        let found = try await HKSampleQueryDescriptor(
            predicates: [.categorySample(type: kind, predicate: HKQuery.predicateForSamples(withStart: from, end: to))],
            sortDescriptors: [SortDescriptor(\.startDate)]
        ).result(for: store)
        return found.map {
            [$0.startDate.timeIntervalSince1970 * 1000, $0.endDate.timeIntervalSince1970 * 1000, Double($0.value)]
        }
    }

    /// The name export.xml gives the type, after "HKWorkoutActivityType". The page reads
    /// Soccer as football and the two strength types as lifting; the rest are "other".
    private static func name(_ t: HKWorkoutActivityType) -> String {
        switch t {
        case .soccer: return "Soccer"
        case .traditionalStrengthTraining: return "TraditionalStrengthTraining"
        case .functionalStrengthTraining: return "FunctionalStrengthTraining"
        case .coreTraining: return "CoreTraining"
        case .highIntensityIntervalTraining: return "HighIntensityIntervalTraining"
        case .crossTraining: return "CrossTraining"
        case .mixedCardio: return "MixedCardio"
        case .flexibility: return "Flexibility"
        case .cooldown: return "Cooldown"
        case .yoga: return "Yoga"
        case .walking: return "Walking"
        case .running: return "Running"
        case .hiking: return "Hiking"
        case .cycling: return "Cycling"
        case .swimming: return "Swimming"
        case .rowing: return "Rowing"
        case .elliptical: return "Elliptical"
        case .stairClimbing: return "StairClimbing"
        case .badminton: return "Badminton"
        case .basketball: return "Basketball"
        case .tennis: return "Tennis"
        default: return "Other"
        }
    }
}

/// A query's readings as they arrive. HealthKit calls the handler on its own queue, one
/// call at a time, and the continuation hands the rows over once it says it is finished.
private final class Rows: @unchecked Sendable {
    var rows: [[Double]] = []
    var over = false
}

struct Problem: LocalizedError {
    let errorDescription: String?
    init(_ text: String) { errorDescription = text }
}
