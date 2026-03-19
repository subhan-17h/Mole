import Foundation

@MainActor
final class AppViewModel: ObservableObject {
    enum StartupState: Equatable {
        case checking
        case ready(String)
        case missingBinary
    }

    @Published private(set) var startupState: StartupState = .checking
    @Published var selectedItem: NavigationItem = .status

    let runner: MoleRunner
    let statusViewModel: StatusViewModel
    let cleanViewModel: CommandExecutionViewModel
    let optimizeViewModel: CommandExecutionViewModel
    let purgeViewModel: CommandExecutionViewModel
    let installerViewModel: CommandExecutionViewModel
    let uninstallViewModel: UninstallViewModel
    let analyzeViewModel: AnalyzeViewModel

    init(runner: MoleRunner = MoleRunner()) {
        self.runner = runner

        statusViewModel = StatusViewModel(runner: runner)
        cleanViewModel = CommandExecutionViewModel(command: .clean, runner: runner)
        optimizeViewModel = CommandExecutionViewModel(command: .optimize, runner: runner)
        purgeViewModel = CommandExecutionViewModel(command: .purge, runner: runner)
        installerViewModel = CommandExecutionViewModel(command: .installer, runner: runner)

        let uninstallCommandVM = CommandExecutionViewModel(command: .uninstall, runner: runner)
        uninstallViewModel = UninstallViewModel(commandViewModel: uninstallCommandVM)
        analyzeViewModel = AnalyzeViewModel(runner: runner)

        Task {
            await bootstrap()
        }
    }

    var healthScore: Int? {
        statusViewModel.status?.healthScore
    }

    private func bootstrap() async {
        if let path = await runner.resolvedBinaryPath() {
            startupState = .ready(path)
            statusViewModel.startPolling()
            uninstallViewModel.refreshApplications()
            analyzeViewModel.runAnalysis()
        } else {
            startupState = .missingBinary
        }
    }
}
