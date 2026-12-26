import Charts
import SwiftUI

struct RanksView: View {
    @EnvironmentObject private var store: Store
    @State private var picked: Muscle?
    @State private var help = false

    private var tiers: [Muscle: Tier] { store.stats.muscles.mapValues { Rank(score: $0).tier } }

    var body: some View {
        let r = store.stats.overall
        NavigationStack {
            Page {
                VStack(spacing: 14) {
                    HStack(spacing: 14) {
                        Emblem(tier: r.tier).frame(width: 96, height: 96)
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Overall rank").font(.subheadline).foregroundStyle(.white.opacity(0.75))
                            Text(r.tier.name).font(.wide(28, .heavy)).lineLimit(1).minimumScaleFactor(0.6)
                            Text("\(r.lp) LP").font(.headline).foregroundStyle(r.tier.color)
                        }
                        Spacer(minLength: 0)
                    }
                    Bar(progress: Double(r.lp) / 100, color: r.tier.color)
                    HStack(spacing: 18) { map(false); map(true) }.frame(height: 330)
                    Group {
                        if let m = picked {
                            Text(label(m))
                                .foregroundStyle(store.stats.tier(m)?.color ?? .white)
                        } else { Text("Tap a muscle to see its rank").foregroundStyle(.white.opacity(0.75)) }
                    }
                    .font(.headline).frame(minHeight: 24)
                }
                .padding(18)
                .background(LinearGradient(colors: [r.tier.dark, Color.card], startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 26, style: .continuous))

                Card("Muscle groups") {
                    ForEach(MuscleGroup.allCases) { g in
                        let k = Rank(score: RankEngine.group(g, store.stats.muscles))
                        HStack(spacing: 12) {
                            Emblem(tier: k.tier).frame(width: 46, height: 46).opacity(k.score > 0 ? 1 : 0.35)
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(g.name)
                                    Spacer()
                                    Text(k.score > 0 ? "\(k.tier.name), \(k.lp) LP" : "No lift yet").font(.subheadline).foregroundStyle(k.score > 0 ? k.tier.color : Color.dim)
                                }
                                Bar(progress: Double(k.lp) / 100, color: k.tier.color, height: 6)
                            }
                        }
                    }
                }
                Card("Best lifts") {
                    let top = store.stats.bests.values.filter { $0.score > 0 }.sorted { $0.score > $1.score }.prefix(5)
                    if top.isEmpty { EmptyNote(icon: "dumbbell", text: "Log a workout to get your first rank.") }
                    ForEach(Array(top), id: \.exerciseID) { b in
                        if let ex = store.exercise(b.exerciseID) {
                            NavigationLink { LiftView(exercise: ex) } label: {
                                HStack(spacing: 12) {
                                    Emblem(tier: b.rank.tier).frame(width: 46, height: 46)
                                    Text(ex.name)
                                    Spacer()
                                    Text(LiftText.best(b, ex, store.unit)).font(.headline)
                                    Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Color.dim)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    if !top.isEmpty { NavigationLink("All lifts") { RecordsView() }.font(.subheadline.weight(.semibold)) }
                }
                Card("The ladder") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 14) {
                        ForEach(Tier.allCases) { t in
                            VStack(spacing: 2) {
                                Emblem(tier: t).frame(height: 78)
                                Text(t.name).font(.footnote.weight(.semibold)).foregroundStyle(t.color)
                            }
                            .opacity(t <= r.tier ? 1 : 0.55)
                        }
                    }
                }
            }
            .navigationTitle("Ranks")
            .toolbar { Button { help = true } label: { Image(systemName: "questionmark.circle") }.accessibilityLabel("How ranks work") }
            .alert("How ranks work", isPresented: $help) { Button("OK") {} } message: {
                Text("Each lift is compared with your bodyweight and sex. Your best lift for a muscle sets its rank. Your overall rank is the average of the 6 muscle groups, so a group you skip pulls it down. The scale is this app's own, not an official standard.")
            }
        }
    }

    private func label(_ m: Muscle) -> String {
        guard let s = store.stats.muscles[m] else { return "\(m.name): not trained yet" }
        let k = Rank(score: s)
        return "\(m.name): \(k.tier.name), \(k.lp) LP"
    }

    private func map(_ back: Bool) -> some View {
        GeometryReader { g in
            BodyMap(back: back, tiers: tiers, selected: picked)
                .frame(width: g.size.width, height: g.size.height)
                .contentShape(Rectangle())
                .gesture(SpatialTapGesture().onEnded { t in
                    // The map keeps its shape inside the frame, and so does this test.
                    let hit = BodyMap.hit(t.location, in: g.size, back: back)
                    withAnimation(.easeOut(duration: 0.15)) { picked = hit == picked ? nil : hit }
                    Haptic.tap()
                })
        }
    }
}

struct LiftView: View {
    @EnvironmentObject private var store: Store
    var exercise: Exercise

    private struct Point: Identifiable { var date: Date; var value: Double; var id: Date { date } }
    private var points: [Point] {
        store.data.workouts.sorted { $0.start < $1.start }.compactMap { w in
            let best = w.exercises.filter { $0.exerciseID == exercise.id }.flatMap(\.sets).filter(\.done)
                .map { RankEngine.measure(exercise, $0, bodyweight: w.bodyweightKg) }.max() ?? 0
            return best > 0 ? Point(date: w.start, value: exercise.load == .reps ? best : store.unit.fromKg(best)) : nil
        }
    }

    var body: some View {
        let best = store.stats.bests[exercise.id]
        let data = points
        Page {
            if let best {
                VStack(spacing: 8) {
                    if exercise.ranked {
                        Emblem(tier: best.rank.tier).frame(width: 130, height: 130)
                        Text("\(best.rank.tier.name), \(best.rank.lp) LP").font(.wide(22, .heavy)).foregroundStyle(best.rank.tier.color)
                        Bar(progress: Double(best.rank.lp) / 100, color: best.rank.tier.color)
                    }
                    Text("Best set: \(LiftText.best(best, exercise, store.unit))").foregroundStyle(Color.dim)
                    if exercise.ranked, let next = best.rank.tier.next { goal(next) }
                }
                .padding(18).frame(maxWidth: .infinity).background(Color.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
            Card(exercise.load == .reps ? "Best reps" : "Estimated 1-rep max, \(store.unit.rawValue)\(exercise.load == .bodyweight ? " with bodyweight" : "")") {
                if data.count < 2 { EmptyNote(icon: "chart.line.uptrend.xyaxis", text: "Log this lift twice to see your progress.") }
                else {
                    Chart(data) {
                        LineMark(x: .value("Date", $0.date), y: .value("Value", $0.value)).interpolationMethod(.monotone)
                        PointMark(x: .value("Date", $0.date), y: .value("Value", $0.value))
                    }
                    .foregroundStyle(best?.rank.tier.color ?? .white)
                    .chartYScale(domain: .automatic(includesZero: false))
                    .frame(height: 190)
                }
            }
        }
        .navigationTitle(exercise.name).navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder private func goal(_ next: Tier) -> some View {
        if exercise.load == .reps {
            let n = Int((next.floor * (store.profile.sex == .male ? exercise.male : exercise.female)).rounded(.up))
            Text("\(n) reps for \(next.name)").font(.headline)
        } else if let kg = RankEngine.weight(for: next, exercise, reps: 5, bodyweight: store.profile.bodyweightKg, sex: store.profile.sex) {
            Text("\(exercise.load == .bodyweight ? "+" : "")\(store.unit.text(kg)) x 5 for \(next.name)").font(.headline)
        }
    }
}
