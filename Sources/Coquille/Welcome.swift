import AppKit
import SwiftUI

// MARK: - Accueil : quatre écrans au plus, on essaie au lieu de lire

@MainActor
final class WelcomeModel: ObservableObject {
    enum Step: Int, CaseIterable { case hello, engine, key, access, trial }
    enum Choice: String, CaseIterable { case subscription, key, local }
    enum Trial { case waiting, done }
    static let shared = WelcomeModel()
    @Published var step: Step = .hello
    @Published var engine: Choice = .subscription
    @Published var cliFound = Claude.cliPath != nil
    @Published var trusted = AXIsProcessTrusted()
    @Published var trial: Trial = .waiting
    /// Phrase de l’essai, et sa correction (remplacée par la vraie réponse du moteur une fois l’essai fait).
    static let sample = L("je vous envoi le dossier demain, vous pouvez me confirmé la reception ?")
    @Published var result = L("Je vous envoie le dossier demain, vous pouvez me confirmer la réception ?")
    /// Écrans réellement montrés : on saute ce qui est déjà réglé sur ce Mac.
    @Published var showEngine = true
    @Published var showAccess = true
    var steps: [Step] {
        [.hello] + (showEngine ? [.engine] + (engine == .key ? [.key] : []) : []) + (showAccess ? [.access] : []) + [.trial]
    }
    /// Vrai quand l’accueil est ouvert dans l’app (faux pour les planches de contrôle, qui posent les états à la main).
    var live = false

    func refresh() {
        guard live else { return }
        cliFound = Claude.cliPath != nil; trusted = AXIsProcessTrusted()
    }
    func open() {
        live = true; refresh()
        showEngine = !Engine.ready; showAccess = !trusted
        step = .hello; engine = Engine.kind == .key ? .key : .subscription; trial = .waiting
    }
}

struct WelcomeView: View {
    @ObservedObject var m = WelcomeModel.shared
    @ObservedObject var e = EngineModel.shared
    var onDone: () -> Void = {}
    static let icon: NSImage = {
        let p = (CommandLine.arguments[0] as NSString).deletingLastPathComponent + "/Coquille.icns"
        return NSImage(contentsOfFile: p) ?? Bundle.main.image(forResource: "Coquille") ?? NSApp.applicationIconImage
    }()

