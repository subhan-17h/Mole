import SwiftUI

struct OptimizeView: View {
    @ObservedObject var viewModel: CommandExecutionViewModel

    var body: some View {
        CommandExecutionView(
            viewModel: viewModel,
            title: "Optimize",
            subtitle: "Use dry-run preview before applying service and cache optimizations."
        )
    }
}
