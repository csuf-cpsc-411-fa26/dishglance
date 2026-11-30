//
//  GeminiService.swift
//  Dishglance
//
//  POST requests to the Gemini generateContent endpoint. Three jobs:
//  read web pages with the url_context tool, turn menu text into JSON with
//  a response schema, and generate a dish image with the image model.
//

import Foundation

@MainActor
struct GeminiService {
    var client = APIClient()

    // MARK: - Reading web pages

    /// Asks Gemini to read `urls` (url_context tool) and answer `prompt`.
    /// JSON mode cannot be combined with tools, so the prompt asks for JSON
    /// text and the caller decodes `outputJSONData`.
    func readPages(service: String, prompt: String, urls: [String]) async throws -> GeminiResponse {
        let fullPrompt = prompt + "\n\nPages to read:\n" + urls.map { "- \($0)" }.joined(separator: "\n")
        let request = GeminiRequest(
            contents: [.init(parts: [.init(text: fullPrompt)])],
            tools: [.init()],
            generationConfig: .init(temperature: 0.1)
        )
        return try await send(service: service, model: AppConfig.geminiModel, request: request)
    }

    // MARK: - Menu text to JSON

    /// Turns pasted or scanned menu text into dishes using a response schema.
    func parseMenu(text: String, restaurantName: String) async throws -> MenuResult {
        let prompt = """
        You turn raw restaurant menu text into structured data for a food app.
        Restaurant: \(restaurantName)

        Rules:
        - Return every dish or drink on the menu as one item. Skip headings, hours and promotions.
        - "name" is the dish name in Title Case as a printed menu would show it ("2 Pancakes", not "2 PAN CAKES").
        - "section" is the menu heading the item appears under (for example "Starters", "Mains", "Drinks").
        - "description" is one short sentence describing the dish for a hungry customer. Use the menu's own words when it has them.
        - "price" is the price exactly as printed (for example "$14"), or null if none is shown.
        - "ingredients" lists the main ingredients, at most 6.
        - "allergens" may only use these values: \(Allergen.allCases.map(\.rawValue).joined(separator: ", ")).
        - "calorieLow" and "calorieHigh" estimate the calories in one serving as a range, from the ingredients, portion and cooking style (a plain coffee is 0 to 10, a double cheeseburger 700 to 950). Always give an estimate.
        - Scanned text can contain OCR mistakes; fix obvious ones.
        - Scanned menu boards are read row by row, so one line can hold several dish and price pairs from side-by-side columns. A price belongs to the dish directly to its left on the same line. Prices on letter boards may be missing the decimal point ("725" means 7.25).
        - List each dish once, even if it appears in more than one photo.

        Menu text:
        \(text)
        """

        let request = GeminiRequest(
            contents: [.init(parts: [.init(text: prompt)])],
            generationConfig: .init(
                temperature: 0.2,
                responseMimeType: "application/json",
                responseSchema: Self.menuSchema
            )
        )
        let response = try await send(service: "Gemini · menu parse", model: AppConfig.geminiModel, request: request)
        guard let data = response.outputJSONData else { throw APIError.emptyResponse }
        let payload: ParsedMenuPayload
        do {
            payload = try JSONDecoder().decode(ParsedMenuPayload.self, from: data)
        } catch {
            throw APIError.decoding(error.localizedDescription)
        }
        let name = payload.restaurantName.flatMap { $0.isEmpty ? nil : $0 } ?? restaurantName
        return MenuResult(restaurantName: name, origin: .pasted, items: payload.items)
    }

    static let menuSchema: GeminiSchema = {
        let itemSchema = GeminiSchema.object(
            [
                "name": .string(),
                "section": .string(),
                "description": .string(),
                "price": .string(nullable: true),
                "ingredients": .array(of: .string()),
                "allergens": .array(of: .string(enumValues: Allergen.allCases.map(\.rawValue))),
                "calorieLow": .integer(),
                "calorieHigh": .integer()
            ],
            required: ["name", "section", "description", "calorieLow", "calorieHigh"]
        )
        return GeminiSchema.object(
            [
                "restaurantName": .string(nullable: true),
                "items": .array(of: itemSchema)
            ],
            required: ["items"]
        )
    }()

    // MARK: - Image generation

    /// Generates one dish photo. Throws (usually HTTP 429) when the Google AI
    /// project has no image quota, so callers treat it as optional.
    func generateImage(prompt: String) async throws -> Data {
        let request = GeminiRequest(
            contents: [.init(parts: [.init(text: prompt)])],
            generationConfig: .init(responseModalities: ["IMAGE"])
        )
        let response = try await send(service: "Gemini · dish image", model: AppConfig.geminiImageModel, request: request)
        guard let data = response.imageData else { throw APIError.emptyResponse }
        return data
    }

    // MARK: - Shared

    private func send(service: String, model: String, request body: GeminiRequest) async throws -> GeminiResponse {
        let key = Secrets.geminiAPIKey
        guard !key.isEmpty, !key.hasPrefix("PASTE_") else { throw APIError.missingKey("Gemini") }
        guard let url = URL(string: "\(AppConfig.geminiBaseURL)/models/\(model):generateContent") else {
            throw APIError.network("Invalid Gemini URL")
        }
        let request = APIRequest(
            service: service,
            method: .post,
            url: url,
            headers: ["Content-Type": "application/json", "x-goog-api-key": key],
            body: try JSONEncoder().encode(body),
            secretHeaders: ["x-goog-api-key"]
        )
        return try await client.send(request, decoding: GeminiResponse.self)
    }
}
