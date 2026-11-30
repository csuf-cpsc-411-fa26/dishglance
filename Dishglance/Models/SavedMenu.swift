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
    var restaurantPhone: String?
    var logoURL: String?
    var logoFile: String?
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
        self.restaurantPhone = menu.restaurantPhone
        self.logoURL = menu.logoURL
        self.logoFile = menu.logoFile
        self.originRaw = menu.origin.rawValue
        self.sourceURLs = menu.sourceURLs
        self.createdAt = createdAt
        self.itemsData = (try? JSONEncoder().encode(menu.items)) ?? Data()
    }

    /// Menus saved before source URLs existed carry no evidence they came
    /// from the web, so they are shown as pasted rather than "Found online".
    var origin: MenuOrigin {
        let stored = MenuOrigin(rawValue: originRaw) ?? .online
        return (stored == .online && sourceURLs.isEmpty) ? .pasted : stored
    }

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
            restaurantPhone: restaurantPhone,
            logoURL: logoURL,
            logoFile: logoFile,
            origin: origin,
            sourceURLs: sourceURLs,
            items: items
        )
    }

    /// Menus saved before `menuID` existed all received the same default
    /// value when the store migrated, so photo updates for one menu landed
    /// on another. Gives every duplicate a fresh id. Safe to run on launch.
    static func repairDuplicateIDs(in context: ModelContext) {
        guard let menus = try? context.fetch(FetchDescriptor<SavedMenu>(sortBy: [SortDescriptor(\.createdAt)])) else { return }
        var seen = Set<UUID>()
        var changed = false
        for menu in menus {
            if !seen.insert(menu.menuID).inserted {
                menu.menuID = UUID()
                changed = true
            }
        }
        if changed { try? context.save() }
    }

    /// First dish photo, for the row thumbnail on Discover.
    var coverItem: MenuItem? {
        items.first(where: \.hasImage)
    }
}
