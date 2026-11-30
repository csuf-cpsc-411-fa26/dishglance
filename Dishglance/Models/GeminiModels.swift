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
        let urlContextMetadata: URLContextMetadata?
    }

    struct Content: Decodable {
        let parts: [Part]?
    }

    struct Part: Decodable {
        let text: String?
        let thought: Bool?
        let inlineData: InlineData?
    }

    struct InlineData: Decodable {
        let mimeType: String
        let data: String   // base64
    }

    struct URLContextMetadata: Decodable {
        let urlMetadata: [URLMetadata]?
    }

    struct URLMetadata: Decodable {
        let retrievedUrl: String?
        let urlRetrievalStatus: String?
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

    /// First image returned by an image model, decoded from base64.
    var imageData: Data? {
        let parts = candidates?.first?.content?.parts ?? []
        guard let inline = parts.compactMap(\.inlineData).first else { return nil }
        return Data(base64Encoded: inline.data)
    }

    /// Pages the url_context tool managed to read.
    var retrievedURLs: [String] {
        (candidates?.first?.urlContextMetadata?.urlMetadata ?? [])
            .filter { $0.urlRetrievalStatus == "URL_RETRIEVAL_STATUS_SUCCESS" }
            .compactMap(\.retrievedUrl)
    }

    /// JSON object or array inside the answer, with any ``` fences removed.
    var outputJSONData: Data? {
        guard var text = outputText else { return nil }
        text = text.replacingOccurrences(of: "```json", with: "```")
        if let open = text.range(of: "```") {
            text = String(text[open.upperBound...])
            if let close = text.range(of: "```") { text = String(text[..<close.lowerBound]) }
        }
        guard let start = text.firstIndex(where: { $0 == "{" || $0 == "[" }),
              let end = text.lastIndex(where: { $0 == "}" || $0 == "]" }), start <= end else { return nil }
        return String(text[start...end]).data(using: .utf8)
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

/// The JSON shape Gemini produces for a menu, from pasted text or from web pages.
struct ParsedMenuPayload: Decodable {
    let restaurantName: String?
    let menuLinks: [String]?
    let items: [MenuItem]
}
