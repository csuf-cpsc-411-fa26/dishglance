//
//  SavedMenu.swift
//  Dishglance
//
//  SwiftData model: every menu the app builds is saved on the device, so a
//  restaurant opens instantly the second time, even offline.
//

import Foundation
import SwiftData

@Model
final class SavedMenu {
    var menuID: UUID = UUID()
    var restaurantName: String = ""
    var restaurantAddress: String = ""
    var restaurantWebsite: String?
    var originRaw: String = MenuOrigin.online.rawValue
    var sourceURLs: [String] = []
    var createdAt: Date = Date.now
    /// The dishes, stored as JSON. Keeps the model simple while the
    /// MenuItem shape keeps growing (photos were added in Checkpoint 3).
    var itemsData: Data = Data()

    init(menu: MenuResult, createdAt: Date = .now) {
        self.menuID = menu.id
        self.restaurantName = menu.restaurantName
        self.restaurantAddress = menu.restaurantAddress
        self.restaurantWebsite = menu.restaurantWebsite
        self.originRaw = menu.origin.rawValue
        self.sourceURLs = menu.sourceURLs
        self.createdAt = createdAt
        self.itemsData = (try? JSONEncoder().encode(menu.items)) ?? Data()
    }

    var origin: MenuOrigin { MenuOrigin(rawValue: originRaw) ?? .online }

    var items: [MenuItem] {
        get { (try? JSONDecoder().decode([MenuItem].self, from: itemsData)) ?? [] }
        set { itemsData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    var menuResult: MenuResult {
        MenuResult(
            id: menuID,
            restaurantName: restaurantName,
            restaurantAddress: restaurantAddress,
            restaurantWebsite: restaurantWebsite,
            origin: origin,
            sourceURLs: sourceURLs,
            items: items
        )
    }

    /// First dish photo, for the row thumbnail on Discover.
    var coverItem: MenuItem? {
        items.first(where: \.hasImage)
    }
}
