import XCTest
@testable import MoleApp

final class SystemStatusDecodingTests: XCTestCase {
    func testDecodesStatusFixture() throws {
        let data = fixtureData(named: "status_fixture")
        let decoded = try JSONDecoder().decode(SystemStatus.self, from: data)

        XCTAssertEqual(decoded.host, "MacBook-Pro.local")
        XCTAssertEqual(decoded.healthScore, 92)
        XCTAssertEqual(decoded.cpu.logicalCpu, 12)
        XCTAssertEqual(decoded.memory.usedPercent, 45.8, accuracy: 0.001)
        XCTAssertEqual(decoded.disks.first?.path, "/")
    }

    func testDecodesAnalyzeFixture() throws {
        let data = fixtureData(named: "analyze_fixture")
        let decoded = try JSONDecoder().decode(DiskAnalysis.self, from: data)

        XCTAssertFalse(decoded.path.isEmpty)
        XCTAssertFalse(decoded.entries.isEmpty)
        XCTAssertGreaterThan(decoded.totalSize, 0)
        XCTAssertGreaterThan(decoded.totalFiles, 0)
    }
}
