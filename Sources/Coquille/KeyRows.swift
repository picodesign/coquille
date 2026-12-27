import AppKit
import SwiftUI

// MARK: - Lignes de réglage de la clé

/// Les lignes pour brancher une clé, communes aux réglages et à l’accueil.
struct KeyRows: View {
    @ObservedObject var e = EngineModel.shared
    var verifyButton = true
    static let other = "\u{1}autre"

    var body: some View {
        Picker(L("Fournisseur"), selection: $e.provider) {
            ForEach(Provider.allCases) { Text($0.name).tag($0) }
        }
        LabeledContent(L("Clé")) {
            HStack(spacing: 8) {
                SecureField(L("Clé"), text: $e.key, prompt: Text(L("Colle la clé ici")))
                    .labelsHidden().textFieldStyle(.roundedBorder).frame(maxWidth: 230)
                    .onSubmit { Task { await e.verify() } }
                if verifyButton {
                    Button(L("Vérifier")) { Task { await e.verify() } }
                        .disabled(e.key.trimmingCharacters(in: .whitespaces).isEmpty || e.check == .checking)
                }
            }
        }
        if e.saved, !e.model.isEmpty || !e.models.isEmpty {
            Picker(selection: Binding(get: { e.custom || !e.models.contains(e.model) ? KeyRows.other : e.model },
                                      set: { if $0 == KeyRows.other { e.custom = true } else { e.custom = false; e.model = $0 } })) {
                ForEach(e.models, id: \.self) { Text($0 == e.advised ? L("%@ (conseillé)", $0) : $0).tag($0) }
                Divider()
                Text(L("Autre…")).tag(KeyRows.other)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Modèle"))
                    Text(e.advised.isEmpty ? L("Pour corriger une phrase, un modèle rapide suffit") : L("Pour corriger une phrase, %@ suffit et répond vite", e.advised))
                        .font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
            if e.custom || !e.models.contains(e.model) {
                LabeledContent(L("Identifiant du modèle")) {
                    TextField(L("Identifiant du modèle"), text: $e.model, prompt: Text(L("Tel que l’écrit %@", e.provider.short)))
                        .labelsHidden().textFieldStyle(.roundedBorder).frame(maxWidth: 230)
                }
            }
        }
        LabeledContent {
            if e.saved { Button(L("Retirer la clé")) { e.forget() } }
            Button(L("Créer une clé chez %@", e.provider.short)) { NSWorkspace.shared.open(e.provider.keysPage) }
        } label: { status }
    }

    @ViewBuilder var status: some View {
        switch e.check {
        case .checking:
            HStack(spacing: 6) { ProgressView().controlSize(.small); Text(L("Vérification…")).foregroundStyle(.secondary) }
        case .ok:
            Label(L("Clé valide"), systemImage: "checkmark.circle.fill").foregroundStyle(.green)
        case .failed(let msg):
            Text(msg).font(.footnote).foregroundStyle(Brand.red).fixedSize(horizontal: false, vertical: true)
        case .idle:
            Text(e.saved ? L("Clé enregistrée") : L("Aucune clé")).foregroundStyle(.secondary)
        }
    }
}
