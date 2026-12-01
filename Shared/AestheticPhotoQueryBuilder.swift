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
    private struct SnapshotRemapRule: Sendable {
        let pattern: String
        let wallhavenQuery: String
        let stockQuery: String
    }

    /// Only personal celebration titles that typically return snapshot family photos get remapped
    /// to warm editorial scenes; travel destinations and specific subjects keep their real nouns!
    private static let celebrationRules: [SnapshotRemapRule] = [
        SnapshotRemapRule(
            pattern: #"\b(birthday|bday)\b"#,
            wallhavenQuery: "warm glowing candles bokeh aesthetic",
            stockQuery: "minimalist warm glowing bokeh lights aesthetic"
        ),
        SnapshotRemapRule(
            pattern: #"\b(wedding|engagement|bridal|anniversary)\b"#,
            wallhavenQuery: "minimalist floral golden hour",
            stockQuery: "minimalist warm sunset flowers aesthetic"
        ),
        SnapshotRemapRule(
            pattern: #"\b(baby\s?shower|gender\s?reveal|graduation|prom|party|reunion)\b"#,
            wallhavenQuery: "minimalist golden sky aesthetic",
            stockQuery: "aesthetic golden hour architecture pastel sky"
        ),
    ]

    private static let noiseWords: Set<String> = [
        "my", "our", "your", "the", "a", "an", "and", "or", "of", "to", "for",
        "in", "on", "at", "with", "until", "days", "countdown", "event", "day",
        "trip", "vacation", "flight", "moms", "mom", "dads", "dad", "best",
        "friends", "friend", "big", "first", "next", "annual"
    ]

    public static func build(from rawTitle: String) -> AestheticQueryPair {
        let trimmed = rawTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return AestheticQueryPair(
                wallhavenQuery: "minimalist landscape",
                stockQuery: "minimalist atmospheric nature landscape"
            )
        }

        for rule in celebrationRules {
            if let regex = try? Regex(rule.pattern).ignoresCase(),
               trimmed.contains(regex) {
                return AestheticQueryPair(
                    wallhavenQuery: rule.wallhavenQuery,
                    stockQuery: rule.stockQuery
                )
            }
        }

        let cleaned = trimmed
            .replacingOccurrences(of: #"'s\b|’s\b"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"\b\d{4}\b"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"\b\d+(st|nd|rd|th)?\b"#, with: "", options: [.regularExpression, .caseInsensitive])
            .replacingOccurrences(of: #"[^a-zA-Z0-9\s-]"#, with: " ", options: .regularExpression)

        let tokens = cleaned
            .split(whereSeparator: { $0.isWhitespace })
            .map { $0.lowercased() }
            .filter { $0.count > 1 && !noiseWords.contains($0) }

        let core = tokens.prefix(4).joined(separator: " ")
        guard !core.isEmpty else {
            return AestheticQueryPair(
                wallhavenQuery: "minimalist landscape",
                stockQuery: "minimalist atmospheric nature landscape"
            )
        }

        return AestheticQueryPair(
            wallhavenQuery: "\(core) minimal",
            stockQuery: "\(core) aesthetic"
        )
    }
}
