import SwiftUI

struct Hexagon: Shape {
    var inset: CGFloat = 0
    func path(in r: CGRect) -> Path {
        let c = CGPoint(x: r.midX, y: r.midY)
        let radius = min(r.width / 1.732, r.height / 2) - inset
        var p = Path()
        for i in 0..<6 {
            let a = CGFloat(i) * .pi / 3 - .pi / 2
            let pt = CGPoint(x: c.x + radius * cos(a), y: c.y + radius * sin(a))
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}

/// One rank badge. Higher tiers grow more feathers, and the mark in the middle changes.
struct Emblem: View {
    var tier: Tier
    var feathers: Int { max(0, tier.rawValue - 1) / 2 + (tier.rawValue >= 2 ? 1 : 0) }

    private var mark: String {
        switch tier {
        case .wood: return "leaf.fill"
        case .bronze: return "chevron.up"
        case .silver: return "chevron.up.2"
        case .gold: return "star.fill"
        case .platinum: return "shield.fill"
        case .diamond: return "diamond.fill"
        case .champion: return "crown.fill"
        case .titan: return "flame.fill"
        case .olympian: return "bolt.fill"
        }
    }

    var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)
            ZStack {
                Canvas { ctx, size in
                    let c = CGPoint(x: size.width / 2, y: size.height / 2)
                    for i in 0..<feathers {
                        let f = CGFloat(i)
                        // Each feather is a blade that leaves the hexagon and turns up.
                        let y = c.y + s * (0.17 - f * 0.115)
                        let long = s * (0.31 + f * 0.05)
                        var p = Path()
                        p.move(to: CGPoint(x: c.x + s * 0.2, y: y))
                        p.addQuadCurve(to: CGPoint(x: c.x + s * 0.14 + long, y: y - s * (0.13 + f * 0.035)),
                                       control: CGPoint(x: c.x + s * 0.1 + long, y: y + s * 0.02))
                        p.addQuadCurve(to: CGPoint(x: c.x + s * 0.2, y: y + s * 0.095),
                                       control: CGPoint(x: c.x + s * 0.12 + long, y: y + s * 0.1))
                        p.closeSubpath()
                        let shade = GraphicsContext.Shading.linearGradient(
                            Gradient(colors: [tier.dark, tier.color]),
                            startPoint: CGPoint(x: c.x + s * 0.2, y: y), endPoint: CGPoint(x: c.x + s * 0.5, y: y - s * 0.1))
                        ctx.fill(p, with: shade)
                        ctx.fill(p.applying(CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: size.width, ty: 0)),
                                 with: .linearGradient(Gradient(colors: [tier.dark, tier.color]),
                                                       startPoint: CGPoint(x: c.x - s * 0.2, y: y), endPoint: CGPoint(x: c.x - s * 0.5, y: y - s * 0.1)))
                    }
                }
                Hexagon().fill(LinearGradient(colors: [tier.color, tier.dark], startPoint: .top, endPoint: .bottom))
                    .frame(width: s * 0.66, height: s * 0.66)
                Hexagon().fill(LinearGradient(colors: [tier.dark, tier.color.opacity(0.75)], startPoint: .top, endPoint: .bottom))
                    .frame(width: s * 0.53, height: s * 0.53)
                Image(systemName: mark)
                    .font(.system(size: s * 0.21, weight: .black))
                    .foregroundStyle(.white)
            }
            .frame(width: g.size.width, height: g.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel("\(tier.name) rank")
    }
}
