import Foundation

nonisolated public struct AestheticQueryPair: Equatable, Sendable {
    public let wallhavenQuery: String
    public let stockQuery: String

    public init(wallhavenQuery: String, stockQuery: String) {
        self.wallhavenQuery = wallhavenQuery
        self.stockQuery = stockQuery
    }
}

nonisolated public enum AestheticPhotoQueryBuilder {
    private struct ThemePreset: Sendable {
        let pattern: String
        let wallhavenQuery: String
        let stockQuery: String
    }

    private static let presets: [ThemePreset] = [
        ThemePreset(
            pattern: #"\b(birthday|bday|anniversary|wedding|engagement|celebration|party)\b"#,
            wallhavenQuery: "minimalist warm lights bokeh",
            stockQuery: "minimalist aesthetic golden hour bokeh architecture"
        ),
        ThemePreset(
            pattern: #"\b(christmas|xmas|winter|snow|ski|holiday|new\s?year|nye)\b"#,
            wallhavenQuery: "winter cabin night snow lights",
            stockQuery: "minimalist snowy pine landscape winter aesthetic"
        ),
        ThemePreset(
            pattern: #"\b(beach|ocean|sea|bali|island|cruise|maldives|hawaii|summer|surf)\b"#,
            wallhavenQuery: "minimal ocean sunset waves",
            stockQuery: "aesthetic aerial ocean coastline minimalist sunset"
        ),
        ThemePreset(
            pattern: #"\b(flight|trip|travel|vacation|japan|tokyo|kyoto|paris|london|europe|italy|hike|mountain)\b"#,
            wallhavenQuery: "scenic mountain sunrise minimal landscape",
            stockQuery: "minimalist scenic mountain landscape sunrise aesthetic"
        ),
        ThemePreset(
            pattern: #"\b(concert|festival|gig|show|music|tour|club)\b"#,
            wallhavenQuery: "neon atmospheric stage lights dark",
            stockQuery: "minimalist atmospheric stage neon light abstract"
        ),
        ThemePreset(
            pattern: #"\b(launch|release|deadline|exam|work|study|thesis|coding|office|project)\b"#,
            wallhavenQuery: "minimalist architecture concrete light",
            stockQuery: "minimalist brutalist architecture morning shadow wallpaper"
        ),
        ThemePreset(
            pattern: #"\b(marathon|race|run|fitness|gym|yoga|retreat|health)\b"#,
            wallhavenQuery: "misty forest trail sunrise minimal",
            stockQuery: "minimalist misty mountain trail sunrise atmospheric"
        ),
    ]

    private static let noiseWords: Set<String> = [
        "my", "our", "your", "the", "a", "an", "and", "or", "of", "to", "for",
        "in", "on", "at", "with", "until", "days", "countdown", "event", "day",
        "moms", "mom", "dads", "dad", "best", "friends", "friend", "big", "first", "next"
    ]

    public static func build(from rawTitle: String) -> AestheticQueryPair {
        let trimmed = rawTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return AestheticQueryPair(
                wallhavenQuery: "minimalist landscape",
                stockQuery: "minimalist nature landscape aesthetic wallpaper"
            )
        }

        for preset in presets {
            if let regex = try? Regex(preset.pattern).ignoresCase(),
               trimmed.contains(regex) {
                return AestheticQueryPair(
                    wallhavenQuery: preset.wallhavenQuery,
                    stockQuery: preset.stockQuery
                )
            }
        }

        let withoutPossessives = trimmed
            .replacingOccurrences(of: #"'s\b|’s\b"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"\b\d+(st|nd|rd|th)?\b"#, with: "", options: [.regularExpression, .caseInsensitive])
            .replacingOccurrences(of: #"[^a-zA-Z0-9\s-]"#, with: " ", options: .regularExpression)

        let tokens = withoutPossessives
            .split(whereSeparator: { $0.isWhitespace })
            .map { $0.lowercased() }
            .filter { $0.count > 1 && !noiseWords.contains($0) }

        let core = tokens.prefix(3).joined(separator: " ")
        guard !core.isEmpty else {
            return AestheticQueryPair(
                wallhavenQuery: "minimalist landscape",
                stockQuery: "minimalist atmospheric landscape wallpaper"
            )
        }

        return AestheticQueryPair(
            wallhavenQuery: "\(core) minimal",
            stockQuery: "\(core) aesthetic minimalist wallpaper"
        )
    }
}
