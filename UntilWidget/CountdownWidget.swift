import SwiftUI
import WidgetKit

nonisolated public struct UntilWidgetEntry: TimelineEntry {
    public let date: Date
    public let snapshot: WidgetSnapshot
}

nonisolated public struct UntilTimelineProvider: TimelineProvider {
    public init() {}

    public func placeholder(in context: Context) -> UntilWidgetEntry {
        UntilWidgetEntry(date: .now, snapshot: SharedPersistenceStore.loadWidgetSnapshot())
    }

    public func getSnapshot(in context: Context, completion: @escaping (UntilWidgetEntry) -> Void) {
        let snapshot = SharedPersistenceStore.loadWidgetSnapshot()
        completion(UntilWidgetEntry(date: .now, snapshot: snapshot))
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<UntilWidgetEntry>) -> Void) {
        let state = SharedPersistenceStore.loadState()
        let rawEntries = CountdownEngine.buildMidnightTimeline(
            events: state.events,
            now: .now,
            settings: state.settings,
            days: 7
        )
        let entries = rawEntries.map { UntilWidgetEntry(date: $0.date, snapshot: $0.snapshot) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

public struct CountdownWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    public let entry: UntilWidgetEntry

    public init(entry: UntilWidgetEntry) {
        self.entry = entry
    }

    private var snap: WidgetSnapshot { entry.snapshot }

    private var isMinimalLight: Bool { snap.style == .minimal }

    private var gradientColors: [Color] {
        switch snap.style {
        case .minimal:
            [Color(hex: "#F6F6F8"), Color(hex: "#EAEAEF")]
        case .glassDark:
            [Color(hex: "#0A0A0D"), Color(hex: "#1C1C22")]
        case .photo:
            [Color(hex: snap.accentStartHex), Color(hex: snap.accentEndHex)]
        }
    }

    private var primaryFG: Color {
        isMinimalLight ? Color(hex: "#0A0A0D") : .white
    }

    private var secondaryFG: Color {
        isMinimalLight ? Color(hex: "#0A0A0D").opacity(0.62) : Color.white.opacity(0.75)
    }

    public var body: some View {
        Group {
            switch family {
            case .systemSmall:
                smallView
            case .systemMedium:
                mediumView
            case .systemLarge:
                largeView
            case .accessoryRectangular:
                accessoryRectangularView
            case .accessoryCircular:
                accessoryCircularView
            @unknown default:
                smallView
            }
        }
        .widgetURL(URL(string: snap.deepLinkURLString))
        .containerBackground(for: .widget) {
            if family == .accessoryRectangular || family == .accessoryCircular {
                Color.clear
            } else {
                LinearGradient(colors: gradientColors, startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }
    }

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("UNTIL")
                .font(.system(size: 10, weight: .heavy))
                .tracking(1.4)
                .foregroundStyle(secondaryFG)

            Spacer()

            Text(snap.countdownLabel)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .tracking(0.8)
                .foregroundStyle(secondaryFG)
                .lineLimit(1)

            Text(snap.title)
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(primaryFG)
                .lineLimit(2)

            Text(snap.dateLabel)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(secondaryFG)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var mediumView: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("UNTIL")
                    .font(.system(size: 10, weight: .heavy))
                    .tracking(1.4)
                    .foregroundStyle(secondaryFG)

                Spacer()

                Text(snap.countdownLabel)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(secondaryFG)
                    .lineLimit(1)

                Text(snap.title)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(primaryFG)
                    .lineLimit(2)

                Text(snap.dateLabel)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(secondaryFG)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 2) {
                Text(snap.shortValue)
                    .font(.system(size: 32, weight: .heavy, design: .rounded))
                    .foregroundStyle(primaryFG)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(snap.unitLabel)
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(secondaryFG)
            }
            .frame(width: 86, height: 86)
            .background(
                (isMinimalLight ? Color.black.opacity(0.06) : Color.white.opacity(0.14)),
                in: RoundedRectangle(cornerRadius: 20, style: .continuous)
            )
        }
    }

    private var largeView: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(snap.countdownLabel)
                        .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                        .tracking(1.0)
                        .foregroundStyle(secondaryFG)
                    Text(snap.title)
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(primaryFG)
                        .lineLimit(2)
                    Text(snap.dateLabel)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(secondaryFG)
                }
                Spacer()
                VStack(spacing: 2) {
                    Text(snap.shortValue)
                        .font(.system(size: 28, weight: .heavy, design: .rounded))
                        .foregroundStyle(primaryFG)
                    Text(snap.unitLabel)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(secondaryFG)
                }
                .frame(width: 76, height: 76)
                .background(
                    (isMinimalLight ? Color.black.opacity(0.06) : Color.white.opacity(0.14)),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )
            }

            if !snap.secondaryEvents.isEmpty {
                Divider()
                    .overlay(secondaryFG.opacity(0.25))

                VStack(spacing: 10) {
                    ForEach(snap.secondaryEvents.prefix(4)) { item in
                        HStack {
                            Text(item.title)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(primaryFG)
                                .lineLimit(1)
                            Spacer()
                            Text(item.countdownLabel)
                                .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(secondaryFG)
                        }
                    }
                }
            }

            Spacer(minLength: 0)
        }
    }

    private var accessoryRectangularView: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(snap.countdownLabel)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .lineLimit(1)
            Text(snap.title)
                .font(.system(size: 15, weight: .bold))
                .lineLimit(1)
            Text(snap.dateLabel)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var accessoryCircularView: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Text(snap.shortValue)
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .minimumScaleFactor(0.6)
                Text(snap.unitLabel.split(separator: " ").first.map(String.init) ?? "DAYS")
                    .font(.system(size: 8, weight: .bold))
            }
        }
    }
}

public struct CountdownWidget: Widget {
    public let kind = "UntilCountdownWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: UntilTimelineProvider()) { entry in
            CountdownWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Until Countdown")
        .description("Track your upcoming and milestone events right from your Home Screen or Lock Screen.")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .systemLarge,
            .accessoryRectangular,
            .accessoryCircular,
        ])
    }
}
