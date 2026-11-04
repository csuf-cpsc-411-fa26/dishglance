//
//  MenuItem.swift
//  Dishglance
//
//  One dish on a menu. Gemini returns these as JSON; the app also saves
//  them with SwiftData (encoded as JSON inside SavedMenu).
//

import Foundation

struct MenuItem: Identifiable, Hashable, Codable {
    var id: UUID
    var name: String
    var itemDescription: String
    var section: String
    var price: String?            // Optional: many menus omit prices
    var calorieLow: Int
    var calorieHigh: Int
    var proteinGrams: Int?
    var carbsGrams: Int?
    var fatGrams: Int?
    var ingredients: [String]
    var allergenNames: [String]   // raw values from the API

    /// Calorie estimate as a (low, high) tuple, e.g. (650, 820).
    var calorieRange: (low: Int, high: Int) {
        (calorieLow, calorieHigh)
    }

    /// Display text such as "650–820 cal" or "450 cal".
    var calorieText: String {
        let range = calorieRange
        if range.low == range.high { return "\(range.low) cal" }
        return "\(range.low)–\(range.high) cal"
    }

    /// Allergens the app recognizes. Unknown strings from the API are dropped.
    var allergens: Set<Allergen> {
        Set(allergenNames.compactMap { Allergen(rawValue: $0.lowercased()) })
    }

    init(
        id: UUID = UUID(),
        name: String,
        itemDescription: String,
        section: String,
        price: String? = nil,
        calorieLow: Int,
        calorieHigh: Int,
        proteinGrams: Int? = nil,
        carbsGrams: Int? = nil,
        fatGrams: Int? = nil,
        ingredients: [String] = [],
        allergenNames: [String] = []
    ) {
        self.id = id
        self.name = name
        self.itemDescription = itemDescription
        self.section = section
        self.price = price
        self.calorieLow = calorieLow
        self.calorieHigh = calorieHigh
        self.proteinGrams = proteinGrams
        self.carbsGrams = carbsGrams
        self.fatGrams = fatGrams
        self.ingredients = ingredients
        self.allergenNames = allergenNames
    }

    // MARK: - Codable
    // Custom decoding so a missing field from the AI never breaks the whole menu,
    // and so items decoded from Gemini (which have no id) get a fresh UUID.

    enum CodingKeys: String, CodingKey {
        case id, name, section, price, calorieLow, calorieHigh
        case proteinGrams, carbsGrams, fatGrams, ingredients
        case itemDescription = "description"
        case allergenNames = "allergens"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try c.decode(String.self, forKey: .name)
        itemDescription = try c.decodeIfPresent(String.self, forKey: .itemDescription) ?? ""
        section = try c.decodeIfPresent(String.self, forKey: .section) ?? "Menu"
        price = try c.decodeIfPresent(String.self, forKey: .price)
        let low = try c.decodeIfPresent(Int.self, forKey: .calorieLow) ?? 0
        let high = try c.decodeIfPresent(Int.self, forKey: .calorieHigh) ?? low
        calorieLow = min(low, high)
        calorieHigh = max(low, high)
        proteinGrams = try c.decodeIfPresent(Int.self, forKey: .proteinGrams)
        carbsGrams = try c.decodeIfPresent(Int.self, forKey: .carbsGrams)
        fatGrams = try c.decodeIfPresent(Int.self, forKey: .fatGrams)
        ingredients = try c.decodeIfPresent([String].self, forKey: .ingredients) ?? []
        allergenNames = try c.decodeIfPresent([String].self, forKey: .allergenNames) ?? []
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(name, forKey: .name)
        try c.encode(itemDescription, forKey: .itemDescription)
        try c.encode(section, forKey: .section)
        try c.encodeIfPresent(price, forKey: .price)
        try c.encode(calorieLow, forKey: .calorieLow)
        try c.encode(calorieHigh, forKey: .calorieHigh)
        try c.encodeIfPresent(proteinGrams, forKey: .proteinGrams)
        try c.encodeIfPresent(carbsGrams, forKey: .carbsGrams)
        try c.encodeIfPresent(fatGrams, forKey: .fatGrams)
        try c.encode(ingredients, forKey: .ingredients)
        try c.encode(allergenNames, forKey: .allergenNames)
    }
}
