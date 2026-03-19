import XCTest
@testable import MoleApp

final class StatusViewModelPollingTests: XCTestCase {
    func testStartStopPollingAndPeriodicRefresh() async throws {
        actor CallCounter {
            private(set) var value = 0

            func next() -> Int {
                value += 1
                return value
            }

            func current() -> Int {
                value
            }
        }

        let counter = CallCounter()
        var continuation: AsyncStream<Void>.Continuation?

        let stream = AsyncStream<Void> { cont in
            continuation = cont
        }

        let model = await MainActor.run {
            StatusViewModel(
                statusProvider: {
                    let call = await counter.next()
                    return SystemStatus(
                        host: "test-host",
                        healthScore: call,
                        cpu: CPUInfo(usage: 12.0, logicalCpu: 8, load: [0.2, 0.3, 0.4]),
                        memory: MemoryInfo(total: 10, used: 5, usedPercent: 50.0),
                        disks: [DiskInfo(path: "/", total: 10, used: 5, free: 5)],
                        uptime: "1h"
                    )
                },
                tickStreamFactory: {
                    stream
                }
            )
        }

        await MainActor.run {
            model.startPolling()
        }

        try await Task.sleep(nanoseconds: 200_000_000)

        let firstScore = await MainActor.run {
            model.status?.healthScore
        }
        XCTAssertEqual(firstScore, 1)

        continuation?.yield(())
        try await Task.sleep(nanoseconds: 100_000_000)

        let secondScore = await MainActor.run {
            model.status?.healthScore
        }
        XCTAssertEqual(secondScore, 2)

        await MainActor.run {
            model.stopPolling()
        }

        continuation?.yield(())
        try await Task.sleep(nanoseconds: 100_000_000)

        let finalScore = await MainActor.run {
            model.status?.healthScore
        }
        XCTAssertEqual(finalScore, 2)

        let totalCalls = await counter.current()
        XCTAssertEqual(totalCalls, 2)

        continuation?.finish()
    }
}
