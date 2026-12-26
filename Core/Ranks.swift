import Foundation

enum Tier: Int, Codable, CaseIterable, Identifiable, Comparable {
    case wood, bronze, silver, gold, platinum, diamond, champion, titan, olympian
    var id: Int { rawValue }
    var name: String { String(describing: self).capitalized }
    /// The score where the tier starts. 1.0 is a very strong natural lifter.
    var floor: Double { [0, 0.30, 0.42, 0.55, 0.68, 0.80, 0.90, 1.0, 1.12][rawValue] }
    var ceiling: Double { rawValue < 8 ? Tier(rawValue: rawValue + 1)!.floor : 1.30 }
    var next: Tier? { Tier(rawValue: rawValue + 1) }
    static func < (a: Tier, b: Tier) -> Bool { a.rawValue < b.rawValue }
}

struct Rank: Equatable {
    var score: Double
    var tier: Tier { Tier.allCases.last { score >= $0.floor - 1e-9 } ?? .wood }
    /// 0 to 99 inside a tier. Olympian stops at 100.
    var lp: Int {
        let t = tier
        let part = (score - t.floor) / (t.ceiling - t.floor)
        return max(0, min(Int(part * 100 + 1e-6), t == .olympian ? 100 : 99))
    }
}

enum Muscle: String, Codable, CaseIterable, Identifiable {
    case chest, frontDelts, sideDelts, rearDelts, biceps, triceps, forearms, abs, obliques
    case traps, lats, midBack, lowerBack, glutes, quads, hamstrings, calves
    var id: String { rawValue }
    var name: String {
        switch self {
        case .frontDelts: return "Front delts"
        case .sideDelts: return "Side delts"
        case .rearDelts: return "Rear delts"
        case .midBack: return "Mid back"
        case .lowerBack: return "Lower back"
        default: return rawValue.capitalized
        }
    }
}

enum MuscleGroup: String, CaseIterable, Identifiable {
    case chest, back, shoulders, arms, core, legs
    var id: String { rawValue }
    var name: String { rawValue.capitalized }
    var muscles: [Muscle] {
        switch self {
        case .chest: return [.chest]
        case .back: return [.lats, .midBack, .traps, .lowerBack]
        case .shoulders: return [.frontDelts, .sideDelts, .rearDelts]
        case .arms: return [.biceps, .triceps, .forearms]
        case .core: return [.abs, .obliques]
        case .legs: return [.quads, .hamstrings, .glutes, .calves]
        }
    }
}

enum Load: String, Codable {
    case weight        // the number on the bar or the stack
    case perHand       // one dumbbell
    case bodyweight    // bodyweight plus what is added
    case reps          // reps only
    var hint: String {
        switch self {
        case .weight: return "Total weight"
        case .perHand: return "Weight of one dumbbell"
        case .bodyweight: return "Added weight, 0 for none"
        case .reps: return "Reps only"
        }
    }
}

struct Exercise: Codable, Identifiable, Equatable, Hashable {
    var id: String
    var name: String
    var load: Load
    var primary: [Muscle]
    var secondary: [Muscle]
    /// Titan standard: 1-rep max as a multiple of bodyweight (or reps, for .reps), at 80 kg for men and 62 kg for women.
    var male: Double
    var female: Double
    /// A custom exercise is tracked for PRs but gives no rank, since it has no standard.
    var ranked: Bool { male > 0 }
}

struct LiftBest: Equatable {
    var exerciseID: String
    var score: Double
    /// Estimated 1-rep max in kg (bodyweight included for pull-ups), or reps.
    var e1rm: Double
    var weightKg: Double
    var reps: Int
    var date: Date
    var rank: Rank { Rank(score: score) }
}

struct PREvent: Identifiable, Equatable {
    var id: String { "\(best.exerciseID)-\(best.date.timeIntervalSince1970)" }
    var best: LiftBest
    var previous: Double?
}

enum RankEngine {
    /// Brzycki. One rep is exactly the weight lifted. Above 12 reps the estimate stops growing.
    static func oneRepMax(_ weight: Double, reps: Int) -> Double {
        guard reps > 0, weight > 0 else { return 0 }
        return weight * 36 / (37 - Double(min(reps, 12)))
    }

    /// Heavier people lift less per kg of bodyweight, so bodyweight counts to the power of 0.67.
    static func scaledBodyweight(_ kg: Double, sex: Sex) -> Double {
        let ref = sex == .male ? 80.0 : 62.0
        return ref * pow(max(kg, 30) / ref, 0.67)
    }

