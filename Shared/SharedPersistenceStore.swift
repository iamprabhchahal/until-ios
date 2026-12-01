import Foundation
import os

nonisolated public struct PersistedAppState: Codable, Sendable {
    public var events: [CountdownEvent]
    public var categories: [EventCategory]
    public var snippets: [EventSnippet]
    public var settings: AppSettings

    public init(
        events: [CountdownEvent] = [],
        categories: [EventCategory] = [],
        snippets: [EventSnippet] = [],
        settings: AppSettings = AppSettings()
    ) {
        self.events = events
        self.categories = categories
        self.snippets = snippets
        self.settings = settings
    }
}

nonisolated public enum SharedPersistenceStore {
    private static let logger = Logger(subsystem: "com.until.countdown", category: "Persistence")
    private static let stateFileName = "until_state.json"
    private static let widgetSnapshotFileName = "widget_snapshot.json"

    private static var encoder: JSONEncoder {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        enc.outputFormatting = [.sortedKeys]
        return enc
    }

    private static var decoder: JSONDecoder {
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        return dec
    }

    /// Resolves the App Group directory when entitled, falling back cleanly to
    /// Application Support so unsigned / re-signed IPAs never fail on launch.
    public static func storageDirectoryURL() -> URL {
        let fm = FileManager.default
        let baseDir: URL
        if let groupURL = fm.containerURL(forSecurityApplicationGroupIdentifier: AppConstants.appGroupID) {
            baseDir = groupURL.appendingPathComponent("UntilData", isDirectory: true)
        } else {
            let supportDir = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? fm.temporaryDirectory
            baseDir = supportDir.appendingPathComponent("UntilData", isDirectory: true)
        }

        if !fm.fileExists(atPath: baseDir.path) {
            try? fm.createDirectory(at: baseDir, withIntermediateDirectories: true)
        }
        return baseDir
    }

    public static func loadState() -> PersistedAppState {
        let url = storageDirectoryURL().appendingPathComponent(stateFileName)
        guard let data = try? Data(contentsOf: url) else {
            return PersistedAppState()
        }
        do {
            return try decoder.decode(PersistedAppState.self, from: data)
        } catch {
            logger.error("Failed decoding persisted state: \(error.localizedDescription, privacy: .public)")
            return PersistedAppState()
        }
    }

    public static func saveState(_ state: PersistedAppState) {
        let url = storageDirectoryURL().appendingPathComponent(stateFileName)
        do {
            let data = try encoder.encode(state)
            try data.write(to: url, options: .atomic)
        } catch {
            logger.error("Failed saving persisted state: \(error.localizedDescription, privacy: .public)")
        }
    }

    public static func saveWidgetSnapshot(_ snapshot: WidgetSnapshot) {
        let url = storageDirectoryURL().appendingPathComponent(widgetSnapshotFileName)
        do {
            let data = try encoder.encode(snapshot)
            try data.write(to: url, options: .atomic)
        } catch {
            logger.error("Failed saving widget snapshot: \(error.localizedDescription, privacy: .public)")
        }
    }

    public static func loadWidgetSnapshot() -> WidgetSnapshot {
        let url = storageDirectoryURL().appendingPathComponent(widgetSnapshotFileName)
        if let data = try? Data(contentsOf: url),
           let decoded = try? decoder.decode(WidgetSnapshot.self, from: data) {
            return decoded
        }
        let state = loadState()
        return CountdownEngine.buildWidgetSnapshot(events: state.events, now: .now, settings: state.settings)
    }
}
