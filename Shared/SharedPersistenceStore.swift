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
    private static let stateDefaultsKey = "until_app_state_v1"
    private static let snapshotDefaultsKey = "until_widget_snapshot_v1"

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

    /// Reads App Group identifiers from the embedded provisioning profile (supporting AltStore/SideStore/Sideloadly
    /// bundle ID rewrites) plus derived bundle-ID candidates, returning the first container accessible on device.
    public static func resolvedAppGroupIdentifier() -> String? {
        let fm = FileManager.default
        var candidates: [String] = []

        if let profileURL = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
           let rawData = try? Data(contentsOf: profileURL),
           let rawText = String(data: rawData, encoding: .isoLatin1),
           let startRange = rawText.range(of: "<plist"),
           let endRange = rawText.range(of: "</plist>"),
           startRange.lowerBound < endRange.upperBound {
            let plistString = String(rawText[startRange.lowerBound..<endRange.upperBound])
            if let plistData = plistString.data(using: .utf8),
               let dict = try? PropertyListSerialization.propertyList(from: plistData, format: nil) as? [String: Any],
               let entitlements = dict["Entitlements"] as? [String: Any],
               let groups = entitlements["com.apple.security.application-groups"] as? [String] {
                candidates.append(contentsOf: groups)
            }
        }

        if let bundleID = Bundle.main.bundleIdentifier, !bundleID.isEmpty {
            var baseBundleID = bundleID
            let isExtension = Bundle.main.bundleURL.pathExtension == "appex"
            if isExtension, let dotRange = baseBundleID.range(of: ".", options: .backwards) {
                baseBundleID = String(baseBundleID[..<dotRange.lowerBound])
            } else if baseBundleID.hasSuffix(".widget") {
                baseBundleID = String(baseBundleID.dropLast(".widget".count))
            }
            candidates.append("group.\(baseBundleID)")
        }

        candidates.append(AppConstants.appGroupID)

        var seen = Set<String>()
        for groupID in candidates where seen.insert(groupID).inserted {
            if fm.containerURL(forSecurityApplicationGroupIdentifier: groupID) != nil {
                return groupID
            }
        }
        return nil
    }

    public static var activeAppGroupID: String? {
        resolvedAppGroupIdentifier()
    }

    /// Resolves the shared App Group directory when entitled, falling back cleanly to
    /// Application Support so unsigned IPAs without App Groups never crash on launch.
    public static func storageDirectoryURL() -> URL {
        let fm = FileManager.default
        let baseDir: URL
        if let groupID = resolvedAppGroupIdentifier(),
           let groupURL = fm.containerURL(forSecurityApplicationGroupIdentifier: groupID) {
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
        if let data = try? Data(contentsOf: url),
           let decoded = try? decoder.decode(PersistedAppState.self, from: data) {
            return decoded
        }

        if let groupID = resolvedAppGroupIdentifier(),
           let defaults = UserDefaults(suiteName: groupID),
           let data = defaults.data(forKey: stateDefaultsKey),
           let decoded = try? decoder.decode(PersistedAppState.self, from: data) {
            return decoded
        }

        return PersistedAppState()
    }

    public static func saveState(_ state: PersistedAppState) {
        let url = storageDirectoryURL().appendingPathComponent(stateFileName)
        do {
            let data = try encoder.encode(state)
            try data.write(to: url, options: .atomic)
            if let groupID = resolvedAppGroupIdentifier(),
               let defaults = UserDefaults(suiteName: groupID) {
                defaults.set(data, forKey: stateDefaultsKey)
            }
        } catch {
            logger.error("Failed saving persisted state: \(error.localizedDescription, privacy: .public)")
        }
    }

    public static func saveWidgetSnapshot(_ snapshot: WidgetSnapshot) {
        let url = storageDirectoryURL().appendingPathComponent(widgetSnapshotFileName)
        do {
            let data = try encoder.encode(snapshot)
            try data.write(to: url, options: .atomic)
            if let groupID = resolvedAppGroupIdentifier(),
               let defaults = UserDefaults(suiteName: groupID) {
                defaults.set(data, forKey: snapshotDefaultsKey)
            }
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

        if let groupID = resolvedAppGroupIdentifier(),
           let defaults = UserDefaults(suiteName: groupID),
           let data = defaults.data(forKey: snapshotDefaultsKey),
           let decoded = try? decoder.decode(WidgetSnapshot.self, from: data) {
            return decoded
        }

        let state = loadState()
        return CountdownEngine.buildWidgetSnapshot(events: state.events, now: .now, settings: state.settings)
    }
}
