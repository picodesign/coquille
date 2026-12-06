import SwiftUI

// MARK: - Touches de clavier

/// Un raccourci dessiné comme des touches : une touche par capuchon, modificateurs dans l’ordre d’Apple (⌃⌥⇧⌘).
struct Keys: View {
    enum Tone { case plain, action }
    let label: String
    var size: CGFloat = 18            // hauteur d’une touche
    var tone: Tone = .plain

    /// « ⌃⌥C » → [« ⌃ », « ⌥ », « C »] ; « Esc », « F5 », « Espace » restent entiers.
    static func parts(_ label: String) -> [String] {
        var mods: [String] = [], rest = label
        while let f = rest.first, "⌃⌥⇧⌘".contains(f), rest.count > 1 { mods.append(String(f)); rest.removeFirst() }
        return mods + [rest]
    }
    /// Les signes du clavier Mac existent en SF Symbols : dessin plus net que le caractère.
    static let symbols: [String: String] = [
        "⌃": "control", "⌥": "option", "⇧": "shift", "⌘": "command", "↩": "return",
        "⇥": "arrow.right.to.line", "⌫": "delete.left", "←": "arrow.left", "→": "arrow.right", "↑": "arrow.up", "↓": "arrow.down"]

    var body: some View {
        HStack(spacing: size * 0.17) {
            ForEach(Array(Keys.parts(label).enumerated()), id: \.offset) { _, k in cap(k) }
        }
    }

    /// Un capuchon aux couleurs du système : il suit le clair, le sombre et le verre sans teinte propre.
    func cap(_ k: String) -> some View {
        let r = size * 0.28
        return Group {
            if let s = Keys.symbols[k] { Image(systemName: s).font(.system(size: size * 0.5, weight: .semibold)) }
            else { Text(k).font(.system(size: size * (k.count > 1 ? 0.5 : 0.58), weight: .semibold, design: k.count > 1 ? .default : .rounded)) }
        }
        .foregroundStyle(tone == .action ? AnyShapeStyle(.white) : AnyShapeStyle(Color.primary.opacity(0.72)))
        .padding(.horizontal, size * 0.28).frame(minWidth: size, minHeight: size)
        .background {
            if tone == .action { RoundedRectangle(cornerRadius: r, style: .continuous).fill(.white.opacity(0.2)) }
            else {
                RoundedRectangle(cornerRadius: r, style: .continuous).fill(Color.primary.opacity(0.07))
                RoundedRectangle(cornerRadius: r, style: .continuous).strokeBorder(Color.primary.opacity(0.14))
            }
        }
    }
}
