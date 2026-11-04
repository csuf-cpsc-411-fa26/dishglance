//
//  Restaurant.swift
//  Dishglance
//
//  A restaurant found through Apple Maps search.
//

import Foundation
import MapKit

struct Restaurant: Identifiable, Hashable {
    let id: UUID
    let name: String
    let address: String
    let phone: String?
    let website: URL?
    let latitude: Double
    let longitude: Double

    init(
        id: UUID = UUID(),
        name: String,
        address: String,
        phone: String? = nil,
        website: URL? = nil,
        latitude: Double,
        longitude: Double
    ) {
        self.id = id
        self.name = name
        self.address = address
        self.phone = phone
        self.website = website
        self.latitude = latitude
        self.longitude = longitude
    }

    /// Builds a Restaurant from an Apple Maps search result.
    init(mapItem: MKMapItem) {
        let placemark = mapItem.placemark
        self.init(
            name: mapItem.name ?? "Unnamed restaurant",
            address: placemark.title ?? "",
            phone: mapItem.phoneNumber,
            website: mapItem.url,
            latitude: placemark.coordinate.latitude,
            longitude: placemark.coordinate.longitude
        )
    }
}
