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

    var restaurant: Restaurant? {
        if case .restaurant(let r) = source { return r }
        return nil
    }

    /// Loads the menu. A saved copy wins unless `force` asks for a fresh read.
    func load(context: ModelContext, force: Bool = false) async {
        guard phase != .loading else { return }
        switch source {
        case .menu(let existing):
            menu = existing
            phase = .loaded
            startPhotoResolution(context: context)

        case .restaurant(let restaurant):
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

    private static func persist(_ menu: MenuResult, in context: ModelContext) {
        let id = menu.id
        let descriptor = FetchDescriptor<SavedMenu>(predicate: #Predicate { $0.menuID == id })
        if let saved = try? context.fetch(descriptor).first {
            saved.items = menu.items
        } else {
            context.insert(SavedMenu(menu: menu))
        }
        try? context.save()
    }
}
