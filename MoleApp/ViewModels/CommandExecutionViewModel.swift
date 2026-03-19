import Foundation

@MainActor
final class CommandExecutionViewModel: ObservableObject {
    let command: MoleDestructiveCommand

    @Published private(set) var state: CommandState = .idle
    @Published private(set) var previewLines: [String] = []
    @Published private(set) var runLines: [String] = []
    @Published private(set) var statusLine: String?

    private let runner: MoleRunner
    private var streamTask: Task<Void, Never>?
    private var previewCompleted = false

    init(command: MoleDestructiveCommand, runner: MoleRunner) {
        self.command = command
        self.runner = runner
    }

    var canConfirmRun: Bool {
        previewCompleted && state == .awaitingConfirmation
    }

    func startPreview() {
        start(mode: .preview, userConfirmed: false)
    }

    func confirmAndRun() {
        guard previewCompleted else {
            state = .failed("Run blocked. You must complete a dry-run preview first.")
            return
        }

        start(mode: .execute, userConfirmed: true)
    }

    func cancel() {
        stopCurrentTask(resetStateToIdle: true)
    }

    private func start(mode: MoleDestructiveMode, userConfirmed: Bool) {
        stopCurrentTask(resetStateToIdle: false)

        switch mode {
        case .preview:
            state = .previewing
            statusLine = "Running preview..."
            previewLines.removeAll()
            previewCompleted = false
        case .execute:
            state = .running
            statusLine = "Running command..."
            runLines.removeAll()
        }

        streamTask = Task { [weak self] in
            guard let self else { return }

            do {
                let stream = try await self.runner.destructiveStream(self.command, mode: mode, userConfirmed: userConfirmed)

                for try await line in stream {
                    if Task.isCancelled { break }
                    await MainActor.run {
                        switch mode {
                        case .preview:
                            self.previewLines.append(line)
                        case .execute:
                            self.runLines.append(line)
                        }
                    }
                }

                await MainActor.run {
                    switch mode {
                    case .preview:
                        self.previewCompleted = true
                        self.state = .awaitingConfirmation
                        self.statusLine = "Preview complete. Confirm to run for real."
                    case .execute:
                        self.state = .finished
                        self.statusLine = "Command finished."
                    }
                }
            } catch {
                if Task.isCancelled { return }

                await MainActor.run {
                    self.state = .failed(error.localizedDescription)
                    self.statusLine = "Command failed."
                }
            }
        }
    }

    private func stopCurrentTask(resetStateToIdle: Bool) {
        streamTask?.cancel()
        streamTask = nil

        Task {
            await runner.cancelAllRunningCommands()
        }

        if resetStateToIdle {
            state = .idle
            statusLine = "Cancelled."
            previewCompleted = false
        }
    }
}
