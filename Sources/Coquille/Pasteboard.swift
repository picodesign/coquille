import AppKit

// MARK: - Presse-papiers & clavier

enum Pasteboard {
    static let pb = NSPasteboard.general

    static func snapshot() -> [NSPasteboardItem] {
        (pb.pasteboardItems ?? []).map { item in
            let copy = NSPasteboardItem()
            for t in item.types { if let d = item.data(forType: t) { copy.setData(d, forType: t) } }
            return copy
        }
    }
    static func restore(_ items: [NSPasteboardItem]) {
        pb.clearContents()
        if !items.isEmpty { pb.writeObjects(items) }
    }
    static func set(_ s: String) {
        pb.clearContents()
        pb.setString(s, forType: .string)
    }
    /// ⌘C et ⌘V dans l’app au premier plan. Les lettres n’ont pas la même place sur tous les claviers (Dvorak, Bépo).
    @MainActor static func copy() { cmd(CGKeyCode(Layout.code(for: "c", fallback: 8, command: true))) }
    @MainActor static func paste() { cmd(CGKeyCode(Layout.code(for: "v", fallback: 9, command: true))) }

    private static func cmd(_ key: CGKeyCode) {
        let src = CGEventSource(stateID: .combinedSessionState)
        let down = CGEvent(keyboardEventSource: src, virtualKey: key, keyDown: true)
        let up = CGEvent(keyboardEventSource: src, virtualKey: key, keyDown: false)
        down?.flags = .maskCommand
        up?.flags = .maskCommand
        down?.post(tap: .cghidEventTap)
        up?.post(tap: .cghidEventTap)
    }
}
