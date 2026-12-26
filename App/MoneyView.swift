import Charts
import SwiftUI

struct MoneyView: View {
    @EnvironmentObject private var store: Store
    @State private var month = Date()
    @State private var form: MoneyEntry?
    @State private var repeats = false

    var body: some View {
        let key = DayKey.month(month)
        let income = Money.total(store.data, .income, month: key)
        let spent = Money.total(store.data, .expense, month: key)
        let goal = store.profile.incomeGoal
        let rows = store.data.money.filter { DayKey.month($0.date) == key }.sorted { $0.date > $1.date }
        let now = Calendar.current.isDate(month, equalTo: Date(), toGranularity: .month)
        NavigationStack {
            Page {
                HStack {
                    Button { move(-1) } label: { Image(systemName: "chevron.left").frame(width: 44, height: 44) }.accessibilityLabel("Month before")
                    Spacer()
                    Text(month.formatted(.dateTime.month(.wide).year())).font(.headline)
                    Spacer()
                    Button { move(1) } label: { Image(systemName: "chevron.right").frame(width: 44, height: 44) }.disabled(now).accessibilityLabel("Month after")
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text("Income").font(.subheadline.weight(.semibold)).foregroundStyle(Color.money)
                    Text(cash(income)).font(.wide(40, .heavy)).lineLimit(1).minimumScaleFactor(0.4)
                    if goal > 0 {
                        Bar(progress: income / goal, color: .money)
                        Text(income >= goal ? "Monthly goal reached" : "\(cash(goal - income)) to your \(cash(goal)) goal").font(.subheadline).foregroundStyle(.white.opacity(0.75))
                    }
                    HStack {
                        figure("Spent", spent, .bad)
                        figure("Kept", income - spent, income >= spent ? .steps : .bad)
                    }
                    .padding(.top, 6)
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(LinearGradient(colors: [Color(hex: 0x4A380C), Color.card], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                HStack(spacing: 12) {
                    Button { form = new(.income) } label: { Label("Income", systemImage: "plus") }.buttonStyle(BigButton(color: .money))
                    Button { form = new(.expense) } label: { Label("Spending", systemImage: "minus") }.buttonStyle(SoftButton())
                }
                Card("Last 6 months") { chart }
                if income > 0 { Card("Where it came from") { sources(rows.filter { $0.kind == .income }, income) } }
                Card("Entries") {
                    if rows.isEmpty { EmptyNote(icon: "banknote", text: "Nothing logged this month.") }
                    ForEach(rows) { m in
                        Button { form = m } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(m.note.isEmpty ? m.category : m.note)
                                    Text("\(m.category), \(m.date.formatted(.dateTime.day().month()))\(m.recurringID == nil ? "" : ", monthly")").font(.footnote).foregroundStyle(Color.dim)
                                }
                                Spacer()
                                Text("\(m.kind == .income ? "+" : "-")\(cash(m.amount))").font(.headline).foregroundStyle(m.kind == .income ? Color.steps : .white)
                            }
                            .frame(minHeight: 44).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    if !store.data.recurring.isEmpty { Button("Monthly items") { repeats = true }.font(.subheadline.weight(.semibold)) }
                }
            }
            .navigationTitle("Money")
            .sheet(item: $form) { MoneyForm(entry: $0) }
            .sheet(isPresented: $repeats) { RecurringView() }
        }
    }

    private func cash(_ v: Double) -> String { Fmt.money(v, store.profile.currency) }
    private func move(_ n: Int) { month = min(Calendar.current.date(byAdding: .month, value: n, to: month)!, Date()) }
    private func new(_ k: MoneyKind) -> MoneyEntry {
        let now = Calendar.current.isDate(month, equalTo: Date(), toGranularity: .month)
        return MoneyEntry(date: now ? Date() : month, kind: k, category: k.categories[0])
    }
    private func figure(_ n: String, _ v: Double, _ c: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(n).font(.footnote).foregroundStyle(.white.opacity(0.75))
            Text(cash(v)).font(.wide(18)).foregroundStyle(c).lineLimit(1).minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    private func sources(_ rows: [MoneyEntry], _ total: Double) -> some View {
        let sums = Dictionary(grouping: rows, by: \.category).mapValues { $0.reduce(0) { $0 + $1.amount } }.sorted { $0.value > $1.value }
        return ForEach(sums, id: \.key) { s in
            VStack(spacing: 5) {
                HStack { Text(s.key); Spacer(); Text(cash(s.value)).foregroundStyle(Color.dim) }
                Bar(progress: s.value / total, color: .money, height: 6)
            }
        }
    }

    private struct Column: Identifiable { var month: Date; var kind: String; var value: Double; var id: String { "\(month)\(kind)" } }
    private var chart: some View {
        let cal = Calendar.current
        let first = cal.dateInterval(of: .month, for: Date())!.start
        let cols = (0..<6).reversed().flatMap { back -> [Column] in
            let m = cal.date(byAdding: .month, value: -back, to: first)!
            return MoneyKind.allCases.map { Column(month: m, kind: $0.title, value: Money.total(store.data, $0, month: DayKey.month(m))) }
        }
        return Chart(cols) {
            BarMark(x: .value("Month", $0.month, unit: .month), y: .value("Amount", $0.value))
                .foregroundStyle(by: .value("Kind", $0.kind))
                .position(by: .value("Kind", $0.kind))
                .cornerRadius(4)
        }
        .chartForegroundStyleScale([MoneyKind.income.title: Color.money, MoneyKind.expense.title: Color.dim.opacity(0.6)])
        .chartXAxis { AxisMarks(values: .stride(by: .month)) { AxisValueLabel(format: .dateTime.month(.abbreviated), centered: true) } }
        .frame(height: 180)
    }
}

struct MoneyForm: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @State var entry: MoneyEntry
    @State private var monthly = false

    private var isNew: Bool { !store.data.money.contains { $0.id == entry.id } }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text(store.profile.currency).foregroundStyle(Color.dim)
                        NumberField(value: $entry.amount, decimals: 2).font(.wide(30, .heavy))
                    }
                    Picker("Category", selection: $entry.category) { ForEach(entry.kind.categories, id: \.self) { Text($0) } }
                    TextField("Note", text: $entry.note)
                    DatePicker("Date", selection: $entry.date, in: ...Date(), displayedComponents: .date)
                }
                if isNew { Section { Toggle("Repeat every month", isOn: $monthly) } }
                else { Button("Delete", role: .destructive) { store.data.money.removeAll { $0.id == entry.id }; dismiss() } }
            }
            .navigationTitle(entry.kind.title).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).disabled(entry.amount <= 0) }
            }
            .doneKey()
        }
    }
    private func save() {
        if let i = store.data.money.firstIndex(where: { $0.id == entry.id }) { store.data.money[i] = entry }
        else {
            if monthly {
                let r = Recurring(kind: entry.kind, category: entry.category, note: entry.note, amount: entry.amount,
                                  day: Calendar.current.component(.day, from: entry.date), lastMonth: DayKey.month(entry.date))
                store.data.recurring.append(r)
                entry.recurringID = r.id
            }
            store.data.money.append(entry)
            store.applyRecurring()
        }
        dismiss()
    }
}

struct RecurringView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            List {
                ForEach(store.data.recurring) { r in
                    VStack(alignment: .leading) {
                        Text("\(r.note.isEmpty ? r.category : r.note), \(Fmt.money(r.amount, store.profile.currency))")
                        Text("\(r.kind.title) on day \(r.day) of each month").font(.footnote).foregroundStyle(Color.dim)
                    }
                }
                .onDelete { store.data.recurring.remove(atOffsets: $0) }
                Text("Swipe left to stop one. Entries that were already added stay.").font(.footnote).foregroundStyle(Color.dim)
            }
            .navigationTitle("Monthly items").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}
