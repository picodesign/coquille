import AppKit
import SwiftUI

// MARK: - Planches de contrôle : rend chaque état en PNG, sans lancer l’app

@MainActor
enum Snapshot {
    static let original = "je vous envoi le dossier demain matin pouvez vous me confirmé la reception ? Sa serait bien qu'on se voit avant jeudi pour en parlé."
    static let corrected = "Je vous envoie le dossier demain matin, pouvez-vous me confirmer la réception ? Ça serait bien qu'on se voie avant jeudi pour en parler."
    static let rephrased = "Je vous envoie le dossier demain matin. Pouvez-vous m'en confirmer la réception ? Ce serait bien de se voir avant jeudi pour en discuter."

    static func session(_ phase: Session.Phase, mode: Mode = .corriger, original text: String? = nil) -> Session {
        let s = Session()
        s.phase = phase; s.mode = mode; s.appName = "Mail"; s.original = text ?? original; s.shown = true
        return s
    }

    static func cell<V: View>(_ label: String, _ view: V) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(label).font(.system(size: 11, design: .monospaced)).foregroundStyle(Brand.muted)
            view.fixedSize(horizontal: false, vertical: true)
                .shadow(color: .black.opacity(0.18), radius: 18, y: 8)
        }
    }

    static func run(dir: String) {
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        Keychain.enabled = false; EngineModel.shared.live = false
        if CommandLine.arguments.contains("--accueil") { accueil(dir: dir); return }
        let done = Session.Phase.done(corrected)
        func panel(_ s: Session, frozen: Double? = nil) -> PanelView { PanelView(s: s, frozen: frozen, plate: true) }
        let compared = session(done); compared.compare = true
        let asked = session(done)
        asked.why = Why(old: "confirmé", new: "confirmer", text: "Après « pouvez-vous me », le verbe est à l’infinitif. Remplace-le par « vendre » : on dit « pouvez-vous me vendre », pas « vendu », donc « confirmer ».\nSource : Bescherelle, La grammaire pour tous, « Participe passé en -é ou infinitif en -er »")
        let asking = session(done); asking.why = Why(old: "Sa", new: "Ça")
        let etats = VStack(alignment: .leading, spacing: 34) {
            cell("Relecture en cours : la coquille se déploie", panel(session(.loading), frozen: 0.55))
            cell("Corrigé", panel(session(done)))
            cell("Comparer : les fautes restent, barrées", panel(compared))
            cell("Rien à corriger", panel(session(.done("Merci pour ton retour, on en parle demain."), original: "Merci pour ton retour, on en parle demain.")))
            cell("Reformuler", panel(session(.done(rephrased), mode: .reformuler)))
        }
        let pourquoi = VStack(alignment: .leading, spacing: 34) {
            cell("Clic sur un mot bleu : la règle arrive", panel(asking))
            cell("La règle et sa source", panel(asked))
        }
        let messages = VStack(alignment: .leading, spacing: 34) {
            cell("Erreur", panel(session(.failed("Claude Code n’a pas répondu. Vérifie ta connexion, puis réessaie."))))
            cell("Pas de sélection", panel(session(.empty)))
            cell("Autorisation manquante", panel(session(.needsAccess)))
            cell("Autorisation accordée", panel(session(.notice(L("Sélectionne ton texte, puis rappelle Coquille")))))
        }
        for dark in [false, true] {
            let k = dark ? "sombre" : "clair"
            renderActive(etats.padding(36).background(backdrop(dark)), dark: dark, to: "\(dir)/01_etats_\(k).png")
            renderActive(pourquoi.padding(36).background(backdrop(dark)), dark: dark, to: "\(dir)/02_pourquoi_\(k).png")
            renderActive(messages.padding(36).background(backdrop(dark)), dark: dark, to: "\(dir)/03_messages_\(k).png")
        }
        let m = SettingsModel.shared
        m.cliFound = true; m.trusted = true; m.login = true; m.live = false
        for dark in [false, true] { renderActive(SettingsView(), dark: dark, to: "\(dir)/04_reglages_\(dark ? "sombre" : "clair").png") }
        Shortcuts.shared.recording = .copy; m.cliFound = false; m.trusted = false
        renderActive(SettingsView(), dark: false, to: "\(dir)/05_reglages_a-faire_clair.png")
        Shortcuts.shared.recording = nil
        let e = EngineModel.shared
        m.cliFound = true; m.trusted = true
        e.kind = .key; e.provider = .anthropic; e.key = "sk-ant-exemple-0000000000"; e.saved = true
        e.models = ["claude-haiku-5-5", "claude-opus-5-5", "claude-sonnet-5-5"]; e.model = "claude-haiku-5-5"; e.advised = "claude-haiku-5-5"; e.check = .ok
        for dark in [false, true] { renderActive(SettingsView(), dark: dark, to: "\(dir)/06_reglages_cle_\(dark ? "sombre" : "clair").png") }
        e.custom = true; e.model = "claude-opus-5-5"
        renderActive(SettingsView(), dark: false, to: "\(dir)/06b_reglages_cle-autre-modele_clair.png")
        e.custom = false
        e.provider = .mistral; e.saved = false; e.models = []; e.model = ""; e.advised = ""; e.check = .failed(Provider.mistral.explain(401))
        renderActive(SettingsView(), dark: false, to: "\(dir)/07_reglages_cle-refusee_clair.png")
    }

    static func backdrop(_ dark: Bool) -> Color {
        Color(nsColor: dark ? NSColor(srgbRed: 0.17, green: 0.165, blue: 0.16, alpha: 1) : NSColor(srgbRed: 0.84, green: 0.82, blue: 0.78, alpha: 1))
    }

    static func accueil(dir: String) {
        let m = WelcomeModel.shared
        func shot(_ name: String) { for dark in [false, true] { renderActive(WelcomeView(), dark: dark, to: "\(dir)/accueil_\(name)_\(dark ? "sombre" : "clair").png") } }
        m.cliFound = false; m.engine = .subscription
        m.step = .hello; shot("1_bienvenue"); m.step = .engine; shot("2_moteur")
        let e = EngineModel.shared
        m.engine = .key; m.step = .key; e.provider = .google; e.key = ""; e.check = .idle; shot("2b_cle")
        e.key = "AIza-exemple-0000000000"; e.saved = true; e.models = ["gemini-3.8-flash", "gemini-3.8-pro"]; e.model = "gemini-3.8-flash"; e.advised = "gemini-3.8-flash"; e.check = .ok; shot("2c_cle-valide")
        m.engine = .subscription
        m.step = .access; m.trusted = false; shot("3a_autoriser"); m.trusted = true; shot("3b_autorise")
        m.step = .trial; m.trial = .waiting; shot("4a_essai"); m.trial = .done; shot("4b_reussi")
    }

    /// Fenêtre qui se dit active : les contrôles système se dessinent avec la couleur d’accent, comme à l’écran.
    final class KeyWindow: NSWindow {
        override var isKeyWindow: Bool { true }
        override var isMainWindow: Bool { true }
    }

    static func renderActive<V: View>(_ view: V, dark: Bool, to path: String) {
        NSApp.setActivationPolicy(.regular); NSApp.activate(ignoringOtherApps: true)
        let host = NSHostingView(rootView: view.environment(\.controlActiveState, .key))
        let appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        host.appearance = appearance
        let win = KeyWindow(contentRect: NSRect(origin: NSPoint(x: -4000, y: -4000), size: host.fittingSize), styleMask: [.titled, .fullSizeContentView], backing: .buffered, defer: false)
        win.titlebarAppearsTransparent = true; win.titleVisibility = .hidden
        win.appearance = appearance; win.contentView = host
        win.makeKeyAndOrderFront(nil)
        RunLoop.current.run(until: Date().addingTimeInterval(0.4))
        host.layoutSubtreeIfNeeded()
        let b = host.bounds
        guard let rep = host.bitmapImageRepForCachingDisplay(in: b) else { return }
        host.cacheDisplay(in: b, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
        win.orderOut(nil)
        print("→ \(path)")
    }
}
