//
//  MenuDiscoveryService.swift
//  Dishglance
//
//  Finds a restaurant's current menu online. Step 1 collects candidate
//  pages (the restaurant's website from Apple Maps, plus a web search when
//  a Google Search key is set). Step 2 has Gemini read those pages and
//  return the dishes plus links to fuller menu or ordering pages. Step 3
//  follows those links once, so a homepage that only links to "Dinner
//  Menu" or "Order Online" still produces the complete menu.
//

import Foundation

enum MenuDiscoveryError: LocalizedError {
    case noWebsite
    case noMenuFound(pagesRead: Int)

    var errorDescription: String? {
        switch self {
        case .noWebsite:
            return "Apple Maps has no website for this restaurant, so there is nothing to read online."
        case .noMenuFound(let pages):
            return pages == 0
                ? "The restaurant's pages could not be read."
                : "No dishes were found on the \(pages) page\(pages == 1 ? "" : "s") that were read."
        }
    }
}

@MainActor
struct MenuDiscoveryService {
    var gemini = GeminiService()
    var search = ImageSearchService()

    /// Hosts that block automated readers or never hold a full menu.
    private static let skippedHosts = ["yelp.com", "facebook.com", "instagram.com", "tripadvisor.com", "google.com", "maps.apple.com"]

    func discover(restaurant: Restaurant, onStep: @MainActor (DiscoveryStep) -> Void) async throws -> MenuResult {
        onStep(.findingPages)
        var candidates: [String] = []
        if let site = restaurant.website {
            candidates.append(site.absoluteString)
            // Read the homepage ourselves and pull out its menu links. This is
            // deterministic and catches "/menu/" style links Gemini can miss.
            candidates.append(contentsOf: await Self.harvestMenuLinks(from: site))
        }
        // Only search the web for menu pages when Apple Maps has no website.
        // Third-party pages (delivery apps, blogs) make Gemini's recitation
        // filter drop the whole answer when it quotes them, so the
        // restaurant's own pages are the better source whenever they exist.
        if restaurant.website == nil, AppConfig.hasImageSearch {
            let query = "\(restaurant.name) \(restaurant.city) menu"
            let found = (try? await search.searchPages(query: query, count: 5)) ?? []
            candidates.append(contentsOf: found.map(\.absoluteString))
        }
        candidates = Self.clean(candidates, excluding: [])
        guard !candidates.isEmpty else { throw MenuDiscoveryError.noWebsite }

        onStep(.readingMenu)
        let (payload, firstURLs) = try await readMenu(restaurant: restaurant, urls: Array(candidates.prefix(AppConfig.maxMenuPagesPerRequest)))
        var items = payload.items
        var readURLs = firstURLs

        // Second hop: follow menu or ordering links when the first pass was thin.
        let links = Self.clean(payload.menuLinks ?? [], excluding: readURLs)
        if items.count < 8, !links.isEmpty {
            let (second, moreURLs) = try await readMenu(restaurant: restaurant, urls: Array(links.prefix(AppConfig.maxMenuPagesPerRequest)))
            items = Self.merge(items, second.items)
            readURLs.append(contentsOf: moreURLs)
        }

        guard !items.isEmpty else { throw MenuDiscoveryError.noMenuFound(pagesRead: readURLs.count) }

        return MenuResult(
            restaurantName: restaurant.name,
            restaurantAddress: restaurant.address,
            restaurantWebsite: restaurant.website?.absoluteString,
            origin: .online,
            sourceURLs: readURLs,
            items: items
        )
    }

    // MARK: - One Gemini read

