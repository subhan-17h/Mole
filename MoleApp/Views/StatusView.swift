import SwiftUI

struct StatusView: View {
    @ObservedObject var viewModel: StatusViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("System Status")
                        .font(.custom("DM Sans", size: 18))
                        .foregroundColor(.white.opacity(0.88))

                    Spacer()

                    if let host = viewModel.status?.host {
                        Text(host)
                            .font(.custom("DM Mono", size: 11))
                            .foregroundColor(.white.opacity(0.35))
                    }
                }

                if let status = viewModel.status {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 4), spacing: 12) {
                        StatCard(title: "CPU", value: "\(Int(status.cpu.usage))%", subtitle: "\(status.cpu.logicalCpu) logical cores", progress: status.cpu.usage / 100.0, tint: MoleTheme.health)

                        StatCard(title: "Memory", value: percent(status.memory.usedPercent), subtitle: bytes(status.memory.used) + " used", progress: status.memory.usedPercent / 100.0, tint: MoleTheme.info)

                        StatCard(title: "Disks", value: "\(status.disks.count)", subtitle: status.disks.first?.path ?? "-", progress: 0.45, tint: MoleTheme.warning)

                        StatCard(title: "Health", value: "\(status.healthScore)", subtitle: "Uptime: \(status.uptime)", progress: min(Double(status.healthScore) / 100.0, 1.0), tint: MoleTheme.health)
                    }

                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("LOAD")
                                .font(.custom("DM Sans", size: 11))
                                .foregroundColor(.white.opacity(0.35))

                            ForEach(Array(status.cpu.load.enumerated()), id: \.offset) { index, value in
                                HStack {
                                    Text("avg\(index + 1)")
                                        .font(.custom("DM Mono", size: 11))
                                        .foregroundColor(.white.opacity(0.55))
                                    Spacer()
                                    Text(String(format: "%.2f", value))
                                        .font(.custom("DM Mono", size: 11))
                                        .foregroundColor(.white.opacity(0.78))
                                }
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(MoleTheme.cardBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(MoleTheme.border, lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 10))

                        VStack(alignment: .leading, spacing: 10) {
                            Text("DISKS")
                                .font(.custom("DM Sans", size: 11))
                                .foregroundColor(.white.opacity(0.35))

                            ForEach(status.disks) { disk in
                                HStack {
                                    Text(disk.path)
                                        .lineLimit(1)
                                        .font(.custom("DM Sans", size: 12))
                                        .foregroundColor(.white.opacity(0.7))
                                    Spacer()
                                    Text(bytes(disk.free) + " free")
                                        .font(.custom("DM Mono", size: 11))
                                        .foregroundColor(.white.opacity(0.45))
                                }
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(MoleTheme.cardBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(MoleTheme.border, lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                } else if viewModel.isLoading {
                    ProgressView("Loading status...")
                        .tint(MoleTheme.health)
                } else {
                    Text(viewModel.errorMessage ?? "No status data yet")
                        .font(.custom("DM Sans", size: 13))
                        .foregroundColor(.white.opacity(0.6))
                }

                if let lastUpdated = viewModel.lastUpdated {
                    Text("Updated: \(lastUpdated.formatted(date: .omitted, time: .standard))")
                        .font(.custom("DM Mono", size: 11))
                        .foregroundColor(.white.opacity(0.32))
                }
            }
            .padding(20)
        }
        .background(MoleTheme.background)
    }

    private func bytes(_ value: Int) -> String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(value))
    }

    private func percent(_ value: Double) -> String {
        "\(Int(value))%"
    }
}

private struct StatCard: View {
    let title: String
    let value: String
    let subtitle: String
    let progress: Double
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.custom("DM Sans", size: 11))
                .foregroundColor(.white.opacity(0.32))

            Text(value)
                .font(.custom("DM Mono", size: 22))
                .foregroundColor(.white.opacity(0.9))

            Text(subtitle)
                .font(.custom("DM Sans", size: 11))
                .foregroundColor(.white.opacity(0.3))

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.white.opacity(0.07))
                    Capsule()
                        .fill(tint)
                        .frame(width: proxy.size.width * max(min(progress, 1.0), 0.0))
                }
            }
            .frame(height: 4)
        }
        .padding(14)
        .background(MoleTheme.cardBackground)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(MoleTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}
