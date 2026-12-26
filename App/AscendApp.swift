import SwiftUI

enum AppTab: String, CaseIterable, Hashable { case today, train, ranks, food, money }

@main
struct AscendApp: App {
    @StateObject private var store = Store()
    @StateObject private var steps = StepService()
    @Environment(\.scenePhase) private var phase

    init() {
        let a = UINavigationBarAppearance()
        a.configureWithTransparentBackground()
        a.backgroundColor = UIColor(Color.ground)
        UINavigationBar.appearance().standardAppearance = a
        UINavigationBar.appearance().scrollEdgeAppearance = a
    }

    var body: some Scene {
        WindowGroup {
            Root()
                .environmentObject(store)
                .environmentObject(steps)
                .preferredColorScheme(.dark)
                .tint(store.stats.overall.tier.color)
        }
        .onChange(of: phase) { _, new in
            if new == .active {
                store.applyRecurring()
                store.flush()
                if store.profile.onboarded { Task { await steps.sync(store) } }
            } else if new == .background { store.flush() }
        }
    }
}

struct Root: View {
    @EnvironmentObject private var store: Store
    @State private var tab: AppTab = {
        #if DEBUG
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-tab"), i + 1 < a.count, let t = AppTab(rawValue: a[i + 1]) { return t }
        #endif
        return .today
    }()
    @State private var finished: Store.Finish?

    var body: some View {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-widgets") { WidgetGallery() } else { main }
        #else
        main
        #endif
    }

    @ViewBuilder private var main: some View {
        if store.profile.onboarded {
            TabView(selection: $tab) {
                TodayView(tab: $tab).tabItem { Label("Today", systemImage: "checklist") }.tag(AppTab.today)
                TrainView(finished: $finished).tabItem { Label("Train", systemImage: "dumbbell.fill") }.tag(AppTab.train)
                RanksView().tabItem { Label("Ranks", systemImage: "shield.lefthalf.filled") }.tag(AppTab.ranks)
                FoodView().tabItem { Label("Food", systemImage: "fork.knife") }.tag(AppTab.food)
                MoneyView().tabItem { Label("Money", systemImage: "banknote.fill") }.tag(AppTab.money)
            }
            .onOpenURL { if let t = AppTab(rawValue: $0.host() ?? "") { tab = t } }
            .sheet(item: $finished) { FinishView(result: $0) }
            .alert("Something went wrong", isPresented: Binding(get: { store.loadProblem != nil }, set: { if !$0 { store.loadProblem = nil } })) {
                Button("OK") {}
            } message: { Text(store.loadProblem ?? "") }
        } else {
            WelcomeView()
        }
    }
}

#if DEBUG
/// Shows the widgets at their real sizes, for the test pictures.
struct WidgetGallery: View {
    @EnvironmentObject private var store: Store
    var body: some View {
        let s = Snapshot(store.data, stats: store.stats)
        VStack(spacing: 14) {
            box(338, RankWidgetView(s: s, wide: true))
            HStack(spacing: 14) { box(162, RankWidgetView(s: s, wide: false)); box(162, StreakWidgetView(s: s)) }
            box(338, TodayWidgetView(s: s, wide: true))
            HStack(spacing: 14) {
                box(162, NumberWidgetView(title: "Calories", value: s.kcal, goal: Double(s.kcalGoal), color: .kcal, icon: "flame.fill"))
                box(162, IncomeWidgetView(s: s))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(hex: 0x39424F))
    }
    private func box(_ w: CGFloat, _ v: some View) -> some View {
        v.padding(16).frame(width: w, height: 162).background(Color.ground, in: RoundedRectangle(cornerRadius: 24))
    }
}
#endif