    private func readMenu(restaurant: Restaurant, urls: [String]) async throws -> (ParsedMenuPayload, [String]) {
        let prompt = """
        You are building a visual menu for the restaurant "\(restaurant.name)" at \(restaurant.address).
        Read the pages listed below. Answer with JSON text only, no commentary, in this shape:
        {
          "restaurantName": string or null,
          "menuLinks": [absolute URLs of other pages on these sites that hold the full menu or online ordering, such as "menu", "dinner menu", "lunch menu", "order online", or an ordering portal like order.online, toasttab, chownow, clover, square, versieats, doordash storefront],
          "items": [ { "name": string, "section": string, "description": string, "price": string or null, "imageURL": string or null } ]
        }
        Rules:
        - "items" holds every dish and drink actually listed with its menu text. Do not invent dishes. Skip catering packages, party trays, gift cards and hours.
        - "section" is the heading the item appears under (for example "Appetizers", "Kabobs", "Desserts").
        - "description" is the menu's own description, or one short sentence if the menu has none.
        - "price" exactly as printed, or null.
        - "imageURL" is the direct URL of a photo of that specific dish on the page (an <img> src), or null. Never a logo or a generic banner.
        - Keep "menuLinks" empty if the pages you read already contain the full menu.
        """
        var response = try await gemini.readPages(service: "Gemini · read menu pages", prompt: prompt, urls: urls)
        if response.outputJSONData == nil {
            // An empty reply usually means the recitation filter dropped text
            // copied verbatim from a page. Ask for paraphrased descriptions
            // and read only the first few pages.
            let retryPrompt = prompt + "\n- Write every description in your own words. Never copy a sentence from the page."
            response = try await gemini.readPages(service: "Gemini · read menu pages (retry)", prompt: retryPrompt, urls: Array(urls.prefix(3)))
        }
        guard let data = response.outputJSONData else {
            let reason = response.candidates?.first?.finishReason ?? "no content"
            throw APIError.network("The menu reader returned nothing (\(reason)).")
        }
        do {
            let payload = try JSONDecoder().decode(ParsedMenuPayload.self, from: data)
            return (payload, response.retrievedURLs)
        } catch {
            throw APIError.decoding(error.localizedDescription)
        }
    }

    // MARK: - Link harvesting

    private static let menuWords = ["menu", "order", "lunch", "dinner", "brunch", "breakfast", "food", "dishes", "specials", "takeout", "take-out", "delivery"]
    private static let orderingHosts = ["order.online", "toasttab.com", "chownow.com", "clover.com", "squareup.com", "square.site", "versieats.com", "menufy.com", "slicelife.com", "ezcater.com", "grubhub.com", "doordash.com", "ubereats.com", "popmenu.com", "spoton.com", "owner.com", "bentobox", "getbento.com"]

    /// Fetches one page and returns absolute links that look like menu or
    /// ordering pages, on the same site or on a known ordering portal.
    static func harvestMenuLinks(from page: URL) async -> [String] {
        var request = URLRequest(url: page)
        request.timeoutInterval = 10
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 Dishglance/1.0", forHTTPHeaderField: "User-Agent")
        guard let (data, _) = try? await URLSession.shared.data(for: request),
              let html = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) else { return [] }

        let pattern = #"href\s*=\s*["']([^"'#]+)["']"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return [] }
        let range = NSRange(html.startIndex..., in: html)
        let host = page.host?.lowercased().replacingOccurrences(of: "www.", with: "") ?? ""
        var found: [String] = []
        for match in regex.matches(in: html, range: range) {
            guard let r = Range(match.range(at: 1), in: html) else { continue }
            let raw = String(html[r])
            guard let url = URL(string: raw, relativeTo: page)?.absoluteURL, let linkHost = url.host?.lowercased() else { continue }
            let path = url.path.lowercased()
            if path.hasSuffix(".css") || path.hasSuffix(".js") || path.hasSuffix(".png") || path.hasSuffix(".jpg") { continue }
            let sameSite = linkHost.replacingOccurrences(of: "www.", with: "") == host
            let portal = orderingHosts.contains { linkHost.hasSuffix($0) }
            let mentionsMenu = menuWords.contains { path.contains($0) }
            if (sameSite && mentionsMenu) || portal {
                found.append(url.absoluteString)
            }
        }
        // Common menu paths, in case the page uses a JavaScript menu with no plain links.
        found.append(page.appendingPathComponent("menu").absoluteString)
        // Shorter paths first: a menu index page beats a single dish's page.
        return found.sorted { ($0.count, $0) < ($1.count, $1) }
    }

    // MARK: - Helpers

    private static func clean(_ urls: [String], excluding read: [String]) -> [String] {
        var seen = Set(read.map(normalize))
        var result: [String] = []
        for raw in urls {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let url = URL(string: trimmed), let host = url.host?.lowercased(),
                  url.scheme == "https" || url.scheme == "http" else { continue }
            if skippedHosts.contains(where: { host.hasSuffix($0) }) { continue }
            if seen.insert(normalize(trimmed)).inserted { result.append(trimmed) }
        }
        return result
    }

    private static func normalize(_ url: String) -> String {
        var s = url.lowercased()
        if s.hasSuffix("/") { s.removeLast() }
        return s.replacingOccurrences(of: "http://", with: "https://").replacingOccurrences(of: "://www.", with: "://")
    }

    /// Combines two passes, keeping the first occurrence of each dish name.
    private static func merge(_ first: [MenuItem], _ second: [MenuItem]) -> [MenuItem] {
        var seen = Set(first.map { $0.name.lowercased() })
        var result = first
        for item in second where seen.insert(item.name.lowercased()).inserted {
            result.append(item)
        }
        return result
    }
}
