import Foundation

struct DiskAnalysis: Codable, Equatable {
    let path: String
    let entries: [DiskEntry]
    let totalSize: Int
    let totalFiles: Int

    enum CodingKeys: String, CodingKey {
        case path, entries
        case totalSize = "total_size"
        case totalFiles = "total_files"
    }
}

struct DiskEntry: Codable, Equatable, Identifiable {
    var id: String { path }

    let name: String
    let path: String
    let size: Int
    let isDir: Bool

    enum CodingKeys: String, CodingKey {
        case name, path, size
        case isDir = "is_dir"
    }
}
