//
//  MenuScreenViewModel.swift
//  Dishglance
//
//  Drives the menu screen for one restaurant: loads a saved menu instantly,
//  or discovers the menu online, saves it, then fills in dish photos one by
//  one. Every photo update is written back to SwiftData so the next open
//  is instant and offline.
//

import Foundation
import Observation
import SwiftData

/// What the menu screen is asked to show.
enum MenuSource: Hashable {
    case restaurant(Restaurant)   // find the menu online
    case menu(MenuResult)         // a menu that already exists (saved, scanned, pasted)
}

@MainActor
@Observable
final class MenuScreenViewModel {
    enum Phase: Equatable {
        case idle
        case loading
        case loaded
        case failed(String)
    }

    let source: MenuSource
    private(set) var menu: MenuResult?
    private(set) var phase: Phase = .idle
    private(set) var progress = DiscoveryProgress()
    private(set) var isResolvingPhotos = false

    private let discovery = MenuDiscoveryService()
    private let resolver = DishImageResolver()
    private var photoTask: Task<Void, Never>?

    init(source: MenuSource) {
        self.source = source
    }

    var restaurantName: String {
        switch source {
        case .restaurant(let r): return r.name
        case .menu(let m): return m.restaurantName
        }
    }

    /// The restaurant to read online. A menu opened from Recents carries no
    /// Apple Maps result, so one is rebuilt from what was saved with it;
    /// that keeps refresh and scan available from the most common entry point.
    var restaurant: Restaurant? {
        switch source {
        case .restaurant(let r):
            return r
        case .menu(let m):
            guard !m.restaurantAddress.isEmpty else { return nil }
            return Restaurant(
                name: m.restaurantName,
                address: m.restaurantAddress,
                phone: m.restaurantPhone,
                website: m.restaurantWebsite.flatMap(URL.init(string:)),
                latitude: 0,
                longitude: 0
            )
        }
    }

    /// Apple Maps search for the restaurant, for the More menu.
    var mapsURL: URL? {
        let address: String
        switch source {
        case .restaurant(let r): address = r.address
        case .menu(let m): address = m.restaurantAddress
        }
        guard !address.isEmpty else { return nil }
        var components = URLComponents(string: "https://maps.apple.com/")
        components?.queryItems = [URLQueryItem(name: "q", value: "\(restaurantName), \(address)")]
        return components?.url
    }

    /// Loads the menu. A saved copy wins unless `force` asks for a fresh read.
    func load(context: ModelContext, force: Bool = false) async {
        guard phase != .loading else { return }
        // `.task` runs again whenever the screen reappears (for example after a
        // dish detail is popped). The loaded menu already carries its photo
        // file names, so reloading would only restart the photo search.
        if phase == .loaded, !force { return }
        if case .menu(let existing) = source, !force || restaurant == nil {
            // A scanned menu arrives as a value captured before any photo was
            // found; the saved copy has the photos that were resolved since.
            menu = Self.savedMenu(id: existing.id, in: context)?.menuResult ?? existing
            phase = .loaded
            startPhotoResolution(context: context)
            return
        }
        if let restaurant {
            if !force, let saved = Self.savedMenu(for: restaurant, in: context) {
                menu = saved.menuResult
                phase = .loaded
                startPhotoResolution(context: context)
                return
            }
            phase = .loading
            progress = DiscoveryProgress()
            do {
                let found = try await discovery.discover(restaurant: restaurant) { [weak self] step in
                    self?.progress.step = step
                }
                menu = found
                Self.save(found, replacingFor: restaurant, in: context)
                phase = .loaded
                startPhotoResolution(context: context)
            } catch {
                phase = .failed(error.localizedDescription)
            }
        }
    }

    func cancel() {
        photoTask?.cancel()
    }

    // MARK: - Photos

    private func startPhotoResolution(context: ModelContext) {
        guard let current = menu else { return }
        Task { await resolveLogo(context: context) }
        let pending = current.items.filter { !ImageStore.shared.hasImage(for: $0) }
        guard !pending.isEmpty else {
            progress.step = .done
            return
        }
        progress.step = .findingPhotos
        progress.photosTotal = pending.count
        progress.photosDone = 0
        isResolvingPhotos = true

        let defaults = UserDefaults.standard
        let options = DishImageResolver.Options(
            allowWebSearch: defaults.object(forKey: "allowWebPhotos") as? Bool ?? true,
            allowGenerated: defaults.object(forKey: "allowGeneratedImages") as? Bool ?? true
        )

        photoTask?.cancel()
        photoTask = Task { [weak self] in
            await self?.resolver.resolveAll(menu: current, options: options) { [weak self] item in
                guard let self else { return }
                self.menu?.update(item)
                self.progress.photosDone += 1
                if let menu = self.menu { Self.persist(menu, in: context) }
            }
            guard let self, !Task.isCancelled else { return }
            self.isResolvingPhotos = false
            self.progress.step = .done
        }
    }

    // MARK: - Logo

    /// Downloads the restaurant's logo once and caches it for the Discover
    /// row. Older menus without a logo URL get one from their website.
    private func resolveLogo(context: ModelContext) async {
        guard let current = menu, current.logoFile == nil else { return }
        var candidates: [String] = current.logoURL.map { [$0] } ?? []
        if let site = current.restaurantWebsite.flatMap(URL.init(string:)), !MenuDiscoveryService.isThirdPartyListing(site) {
            candidates += await MenuDiscoveryService.harvestHomepage(from: site).logoCandidates
        }
        // Declared icons can 404 (Din Tai Fung's hashed icon routes do), so
        // walk the list until one downloads.
        for urlString in candidates.prefix(8) {
            guard let url = URL(string: urlString),
                  let data = try? await ImageStore.shared.download(url, minSide: 48),
                  let file = try? ImageStore.shared.save(data, fileName: "\(current.id.uuidString)-logo.png") else { continue }
            menu?.logoURL = urlString
            menu?.logoFile = file
            if let menu { Self.persist(menu, in: context) }
            return
        }
    }

    // MARK: - SwiftData

    static func savedMenu(for restaurant: Restaurant, in context: ModelContext) -> SavedMenu? {
        let name = restaurant.name
        let address = restaurant.address
        let descriptor = FetchDescriptor<SavedMenu>(
            predicate: #Predicate { $0.restaurantName == name && $0.restaurantAddress == address },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try? context.fetch(descriptor).first
    }

    private static func save(_ menu: MenuResult, replacingFor restaurant: Restaurant, in context: ModelContext) {
        if let old = savedMenu(for: restaurant, in: context) { context.delete(old) }
        context.insert(SavedMenu(menu: menu))
        try? context.save()
    }

    static func savedMenu(id: UUID, in context: ModelContext) -> SavedMenu? {
        let descriptor = FetchDescriptor<SavedMenu>(predicate: #Predicate { $0.menuID == id })
        return try? context.fetch(descriptor).first
    }

    private static func persist(_ menu: MenuResult, in context: ModelContext) {
        if let saved = savedMenu(id: menu.id, in: context) {
            saved.items = menu.items
            saved.restaurantPhone = menu.restaurantPhone
            saved.logoURL = menu.logoURL
            saved.logoFile = menu.logoFile
        } else {
            context.insert(SavedMenu(menu: menu))
        }
        try? context.save()
    }
}
