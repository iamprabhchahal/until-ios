import SwiftUI

public struct UntilPalette: Sendable {
    public let isDark: Bool
    public let background: Color
    public let surface: Color
    public let surfaceSubtle: Color
    public let text: Color
    public let textSecondary: Color
    public let textMuted: Color
    public let border: Color
    public let borderStrong: Color
    public let accent: Color
    public let accentText: Color
    public let danger: Color
    public let success: Color

    public static func resolved(for colorScheme: ColorScheme, mode: ThemeMode) -> UntilPalette {
        let effectiveDark: Bool
        switch mode {
        case .system:
            effectiveDark = (colorScheme == .dark)
        case .light:
            effectiveDark = false
        case .dark:
            effectiveDark = true
        }
        return effectiveDark ? .dark : .light
    }

    public static let light = UntilPalette(
        isDark: false,
        background: Color(hex: "#F4F4F6"),
        surface: Color.white,
        surfaceSubtle: Color(hex: "#E8E8EE"),
        text: Color(hex: "#0A0A0C"),
        textSecondary: Color(hex: "#4B4B55"),
        textMuted: Color(hex: "#7A7A86"),
        border: Color.black.opacity(0.08),
        borderStrong: Color.black.opacity(0.18),
        accent: Color(hex: "#0A0A0C"),
        accentText: Color.white,
        danger: Color(hex: "#DC2626"),
        success: Color(hex: "#16A34A")
    )

    public static let dark = UntilPalette(
        isDark: true,
        background: Color.black,
        surface: Color(hex: "#121216"),
        surfaceSubtle: Color(hex: "#1E1E24"),
        text: Color(hex: "#F8FAFC"),
        textSecondary: Color(hex: "#A1A1AA"),
        textMuted: Color(hex: "#71717A"),
        border: Color.white.opacity(0.10),
        borderStrong: Color.white.opacity(0.22),
        accent: Color.white,
        accentText: Color(hex: "#0A0A0C"),
        danger: Color(hex: "#EF4444"),
        success: Color(hex: "#22C55E")
    )
}

public extension EventFontKey {
    func font(size: CGFloat, weight: Font.Weight = .bold) -> Font {
        switch self {
        case .rounded:
            return .system(size: size, weight: weight, design: .rounded)
        case .serif:
            return .system(size: size, weight: weight, design: .serif)
        case .condensed:
            return .system(size: size, weight: .black, design: .default).width(.condensed)
        case .mono:
            return .system(size: size, weight: weight, design: .monospaced)
        case .clean:
            return .system(size: size, weight: weight, design: .default)
        }
    }

    func tracking(for size: CGFloat) -> CGFloat {
        switch self {
        case .condensed:
            return -size * 0.025
        case .serif:
            return -size * 0.012
        case .mono:
            return -size * 0.015
        case .rounded, .clean:
            return size >= 28 ? -size * 0.022 : -0.2
        }
    }
}

public extension SnippetTheme {
    var backgroundColor: Color {
        switch self {
        case .obsidian: Color(hex: "#141418")
        case .sand: Color(hex: "#F5EFE6")
        case .sage: Color(hex: "#DCE8DF")
        case .slate: Color(hex: "#1E293B")
        case .blush: Color(hex: "#F7E2E6")
        }
    }

    var primaryTextColor: Color {
        switch self {
        case .obsidian, .slate: Color.white
        case .sand, .sage, .blush: Color(hex: "#111827")
        }
    }

    var secondaryTextColor: Color {
        switch self {
        case .obsidian, .slate: Color.white.opacity(0.68)
        case .sand, .sage, .blush: Color(hex: "#111827").opacity(0.65)
        }
    }

    var cardSurfaceColor: Color {
        switch self {
        case .obsidian, .slate: Color.white.opacity(0.10)
        case .sand, .sage, .blush: Color.black.opacity(0.06)
        }
    }
}

public enum SolidColorSwatches {
    public static let all: [String] = [
        "#0A0A0D", "#1E1B4B", "#0F172A", "#14532D",
        "#7C2D12", "#831843", "#115E59", "#3B0764",
        "#1D4ED8", "#B91C1C", "#334155", "#CA8A04"
    ]
}

public enum CategorySwatches {
    public static let colors: [String] = [
        "#38BDF8", "#F472B6", "#A78BFA", "#FBBF24",
        "#34D399", "#FB7185", "#60A5FA", "#94A3B8"
    ]

    public static let symbols: [String] = [
        "airplane", "gift", "music.note.list", "briefcase",
        "figure.run", "sparkles", "heart.fill", "star.fill",
        "camera.fill", "graduationcap.fill", "flame.fill", "calendar"
    ]
}
