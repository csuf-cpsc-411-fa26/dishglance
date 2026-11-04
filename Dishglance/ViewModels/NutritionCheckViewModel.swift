//
//  NutritionCheckViewModel.swift
//  Dishglance
//
//  Looks up a dish in USDA FoodData Central so the user can compare the AI
//  estimate with verified nutrition data.
//

import Foundation
import Observation

@MainActor
@Observable
final class NutritionCheckViewModel {
    private(set) var state: LoadState<[USDAFood]> = .idle
    private let usda = USDAService()

    func lookUp(_ dishName: String) async {
        state = .loading
        do {
            let foods = try await usda.searchFoods(dishName, pageSize: 3)
            state = .loaded(foods)
        } catch {
            state = .failed(error.localizedDescription)
        }
    }
}
