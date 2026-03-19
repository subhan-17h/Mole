import SwiftUI

struct AnalyzeView: View {
    @ObservedObject var viewModel: AnalyzeViewModel

    private let palette: [Color] = [
        MoleTheme.health,
        MoleTheme.info,
        MoleTheme.warning,
        MoleTheme.danger,
        Color.white.opacity(0.5)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Disk Analyzer")
                    .font(.custom("DM Sans", size: 18))
                    .foregroundColor(.white.opacity(0.9))

                HStack(spacing: 10) {
                    TextField("Path", text: $viewModel.targetPath)
                        .textFieldStyle(.plain)
                        .font(.custom("DM Mono", size: 12))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(MoleTheme.cardBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(MoleTheme.border, lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 8))

                    Button("Analyze") {
                        viewModel.runAnalysis()
                    }
                    .buttonStyle(MoleActionButtonStyle(color: MoleTheme.info))
                }

                if let analysis = viewModel.analysis {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Path: \(analysis.path)")
                            .font(.custom("DM Mono", size: 11))
                            .foregroundColor(.white.opacity(0.52))

                        Canvas { context, size in
                            let frame = CGRect(origin: .zero, size: size)
                            let nodes = treemapNodes(entries: analysis.entries, in: frame)

                            for (index, node) in nodes.enumerated() {
                                let color = palette[index % palette.count].opacity(0.8)
                                let shape = Path(roundedRect: node.rect.insetBy(dx: 1, dy: 1), cornerRadius: 4)
                                context.fill(shape, with: .color(color))

                                if node.rect.width > 90, node.rect.height > 28 {
                                    context.draw(
                                        Text(node.entry.name)
                                            .font(.custom("DM Sans", size: 10))
                                            .foregroundColor(.white.opacity(0.9)),
                                        at: CGPoint(x: node.rect.midX, y: node.rect.midY)
                                    )
                                }
                            }
                        }
                        .frame(height: 300)
                        .background(MoleTheme.cardBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(MoleTheme.border, lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 10))

                        Text("Total files: \(analysis.totalFiles) | Total size: \(byteString(analysis.totalSize))")
                            .font(.custom("DM Mono", size: 11))
                            .foregroundColor(.white.opacity(0.45))
                    }
                } else if viewModel.isLoading {
                    ProgressView("Analyzing...")
                        .tint(MoleTheme.health)
                } else {
                    Text(viewModel.errorMessage ?? "Run analysis to load data.")
                        .font(.custom("DM Sans", size: 12))
                        .foregroundColor(.white.opacity(0.6))
                }
            }
            .padding(20)
        }
        .background(MoleTheme.background)
    }

    private func byteString(_ value: Int) -> String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(value))
    }

    private func treemapNodes(entries: [DiskEntry], in bounds: CGRect) -> [TreemapNode] {
        let sorted = entries
            .filter { $0.size > 0 }
            .sorted { $0.size > $1.size }
            .prefix(30)

        let totalSize = max(sorted.reduce(0) { $0 + $1.size }, 1)
        var cursorX = bounds.minX
        var nodes: [TreemapNode] = []

        for entry in sorted {
            let ratio = CGFloat(Double(entry.size) / Double(totalSize))
            let width = max(bounds.width * ratio, 3)
            let rect = CGRect(x: cursorX, y: bounds.minY, width: width, height: bounds.height)
            cursorX += width
            nodes.append(TreemapNode(entry: entry, rect: rect))
        }

        return nodes
    }
}

private struct TreemapNode {
    let entry: DiskEntry
    let rect: CGRect
}
