import Foundation
import os
import UIKit

nonisolated public enum MediaStorage {
    private static let logger = Logger(subsystem: "com.until.countdown", category: "MediaStorage")

    public static func mediaDirectoryURL() -> URL {
        let fm = FileManager.default
        let docs = fm.urls(for: .documentDirectory, in: .userDomainMask).first ?? fm.temporaryDirectory
        let dir = docs.appendingPathComponent("UntilMedia", isDirectory: true)
        if !fm.fileExists(atPath: dir.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    public static func resolveURL(for storedValue: String) -> URL {
        if storedValue.hasPrefix("/") {
            return URL(fileURLWithPath: storedValue)
        }
        return mediaDirectoryURL().appendingPathComponent(storedValue)
    }

    public static func loadImage(for storedValue: String) -> UIImage? {
        let url = resolveURL(for: storedValue)
        if let image = UIImage(contentsOfFile: url.path) {
            return image
        }
        // Fallback if stored as a filename inside legacy paths
        let lastName = URL(fileURLWithPath: storedValue).lastPathComponent
        let fallbackURL = mediaDirectoryURL().appendingPathComponent(lastName)
        return UIImage(contentsOfFile: fallbackURL.path)
    }

    public static func saveImageData(_ data: Data) throws -> String {
        guard let image = UIImage(data: data),
              let jpegData = image.jpegData(compressionQuality: 0.88) else {
            throw CocoaError(.fileWriteUnknown)
        }
        let fileName = "bg_\(UUID().uuidString).jpg"
        let destination = mediaDirectoryURL().appendingPathComponent(fileName)
        try jpegData.write(to: destination, options: .atomic)
        return fileName
    }

    public static func downloadAndSaveRemoteImage(from url: URL) async throws -> String {
        let (data, response) = try await URLSession.shared.data(from: url)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw URLError(.badServerResponse)
        }
        return try saveImageData(data)
    }

    public static func removeManagedImage(storedValue: String?) {
        guard let storedValue, !storedValue.isEmpty else { return }
        let url = resolveURL(for: storedValue)
        if FileManager.default.fileExists(atPath: url.path) {
            do {
                try FileManager.default.removeItem(at: url)
            } catch {
                logger.debug("Could not delete image \(storedValue, privacy: .public): \(error.localizedDescription, privacy: .public)")
            }
        }
    }
}
