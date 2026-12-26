import CoreMotion
import SwiftUI
import UIKit

/// Reads steps from the phone's motion chip. iOS keeps 7 days, so each launch copies them into the log.
@MainActor
final class StepService: ObservableObject {
    enum State { case unknown, on, denied, unavailable }
    @Published private(set) var state: State = .unknown
    private let pedometer = CMPedometer()
    private var liveDay: String?

    init() { refresh() }

    func refresh() {
        guard CMPedometer.isStepCountingAvailable() else { state = .unavailable; return }
        switch CMPedometer.authorizationStatus() {
        case .authorized: state = .on
        case .denied, .restricted: state = .denied
        default: state = .unknown
        }
    }

    /// The first call shows the iOS permission question.
    func sync(_ store: Store) async {
        guard !store.demo else { state = .on; return }
        refresh()
        guard state != .unavailable, state != .denied else { return }
        let cal = Calendar.current
        let now = Date()
        for back in 0..<7 {
            guard let day = cal.date(byAdding: .day, value: -back, to: now) else { continue }
            let from = cal.startOfDay(for: day)
            let to = back == 0 ? now : cal.date(byAdding: .day, value: 1, to: from)!
            if let n = await query(from, to) { save(n, DayKey.day(day), store) }
        }
        refresh()
        let today = DayKey.day(now)
        guard state == .on, liveDay != today else { return }
        liveDay = today
        pedometer.stopUpdates()
        pedometer.startUpdates(from: cal.startOfDay(for: now)) { [weak self, weak store] d, _ in
            guard let n = d?.numberOfSteps.intValue else { return }
            Task { @MainActor in
                guard let self, let store, self.liveDay == today, DayKey.day(Date()) == today else { return }
                self.save(n, today, store)
            }
        }
    }

    private func save(_ n: Int, _ day: String, _ store: Store) {
        if n > store.data.steps[day] ?? 0 { store.data.steps[day] = n }
    }

    private func query(_ from: Date, _ to: Date) async -> Int? {
        await withCheckedContinuation { c in
            pedometer.queryPedometerData(from: from, to: to) { d, _ in c.resume(returning: d?.numberOfSteps.intValue) }
        }
    }
}

enum Haptic {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func win() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
}
