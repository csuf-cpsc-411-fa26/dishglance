//
//  JSONFormatting.swift
//  Dishglance
//
//  Turns raw response bytes into readable, indented JSON for the API Console.
//

import Foundation

enum JSONFormatting {
    static let maxCharacters = 12_000

    static func pretty(_ data: Data) -> String {
        guard !data.isEmpty else { return "" }
        let text: String
        if let object = try? JSONSerialization.jsonObject(with: data),
           let prettyData = try? JSONSerialization.data(
               withJSONObject: object,
               options: [.prettyPrinted, .withoutEscapingSlashes]
           ),
           let prettyText = String(data: prettyData, encoding: .utf8) {
            text = prettyText
        } else {
            text = String(data: data, encoding: .utf8) ?? "<\(data.count) bytes>"
        }
        if text.count > maxCharacters {
            return String(text.prefix(maxCharacters)) + "\n… (truncated)"
        }
        return text
    }
}
