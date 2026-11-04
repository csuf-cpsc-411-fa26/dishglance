//
//  GeminiService.swift
//  Dishglance
//
//  POST request to the Gemini generateContent endpoint. Sends raw menu text
//  and asks for structured JSON back (dish name, section, price, calorie
//  range, macros, ingredients, allergens) using a response schema.
//

import Foundation

@MainActor
struct GeminiService {
    var client = APIClient()

    func parseMenu(text: String, restaurantName: String) async throws -> MenuResult {
        let key = Secrets.geminiAPIKey
        guard !key.isEmpty, !key.hasPrefix("PASTE_") else {
            throw APIError.missingKey("Gemini")
        }
        guard let url = URL(string: "\(AppConfig.geminiBaseURL)/models/\(AppConfig.geminiModel):generateContent") else {
            throw APIError.network("Invalid Gemini URL")
        }

        let body = try JSONEncoder().encode(makeRequest(menuText: text, restaurantName: restaurantName))

        let request = APIRequest(
            service: "Gemini · menu parse",
            method: .post,
            url: url,
            headers: [
                "Content-Type": "application/json",
                "x-goog-api-key": key
            ],
            body: body,
            secretHeaders: ["x-goog-api-key"]
        )

        let response = try await client.send(request, decoding: GeminiResponse.self)
        guard let json = response.outputText, let jsonData = json.data(using: .utf8) else {
            throw APIError.emptyResponse
        }

        let payload: ParsedMenuPayload
        do {
            payload = try JSONDecoder().decode(ParsedMenuPayload.self, from: jsonData)
        } catch {
            throw APIError.decoding(error.localizedDescription)
        }

        let name: String
        if let returnedName = payload.restaurantName, !returnedName.isEmpty {
            name = returnedName
        } else {
            name = restaurantName
        }
        return MenuResult(restaurantName: name, items: payload.items)
    }

    // MARK: - Request

    private func makeRequest(menuText: String, restaurantName: String) -> GeminiRequest {
        let allergenValues = Allergen.allCases.map(\.rawValue)

        let prompt = """
        You turn raw restaurant menu text into structured data for a food app.
        Restaurant: \(restaurantName)

        Rules:
        - Return every dish or drink on the menu as one item. Skip headings, hours and promotions.
        - "section" is the menu heading the item appears under (for example "Starters", "Mains", "Drinks").
        - "description" is one short sentence describing the dish for a hungry customer.
        - "price" is the price exactly as printed (for example "$14"), or null if none is shown.
        - Estimate calories for the full portion a restaurant typically serves, as a realistic range:
          calorieLow and calorieHigh are whole numbers no more than 40 percent apart.
        - Estimate protein, carbs and fat in grams for the same portion.
        - "ingredients" lists the main ingredients, at most 8.
        - "allergens" may only use these values: \(allergenValues.joined(separator: ", ")).

        Menu text:
        \(menuText)
        """

        let itemSchema = GeminiSchema.object(
            [
                "name": .string(),
                "section": .string(),
                "description": .string(),
                "price": .string(nullable: true),
                "calorieLow": .integer(),
                "calorieHigh": .integer(),
                "proteinGrams": .integer(),
                "carbsGrams": .integer(),
                "fatGrams": .integer(),
                "ingredients": .array(of: .string()),
                "allergens": .array(of: .string(enumValues: allergenValues))
            ],
            required: ["name", "section", "description", "calorieLow", "calorieHigh",
                       "proteinGrams", "carbsGrams", "fatGrams", "ingredients", "allergens"]
        )

        let responseSchema = GeminiSchema.object(
            [
                "restaurantName": .string(nullable: true),
                "items": .array(of: itemSchema)
            ],
            required: ["items"]
        )

        return GeminiRequest(
            contents: [.init(role: "user", parts: [.init(text: prompt)])],
            generationConfig: .init(
                temperature: 0.2,
                responseMimeType: "application/json",
                responseSchema: responseSchema
            )
        )
    }
}
