import Foundation

nonisolated public struct PhotoSearchResult: Identifiable, Hashable, Sendable {
    public let id: String
    public let thumbURL: URL
    public let fullURL: URL
    public let author: String
    public let source: String
    public let downloadLocationURL: URL?

    public init(
        id: String,
        thumbURL: URL,
        fullURL: URL,
        author: String,
        source: String,
        downloadLocationURL: URL? = nil
    ) {
        self.id = id
        self.thumbURL = thumbURL
        self.fullURL = fullURL
        self.author = author
        self.source = source
        self.downloadLocationURL = downloadLocationURL
    }
}

nonisolated private struct UnsplashSearchResponse: Decodable {
    struct Item: Decodable {
        struct Urls: Decodable {
            let regular: String?
            let small: String?
        }
        struct User: Decodable {
            let name: String?
        }
        struct Links: Decodable {
            let download_location: String?
        }
        let id: String
        let urls: Urls?
        let user: User?
        let links: Links?
    }
    let results: [Item]?
}

nonisolated private struct WallhavenSearchResponse: Decodable {
    struct Item: Decodable {
        struct Thumbs: Decodable {
            let large: String?
            let original: String?
        }
        struct Uploader: Decodable {
            let username: String?
        }
        let id: String
        let path: String?
        let thumbs: Thumbs?
        let uploader: Uploader?
    }
    let data: [Item]?
}

nonisolated private struct OpenverseSearchResponse: Decodable {
    struct Item: Decodable {
        let id: String
        let url: String?
        let thumbnail: String?
        let creator: String?
    }
    let results: [Item]?
}

nonisolated public enum PhotoSearchService {
    private static var unsplashAccessKey: String? {
        (Bundle.main.object(forInfoDictionaryKey: "UNSPLASH_ACCESS_KEY") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public static func searchLiveWallpapers(rawQuery: String) async throws -> [PhotoSearchResult] {
        let queries = AestheticPhotoQueryBuilder.build(from: rawQuery)

        if let key = unsplashAccessKey, !key.isEmpty {
            let unsplashHits = try await searchUnsplash(query: queries.stockQuery, accessKey: key)
            if !unsplashHits.isEmpty {
                return unsplashHits
            }
            // Retry with a serene minimalist fallback if an ultra-specific custom title had zero matches
            let fallbackHits = try await searchUnsplash(query: "minimalist aesthetic landscape", accessKey: key)
            if !fallbackHits.isEmpty {
                return fallbackHits
            }
        }

        if let wallhavenHits = try? await searchWallhaven(query: queries.wallhavenQuery),
           !wallhavenHits.isEmpty {
            return wallhavenHits
        }

        return try await searchOpenverse(query: queries.stockQuery)
    }

    public static func trackUnsplashDownloadIfNeeded(_ item: PhotoSearchResult) {
        guard let trackingURL = item.downloadLocationURL,
              let key = unsplashAccessKey,
              !key.isEmpty else {
            return
        }
        Task {
            var req = URLRequest(url: trackingURL)
            req.setValue("Client-ID \(key)", forHTTPHeaderField: "Authorization")
            req.setValue("v1", forHTTPHeaderField: "Accept-Version")
            _ = try? await URLSession.shared.data(for: req)
        }
    }

    private static func searchUnsplash(query: String, accessKey: String) async throws -> [PhotoSearchResult] {
        guard var components = URLComponents(string: "https://api.unsplash.com/search/photos") else {
            return []
        }
        components.queryItems = [
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "per_page", value: "24"),
            URLQueryItem(name: "orientation", value: "portrait"),
            URLQueryItem(name: "content_filter", value: "high"),
            URLQueryItem(name: "order_by", value: "relevant"),
        ]
        guard let url = components.url else { return [] }

        var req = URLRequest(url: url)
        req.setValue("Client-ID \(accessKey)", forHTTPHeaderField: "Authorization")
        req.setValue("v1", forHTTPHeaderField: "Accept-Version")

        let (data, response) = try await URLSession.shared.data(for: req)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw URLError(.badServerResponse)
        }
        let decoded = try JSONDecoder().decode(UnsplashSearchResponse.self, from: data)
        return (decoded.results ?? []).compactMap { item in
            guard let fullStr = item.urls?.regular,
                  let thumbStr = item.urls?.small,
                  let full = URL(string: fullStr),
                  let thumb = URL(string: thumbStr) else {
                return nil
            }
            let downloadLoc = item.links?.download_location.flatMap(URL.init(string:))
            return PhotoSearchResult(
                id: "unsplash_\(item.id)",
                thumbURL: thumb,
                fullURL: full,
                author: item.user?.name ?? "Unsplash Photographer",
                source: "Unsplash",
                downloadLocationURL: downloadLoc
            )
        }
    }

    private static func searchWallhaven(query: String) async throws -> [PhotoSearchResult] {
        let portrait = try await fetchWallhaven(query: query, portraitOnly: true)
        if portrait.count >= 4 {
            return portrait
        }
        let relaxed = try await fetchWallhaven(query: query, portraitOnly: false)
        if !relaxed.isEmpty {
            return relaxed
        }
        return try await fetchWallhaven(query: "minimalist landscape", portraitOnly: true)
    }

    private static func fetchWallhaven(query: String, portraitOnly: Bool) async throws -> [PhotoSearchResult] {
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        let ratios = portraitOnly ? "&ratios=9x16,10x16,9x18" : ""
        guard let url = URL(string: "https://wallhaven.cc/api/v1/search?q=\(encoded)&categories=100&purity=100\(ratios)&sorting=favorites") else {
            return []
        }
        var req = URLRequest(url: url)
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: req)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw URLError(.badServerResponse)
        }
        let decoded = try JSONDecoder().decode(WallhavenSearchResponse.self, from: data)
        return (decoded.data ?? []).prefix(16).compactMap { item in
            guard let fullStr = item.path,
                  let full = URL(string: fullStr),
                  let thumb = URL(string: item.thumbs?.large ?? item.thumbs?.original ?? fullStr) else {
                return nil
            }
            return PhotoSearchResult(
                id: "wallhaven_\(item.id)",
                thumbURL: thumb,
                fullURL: full,
                author: item.uploader?.username ?? "Wallhaven Curator",
                source: "Wallhaven"
            )
        }
    }

    private static func searchOpenverse(query: String) async throws -> [PhotoSearchResult] {
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        guard let url = URL(string: "https://api.openverse.org/v1/images/?q=\(encoded)&source=stocksnap,wordpress,rawpixel&category=photograph&aspect_ratio=tall&page_size=18&mature=false") else {
            return []
        }
        var req = URLRequest(url: url)
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: req)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw URLError(.badServerResponse)
        }
        let decoded = try JSONDecoder().decode(OpenverseSearchResponse.self, from: data)
        return (decoded.results ?? []).compactMap { item in
            guard let fullStr = item.url,
                  let full = URL(string: fullStr),
                  let thumb = URL(string: item.thumbnail ?? fullStr) else {
                return nil
            }
            return PhotoSearchResult(
                id: "openverse_\(item.id)",
                thumbURL: thumb,
                fullURL: full,
                author: item.creator ?? "Curated Stock",
                source: "Openverse"
            )
        }
    }
}
