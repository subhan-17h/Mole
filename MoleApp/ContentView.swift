import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var appViewModel: AppViewModel

    var body: some View {
        ZStack {
            MoleTheme.background.ignoresSafeArea()

            switch appViewModel.startupState {
            case .checking:
                ProgressView("Checking Mole binary...")
                    .tint(MoleTheme.health)
                    .foregroundColor(.white)

            case .missingBinary:
                SetupRequiredView()

            case .ready:
                mainShell
            }
        }
    }

    private var mainShell: some View {
        HStack(spacing: 0) {
            SidebarView(selectedItem: $appViewModel.selectedItem, healthScore: appViewModel.healthScore)
                .frame(width: 200)

            Rectangle()
                .fill(MoleTheme.border)
                .frame(width: 1)

            Group {
                switch appViewModel.selectedItem {
                case .status:
                    StatusView(viewModel: appViewModel.statusViewModel)
                case .clean:
                    CleanView(viewModel: appViewModel.cleanViewModel)
                case .uninstall:
                    UninstallView(viewModel: appViewModel.uninstallViewModel)
                case .purge:
                    PurgeView(viewModel: appViewModel.purgeViewModel)
                case .installer:
                    InstallerView(viewModel: appViewModel.installerViewModel)
                case .optimize:
                    OptimizeView(viewModel: appViewModel.optimizeViewModel)
                case .analyze:
                    AnalyzeView(viewModel: appViewModel.analyzeViewModel)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
