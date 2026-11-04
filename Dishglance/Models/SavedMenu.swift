//
//  SavedMenu.swift
//  Dishglance
//
//  SwiftData model: every menu the user builds is saved on the device so it
//  is still there after the app is closed and reopened.
//

import Foundation
import SwiftData

@Model
final class SavedMenu {
    var restaurantName: String
    var restaurantAddress: String
    var createdAt: Date
    /// The dishes, stored as JSON. Keeps the model simple while the
    /// MenuItem shape is still changing between checkpoints.
    var itemsData: Data

    init(restaurantName: String, restaurantAddress: String = "", items: [MenuItem], createdAt: Date = .now) {
        self.restaurantName = restaurantName
        self.restaurantAddress = restaurantAddress
        self.createdAt = createdAt
        self.itemsData = (try? JSONEncoder().encode(items)) ?? Data()
    }

    var items: [MenuItem] {
        (try? JSONDecoder().decode([MenuItem].self, from: itemsData)) ?? []
    }

    var menuResult: MenuResult {
        MenuResult(restaurantName: restaurantName, items: items)
    }
}
