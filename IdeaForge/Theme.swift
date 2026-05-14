import SwiftUI

// MARK: - Colour palette

enum Theme {
    private static var p: ThemePalette { ThemeManager.shared.palette }

    /// Page background
    static var cream: Color       { p.cream }
    /// Card surface
    static var card: Color        { p.card }
    /// Primary accent colour
    static var jade: Color        { p.accent }
    static var jadeMid: Color     { p.accentMid }
    static var jadeLight: Color   { p.accentLight }
    /// Secondary colour
    static var brown: Color       { p.secondary }
    static var brownLight: Color  { p.secondaryLight }
    static var border: Color      { p.border }
    /// Text
    static var textPrimary: Color   { p.textPrimary }
    static var textSecondary: Color { p.textSecondary }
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
