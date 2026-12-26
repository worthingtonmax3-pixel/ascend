import CoreMotion
import SwiftUI
import WidgetKit

struct Entry: TimelineEntry {
    var date: Date
    var data: Snapshot
}

struct Provider: TimelineProvider {
    private static let pedometer = CMPedometer()

    static var sample: Snapshot {
        var s = Snapshot()
        s.day = DayKey.day(Date()); s.month = DayKey.month(Date())
        s.score = 0.61
        s.muscles = ["chest": 4, "frontDelts": 3, "sideDelts": 2, "biceps": 3, "triceps": 4, "abs": 2, "quads": 5, "lats": 4, "traps": 3, "glutes": 5, "hamstrings": 4, "calves": 1, "midBack": 3, "forearms": 2]
        s.steps = 6240; s.kcal = 1720; s.protein = 118; s.questsDone = 3; s.streak = 6; s.income = 1850; s.spent = 420; s.incomeGoal = 2500
        return s
    }

    func placeholder(in context: Context) -> Entry { Entry(date: Date(), data: Self.sample) }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        let saved = Snapshot.load()?.fresh(at: Date())
        completion(Entry(date: Date(), data: saved ?? (context.isPreview ? Self.sample : Snapshot())))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let now = Date()
        let base = (Snapshot.load() ?? Snapshot()).fresh(at: now)
        liveSteps(now) { steps in
            var s = base
            if let steps { s.steps = max(s.steps, steps) }
            let midnight = Calendar.current.startOfDay(for: Calendar.current.date(byAdding: .day, value: 1, to: now)!)
            let entries = [Entry(date: now, data: s), Entry(date: midnight, data: s.fresh(at: midnight))]
            completion(Timeline(entries: entries, policy: .after(min(now.addingTimeInterval(30 * 60), midnight))))
        }
    }

    /// Asks the phone for today's steps, if the app already has permission. Else the number from the app is used.
    private func liveSteps(_ now: Date, _ done: @escaping (Int?) -> Void) {
        guard CMPedometer.isStepCountingAvailable(), CMPedometer.authorizationStatus() == .authorized else { return done(nil) }
        Self.pedometer.queryPedometerData(from: Calendar.current.startOfDay(for: now), to: now) { d, _ in
            done(d?.numberOfSteps.intValue)
        }
    }
}

private extension View {
    func ground() -> some View { containerBackground(Color.ground, for: .widget) }
}

struct RankEntryView: View {
    @Environment(\.widgetFamily) private var family
    var s: Snapshot
    var body: some View {
        Group {
            switch family {
            case .accessoryCircular:
                Gauge(value: Double(s.rank.lp), in: 0...100) { Text("LP") } currentValueLabel: { Text("\(s.rank.lp)") }
                    .gaugeStyle(.accessoryCircular)
            case .accessoryRectangular:
                VStack(alignment: .leading) {
                    Text(s.rank.tier.name).font(.headline).widgetAccentable()
                    Text("\(s.rank.lp) LP")
                    Text("\(s.week) of \(s.weekGoal) workouts")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            default: RankWidgetView(s: s, wide: family == .systemMedium)
            }
        }
        .widgetURL(URL(string: "ascend://ranks"))
        .ground()
    }
}

struct RankWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "rank", provider: Provider()) { RankEntryView(s: $0.data) }
            .configurationDisplayName("Rank").description("Your overall rank and muscle map.")
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}

struct TodayEntryView: View {
    @Environment(\.widgetFamily) private var family
    var s: Snapshot
    var body: some View {
        TodayWidgetView(s: s, wide: family == .systemMedium).widgetURL(URL(string: "ascend://today")).ground()
    }
}

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "today", provider: Provider()) { TodayEntryView(s: $0.data) }
            .configurationDisplayName("Today").description("Calories, protein and steps.")
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct NumberEntryView: View {
    @Environment(\.widgetFamily) private var family
    var title: String, value: Double, goal: Double, color: Color, icon: String, url: String
    var body: some View {
        Group {
            if family == .accessoryCircular {
                Gauge(value: min(value / max(goal, 1), 1)) { Image(systemName: icon) } currentValueLabel: {
                    Text(value.formatted(.number.notation(.compactName)))
                }
                .gaugeStyle(.accessoryCircular)
            } else {
                NumberWidgetView(title: title, value: value, goal: goal, color: color, icon: icon)
            }
        }
        .widgetURL(URL(string: url))
        .ground()
    }
}

struct CaloriesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "calories", provider: Provider()) {
            NumberEntryView(title: "Calories", value: $0.data.kcal, goal: Double($0.data.kcalGoal), color: .kcal, icon: "flame.fill", url: "ascend://food")
        }
        .configurationDisplayName("Calories").description("Eaten today, and what is left.")
        .supportedFamilies([.systemSmall, .accessoryCircular])
    }
}

struct StepsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "steps", provider: Provider()) {
            NumberEntryView(title: "Steps", value: Double($0.data.steps), goal: Double($0.data.stepGoal), color: .steps, icon: "figure.walk", url: "ascend://today")
        }
        .configurationDisplayName("Steps").description("Steps today.")
        .supportedFamilies([.systemSmall, .accessoryCircular])
    }
}

struct IncomeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "income", provider: Provider()) {
            IncomeWidgetView(s: $0.data).widgetURL(URL(string: "ascend://money")).ground()
        }
        .configurationDisplayName("Income").description("What you made this month.")
        .supportedFamilies([.systemSmall])
    }
}

struct StreakWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "streak", provider: Provider()) {
            StreakWidgetView(s: $0.data).widgetURL(URL(string: "ascend://today")).ground()
        }
        .configurationDisplayName("Streak").description("Days locked in, and today's goals.")
        .supportedFamilies([.systemSmall])
    }
}

@main
struct AscendWidgetBundle: WidgetBundle {
    var body: some Widget {
        RankWidget()
        TodayWidget()
        CaloriesWidget()
        StepsWidget()
        IncomeWidget()
        StreakWidget()
    }
}
