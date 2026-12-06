// Coquille : corrige le texte sélectionné dans n’importe quelle app, depuis la barre des menus.
// Raccourci global (⌃` par défaut) → copie la sélection → relit → ↩ pour remplacer.

import AppKit

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.run()
}
