import SwiftUI

@main
struct MoleAppApp: App {
    @StateObject private var appViewModel = AppViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appViewModel)
                .frame(minWidth: 900, minHeight: 580)
        }
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(replacing: .newItem) { }
        }

        MenuBarExtra("Mole", systemImage: "circle.fill") {
            MenuBarView()
                .environmentObject(appViewModel)
        }
    }
}
