import SwiftUI

struct FoodView: View {
    @EnvironmentObject private var store: Store
    @State private var day = Date()
    @State private var sheet: Sheet?

    enum Sheet: Identifiable {
        case add, edit(FoodEntry)
        var id: String {
            switch self {
            case .add: return "add"
            case .edit(let f): return f.id.uuidString
            }
        }
    }

    var body: some View {
        let key = DayKey.day(day)
        let t = Daily.food(store.data, on: key)
        let p = store.profile
        let left = Double(p.calorieGoal) - t.kcal
        let rows = store.data.foods.filter { DayKey.day($0.date) == key }.sorted { $0.date < $1.date }
        NavigationStack {
            Page {
                DayPicker(day: $day)
                Card {
                    HStack(spacing: 20) {
                        ZStack {
                            Ring(progress: t.kcal / Double(max(p.calorieGoal, 1)), color: .kcal, line: 14)
                            VStack(spacing: 0) {
                                Text(Fmt.number(abs(left))).font(.wide(26, .heavy)).minimumScaleFactor(0.5).lineLimit(1)
                                Text(left >= 0 ? "kcal left" : "kcal over").font(.footnote).foregroundStyle(Color.dim)
                            }
                            .padding(24)
                        }
                        .frame(width: 148, height: 148)
                        VStack(alignment: .leading, spacing: 12) {
                            macro("Protein", t.protein, "of \(p.proteinGoal) g", .protein, t.protein / Double(max(p.proteinGoal, 1)))
                            macro("Carbs", t.carbs, "g", .money, nil)
                            macro("Fat", t.fat, "g", .bad, nil)
                        }
                    }
                }
                Button { sheet = .add } label: { Label("Add food", systemImage: "plus") }.buttonStyle(BigButton(color: .kcal))
                if rows.isEmpty { EmptyNote(icon: "fork.knife", text: "Nothing logged on this day.") }
                ForEach(Meal.allCases) { m in
                    let list = rows.filter { $0.meal == m }
                    if !list.isEmpty {
                        Card("\(m.title), \(Fmt.number(list.reduce(0) { $0 + $1.kcal })) kcal") {
                            ForEach(list) { f in
                                Button { sheet = .edit(f) } label: { row(f) }.buttonStyle(.plain)
                                    .contextMenu { Button("Delete", role: .destructive) { store.data.foods.removeAll { $0.id == f.id } } }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Food")
            .sheet(item: $sheet) { s in
                switch s {
                case .add: AddFoodView(day: day)
                case .edit(let f): FoodForm(entry: f, isNew: false)
                }
            }
        }
    }

    private func macro(_ n: String, _ v: Double, _ of: String, _ c: Color, _ progress: Double?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(n).font(.footnote.weight(.semibold)).foregroundStyle(c)
            HStack(alignment: .firstTextBaseline, spacing: 4) { Text(Fmt.number(v)).font(.wide(18)); Text(of).font(.footnote).foregroundStyle(Color.dim) }
            if let progress { Bar(progress: progress, color: c, height: 5) }
        }
    }
    private func row(_ f: FoodEntry) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(f.name)
                Text("\(f.portion.isEmpty ? "" : f.portion + ", ")\(Fmt.number(f.protein)) g protein").font(.footnote).foregroundStyle(Color.dim)
            }
            Spacer()
            Text("\(Fmt.number(f.kcal))").font(.headline)
        }
        .frame(minHeight: 44).contentShape(Rectangle())
    }
}

struct DayPicker: View {
    @Binding var day: Date
    var body: some View {
        let today = Calendar.current.isDateInToday(day)
        HStack {
            Button { move(-1) } label: { Image(systemName: "chevron.left").frame(width: 44, height: 44) }.accessibilityLabel("Day before")
            Spacer()
            Text(today ? "Today" : day.formatted(.dateTime.weekday(.wide).day().month())).font(.headline)
            Spacer()
            Button { move(1) } label: { Image(systemName: "chevron.right").frame(width: 44, height: 44) }.disabled(today).accessibilityLabel("Day after")
        }
    }
    private func move(_ n: Int) { day = min(Calendar.current.date(byAdding: .day, value: n, to: day)!, Date()) }
}

/// The time to save for a day: now for today, noon for an earlier day.
private func stamp(_ day: Date) -> Date {
    let cal = Calendar.current
    return cal.isDateInToday(day) ? Date() : cal.date(bySettingHour: 12, minute: 0, second: 0, of: day)!
}

struct FoodForm: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @State var entry: FoodEntry
    var isNew: Bool
    var saved: () -> Void = {}

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $entry.name)
                    TextField("Portion, such as 200 g", text: $entry.portion)
                    Picker("Meal", selection: $entry.meal) { ForEach(Meal.allCases) { Text($0.title).tag($0) } }
                }
                Section {
                    field("Calories", $entry.kcal, 0); field("Protein, g", $entry.protein, 1)
                    field("Carbs, g", $entry.carbs, 1); field("Fat, g", $entry.fat, 1)
                }
                if !isNew {
                    Button("Delete", role: .destructive) { store.data.foods.removeAll { $0.id == entry.id }; dismiss() }
                }
            }
            .navigationTitle(isNew ? "New food" : "Edit food").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).disabled(entry.name.isEmpty) }
            }
            .doneKey()
        }
    }
    private func field(_ n: String, _ v: Binding<Double>, _ d: Int) -> some View {
        HStack { Text(n); Spacer(); NumberField(value: v, decimals: d).multilineTextAlignment(.trailing).frame(width: 110) }
    }
    private func save() {
        if let i = store.data.foods.firstIndex(where: { $0.id == entry.id }) { store.data.foods[i] = entry } else { store.data.foods.append(entry) }
        dismiss()
        saved()
    }
}

