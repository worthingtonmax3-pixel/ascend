import SwiftUI

private extension Snapshot {
    var tiers: [Muscle: Tier] {
        Dictionary(uniqueKeysWithValues: muscles.compactMap { k, v in
            guard let m = Muscle(rawValue: k), let t = Tier(rawValue: v) else { return nil }
            return (m, t)
        })
    }
}

struct RankWidgetView: View {
    var s: Snapshot
    var wide: Bool
    var body: some View {
        let r = s.rank
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Emblem(tier: r.tier).frame(maxHeight: 84)
                Spacer(minLength: 0)
                Text(r.tier.name).font(.wide(18, .heavy)).foregroundStyle(r.tier.color).lineLimit(1).minimumScaleFactor(0.6)
                Text("\(r.lp) LP").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.dim)
                Bar(progress: Double(r.lp) / 100, color: r.tier.color, height: 6)
            }
            if wide {
                HStack(spacing: 6) {
                    BodyMap(tiers: s.tiers)
                    BodyMap(back: true, tiers: s.tiers)
                }
            }
        }
        .foregroundStyle(.white)
    }
}

struct TodayWidgetView: View {
    var s: Snapshot
    var wide: Bool
    var body: some View {
        HStack(spacing: 18) {
            ZStack {
                Ring(progress: s.kcal / Double(max(s.kcalGoal, 1)), color: .kcal, line: 11)
                Ring(progress: s.protein / Double(max(s.proteinGoal, 1)), color: .protein, line: 11).padding(14)
                Ring(progress: Double(s.steps) / Double(max(s.stepGoal, 1)), color: .steps, line: 11).padding(28)
            }
            .aspectRatio(1, contentMode: .fit)
            if wide {
                VStack(alignment: .leading, spacing: 7) {
                    row("Calories", Fmt.number(s.kcal), "of \(Fmt.number(Double(s.kcalGoal)))", .kcal)
                    row("Protein", "\(Fmt.number(s.protein)) g", "of \(s.proteinGoal) g", .protein)
                    row("Steps", Fmt.number(Double(s.steps)), "of \(Fmt.number(Double(s.stepGoal)))", .steps)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .foregroundStyle(.white)
    }
    private func row(_ name: String, _ v: String, _ of: String, _ c: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(name).font(.system(size: 12, weight: .semibold)).foregroundStyle(c)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(v).font(.wide(16))
                Text(of).font(.system(size: 12)).foregroundStyle(Color.dim)
            }
            .lineLimit(1).minimumScaleFactor(0.7)
        }
    }
}

/// One number with a ring: calories or steps.
struct NumberWidgetView: View {
    var title: String
    var value: Double
    var goal: Double
    var color: Color
    var icon: String
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.system(size: 14, weight: .semibold)).foregroundStyle(color)
                Spacer()
                Image(systemName: icon).foregroundStyle(color)
            }
            Spacer(minLength: 0)
            Text(Fmt.number(value)).font(.wide(28, .heavy)).lineLimit(1).minimumScaleFactor(0.5)
            Text(value >= goal ? "Goal reached" : "\(Fmt.number(goal - value)) to go")
                .font(.system(size: 13)).foregroundStyle(Color.dim).lineLimit(1)
            Bar(progress: value / max(goal, 1), color: color)
        }
        .foregroundStyle(.white)
    }
}

struct IncomeWidgetView: View {
    var s: Snapshot
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("This month").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.money)
            Spacer(minLength: 0)
            Text(Fmt.money(s.income, s.currency)).font(.wide(24, .heavy)).lineLimit(1).minimumScaleFactor(0.45).privacySensitive()
            Text("\(Fmt.money(s.income - s.spent, s.currency)) after spending")
                .font(.system(size: 12)).foregroundStyle(Color.dim).lineLimit(2).privacySensitive()
            if s.incomeGoal > 0 { Bar(progress: s.income / s.incomeGoal, color: .money).privacySensitive() }
        }
        .foregroundStyle(.white)
    }
}

struct StreakWidgetView: View {
    var s: Snapshot
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Locked in").font(.system(size: 14, weight: .semibold)).foregroundStyle(s.rank.tier.color)
                Spacer()
                Image(systemName: "flame.fill").foregroundStyle(s.streak > 0 ? Color.kcal : Color.dim)
            }
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(s.streak)").font(.wide(34, .heavy))
                Text(s.streak == 1 ? "day" : "days").font(.system(size: 14)).foregroundStyle(Color.dim)
            }
            Text("\(s.questsDone) of \(s.questsTotal) goals today").font(.system(size: 13)).foregroundStyle(Color.dim).lineLimit(1).minimumScaleFactor(0.8)
            Bar(progress: Double(s.questsDone) / Double(max(s.questsTotal, 1)), color: s.rank.tier.color)
        }
        .foregroundStyle(.white)
    }
}
