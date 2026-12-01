import Foundation
import os
@preconcurrency import UserNotifications

@MainActor
public enum NotificationManager {
    private static let logger = Logger(subsystem: "com.until.countdown", category: "Notifications")

    public static func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            logger.error("Notification permission failed: \(error.localizedDescription, privacy: .public)")
            return false
        }
    }

    public static func cancelNotifications(forEventID eventID: String) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let prefix = "until_\(eventID)_"
        let ids = pending.map(\.identifier).filter { $0.hasPrefix(prefix) }
        if !ids.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: ids)
        }
    }

    public static func syncNotifications(for event: CountdownEvent, settings: AppSettings) async {
        await cancelNotifications(forEventID: event.id)
        let center = UNUserNotificationCenter.current()
        let notifSettings = await center.notificationSettings()
        guard notifSettings.authorizationStatus == .authorized || notifSettings.authorizationStatus == .provisional else {
            return
        }

        let effective = CountdownEngine.effectiveTargetDate(
            target: event.targetDate,
            repeatRule: event.repeatRule,
            isAllDay: event.isAllDay
        )

        let calendar = Calendar.current
        let baseFireDate: Date
        if event.isAllDay {
            let dayStart = calendar.startOfDay(for: effective)
            baseFireDate = calendar.date(
                bySettingHour: max(0, min(23, settings.reminderHour)),
                minute: 0,
                second: 0,
                of: dayStart
            ) ?? effective
        } else {
            baseFireDate = effective
        }

        for offsetMinutes in event.reminderOffsets {
            let fireDate = baseFireDate.addingTimeInterval(TimeInterval(-offsetMinutes * 60))
            guard fireDate > Date.now.addingTimeInterval(5) else { continue }

            let content = UNMutableNotificationContent()
            content.title = event.title
            if offsetMinutes == 0 {
                content.body = "Today is \(event.title)."
            } else if offsetMinutes == 1440 {
                content.body = "\(event.title) is tomorrow."
            } else if offsetMinutes == 10080 {
                content.body = "\(event.title) is 1 week away."
            } else {
                content.body = "\(event.title) reminder."
            }
            content.sound = .default
            content.userInfo = ["eventId": event.id]

            let comps = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let req = UNNotificationRequest(
                identifier: "until_\(event.id)_\(offsetMinutes)",
                content: content,
                trigger: trigger
            )
            try? await center.add(req)
        }
    }

    public static func syncAllNotifications(events: [CountdownEvent], settings: AppSettings) async {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        for event in events {
            await syncNotifications(for: event, settings: settings)
        }
    }

    public static func syncAppBadge(events: [CountdownEvent], settings: AppSettings) async {
        let center = UNUserNotificationCenter.current()
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }

        let targetCount: Int
        switch settings.appIconBadge {
        case .off:
            targetCount = 0
        case .pinnedEvent, .nextEvent:
            let snapshot = CountdownEngine.buildWidgetSnapshot(events: events, settings: settings)
            if snapshot.isEmpty {
                targetCount = 0
            } else {
                targetCount = max(0, Int(snapshot.shortValue.filter(\.isNumber)) ?? 0)
            }
        }

        try? await center.setBadgeCount(targetCount)
    }
}
