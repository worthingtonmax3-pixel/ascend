import SwiftUI

struct TrainView: View {
    @EnvironmentObject private var store: Store
    @Binding var finished: Store.Finish?
    @State private var open = false
    @State private var showing: Workout?

    var body: some View {
        let history = store.data.workouts.sorted { $0.start > $1.start }
        NavigationStack {
            Page {
                Card("\(Daily.workoutsThisWeek(store.data)) of \(store.profile.weeklyWorkouts) workouts this week") {
                    Bar(progress: Double(Daily.workoutsThisWeek(store.data)) / Double(max(store.profile.weeklyWorkouts, 1)), color: store.stats.overall.tier.color)
                    if let a = store.data.active {
                        Button("Continue \(a.name)") { open = true }.buttonStyle(BigButton(color: store.stats.overall.tier.color))
                    } else {
                        Button("Start an empty workout") { begin("Workout", []) }.buttonStyle(BigButton(color: store.stats.overall.tier.color))
                    }
                }
                if store.data.active == nil {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                        ForEach(Catalog.templates) { t in
                            Button { begin(t.name, t.exercises) } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    Image(systemName: t.icon).font(.title3).foregroundStyle(store.stats.overall.tier.color)
                                    Text(t.name).font(.headline)
                                    Text("\(t.exercises.count) exercises").font(.footnote).foregroundStyle(Color.dim)
                                }
                                .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                Card("New PRs") {
                    if store.stats.prs.isEmpty { EmptyNote(icon: "trophy", text: "Beat a lift you have logged before and it shows up here.") }
                    ForEach(store.stats.prs.prefix(5)) { PRRow(pr: $0) }
                    NavigationLink("All personal records") { RecordsView() }.font(.subheadline.weight(.semibold))
                }
                Card("History") {
                    if history.isEmpty { EmptyNote(icon: "calendar", text: "Your finished workouts go here.") }
                    ForEach(history.prefix(30)) { w in
                        Button { showing = w } label: { WorkoutRow(workout: w) }.buttonStyle(.plain)
                    }
                }
            }
            .navigationTitle("Train")
            .fullScreenCover(isPresented: $open) {
                WorkoutView { result in
                    open = false
                    // The cover has to close before the results can open.
                    if let result { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { finished = result } }
                }
            }
            .sheet(item: $showing) { WorkoutDetail(workout: $0) { w in showing = nil; begin(w.name, w.exercises.map(\.exerciseID)) } }
        }
    }

    private func begin(_ name: String, _ ids: [String]) {
        store.start(name, ids)
        DispatchQueue.main.asyncAfter(deadline: .now() + (showing == nil ? 0 : 0.6)) { open = true }
    }
}

struct WorkoutRow: View {
    @EnvironmentObject private var store: Store
    var workout: Workout
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(workout.name).font(.headline)
                Text("\(workout.start.formatted(.dateTime.weekday().day().month())), \(workout.minutes) min").font(.footnote).foregroundStyle(Color.dim)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 3) {
                Text("\(workout.doneSets) sets")
                Text(store.unit.text(workout.volumeKg.rounded())).font(.footnote).foregroundStyle(Color.dim)
            }
        }
        .frame(minHeight: 44).contentShape(Rectangle())
    }
}

struct PRRow: View {
    @EnvironmentObject private var store: Store
    var pr: PREvent
    var body: some View {
        if let ex = store.exercise(pr.best.exerciseID) {
            HStack(spacing: 12) {
                Image(systemName: "trophy.fill").foregroundStyle(Color.money)
                VStack(alignment: .leading, spacing: 2) {
                    Text(ex.name)
                    Text(pr.best.date.formatted(.dateTime.day().month())).font(.footnote).foregroundStyle(Color.dim)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(LiftText.best(pr.best, ex, store.unit)).font(.headline)
                    if let old = pr.previous {
                        let up = pr.best.e1rm - old
                        Text(ex.load == .reps ? "+\(Int(up)) reps" : "+\(store.unit.text(up)) est. 1-rep max").font(.footnote).foregroundStyle(Color.steps)
                    }
                }
            }
        }
    }
}

