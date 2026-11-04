//
//  DiscoverViewModel.swift
//  Dishglance
//
//  State for the Discover screen: the search text and Apple Maps results.
//

import Foundation
import Observation

@MainActor
@Observable
final class DiscoverViewModel {
    var query = ""
    private(set) var results: LoadState<[Restaurant]> = .idle

    private let searchService = RestaurantSearchService()

    func search() async {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.count >= 2 else {
            results = .idle
            return
        }
        results = .loading
        do {
            let restaurants = try await searchService.search(text)
            results = .loaded(restaurants)
        } catch {
            results = .failed(error.localizedDescription)
        }
    }
}
