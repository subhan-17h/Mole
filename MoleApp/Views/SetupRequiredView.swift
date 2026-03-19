import SwiftUI

struct SetupRequiredView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Mole binary not found")
                .font(.custom("DM Sans", size: 24))
                .foregroundColor(.white)

            Text("MoleApp looks for a bundled binary first, then /opt/homebrew/bin/mo.")
                .font(.custom("DM Sans", size: 14))
                .foregroundColor(.white.opacity(0.75))

            VStack(alignment: .leading, spacing: 12) {
                step("1", text: "Build from Xcode so the Run Script phase bundles mo inside the app.")
                step("2", text: "Or install via Homebrew: brew install tw93/tap/mole")
                step("3", text: "Relaunch MoleApp after mo is available.")
            }

            Text("If you already installed Mole, make sure /opt/homebrew/bin/mo is executable.")
                .font(.custom("DM Mono", size: 12))
                .foregroundColor(.white.opacity(0.55))
        }
        .padding(28)
        .frame(maxWidth: 620, alignment: .leading)
        .background(MoleTheme.cardBackground)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(MoleTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func step(_ number: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(number)
                .font(.custom("DM Mono", size: 12))
                .foregroundColor(MoleTheme.health)
                .frame(width: 16, height: 16)
                .background(MoleTheme.health.opacity(0.14))
                .clipShape(Circle())

            Text(text)
                .font(.custom("DM Sans", size: 13))
                .foregroundColor(.white.opacity(0.78))
        }
    }
}
