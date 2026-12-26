#if DEBUG
import Foundation

/// Example data for the test pictures. It is not part of the app that goes on the phone.
enum Demo {
    static func data() -> AppData {
        var d = AppData()
        let cal = Calendar.current
        func ago(_ days: Int, _ hour: Int = 17) -> Date {
            cal.date(bySettingHour: hour, minute: 0, second: 0, of: cal.date(byAdding: .day, value: -days, to: Date())!)!
        }
        d.profile.name = "Alex"
        d.profile.onboarded = true
        d.profile.bodyweightKg = 78
        d.profile.currency = "USD"
        d.profile.incomeGoal = 2500
        func ex(_ id: String, _ kg: Double, _ reps: Int) -> WorkoutExercise {
            WorkoutExercise(exerciseID: id, sets: [
                LiftSet(weightKg: kg * 0.9, reps: reps + 2, done: true), LiftSet(weightKg: kg, reps: reps, done: true), LiftSet(weightKg: kg, reps: max(reps - 1, 1), done: true),
            ])
        }
        for (i, back) in [44, 37, 30, 23, 16, 9, 2].enumerated() {
            let g = Double(i) * 2.5
            d.workouts.append(Workout(name: "Push", start: ago(back), end: ago(back).addingTimeInterval(3900), bodyweightKg: 78,
                                      exercises: [ex("bench", 82.5 + g, 5), ex("ohp", 47.5 + g / 2, 5), ex("lateral-raise", 10 + g / 5, 10), ex("pushdown", 30 + g / 2, 10)]))
            d.workouts.append(Workout(name: "Pull", start: ago(back - 1), end: ago(back - 1).addingTimeInterval(3600), bodyweightKg: 78,
                                      exercises: [ex("row", 65 + g, 6), ex("pull-up", g / 2, 6), ex("barbell-curl", 32.5 + g / 4, 8), ex("face-pull", 25 + g / 3, 12)]))
            d.workouts.append(Workout(name: "Legs", start: ago(back + 1), end: ago(back + 1).addingTimeInterval(4300), bodyweightKg: 78,
                                      exercises: [ex("squat", 110 + g * 1.5, 5), ex("rdl", 90 + g, 8), ex("calf-raise", 70 + g, 12), ex("leg-raise", 0, 9 + i / 2)]))
        }
        func food(_ n: String, _ m: Meal, _ h: Int, _ k: Double, _ p: Double, _ c: Double, _ f: Double, _ q: String) {
            let when = min(ago(0, h), Date())
            d.foods.append(FoodEntry(date: when, meal: m, name: n, portion: q, kcal: k, protein: p, carbs: c, fat: f))
        }
        food("Oats with whey and banana", .breakfast, 8, 455, 33, 67, 7, "1 bowl")
        food("Chicken rice bowl", .lunch, 13, 720, 56, 78, 18, "1 bowl")
        food("Greek yogurt, 0%", .snack, 16, 118, 20, 7, 1, "200 g")
        for i in 0..<30 { d.steps[DayKey.day(ago(i))] = [6240, 9120, 11030, 7480, 8850, 10210, 5320][i % 7] }
        for i in 1..<60 where ![7, 15, 16, 28, 40, 41, 50].contains(i) { d.lockedDays.insert(DayKey.day(ago(i))) }
        d.habits[0].days = [DayKey.day(Date())]
        for m in 0..<6 {
            let when = min(cal.date(byAdding: .month, value: -m, to: Date())!, Date())
            d.money.append(MoneyEntry(date: when, kind: .income, category: "Job", note: "Paycheck", amount: 1400))
            d.money.append(MoneyEntry(date: when, kind: .income, category: "Side hustle", note: "Commissions", amount: [450, 380, 300, 340, 180, 90][m]))
            d.money.append(MoneyEntry(date: when, kind: .expense, category: "Gym", note: "Membership", amount: 35))
            d.money.append(MoneyEntry(date: when, kind: .expense, category: "Food", note: "Groceries", amount: 260))
        }
        for i in 0..<8 { d.weighIns.append(WeighIn(date: ago(i * 7), kg: 78 - Double(i) * 0.3)) }
        return d
    }
}
#endif
