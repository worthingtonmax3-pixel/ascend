import XCTest

final class AscendTests: XCTestCase {
    private let cal = Calendar.current
    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12) -> Date { cal.date(from: DateComponents(year: y, month: m, day: d, hour: h))! }
    private func workout(_ id: String, _ kg: Double, _ reps: Int, _ when: Date, done: Bool = true, bw: Double = 80) -> Workout {
        Workout(name: "T", start: when, end: when, bodyweightKg: bw,
                exercises: [WorkoutExercise(exerciseID: id, sets: [LiftSet(weightKg: kg, reps: reps, done: done)])])
    }

    func testOneRepIsTheWeightItself() {
        XCTAssertEqual(RankEngine.oneRepMax(100, reps: 1), 100, accuracy: 0.0001)
        XCTAssertEqual(RankEngine.oneRepMax(100, reps: 5), 112.5, accuracy: 0.01)
        XCTAssertEqual(RankEngine.oneRepMax(100, reps: 12), RankEngine.oneRepMax(100, reps: 40))
        XCTAssertEqual(RankEngine.oneRepMax(100, reps: 0), 0)
    }

    func testTiersAndPoints() {
        XCTAssertEqual(Rank(score: 0).tier, .wood)
        for t in Tier.allCases { XCTAssertEqual(Rank(score: t.floor).tier, t); XCTAssertEqual(Rank(score: t.floor).lp, 0) }
        XCTAssertEqual(Rank(score: 0.5499).tier, .silver)
        XCTAssertEqual(Rank(score: 0.5499).lp, 99)
        XCTAssertEqual(Rank(score: 5).tier, .olympian)
        XCTAssertEqual(Rank(score: 5).lp, 100)
    }

    func testPRsFollowTheLog() {
        var d = AppData()
        d.workouts = [workout("bench", 100, 1, date(2026, 1, 1)), workout("bench", 110, 1, date(2026, 2, 1)), workout("bench", 105, 1, date(2026, 3, 1)),
                      workout("bench", 200, 1, date(2026, 4, 1), done: false)]
        var s = Stats(d)
        XCTAssertEqual(s.bests["bench"]?.e1rm, 110)
        XCTAssertEqual(s.prs.count, 1)
        XCTAssertEqual(s.prs.first?.previous, 100)
        d.workouts.remove(at: 1)
        s = Stats(d)
        XCTAssertEqual(s.bests["bench"]?.e1rm, 105)
    }

    func testBodyweightIsKeptWithTheWorkout() {
        var d = AppData()
        d.workouts = [workout("bench", 100, 1, date(2026, 1, 1), bw: 70)]
        let before = Stats(d).overall
        d.profile.bodyweightKg = 100
        XCTAssertEqual(Stats(d).overall, before)
    }

    func testPullUpCountsBodyweightAndSkippedGroupsCost() {
        var d = AppData()
        d.workouts = [workout("pull-up", 0, 1, date(2026, 1, 1))]
        let s = Stats(d)
        XCTAssertEqual(s.bests["pull-up"]!.e1rm, 80, accuracy: 0.001)
        XCTAssertLessThan(s.overall.score, s.bests["pull-up"]!.score)
    }

    func testTargetWeightReachesTheTier() {
        let bench = Catalog.all.first { $0.id == "bench" }!
        for t in Tier.allCases.dropFirst() {
            let kg = RankEngine.weight(for: t, bench, reps: 5, bodyweight: 90, sex: .male)!
            let m = RankEngine.measure(bench, LiftSet(weightKg: kg, reps: 5, done: true), bodyweight: 90)
            XCTAssertEqual(Rank(score: RankEngine.score(bench, measure: m, bodyweight: 90, sex: .male)).tier, t)
        }
    }

    func testEveryMuscleHasARankedLiftAndAShape() {
        XCTAssertEqual(Set(Catalog.all.map(\.id)).count, Catalog.all.count)
        for m in Muscle.allCases {
            XCTAssertTrue(Catalog.all.contains { $0.ranked && $0.primary.contains(m) }, m.name)
            XCTAssertTrue((BodyShapes.front + BodyShapes.back).contains { $0.0 == m }, m.name)
        }
        for t in Catalog.templates { for id in t.exercises { XCTAssertNotNil(Catalog.lookup(custom: [])[id], id) } }
    }

    func testStreakKeepsTodayOpen() {
        let now = date(2026, 3, 10)
        XCTAssertEqual(Daily.streak(["2026-03-09", "2026-03-08"], today: now), 2)
        XCTAssertEqual(Daily.streak(["2026-03-10", "2026-03-09"], today: now), 2)
        XCTAssertEqual(Daily.streak(["2026-03-08"], today: now), 0)
        XCTAssertEqual(Daily.streak([], today: now), 0)
    }

    func testCaloriesNeedToBeNearTheGoal() {
        var d = AppData()
        d.profile.calorieGoal = 2000
        d.foods = [FoodEntry(date: date(2026, 3, 10), name: "A", kcal: 1950)]
        XCTAssertTrue(Daily.quests(d, on: "2026-03-10").first { $0.id == "kcal" }!.done)
        d.foods[0].kcal = 3000
        XCTAssertFalse(Daily.quests(d, on: "2026-03-10").first { $0.id == "kcal" }!.done)
    }

    func testRecurringFillsMissedMonthsOnce() {
        var d = AppData()
        d.recurring = [Recurring(amount: 100, day: 31, lastMonth: "2026-01")]
        Money.applyRecurring(&d, now: date(2026, 4, 15))
        XCTAssertEqual(d.money.map { DayKey.day($0.date) }, ["2026-02-28", "2026-03-31"])
        Money.applyRecurring(&d, now: date(2026, 4, 15))
        XCTAssertEqual(d.money.count, 2)
        Money.applyRecurring(&d, now: date(2026, 4, 30))
        XCTAssertEqual(d.money.count, 3)
    }

    func testDataSurvivesSavingAndOldFilesOpen() throws {
        var d = AppData()
        d.workouts = [workout("squat", 140, 3, date(2026, 1, 1))]
        d.money = [MoneyEntry(date: date(2026, 1, 1), amount: 12.5)]
        let raw = try AppData.encoder().encode(d)
        XCTAssertEqual(try AppData.decoder().decode(AppData.self, from: raw), d)
        XCTAssertEqual(try Backup.read(raw), d)
        XCTAssertEqual(try AppData.decoder().decode(AppData.self, from: Data(#"{"profile":{"name":"A"}}"#.utf8)).profile.name, "A")
        XCTAssertThrowsError(try Backup.read(Data("{}".utf8)))
    }

    func testANewDayStartsAtZero() {
        var s = Snapshot()
        s.day = "2026-03-31"; s.month = "2026-03"; s.steps = 9000; s.income = 500
        XCTAssertEqual(s.fresh(at: date(2026, 3, 31)).steps, 9000)
        let next = s.fresh(at: date(2026, 4, 1))
        XCTAssertEqual(next.steps, 0)
        XCTAssertEqual(next.income, 0)
    }

    func testUnits() {
        XCTAssertEqual(WeightUnit.lb.text(WeightUnit.lb.toKg(315)), "315 lb")
        XCTAssertEqual(Fmt.parse("82,5"), 82.5)
        XCTAssertNil(Fmt.parse(""))
    }

    func testYoungPeopleAreNotToldToCut() {
        var p = Profile()
        p.age = 16; p.goal = .cut
        let cut = p.suggestedCalories
        p.goal = .maintain
        XCTAssertEqual(cut, p.suggestedCalories)
    }

    // The replies have the shape that each service documents.
    private let food = #"{\"items\":[{\"name\":\"Rice\",\"portion\":\"200 g\",\"kcal\":260,\"protein_g\":5,\"carbs_g\":56,\"fat_g\":0.6}],\"confidence\":\"medium\",\"note\":\"Portion size\"}"#

    func testReadsGemini() throws {
        let raw = #"{"status":"completed","steps":[{"type":"thought","signature":"x"},{"type":"model_output","content":[{"type":"text","text":""# + food + #""}]}]}"#
        XCTAssertEqual(try FoodAI.read(.gemini, status: 200, data: Data(raw.utf8)).items.first?.kcal, 260)
    }
    func testReadsClaude() throws {
        let raw = #"{"content":[{"type":"thinking","thinking":""},{"type":"text","text":""# + food + #""}],"stop_reason":"end_turn"}"#
        XCTAssertEqual(try FoodAI.read(.claude, status: 200, data: Data(raw.utf8)).items.first?.name, "Rice")
    }
    func testFoodErrors() {
        func code(_ s: Int, _ body: String = "{}") -> FoodAIError? {
            do { _ = try FoodAI.read(.gemini, status: s, data: Data(body.utf8)); return nil } catch { return error as? FoodAIError }
        }
        XCTAssertEqual(code(401), .badKey)
        XCTAssertEqual(code(400, "API key not valid"), .badKey)
        XCTAssertEqual(code(429), .busy)
        XCTAssertEqual(code(500), .server(500))
        XCTAssertEqual(code(200), .unreadable)
    }
    func testRequestsKeepTheKeyOutOfTheAddress() throws {
        for p in AIProvider.allCases {
            let r = try FoodAI.request(p, key: "KEY123", text: "2 eggs", jpeg: Data([1, 2, 3]))
            XCTAssertFalse(r.url!.absoluteString.contains("KEY123"))
            XCTAssertTrue(r.allHTTPHeaderFields!.values.contains("KEY123"))
            XCTAssertTrue(String(decoding: r.httpBody!, as: UTF8.self).contains("AQID"))
        }
    }
}
