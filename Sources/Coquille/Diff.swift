import SwiftUI

/// Façon de signaler une correction dans le texte rendu.
enum Marking { case blue, proof }

struct Diff { var text: AttributedString; var count: Int }

/// Texte corrigé où les mots modifiés sont signalés au bleu bille, et nombre de coquilles relevées
/// (toujours en mode Corriger ; en Reformuler, seulement si le changement reste ponctuel).
/// Avec `links`, chaque correction devient cliquable : le lien porte la faute et sa correction.
func diffText(original: String, result: String, always: Bool = false, marking: Marking = .blue, links: Bool = false) -> Diff {
    let ow = original.split(whereSeparator: \.isWhitespace).map(String.init)
    let rw = result.split(whereSeparator: \.isWhitespace).map(String.init)
    var removed = Set<Int>(), inserted = Set<Int>()
    for c in rw.difference(from: ow) {
        switch c {
        case .remove(let off, _, _): removed.insert(off)
        case .insert(let off, _, _): inserted.insert(off)
        }
    }
    if rw.isEmpty || (!always && Double(inserted.count) / Double(rw.count) > 0.6) {
        return Diff(text: AttributedString(result), count: inserted.count)
    }
    // On aligne les deux textes : `before[j]` = mots fautifs retirés juste avant le mot j du résultat.
    var before: [Int: [String]] = [:], pending: [String] = []
    var i = 0, j = 0, count = 0, groupOpen = false, groupInserted = 0
    func closeGroup() { if groupOpen { count += max(1, groupInserted) }; groupOpen = false; groupInserted = 0 }
    while i < ow.count || j < rw.count {
        if i < ow.count, removed.contains(i) { pending.append(ow[i]); i += 1; groupOpen = true }
        else if j < rw.count, inserted.contains(j) {
            if !pending.isEmpty { before[j] = pending; pending = [] }
            j += 1; groupOpen = true; groupInserted += 1
        } else {
            guard i < ow.count, j < rw.count else { break }
            if !pending.isEmpty { before[j] = pending; pending = [] }
            i += 1; j += 1; closeGroup()
        }
    }
    closeGroup()

    func struck(_ w: String) -> AttributedString {
        var a = AttributedString(w)
        a.foregroundColor = Brand.red
        a.strikethroughStyle = Text.LineStyle(pattern: .solid, color: Brand.red)
        return a
    }
    var out = AttributedString(), run = "", idx = 0, inWord = false
    func flush() {
        guard !run.isEmpty else { return }
        var piece = AttributedString(run)
        if inWord {
            if marking == .proof, let olds = before[idx] { for w in olds { out += struck(w); out += AttributedString(" ") } }
            if inserted.contains(idx) {
                piece.foregroundColor = Brand.blue
                if links {
                    var c = URLComponents(); c.scheme = "coquille"; c.host = "pourquoi"
                    c.queryItems = [URLQueryItem(name: "avant", value: (before[idx] ?? []).joined(separator: " ")),
                                    URLQueryItem(name: "apres", value: run)]
                    piece.link = c.url
                }
            }
            idx += 1
        }
        out += piece; run = ""
    }
    for ch in result {
        let w = !ch.isWhitespace
        if w != inWord { flush(); inWord = w }
        run.append(ch)
    }
    flush()
    if marking == .proof { for w in pending { out += AttributedString(" "); out += struck(w) } }
    return Diff(text: out, count: count)
}

/// Garde les espaces / sauts de ligne de début et de fin du texte original.
func keepEdges(original: String, result: String) -> String {
    let lead = original.prefix { $0.isWhitespace || $0.isNewline }
    let trail = String(original.reversed().prefix { $0.isWhitespace || $0.isNewline }.reversed())
    return lead + result.trimmingCharacters(in: .whitespacesAndNewlines) + trail
}
