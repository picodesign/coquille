import SwiftUI

/// Secteur qui s’ouvre de gauche à droite autour du point de convergence des rayons : la coquille se déploie.
struct Fan: Shape {
    var open: Double
    var animatableData: Double { get { open } set { open = newValue } }
    func path(in r: CGRect) -> Path {
        let o = CGPoint(x: r.midX, y: r.minY + r.height * 0.884)
        var p = Path()
        p.addRect(CGRect(x: r.minX, y: o.y, width: r.width, height: r.maxY - o.y))   // le socle reste visible
        p.move(to: o)
        p.addArc(center: o, radius: r.width, startAngle: .degrees(180), endAngle: .degrees(180 + 180 * open), clockwise: false)
        p.closeSubpath()
        return p
    }
}

/// Logotype : l’emblème et « Coquille » en Rubik Bold, approches réglées à la main.
struct Logotype: View {
    var size: CGFloat = 15
    var loading = false
    var frozen: Double? = nil                 // fige l’animation (captures)
    static let kern: [CGFloat] = [-21, -12, -4, 0, 0, 0, -6, 0]   // millièmes de cadratin, après chaque lettre

    var word: AttributedString {
        var out = AttributedString()
        for (ch, k) in zip("Coquille", Logotype.kern) {
            var a = AttributedString(String(ch)); a.kern = k * size / 1000; out += a
        }
        return out
    }
    func emblem(_ open: Double) -> some View {
        // rayon = graisse du fût ; écart = deux rayons ; l’emblème pose sur la ligne de base
        ZStack {
            Coquille().fill(Brand.blue.opacity(0.22))
            Coquille().fill(Brand.blue).mask(Fan(open: open))
        }
        .frame(width: size * 0.78 * Coquille.ratio, height: size * 0.78)
    }
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: size * 0.3) {
            if loading {
                if let frozen { emblem(frozen) } else {
                    TimelineView(.animation) { ctx in
                        let t = ctx.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.4) / 1.4
                        let p = min(t / 0.65, 1)
                        emblem(1 - pow(1 - p, 3))
                    }
                }
            } else { emblem(1) }
            Text(word).font(Brand.title(size))
        }
    }
}
