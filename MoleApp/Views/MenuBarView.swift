import SwiftUI

struct MenuBarView: View {
    @EnvironmentObject private var appViewModel: AppViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Mole")
                .font(.custom("DM Sans", size: 14))

            HStack {
                Text("Health")
                Spacer()
                Text("\(appViewModel.healthScore ?? 0)")
                    .foregroundColor(MoleTheme.health)
                    .font(.custom("DM Mono", size: 12))
            }
            .font(.custom("DM Sans", size: 12))

            Divider()

            Button("Open Status") {
                appViewModel.selectedItem = .status
                NSApp.activate(ignoringOtherApps: true)
            }

            Button("Open Deep Clean") {
                appViewModel.selectedItem = .clean
                NSApp.activate(ignoringOtherApps: true)
            }

            Button("Quit Mole") {
                NSApplication.shared.terminate(nil)
            }
        }
        .padding(12)
        .frame(width: 220)
    }
}
