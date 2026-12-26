import Foundation

struct Quest: Identifiable, Equatable {
    var id: String
    var name: String
    var icon: String
    var detail: String
    var progress: Double
    var habitID: UUID?
    var done: Bool { progress >= 1 }
}

struct DayFood: Equatable { var kcal = 0.0, protein = 0.0, carbs = 0.0, fat = 0.0 }

enum Daily {
    static func food(_ data: AppData, on day: String) -> DayFood {
        data.foods.reduce(into: DayFood()) { t, f in
            guard DayKey.day(f.date) == day else { return }
            t.kcal += f.kcal; t.protein += f.protein; t.carbs += f.carbs; t.fat += f.fat
        }
    }

    static func quests(_ data: AppData, on day: String) -> [Quest] {
        let p = data.profile
        let f = food(data, on: day)
        let steps = data.steps[day] ?? 0
        let goal = Double(max(p.calorieGoal, 1))
        // Calories are done inside 10 percent of the goal, over or under.
        let kcalDone = f.kcal >= goal * 0.9 && f.kcal <= goal * 1.1
        var out = [
            Quest(id: "steps", name: "Walk \(Fmt.number(Double(p.stepGoal))) steps", icon: "figure.walk",
                  detail: "\(Fmt.number(Double(steps))) so far", progress: Double(steps) / Double(max(p.stepGoal, 1))),
            Quest(id: "protein", name: "Eat \(p.proteinGoal) g of protein", icon: "fork.knife",
                  detail: "\(Fmt.number(f.protein)) g so far", progress: f.protein / Double(max(p.proteinGoal, 1))),
            Quest(id: "kcal", name: "Hit your calories", icon: "flame.fill",
                  detail: "\(Fmt.number(f.kcal)) of \(Fmt.number(goal))",
                  progress: kcalDone ? 1 : min(f.kcal / goal, 0.99)),
        ]
        out += data.habits.map {
            Quest(id: $0.id.uuidString, name: $0.name, icon: $0.icon, detail: "",
                  progress: $0.days.contains(day) ? 1 : 0, habitID: $0.id)
        }
        return out
    }

    /// A day is locked in when at least 60 percent of its goals are done.
    static func lockedIn(_ quests: [Quest]) -> Bool {
        !quests.isEmpty && Double(quests.filter(\.done).count) >= Double(quests.count) * 0.6 - 1e-9
    }

    /// Today still counts as open, so a streak only breaks once a whole day was missed.
    static func streak(_ locked: Set<String>, today: Date = Date(), calendar: Calendar = .current) -> Int {
        var n = 0
        var d = today
        if !locked.contains(DayKey.day(d, calendar: calendar)) { d = calendar.date(byAdding: .day, value: -1, to: d)! }
        while locked.contains(DayKey.day(d, calendar: calendar)) {
            n += 1
            d = calendar.date(byAdding: .day, value: -1, to: d)!
        }
        return n
    }

    static func workoutsThisWeek(_ data: AppData, now: Date = Date(), calendar: Calendar = .current) -> Int {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: now) else { return 0 }
        return Set(data.workouts.filter { week.contains($0.start) }.map { DayKey.day($0.start, calendar: calendar) }).count
    }
}

enum Money {
    static func total(_ data: AppData, _ kind: MoneyKind, month: String) -> Double {
        data.money.reduce(0) { $1.kind == kind && DayKey.month($1.date) == month ? $0 + $1.amount : $0 }
    }

    /// Adds each repeating item once per month, on its day, also for months in which the app stayed closed.
    static func applyRecurring(_ data: inout AppData, now: Date = Date(), calendar: Calendar = .current) {
        for i in data.recurring.indices {
            for _ in 0..<120 {
                let r = data.recurring[i]
                guard let next = nextMonth(r.lastMonth, calendar: calendar) else { break }
                let days = calendar.range(of: .day, in: .month, for: next)?.count ?? 28
                guard let due = calendar.date(byAdding: .day, value: min(r.day, days) - 1, to: next), due <= now else { break }
                data.money.append(MoneyEntry(date: due, kind: r.kind, category: r.category, note: r.note, amount: r.amount, recurringID: r.id))
                data.recurring[i].lastMonth = DayKey.month(due, calendar: calendar)
            }
        }
    }

    private static func nextMonth(_ key: String, calendar: Calendar) -> Date? {
        let p = key.split(separator: "-").compactMap { Int($0) }
        guard p.count == 2, let first = calendar.date(from: DateComponents(year: p[0], month: p[1], day: 1)) else { return nil }
        return calendar.date(byAdding: .month, value: 1, to: first)
    }
}
