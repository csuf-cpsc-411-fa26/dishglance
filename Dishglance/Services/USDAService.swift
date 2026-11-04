//
//  USDAService.swift
//  Dishglance
//
//  GET request to USDA FoodData Central. Looks up verified nutrition data
//  (per 100 g) to sanity-check the AI's calorie estimates.
//

import Foundation

@MainActor
struct USDAService {
    var client = APIClient()

    func searchFoods(_ query: String, pageSize: Int = 5) async throws -> [USDAFood] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        guard !Secrets.usdaAPIKey.isEmpty else { throw APIError.missingKey("USDA") }

        var components = URLComponents(string: "\(AppConfig.usdaBaseURL)/foods/search")
        components?.queryItems = [
            URLQueryItem(name: "query", value: trimmed),
            URLQueryItem(name: "pageSize", value: String(pageSize)),
            // Each data type is its own query item (a comma-separated list is
            // rejected). "Survey (FNDDS)" is deliberately left out: USDA's
            // nginx layer returns an intermittent HTML 400 for that value
            // (verified Nov 2026), while Foundation and SR Legacy never fail.
            URLQueryItem(name: "dataType", value: "Foundation"),
            URLQueryItem(name: "dataType", value: "SR Legacy"),
            URLQueryItem(name: "api_key", value: Secrets.usdaAPIKey)
        ]
        guard let url = components?.url else { throw APIError.network("Invalid USDA URL") }

        let request = APIRequest(
            service: "USDA · food search",
            method: .get,
            url: url,
            headers: ["Accept": "application/json"],
            secretQueryItems: ["api_key"]
        )

        let response = try await client.send(request, decoding: USDASearchResponse.self)
        return response.foods
    }
}
