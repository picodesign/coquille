import XCTest
@testable import Coquille

final class ProviderTests: XCTestCase {
    func testLeModeleConseilleEstLeNomExactQuandIlExiste() {
        let list = ["claude-opus-5-5", "claude-haiku-5-5", "claude-haiku-4-5"]
        XCTAssertEqual(Provider.anthropic.pick(from: list), "claude-haiku-5-5")
    }

    func testSansNomExactOnPrendUnModeleDeLaMemeFamille() {
        XCTAssertEqual(Provider.google.pick(from: ["gemini-9-pro", "gemini-9-flash"]), "gemini-9-flash")
        XCTAssertEqual(Provider.openai.pick(from: ["gpt-9", "gpt-9-mini"]), "gpt-9-mini")
    }

    func testSansRienDeConnuOnPrendLePremier() {
        XCTAssertEqual(Provider.mistral.pick(from: ["inconnu-a", "inconnu-b"]), "inconnu-a")
        XCTAssertEqual(Provider.mistral.pick(from: []), "")
    }

    func testLeConseilEcarteLesModelesQuiNeLisentPasDeTexte() {
        let kept = API.textOnly(["gpt-9-mini", "text-embedding-9", "whisper-2", "gpt-9-mini-tts"])
        XCTAssertEqual(kept, ["gpt-9-mini"])
    }

    func testChaqueErreurDitQuoiFaire() {
        XCTAssertTrue(Provider.google.explain(401).contains("refuse cette clé"))
        XCTAssertTrue(Provider.openai.explain(402).contains("crédit"))
        XCTAssertTrue(Provider.mistral.explain(404, model: "vieux").contains("« vieux »"))
        XCTAssertTrue(Provider.kimi.explain(503).contains("indisponible"))
    }

    func testChaqueFournisseurAUneAdresseEtUnePageDeCles() {
        for p in Provider.allCases {
            XCTAssertEqual(URL(string: p.base)?.scheme, "https")
            XCTAssertEqual(p.keysPage.scheme, "https")
        }
    }
}
