import Foundation

// MARK: - Moteur par clé : le client branche le fournisseur de son choix

/// Les fournisseurs proposés. Anthropic a son propre format ; les autres parlent le format « chat completions ».
enum Provider: String, CaseIterable, Identifiable {
    case anthropic, google, openai, mistral, kimi
    var id: String { rawValue }

    var name: String {
        switch self {
        case .anthropic: return "Anthropic (Claude)"
        case .google: return "Google (Gemini)"
        case .openai: return "OpenAI (GPT)"
        case .mistral: return "Mistral"
        case .kimi: return "Moonshot (Kimi)"
        }
    }
    var short: String {
        switch self {
        case .anthropic: return "Anthropic"
        case .google: return "Google"
        case .openai: return "OpenAI"
        case .mistral: return "Mistral"
        case .kimi: return "Moonshot"
        }
    }
    var base: String {
        switch self {
        case .anthropic: return "https://api.anthropic.com/v1"
        case .google: return "https://generativelanguage.googleapis.com/v1beta/openai"
        case .openai: return "https://api.openai.com/v1"
        case .mistral: return "https://api.mistral.ai/v1"
        case .kimi: return "https://api.moonshot.ai/v1"
        }
    }
    /// La page où le client crée sa clé.
    var keysPage: URL {
        switch self {
        case .anthropic: return URL(string: "https://platform.claude.com/settings/keys")!
        case .google: return URL(string: "https://aistudio.google.com/apikey")!
        case .openai: return URL(string: "https://platform.openai.com/api-keys")!
        case .mistral: return URL(string: "https://console.mistral.ai/api-keys")!
        case .kimi: return URL(string: "https://platform.kimi.ai/console/api-keys")!
        }
    }
    /// Modèles préférés, du plus précis au plus vague : un modèle rapide et bon marché suffit à corriger.
    /// La liste réelle vient du fournisseur, ces noms ne servent qu’à y choisir une valeur de départ.
    var preferred: [String] {
        switch self {
        case .anthropic: return ["claude-haiku-5-5", "haiku"]
        case .google: return ["gemini-3.8-flash", "flash"]
        case .openai: return ["mini"]
        case .mistral: return ["mistral-small-latest", "small"]
        case .kimi: return ["kimi-k3.1-pro", "kimi"]
        }
    }
    func pick(from list: [String]) -> String {
        for want in preferred { if let m = list.first(where: { $0 == want }) { return m } }
        for want in preferred { if let m = list.first(where: { $0.contains(want) }) { return m } }
        return list.first ?? ""
    }

    /// Ce qui a échoué, puis quoi faire.
    func explain(_ status: Int, model: String = "") -> String {
        switch status {
        case 401, 403: return L("%@ refuse cette clé. Vérifie qu’elle est entière et toujours active", short)
        case 402: return L("Le compte %@ n’a plus de crédit. Recharge-le sur le site du fournisseur", short)
        case 404: return model.isEmpty ? L("%@ ne répond pas à cette adresse", short) : L("Le modèle « %@ » n’existe plus chez %@. Choisis-en un autre dans les réglages de Coquille", model, short)
        case 429: return L("Limite d’usage ou crédit épuisé chez %@. Réessaie dans un instant, ou vérifie ton compte", short)
        case 500...599: return L("%@ est indisponible pour l’instant. Réessaie dans un instant", short)
        default: return L("%@ a refusé la demande (code %ld)", short, status)
        }
    }
}
