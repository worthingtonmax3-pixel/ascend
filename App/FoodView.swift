import PhotosUI
import SwiftUI

struct FoodView: View {
    @EnvironmentObject private var store: Store
    @State private var day = Date()
    @State private var sheet: Sheet?

    enum Sheet: Identifiable {
        case scan, add, edit(FoodEntry)
        var id: String {
            switch self {
            case .scan: return "scan"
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
                Button { sheet = .scan } label: { Label("Scan food with a photo", systemImage: "camera.fill") }.buttonStyle(BigButton(color: .kcal))
                Button { sheet = .add } label: { Label("Add food by hand", systemImage: "plus") }.buttonStyle(SoftButton())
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
                case .scan: ScanView(day: day)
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

struct ScanView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    var day: Date
    @State private var image: UIImage?
    @State private var pick: PhotosPickerItem?
    @State private var camera = false
    @State private var text = ""
    @State private var meal = Meal.now()
    @State private var guess: FoodGuess?
    @State private var problem: String?
    @State private var work: Task<Void, Never>?
    @State private var hasKey = true

    var body: some View {
        NavigationStack {
            Page {
                if !hasKey {
                    Card("Add a key to use photos") {
                        Text("Photo scanning uses an AI service with your own key. Gemini has a free tier. It takes about 2 minutes, one time.").foregroundStyle(Color.dim)
                        NavigationLink("Set it up") { KeyView() }.buttonStyle(BigButton(color: .kcal))
                    }
                }
                if let image {
                    Image(uiImage: image).resizable().scaledToFill().frame(maxWidth: .infinity).frame(height: 230)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous)).accessibilityLabel("Your food photo")
                }
                if guess == nil {
                    HStack(spacing: 12) {
                        if CameraPicker.available {
                            Button { camera = true } label: { Label(image == nil ? "Take photo" : "Retake", systemImage: "camera.fill") }.buttonStyle(SoftButton())
                        }
                        PhotosPicker(selection: $pick, matching: .images) { Label("Choose photo", systemImage: "photo") }.buttonStyle(SoftButton())
                    }
                    TextField("Add details, such as cooked in butter, 200 g rice", text: $text, axis: .vertical)
                        .lineLimit(2...5).padding(14).background(Color.card, in: RoundedRectangle(cornerRadius: 14))
                    if work != nil {
                        HStack(spacing: 12) { ProgressView(); Text("Working out the calories..."); Spacer(); Button("Stop") { work?.cancel(); work = nil } }
                            .padding(14).background(Color.card, in: RoundedRectangle(cornerRadius: 14))
                    } else {
                        Button("Work out the calories", action: run).buttonStyle(BigButton(color: .kcal))
                            .disabled(!ready).opacity(ready ? 1 : 0.4)
                    }
                    Text("You can also skip the photo and just describe the meal.").font(.footnote).foregroundStyle(Color.dim)
                }
                if let problem { Text(problem).foregroundStyle(Color.kcal).frame(maxWidth: .infinity, alignment: .leading) }
                if guess != nil { result }
            }
            .navigationTitle("Scan food").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { work?.cancel(); dismiss() } } }
            .doneKey()
            .onAppear { hasKey = !(KeyBox.get(store.profile.provider) ?? "").isEmpty }
            .onChange(of: pick) { _, item in
                Task {
                    if let d = try? await item?.loadTransferable(type: Data.self), let i = UIImage(data: d) { image = FoodScanner.shrink(i, to: 1600); problem = nil }
                    else if item != nil { problem = "That photo could not be opened. Try another one." }
                }
            }
            .fullScreenCover(isPresented: $camera) {
                CameraPicker { i in if let i { image = FoodScanner.shrink(i, to: 1600); problem = nil }; camera = false }.ignoresSafeArea()
            }
        }
    }

    private var ready: Bool { hasKey && (image != nil || !text.trimmingCharacters(in: .whitespaces).isEmpty) }

    private func run() {
        problem = nil
        let provider = store.profile.provider, words = text, photo = image
        work = Task {
            do {
                let g = try await FoodScanner.run(provider, text: words, image: photo)
                if !Task.isCancelled { guess = g; Haptic.win() }
            } catch is CancellationError {
            } catch { if !Task.isCancelled { problem = error.localizedDescription } }
            work = nil
        }
    }

    @ViewBuilder private var result: some View {
        let items = guess?.items ?? []
        Card("About \(Fmt.number(items.reduce(0) { $0 + $1.kcal })) kcal, \(Fmt.number(items.reduce(0) { $0 + $1.protein_g })) g protein") {
            Text("This is an estimate. Change anything that looks wrong.\(guess.map { $0.note.isEmpty ? "" : " " + $0.note } ?? "")").font(.footnote).foregroundStyle(Color.dim)
            ForEach(items) { i in
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(i.name)
                        Text("\(i.portion), \(Fmt.number(i.protein_g)) g protein").font(.footnote).foregroundStyle(Color.dim)
                    }
                    Spacer()
                    NumberField(value: kcal(i), decimals: 0).multilineTextAlignment(.trailing).font(.headline)
                        .padding(.horizontal, 10).frame(width: 78, height: 44).background(Color.raised, in: RoundedRectangle(cornerRadius: 10))
                        .accessibilityLabel("Calories in \(i.name)")
                    Button { guess?.items.removeAll { $0.id == i.id } } label: { Image(systemName: "xmark.circle.fill").font(.title3).foregroundStyle(Color.dim).frame(width: 36, height: 44) }
                        .accessibilityLabel("Remove \(i.name)")
                }
            }
            Picker("Meal", selection: $meal) { ForEach(Meal.allCases) { Text($0.title).tag($0) } }.pickerStyle(.segmented)
        }
        Button("Add to my log") {
            for i in items {
                store.data.foods.append(FoodEntry(date: stamp(day), meal: meal, name: i.name, portion: i.portion, kcal: i.kcal, protein: i.protein_g, carbs: i.carbs_g, fat: i.fat_g))
            }
            Haptic.win()
            dismiss()
        }
        .buttonStyle(BigButton(color: .kcal)).disabled(items.isEmpty)
        Button("Try again") { guess = nil }.buttonStyle(SoftButton())
    }

    private func kcal(_ item: FoodItem) -> Binding<Double> {
        Binding(
            get: { guess?.items.first { $0.id == item.id }?.kcal ?? 0 },
            set: { new in guard let k = guess?.items.firstIndex(where: { $0.id == item.id }) else { return }; guess?.items[k].kcal = new })
    }
}
