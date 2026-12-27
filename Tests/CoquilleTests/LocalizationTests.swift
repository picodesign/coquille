import XCTest
@testable import Coquille

/// Les phrases du code et les tables de `Localization/` doivent rester d’accord.
final class LocalizationTests: XCTestCase {
    private static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private func matches(_ pattern: String, in text: String, group: Int = 0) throws -> [String] {
        try NSRegularExpression(pattern: pattern).matches(in: text, range: NSRange(text.startIndex..., in: text))
            .compactMap { Range($0.range(at: group), in: text).map { String(text[$0]) } }
    }

    /// Toutes les phrases passées à `L("…")` dans le code.
    private func keysInCode() throws -> Set<String> {
        let dir = Self.root.appendingPathComponent("Sources/Coquille")
        var keys = Set<String>()
        for f in try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) where f.pathExtension == "swift" {
            keys.formUnion(try matches(#"\bL\("((?:[^"\\]|\\.)*)""#, in: String(contentsOf: f, encoding: .utf8), group: 1))
        }
        return keys
    }

    private func tables() throws -> [String: [String: String]] {
        let dir = Self.root.appendingPathComponent("Localization")
        var all: [String: [String: String]] = [:]
        for d in try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) where d.pathExtension == "lproj" {
            let data = try Data(contentsOf: d.appendingPathComponent("Localizable.strings"))
            all[d.deletingPathExtension().lastPathComponent] =
                try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: String] ?? [:]
        }
        return all
    }

    func testChaqueLangueTraduitToutesLesPhrases() throws {
        let code = try keysInCode()
        XCTAssertGreaterThan(code.count, 100)
        let all = try tables()
        XCTAssertNotNil(all["fr"]); XCTAssertNotNil(all["en"])
        for (lang, table) in all where lang != "fr" {
            XCTAssertEqual(code.subtracting(table.keys), [], "\(lang) : phrases sans traduction")
            XCTAssertEqual(Set(table.keys).subtracting(code), [], "\(lang) : phrases qui ne servent plus")
            XCTAssertEqual(table.filter { $0.value.isEmpty }.map(\.key), [], "\(lang) : traductions vides")
        }
    }

    /// Un « %@ » de trop ou dans le désordre ferait planter l’app ou afficherait n’importe quoi.
    func testLesTraductionsGardentLesValeursInsereesDansLOrdre() throws {
        let spec = "%(?:[0-9]+\\$)?(?:@|ld)"
        for (lang, table) in try tables() {
            for (key, value) in table {
                XCTAssertEqual(try matches(spec, in: value), try matches(spec, in: key), "\(lang) : \(key)")
            }
        }
    }

    func testLaConsigneSuitLaLangueDeLInterface() {
        for mode in Mode.allCases {
            XCTAssertTrue(mode.system(in: "fr-CA").contains("Garde la langue d'origine"))
            XCTAssertTrue(mode.system(in: "de").contains("never translate it"))
        }
        XCTAssertTrue(Why.system(in: "fr").contains("Source :"))
        XCTAssertTrue(Why.system(in: "de").contains("Write your answer in German"))
    }
}
