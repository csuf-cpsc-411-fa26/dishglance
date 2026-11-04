//
//  RestaurantSearchService.swift
//  Dishglance
//
//  Restaurant search with Apple Maps (MapKit). This is an Apple framework,
//  not an external web API, so it needs no key.
//

import Foundation
import MapKit

@MainActor
struct RestaurantSearchService {
    func search(_ query: String, region: MKCoordinateRegion = AppConfig.defaultSearchRegion) async throws -> [Restaurant] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return [] }

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = trimmed
        request.region = region
        request.resultTypes = .pointOfInterest
        request.pointOfInterestFilter = MKPointOfInterestFilter(including: [.restaurant, .cafe, .bakery])

        let response = try await MKLocalSearch(request: request).start()
        return response.mapItems.map(Restaurant.init(mapItem:))
    }
}
