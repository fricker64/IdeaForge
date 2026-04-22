import SwiftUI

// MARK: - Colour palette

enum Theme {
    /// Off-white cream page background
    static let cream       = Color(red: 0.975, green: 0.960, blue: 0.930)
    /// Card surface — slightly warmer than cream
    static let card        = Color(red: 1.00,  green: 0.985, blue: 0.960)
    /// Jade — primary interactive colour
    static let jade        = Color(red: 0.18,  green: 0.54,  blue: 0.42)
    static let jadeMid     = Color(red: 0.22,  green: 0.62,  blue: 0.49)
    static let jadeLight   = Color(red: 0.72,  green: 0.89,  blue: 0.82)
    /// Brown — accents, borders, secondary text
    static let brown       = Color(red: 0.50,  green: 0.33,  blue: 0.18)
    static let brownLight  = Color(red: 0.70,  green: 0.56,  blue: 0.40)
    static let border      = Color(red: 0.68,  green: 0.53,  blue: 0.36).opacity(0.35)
    /// Text
    static let textPrimary   = Color(red: 0.18, green: 0.13, blue: 0.08)
    static let textSecondary = Color(red: 0.45, green: 0.35, blue: 0.22)
}

// MARK: - Card modifier

struct CardModifier: ViewModifier {
    var padding: CGFloat = 16
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Theme.border, lineWidth: 1)
            )
    }
}

extension View {
    func card(padding: CGFloat = 16) -> some View {
        modifier(CardModifier(padding: padding))
    }
}

// MARK: - Section header style

struct SectionHeader: View {
    let title: String
    var systemImage: String? = nil

    var body: some View {
        HStack(spacing: 6) {
            if let icon = systemImage {
                Image(systemName: icon)
                    .foregroundStyle(Theme.jade)
                    .font(.subheadline.bold())
            }
            Text(title.uppercased())
                .font(.caption.bold())
                .tracking(1.2)
                .foregroundStyle(Theme.brown)
        }
    }
}

// MARK: - Jade button style

struct JadeButtonStyle: ButtonStyle {
    var isDestructive = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.bold())
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isDestructive ? Theme.brown : Theme.jade)
                    .opacity(configuration.isPressed ? 0.8 : 1)
            )
    }
}

struct JadeOutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.bold())
            .foregroundStyle(Theme.jade)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Theme.jade, lineWidth: 1.5)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Theme.jadeLight.opacity(configuration.isPressed ? 0.4 : 0.15))
                    )
            )
    }
}
