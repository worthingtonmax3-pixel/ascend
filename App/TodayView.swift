import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var steps: StepService
    @Binding var tab: AppTab
    @State private var settings = false
    @State private var newHabit = ""
    @State private var editing = false

    var body: some View {
        let data = store.data
        let quests = Daily.quests(data, on: store.today)
        let done = quests.filter(\.done).count
        let locked = Daily.lockedIn(quests)
        NavigationStack {
            Page {
                hero(streak: Daily.streak(locked ? data.lockedDays.union([store.today]) : data.lockedDays), locked: locked)
                Card("Today's goals: \(done) of \(quests.count)") {
                    ForEach(quests) { q in
                        QuestRow(quest: q, color: store.stats.overall.tier.color) {
                            if let h = q.habitID { store.toggle(h); Haptic.tap() }
                            else { tab = q.id == "steps" ? .today : .food }
                        }
                    }
                    if editing { habitEditor }
                    Button(editing ? "Done editing" : "Edit habits") { withAnimation { editing.toggle() } }
                        .font(.subheadline.weight(.semibold))
                }
                stepsCard
                WeightCard()
                Card("Last 12 weeks") { Heatmap(days: data.lockedDays, color: store.stats.overall.tier.color) }
            }
            .navigationTitle(store.profile.name.isEmpty ? "Today" : "Hey, \(store.profile.name)")
            .toolbar { Button { settings = true } label: { Image(systemName: "gearshape.fill") }.accessibilityLabel("Settings") }
            .sheet(isPresented: $settings) { SettingsView() }
            .refreshable { await steps.sync(store) }
            .doneKey()
        }
    }

    private func hero(streak: Int, locked: Bool) -> some View {
        let r = store.stats.overall
        return Button { tab = .ranks } label: {
            HStack(spacing: 16) {
                Emblem(tier: r.tier).frame(width: 104, height: 104)
                VStack(alignment: .leading, spacing: 6) {
                    Text(r.tier.name).font(.wide(26, .heavy)).lineLimit(1).minimumScaleFactor(0.6)
                    Text(r.tier.next.map { "\(r.lp) LP, \(100 - r.lp) to \($0.name)" } ?? "\(r.lp) LP, top rank")
                        .font(.subheadline).foregroundStyle(.white.opacity(0.8))
                    Bar(progress: Double(r.lp) / 100, color: r.tier.color)
                    Label(streak == 0 ? "Finish 60% of today's goals to start a streak" : "\(streak) day\(streak == 1 ? "" : "s") locked in", systemImage: "flame.fill")
                        .font(.footnote.weight(.semibold)).foregroundStyle(locked ? Color.kcal : .white.opacity(0.75))
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(LinearGradient(colors: [r.tier.dark, Color.card], startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var habitEditor: some View {
        VStack(spacing: 10) {
            ForEach(store.data.habits) { h in
                HStack {
                    Text(h.name)
                    Spacer()
                    Button(role: .destructive) { store.data.habits.removeAll { $0.id == h.id } } label: { Image(systemName: "trash") }
                        .frame(width: 44, height: 44).accessibilityLabel("Delete \(h.name)")
                }
            }
            HStack {
                TextField("New habit, such as Read 10 pages", text: $newHabit).onSubmit(addHabit)
                Button("Add", action: addHabit).disabled(newHabit.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(12).background(Color.raised, in: RoundedRectangle(cornerRadius: 12))
        }
    }
    private func addHabit() {
        let n = newHabit.trimmingCharacters(in: .whitespaces)
        guard !n.isEmpty else { return }
        store.data.habits.append(Habit(name: n, icon: "star.fill"))
        newHabit = ""
    }

    private var stepsCard: some View {
        let n = store.data.steps[store.today] ?? 0
        let goal = store.profile.stepGoal
        return Card("Steps") {
            HStack(alignment: .firstTextBaseline) {
                Text(Fmt.number(Double(n))).font(.wide(32, .heavy))
                Text("of \(Fmt.number(Double(goal)))").foregroundStyle(Color.dim)
            }
            StepBars(steps: store.data.steps, goal: goal)
            switch steps.state {
            case .denied:
                Text("Steps are off. Turn on Motion & Fitness for Ascend in the Settings app.").font(.footnote).foregroundStyle(Color.kcal)
                Button("Open Settings") { if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) } }.buttonStyle(SoftButton())
            case .unavailable: Text("This device cannot count steps.").font(.footnote).foregroundStyle(Color.dim)
            case .unknown: Button("Turn on step counting") { Task { await steps.sync(store) } }.buttonStyle(SoftButton())
            case .on: EmptyView()
            }
        }
    }
}

struct QuestRow: View {
    var quest: Quest
    var color: Color
    var tap: () -> Void
    var body: some View {
        Button(action: tap) {
            HStack(spacing: 12) {
                Image(systemName: quest.icon).frame(width: 24).foregroundStyle(quest.done ? color : Color.dim)
                VStack(alignment: .leading, spacing: 5) {
                    Text(quest.name).strikethrough(quest.done, color: Color.dim).foregroundStyle(quest.done ? Color.dim : .white)
                    if quest.habitID == nil {
                        Bar(progress: quest.progress, color: color, height: 5)
                        Text(quest.detail).font(.caption).foregroundStyle(Color.dim)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: quest.done ? "checkmark.circle.fill" : "circle").font(.title2).foregroundStyle(quest.done ? color : Color.dim)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(quest.done ? "Done" : "Not done")
    }
}

struct StepBars: View {
    var steps: [String: Int]
    var goal: Int
    var body: some View {
        let cal = Calendar.current
        let days = (0..<7).reversed().map { cal.date(byAdding: .day, value: -$0, to: Date())! }
        let top = Double(max(goal, days.map { steps[DayKey.day($0)] ?? 0 }.max() ?? 0, 1))
        HStack(alignment: .bottom, spacing: 8) {
            ForEach(days, id: \.self) { d in
                let n = steps[DayKey.day(d)] ?? 0
                VStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 6).fill(n >= goal ? Color.steps : Color.steps.opacity(0.35))
                        .frame(height: max(4, 74 * Double(n) / top))
                    Text(d.formatted(.dateTime.weekday(.narrow))).font(.caption2).foregroundStyle(Color.dim)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement()
                .accessibilityLabel("\(d.formatted(.dateTime.weekday(.wide))), \(n) steps")
            }
        }
        .frame(height: 96, alignment: .bottom)
    }
}

struct WeightCard: View {
    @EnvironmentObject private var store: Store
    @State private var kg = 0.0
    var body: some View {
        let log = store.data.weighIns.sorted { $0.date < $1.date }
        Card("Bodyweight") {
            HStack(spacing: 12) {
                NumberField(placeholder: store.unit.text(store.profile.bodyweightKg, withUnit: false), value: $kg.shown(in: store.unit))
                    .font(.wide(24)).padding(12).background(Color.raised, in: RoundedRectangle(cornerRadius: 12))
                Text(store.unit.rawValue).foregroundStyle(Color.dim)
                Button("Log") { store.logWeight(kg); kg = 0; Haptic.tap() }
                    .buttonStyle(SoftButton()).frame(width: 90).disabled(kg < 20)
            }
            if let first = log.first, let last = log.last, log.count > 1 {
                let diff = last.kg - first.kg
                Text("\(diff >= 0 ? "Up" : "Down") \(store.unit.text(abs(diff))) since \(first.date.formatted(date: .abbreviated, time: .omitted))")
                    .font(.footnote).foregroundStyle(Color.dim)
            }
        }
    }
}

struct Heatmap: View {
    var days: Set<String>
    var color: Color
    var body: some View {
        let cal = Calendar.current
        let start = cal.dateInterval(of: .weekOfYear, for: Date())!.start
        HStack(spacing: 5) {
            ForEach(0..<12, id: \.self) { w in
                VStack(spacing: 5) {
                    ForEach(0..<7, id: \.self) { d in
                        let day = cal.date(byAdding: .day, value: (w - 11) * 7 + d, to: start)!
                        RoundedRectangle(cornerRadius: 5)
                            .fill(days.contains(DayKey.day(day)) ? color : Color.raised)
                            .opacity(day > Date() ? 0.3 : 1)
                            .aspectRatio(1, contentMode: .fit)
                    }
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(days.count) days locked in, all time")
    }
}
