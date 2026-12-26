import Foundation

enum Sex: String, Codable, CaseIterable, Identifiable {
    case male, female
    var id: String { rawValue }
}

enum WeightUnit: String, Codable, CaseIterable, Identifiable {
    case kg, lb
    var id: String { rawValue }
    static let lbPerKg = 2.2046226218
    func fromKg(_ kg: Double) -> Double { self == .kg ? kg : kg * Self.lbPerKg }
    func toKg(_ value: Double) -> Double { self == .kg ? value : value / Self.lbPerKg }
    /// 102.5 kg, 225 lb. Rounded so a weight typed in lb comes back as it was typed.
    func text(_ kg: Double, withUnit: Bool = true) -> String {
        let n = Fmt.number(fromKg(kg), decimals: 1)
        return withUnit ? "\(n) \(rawValue)" : n
    }
}

enum BodyGoal: String, Codable, CaseIterable, Identifiable {
    case cut, maintain, bulk
    var id: String { rawValue }
    var title: String {
        switch self {
        case .cut: return "Lose fat"
        case .maintain: return "Maintain"
        case .bulk: return "Build muscle"
        }
    }
}

enum AIProvider: String, Codable, CaseIterable, Identifiable {
    case gemini, claude
    var id: String { rawValue }
    var title: String { self == .gemini ? "Gemini (free tier)" : "Claude (paid, tiny cost)" }
}

struct Profile: Codable, Equatable {
    var name = ""
    var sex: Sex = .male
    var age = 20
    var heightCm = 178.0
    var bodyweightKg = 75.0
    var goal: BodyGoal = .maintain
    var unit: WeightUnit = .kg
    var currency = Locale.current.currency?.identifier ?? "USD"
    var calorieGoal = 2500
    var proteinGoal = 140
    var stepGoal = 8000
    var weeklyWorkouts = 4
    var incomeGoal = 0.0
    var provider: AIProvider = .gemini
    var onboarded = false

    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = Profile()
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? d.name
        sex = try c.decodeIfPresent(Sex.self, forKey: .sex) ?? d.sex
        age = try c.decodeIfPresent(Int.self, forKey: .age) ?? d.age
        heightCm = try c.decodeIfPresent(Double.self, forKey: .heightCm) ?? d.heightCm
        bodyweightKg = try c.decodeIfPresent(Double.self, forKey: .bodyweightKg) ?? d.bodyweightKg
        goal = try c.decodeIfPresent(BodyGoal.self, forKey: .goal) ?? d.goal
        unit = try c.decodeIfPresent(WeightUnit.self, forKey: .unit) ?? d.unit
        currency = try c.decodeIfPresent(String.self, forKey: .currency) ?? d.currency
        calorieGoal = try c.decodeIfPresent(Int.self, forKey: .calorieGoal) ?? d.calorieGoal
        proteinGoal = try c.decodeIfPresent(Int.self, forKey: .proteinGoal) ?? d.proteinGoal
        stepGoal = try c.decodeIfPresent(Int.self, forKey: .stepGoal) ?? d.stepGoal
        weeklyWorkouts = try c.decodeIfPresent(Int.self, forKey: .weeklyWorkouts) ?? d.weeklyWorkouts
        incomeGoal = try c.decodeIfPresent(Double.self, forKey: .incomeGoal) ?? d.incomeGoal
        provider = try c.decodeIfPresent(AIProvider.self, forKey: .provider) ?? d.provider
        onboarded = try c.decodeIfPresent(Bool.self, forKey: .onboarded) ?? d.onboarded
    }

    /// Mifflin-St Jeor with a moderate activity factor. A starting point that the person can edit.
    /// Under 18 it never suggests eating less than maintenance.
    var suggestedCalories: Int {
        let base = 10 * bodyweightKg + 6.25 * heightCm - 5 * Double(age) + (sex == .male ? 5 : -161)
        var kcal = base * 1.5
        switch goal {
        case .cut: if age >= 18 { kcal -= 350 }
        case .maintain: break
        case .bulk: kcal += 300
        }
        return max(Int((kcal / 50).rounded()) * 50, sex == .male ? 1700 : 1400)
    }
    var suggestedProtein: Int { Int((bodyweightKg * 1.8 / 5).rounded()) * 5 }
}

struct LiftSet: Codable, Identifiable, Equatable {
    var id = UUID()
    var weightKg = 0.0
    var reps = 0
    var done = false
}

struct WorkoutExercise: Codable, Identifiable, Equatable {
    var id = UUID()
    var exerciseID: String
    var sets: [LiftSet]
}

struct Workout: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var start: Date
    var end: Date?
    /// Kept with the workout, so an old rank does not move when bodyweight changes.
    var bodyweightKg: Double
    var exercises: [WorkoutExercise]

    var doneSets: Int { exercises.reduce(0) { $0 + $1.sets.filter(\.done).count } }
    var volumeKg: Double {
        exercises.flatMap(\.sets).filter(\.done).reduce(0) { $0 + $1.weightKg * Double($1.reps) }
    }
    var minutes: Int { max(1, Int((end ?? start).timeIntervalSince(start) / 60)) }
}

