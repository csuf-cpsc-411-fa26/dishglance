//
//  Allergen.swift
//  Dishglance
//
//  The major allergens the app tracks. Raw values match what we ask Gemini
//  to return, so they double as the allowed values in the JSON schema.
//

import Foundation

enum Allergen: String, CaseIterable, Codable, Hashable {
    case gluten
    case dairy
    case egg
    case peanut
    case treeNut = "tree nut"
    case soy
    case fish
    case shellfish
    case sesame

    var label: String {
        switch self {
        case .treeNut: return "Tree nut"
        default: return rawValue.capitalized
        }
    }
}
