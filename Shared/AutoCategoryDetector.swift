import Foundation

nonisolated public struct CategorySuggestion: Equatable, Hashable, Sendable {
    public let name: String
    public let sfSymbol: String
    public let hexColor: String

    public init(name: String, sfSymbol: String, hexColor: String) {
        self.name = name
        self.sfSymbol = sfSymbol
        self.hexColor = hexColor
    }
}

nonisolated public enum AutoCategoryDetector {
    private struct Rule: Sendable {
        let suggestion: CategorySuggestion
        let pattern: String
    }

    public static let fallbackCategory = CategorySuggestion(
        name: "Personal",
        sfSymbol: "sparkles",
        hexColor: "#94A3B8"
    )

    private static let rules: [Rule] = [
        Rule(
            suggestion: CategorySuggestion(name: "Travel", sfSymbol: "airplane", hexColor: "#38BDF8"),
            pattern: #"\b(flight|trip|vacation|holiday|travel|cruise|japan|tokyo|kyoto|paris|london|europe|bali|italy|beach|resort|hotel|road\s?trip|camping|hike|getaway|airport|boarding|itinerary|tour|island|mexico|spain|greece|iceland)\b"#
        ),
        Rule(
            suggestion: CategorySuggestion(name: "Celebrations", sfSymbol: "gift", hexColor: "#F472B6"),
            pattern: #"\b(birthday|bday|anniversary|wedding|engagement|bridal|baby\s?shower|gender\s?reveal|graduation|prom|party|celebration|christmas|xmas|new\s?year|nye|valentine|thanksgiving|easter|diwali|eid|hanukkah|mother'?s\s?day|father'?s\s?day|reunion)\b"#
        ),
        Rule(
            suggestion: CategorySuggestion(name: "Music & Events", sfSymbol: "music.note.list", hexColor: "#A78BFA"),
            pattern: #"\b(concert|festival|gig|show|tour|coachella|lollapalooza|ticket|tickets|theater|theatre|opera|ballet|comedy|movie|premiere|cinema|game|match|finals|championship|grand\s?prix|formula\s?1|f1|ufc|nba|nfl|world\s?cup|expo|convention|comic\s?con)\b"#
        ),
        Rule(
            suggestion: CategorySuggestion(name: "Work & Study", sfSymbol: "briefcase", hexColor: "#FBBF24"),
            pattern: #"\b(launch|release|deadline|ship|demo|presentation|pitch|keynote|conference|summit|interview|exam|midterm|finals|thesis|dissertation|defense|defence|semester|term|internship|onboarding|quarter|q[1-4]|sprint|milestone|tax|renewal|lease|contract)\b"#
        ),
        Rule(
            suggestion: CategorySuggestion(name: "Health & Fitness", sfSymbol: "figure.run", hexColor: "#34D399"),
            pattern: #"\b(marathon|half\s?marathon|5k|10k|triathlon|ironman|race|run|gym|workout|cut|bulk|fast|sober|sobriety|quit|streak|yoga|retreat|checkup|dentist|surgery|therapy|recovery|sleep|habit|meditation|swim|cycling)\b"#
        ),
    ]

    public static func detect(from title: String) -> CategorySuggestion? {
        let normalized = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return nil }

        for rule in rules {
            if let regex = try? Regex(rule.pattern).ignoresCase(),
               normalized.contains(regex) {
                return rule.suggestion
            }
        }
        return fallbackCategory
    }
}
