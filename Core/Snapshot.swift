import Foundation

enum AppID {
    static let bundle = "app.ascendranked.ios"
    static let baseGroup = "group.app.ascendranked.ios"
    /// AltStore renames the group when it signs the app, and writes the new name into Info.plist.
    static var group: String {
        let groups = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] ?? []
        return groups.first { $0.hasPrefix(baseGroup) } ?? baseGroup
    }
    static var sharedFolder: URL? { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) }
}

/// The little that the widgets need. The full log never leaves the app's own folder.
struct Snapshot: Codable, Equatable {
    struct Lift: Codable, Equatable { var name: String; var value: String; var tier: Int }
    var updated = Date()
    var day = ""
    var month = ""
    var score = 0.0
    var muscles: [String: Int] = [:]
    var lifts: [Lift] = []
    var steps = 0
    var stepGoal = 8000
    var kcal = 0.0
    var kcalGoal = 2500
    var protein = 0.0
    var proteinGoal = 140
    var questsDone = 0
    var questsTotal = 5
    var streak = 0
    var week = 0
    var weekGoal = 4
    var income = 0.0
    var spent = 0.0
    var incomeGoal = 0.0
    var currency = "USD"

    var rank: Rank { Rank(score: score) }

    init() {}
    init(_ data: AppData, stats: Stats, now: Date = Date()) {
        let p = data.profile
        let q = Daily.quests(data, on: DayKey.day(now))
        let f = Daily.food(data, on: DayKey.day(now))
        let book = Catalog.lookup(custom: data.customExercises)
        updated = now
        day = DayKey.day(now)
        month = DayKey.month(now)
        score = stats.overall.score
        muscles = Dictionary(uniqueKeysWithValues: stats.muscles.map { ($0.key.rawValue, Rank(score: $0.value).tier.rawValue) })
        lifts = stats.bests.values.filter { $0.score > 0 }.sorted { $0.score > $1.score }.prefix(3).compactMap { b in
            guard let ex = book[b.exerciseID] else { return nil }
            return Lift(name: ex.name, value: LiftText.best(b, ex, p.unit), tier: b.rank.tier.rawValue)
        }
        steps = data.steps[day] ?? 0
        stepGoal = p.stepGoal
        kcal = f.kcal; kcalGoal = p.calorieGoal
        protein = f.protein; proteinGoal = p.proteinGoal
        questsDone = q.filter(\.done).count; questsTotal = q.count
        streak = Daily.streak(data.lockedDays, today: now)
        week = Daily.workoutsThisWeek(data, now: now); weekGoal = p.weeklyWorkouts
        income = Money.total(data, .income, month: month)
        spent = Money.total(data, .expense, month: month)
        incomeGoal = p.incomeGoal; currency = p.currency
    }

    /// Yesterday's numbers are not today's: a new day starts at 0, a new month too.
    func fresh(at now: Date) -> Snapshot {
        var s = self
        if DayKey.day(now) != day { s.steps = 0; s.kcal = 0; s.protein = 0; s.questsDone = 0 }
        if DayKey.month(now) != month { s.income = 0; s.spent = 0 }
        return s
    }

    static var fileURL: URL? { AppID.sharedFolder?.appendingPathComponent("snapshot.json") }
    static func load() -> Snapshot? {
        guard let u = fileURL, let d = try? Data(contentsOf: u) else { return nil }
        return try? AppData.decoder().decode(Snapshot.self, from: d)
    }
    @discardableResult func save() -> Bool {
        guard let u = Self.fileURL, let d = try? AppData.encoder().encode(self) else { return false }
        return (try? d.write(to: u, options: .atomic)) != nil
    }
}

enum LiftText {
    static func best(_ b: LiftBest, _ ex: Exercise, _ unit: WeightUnit) -> String {
        switch ex.load {
        case .reps: return "\(b.reps) reps"
        case .bodyweight: return b.weightKg > 0 ? "+\(unit.text(b.weightKg)) x \(b.reps)" : "\(b.reps) reps"
        default: return "\(unit.text(b.weightKg)) x \(b.reps)"
        }
    }
}
