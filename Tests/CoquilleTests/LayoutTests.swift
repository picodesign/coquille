import XCTest
@testable import Coquille

@MainActor
final class LayoutTests: XCTestCase {
    func testLaToucheTrouveeEcritBienLaLettre() {
        for l in ["a", "c", "r", "v"] {
            XCTAssertEqual(Layout.character(Layout.code(for: l, fallback: 0))?.lowercased(), l)
        }
    }

    func testUneLettreIntrouvableGardeSaPlaceHabituelle() {
        XCTAssertEqual(Layout.code(for: "introuvable", fallback: 8), 8)
    }
}
