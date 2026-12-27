import Foundation

// MARK: - Langue de l’interface

/// Un texte de l’interface dans la langue du Mac. La clé est la phrase française ; les autres langues
/// sont dans `Localization/`. Sans traduction, la phrase française s’affiche.
func L(_ key: String, _ args: CVarArg...) -> String {
    let text = Bundle.main.localizedString(forKey: key, value: key, table: nil)
    return args.isEmpty ? text : String(format: text, locale: .current, arguments: args)
}

enum Language {
    /// Code de la langue affichée : « fr », « en », « pt-BR »…
    static var current: String { Bundle.main.preferredLocalizations.first ?? "en" }

    /// Nom anglais de la langue, pour la nommer dans une consigne au modèle.
    static func englishName(_ code: String) -> String {
        Locale(identifier: "en").localizedString(forIdentifier: code) ?? "English"
    }
}
