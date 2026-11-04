//
//  GeminiModels.swift
//  Dishglance
//
//  Decodable types for the Gemini generateContent response.
//  Docs: https://ai.google.dev/api/generate-content
//

import Foundation

struct GeminiResponse: Decodable {
    let candidates: [Candidate]?

    struct Candidate: Decodable {
        let content: Content?
        let finishReason: String?
    }

    struct Content: Decodable {
        let parts: [Part]?
    }

    struct Part: Decodable {
        let text: String?
        let thought: Bool?
    }

    /// The model's answer text, skipping any "thought" parts.
    var outputText: String? {
        let parts = candidates?.first?.content?.parts ?? []
        let text = parts
            .filter { $0.thought != true }
            .compactMap(\.text)
            .joined()
        return text.isEmpty ? nil : text
    }
}

/// Error body Google returns for non-200 responses.
struct GeminiErrorResponse: Decodable {
    let error: Detail

    struct Detail: Decodable {
        let code: Int?
        let message: String
        let status: String?
    }
}

/// The JSON shape we ask Gemini to produce.
struct ParsedMenuPayload: Decodable {
    let restaurantName: String?
    let items: [MenuItem]
}
