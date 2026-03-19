import SwiftUI

struct CommandExecutionView: View {
    @ObservedObject var viewModel: CommandExecutionViewModel
    let title: String
    let subtitle: String

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(title)
                    .font(.custom("DM Sans", size: 18))
                    .foregroundColor(.white.opacity(0.9))

                Text(subtitle)
                    .font(.custom("DM Sans", size: 13))
                    .foregroundColor(.white.opacity(0.62))

                HStack(spacing: 10) {
                    Button("Preview (--dry-run)") {
                        viewModel.startPreview()
                    }
                    .buttonStyle(MoleActionButtonStyle(color: MoleTheme.info))

                    Button("Run For Real") {
                        viewModel.confirmAndRun()
                    }
                    .buttonStyle(MoleActionButtonStyle(color: MoleTheme.health))
                    .disabled(!viewModel.canConfirmRun)

                    Button("Cancel") {
                        viewModel.cancel()
                    }
                    .buttonStyle(MoleActionButtonStyle(color: MoleTheme.danger))
                }

                if let statusLine = viewModel.statusLine {
                    Text(statusLine)
                        .font(.custom("DM Mono", size: 11))
                        .foregroundColor(colorForState(viewModel.state))
                }

                HStack(alignment: .top, spacing: 12) {
                    logPanel(title: "Preview", lines: viewModel.previewLines)
                    logPanel(title: "Run", lines: viewModel.runLines)
                }
            }
            .padding(20)
        }
        .background(MoleTheme.background)
    }

    private func logPanel(title: String, lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.custom("DM Sans", size: 11))
                .foregroundColor(.white.opacity(0.35))

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(.custom("DM Mono", size: 11))
                            .foregroundColor(.white.opacity(0.82))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .frame(minHeight: 200, maxHeight: 320)
            .padding(10)
            .background(Color.black.opacity(0.35))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(MoleTheme.border, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .frame(maxWidth: .infinity)
    }

    private func colorForState(_ state: CommandState) -> Color {
        switch state {
        case .idle:
            return .white.opacity(0.4)
        case .previewing, .running:
            return MoleTheme.info
        case .awaitingConfirmation:
            return MoleTheme.warning
        case .finished:
            return MoleTheme.health
        case .failed:
            return MoleTheme.danger
        }
    }
}

struct MoleActionButtonStyle: ButtonStyle {
    let color: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.custom("DM Sans", size: 12))
            .foregroundColor(color)
            .padding(.vertical, 8)
            .padding(.horizontal, 14)
            .background(color.opacity(configuration.isPressed ? 0.2 : 0.12))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(color.opacity(0.24), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
