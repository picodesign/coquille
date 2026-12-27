import AppKit
import Combine
import ServiceManagement
import SwiftUI

/// Le lancement au démarrage. macOS peut le refuser : on relit l’état au lieu de le supposer.
enum LoginItem {
    static var enabled: Bool { SMAppService.mainApp.status == .enabled }
    static func set(_ on: Bool) -> Bool {
        do { if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } }
        catch { NSLog("Coquille login item: \(error)") }
        return enabled
    }
}

// MARK: - Réglages

@MainActor
final class SettingsModel: ObservableObject {
    static let shared = SettingsModel()
    @Published var cliFound = Claude.cliPath != nil
    @Published var trusted = AXIsProcessTrusted()
    @Published var login = LoginItem.enabled
    var live = true                       // faux pour les planches de contrôle, qui posent les états à la main
}

/// Réglages : une seule fenêtre, en composants du système.
struct SettingsView: View {
    @ObservedObject var sc = Shortcuts.shared
    @ObservedObject var m = SettingsModel.shared
    @ObservedObject var e = EngineModel.shared
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Form {
            Section(L("Appeler Coquille")) {
                shortcut(.global, L("Depuis n’importe quelle app, avec ⌃, ⌥ ou ⌘"))
                Toggle(isOn: $m.login) { label(L("Lancer au démarrage du Mac"), L("Coquille attend dans la barre des menus")) }
                    .onChange(of: m.login) { _, on in
                        guard m.live, on != LoginItem.enabled else { return }
                        m.login = LoginItem.set(on)
                    }
            }
            Section {
                shortcut(.insert, L("Remplace la sélection par le texte corrigé"), also: "↩")
                shortcut(.copy, L("Garde le texte corrigé dans le presse-papiers"))
                shortcut(.mode, L("Passe de Corriger à Reformuler et relance la relecture"))
                shortcut(.compare, L("Montre les fautes barrées à côté des corrections"))
                shortcut(.regenerate, L("Demande une nouvelle proposition"))
                LabeledContent { Keys(label: "Esc", size: 22).opacity(0.55) } label: { label(L("Fermer"), L("Ferme la fenêtre sans toucher au texte")) }
            } header: {
                Text(L("Dans la fenêtre de correction"))
            } footer: {
                HStack(alignment: .firstTextBaseline) {
                    Text(sc.error ?? (sc.recording == nil ? L("Clique sur une touche pour la changer") : L("Appuie sur la nouvelle touche, Esc annule")))
                        .font(.footnote).foregroundStyle(sc.error == nil ? AnyShapeStyle(.secondary) : AnyShapeStyle(Brand.red))
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    Button(L("Rétablir les raccourcis")) { AppDelegate.shared.resetShortcuts() }.controlSize(.small)
                }
            }
            Section {
                Picker(L("Moteur"), selection: $e.kind) {
                    Text(L("Abonnement Claude")).tag(Engine.Kind.subscription)
                    Text(L("Clé d’un fournisseur")).tag(Engine.Kind.key)
                }
                .pickerStyle(.segmented).labelsHidden()
                if e.kind == .subscription {
                    LabeledContent {
                        if m.cliFound { ok(L("Détecté")) }
                        else { Button(L("Installer…")) { NSWorkspace.shared.open(URL(string: "https://claude.com/claude-code")!) } }
                    } label: {
                        label("Claude Code", m.cliFound ? L("Coquille passe par l’abonnement Claude, sans clé")
                                                         : L("Introuvable. Installe-le, lance « claude » dans un terminal et connecte-toi"))
                    }
                } else {
                    KeyRows()
                }
            } header: {
                Text(L("IA qui relit"))
            } footer: {
                if e.kind == .key {
                    Text(L("La clé reste dans le trousseau de ce Mac. Les textes partent chez le fournisseur choisi, Coquille n’en garde aucun"))
                        .font(.footnote).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            Section(L("Autorisation")) {
                LabeledContent {
                    if m.trusted { ok(L("Autorisé")) }
                    else { Button(L("Ouvrir Réglages Système")) { AppDelegate.shared.openAccessibilitySettings() } }
                } label: {
                    label(L("Accessibilité"), L("Sert à copier la sélection et à coller la correction"))
                }
            }
        }
        .formStyle(.grouped).scrollDisabled(true)
        .frame(width: 540).fixedSize(horizontal: false, vertical: true)
        .tint(Brand.action)
        .task { await e.refresh() }
        .onChange(of: e.provider) { _, _ in Task { await e.refresh() } }
        .onReceive(timer) { _ in
            guard m.live else { return }
            m.trusted = AXIsProcessTrusted(); m.cliFound = Claude.cliPath != nil
        }
    }

    func label(_ title: String, _ note: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
            Text(note).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }

    func ok(_ text: String) -> some View {
        Label(text, systemImage: "checkmark.circle.fill").foregroundStyle(.green)
    }

    /// Un raccourci modifiable : on clique sur la touche, elle attend la nouvelle.
    func shortcut(_ slot: Slot, _ note: String, also: String? = nil) -> some View {
        let rec = sc.recording == slot
        return LabeledContent {
            HStack(spacing: 8) {
                if let also, !rec {
                    Keys(label: also, size: 22).opacity(0.55)
                    Text(L("ou")).font(.footnote).foregroundStyle(.secondary)
                }
                Button { AppDelegate.shared.toggleRecording(slot) } label: {
                    Group {
                        if rec {
                            Text(L("Nouvelle touche…")).font(.footnote.weight(.medium)).foregroundStyle(Brand.blue)
                                .padding(.horizontal, 9).frame(height: 22)
                                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Brand.blue.opacity(0.1)))
                                .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(Brand.blue, lineWidth: 1.5))
                        } else {
                            Keys(label: sc[slot].label, size: 22)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(L("Cliquer pour changer ce raccourci"))
            }
        } label: { label(slot.title, note) }
    }
}

final class KeyPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}
