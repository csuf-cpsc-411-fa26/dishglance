//
//  ImageSearchService.swift
//  Dishglance
//
//  GET requests to the Google Custom Search JSON API (Programmable Search).
//  Used two ways: a web search to find a restaurant's menu pages, and an
//  image search to find a real photo of a dish. Skipped when no key is set.
//

import Foundation

struct GoogleSearchResponse: Decodable {
    let items: [Item]?

    struct Item: Decodable {
        let link: String
        let displayLink: String?
        let title: String?
        let mime: String?
        let image: ImageInfo?
    }

    struct ImageInfo: Decodable {
        let width: Int?
        let height: Int?
        let thumbnailLink: String?
        let contextLink: String?
    }
}

@MainActor
struct ImageSearchService {
    var client = APIClient()

    /// Web pages matching the query, for example "Darya Irvine menu".
    func searchPages(query: String, count: Int = 5) async throws -> [URL] {
        let response = try await search(query: query, count: count, images: false)
        return (response.items ?? []).compactMap { URL(string: $0.link) }
    }

    /// Best photo for a dish. `preferHost` ranks results from the restaurant's
    /// own site first, so the real menu photo wins over a lookalike.
    func searchDishPhoto(restaurant: String, dish: String, preferHost: String?) async throws -> URL? {
        let response = try await search(query: "\(restaurant) \(dish)", count: 5, images: true)
        let items = (response.items ?? []).filter { item in
            guard let url = URL(string: item.link) else { return false }
            let w = item.image?.width ?? 0, h = item.image?.height ?? 0
            return url.scheme == "https" && (w == 0 || (w >= 300 && h >= 200))
        }
        let own = items.first { item in
            guard let host = preferHost, let display = item.displayLink else { return false }
            return display.lowercased().contains(host.lowercased())
        }
        return (own ?? items.first).flatMap { URL(string: $0.link) }
    }

    private func search(query: String, count: Int, images: Bool) async throws -> GoogleSearchResponse {
        guard AppConfig.hasGoogleSearch else { throw APIError.missingKey("Google Search") }
        var components = URLComponents(string: AppConfig.googleSearchURL)
        var query = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "num", value: String(min(max(count, 1), 10))),
            URLQueryItem(name: "safe", value: "active"),
            URLQueryItem(name: "cx", value: Secrets.googleSearchEngineID),
            URLQueryItem(name: "key", value: Secrets.googleSearchAPIKey)
        ]
        if images {
            query.append(URLQueryItem(name: "searchType", value: "image"))
            query.append(URLQueryItem(name: "imgType", value: "photo"))
        }
        components?.queryItems = query
        guard let url = components?.url else { throw APIError.network("Invalid search URL") }
        let request = APIRequest(
            service: images ? "Google Search · dish photo" : "Google Search · menu pages",
            method: .get,
            url: url,
            headers: ["Accept": "application/json"],
            secretQueryItems: ["key", "cx"]
        )
        return try await client.send(request, decoding: GoogleSearchResponse.self)
    }
}
