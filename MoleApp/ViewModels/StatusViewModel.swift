import Foundation

@MainActor
final class StatusViewModel: ObservableObject {
    typealias StatusProvider = @Sendable () async throws -> SystemStatus
    typealias TickStreamFactory = @Sendable () -> AsyncStream<Void>

    @Published private(set) var status: SystemStatus?
    @Published private(set) var isLoading = false
    @Published private(set) var lastUpdated: Date?
    @Published private(set) var errorMessage: String?

    private let statusProvider: StatusProvider
    private let tickStreamFactory: TickStreamFactory
    private var pollingTask: Task<Void, Never>?

    init(
        statusProvider: @escaping StatusProvider,
        tickStreamFactory: @escaping TickStreamFactory
    ) {
        self.statusProvider = statusProvider
        self.tickStreamFactory = tickStreamFactory
    }

    convenience init(runner: MoleRunner, pollInterval: TimeInterval = 2.0) {
        self.init(
            statusProvider: {
                try await runner.status()
            },
            tickStreamFactory: {
                Self.defaultTickStream(interval: pollInterval)
            }
        )
    }

    func startPolling() {
        guard pollingTask == nil else { return }

        pollingTask = Task { [weak self] in
            guard let self else { return }

            await self.fetchStatus()
            for await _ in self.tickStreamFactory() {
                if Task.isCancelled { break }
                await self.fetchStatus()
            }
        }
    }

    func stopPolling() {
        pollingTask?.cancel()
        pollingTask = nil
    }

    func fetchStatus() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let latest = try await statusProvider()
            status = latest
            lastUpdated = Date()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    nonisolated private static func defaultTickStream(interval: TimeInterval) -> AsyncStream<Void> {
        AsyncStream { continuation in
            let task = Task {
                while !Task.isCancelled {
                    try? await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
                    if Task.isCancelled { break }
                    continuation.yield(())
                }
                continuation.finish()
            }

            continuation.onTermination = { @Sendable _ in
                task.cancel()
            }
        }
    }

    deinit {
        pollingTask?.cancel()
    }
}
