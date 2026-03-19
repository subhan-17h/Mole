import XCTest
@testable import MoleApp

final class MoleBinaryLocatorTests: XCTestCase {
    func testPrefersBundledBinaryWhenExecutable() {
        let locator = MoleBinaryLocator(
            bundledPathProvider: { "/app/Contents/MacOS/mo" },
            fallbackPaths: ["/opt/homebrew/bin/mo"],
            isExecutable: { path in
                path == "/app/Contents/MacOS/mo"
            }
        )

        XCTAssertEqual(locator.locate(), "/app/Contents/MacOS/mo")
    }

    func testFallsBackToHomebrewWhenBundledMissing() {
        let locator = MoleBinaryLocator(
            bundledPathProvider: { nil },
            fallbackPaths: ["/opt/homebrew/bin/mo"],
            isExecutable: { path in
                path == "/opt/homebrew/bin/mo"
            }
        )

        XCTAssertEqual(locator.locate(), "/opt/homebrew/bin/mo")
    }

    func testReturnsNilWhenNoBinaryExists() {
        let locator = MoleBinaryLocator(
            bundledPathProvider: { nil },
            fallbackPaths: ["/opt/homebrew/bin/mo"],
            isExecutable: { _ in false }
        )

        XCTAssertNil(locator.locate())
    }
}
