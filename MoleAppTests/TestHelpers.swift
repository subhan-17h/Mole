import Foundation
import XCTest

func fixtureData(named name: String, file: StaticString = #filePath, line: UInt = #line) -> Data {
    let bundle = Bundle(for: FixtureAnchor.self)
    let bundleURL = bundle.url(forResource: name, withExtension: "json")
    let sourceURL = URL(fileURLWithPath: "\(file)")
        .deletingLastPathComponent()
        .appendingPathComponent("Fixtures/\(name).json")
    let resolvedURL = bundleURL ?? (FileManager.default.fileExists(atPath: sourceURL.path) ? sourceURL : nil)

    guard let url = resolvedURL else {
        XCTFail("Missing fixture: \(name).json (checked bundle and \(sourceURL.path))", file: file, line: line)
        return Data()
    }

    do {
        return try Data(contentsOf: url)
    } catch {
        XCTFail("Failed to load fixture \(name).json: \(error)", file: file, line: line)
        return Data()
    }
}

private final class FixtureAnchor {}
