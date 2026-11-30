//
//  FavoriteDish.swift
//  Dishglance
//
//  SwiftData model: dishes the user hearted, across restaurants. This is the
//  app's per-user data for the Favorites tab.
//

import Foundation
import SwiftData

@Model
final class FavoriteDish {
    @Attribute(.unique) var dishID: UUID = UUID()
    var restaurantName: String = ""
    var restaurantAddress: String = ""
    var addedAt: Date = Date.now
    var itemData: Data = Data()

    init(item: MenuItem, restaurantName: String, restaurantAddress: String = "", addedAt: Date = .now) {
        self.dishID = item.id
        self.restaurantName = restaurantName
        self.restaurantAddress = restaurantAddress
        self.addedAt = addedAt
        self.itemData = (try? JSONEncoder().encode(item)) ?? Data()
    }

    var item: MenuItem? {
        try? JSONDecoder().decode(MenuItem.self, from: itemData)
    }
}
