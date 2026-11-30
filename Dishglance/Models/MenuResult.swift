//
//  MenuResult.swift
//  Dishglance
//
//  A menu ready to display: the restaurant plus its dishes, and where the
//  menu came from. Used as a navigation value, so it is Hashable.
//

import Foundation

/// How the menu got into the app.
enum MenuOrigin: String, Codable, Hashable {
    case online   // found on the restaurant's website or ordering portal
    case scan     // photographed or scanned from a printed menu
    case pasted   // pasted as text

    var label: String {
        switch self {
        case .online: return "Found online"
        case .scan: return "Scanned from the menu"
        case .pasted: return "Pasted text"
        }
    }
}

struct MenuResult: Identifiable, Hashable {
    let id: UUID
    var restaurantName: String
    var restaurantAddress: String
    var restaurantWebsite: String?
    var restaurantPhone: String?
    /// The restaurant's logo (apple-touch-icon or og:image from its site).
    var logoURL: String?
    var logoFile: String?
    var origin: MenuOrigin
    /// Pages the menu was read from (empty for scans and pasted text).
    var sourceURLs: [String]
    var items: [MenuItem]

    init(
        id: UUID = UUID(),
        restaurantName: String,
        restaurantAddress: String = "",
        restaurantWebsite: String? = nil,
        restaurantPhone: String? = nil,
        logoURL: String? = nil,
        logoFile: String? = nil,
        origin: MenuOrigin = .online,
        sourceURLs: [String] = [],
        items: [MenuItem]
    ) {
        self.id = id
        self.restaurantName = restaurantName
        self.restaurantAddress = restaurantAddress
        self.restaurantWebsite = restaurantWebsite
        self.restaurantPhone = restaurantPhone
        self.logoURL = logoURL
        self.logoFile = logoFile
        self.origin = origin
        self.sourceURLs = sourceURLs
        self.items = items
    }

    /// Section names in the order they first appear on the menu.
    var sectionNames: [String] {
        var seen = Set<String>()
        return items.map(\.section).filter { seen.insert($0).inserted }
    }

    /// Dishes grouped by menu section.
    var itemsBySection: [String: [MenuItem]] {
        Dictionary(grouping: items, by: \.section)
    }

    var itemsWithPhotos: Int {
        items.filter(\.hasImage).count
    }

    /// Replaces one dish (used while photos are being resolved).
    mutating func update(_ item: MenuItem) {
        if let index = items.firstIndex(where: { $0.id == item.id }) {
            items[index] = item
        }
    }
}
