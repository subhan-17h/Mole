import Foundation

struct SystemStatus: Codable, Equatable {
    let host: String
    let healthScore: Int
    let cpu: CPUInfo
    let memory: MemoryInfo
    let disks: [DiskInfo]
    let uptime: String

    enum CodingKeys: String, CodingKey {
        case host, uptime, disks
        case healthScore = "health_score"
        case cpu, memory
    }
}

struct CPUInfo: Codable, Equatable {
    let usage: Double
    let logicalCpu: Int
    let load: [Double]

    enum CodingKeys: String, CodingKey {
        case usage
        case logicalCpu = "logical_cpu"
        case load
    }
}

struct MemoryInfo: Codable, Equatable {
    let total: Int
    let used: Int
    let usedPercent: Double

    enum CodingKeys: String, CodingKey {
        case total, used
        case usedPercent = "used_percent"
    }
}

struct DiskInfo: Codable, Equatable, Identifiable {
    var id: String { path }

    let path: String
    let total: Int
    let used: Int
    let free: Int
}
