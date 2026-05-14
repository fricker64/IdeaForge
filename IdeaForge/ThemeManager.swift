import SwiftUI

// MARK: - Palette data

struct ThemePalette {
    let cream: Color
    let card: Color
    let accent: Color
    let accentMid: Color
    let accentLight: Color
    let secondary: Color
    let secondaryLight: Color
    let border: Color
    let textPrimary: Color
    let textSecondary: Color
}

// MARK: - Available themes

enum AccentTheme: String, CaseIterable, Identifiable {
    case jadeGarden   = "Jade Garden"
    case mario64      = "Mario 64"
    case ocean        = "Ocean"
    case sunset       = "Sunset"
    case midnight     = "Midnight"
    case pastelPink   = "Pastel Pink"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .jadeGarden: "leaf.fill"
        case .mario64:    "star.fill"
        case .ocean:      "water.waves"
        case .sunset:     "sun.horizon.fill"
        case .midnight:   "moon.stars.fill"
        case .pastelPink: "heart.fill"
        }
    }

    var palette: ThemePalette {
        switch self {
        case .jadeGarden:
            ThemePalette(
                cream:          Color(red: 0.975, green: 0.960, blue: 0.930),
                card:           Color(red: 1.00,  green: 0.985, blue: 0.960),
                accent:         Color(red: 0.18,  green: 0.54,  blue: 0.42),
                accentMid:      Color(red: 0.22,  green: 0.62,  blue: 0.49),
                accentLight:    Color(red: 0.72,  green: 0.89,  blue: 0.82),
                secondary:      Color(red: 0.50,  green: 0.33,  blue: 0.18),
                secondaryLight: Color(red: 0.70,  green: 0.56,  blue: 0.40),
                border:         Color(red: 0.68,  green: 0.53,  blue: 0.36).opacity(0.35),
                textPrimary:    Color(red: 0.18,  green: 0.13,  blue: 0.08),
                textSecondary:  Color(red: 0.45,  green: 0.35,  blue: 0.22)
            )

        case .mario64:
            ThemePalette(
                cream:          Color(red: 0.98,  green: 0.96,  blue: 0.92),
                card:           Color(red: 1.00,  green: 0.98,  blue: 0.95),
                accent:         Color(red: 0.89,  green: 0.15,  blue: 0.12),   // Mario red
                accentMid:      Color(red: 0.95,  green: 0.25,  blue: 0.20),
                accentLight:    Color(red: 1.00,  green: 0.85,  blue: 0.84),
                secondary:      Color(red: 0.78,  green: 0.60,  blue: 0.10),   // Star gold
                secondaryLight: Color(red: 0.90,  green: 0.78,  blue: 0.35),
                border:         Color(red: 0.80,  green: 0.62,  blue: 0.15).opacity(0.35),
                textPrimary:    Color(red: 0.15,  green: 0.10,  blue: 0.08),
                textSecondary:  Color(red: 0.42,  green: 0.32,  blue: 0.18)
            )

        case .ocean:
            ThemePalette(
                cream:          Color(red: 0.93,  green: 0.96,  blue: 0.98),
                card:           Color(red: 0.96,  green: 0.98,  blue: 1.00),
                accent:         Color(red: 0.10,  green: 0.42,  blue: 0.62),   // Deep ocean blue
                accentMid:      Color(red: 0.15,  green: 0.50,  blue: 0.70),
                accentLight:    Color(red: 0.78,  green: 0.88,  blue: 0.95),
                secondary:      Color(red: 0.35,  green: 0.40,  blue: 0.48),   // Slate
                secondaryLight: Color(red: 0.55,  green: 0.60,  blue: 0.68),
                border:         Color(red: 0.50,  green: 0.58,  blue: 0.68).opacity(0.35),
                textPrimary:    Color(red: 0.10,  green: 0.12,  blue: 0.18),
                textSecondary:  Color(red: 0.30,  green: 0.35,  blue: 0.45)
            )

        case .sunset:
            ThemePalette(
                cream:          Color(red: 0.99,  green: 0.95,  blue: 0.93),
                card:           Color(red: 1.00,  green: 0.97,  blue: 0.95),
                accent:         Color(red: 0.85,  green: 0.38,  blue: 0.22),   // Burnt orange
                accentMid:      Color(red: 0.90,  green: 0.48,  blue: 0.30),
                accentLight:    Color(red: 1.00,  green: 0.87,  blue: 0.80),
                secondary:      Color(red: 0.48,  green: 0.28,  blue: 0.45),   // Plum
                secondaryLight: Color(red: 0.68,  green: 0.48,  blue: 0.62),
                border:         Color(red: 0.72,  green: 0.48,  blue: 0.40).opacity(0.35),
                textPrimary:    Color(red: 0.18,  green: 0.10,  blue: 0.08),
                textSecondary:  Color(red: 0.48,  green: 0.32,  blue: 0.28)
            )

        case .midnight:
            ThemePalette(
                cream:          Color(red: 0.10,  green: 0.11,  blue: 0.14),
                card:           Color(red: 0.14,  green: 0.15,  blue: 0.19),
                accent:         Color(red: 0.30,  green: 0.58,  blue: 0.98),   // Electric blue
                accentMid:      Color(red: 0.40,  green: 0.65,  blue: 1.00),
                accentLight:    Color(red: 0.20,  green: 0.28,  blue: 0.42),
                secondary:      Color(red: 0.60,  green: 0.62,  blue: 0.68),   // Silver
                secondaryLight: Color(red: 0.72,  green: 0.74,  blue: 0.78),
                border:         Color(red: 0.30,  green: 0.32,  blue: 0.38).opacity(0.50),
                textPrimary:    Color(red: 0.92,  green: 0.93,  blue: 0.95),
                textSecondary:  Color(red: 0.62,  green: 0.64,  blue: 0.70)
            )

        case .pastelPink:
            ThemePalette(
                cream:          Color(red: 0.99,  green: 0.95,  blue: 0.96),
                card:           Color(red: 1.00,  green: 0.97,  blue: 0.98),
                accent:         Color(red: 0.88,  green: 0.44,  blue: 0.58),   // Rose pink
                accentMid:      Color(red: 0.92,  green: 0.55,  blue: 0.66),
                accentLight:    Color(red: 1.00,  green: 0.88,  blue: 0.92),
                secondary:      Color(red: 0.62,  green: 0.48,  blue: 0.68),   // Soft lavender
                secondaryLight: Color(red: 0.78,  green: 0.66,  blue: 0.82),
                border:         Color(red: 0.82,  green: 0.68,  blue: 0.74).opacity(0.35),
                textPrimary:    Color(red: 0.22,  green: 0.12,  blue: 0.16),
                textSecondary:  Color(red: 0.50,  green: 0.38,  blue: 0.42)
            )
        }
    }
}

// MARK: - Theme manager

@Observable
final class ThemeManager {
    static let shared = ThemeManager()

    var activeTheme: AccentTheme {
        didSet {
            UserDefaults.standard.set(activeTheme.rawValue, forKey: "accentTheme")
        }
    }

    var palette: ThemePalette { activeTheme.palette }

    private init() {
        let stored = UserDefaults.standard.string(forKey: "accentTheme") ?? ""
        self.activeTheme = AccentTheme(rawValue: stored) ?? .jadeGarden
    }
}
