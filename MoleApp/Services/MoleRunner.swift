import Foundation

enum MoleRunnerError: LocalizedError, Equatable {
    case binaryNotFound
    case commandFailed(args: [String], exitCode: Int32)
    case commandTerminated(args: [String])
    case confirmationRequired(MoleDestructiveCommand)

    var errorDescription: String? {
        switch self {
        case .binaryNotFound:
            return "Could not find mo. Build with bundled binary or install via Homebrew."
        case let .commandFailed(args, exitCode):
            return "mo \(args.joined(separator: " ")) failed with exit code \(exitCode)."
        case let .commandTerminated(args):
            return "mo \(args.joined(separator: " ")) was terminated."
        case let .confirmationRequired(command):
            return "Confirmation is required before running \(command.rawValue) without --dry-run."
        }
    }
}

enum MoleDestructiveCommand: String, CaseIterable, Sendable {
    case clean
    case uninstall
    case optimize
    case purge
    case installer

    func arguments(for mode: MoleDestructiveMode) -> [String] {
        switch mode {
        case .preview:
            return [rawValue, "--dry-run"]
        case .execute:
            return [rawValue]
        }
    }
}

enum MoleDestructiveMode: Sendable {
    case preview
    case execute
}

actor MoleRunner {
    private let locator: MoleBinaryLocator
    private var activeProcesses: [UUID: Process] = [:]

    init(locator: MoleBinaryLocator = .live()) {
        self.locator = locator
    }

    func resolvedBinaryPath() -> String? {
        locator.locate()
    }

    func isBinaryAvailable() -> Bool {
        locator.locate() != nil
    }

    func status() async throws -> SystemStatus {
        let json = try await collect(["status", "--json"])
        return try JSONDecoder().decode(SystemStatus.self, from: Data(json.utf8))
    }

    func analyze(path: String = "~") async throws -> DiskAnalysis {
        let expandedPath = (path as NSString).expandingTildeInPath
        let json = try await collect(["analyze", "--json", expandedPath])
        return try JSONDecoder().decode(DiskAnalysis.self, from: Data(json.utf8))
    }

    func clean(mode: MoleDestructiveMode, userConfirmed: Bool) throws -> AsyncThrowingStream<String, Error> {
        try destructiveStream(.clean, mode: mode, userConfirmed: userConfirmed)
    }

    func uninstall(mode: MoleDestructiveMode, userConfirmed: Bool) throws -> AsyncThrowingStream<String, Error> {
        try destructiveStream(.uninstall, mode: mode, userConfirmed: userConfirmed)
    }

    func optimize(mode: MoleDestructiveMode, userConfirmed: Bool) throws -> AsyncThrowingStream<String, Error> {
        try destructiveStream(.optimize, mode: mode, userConfirmed: userConfirmed)
    }

    func purge(mode: MoleDestructiveMode, userConfirmed: Bool) throws -> AsyncThrowingStream<String, Error> {
        try destructiveStream(.purge, mode: mode, userConfirmed: userConfirmed)
    }

    func installer(mode: MoleDestructiveMode, userConfirmed: Bool) throws -> AsyncThrowingStream<String, Error> {
        try destructiveStream(.installer, mode: mode, userConfirmed: userConfirmed)
    }

    func destructiveStream(
        _ command: MoleDestructiveCommand,
        mode: MoleDestructiveMode,
        userConfirmed: Bool
    ) throws -> AsyncThrowingStream<String, Error> {
        if mode == .execute, !userConfirmed {
            throw MoleRunnerError.confirmationRequired(command)
        }
        return try stream(command.arguments(for: mode))
    }

    func stream(_ args: [String]) throws -> AsyncThrowingStream<String, Error> {
        let executablePath = try requireBinaryPath()

        return AsyncThrowingStream { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: executablePath)
            process.arguments = args

            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe

            let processID = UUID()
            let lock = NSLock()
            var pendingBuffer = Data()

            func flushBufferedLines(finalFlush: Bool = false) {
                lock.lock()
                defer { lock.unlock() }

                while let newLineRange = pendingBuffer.range(of: Data([0x0A])) {
                    let lineData = pendingBuffer.subdata(in: 0 ..< newLineRange.lowerBound)
                    pendingBuffer.removeSubrange(0 ... newLineRange.lowerBound)

                    if let line = String(data: lineData, encoding: .utf8) {
                        let trimmed = line.trimmingCharacters(in: .newlines)
                        if !trimmed.isEmpty {
                            continuation.yield(trimmed)
                        }
                    }
                }

                if finalFlush, !pendingBuffer.isEmpty {
                    if let lastLine = String(data: pendingBuffer, encoding: .utf8) {
                        let trimmed = lastLine.trimmingCharacters(in: .newlines)
                        if !trimmed.isEmpty {
                            continuation.yield(trimmed)
                        }
                    }
                    pendingBuffer.removeAll(keepingCapacity: false)
                }
            }

            pipe.fileHandleForReading.readabilityHandler = { handle in
                let data = handle.availableData
                guard !data.isEmpty else { return }

                lock.lock()
                pendingBuffer.append(data)
                lock.unlock()

                flushBufferedLines()
            }

            process.terminationHandler = { _ in
                pipe.fileHandleForReading.readabilityHandler = nil
                flushBufferedLines(finalFlush: true)

                Task {
                    await self.unregisterProcess(id: processID)
                }

                if process.terminationReason == .exit {
                    if process.terminationStatus == 0 {
                        continuation.finish()
                    } else {
                        continuation.finish(throwing: MoleRunnerError.commandFailed(args: args, exitCode: process.terminationStatus))
                    }
                } else {
                    continuation.finish(throwing: MoleRunnerError.commandTerminated(args: args))
                }
            }

            do {
                try process.run()
                Task {
                    await self.registerProcess(process, id: processID)
                }
            } catch {
                pipe.fileHandleForReading.readabilityHandler = nil
                continuation.finish(throwing: error)
                return
            }

            continuation.onTermination = { @Sendable _ in
                pipe.fileHandleForReading.readabilityHandler = nil
                Task {
                    await self.terminateProcess(id: processID)
                }
            }
        }
    }

    func collect(_ args: [String]) async throws -> String {
        let process = try configuredProcess(args: args)

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe

        try process.run()
        let output = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            throw MoleRunnerError.commandFailed(args: args, exitCode: process.terminationStatus)
        }

        return String(data: output, encoding: .utf8) ?? ""
    }

    func cancelAllRunningCommands() {
        for (id, process) in activeProcesses {
            if process.isRunning {
                process.terminate()
            }
            activeProcesses.removeValue(forKey: id)
        }
    }

    private func requireBinaryPath() throws -> String {
        guard let path = locator.locate() else {
            throw MoleRunnerError.binaryNotFound
        }
        return path
    }

    private func configuredProcess(args: [String]) throws -> Process {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: try requireBinaryPath())
        process.arguments = args
        return process
    }

    private func registerProcess(_ process: Process, id: UUID) {
        activeProcesses[id] = process
    }

    private func unregisterProcess(id: UUID) {
        activeProcesses.removeValue(forKey: id)
    }

    private func terminateProcess(id: UUID) {
        guard let process = activeProcesses[id] else { return }
        if process.isRunning {
            process.terminate()
        }
        activeProcesses.removeValue(forKey: id)
    }
}
