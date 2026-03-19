import SwiftUI

struct UninstallView: View {
    @ObservedObject var viewModel: UninstallViewModel

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Applications")
                        .font(.custom("DM Sans", size: 16))
                        .foregroundColor(.white.opacity(0.9))

                    Spacer()

                    Button("Refresh") {
                        viewModel.refreshApplications()
                    }
                    .buttonStyle(MoleActionButtonStyle(color: MoleTheme.info))
                }

                if let loadError = viewModel.loadError {
                    Text(loadError)
                        .font(.custom("DM Mono", size: 11))
                        .foregroundColor(MoleTheme.danger)
                }

                List(viewModel.apps) { app in
                    Toggle(isOn: binding(for: app)) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(app.name)
                                .font(.custom("DM Sans", size: 12))
                            Text(app.url.path)
                                .lineLimit(1)
                                .font(.custom("DM Mono", size: 10))
                                .foregroundColor(.secondary)
                        }
                    }
                    .toggleStyle(.checkbox)
                }
                .scrollContentBackground(.hidden)
                .background(MoleTheme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 10))

                Text("Selected: \(viewModel.selectedCount)")
                    .font(.custom("DM Mono", size: 11))
                    .foregroundColor(.white.opacity(0.45))
            }
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(MoleTheme.cardBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(MoleTheme.border, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 10))

            CommandExecutionView(
                viewModel: viewModel.commandViewModel,
                title: "Uninstall",
                subtitle: "Preview first. Mole currently handles final app selection interactively during command execution."
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(MoleTheme.cardBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(MoleTheme.border, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .padding(20)
        .background(MoleTheme.background)
    }

    private func binding(for app: InstalledApp) -> Binding<Bool> {
        Binding(
            get: {
                viewModel.selectedAppIDs.contains(app.id)
            },
            set: { isSelected in
                if isSelected {
                    viewModel.selectedAppIDs.insert(app.id)
                } else {
                    viewModel.selectedAppIDs.remove(app.id)
                }
            }
        )
    }
}
