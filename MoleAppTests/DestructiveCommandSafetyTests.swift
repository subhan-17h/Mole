import XCTest
@testable import MoleApp

final class DestructiveCommandSafetyTests: XCTestCase {
    func testExecuteWithoutConfirmationIsBlocked() async {
        let runner = MoleRunner(
            locator: MoleBinaryLocator(
                bundledPathProvider: { nil },
                fallbackPaths: [],
                isExecutable: { _ in false }
            )
        )

        do {
            _ = try await runner.destructiveStream(.clean, mode: .execute, userConfirmed: false)
            XCTFail("Expected confirmationRequired error")
        } catch let error as MoleRunnerError {
            XCTAssertEqual(error, .confirmationRequired(.clean))
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testExecuteWithConfirmationStillNeedsBinary() async {
        let runner = MoleRunner(
            locator: MoleBinaryLocator(
                bundledPathProvider: { nil },
                fallbackPaths: [],
                isExecutable: { _ in false }
            )
        )

        do {
            _ = try await runner.destructiveStream(.clean, mode: .execute, userConfirmed: true)
            XCTFail("Expected binaryNotFound error")
        } catch let error as MoleRunnerError {
            XCTAssertEqual(error, .binaryNotFound)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
}
