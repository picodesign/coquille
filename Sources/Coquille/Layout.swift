import Carbon
import Foundation

// MARK: - Disposition du clavier

/// Un code de touche désigne une place sur le clavier, pas une lettre : la touche 0 écrit « A » en QWERTY et « Q » en AZERTY.
/// On demande donc à la disposition active où se trouve chaque lettre. À appeler sur le fil principal.
enum Layout {
    /// Ce qu’écrit une touche, ou nil si la disposition ne le dit pas. `command` : avec ⌘ enfoncée (certaines dispositions changent alors).
    static func character(_ code: Int, command: Bool = false) -> String? {
        guard let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
              let ptr = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(ptr).takeUnretainedValue() as Data
        let mods = command ? UInt32(cmdKey >> 8) & 0xFF : 0
        var dead: UInt32 = 0, length = 0
        var chars = [UniChar](repeating: 0, count: 4)
        let err = data.withUnsafeBytes { raw -> OSStatus in
            guard let layout = raw.bindMemory(to: UCKeyboardLayout.self).baseAddress else { return OSStatus(paramErr) }
            return UCKeyTranslate(layout, UInt16(code), UInt16(kUCKeyActionDisplay), mods, UInt32(LMGetKbdType()),
                                  OptionBits(1 << kUCKeyTranslateNoDeadKeysBit), &dead, chars.count, &length, &chars)
        }
        guard err == noErr, length > 0 else { return nil }
        let s = String(utf16CodeUnits: chars, count: length)
        return s.trimmingCharacters(in: .whitespacesAndNewlines.union(.controlCharacters)).isEmpty ? nil : s
    }

    /// La touche qui écrit cette lettre, ou `fallback` (sa place en QWERTY) si on ne la trouve pas.
    static func code(for letter: String, fallback: Int, command: Bool = false) -> Int {
        // La place habituelle d’abord : c’est la bonne sur la plupart des claviers
        ([fallback] + Array(0..<51)).first { character($0, command: command)?.lowercased() == letter } ?? fallback
    }
}
