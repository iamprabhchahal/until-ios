import Foundation
import Observation
import WidgetKit

@MainActor
@Observable
public final class UntilStore {
    public var events: [CountdownEvent]
    public var categories: [EventCategory]
    public var snippets: [EventSnippet]
    public var settings: AppSettings

    public init() {
        let loaded = SharedPersistenceStore.loadState()
        self.events = loaded.events
        self.categories = loaded.categories
        self.snippets = loaded.snippets
        self.settings = loaded.settings
        HapticEngine.shared.isEnabled = loaded.settings.hapticsEnabled
        pushWidgetSnapshotAndReload()
    }

    public func persist() {
        SharedPersistenceStore.saveState(
            PersistedAppState(
                events: events,
                categories: categories,
                snippets: snippets,
                settings: settings
            )
        )
        pushWidgetSnapshotAndReload()
    }

    public func pushWidgetSnapshotAndReload() {
        let snapshot = CountdownEngine.buildWidgetSnapshot(
            events: events,
            now: .now,
            settings: settings
        )
        SharedPersistenceStore.saveWidgetSnapshot(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
    }

    public func snippetCount(for eventID: String) -> Int {
        snippets.filter { $0.eventId == eventID }.count
    }

    public func snippetsForEvent(_ eventID: String) -> [EventSnippet] {
        snippets
            .filter { $0.eventId == eventID }
            .sorted { a, b in
                if a.sortOrder != b.sortOrder { return a.sortOrder < b.sortOrder }
                return a.createdAt < b.createdAt
            }
    }

    @discardableResult
    public func resolveOrCreateCategory(forTitle title: String) -> String? {
        guard let suggestion = AutoCategoryDetector.detect(from: title) else {
            return nil
        }
        let target = suggestion.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let existing = categories.first(where: {
            $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == target
        }) {
            return existing.id
        }
        let created = EventCategory(
            name: suggestion.name,
            hexColor: suggestion.hexColor,
            sfSymbol: suggestion.sfSymbol,
            sortOrder: categories.count
        )
        categories.append(created)
        persist()
        return created.id
    }

    @discardableResult
    public func createCategory(name: String, hexColor: String, sfSymbol: String) -> EventCategory {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cat = EventCategory(
            name: clean.isEmpty ? "Untitled" : clean,
            hexColor: hexColor,
            sfSymbol: sfSymbol,
            sortOrder: categories.count
        )
        categories.append(cat)
        persist()
        return cat
    }

    public func updateCategory(id: String, name: String, hexColor: String, sfSymbol: String) {
        guard let idx = categories.firstIndex(where: { $0.id == id }) else { return }
        categories[idx].name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        categories[idx].hexColor = hexColor
        categories[idx].sfSymbol = sfSymbol
        persist()
    }

    public func deleteCategory(id: String) {
        categories.removeAll { $0.id == id }
        for idx in events.indices where events[idx].categoryId == id {
            events[idx].categoryId = nil
        }
        persist()
    }

    @discardableResult
    public func createEvent(_ event: CountdownEvent) -> CountdownEvent {
        var next = event
        if next.categoryId == nil {
            next.categoryId = resolveOrCreateCategory(forTitle: next.title)
        }
        events.append(next)
        persist()
        let currentSettings = settings
        Task {
            await NotificationManager.syncNotifications(for: next, settings: currentSettings)
            await NotificationManager.syncAppBadge(events: self.events, settings: currentSettings)
        }
        return next
    }

    public func updateEvent(_ updated: CountdownEvent) {
        guard let idx = events.firstIndex(where: { $0.id == updated.id }) else { return }
        let old = events[idx]
        if old.backgroundType == .photo && old.backgroundValue != updated.backgroundValue {
            MediaStorage.removeManagedImage(storedValue: old.backgroundValue)
        }
        var copy = updated
        copy.updatedAt = .now
        events[idx] = copy
        persist()
        let currentSettings = settings
        Task {
            await NotificationManager.syncNotifications(for: copy, settings: currentSettings)
            await NotificationManager.syncAppBadge(events: self.events, settings: currentSettings)
        }
    }

    public func deleteEvent(id: String) {
        if let existing = events.first(where: { $0.id == id }), existing.backgroundType == .photo {
            MediaStorage.removeManagedImage(storedValue: existing.backgroundValue)
        }
        events.removeAll { $0.id == id }
        snippets.removeAll { $0.eventId == id }
        if settings.pinnedWidgetEventId == id {
            settings.pinnedWidgetEventId = nil
        }
        persist()
        let currentSettings = settings
        Task {
            await NotificationManager.cancelNotifications(forEventID: id)
            await NotificationManager.syncAppBadge(events: self.events, settings: currentSettings)
        }
    }

    public func pinEventToWidget(_ id: String?) {
        for idx in events.indices {
            let shouldPin = (events[idx].id == id)
            events[idx].isPinnedWidget = shouldPin
            if shouldPin {
                events[idx].hideFromWidgets = false
            }
        }
        settings.pinnedWidgetEventId = id
        persist()
        let currentSettings = settings
        Task {
            await NotificationManager.syncAppBadge(events: self.events, settings: currentSettings)
        }
    }

    public func updateSettings(_ transform: (inout AppSettings) -> Void) {
        let oldReminderHour = settings.reminderHour
        let oldDefaultReminders = settings.defaultReminders
        transform(&settings)
        HapticEngine.shared.isEnabled = settings.hapticsEnabled
        persist()
        let currentSettings = settings
        let snapshotEvents = events
        Task {
            if oldReminderHour != currentSettings.reminderHour || oldDefaultReminders != currentSettings.defaultReminders {
                await NotificationManager.syncAllNotifications(events: snapshotEvents, settings: currentSettings)
            }
            await NotificationManager.syncAppBadge(events: snapshotEvents, settings: currentSettings)
        }
    }

    public func addSnippet(
        eventId: String,
        kind: SnippetKind,
        title: String,
        content: String,
        urlString: String?,
        theme: SnippetTheme
    ) {
        let order = snippets.filter { $0.eventId == eventId }.count
        let snippet = EventSnippet(
            eventId: eventId,
            kind: kind,
            title: title,
            content: content,
            urlString: urlString,
            theme: theme,
            sortOrder: order
        )
        snippets.append(snippet)
        persist()
    }

    public func updateSnippet(_ updated: EventSnippet) {
        guard let idx = snippets.firstIndex(where: { $0.id == updated.id }) else { return }
        snippets[idx] = updated
        persist()
    }

    public func deleteSnippet(id: String) {
        snippets.removeAll { $0.id == id }
        persist()
    }

    public func addTodoItem(snippetId: String, label: String) {
        let clean = label.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty,
              let idx = snippets.firstIndex(where: { $0.id == snippetId }) else { return }
        let entry = TodoEntry(label: clean, isCompleted: false, sortOrder: snippets[idx].items.count)
        snippets[idx].items.append(entry)
        persist()
    }

    public func toggleTodoItem(snippetId: String, itemId: String) {
        guard let sIdx = snippets.firstIndex(where: { $0.id == snippetId }),
              let tIdx = snippets[sIdx].items.firstIndex(where: { $0.id == itemId }) else { return }
        snippets[sIdx].items[tIdx].isCompleted.toggle()
        persist()
    }

    public func deleteTodoItem(snippetId: String, itemId: String) {
        guard let sIdx = snippets.firstIndex(where: { $0.id == snippetId }) else { return }
        snippets[sIdx].items.removeAll { $0.id == itemId }
        persist()
    }

    public func exportBackupBundle() -> BackupBundle {
        BackupBundle(events: events, snippets: snippets, categories: categories, settings: settings)
    }

    public func restoreBackupBundle(_ bundle: BackupBundle) {
        events = bundle.events
        categories = bundle.categories
        snippets = bundle.snippets
        settings = bundle.settings
        HapticEngine.shared.isEnabled = settings.hapticsEnabled
        persist()
        let snapshotEvents = events
        let currentSettings = settings
        Task {
            await NotificationManager.syncAllNotifications(events: snapshotEvents, settings: currentSettings)
            await NotificationManager.syncAppBadge(events: snapshotEvents, settings: currentSettings)
        }
    }
}