struct RecordsView: View {
    @EnvironmentObject private var store: Store
    var body: some View {
        let rows = store.stats.bests.values.sorted { $0.score > $1.score }
        Page {
            if rows.isEmpty { EmptyNote(icon: "trophy", text: "Finish a workout to set your first records.") }
            ForEach(rows, id: \.exerciseID) { b in
                if let ex = store.exercise(b.exerciseID) {
                    NavigationLink { LiftView(exercise: ex) } label: { LiftRow(best: b, exercise: ex) }.buttonStyle(.plain)
                }
            }
        }
        .navigationTitle("Personal records")
    }
}

struct LiftRow: View {
    @EnvironmentObject private var store: Store
    var best: LiftBest
    var exercise: Exercise
    var body: some View {
        HStack(spacing: 12) {
            if exercise.ranked { Emblem(tier: best.rank.tier).frame(width: 54, height: 54) }
            VStack(alignment: .leading, spacing: 3) {
                Text(exercise.name).font(.headline)
                if exercise.ranked {
                    Text("\(best.rank.tier.name), \(best.rank.lp) LP").font(.footnote).foregroundStyle(best.rank.tier.color)
                }
            }
            Spacer()
            Text(LiftText.best(best, exercise, store.unit)).font(.headline).multilineTextAlignment(.trailing)
        }
        .padding(14).background(Color.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct WorkoutDetail: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    var workout: Workout
    var again: (Workout) -> Void
    @State private var asking = false
    var body: some View {
        NavigationStack {
            Page {
                Card {
                    Text("\(workout.minutes) min, \(workout.doneSets) sets, \(store.unit.text(workout.volumeKg.rounded())) lifted").foregroundStyle(Color.dim)
                }
                ForEach(workout.exercises) { e in
                    if let ex = store.exercise(e.exerciseID) {
                        Card(ex.name) {
                            ForEach(Array(e.sets.enumerated()), id: \.element.id) { i, s in
                                HStack {
                                    Text("Set \(i + 1)").foregroundStyle(Color.dim)
                                    Spacer()
                                    Text(ex.load == .reps ? "\(s.reps) reps" : "\(store.unit.text(s.weightKg)) x \(s.reps)")
                                }
                            }
                        }
                    }
                }
                if store.data.active == nil { Button("Do this workout again") { again(workout) }.buttonStyle(BigButton(color: store.stats.overall.tier.color)) }
                Button("Delete workout", role: .destructive) { asking = true }.frame(minHeight: 44)
            }
            .navigationTitle(workout.name).navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Close") { dismiss() } }
            .confirmationDialog("Delete this workout? Your ranks and PRs are worked out again without it.", isPresented: $asking, titleVisibility: .visible) {
                Button("Delete", role: .destructive) { store.data.workouts.removeAll { $0.id == workout.id }; store.flush(); dismiss() }
            }
        }
    }
}

struct WorkoutView: View {
    @EnvironmentObject private var store: Store
    var close: (Store.Finish?) -> Void
    @State private var picking = false
    @State private var asking = false
    @State private var restEnd: Date?

    var body: some View {
        NavigationStack {
            if let w = store.data.active {
                Page {
                    HStack {
                        Label { Text(w.start, style: .timer).monospacedDigit() } icon: { Image(systemName: "clock") }
                        Spacer()
                        Text("\(w.doneSets) sets done")
                    }
                    .foregroundStyle(Color.dim)
                    ForEach(w.exercises) { e in
                        ExerciseCard(entry: binding(e)) { restEnd = Date().addingTimeInterval(120) } remove: {
                            store.data.active?.exercises.removeAll { $0.id == e.id }
                        }
                    }
                    Button { picking = true } label: { Label("Add exercise", systemImage: "plus") }.buttonStyle(SoftButton())
                    Button("Finish workout") { close(store.finish()) }.buttonStyle(BigButton(color: store.stats.overall.tier.color))
                        .disabled(w.doneSets == 0).opacity(w.doneSets == 0 ? 0.4 : 1)
                    if w.doneSets == 0 { Text("Tick a set to finish the workout.").font(.footnote).foregroundStyle(Color.dim) }
                    Button("Discard workout", role: .destructive) { asking = true }.frame(minHeight: 44)
                }
                .navigationTitle(w.name).navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Minimise") { close(nil) } } }
                .doneKey()
                .safeAreaInset(edge: .bottom) { if let restEnd { RestBar(end: restEnd) { self.restEnd = nil } } }
                .sheet(isPresented: $picking) { ExercisePicker { id in store.data.active?.exercises.append(store.newEntry(id)) } }
                .confirmationDialog("Discard this workout? Its sets are not saved.", isPresented: $asking, titleVisibility: .visible) {
                    Button("Discard", role: .destructive) { store.data.active = nil; close(nil) }
                }
            }
        }
    }

    private func binding(_ e: WorkoutExercise) -> Binding<WorkoutExercise> {
        Binding(
            get: { store.data.active?.exercises.first { $0.id == e.id } ?? e },
            set: { new in
                if let i = store.data.active?.exercises.firstIndex(where: { $0.id == e.id }) { store.data.active?.exercises[i] = new }
            })
    }
}

struct RestBar: View {
    var end: Date
    var stop: () -> Void
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { t in
            let left = max(0, Int(end.timeIntervalSince(t.date).rounded()))
            HStack {
                Text(left > 0 ? "Rest \(left / 60):\(String(format: "%02d", left % 60))" : "Rest is over, next set").font(.headline).monospacedDigit()
                Spacer()
                Button(left > 0 ? "Skip" : "Close", action: stop).font(.headline).frame(minWidth: 60, minHeight: 44)
            }
            .padding(.horizontal, 20).padding(.vertical, 6)
            .background(Color.raised)
            .sensoryFeedback(.success, trigger: left == 0) { _, now in now }
        }
    }
}

struct ExerciseCard: View {
    @EnvironmentObject private var store: Store
    @Binding var entry: WorkoutExercise
    var ticked: () -> Void
    var remove: () -> Void

