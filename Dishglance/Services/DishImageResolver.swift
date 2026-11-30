//
//  DishImageResolver.swift
//  Dishglance
//
//  Gets a picture for every dish, trying the cheapest and most truthful
//  source first: 1) a photo on the restaurant's own page, 2) a web image
//  search, 3) an AI generated image. Each result is cached by ImageStore
//  and reported back one dish at a time so the grid fills in live.
//

import Foundation

@MainActor
struct DishImageResolver {
    var store = ImageStore.shared
    var search = ImageSearchService()
    var gemini = GeminiService()

    struct Options {
        var allowWebSearch = true
        var allowGenerated = true
    }

    /// Resolves photos for every dish without one. Calls `onUpdate` on the
    /// main actor after each dish, with the updated item.
    func resolveAll(menu: MenuResult, options: Options, onUpdate: @MainActor @escaping (MenuItem) -> Void) async {
        // A dish counts as pending when its photo file is missing, which also
        // covers a cleared cache: the saved menu still names the file.
        let pending = menu.items.filter { !store.hasImage(for: $0) }
        guard !pending.isEmpty else { return }
        let host = menu.restaurantWebsite.flatMap { URL(string: $0)?.host }
        // Generation quota is shared; stop trying after the first quota error.
        var generationBlocked = false

        await withTaskGroup(of: (MenuItem, Bool).self) { group in
            var iterator = pending.makeIterator()
            var running = 0
            func startNext() {
                guard let item = iterator.next() else { return }
                running += 1
                let blocked = generationBlocked
                group.addTask { @MainActor in
                    await self.resolve(item, restaurant: menu.restaurantName, host: host, options: options, generationBlocked: blocked)
                }
            }
            for _ in 0..<AppConfig.photoConcurrency { startNext() }
            for await (item, quotaError) in group {
                running -= 1
                if quotaError { generationBlocked = true }
                onUpdate(item)
                startNext()
            }
        }
    }

    /// Dish name plus its first ingredients, so a name like "Aguachile del
    /// Rey" searches for the seafood it is made of, not a lookalike.
    static func searchTerms(for item: MenuItem) -> String {
        let extras = item.ingredients.prefix(3).joined(separator: " ")
        return extras.isEmpty ? item.name : "\(item.name) \(extras)"
    }

    /// One dish. Returns the item (updated or unchanged) and whether image
    /// generation hit a quota error.
    func resolve(_ item: MenuItem, restaurant: String, host: String?, options: Options, generationBlocked: Bool) async -> (MenuItem, Bool) {
        var item = item

        // 1. Photo on the restaurant's own page.
        if let urlString = item.imageURL, let url = URL(string: urlString),
           let data = try? await store.download(url), let file = try? store.save(data, for: item.id) {
            item.localImageFile = file
            item.imageSource = .website
            return (item, false)
        }

        // 2. Web image search: try the candidates in order, since some hosts
        //    refuse to serve the image to anyone but Google's crawler.
        if options.allowWebSearch, AppConfig.hasImageSearch,
           let candidates = try? await search.searchDishPhotos(restaurant: restaurant, dish: Self.searchTerms(for: item), preferHost: host) {
            for url in candidates {
                if let data = try? await store.download(url), let file = try? store.save(data, for: item.id) {
                    item.imageURL = url.absoluteString
                    item.localImageFile = file
                    item.imageSource = .web
                    return (item, false)
                }
            }
        }

        // 3. AI generated image.
        if options.allowGenerated, !generationBlocked {
            let prompt = """
            Photograph of \(item.name) as served at \(restaurant), a restaurant. \
            \(item.itemDescription.isEmpty ? "" : "The dish: \(item.itemDescription). ")\
            Realistic food photography for a menu, plated on a table, soft natural light, \
            slightly overhead angle, no text, no people.
            """
            do {
                let data = try await gemini.generateImage(prompt: prompt)
                let file = try store.save(data, for: item.id)
                item.localImageFile = file
                item.imageSource = .generated
                return (item, false)
            } catch APIError.badStatus(let code, _) where code == 429 || code == 403 {
                return (item, true)
            } catch {
                return (item, false)
            }
        }
        return (item, false)
    }
}
