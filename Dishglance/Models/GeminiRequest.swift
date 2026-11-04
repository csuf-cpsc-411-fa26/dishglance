//
//  GeminiRequest.swift
//  Dishglance
//
//  Encodable body for the Gemini generateContent request, including the
//  response schema that forces the model to return menu JSON in our shape.
//

import Foundation

struct GeminiRequest: Encodable {
    let contents: [Content]
    let generationConfig: GenerationConfig

    struct Content: Encodable {
        let role: String
        let parts: [Part]
    }

    struct Part: Encodable {
        let text: String
    }

    struct GenerationConfig: Encodable {
        let temperature: Double
        let responseMimeType: String
        let responseSchema: GeminiSchema
    }
}

/// A node in Gemini's response schema (an OpenAPI-style subset).
/// A class so a schema can contain other schemas (objects and arrays).
final class GeminiSchema: Encodable {
    let type: String
    let properties: [String: GeminiSchema]?
    let items: GeminiSchema?
    let required: [String]?
    let enumValues: [String]?
    let nullable: Bool?

    enum CodingKeys: String, CodingKey {
        case type, properties, items, required, nullable
        case enumValues = "enum"
    }

    init(
        type: String,
        properties: [String: GeminiSchema]? = nil,
        items: GeminiSchema? = nil,
        required: [String]? = nil,
        enumValues: [String]? = nil,
        nullable: Bool? = nil
    ) {
        self.type = type
        self.properties = properties
        self.items = items
        self.required = required
        self.enumValues = enumValues
        self.nullable = nullable
    }

    static func string(nullable: Bool? = nil, enumValues: [String]? = nil) -> GeminiSchema {
        GeminiSchema(type: "STRING", enumValues: enumValues, nullable: nullable)
    }

    static func integer() -> GeminiSchema {
        GeminiSchema(type: "INTEGER")
    }

    static func array(of items: GeminiSchema) -> GeminiSchema {
        GeminiSchema(type: "ARRAY", items: items)
    }

    static func object(_ properties: [String: GeminiSchema], required: [String]) -> GeminiSchema {
        GeminiSchema(type: "OBJECT", properties: properties, required: required)
    }
}
