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
    /// Envoie Cmd+<touche> à l’app au premier plan (8 = C, 9 = V).
    static func cmd(_ key: CGKeyCode) {
        let src = CGEventSource(stateID: .combinedSessionState)
        let down = CGEvent(keyboardEventSource: src, virtualKey: key, keyDown: true)
        let up = CGEvent(keyboardEventSource: src, virtualKey: key, keyDown: false)
        down?.flags = .maskCommand
        up?.flags = .maskCommand
        down?.post(tap: .cghidEventTap)
        up?.post(tap: .cghidEventTap)
    }
}
