import SwiftUI

enum PathReader {
    /// Reads "M x y C x1 y1 x2 y2 x y L x y Z" with absolute points.
    static func path(_ d: String) -> Path {
        var p = Path()
        let parts = d.split(separator: " ").map(String.init)
        var i = 0
        func number() -> CGFloat {
            defer { i += 1 }
            guard i < parts.count else { return 0 }
            return CGFloat(Double(parts[i]) ?? 0)
        }
        func point() -> CGPoint { let x = number(); let y = number(); return CGPoint(x: x, y: y) }
        while i < parts.count {
            let s = parts[i]
            guard let c = s.first else { i += 1; continue }
            if c == "Z" { p.closeSubpath(); i += 1; continue }
            // The letter is joined to its first number, such as "M100".
            let first = CGFloat(Double(s.dropFirst()) ?? 0)
            i += 1
            let start = CGPoint(x: first, y: number())
            switch c {
            case "M": p.move(to: start)
            case "L": p.addLine(to: start)
            case "C": let b = point(); let end = point(); p.addCurve(to: end, control1: start, control2: b)
            default: break
            }
        }
        return p
    }
    static let mirror = CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: BodyShapes.width, ty: 0)
    static let silhouette = BodyShapes.silhouette.map(path)
    static let front = BodyShapes.front.map { ($0.0, path($0.1)) }
    static let back = BodyShapes.back.map { ($0.0, path($0.1)) }
}

struct BodyMap: View {
    var back = false
    /// The tier of each trained muscle. A muscle that is missing stays grey.
    var tiers: [Muscle: Tier]
    var selected: Muscle?
    var skin = Color(hex: 0x2A303D)
    var empty = Color(hex: 0x434B5B)

    var body: some View {
        Canvas { ctx, size in
            let k = min(size.width / BodyShapes.width, size.height / BodyShapes.height)
            ctx.translateBy(x: (size.width - BodyShapes.width * k) / 2, y: (size.height - BodyShapes.height * k) / 2)
            ctx.scaleBy(x: k, y: k)
            func both(_ p: Path, _ c: Color) {
                ctx.fill(p, with: .color(c))
                ctx.fill(p.applying(PathReader.mirror), with: .color(c))
            }
            for p in PathReader.silhouette { both(p, skin) }
            for (m, p) in back ? PathReader.back : PathReader.front {
                let c = tiers[m]?.color ?? empty
                both(p, selected == nil || selected == m ? c : c.opacity(0.3))
            }
        }
        .aspectRatio(BodyShapes.width / BodyShapes.height, contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel(back ? "Muscle ranks, back" : "Muscle ranks, front")
        .accessibilityValue(tiers.map { "\($0.key.name) \($0.value.name)" }.sorted().joined(separator: ", "))
    }

    /// The muscle under a tap, for a map of this size.
    static func hit(_ at: CGPoint, in size: CGSize, back: Bool) -> Muscle? {
        let k = min(size.width / BodyShapes.width, size.height / BodyShapes.height)
        guard k > 0 else { return nil }
        let p = CGPoint(x: (at.x - (size.width - BodyShapes.width * k) / 2) / k, y: (at.y - (size.height - BodyShapes.height * k) / 2) / k)
        let q = p.applying(PathReader.mirror)
        return (back ? PathReader.back : PathReader.front).first { $0.1.contains(p) || $0.1.contains(q) }?.0
    }
}
