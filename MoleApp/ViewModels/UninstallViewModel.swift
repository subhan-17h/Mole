import Foundation

@MainActor
final class UninstallViewModel: ObservableObject {
    @Published private(set) var apps: [InstalledApp] = []
    @Published var selectedAppIDs: Set<InstalledApp.ID> = []
    @Published private(set) var loadError: String?

    let commandViewModel: CommandExecutionViewModel

    init(commandViewModel: CommandExecutionViewModel) {
        self.commandViewModel = commandViewModel
    }

    var selectedCount: Int {
        selectedAppIDs.count
    }

    func refreshApplications() {
        do {
            apps = try discoverApplications()
            loadError = nil
        } catch {
            loadError = error.localizedDescription
        }
    }

    private func discoverApplications() throws -> [InstalledApp] {
        let fm = FileManager.default
        let roots = [
            URL(fileURLWithPath: "/Applications", isDirectory: true),
            URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Applications", isDirectory: true)
        ]

        var found: [InstalledApp] = []
        let keys: Set<URLResourceKey> = [.nameKey, .isDirectoryKey, .contentModificationDateKey, .fileSizeKey]

        for root in roots where fm.fileExists(atPath: root.path) {
            let entries = try fm.contentsOfDirectory(at: root, includingPropertiesForKeys: Array(keys), options: [.skipsHiddenFiles])
            for entry in entries where entry.pathExtension.lowercased() == "app" {
                let values = try entry.resourceValues(forKeys: keys)
                let name = (values.name ?? entry.deletingPathExtension().lastPathComponent)
                let modifiedAt = values.contentModificationDate ?? .distantPast
                let size = Int64(values.fileSize ?? 0)

                found.append(InstalledApp(url: entry, name: name, sizeInBytes: size, modifiedAt: modifiedAt))
            }
        }

        return found.sorted { lhs, rhs in
            lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
    }
}
