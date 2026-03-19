import Foundation

struct InstalledApp: Identifiable, Hashable {
    var id: URL { url }

    let url: URL
    let name: String
    let sizeInBytes: Int64
    let modifiedAt: Date
}