    var body: some View {
        if let ex = store.exercise(entry.exerciseID) {
            Card {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(ex.name).font(.headline)
                        Text(store.stats.bests[ex.id].map { "Best: \(LiftText.best($0, ex, store.unit))" } ?? ex.load.hint).font(.footnote).foregroundStyle(Color.dim)
                    }
                    Spacer()
                    Menu {
                        Button("Remove exercise", role: .destructive, action: remove)
                    } label: { Image(systemName: "ellipsis").frame(width: 44, height: 44) }
                    .accessibilityLabel("Options for \(ex.name)")
                }
                ForEach(Array(entry.sets.enumerated()), id: \.element.id) { i, s in row(i, s, ex) }
                Button {
                    let l = entry.sets.last
                    entry.sets.append(LiftSet(weightKg: l?.weightKg ?? 0, reps: l?.reps ?? 0))
                } label: { Label("Add set", systemImage: "plus") }
                .font(.subheadline.weight(.semibold)).frame(minHeight: 40)
            }
        }
    }

    private func row(_ i: Int, _ s: LiftSet, _ ex: Exercise) -> some View {
        let b = Binding<LiftSet>(
            get: { entry.sets.first { $0.id == s.id } ?? s },
            set: { new in if let k = entry.sets.firstIndex(where: { $0.id == s.id }) { entry.sets[k] = new } })
        let needsWeight = ex.load == .weight || ex.load == .perHand
        let ready = s.reps > 0 && (!needsWeight || s.weightKg > 0)
        return HStack(spacing: 8) {
            Text("\(i + 1)").font(.headline).foregroundStyle(Color.dim).frame(width: 20)
            if ex.load != .reps { box(ex.load == .bodyweight ? "+\(store.unit.rawValue)" : store.unit.rawValue, b.weightKg.shown(in: store.unit), 1) }
            box("reps", b.reps.double, 0)
            Button {
                b.wrappedValue.done.toggle()
                Haptic.tap()
                if b.wrappedValue.done { ticked() }
            } label: {
                Image(systemName: s.done ? "checkmark.circle.fill" : "circle").font(.title)
                    .foregroundStyle(s.done ? Color.steps : Color.dim).frame(width: 44, height: 44)
            }
            .disabled(!ready && !s.done).opacity(ready || s.done ? 1 : 0.35)
            .accessibilityLabel(s.done ? "Set \(i + 1), done" : "Tick set \(i + 1)")
        }
        .contextMenu { Button("Delete set", role: .destructive) { entry.sets.removeAll { $0.id == s.id } } }
    }

    private func box(_ label: String, _ value: Binding<Double>, _ decimals: Int) -> some View {
        HStack(spacing: 4) {
            NumberField(value: value, decimals: decimals).font(.headline).accessibilityLabel(label)
            Text(label).font(.caption).foregroundStyle(Color.dim)
        }
        .padding(.horizontal, 12).frame(height: 44)
        .background(Color.raised, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct ExercisePicker: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    var pick: (String) -> Void
    @State private var search = ""

    var body: some View {
        let all = Catalog.all + store.data.customExercises
        let found = search.isEmpty ? all : all.filter { $0.name.localizedCaseInsensitiveContains(search) }
        NavigationStack {
            List {
                ForEach(MuscleGroup.allCases) { g in
                    let rows = found.filter { e in e.primary.first.map { g.muscles.contains($0) } ?? false }
                    if !rows.isEmpty {
                        Section(g.name) { ForEach(rows) { e in row(e) } }
                    }
                }
                let other = found.filter(\.primary.isEmpty)
                if !other.isEmpty { Section("Your own") { ForEach(other) { e in row(e) } } }
                if !search.trimmingCharacters(in: .whitespaces).isEmpty {
                    Button("Create \"\(search)\"") {
                        let e = Exercise(id: "own-\(UUID().uuidString)", name: search.trimmingCharacters(in: .whitespaces), load: .weight, primary: [], secondary: [], male: 0, female: 0)
                        store.data.customExercises.append(e)
                        pick(e.id); dismiss()
                    }
                }
            }
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search exercises")
            .navigationTitle("Add exercise").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Close") { dismiss() } }
        }
    }
    private func row(_ e: Exercise) -> some View {
        Button { pick(e.id); dismiss() } label: {
            HStack {
                Text(e.name).foregroundStyle(.white)
                Spacer()
                if let b = store.stats.bests[e.id] { Text(LiftText.best(b, e, store.unit)).font(.footnote).foregroundStyle(Color.dim) }
            }
        }
    }
}

struct FinishView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    var result: Store.Finish
    @State private var shown = false

    var body: some View {
        let up = result.after.tier > result.before.tier
        let gained = Int(((result.after.score - result.before.score) * 1000).rounded())
        Page {
            VStack(spacing: 10) {
                Emblem(tier: result.after.tier).frame(width: 190, height: 190).scaleEffect(shown ? 1 : 0.5)
                Text(up ? "Ranked up to \(result.after.tier.name)" : "\(result.after.tier.name), \(result.after.lp) LP")
                    .font(.wide(26, .heavy)).multilineTextAlignment(.center)
                Text(gained > 0 ? "This workout raised your rank." : "Workout saved. Beat a best lift to raise your rank.")
                    .foregroundStyle(Color.dim).multilineTextAlignment(.center)
            }
            .padding(.top, 30)
            Card {
                HStack {
                    stat("\(result.workout.minutes)", "minutes"); stat("\(result.workout.doneSets)", "sets")
                    stat(store.unit.text(result.workout.volumeKg.rounded(), withUnit: false), "\(store.unit.rawValue) lifted")
                }
            }
            if !result.prs.isEmpty { Card("New PRs") { ForEach(result.prs) { PRRow(pr: $0) } } }
            if !result.firsts.isEmpty {
                Card("First time logged") {
                    ForEach(result.firsts, id: \.exerciseID) { b in
                        if let ex = store.exercise(b.exerciseID) {
                            HStack {
                                Text(ex.name)
                                Spacer()
                                if ex.ranked { Text(b.rank.tier.name).font(.headline).foregroundStyle(b.rank.tier.color) }
                            }
                        }
                    }
                }
            }
            Button("Done") { dismiss() }.buttonStyle(BigButton(color: result.after.tier.color))
        }
        .onAppear { withAnimation(.spring(duration: 0.6, bounce: 0.45)) { shown = true }; Haptic.win() }
    }
    private func stat(_ v: String, _ l: String) -> some View {
        VStack(spacing: 2) { Text(v).font(.wide(20)).lineLimit(1).minimumScaleFactor(0.5); Text(l).font(.footnote).foregroundStyle(Color.dim) }.frame(maxWidth: .infinity)
    }
}
