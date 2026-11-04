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
    /// Gemini model used to turn menu text into structured JSON.
    /// Fast, low-cost model recommended for new projects (Nov 2026).
    static let geminiModel = "gemini-3.5-flash-lite"

    static let geminiBaseURL = "https://generativelanguage.googleapis.com/v1beta"
    static let usdaBaseURL = "https://api.nal.usda.gov/fdc/v1"

    /// Default map region for restaurant search (Orange County, CA).
    static var defaultSearchRegion: MKCoordinateRegion {
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 33.7175, longitude: -117.8311),
            span: MKCoordinateSpan(latitudeDelta: 0.6, longitudeDelta: 0.6)
        )
    }
}
