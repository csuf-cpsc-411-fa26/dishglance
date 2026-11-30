//
//  ImageSearchService.swift
//  Dishglance
//
//  POST requests to the Serper.dev API, which returns Google Search and
//  Google Images results as JSON. Used two ways: a web search to find a
//  restaurant's menu pages, and an image search to find a real photo of a
//  dish. Skipped when no key is set. (Google's own Custom Search JSON API
//  is closed to new customers as of 2026, so Serper stands in for it.)
//

import Foundation

struct SerperImageResponse: Decodable {
    let images: [Item]?

    struct Item: Decodable {
        let title: String?
        let imageUrl: String
        let imageWidth: Int?
        let imageHeight: Int?
        let source: String?
        let domain: String?
        let link: String?
    }
}

struct SerperWebResponse: Decodable {
    let organic: [Item]?

    struct Item: Decodable {
        let title: String?
        let link: String
    }
}

@MainActor
struct ImageSearchService {
    var client = APIClient()

    /// Web pages matching the query, for example "Darya Santa Ana menu".
    func searchPages(query: String, count: Int = 5) async throws -> [URL] {
        let data = try await send(path: "search", query: query, count: count, service: "Serper · menu pages")
        let response = try Self.decode(SerperWebResponse.self, from: data)
        return (response.organic ?? []).compactMap { URL(string: $0.link) }
    }

    /// Hosts whose image links only work for Google's crawler, not for an app.
    private static let blockedImageHosts = ["instagram.com", "facebook.com", "fbsbx.com", "tiktok.com", "tiktokcdn", "x.com", "twitter.com", "twimg.com"]

    /// Candidate photos for a dish, best first. Results from the restaurant's
    /// own site rank first, so the real menu photo wins over a lookalike.
    /// Callers try them in order because some hosts refuse the download.
    func searchDishPhotos(restaurant: String, dish: String, preferHost: String?, limit: Int = 6) async throws -> [URL] {
        let data = try await send(path: "images", query: "\(restaurant) \(dish)", count: 10, service: "Serper · dish photo")
        let response = try Self.decode(SerperImageResponse.self, from: data)
        let usable = (response.images ?? []).filter { item in
            guard let url = URL(string: item.imageUrl), url.scheme == "https", let host = url.host?.lowercased() else { return false }
            if Self.blockedImageHosts.contains(where: { host.contains($0) }) { return false }
            if let domain = item.domain?.lowercased(), Self.blockedImageHosts.contains(where: { domain.contains($0) }) { return false }
            let w = item.imageWidth ?? 0, h = item.imageHeight ?? 0
            return w == 0 || (w >= 300 && h >= 200)
        }
        let host = preferHost?.lowercased().replacingOccurrences(of: "www.", with: "")
        let own = usable.filter { item in
            guard let host else { return false }
            return (item.domain ?? "").lowercased().contains(host)
        }
        let rest = usable.filter { item in !own.contains { $0.imageUrl == item.imageUrl } }
        return (own + rest).prefix(limit).compactMap { URL(string: $0.imageUrl) }
    }

    private func send(path: String, query: String, count: Int, service: String) async throws -> Data {
        guard AppConfig.hasImageSearch else { throw APIError.missingKey("Serper") }
        guard let url = URL(string: "\(AppConfig.serperBaseURL)/\(path)") else { throw APIError.network("Invalid search URL") }
        let body = try JSONSerialization.data(withJSONObject: ["q": query, "num": min(max(count, 1), 10), "gl": "us", "hl": "en"])
        let request = APIRequest(
            service: service,
            method: .post,
            url: url,
            headers: ["Content-Type": "application/json", "X-API-KEY": Secrets.serperAPIKey],
            body: body,
            secretHeaders: ["X-API-KEY"]
        )
        return try await client.send(request)
    }

    private static func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do { return try JSONDecoder().decode(T.self, from: data) }
        catch { throw APIError.decoding(error.localizedDescription) }
    }
}