    static func measure(_ ex: Exercise, _ set: LiftSet, bodyweight: Double) -> Double {
        switch ex.load {
        case .weight, .perHand: return oneRepMax(set.weightKg, reps: set.reps)
        case .bodyweight: return oneRepMax(bodyweight + set.weightKg, reps: set.reps)
        case .reps: return Double(set.reps)
        }
    }

    static func score(_ ex: Exercise, measure: Double, bodyweight: Double, sex: Sex) -> Double {
        let standard = sex == .male ? ex.male : ex.female
        guard standard > 0, measure > 0 else { return 0 }
        if ex.load == .reps { return measure / standard }
        return measure / scaledBodyweight(bodyweight, sex: sex) / standard
    }

    /// Goes through every finished set in order of date. PRs come from the log itself, so an edit or a delete corrects them.
    static func analyse(_ data: AppData) -> (bests: [String: LiftBest], prs: [PREvent]) {
        var bests: [String: LiftBest] = [:]
        var prs: [PREvent] = []
        let sex = data.profile.sex
        let book = Catalog.lookup(custom: data.customExercises)
        for w in data.workouts.sorted(by: { $0.start < $1.start }) {
            var today: [String: LiftBest] = [:]
            for we in w.exercises {
                guard let ex = book[we.exerciseID] else { continue }
                for s in we.sets where s.done && s.reps > 0 {
                    let m = measure(ex, s, bodyweight: w.bodyweightKg)
                    guard m > 0, m > (today[ex.id]?.e1rm ?? 0) else { continue }
                    today[ex.id] = LiftBest(
                        exerciseID: ex.id,
                        score: score(ex, measure: m, bodyweight: w.bodyweightKg, sex: sex),
                        e1rm: m, weightKg: s.weightKg, reps: s.reps, date: w.start)
                }
            }
            for (id, b) in today.sorted(by: { $0.key < $1.key }) {
                let old = bests[id]
                if b.e1rm > (old?.e1rm ?? 0) + 0.001 {
                    if let old { prs.append(PREvent(best: b, previous: old.e1rm)) }
                    var merged = b
                    merged.score = max(b.score, old?.score ?? 0)
                    bests[id] = merged
                } else if let old, b.score > old.score {
                    bests[id]?.score = b.score
                }
            }
        }
        return (bests, prs.reversed())
    }

    /// The best lift that trains a muscle sets its rank. A lift that only helps counts for 80 percent.
    static func muscles(_ bests: [String: LiftBest], custom: [Exercise] = []) -> [Muscle: Double] {
        var out: [Muscle: Double] = [:]
        let book = Catalog.lookup(custom: custom)
        for (id, b) in bests where b.score > 0 {
            guard let ex = book[id] else { continue }
            for m in ex.primary { out[m] = max(out[m] ?? 0, b.score) }
            for m in ex.secondary { out[m] = max(out[m] ?? 0, b.score * 0.8) }
        }
        return out
    }

    static func group(_ g: MuscleGroup, _ muscles: [Muscle: Double]) -> Double {
        g.muscles.compactMap { muscles[$0] }.max() ?? 0
    }

    /// The mean of the 6 groups. A group with no lift counts as 0, so skipping legs costs rank.
    static func overall(_ muscles: [Muscle: Double]) -> Double {
        MuscleGroup.allCases.reduce(0) { $0 + group($1, muscles) } / Double(MuscleGroup.allCases.count)
    }

    /// The weight to lift for `reps` to reach a tier, in kg. Nil for exercises by reps.
    static func weight(for tier: Tier, _ ex: Exercise, reps: Int, bodyweight: Double, sex: Sex) -> Double? {
        guard ex.load != .reps, ex.ranked else { return nil }
        let max1 = tier.floor * (sex == .male ? ex.male : ex.female) * scaledBodyweight(bodyweight, sex: sex)
        let w = max1 * (37 - Double(min(max(reps, 1), 12))) / 36
        return ex.load == .bodyweight ? max(0, w - bodyweight) : w
    }
}

struct Stats: Equatable {
    var bests: [String: LiftBest] = [:]
    var prs: [PREvent] = []
    var muscles: [Muscle: Double] = [:]
    var overall = Rank(score: 0)

    init() {}
    init(_ data: AppData) {
        let a = RankEngine.analyse(data)
        bests = a.bests
        prs = a.prs
        muscles = RankEngine.muscles(a.bests, custom: data.customExercises)
        overall = Rank(score: RankEngine.overall(muscles))
    }
    func tier(_ m: Muscle) -> Tier? { muscles[m].map { Rank(score: $0).tier } }
}
