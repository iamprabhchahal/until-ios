import Foundation

nonisolated public enum AppConstants {
    public static let appGroupID = "group.com.until.countdown"
    public static let urlScheme = "until"
}

nonisolated public enum RepeatRule: String, Codable, CaseIterable, Sendable, Hashable {
    case none
    case weekly
    case monthly
    case yearly

    public var label: String {
        switch self {
        case .none: "Does Not Repeat"
        case .weekly: "Weekly"
        case .monthly: "Monthly"
        case .yearly: "Yearly"
        }
    }

    public var shortLabel: String {
        switch self {
        case .none: "Once"
        case .weekly: "Weekly"
        case .monthly: "Monthly"
        case .yearly: "Yearly"
        }
    }
}

nonisolated public enum CountdownFormat: String, Codable, CaseIterable, Sendable, Hashable {
    case days
    case weeksDays
    case monthsDays
    case yearsMonthsDays
    case liveClock
    case percentage

    public var label: String {
        switch self {
        case .days: "Days"
        case .weeksDays: "Weeks & Days"
        case .monthsDays: "Months & Days"
        case .yearsMonthsDays: "Years, Months & Days"
        case .liveClock: "Live Clock (D:H:M:S)"
        case .percentage: "Percentage Elapsed"
        }
    }
}

nonisolated public enum BackgroundType: String, Codable, Sendable, Hashable {
    case photo
    case gradient
    case solid
}

nonisolated public enum EventFontKey: String, Codable, CaseIterable, Sendable, Hashable {
    case rounded
    case serif
    case condensed
    case mono
    case clean

    public var label: String {
        switch self {
        case .rounded: "Soft Rounded"
        case .serif: "Editorial Serif"
        case .condensed: "Condensed"
        case .mono: "Monospace"
        case .clean: "Modern Sans"
        }
    }
}

nonisolated public enum ThemeMode: String, Codable, CaseIterable, Sendable, Hashable {
    case system
    case light
    case dark

    public var label: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "OLED Dark"
        }
    }
}

nonisolated public enum EventCardSize: String, Codable, CaseIterable, Sendable, Hashable {
    case large
    case grid
    case compact

    public var label: String {
        switch self {
        case .large: "Large"
        case .grid: "Grid"
        case .compact: "Compact"
        }
    }
}

nonisolated public enum WidgetStyle: String, Codable, CaseIterable, Sendable, Hashable {
    case photo
    case minimal
    case glassDark

    public var label: String {
        switch self {
        case .photo: "Accent Gradient"
        case .minimal: "Minimal Light"
        case .glassDark: "Dark Glass"
        }
    }
}

nonisolated public enum AppIconBadgeMode: String, Codable, CaseIterable, Sendable, Hashable {
    case off
    case nextEvent
    case pinnedEvent

    public var label: String {
        switch self {
        case .off: "Off"
        case .nextEvent: "Next Upcoming"
        case .pinnedEvent: "Pinned Event"
        }
    }
}

nonisolated public enum SnippetKind: String, Codable, CaseIterable, Sendable, Hashable {
    case note
    case todo
    case link

    public var label: String {
        switch self {
        case .note: "Note"
        case .todo: "To-Do List"
        case .link: "Link"
        }
    }
}

nonisolated public enum SnippetTheme: String, Codable, CaseIterable, Sendable, Hashable {
    case obsidian
    case sand
    case sage
    case slate
    case blush

    public var label: String {
        switch self {
        case .obsidian: "Obsidian"
        case .sand: "Warm Sand"
        case .sage: "Calm Sage"
        case .slate: "Midnight Slate"
        case .blush: "Soft Rose"
        }
    }
}

nonisolated public enum SortOrder: String, Codable, CaseIterable, Sendable, Hashable {
    case soonest
    case title
    case newest

    public var label: String {
        switch self {
        case .soonest: "Soonest"
        case .title: "A–Z"
        case .newest: "Newest"
        }
    }
}

