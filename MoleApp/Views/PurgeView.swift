import SwiftUI

struct PurgeView: View {
    @ObservedObject var viewModel: CommandExecutionViewModel

    var body: some View {
        CommandExecutionView(
            viewModel: viewModel,
            title: "Project Purge",
            subtitle: "Preview candidate build artifacts first, then confirm purge."
        )
    }
}
