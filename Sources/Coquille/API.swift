import Foundation

// MARK: - Appels aux fournisseurs

/// Appels directs aux fournisseurs, sans bibliothèque.
enum API {
    static func call(_ p: Provider, key: String, path: String, body: [String: Any]? = nil, model: String = "") async throws -> [String: Any] {
        var r = URLRequest(url: URL(string: p.base + path)!)
        r.timeoutInterval = 60
        if p == .anthropic {
            r.setValue(key, forHTTPHeaderField: "x-api-key")
            r.setValue("2026-10-21", forHTTPHeaderField: "anthropic-version")
        } else {
            r.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            r.httpMethod = "POST"
            r.setValue("application/json", forHTTPHeaderField: "Content-Type")
            r.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        let data: Data, resp: URLResponse
        do { (data, resp) = try await URLSession.shared.data(for: r) }
        catch let e as URLError where e.code == .cancelled { throw CancellationError() }
        catch is CancellationError { throw CancellationError() }
        catch let e as URLError where e.code == .timedOut { throw APIError(message: L("%@ met trop de temps à répondre. Réessaie dans un instant", p.short)) }
        catch { throw APIError(message: L("%@ est injoignable. Vérifie la connexion internet, puis réessaie", p.short)) }
        let status = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else { throw APIError(message: p.explain(status, model: model), status: status) }
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
    }

    /// Ce qui, dans la liste d’un fournisseur, ne sert pas à relire un texte.
    static let notText = ["embed", "tts", "whisper", "audio", "realtime", "image", "imagen", "veo", "moderation", "dall-e", "transcribe",
                          "aqa", "ocr", "rerank", "sora", "live", "robotics", "computer-use", "lyria", "guard", "voxtral"]

    /// Tous les modèles ouverts à cette clé, sans tri ni filtre. Sert aussi à vérifier la clé.
    static func models(_ p: Provider, key: String) async throws -> [String] {
        let json: [String: Any]
        do { json = try await call(p, key: key, path: p == .anthropic ? "/models?limit=1000" : "/models") }
        catch let e as APIError where e.status == 400 { throw APIError(message: p.explain(401), status: 401) }   // Google répond 400 à une clé invalide
        let ids = (json["data"] as? [[String: Any]] ?? []).compactMap { $0["id"] as? String }
            .map { $0.hasPrefix("models/") ? String($0.dropFirst(7)) : $0 }
        return ids
    }

    /// Les modèles qui relisent du texte : sert à conseiller, jamais à restreindre le choix.
    static func textOnly(_ ids: [String]) -> [String] {
        ids.filter { id in !notText.contains { id.lowercased().contains($0) } }
    }

    /// La réponse a été coupée : l’insérer remplacerait la sélection en perdant la fin.
    static var tooLong: APIError { APIError(message: L("Le texte est trop long pour ce modèle. Sélectionne un passage plus court")) }

    static func ask(_ p: Provider, key: String, model: String, system: String, input: String) async throws -> String {
        if p == .anthropic {
            // Relecture : une réponse courte et rapide, donc l’effort le plus bas. Les modèles plus anciens
            // ne connaissent pas ce réglage et répondent 400 : on redemande alors sans lui.
            var body: [String: Any] = ["model": model, "max_tokens": 16000, "system": system,
                                       "messages": [["role": "user", "content": input]],
                                       "output_config": ["effort": "low"]]
            let json: [String: Any]
            do { json = try await call(p, key: key, path: "/messages", body: body, model: model) }
            catch let e as APIError where e.status == 400 {
                body["output_config"] = nil
                json = try await call(p, key: key, path: "/messages", body: body, model: model)
            }
            if json["stop_reason"] as? String == "refusal" { throw APIError(message: L("Le modèle a refusé ce texte")) }
            if json["stop_reason"] as? String == "max_tokens" { throw tooLong }
            let text = (json["content"] as? [[String: Any]] ?? []).filter { $0["type"] as? String == "text" }
                .compactMap { $0["text"] as? String }.joined()
            guard !text.isEmpty else { throw APIError(message: L("%@ a renvoyé une réponse vide. Réessaie", p.short)) }
            return text
        }
        var body: [String: Any] = ["model": model, "messages": [["role": "system", "content": system], ["role": "user", "content": input]]]
        // Les modèles qui réfléchissent avant de répondre (Gemini, GPT) le font trop pour une simple relecture :
        // on demande le niveau le plus bas. Un modèle qui ne connaît pas ce réglage répond 400, on redemande sans lui.
        if p == .google || p == .openai { body["reasoning_effort"] = "low" }
        let json: [String: Any]
        do { json = try await call(p, key: key, path: "/chat/completions", body: body, model: model) }
        catch let e as APIError where e.status == 400 && body["reasoning_effort"] != nil {
            body["reasoning_effort"] = nil
            json = try await call(p, key: key, path: "/chat/completions", body: body, model: model)
        }
        let choice = (json["choices"] as? [[String: Any]])?.first
        if choice?["finish_reason"] as? String == "length" { throw tooLong }
        let message = choice?["message"] as? [String: Any]
        guard let text = message?["content"] as? String, !text.isEmpty else { throw APIError(message: L("%@ a renvoyé une réponse vide. Réessaie", p.short)) }
        return text
    }
}
