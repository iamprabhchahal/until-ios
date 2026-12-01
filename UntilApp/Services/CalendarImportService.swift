import EventKit
import Foundation

public struct DeviceCalendarItem: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let startDate: Date
    public let isAllDay: Bool
    public let calendarTitle: String
}

@MainActor
public enum CalendarImportService {
    public static func loadUpcomingCalendarEvents() async -> (granted: Bool, items: [DeviceCalendarItem]) {
        let store = EKEventStore()
        let granted: Bool
        do {
            granted = try await store.requestFullAccessToEvents()
        } catch {
            return (false, [])
        }
        guard granted else {
            return (false, [])
        }

        let start = Date.now
        let end = Calendar.current.date(byAdding: .year, value: 2, to: start) ?? start.addingTimeInterval(63_072_000)
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: nil)
        let rawEvents = store.events(matching: predicate)

        let items = rawEvents
            .filter { !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .sorted { $0.startDate < $1.startDate }
            .prefix(120)
            .map { ekEvent in
                DeviceCalendarItem(
                    id: ekEvent.eventIdentifier ?? UUID().uuidString,
                    title: String(ekEvent.title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40)),
                    startDate: ekEvent.startDate,
                    isAllDay: ekEvent.isAllDay,
                    calendarTitle: ekEvent.calendar?.title ?? "Calendar"
                )
            }

        return (true, Array(items))
    }
}
