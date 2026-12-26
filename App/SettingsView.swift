import SwiftUI
import UniformTypeIdentifiers

/// The body fields that both the welcome screen and Settings use.
struct BodyFields: View {
    @Binding var profile: Profile
    var body: some View {
        Picker("Units", selection: $profile.unit) { ForEach(WeightUnit.allCases) { Text($0.rawValue).tag($0) } }
        Picker("Sex, for strength standards", selection: $profile.sex) { ForEach(Sex.allCases) { Text($0.rawValue.capitalized).tag($0) } }
        line("Age", $profile.age.double, 0)
        line("Height, cm", $profile.heightCm, 0)
        line("Bodyweight, \(profile.unit.rawValue)", $profile.bodyweightKg.shown(in: profile.unit), 1)
        Picker("Goal", selection: $profile.goal) { ForEach(BodyGoal.allCases) { Text($0.title).tag($0) } }
    }
    private func line(_ n: String, _ v: Binding<Double>, _ d: Int) -> some View {
        HStack { Text(n); Spacer(); NumberField(value: v, decimals: d).multilineTextAlignment(.trailing).frame(width: 100) }
    }
}

struct WelcomeView: View {
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var steps: StepService
    @State private var p = Profile()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 10) {
                        HStack(spacing: -14) {
                            Emblem(tier: .gold).frame(width: 84, height: 84)
                            Emblem(tier: .olympian).frame(width: 132, height: 132).zIndex(1)
                            Emblem(tier: .titan).frame(width: 84, height: 84)
                        }
                        Text("Ascend").font(.wide(38, .heavy))
                        Text("Rank up your lifts, food, steps and money.").foregroundStyle(Color.dim).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                }
                .listRowBackground(Color.clear)
                Section("About you") {
                    TextField("First name", text: $p.name).textContentType(.givenName)
                    BodyFields(profile: $p)
                }
                Section {
                    Button("Start") {
                        guard valid else { return }
                        p.calorieGoal = p.suggestedCalories
                        p.proteinGoal = p.suggestedProtein
                        p.onboarded = true
                        store.data.profile = p
                        store.logWeight(p.bodyweightKg)
                        store.flush()
                        Task { await steps.sync(store) }
                    }
                    .buttonStyle(BigButton(color: Tier.olympian.color)).disabled(!valid).listRowInsets(EdgeInsets())
                } footer: { Text("Everything you enter stays on this iPhone. You can change it, and your goals, in Settings.") }
            }
            .scrollContentBackground(.hidden).background(Color.ground)
            .doneKey()
        }
    }
    private var valid: Bool { (30...300).contains(p.bodyweightKg) && (100...230).contains(p.heightCm) && (10...100).contains(p.age) }
}

struct SettingsView: View {
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var steps: StepService
    @Environment(\.dismiss) private var dismiss
    @State private var importing = false
    @State private var file: URL?
    @State private var message: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("You") {
                    TextField("First name", text: $store.data.profile.name)
                    BodyFields(profile: $store.data.profile)
                }
                Section {
                    line("Calories a day", $store.data.profile.calorieGoal.double)
                    line("Protein a day, g", $store.data.profile.proteinGoal.double)
                    line("Steps a day", $store.data.profile.stepGoal.double)
                    line("Workouts a week", $store.data.profile.weeklyWorkouts.double)
                    line("Income a month", $store.data.profile.incomeGoal)
                    Button("Use suggested food goals") {
                        store.data.profile.calorieGoal = store.profile.suggestedCalories
                        store.data.profile.proteinGoal = store.profile.suggestedProtein
                    }
                } header: { Text("Goals") } footer: { Text("The suggested goals come from your body details. They are a starting point, not medical advice.") }
                Section {
                    Picker("Currency", selection: $store.data.profile.currency) {
                        ForEach(Array(Set(["USD", "EUR", "GBP", "CAD", "AUD", "NZD", "INR", "ZAR", "BRL", "MXN", "PLN", "SEK", "NOK", "DKK", "CHF", "JPY", store.profile.currency])).sorted(), id: \.self) { Text($0) }
                    }
                    NavigationLink("Photo calories key") { KeyView() }
                }
                Section {
                    if let file { ShareLink("Save the backup file", item: file) } else { Button("Make a backup") { file = store.exportFile() } }
                    Button("Restore a backup") { importing = true }
                } header: { Text("Backup") } footer: { Text("Make one now and then, and save it to Files. Deleting the app deletes its data.") }
                Section("Check-up") {
                    check("Widgets can read the app", AppID.sharedFolder != nil)
                    check("Step counting", steps.state == .on)
                    LabeledContent("Widgets last updated", value: store.widgetSaved?.formatted(date: .omitted, time: .shortened) ?? "Not yet")
                }
            }
            .navigationTitle("Settings").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { store.flush(); dismiss() } } }
            .doneKey()
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { r in
                do { try store.importFile(r.get()); message = "Your backup is restored." }
                catch { message = "That file is not an Ascend backup. Nothing was changed." }
            }
            .alert(message ?? "", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) { Button("OK") {} }
        }
    }
    private func line(_ n: String, _ v: Binding<Double>) -> some View {
        HStack { Text(n); Spacer(); NumberField(value: v, decimals: 0).multilineTextAlignment(.trailing).frame(width: 110) }
    }
    private func check(_ n: String, _ ok: Bool) -> some View {
        LabeledContent(n) { Label(ok ? "On" : "Off", systemImage: ok ? "checkmark.circle.fill" : "xmark.circle.fill").foregroundStyle(ok ? Color.steps : Color.kcal) }
    }
}

struct KeyView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var key = ""
    @State private var saved = false

    var body: some View {
        let p = store.profile.provider
        let url = p == .gemini ? "https://aistudio.google.com/apikey" : "https://platform.claude.com/settings/keys"
        Form {
            Section {
                Picker("Service", selection: $store.data.profile.provider) { ForEach(AIProvider.allCases) { Text($0.title).tag($0) } }
            } footer: {
                Text(p == .gemini
                     ? "Google may use what you send on the free tier to improve its products, and people may review it. Keep faces and private things out of the photo."
                     : "Claude needs prepaid credit. One photo costs well under one cent.")
            }
            Section {
                Link("1. Get a key", destination: URL(string: url)!)
                SecureField("2. Paste the key here", text: $key).textInputAutocapitalization(.never).autocorrectionDisabled()
                Button("3. Save the key") { saved = KeyBox.set(key, p); key = ""; if saved { Haptic.win() } }.disabled(key.isEmpty)
                if saved { Label("Saved on this iPhone", systemImage: "checkmark.circle.fill").foregroundStyle(Color.steps) }
                if saved { Button("Remove the key", role: .destructive) { KeyBox.set("", p); saved = false } }
            } footer: { Text("The key is kept in your iPhone's Keychain. Do not share it with anyone.") }
        }
        .navigationTitle("Photo calories").navigationBarTitleDisplayMode(.inline)
        .onAppear { saved = !(KeyBox.get(p) ?? "").isEmpty }
        .onChange(of: p) { _, n in saved = !(KeyBox.get(n) ?? "").isEmpty; key = "" }
    }
}
