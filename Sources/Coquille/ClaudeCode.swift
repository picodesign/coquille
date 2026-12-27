import Foundation

// MARK: - Appel à Claude Code (utilise la connexion de l’abonnement)

enum Config {
    static let model = "haiku"                     // alias Claude Code : le dernier Haiku
}

struct APIError: LocalizedError { let message: String; var status = 0; var errorDescription: String? { message } }

/// Référence au processus en cours, pour pouvoir l’arrêter si la demande est annulée.
final class ProcBox: @unchecked Sendable {
    private let lock = NSLock()
    private var proc: Process?
    private var cancelled = false
    /// Renvoie false si l’annulation est arrivée avant le lancement.
    func set(_ p: Process) -> Bool { lock.lock(); defer { lock.unlock() }; proc = p; return !cancelled }
    func cancel() {
        lock.lock(); defer { lock.unlock() }
        cancelled = true
        if let p = proc, p.isRunning { p.terminate() }
    }
}

enum Claude {
    /// Chemin de la commande `claude`, ou nil si Claude Code n’est pas installé.
    static var cliPath: String? {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return ["\(home)/.local/bin/claude", "\(home)/.claude/local/claude",
                "/opt/homebrew/bin/claude", "/usr/local/bin/claude"]
            .first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    static func run(text: String, mode: Mode) async throws -> String {
        try await ask(system: mode.system, input: "<texte>\n\(text)\n</texte>")
    }

    /// Une question, une réponse en texte : sert à la relecture comme à la justification d’une correction.
    static func ask(system: String, input: String) async throws -> String {
        guard let cli = cliPath else {
            throw APIError(message: L("Claude Code est introuvable. Installe-le (claude.com/claude-code) puis connecte-toi avec ton abonnement"))
        }
        let box = ProcBox()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { cont in
                DispatchQueue.global(qos: .userInitiated).async {
                    cont.resume(with: Result { try runSync(cli: cli, system: system, input: input, box: box) })
                }
            }
        } onCancel: { box.cancel() }
    }

    private static func runSync(cli: String, system: String, input: String, box: ProcBox) throws -> String {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: cli)
        // Aucun outil, aucune personnalisation, aucune session enregistrée : juste une réponse texte, au plus vite
        p.arguments = ["-p", "--model", Config.model, "--system-prompt", system,
                       "--tools", "", "--strict-mcp-config", "--safe-mode", "--disable-slash-commands",
                       "--no-session-persistence", "--effort", "low", "--output-format", "json"]
        p.currentDirectoryURL = FileManager.default.temporaryDirectory
        var env = ProcessInfo.processInfo.environment
        env["ANTHROPIC_API_KEY"] = nil               // force la connexion de l’abonnement
        env["PATH"] = "/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin:/usr/local/bin"
        p.environment = env
        let stdin = Pipe(), stdout = Pipe()
        p.standardInput = stdin; p.standardOutput = stdout; p.standardError = FileHandle.nullDevice
        try p.run()
        guard box.set(p) else { p.terminate(); throw CancellationError() }
        // Garde-fou : on n’attend jamais plus d’une minute
        let timeout = DispatchWorkItem { if p.isRunning { p.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + 60, execute: timeout)
        defer { timeout.cancel() }

        // Si `claude` s’est déjà arrêté, l’écriture échoue : la réponse vide dira ce qui s’est passé
        try? stdin.fileHandleForWriting.write(contentsOf: Data(input.utf8))
        try? stdin.fileHandleForWriting.close()
        let data = stdout.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()

        let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        let out = json["result"] as? String ?? ""
        if json["is_error"] as? Bool == true || json.isEmpty {
            let low = out.lowercased()
            if low.contains("login") || low.contains("authenticat") || low.contains("api key") {
                throw APIError(message: L("Claude Code n’est pas connecté. Ouvre un terminal, lance « claude » puis « /login » avec ton abonnement"))
            }
            if low.contains("limit") {
                throw APIError(message: L("Limite d’usage de ton abonnement atteinte. %@", out))
            }
            throw APIError(message: out.isEmpty ? L("Claude Code n’a pas répondu (code %ld). Réessaie", Int(p.terminationStatus)) : out)
        }
        if json["stop_reason"] as? String == "refusal" { throw APIError(message: L("Le modèle a refusé ce texte")) }
        // Un texte coupé remplacerait la sélection en perdant la fin
        if json["stop_reason"] as? String == "max_tokens" { throw API.tooLong }
        guard !out.isEmpty else { throw APIError(message: L("%@ a renvoyé une réponse vide. Réessaie", "Claude Code")) }
        return out
    }
}
