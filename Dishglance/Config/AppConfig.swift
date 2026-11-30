//
//  AppConfig.swift
//  Dishglance
//
//  Non-secret configuration. API keys live in Secrets.swift, which is
//  listed in .gitignore and never committed.
//

import Foundation
import MapKit

enum AppConfig {
    /// Gemini model used to read menu pages and turn them into JSON.
    /// Fast, low-cost model recommended for new projects (Nov 2026).
    static let geminiModel = "gemini-3.5-flash-lite"

    /// Gemini image model used when no real photo of a dish can be found.
    /// Needs billing enabled on the Google AI project.
    static let geminiImageModel = "gemini-3.1-flash-lite-image"

    static let geminiBaseURL = "https://generativelanguage.googleapis.com/v1beta"
    static let usdaBaseURL = "https://api.nal.usda.gov/fdc/v1"
    static let googleSearchURL = "https://www.googleapis.com/customsearch/v1"

    /// How many menu pages Gemini reads in one request.
    static let maxMenuPagesPerRequest = 8

    /// How many dish photos are resolved at the same time.
    static let photoConcurrency = 4

    /// Default map region for restaurant search (Orange County, CA).
    static var defaultSearchRegion: MKCoordinateRegion {
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 33.7175, longitude: -117.8311),
            span: MKCoordinateSpan(latitudeDelta: 0.6, longitudeDelta: 0.6)
        )
    }

    static var hasGoogleSearch: Bool {
        !Secrets.googleSearchAPIKey.isEmpty && !Secrets.googleSearchEngineID.isEmpty
    }
}
