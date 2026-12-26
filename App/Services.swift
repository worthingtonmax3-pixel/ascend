import CoreMotion
import Security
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

/// The photo key stays in the iPhone's Keychain. It is not in the backup file.
enum KeyBox {
    private static func query(_ p: AIProvider) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "ascend.photo", kSecAttrAccount as String: p.rawValue]
    }
    static func get(_ p: AIProvider) -> String? {
        var q = query(p)
        q[kSecReturnData as String] = true
        var out: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
        return String(data: d, encoding: .utf8)
    }
    @discardableResult static func set(_ key: String, _ p: AIProvider) -> Bool {
        SecItemDelete(query(p) as CFDictionary)
        let k = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !k.isEmpty else { return true }
        var q = query(p)
        q[kSecValueData as String] = Data(k.utf8)
        q[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(q as CFDictionary, nil) == errSecSuccess
    }
}

enum FoodScanner {
    static func run(_ provider: AIProvider, text: String, image: UIImage?) async throws -> FoodGuess {
        guard let key = KeyBox.get(provider), !key.isEmpty else { throw FoodAIError.noKey }
        let jpeg = image.flatMap { shrink($0, to: 1024).jpegData(compressionQuality: 0.8) }
        let request = try FoodAI.request(provider, key: key, text: text, jpeg: jpeg)
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            return try FoodAI.read(provider, status: (response as? HTTPURLResponse)?.statusCode ?? 0, data: data)
        } catch let e as URLError {
            if e.code == .cancelled { throw CancellationError() }
            throw FoodAIError.offline
        }
    }

    /// A smaller picture costs less, and drawing it again drops the place and time it was taken.
    static func shrink(_ image: UIImage, to side: CGFloat) -> UIImage {
        let k = min(1, side / max(image.size.width, image.size.height, 1))
        let size = CGSize(width: image.size.width * k, height: image.size.height * k)
        let f = UIGraphicsImageRendererFormat()
        f.scale = 1
        return UIGraphicsImageRenderer(size: size, format: f).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
    }
}

struct CameraPicker: UIViewControllerRepresentable {
    var done: (UIImage?) -> Void
    static var available: Bool { UIImagePickerController.isSourceTypeAvailable(.camera) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let c = UIImagePickerController()
        c.sourceType = .camera
        c.delegate = context.coordinator
        return c
    }
    func updateUIViewController(_ c: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(done) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let done: (UIImage?) -> Void
        init(_ done: @escaping (UIImage?) -> Void) { self.done = done }
        func imagePickerController(_ p: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            done(info[.originalImage] as? UIImage)
        }
        func imagePickerControllerDidCancel(_ p: UIImagePickerController) { done(nil) }
    }
}

enum Haptic {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func win() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
}
