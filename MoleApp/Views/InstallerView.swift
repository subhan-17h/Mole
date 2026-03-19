import SwiftUI

struct InstallerView: View {
    @ObservedObject var viewModel: CommandExecutionViewModel

    var body: some View {
        CommandExecutionView(
            viewModel: viewModel,
            title: "Installer Cleanup",
            subtitle: "Find old installers with --dry-run before removal."
        )
    }
}