nonisolated public struct CountdownEvent: Identifiable, Codable, Hashable, Sendable {
    public var id: String
    public var title: String
    public var targetDate: Date
    public var isAllDay: Bool
    public var repeatRule: RepeatRule
    public var categoryId: String?
    public var backgroundType: BackgroundType
    public var backgroundValue: String
    public var photoAttribution: String?
    public var cropScale: Double
    public var cropOffsetX: Double
    public var cropOffsetY: Double
    public var dimOpacity: Double
    public var countdownFormat: CountdownFormat?
    public var fontKey: EventFontKey?
    public var hideFromWidgets: Bool
    public var isPinnedWidget: Bool
    public var reminderOffsets: [Int]
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: String = UUID().uuidString,
        title: String,
        targetDate: Date,
        isAllDay: Bool = true,
        repeatRule: RepeatRule = .none,
        categoryId: String? = nil,
        backgroundType: BackgroundType = .gradient,
        backgroundValue: String,
        photoAttribution: String? = nil,
        cropScale: Double = 1.0,
        cropOffsetX: Double = 0.0,
        cropOffsetY: Double = 0.0,
        dimOpacity: Double = 0.28,
        countdownFormat: CountdownFormat? = nil,
        fontKey: EventFontKey? = nil,
        hideFromWidgets: Bool = false,
        isPinnedWidget: Bool = false,
        reminderOffsets: [Int] = [0, 1440],
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.targetDate = targetDate
        self.isAllDay = isAllDay
        self.repeatRule = repeatRule
        self.categoryId = categoryId
        self.backgroundType = backgroundType
        self.backgroundValue = backgroundValue
        self.photoAttribution = photoAttribution
        self.cropScale = cropScale
        self.cropOffsetX = cropOffsetX
        self.cropOffsetY = cropOffsetY
        self.dimOpacity = dimOpacity
        self.countdownFormat = countdownFormat
        self.fontKey = fontKey
        self.hideFromWidgets = hideFromWidgets
        self.isPinnedWidget = isPinnedWidget
        self.reminderOffsets = reminderOffsets
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

nonisolated public struct EventCategory: Identifiable, Codable, Hashable, Sendable {
    public var id: String
    public var name: String
    public var hexColor: String
    public var sfSymbol: String
    public var sortOrder: Int
    public var createdAt: Date

    public init(
        id: String = UUID().uuidString,
        name: String,
        hexColor: String,
        sfSymbol: String,
        sortOrder: Int = 0,
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.hexColor = hexColor
        self.sfSymbol = sfSymbol
        self.sortOrder = sortOrder
        self.createdAt = createdAt
    }
}

nonisolated public struct TodoEntry: Identifiable, Codable, Hashable, Sendable {
    public var id: String
    public var label: String
    public var isCompleted: Bool
    public var sortOrder: Int

    public init(
        id: String = UUID().uuidString,
        label: String,
        isCompleted: Bool = false,
        sortOrder: Int = 0
    ) {
        self.id = id
        self.label = label
        self.isCompleted = isCompleted
        self.sortOrder = sortOrder
    }
}

nonisolated public struct EventSnippet: Identifiable, Codable, Hashable, Sendable {
    public var id: String
    public var eventId: String
    public var kind: SnippetKind
    public var title: String
    public var content: String
    public var urlString: String?
    public var theme: SnippetTheme
    public var sortOrder: Int
    public var createdAt: Date
    public var items: [TodoEntry]

    public init(
        id: String = UUID().uuidString,
        eventId: String,
        kind: SnippetKind,
        title: String,
        content: String = "",
        urlString: String? = nil,
        theme: SnippetTheme = .obsidian,
        sortOrder: Int = 0,
        createdAt: Date = .now,
        items: [TodoEntry] = []
    ) {
        self.id = id
        self.eventId = eventId
        self.kind = kind
        self.title = title
        self.content = content
        self.urlString = urlString
        self.theme = theme
        self.sortOrder = sortOrder
        self.createdAt = createdAt
        self.items = items
    }
}

nonisolated public struct AppSettings: Codable, Equatable, Sendable {
    public var hasOnboarded: Bool
    public var themeMode: ThemeMode
    public var defaultFormat: CountdownFormat
    public var eventCardSize: EventCardSize
    public var defaultFont: EventFontKey
    public var widgetStyle: WidgetStyle
    public var pinnedWidgetEventId: String?
    public var defaultReminders: [Int]
    public var reminderHour: Int
    public var appIconBadge: AppIconBadgeMode
    public var hapticsEnabled: Bool

    public init(
        hasOnboarded: Bool = false,
        themeMode: ThemeMode = .system,
        defaultFormat: CountdownFormat = .days,
        eventCardSize: EventCardSize = .large,
        defaultFont: EventFontKey = .clean,
        widgetStyle: WidgetStyle = .photo,
        pinnedWidgetEventId: String? = nil,
        defaultReminders: [Int] = [0, 1440],
        reminderHour: Int = 9,
        appIconBadge: AppIconBadgeMode = .nextEvent,
        hapticsEnabled: Bool = true
    ) {
        self.hasOnboarded = hasOnboarded
        self.themeMode = themeMode
        self.defaultFormat = defaultFormat
        self.eventCardSize = eventCardSize
        self.defaultFont = defaultFont
        self.widgetStyle = widgetStyle
        self.pinnedWidgetEventId = pinnedWidgetEventId
        self.defaultReminders = defaultReminders
        self.reminderHour = reminderHour
        self.appIconBadge = appIconBadge
        self.hapticsEnabled = hapticsEnabled
    }
}

nonisolated public struct CountdownDisplay: Equatable, Sendable {
    public var primaryLabel: String
    public var shortValue: String
    public var unitLabel: String
    public var isToday: Bool
    public var isPast: Bool
    public var daysDelta: Int
    public var effectiveTarget: Date
    public var formattedTargetDate: String
    public var progressRatio: Double
}

nonisolated public struct WidgetSecondaryEntry: Identifiable, Codable, Hashable, Sendable {
    public var id: String
    public var title: String
    public var countdownLabel: String
    public var shortValue: String
}

nonisolated public struct WidgetSnapshot: Codable, Equatable, Sendable {
    public var isEmpty: Bool
    public var eventId: String?
    public var title: String
    public var countdownLabel: String
    public var shortValue: String
    public var unitLabel: String
    public var dateLabel: String
    public var style: WidgetStyle
    public var accentStartHex: String
    public var accentEndHex: String
    public var deepLinkURLString: String
    public var secondaryEvents: [WidgetSecondaryEntry]

    public static let empty = WidgetSnapshot(
        isEmpty: true,
        eventId: nil,
        title: "Add a Countdown",
        countdownLabel: "TAP TO START",
        shortValue: "0",
        unitLabel: "EVENTS",
        dateLabel: "Create your first countdown in Until",
        style: .photo,
        accentStartHex: "#0F172A",
        accentEndHex: "#312E81",
        deepLinkURLString: "\(AppConstants.urlScheme)://create",
        secondaryEvents: []
    )
}

nonisolated public struct BackupBundle: Codable, Sendable {
    public var schemaVersion: Int
    public var exportedAt: Date
    public var events: [CountdownEvent]
    public var snippets: [EventSnippet]
    public var categories: [EventCategory]
    public var settings: AppSettings

    public init(
        schemaVersion: Int = 1,
        exportedAt: Date = .now,
        events: [CountdownEvent],
        snippets: [EventSnippet],
        categories: [EventCategory],
        settings: AppSettings
    ) {
        self.schemaVersion = schemaVersion
        self.exportedAt = exportedAt
        self.events = events
        self.snippets = snippets
        self.categories = categories
        self.settings = settings
    }
}

nonisolated public struct GradientPreset: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let startHex: String
    public let endHex: String

    public init(name: String, startHex: String, endHex: String) {
        self.id = name
        self.name = name
        self.startHex = startHex
        self.endHex = endHex
    }

    public var serializedValue: String {
        "\(startHex)|\(endHex)"
    }

    public static func parseColors(from value: String) -> (startHex: String, endHex: String) {
        let parts = value.split(separator: "|").map(String.init)
        if parts.count == 2 {
            return (parts[0], parts[1])
        }
        return ("#0F172A", "#312E81")
    }

    public static let presets: [GradientPreset] = [
        GradientPreset(name: "Midnight Indigo", startHex: "#0F172A", endHex: "#312E81"),
        GradientPreset(name: "Ember Dusk", startHex: "#431407", endHex: "#EA580C"),
        GradientPreset(name: "Pacific Teal", startHex: "#042F2E", endHex: "#0D9488"),
        GradientPreset(name: "Velvet Rose", startHex: "#4C0519", endHex: "#E11D48"),
        GradientPreset(name: "Nordic Slate", startHex: "#18181B", endHex: "#3F3F46"),
        GradientPreset(name: "Aurora Violet", startHex: "#2E1065", endHex: "#7C3AED"),
        GradientPreset(name: "Golden Hour", startHex: "#451A03", endHex: "#D97706"),
        GradientPreset(name: "Forest Canopy", startHex: "#052E16", endHex: "#15803D"),
    ]
}
