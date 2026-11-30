//
//  USDAModels.swift
//  Dishglance
//
//  Decodable types for the USDA FoodData Central "foods/search" endpoint.
//  Docs: https://fdc.nal.usda.gov/api-guide
//

import Foundation

struct USDASearchResponse: Decodable {
    let totalHits: Int?
    let foods: [USDAFood]
}

struct USDAFood: Decodable, Identifiable, Hashable {
    let fdcId: Int
    let description: String
    let dataType: String?
    let brandOwner: String?
    let foodNutrients: [USDANutrient]?

    var id: Int { fdcId }

    // USDA nutrient numbers: 208 = Energy (kcal), 203 = Protein,
    // 205 = Carbohydrate, 204 = Total fat.
    var calories: Double? { nutrient(number: "208", unit: "KCAL") }
    var protein: Double? { nutrient(number: "203") }
    var carbs: Double? { nutrient(number: "205") }
    var fat: Double? { nutrient(number: "204") }

    /// One line such as "280 kcal · 12 g protein · 30 g carbs · 13 g fat".
    var summaryLine: String {
        var parts: [String] = []
        if let calories { parts.append("\(Int(calories.rounded())) kcal") }
        if let protein { parts.append("\(Int(protein.rounded())) g protein") }
        if let carbs { parts.append("\(Int(carbs.rounded())) g carbs") }
        if let fat { parts.append("\(Int(fat.rounded())) g fat") }
        return parts.isEmpty ? "No nutrient data" : parts.joined(separator: " · ")
    }

    private func nutrient(number: String, unit: String? = nil) -> Double? {
        foodNutrients?.first { nutrient in
            guard nutrient.nutrientNumber == number else { return false }
            guard let unit else { return true }
            return nutrient.unitName?.uppercased() == unit
        }?.value
    }
}

struct USDANutrient: Decodable, Hashable {
    let nutrientName: String?
    let nutrientNumber: String?
    let unitName: String?
    let value: Double?

    enum CodingKeys: String, CodingKey {
        case nutrientName, nutrientNumber, unitName, value
    }

    // Some USDA records send nutrientNumber as a number instead of a string,
    // so accept either instead of failing the whole response.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        nutrientName = try? c.decodeIfPresent(String.self, forKey: .nutrientName)
        unitName = try? c.decodeIfPresent(String.self, forKey: .unitName)
        value = try? c.decodeIfPresent(Double.self, forKey: .value)
        if let text = try? c.decodeIfPresent(String.self, forKey: .nutrientNumber) {
            nutrientNumber = text
        } else if let number = try? c.decodeIfPresent(Double.self, forKey: .nutrientNumber) {
            nutrientNumber = String(Int(number))
        } else {
            nutrientNumber = nil
        }
    }
}
