import SwiftUI

// MARK: - Animations

enum Motion {
    static let reveal = Animation.spring(response: 0.5, dampingFraction: 0.86)
}

/// Apparition « blur reveal » : le contenu arrive flou, transparent et légèrement décalé, puis se pose.
struct BlurReveal: ViewModifier {
    let hidden: Bool
    func body(content: Content) -> some View {
        content.blur(radius: hidden ? 10 : 0).opacity(hidden ? 0 : 1).offset(y: hidden ? 8 : 0)
    }
}
extension AnyTransition {
    static var blurReveal: AnyTransition {
        .asymmetric(insertion: .modifier(active: BlurReveal(hidden: true), identity: BlurReveal(hidden: false)),
                    removal: .opacity)
    }
}

/// Entrée en cascade : chaque bloc arrive l’un après l’autre, jamais tous sur la même image.
struct Stagger: ViewModifier {
    let on: Bool
    let index: Int
    func body(content: Content) -> some View {
        content.opacity(on ? 1 : 0).offset(y: on ? 0 : 6)
            .animation(on ? .spring(response: 0.38, dampingFraction: 0.82).delay(Double(index) * 0.05) : nil, value: on)
    }
}

/// Pendant la relecture : le texte d’origine, estompé, balayé par un reflet.
struct Shimmer: View {
    let text: String
    var body: some View {
        TimelineView(.animation) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.5) / 1.5
            let base = Text(text).font(Brand.text(16)).lineSpacing(6).lineLimit(10)
                .frame(maxWidth: .infinity, alignment: .leading)
            base.foregroundStyle(Color.primary.opacity(0.32))
                .overlay(base.foregroundStyle(Color.primary).mask(
                    GeometryReader { g in
                        LinearGradient(colors: [.clear, .white, .clear], startPoint: .leading, endPoint: .trailing)
                            .frame(width: g.size.width * 0.5)
                            .offset(x: -g.size.width * 0.5 + g.size.width * 1.5 * t)
                    }))
        }
    }
}