    var index: Int { m.steps.firstIndex(of: m.step) ?? 0 }
    func go(_ d: Int) {
        let i = index + d
        if m.steps.indices.contains(i) { m.step = m.steps[i] }
    }

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch m.step {
                case .hello: hello
                case .engine: engine
                case .key: key
                case .access: access
                case .trial: trial
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            footer.overlay { dots }.padding(20)
        }
        .frame(width: 540, height: 440)
        .background(Color(nsColor: .windowBackgroundColor))
        .tint(Brand.action)
        // Retour dans l’app après une installation ou un passage par Réglages Système : on regarde où on en est
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in m.refresh() }
        // Sur l’écran d’autorisation, on guette l’accord pour ramener la fenêtre devant
        .task(id: m.step) {
            guard m.live, m.step == .access else { return }
            while !Task.isCancelled, !m.trusted {
                try? await Task.sleep(nanoseconds: 700_000_000)
                if AXIsProcessTrusted() { m.trusted = true; NSApp.activate(ignoringOtherApps: true) }
            }
        }
    }

    func header(_ title: String, _ sub: String) -> some View {
        VStack(spacing: 6) {
            Text(title).font(.title.bold())
            Text(sub).font(.body).foregroundStyle(.secondary).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 40).padding(.top, 36)
    }

    var hello: some View {
        VStack(spacing: 14) {
            Image(nsImage: Self.icon).resizable().frame(width: 128, height: 128).padding(.top, 60)
            Text("Coquille").font(.largeTitle.bold())
            Text(L("Corrige les fautes du texte sélectionné, dans n’importe quelle app"))
                .font(.title3).foregroundStyle(.secondary).multilineTextAlignment(.center)
                .padding(.horizontal, 60)
        }
    }

    /// Ce qui empêche d’avancer avec l’IA choisie, ou nil si tout est prêt.
    var engineNote: String? {
        if m.engine == .local { return L("Pas encore disponible dans cette version") }
        if m.engine == .key { return nil }
        return m.cliFound ? nil : L("Installe Claude Code, lance « claude » dans un terminal et connecte-toi avec ton abonnement")
    }

    var engine: some View {
        VStack(spacing: 0) {
            header(L("Choisir l’IA qui relit"), m.cliFound ? L("Claude Code est installé sur ce Mac") : L("Coquille n’en a trouvé aucune sur ce Mac"))
            Form {
                Section {
                    Picker(L("IA"), selection: $m.engine) {
                        row(L("Abonnement Claude"), L("Demande Claude Code, installé et connecté")).tag(WelcomeModel.Choice.subscription)
                        row(L("Clé d’un fournisseur"), L("Claude, Gemini, Kimi… payée à l’usage")).tag(WelcomeModel.Choice.key)
                        row(L("Modèle installé sur ce Mac"), L("Le texte ne quitte pas l’ordinateur")).tag(WelcomeModel.Choice.local)
                    }
                    .pickerStyle(.radioGroup).labelsHidden()
                } footer: {
                    VStack(alignment: .leading, spacing: 6) {
                        if let note = engineNote { Text(note).fixedSize(horizontal: false, vertical: true) }
                        Label(L("Coquille ne garde aucun texte"), systemImage: "lock")
                    }
                    .font(.footnote).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .formStyle(.grouped).scrollDisabled(true)
        }
    }

    func row(_ t: String, _ n: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(t)
            Text(n).font(.footnote).foregroundStyle(.secondary)
        }
        .padding(.vertical, 3)
    }

    var key: some View {
        VStack(spacing: 0) {
            header(L("Coller la clé"), L("Elle se crée sur le site du fournisseur, qui facture l’usage"))
            Form {
                Section {
                    KeyRows(verifyButton: false)
                } footer: {
                    Label(L("La clé reste dans le trousseau de ce Mac"), systemImage: "lock").font(.footnote).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .formStyle(.grouped).scrollDisabled(true)
        }
    }

    var access: some View {
        VStack(spacing: 0) {
            header(L("Autoriser Coquille"), L("Pour copier la sélection et coller la correction, macOS demande ton accord"))
            Form {
                Section {
                    LabeledContent {
                        if m.trusted { Label(L("Autorisé"), systemImage: "checkmark.circle.fill").foregroundStyle(.green) }
                        else { Text(L("Non autorisé")).foregroundStyle(.secondary) }
                    } label: {
                        Label { Text(L("Accessibilité")) } icon: { Image(nsImage: Self.icon).resizable().frame(width: 20, height: 20) }
                    }
                } footer: {
                    if !m.trusted { Text(L("Active Coquille dans la liste qui s’ouvre")).font(.footnote).foregroundStyle(.secondary) }
                }
            }
            .formStyle(.grouped).scrollDisabled(true)
        }
    }

    var trial: some View {
        VStack(spacing: 0) {
            if m.trial == .waiting {
                header(L("Essayer"), L("Le texte ci-dessous est sélectionné, appuie sur le raccourci"))
            } else {
                header(L("Corrigé"), L("Le même raccourci marche dans toutes tes apps"))
            }
            GroupBox {
                Group {
                    if m.trial == .waiting {
                        Text(WelcomeModel.sample).background(Color(nsColor: .selectedTextBackgroundColor))
                    } else {
                        Text(diffText(original: WelcomeModel.sample, result: m.result, always: true).text)
                    }
                }
                .font(.title3)
                .frame(maxWidth: .infinity, minHeight: 70, alignment: .topLeading)
                .padding(8)
            }
            .padding(.horizontal, 20).padding(.top, 24)
            if m.trial == .done {
                Text(L("Coquille reste dans la barre des menus, en haut de l’écran")).font(.footnote).foregroundStyle(.secondary).padding(.top, 14)
            } else {
                HStack(spacing: 8) {
                    Keys(label: Shortcuts.shared[.global].label, size: 28)
                    Text(L("puis")).foregroundStyle(.secondary)
                    Keys(label: "↩", size: 28)
                    Text(L("pour insérer")).foregroundStyle(.secondary)
                }
                .padding(.top, 18)
            }
        }
    }

    /// Où on en est : un point par écran, celui de l’étape en cours prend la couleur de l’action.
    var dots: some View {
        HStack(spacing: 7) {
            ForEach(m.steps, id: \.rawValue) { st in
                Circle().fill(st == m.step ? AnyShapeStyle(Brand.action) : AnyShapeStyle(.quaternary)).frame(width: 7, height: 7)
            }
        }
        .accessibilityElement().accessibilityLabel(L("Étape %ld sur %ld", index + 1, m.steps.count))
    }

    func primary(_ title: String, _ action: @escaping () -> Void) -> some View {
        Button(title, action: action).buttonStyle(.borderedProminent).controlSize(.large).keyboardShortcut(.defaultAction)
    }

    var footer: some View {
        HStack {
            if index > 0 { Button(L("Retour")) { go(-1) }.controlSize(.large) }
            Spacer()
            switch m.step {
            case .hello: primary(L("Commencer")) { go(1) }
            case .engine:
                if m.engine == .local { primary(L("Utiliser cette IA")) {}.disabled(true) }
                else if m.engine == .key { primary(L("Continuer")) { EngineModel.shared.kind = .key; go(1) } }
                else if m.cliFound { primary(L("Continuer")) { EngineModel.shared.kind = .subscription; go(1) } }
                else { primary(L("Installer Claude Code")) { NSWorkspace.shared.open(URL(string: "https://claude.com/claude-code")!) } }
            case .key:
                if e.check == .ok { primary(L("Continuer")) { go(1) } }
                else {
                    primary(L("Vérifier la clé")) { Task { await e.verify() } }
                        .disabled(e.key.trimmingCharacters(in: .whitespaces).isEmpty || e.check == .checking)
                }
            case .access:
                if m.trusted { primary(L("Continuer")) { go(1) } }
                else { primary(L("Ouvrir Réglages Système")) { AppDelegate.shared.openAccessibilitySettings() } }
            case .trial:
                if m.trial == .done { primary(L("Terminer"), onDone) }
                else { Button(L("Passer"), action: onDone).controlSize(.large) }
            }
        }
    }
}
