import SwiftUI

struct PanelView: View {
    @ObservedObject var s: Session
    @ObservedObject var sc = Shortcuts.shared
    var frozen: Double? = nil
    var plate = false                       // planches de contrôle : un fond opaque remplace le verre de la fenêtre
    static let radius: CGFloat = 22
    @AppStorage("whySeen") private var whySeen = false

    var isLoading: Bool { if case .loading = s.phase { return true } else { return false } }
    var diff: Diff? {
        guard case .done(let text) = s.phase else { return nil }
        guard s.mode == .corriger else { return Diff(text: AttributedString(text), count: 0) }
        return diffText(original: s.original, result: text, always: true, marking: s.compare ? .proof : .blue, links: true)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header.modifier(Stagger(on: s.shown, index: 0))
            content.modifier(Stagger(on: s.shown, index: 1))
            footer.modifier(Stagger(on: s.shown, index: 2))
        }
        .frame(width: 580)
        .background {
            if plate { RoundedRectangle(cornerRadius: Self.radius, style: .continuous).fill(Color(nsColor: .windowBackgroundColor)) }
        }
        .tint(Brand.action)
        .frame(maxHeight: .infinity, alignment: .top)
        // Clic sur une correction : le lien porte la faute et sa correction
        .environment(\.openURL, OpenURLAction { url in
            guard url.scheme == "coquille" else { return .systemAction }
            let q = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            s.explain(old: q.first { $0.name == "avant" }?.value ?? "", new: q.first { $0.name == "apres" }?.value ?? "")
            return .handled
        })
    }

    // En-tête : la marque et ce qui a été trouvé à gauche, le mode à droite
    var header: some View {
        HStack(spacing: 10) {
            Logotype(size: 15, loading: isLoading, frozen: frozen)
            Text(s.copiedFlash ? L("Copié") : status).font(.footnote).foregroundStyle(s.copiedFlash ? AnyShapeStyle(Brand.blue) : AnyShapeStyle(.secondary))
                .lineLimit(1)
            Spacer()
            Keys(label: sc[.mode].label, size: 18)
            Picker(L("Mode"), selection: Binding(get: { s.mode }, set: { s.mode = $0; AppDelegate.shared.regenerate() })) {
                ForEach(Mode.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented).labelsHidden().fixedSize()
        }
        .padding(.leading, 22).padding(.trailing, 14).padding(.top, 14).padding(.bottom, 2)
    }

    var content: some View {
        ZStack(alignment: .topLeading) {
            switch s.phase {
            case .loading:
                Shimmer(text: s.original.trimmingCharacters(in: .whitespacesAndNewlines))
                    .transition(.opacity)
            case .done:
                VStack(alignment: .leading, spacing: 12) {
                    let body = Text(diff?.text ?? AttributedString())
                        .font(.system(size: 16)).lineSpacing(6).textSelection(.enabled).tint(Brand.blue)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ViewThatFits(in: .vertical) {
                        body
                        ScrollView { body }
                    }
                    if let w = s.why { why(w) }
                    else if !whySeen, s.mode == .corriger, (diff?.count ?? 0) > 0 {
                        Text(L("Clique sur un mot en bleu pour voir la règle")).font(.footnote).foregroundStyle(.tertiary)
                    }
                }
                .transition(.blurReveal)
            case .failed(let msg):
                message(L("Relecture impossible"), msg, symbol: "exclamationmark.circle.fill", color: Brand.red)
            case .empty:
                message(L("Aucun texte sélectionné"),
                        L("Sélectionne un texte dans n’importe quelle app, puis rappelle Coquille"), symbol: nil, color: .secondary, key: sc[.global].label)
            case .needsAccess:
                message(L("Coquille a besoin de l’autorisation Accessibilité"),
                        L("Elle sert à copier la sélection et à coller la correction. Active Coquille dans la liste qui s’ouvre, cette fenêtre se met à jour toute seule"), symbol: "lock.fill", color: Brand.blue)
            case .notice(let msg):
                message(L("Autorisé"), msg, symbol: "checkmark.circle.fill", color: .green, key: sc[.global].label)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 50, maxHeight: 360, alignment: .topLeading)
        .padding(.horizontal, 22).padding(.top, 14).padding(.bottom, 14)
    }

    /// La règle derrière une correction, demandée au clic.
    func why(_ w: Why) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                if !w.old.isEmpty {
                    Text(w.old).strikethrough(true, color: Brand.red).foregroundStyle(Brand.red)
                    Image(systemName: "arrow.right").font(.caption).foregroundStyle(.secondary)
                }
                Text(w.new).foregroundStyle(Brand.blue)
                Spacer()
                if w.text == nil { ProgressView().controlSize(.small) }
            }
            .font(.callout.weight(.medium))
            if w.text != nil {
                Text(w.rule).font(.callout).foregroundStyle(w.failed ? AnyShapeStyle(Brand.red) : AnyShapeStyle(.primary))
                    .lineSpacing(2).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                if let src = w.source {
                    Label(src, systemImage: "book.closed").font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .transition(.blurReveal)
    }

    func message(_ title: String, _ note: String, symbol: String?, color: Color, key: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 7) {
                if let symbol { Image(systemName: symbol).foregroundStyle(color) }
                Text(title).font(.headline)
            }
            HStack(alignment: .center, spacing: 7) {
                Text(note).font(.subheadline).foregroundStyle(.secondary).lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                if let key { Keys(label: key, size: 18) }
            }
        }
        .transition(.blurReveal)
    }

    var status: String {
        switch s.phase {
        case .loading: return s.mode == .corriger ? L("Relecture…") : L("Reformulation…")
        case .done:
            guard s.mode == .corriger else { return L("Texte reformulé") }
            let n = diff?.count ?? 0
            return n == 0 ? L("Aucune coquille") : n == 1 ? L("1 coquille corrigée") : L("%ld coquilles corrigées", n)
        default: return ""
        }
    }

    // Pied : les gestes secondaires à gauche, l’action principale à droite
    var footer: some View {
        HStack(spacing: 16) {
            switch s.phase {
            case .done:
                if s.mode == .corriger, (diff?.count ?? 0) > 0 { hint(sc[.compare].label, s.compare ? L("Masquer les fautes") : L("Comparer")) }
                hint(sc[.copy].label, L("Copier"))
                hint(sc[.regenerate].label, L("Refaire"))
                Spacer()
                primary(s.appName.isEmpty ? L("Insérer") : L("Insérer dans %@", s.appName), "↩") { AppDelegate.shared.insert() }
            case .loading:
                hint("Esc", L("Annuler")); Spacer()
            case .failed:
                hint("Esc", L("Fermer")); Spacer()
                primary(L("Réessayer"), sc[.regenerate].label) { AppDelegate.shared.regenerate() }
            case .needsAccess:
                hint("Esc", L("Fermer")); Spacer()
                primary(L("Ouvrir Réglages Système"), "↩") { AppDelegate.shared.openAccessibilitySettings() }
            case .empty, .notice:
                hint("Esc", L("Fermer")); Spacer()
            }
        }
        .padding(.leading, 22).padding(.trailing, 14).frame(height: 56)
        .overlay(alignment: .top) { Divider().opacity(0.6) }
    }

    func hint(_ key: String, _ label: String) -> some View {
        HStack(spacing: 6) {
            Keys(label: key, size: 18)
            Text(label).font(.footnote).foregroundStyle(.secondary).lineLimit(1).fixedSize()
        }
    }

    func primary(_ label: String, _ key: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(label).lineLimit(1).truncationMode(.tail)      // un nom d’app long s’abrège, le pied reste sur une ligne
                Keys(label: key, size: 18, tone: .action)
            }
        }
        .buttonStyle(.borderedProminent).controlSize(.large)
    }
}
