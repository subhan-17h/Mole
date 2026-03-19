import SwiftUI

enum MoleTheme {
    static let background = Color(hex: 0x161616)
    static let sidebarBackground = Color(hex: 0x111111)
    static let cardBackground = Color(hex: 0x1E1E1E)
    static let border = Color.white.opacity(0.07)

    static let health = Color(hex: 0x7DD87E)
    static let info = Color(hex: 0x4D9FFF)
    static let warning = Color(hex: 0xF5A623)
    static let danger = Color(hex: 0xFF7060)
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}
