import SwiftUI

// MARK: - Moteur choisi

/// Le moteur choisi : l’abonnement Claude (par Claude Code) ou une clé.
@MainActor
enum Engine {
    enum Kind: String { case subscription, key }
    static var kind: Kind { Kind(rawValue: UserDefaults.standard.string(forKey: "engine") ?? "") ?? .subscription }
    static var provider: Provider { Provider(rawValue: UserDefaults.standard.string(forKey: "provider") ?? "") ?? .anthropic }
    static func model(for p: Provider) -> String { UserDefaults.standard.string(forKey: "model.\(p.rawValue)") ?? "" }

    /// Vrai quand Coquille peut relire sans rien demander de plus.
    static var ready: Bool {
        switch kind {
        case .subscription: return Claude.cliPath != nil
        case .key: return Keychain.get(provider.rawValue) != nil && !model(for: provider).isEmpty
        }
    }

    static func run(text: String, mode: Mode) async throws -> String {
        try await ask(system: mode.system, input: "<texte>\n\(text)\n</texte>")
    }

    static func ask(system: String, input: String) async throws -> String {
        guard kind == .key else { return try await Claude.ask(system: system, input: input) }
        let p = provider, model = model(for: p)
        guard let key = Keychain.get(p.rawValue), !model.isEmpty else {
            throw APIError(message: L("Aucune clé %@ n’est enregistrée. Ajoute-la dans les réglages de Coquille", p.short))
        }
        return try await API.ask(p, key: key, model: model, system: system, input: input)
    }
}

/// Ce que montrent les réglages et l’accueil pour brancher une clé.
@MainActor
final class EngineModel: ObservableObject {
    enum Check: Equatable { case idle, checking, ok, failed(String) }
    static let shared = EngineModel()
    var live = true                       // faux pour les planches de contrôle : rien n’est écrit
    @Published var kind: Engine.Kind { didSet { if live { UserDefaults.standard.set(kind.rawValue, forKey: "engine") } } }
    @Published var provider: Provider {
        didSet {
            guard live, provider != oldValue else { return }
            UserDefaults.standard.set(provider.rawValue, forKey: "provider")
            load()
        }
    }
    /// Une clé modifiée n’est plus une clé vérifiée.
    @Published var key = "" { didSet { if live, key != oldValue, check != .checking { check = .idle } } }
    @Published var model = "" { didSet { if live, !model.isEmpty { UserDefaults.standard.set(model, forKey: "model.\(provider.rawValue)") } } }
    @Published var models: [String] = []
    @Published var advised = ""           // le modèle que Coquille conseille dans la liste du fournisseur
    @Published var custom = false         // le client tape lui-même l’identifiant d’un modèle
    @Published var check: Check = .idle
    @Published var saved = false          // une clé est dans le trousseau pour ce fournisseur

    init() {
        kind = Engine.kind; provider = Engine.provider
        load()
    }

    func load() {
        let k = Keychain.get(provider.rawValue)
        key = k ?? ""; saved = k != nil
        model = Engine.model(for: provider)
        models = model.isEmpty ? [] : [model]
        advised = ""; custom = false
        check = .idle
    }

    private func fill(_ list: [String], for p: Provider) {
        advised = p.pick(from: API.textOnly(list))
        if model.isEmpty { model = advised }
        var all = list.sorted()
        if all.isEmpty, !model.isEmpty { all = [model] }
        models = all
        custom = !model.isEmpty && !all.contains(model)
    }

    /// À l’ouverture des réglages : relit la liste des modèles avec la clé déjà enregistrée, sans rien afficher si ça échoue.
    func refresh() async {
        guard live, saved, check != .checking else { return }
        let p = provider
        guard let k = Keychain.get(p.rawValue), let list = try? await API.models(p, key: k), p == provider else { return }
        fill(list, for: p)
    }

    /// Interroge le fournisseur avec la clé saisie : si elle passe, on la range dans le trousseau et on lit ses modèles.
    @discardableResult
    func verify() async -> Bool {
        let k = key.trimmingCharacters(in: .whitespacesAndNewlines), p = provider
        guard !k.isEmpty else { return false }
        check = .checking
        do {
            let list = try await API.models(p, key: k)
            guard p == provider else { return false }
            guard Keychain.set(k, p.rawValue) else {
                saved = false
                check = .failed(L("Le trousseau n’a pas enregistré la clé. Déverrouille-le, puis réessaie"))
                return false
            }
            key = k; saved = true
            fill(list, for: p)
            check = model.isEmpty ? .failed(L("%@ accepte la clé mais ne propose aucun modèle de texte", p.short)) : .ok
            return check == .ok
        } catch {
            guard p == provider else { return false }
            check = .failed(error.localizedDescription)
            return false
        }
    }

    func forget() {
        Keychain.delete(provider.rawValue)
        key = ""; saved = false; models = []; advised = ""; custom = false; check = .idle
    }
}
