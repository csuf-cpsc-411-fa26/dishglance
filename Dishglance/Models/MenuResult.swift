//
//  MenuResult.swift
//  Dishglance
//
//  A parsed menu ready to display: the restaurant name plus its dishes.
//  Used as a navigation value, so it is Hashable.
//

import Foundation

struct MenuResult: Identifiable, Hashable {
    let id: UUID
    let restaurantName: String
    let items: [MenuItem]

    init(id: UUID = UUID(), restaurantName: String, items: [MenuItem]) {
        self.id = id
        self.restaurantName = restaurantName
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
}