struct AddFoodView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    var day: Date
    @State private var search = ""
    @State private var meal = Meal.now()
    @State private var form: FoodEntry?
    @State private var added = 0

    /// The latest 25 different foods, newest first.
    private var recent: [FoodEntry] {
        var seen = Set<String>()
        return store.data.foods.sorted { $0.date > $1.date }.filter { seen.insert($0.name.lowercased()).inserted }.prefix(25).map { $0 }
    }

    var body: some View {
        let match = { (n: String) in search.isEmpty || n.localizedCaseInsensitiveContains(search) }
        let old = recent.filter { match($0.name) }
        NavigationStack {
            List {
                Section {
                    Picker("Meal", selection: $meal) { ForEach(Meal.allCases) { Text($0.title).tag($0) } }.pickerStyle(.segmented)
                    Button { form = FoodEntry(date: stamp(day), meal: meal, name: search) } label: {
                        Label(search.isEmpty ? "Type in a new food" : "Create \"\(search)\"", systemImage: "square.and.pencil")
                    }
                }
                if !old.isEmpty { Section("Eaten before") { ForEach(old) { f in line(f.name, f.portion, f.kcal, f.protein) { add(f) } } } }
                Section("Common foods") {
                    ForEach(FoodLibrary.all.filter { match($0.name) }) { f in
                        line(f.name, f.portion, f.kcal, f.protein) {
                            add(FoodEntry(name: f.name, portion: f.portion, kcal: f.kcal, protein: f.protein, carbs: f.carbs, fat: f.fat))
                        }
                    }
                }
            }
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search food")
            .navigationTitle(added == 0 ? "Add food" : "\(added) added").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
            .sheet(item: $form) { f in FoodForm(entry: f, isNew: true) { added += 1 } }
        }
    }
    private func add(_ f: FoodEntry) {
        var n = f
        n.id = UUID(); n.date = stamp(day); n.meal = meal
        store.data.foods.append(n)
        added += 1
        Haptic.tap()
    }
    private func line(_ n: String, _ portion: String, _ kcal: Double, _ protein: Double, _ tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(n).foregroundStyle(.white)
                    Text("\(portion.isEmpty ? "" : portion + ", ")\(Fmt.number(protein)) g protein").font(.footnote).foregroundStyle(Color.dim)
                }
                Spacer()
                Text(Fmt.number(kcal)).foregroundStyle(.white)
                Image(systemName: "plus.circle.fill").foregroundStyle(Color.kcal)
            }
        }
    }
}
