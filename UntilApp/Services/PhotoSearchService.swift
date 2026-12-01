import Foundation

nonisolated public struct PhotoSearchResult: Identifiable, Hashable, Sendable {
    public let id: String
    public let thumbURL: URL
    public let fullURL: URL
    public let author: String
    public let source: String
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
        let id: String
        let urls: Urls?
        let user: User?
    }
    let results: [Item]?
}

nonisolated private struct PexelsSearchResponse: Decodable {
    struct Photo: Decodable {
        struct Src: Decodable {
            let large2x: String?
            let portrait: String?
            let medium: String?
        }
        let id: Int
        let photographer: String?
        let src: Src?
    }
    let photos: [Photo]?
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
    public static func searchLiveWallpapers(rawQuery: String) async throws -> [PhotoSearchResult] {
        let queries = AestheticPhotoQueryBuilder.build(from: rawQuery)

        if let unsplashKey = Bundle.main.object(forInfoDictionaryKey: "UNSPLASH_ACCESS_KEY") as? String,
           !unsplashKey.isEmpty {
            if let hits = try? await searchUnsplash(query: queries.stockQuery, accessKey: unsplashKey),
               !hits.isEmpty {
                return hits
            }
        }

        if let pexelsKey = Bundle.main.object(forInfoDictionaryKey: "PEXELS_API_KEY") as? String,
           !pexelsKey.isEmpty {
            if let hits = try? await searchPexels(query: queries.stockQuery, apiKey: pexelsKey),
               !hits.isEmpty {
                return hits
            }
        }

        if let wallhavenHits = try? await searchWallhaven(query: queries.wallhavenQuery),
           !wallhavenHits.isEmpty {
            return wallhavenHits
        }

        return try await searchOpenverse(query: queries.stockQuery)
    }

    private static func searchUnsplash(query: String, accessKey: String) async throws -> [PhotoSearchResult] {
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        guard let url = URL(string: "https://api.unsplash.com/search/photos?query=\(encoded)&per_page=15&orientation=portrait&content_filter=high") else {
            return []
        }
        var req = URLRequest(url: url)
        req.setValue("Client-ID \(accessKey)", forHTTPHeaderField: "Authorization")
        let (data, _) = try await URLSession.shared.data(for: req)
        let decoded = try JSONDecoder().decode(UnsplashSearchResponse.self, from: data)
        return (decoded.results ?? []).compactMap { item in
            guard let fullStr = item.urls?.regular,
                  let thumbStr = item.urls?.small,
                  let full = URL(string: fullStr),
                  let thumb = URL(string: thumbStr) else {
                return nil
            }
            return PhotoSearchResult(
                id: "unsplash_\(item.id)",
                thumbURL: thumb,
                fullURL: full,
                author: item.user?.name ?? "Unsplash Photographer",
                source: "Unsplash"
            )
        }
    }

    private static func searchPexels(query: String, apiKey: String) async throws -> [PhotoSearchResult] {
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        guard let url = URL(string: "https://api.pexels.com/v1/search?query=\(encoded)&per_page=15&orientation=portrait") else {
            return []
        }
        var req = URLRequest(url: url)
        req.setValue(apiKey, forHTTPHeaderField: "Authorization")
        let (data, _) = try await URLSession.shared.data(for: req)
        let decoded = try JSONDecoder().decode(PexelsSearchResponse.self, from: data)
        return (decoded.photos ?? []).compactMap { item in
            guard let fullStr = item.src?.portrait ?? item.src?.large2x,
                  let full = URL(string: fullStr),
                  let thumb = URL(string: item.src?.medium ?? fullStr) else {
                return nil
            }
            return PhotoSearchResult(
                id: "pexels_\(item.id)",
                thumbURL: thumb,
                fullURL: full,
                author: item.photographer ?? "Pexels Photographer",
                source: "Pexels"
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
        return (decoded.data ?? []).prefix(15).compactMap { item in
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
        let tall = try await fetchOpenverse(query: query, tallOnly: true)
        if tall.count >= 4 {
            return tall
        }
        return try await fetchOpenverse(query: query, tallOnly: false)
    }

    private static func fetchOpenverse(query: String, tallOnly: Bool) async throws -> [PhotoSearchResult] {
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        let ratio = tallOnly ? "&aspect_ratio=tall" : ""
        guard let url = URL(string: "https://api.openverse.org/v1/images/?q=\(encoded)&source=stocksnap,wordpress,rawpixel&category=photograph\(ratio)&page_size=15&mature=false") else {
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
