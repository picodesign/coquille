import XCTest
@testable import Coquille

final class DiffTests: XCTestCase {
    private func plain(_ d: Diff) -> String { String(d.text.characters) }

    func testTexteSansFauteNeCompteRien() {
        let d = diffText(original: "Tout va bien.", result: "Tout va bien.", always: true)
        XCTAssertEqual(d.count, 0)
        XCTAssertEqual(plain(d), "Tout va bien.")
    }

    func testUneFauteCompteUneCorrection() {
        let d = diffText(original: "je vous envoi le dossier", result: "je vous envoie le dossier", always: true)
        XCTAssertEqual(d.count, 1)
        XCTAssertEqual(plain(d), "je vous envoie le dossier")
    }

    func testDeuxFautesSepareesComptentDeux() {
        let d = diffText(original: "sa serait bien d'en parlé", result: "ça serait bien d'en parler", always: true)
        XCTAssertEqual(d.count, 2)
    }

    func testMotCoupeEnDeuxCompteDeuxMots() {
        let d = diffText(original: "cacorrige bien", result: "ça corrige bien", always: true)
        XCTAssertEqual(d.count, 2)
    }

    func testLeRenduGardeLesSautsDeLigne() {
        let d = diffText(original: "bonjour\n\nsa va", result: "Bonjour\n\nça va", always: true)
        XCTAssertEqual(plain(d), "Bonjour\n\nça va")
    }

    func testEpreuveMontreLaFauteBarreeAvantLaCorrection() {
        let d = diffText(original: "je vous envoi le dossier", result: "je vous envoie le dossier", always: true, marking: .proof)
        XCTAssertEqual(plain(d), "je vous envoi envoie le dossier")
    }

    func testEpreuveGardeUnMotSupprimeEnFin() {
        let d = diffText(original: "merci beaucoup beaucoup", result: "merci beaucoup", always: true, marking: .proof)
        XCTAssertTrue(plain(d).hasSuffix("beaucoup beaucoup"))
    }

    func testChaqueCorrectionPorteUnLienAvecLaFauteEtSaCorrection() throws {
        let d = diffText(original: "je vous envoi le dossier", result: "je vous envoie le dossier", always: true, links: true)
        let links = d.text.runs.compactMap(\.link)
        XCTAssertEqual(links.count, 1)
        let items = try XCTUnwrap(URLComponents(url: links[0], resolvingAgainstBaseURL: false)?.queryItems)
        XCTAssertEqual(items.first { $0.name == "avant" }?.value, "envoi")
        XCTAssertEqual(items.first { $0.name == "apres" }?.value, "envoie")
    }

    func testUneReformulationLargeNEstPasMarquee() {
        let d = diffText(original: "on se voit demain pour en parler", result: "Retrouvons-nous demain afin d'échanger sur ce sujet")
        XCTAssertTrue(d.text.runs.allSatisfy { $0.foregroundColor == nil })
    }

    func testResultatVide() {
        let d = diffText(original: "bonjour", result: "", always: true)
        XCTAssertEqual(plain(d), "")
    }

    func testLesBordsDuTexteDOrigineSontGardes() {
        XCTAssertEqual(keepEdges(original: "  bonjour\n", result: "Bonjour"), "  Bonjour\n")
        XCTAssertEqual(keepEdges(original: "bonjour", result: "\nBonjour  "), "Bonjour")
    }
}
