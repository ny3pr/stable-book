import XCTest
@testable import StarStableTracker

final class BackupFileTests: XCTestCase {
    private func write(_ text: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".json")
        try text.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    func testRoundTrip() throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(BackupFile(collected: ["a", "b"]))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".json")
        try data.write(to: url)
        XCTAssertEqual(try BackupFile.read(from: url).collected, ["a", "b"])
    }

    func testRejectsGarbage() throws {
        XCTAssertThrowsError(try BackupFile.read(from: write("not json"))) {
            XCTAssertEqual($0 as? BackupFile.ImportError, .unreadable)
        }
    }

    func testRejectsNewerVersion() throws {
        let json = #"{"version": 99, "exportedAt": "2026-01-01T00:00:00Z", "collected": []}"#
        XCTAssertThrowsError(try BackupFile.read(from: write(json))) {
            XCTAssertEqual($0 as? BackupFile.ImportError, .newerVersion)
        }
    }

    func testCatalogHasUniqueIDsAndNotes() {
        let items = Catalog.shared.collections.flatMap(\.allItems)
        XCTAssertEqual(Set(items.map(\.id)).count, items.count)
        XCTAssertTrue(items.allSatisfy { !$0.note.isEmpty })
        // The personal-use ssodb catalogue is optional, so only the wiki data has a fixed size.
        XCTAssertEqual(items.filter { !$0.id.hasPrefix("ssodb-") }.count, 641)
    }
}
