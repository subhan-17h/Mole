import SwiftUI

struct CleanView: View {
    @ObservedObject var viewModel: CommandExecutionViewModel

    var body: some View {
        CommandExecutionView(
            viewModel: viewModel,
            title: "Deep Clean",
            subtitle: "Always run preview first. Review output, then explicitly confirm for real cleanup."
        )
    }
}
