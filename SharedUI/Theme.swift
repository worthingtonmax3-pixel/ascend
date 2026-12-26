import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }
    static let ground = Color(hex: 0x0C0E13)
    static let card = Color(hex: 0x171A22)
    static let raised = Color(hex: 0x232833)
    static let dim = Color(hex: 0x9AA3B2)
    static let kcal = Color(hex: 0xFF8A4C)
    static let steps = Color(hex: 0x4CC38A)
    static let protein = Color(hex: 0x5B8DF6)
    static let money = Color(hex: 0xE6B93D)
    static let bad = Color(hex: 0xE5484D)
}

extension Tier {
    var color: Color { Color(hex: [0xA87B53, 0xC9824F, 0xB4BFCC, 0xE6B93D, 0x3FC1A5, 0x5B8DF6, 0xB469F0, 0xE5484D, 0x7CE3F5][rawValue]) }
    var dark: Color { Color(hex: [0x4B3422, 0x5E3418, 0x4C5563, 0x6E500C, 0x12574A, 0x1E3C86, 0x51217A, 0x6B1518, 0x1C6A86][rawValue]) }
}

extension Font {
    /// Wide, heavy numbers and titles: the app's own voice.
    static func wide(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font { .system(size: size, weight: weight).width(.expanded) }
}

struct Ring: View {
    var progress: Double
    var color: Color
    var line: CGFloat = 9
    var body: some View {
        ZStack {
            Circle().stroke(color.opacity(0.18), lineWidth: line)
            Circle().trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(color, style: StrokeStyle(lineWidth: line, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .padding(line / 2)
    }
}

struct Bar: View {
    var progress: Double
    var color: Color
    var height: CGFloat = 8
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(color.opacity(0.18))
                Capsule().fill(color).frame(width: progress <= 0 ? 0 : max(height, g.size.width * min(progress, 1)))
            }
        }
        .frame(height: height)
    }
}
