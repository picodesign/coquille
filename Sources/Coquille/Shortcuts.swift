import AppKit
import Carbon

// MARK: - Raccourcis (personnalisables)

struct Key: Equatable {
    var code: Int
    var mods: Int = 0          // modificateurs Carbon (raccourci global uniquement)
    var label: String
}

enum Slot: String, CaseIterable {
    case global, insert, copy, mode, compare, regenerate

    var title: String {
        switch self {
        case .global: return L("Raccourci global")
        case .insert: return L("Insérer la correction")
        case .copy: return L("Copier")
        case .mode: return L("Changer de mode")
        case .compare: return L("Comparer avant et après")
        case .regenerate: return L("Refaire")
        }
    }
    var fallback: Key {
        switch self {
        case .global: return Key(code: 50, mods: controlKey, label: "⌃" + (Layout.character(50) ?? "`").uppercased())
        case .insert: return letter("v", 9)
        case .copy: return letter("c", 8)
        case .mode: return Key(code: 48, label: "⇥")
        case .compare: return letter("a", 0)
        case .regenerate: return letter("r", 15)
        }
    }
    /// Une touche désignée par sa lettre, là où le clavier la place.
    private func letter(_ l: String, _ qwerty: Int) -> Key { Key(code: Layout.code(for: l, fallback: qwerty), label: l.uppercased()) }
}

@MainActor
final class Shortcuts: ObservableObject {
    static let shared = Shortcuts()
    @Published private(set) var keys: [Slot: Key] = [:]
    @Published var recording: Slot?
    @Published var error: String?

    init() {
        let d = UserDefaults.standard
        for s in Slot.allCases {
            if let label = d.string(forKey: "key.\(s.rawValue).label") {
                keys[s] = Key(code: d.integer(forKey: "key.\(s.rawValue).code"),
                              mods: d.integer(forKey: "key.\(s.rawValue).mods"), label: label)
            } else { keys[s] = s.fallback }
        }
    }
    subscript(s: Slot) -> Key { keys[s] ?? s.fallback }

    func set(_ s: Slot, _ k: Key) {
        keys[s] = k
        let d = UserDefaults.standard
        d.set(k.code, forKey: "key.\(s.rawValue).code")
        d.set(k.mods, forKey: "key.\(s.rawValue).mods")
        d.set(k.label, forKey: "key.\(s.rawValue).label")
    }
    func reset() { for s in Slot.allCases { set(s, s.fallback) } }
}

func keyName(_ e: NSEvent) -> String {
    let special: [UInt16: String] = [
        36: "↩", 76: "↩", 48: "⇥", 49: L("Espace"), 51: "⌫", 53: "Esc",
        123: "←", 124: "→", 125: "↓", 126: "↑",
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6",
        98: "F7", 100: "F8", 101: "F9", 109: "F10", 103: "F11", 111: "F12"]
    if let n = special[e.keyCode] { return n }
    return (e.characters(byApplyingModifiers: []) ?? e.charactersIgnoringModifiers ?? "?").uppercased()
}
