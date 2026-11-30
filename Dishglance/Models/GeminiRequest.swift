//
//  GeminiRequest.swift
//  Dishglance
//
//  Encodable body for the Gemini generateContent request: the prompt, the
//  optional url_context tool (lets the model read web pages), and the
//  generation config (JSON schema for structured output, or IMAGE output).
//

import Foundation

struct GeminiRequest: Encodable {
    var contents: [Content]
    var tools: [Tool]? = nil
    var generationConfig: GenerationConfig? = nil

    struct Content: Encodable {
        var role: String = "user"
        var parts: [Part]
    }

    struct Part: Encodable {
        var text: String
    }

    /// Only `url_context` is used. Google Search grounding needs a paid tier.
    struct Tool: Encodable {
        var urlContext: Empty? = Empty()

        enum CodingKeys: String, CodingKey {
            case urlContext = "url_context"
        }
    }

    struct Empty: Encodable {}

    struct GenerationConfig: Encodable {
        var temperature: Double? = nil
        var responseMimeType: String? = nil
        var responseSchema: GeminiSchema? = nil
        /// ["IMAGE"] asks an image model for a picture instead of text.
        var responseModalities: [String]? = nil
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
