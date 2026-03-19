import SwiftUI

struct SidebarView: View {
    @Binding var selectedItem: NavigationItem
    let healthScore: Int?

    private let groups: [(title: String, items: [NavigationItem])] = [
        ("Overview", [.status]),
        ("Clean", [.clean, .uninstall, .purge, .installer]),
        ("System", [.optimize, .analyze])
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(groups, id: \.title) { group in
                VStack(alignment: .leading, spacing: 6) {
                    Text(group.title.uppercased())
                        .font(.custom("DM Sans", size: 10))
                        .foregroundColor(.white.opacity(0.26))
                        .padding(.horizontal, 12)

                    ForEach(group.items) { item in
                        Button {
                            selectedItem = item
                        } label: {
                            HStack(spacing: 9) {
                                Image(systemName: item.symbolName)
                                    .font(.system(size: 11, weight: .semibold))
                                    .frame(width: 20, height: 20)
                                Text(item.title)
                                    .font(.custom("DM Sans", size: 13))
                                Spacer()
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .foregroundColor(selectedItem == item ? MoleTheme.health : .white.opacity(0.56))
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(selectedItem == item ? MoleTheme.health.opacity(0.15) : .clear)
                            )
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 8)
                    }
                }
            }

            Spacer(minLength: 0)

            HStack(spacing: 8) {
                Circle()
                    .fill(MoleTheme.health)
                    .frame(width: 7, height: 7)
                Text("Health")
                    .font(.custom("DM Sans", size: 12))
                    .foregroundColor(MoleTheme.health)
                Text("\(healthScore ?? 0)")
                    .font(.custom("DM Mono", size: 12))
                    .foregroundColor(MoleTheme.health)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(MoleTheme.health.opacity(0.12))
            .overlay(
                Capsule()
                    .stroke(MoleTheme.health.opacity(0.23), lineWidth: 1)
            )
            .clipShape(Capsule())
            .padding(12)
        }
        .padding(.top, 12)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(MoleTheme.sidebarBackground)
    }
}
