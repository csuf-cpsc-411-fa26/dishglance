//
//  MenuImportViewModel.swift
//  Dishglance
//
//  State for the Menu Import screen. Sends the menu text to Gemini and saves
//  the resulting menu with SwiftData.
//

import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class MenuImportViewModel {
    let restaurant: Restaurant
    var menuText = ""
    private(set) var state: LoadState<MenuResult> = .idle

    private let gemini = GeminiService()

    init(restaurant: Restaurant) {
        self.restaurant = restaurant
    }

    var canBuild: Bool {
        !menuText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !state.isLoading
    }

    func useSampleMenu() {
        menuText = SampleMenu.text
    }

    /// Calls Gemini, saves the result on the device, and returns it for navigation.
    func buildMenu(context: ModelContext) async -> MenuResult? {
        state = .loading
        do {
            let result = try await gemini.parseMenu(text: menuText, restaurantName: restaurant.name)
            guard !result.items.isEmpty else {
                state = .failed("No dishes were found in that text. Try pasting more of the menu.")
                return nil
            }
            let saved = SavedMenu(
                restaurantName: restaurant.name,
                restaurantAddress: restaurant.address,
                items: result.items
            )
            context.insert(saved)
            try? context.save()
            let menu = MenuResult(restaurantName: restaurant.name, items: result.items)
            state = .loaded(menu)
            return menu
        } catch {
            state = .failed(error.localizedDescription)
            return nil
        }
    }
}
