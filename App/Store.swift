import SwiftUI
import WidgetKit

@MainActor
final class Store: ObservableObject {
    @Published var data: AppData { didSet { if data != oldValue { changed() } } }
    @Published private(set) var stats: Stats
    /// Set when the saved file could not be read. The file is kept beside the new one.
    @Published var loadProblem: String?
    private(set) var widgetSaved: Date?
    let demo: Bool
    private var pending: Task<Void, Never>?

    var profile: Profile { data.profile }
    var unit: WeightUnit { data.profile.unit }
    var today: String { DayKey.day(Date()) }

    private static let folder = URL.applicationSupportDirectory
    private static let file = folder.appendingPathComponent("ascend.json")

    init() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-demo") {
            let d = Demo.data()
            demo = true; data = d; stats = Stats(d)
            return
        }
        #endif
        demo = false
        var d = AppData()
        var problem: String?
        if FileManager.default.fileExists(atPath: Self.file.path) {
            do { d = try AppData.decoder().decode(AppData.self, from: Data(contentsOf: Self.file)) }
            catch {
                let kept = Self.folder.appendingPathComponent("ascend-unreadable-\(Int(Date().timeIntervalSince1970)).json")
                try? FileManager.default.copyItem(at: Self.file, to: kept)
                problem = "Your saved data could not be opened. A copy was kept on this iPhone."
            }
        }
        data = d
        stats = Stats(d)
        loadProblem = problem
    }

    private func changed() {
        pending?.cancel()
        pending = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            self?.flush()
        }
    }

    /// Works out ranks, marks the day, saves, and tells the widgets.
    func flush() {
        pending?.cancel()
        pending = nil
        let locked = Daily.lockedIn(Daily.quests(data, on: today))
        if locked != data.lockedDays.contains(today) {
            if locked { data.lockedDays.insert(today) } else { data.lockedDays.remove(today) }
            pending?.cancel()
        }
        let new = Stats(data)
        if new != stats { stats = new }
        guard !demo else { return }
        do {
            try FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
            try AppData.encoder().encode(data).write(to: Self.file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } catch { loadProblem = "Saving failed. Check that your iPhone has free space." }
        if Snapshot(data, stats: stats).save() { widgetSaved = Date() }
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: Workouts

    func exercise(_ id: String) -> Exercise? { Catalog.lookup(custom: data.customExercises)[id] }

    func lastSets(_ id: String) -> [LiftSet] {
        for w in data.workouts.sorted(by: { $0.start > $1.start }) {
            if let e = w.exercises.first(where: { $0.exerciseID == id }) {
                let s = e.sets.filter(\.done)
                if !s.isEmpty { return s }
            }
        }
        return []
    }

    func newEntry(_ id: String) -> WorkoutExercise {
        let old = lastSets(id)
        let sets = old.isEmpty ? [LiftSet(), LiftSet(), LiftSet()] : old.map { LiftSet(weightKg: $0.weightKg, reps: $0.reps) }
        return WorkoutExercise(exerciseID: id, sets: sets)
    }

    func start(_ name: String, _ ids: [String]) {
        guard data.active == nil else { return }
        data.active = Workout(name: name, start: Date(), bodyweightKg: profile.bodyweightKg, exercises: ids.map(newEntry))
    }

    struct Finish: Identifiable {
        var id = UUID()
        var workout: Workout
        var prs: [PREvent]
        var firsts: [LiftBest]
        var before: Rank
        var after: Rank
    }

    /// Saves the open workout. Sets that were not ticked are left out.
    func finish() -> Finish? {
        guard var w = data.active else { return nil }
        w.end = Date()
        w.exercises = w.exercises.compactMap {
            var e = $0
            e.sets = e.sets.filter { $0.done && $0.reps > 0 }
            return e.sets.isEmpty ? nil : e
        }
        data.active = nil
        guard !w.exercises.isEmpty else { flush(); return nil }
        let old = stats
        data.workouts.append(w)
        flush()
        let prs = stats.prs.filter { $0.best.date == w.start }
        let firsts = stats.bests.values.filter { old.bests[$0.exerciseID] == nil }
        return Finish(workout: w, prs: prs, firsts: Array(firsts), before: old.overall, after: stats.overall)
    }

    // MARK: Body

    func logWeight(_ kg: Double) {
        guard kg > 20, kg < 400 else { return }
        data.weighIns.removeAll { DayKey.day($0.date) == today }
        data.weighIns.append(WeighIn(kg: kg))
        data.profile.bodyweightKg = kg
    }

    func toggle(_ habit: UUID) {
        guard let i = data.habits.firstIndex(where: { $0.id == habit }) else { return }
        if data.habits[i].days.contains(today) { data.habits[i].days.remove(today) } else { data.habits[i].days.insert(today) }
    }

    func applyRecurring() {
        var d = data
        Money.applyRecurring(&d)
        if d != data { data = d }
    }

    // MARK: Backup

    func exportFile() -> URL? {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("Ascend backup \(today).json")
        guard let d = try? AppData.encoder().encode(data) else { return nil }
        return (try? d.write(to: u, options: .atomic)) == nil ? nil : u
    }

    func importFile(_ url: URL) throws {
        let ok = url.startAccessingSecurityScopedResource()
        defer { if ok { url.stopAccessingSecurityScopedResource() } }
        let new = try Backup.read(Data(contentsOf: url))
        // The log from before the restore stays on the phone, in case it was the wrong file.
        try? AppData.encoder().encode(data).write(to: Self.folder.appendingPathComponent("ascend-before-restore.json"), options: .atomic)
        data = new
        flush()
    }
}
