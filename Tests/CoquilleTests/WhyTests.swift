import XCTest
@testable import Coquille

final class WhyTests: XCTestCase {
    func testLaRegleEtLaSourceSontSeparees() {
        let w = Why(old: "envoi", new: "envoie", text: "Le verbe envoyer prend un e à la première personne.\nSource : Bescherelle, envoyer")
        XCTAssertEqual(w.rule, "Le verbe envoyer prend un e à la première personne.")
        XCTAssertEqual(w.source, "Bescherelle, envoyer")
    }

    func testUneReponseSansSourceGardeToutLeTexte() {
        let w = Why(old: "a", new: "à", text: "Préposition, donc avec accent.")
        XCTAssertEqual(w.rule, "Préposition, donc avec accent.")
        XCTAssertNil(w.source)
    }

    func testTantQueLaRegleNEstPasArriveeIlNYARien() {
        let w = Why(old: "a", new: "à")
        XCTAssertEqual(w.rule, "")
        XCTAssertNil(w.source)
    }

    func testSeuleLaDerniereMentionDeSourceCompte() {
        let w = Why(old: "a", new: "à", text: "Le mot « Source : » reste dans la règle.\nSource\u{202F}: Grevisse")
        XCTAssertEqual(w.rule, "Le mot « Source : » reste dans la règle.")
        XCTAssertEqual(w.source, "Grevisse")
    }
}
