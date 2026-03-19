import Foundation

@MainActor
final class AnalyzeViewModel: ObservableObject {
    @Published var targetPath: String = "~"
    @Published private(set) var analysis: DiskAnalysis?
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?

    private let runner: MoleRunner

    init(runner: MoleRunner) {
        self.runner = runner
    }

    func runAnalysis() {
        Task {
            await analyze()
        }
    }

    func analyze() async {
        isLoading = true
        defer { isLoading = false }

        do {
            analysis = try await runner.analyze(path: targetPath)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