enum Meal: String, Codable, CaseIterable, Identifiable {
    case breakfast, lunch, dinner, snack
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    static func now(_ date: Date = Date()) -> Meal {
        switch Calendar.current.component(.hour, from: date) {
        case 4..<11: return .breakfast
        case 11..<16: return .lunch
        case 16..<22: return .dinner
        default: return .snack
        }
    }
}

struct FoodEntry: Codable, Identifiable, Equatable {
    var id = UUID()
    var date = Date()
    var meal: Meal = .snack
    var name = ""
    var portion = ""
    var kcal = 0.0
    var protein = 0.0
    var carbs = 0.0
    var fat = 0.0
}

enum MoneyKind: String, Codable, CaseIterable, Identifiable {
    case income, expense
    var id: String { rawValue }
    var title: String { self == .income ? "Income" : "Spending" }
    var categories: [String] {
        self == .income
            ? ["Job", "Side hustle", "Business", "Sales", "Content", "Gift", "Other"]
            : ["Food", "Gym", "Rent", "Transport", "Subscriptions", "Fun", "Other"]
    }
}

struct MoneyEntry: Codable, Identifiable, Equatable {
    var id = UUID()
    var date = Date()
    var kind: MoneyKind = .income
    var category = "Job"
    var note = ""
    var amount = 0.0
    var recurringID: UUID?
}

struct Recurring: Codable, Identifiable, Equatable {
    var id = UUID()
    var kind: MoneyKind = .income
    var category = "Job"
    var note = ""
    var amount = 0.0
    var day = 1
    /// The last month that it was added for, such as "2026-12".
    var lastMonth: String
}

struct Habit: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var icon = "checkmark"
    var days: Set<String> = []
}

struct WeighIn: Codable, Identifiable, Equatable {
    var id = UUID()
    var date = Date()
    var kg: Double
}

struct AppData: Codable, Equatable {
    var profile = Profile()
    var workouts: [Workout] = []
    var active: Workout?
    var foods: [FoodEntry] = []
    var money: [MoneyEntry] = []
    var recurring: [Recurring] = []
    var habits: [Habit] = [
        Habit(name: "Drink enough water", icon: "drop.fill"),
        Habit(name: "Sleep 8 hours", icon: "moon.fill"),
    ]
    var steps: [String: Int] = [:]
    var weighIns: [WeighIn] = []
    var lockedDays: Set<String> = []
    var customExercises: [Exercise] = []

    init() {}
    // Every field has a default, so a file from an older version of the app still opens.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = AppData()
        profile = try c.decodeIfPresent(Profile.self, forKey: .profile) ?? d.profile
        workouts = try c.decodeIfPresent([Workout].self, forKey: .workouts) ?? []
        active = try c.decodeIfPresent(Workout.self, forKey: .active)
        foods = try c.decodeIfPresent([FoodEntry].self, forKey: .foods) ?? []
        money = try c.decodeIfPresent([MoneyEntry].self, forKey: .money) ?? []
        recurring = try c.decodeIfPresent([Recurring].self, forKey: .recurring) ?? []
        habits = try c.decodeIfPresent([Habit].self, forKey: .habits) ?? d.habits
        steps = try c.decodeIfPresent([String: Int].self, forKey: .steps) ?? [:]
        weighIns = try c.decodeIfPresent([WeighIn].self, forKey: .weighIns) ?? []
        lockedDays = try c.decodeIfPresent(Set<String>.self, forKey: .lockedDays) ?? []
        customExercises = try c.decodeIfPresent([Exercise].self, forKey: .customExercises) ?? []
    }

    static func encoder() -> JSONEncoder {
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; return e
    }
    static func decoder() -> JSONDecoder {
        let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d
    }
}

enum Backup {
    struct NotABackup: Error {}
    /// Every field of AppData has a default, so any JSON object would open as an empty log. This asks for the real fields first.
    static func read(_ raw: Data) throws -> AppData {
        guard let o = try JSONSerialization.jsonObject(with: raw) as? [String: Any],
              o["profile"] is [String: Any], o["workouts"] is [Any], o["foods"] is [Any] else { throw NotABackup() }
        return try AppData.decoder().decode(AppData.self, from: raw)
    }
}

enum DayKey {
    static func day(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
    static func month(_ date: Date, calendar: Calendar = .current) -> String {
        String(day(date, calendar: calendar).prefix(7))
    }
}

enum Fmt {
    static func number(_ v: Double, decimals: Int = 0) -> String {
        v.formatted(.number.precision(.fractionLength(0...decimals)))
    }
    static func money(_ v: Double, _ code: String) -> String {
        let whole = v.rounded() == v
        return v.formatted(.currency(code: code).precision(.fractionLength(whole ? 0 : 2)))
    }
    /// "82,5" and "82.5" both read as 82.5.
    static func parse(_ s: String) -> Double? {
        Double(s.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces))
    }
}
