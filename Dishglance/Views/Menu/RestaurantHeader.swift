//
//  RestaurantHeader.swift
//  Dishglance
//
//  The top of a menu: the restaurant's logo and address with the three
//  things a diner does next (directions, call, website), like the header
//  of a place in Maps. Hours are not shown because MapKit does not
//  provide them.
//

import SwiftUI

struct RestaurantHeader: View {
    let menu: MenuResult
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // The name is already the navigation title, so the row carries only
            // what the title does not: the logo and the address.
            if !menu.restaurantAddress.isEmpty {
                HStack(spacing: 12) {
                    RestaurantAvatar(name: menu.restaurantName, logoFile: menu.logoFile, logoURL: menu.logoURL, size: 44)
                    Text(menu.restaurantAddress)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
            }
            if directionsURL != nil || phoneURL != nil || websiteURL != nil {
                // Three buttons share a row at normal sizes; at accessibility
                // text sizes they stack so no label is cut off.
                let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
                layout {
                    if let directionsURL {
                        action("Directions", systemImage: "arrow.triangle.turn.up.right.diamond.fill", url: directionsURL, prominent: true)
                    }
                    if let phoneURL {
                        action("Call", systemImage: "phone.fill", url: phoneURL)
                    }
                    if let websiteURL {
                        action("Website", systemImage: "safari.fill", url: websiteURL)
                    }
                }
            }
        }
        .padding(.horizontal)
    }

    private func action(_ title: String, systemImage: String, url: URL, prominent: Bool = false) -> some View {
        Link(destination: url) {
            Label(title, systemImage: systemImage)
                .font(.footnote.weight(.medium))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, minHeight: 36)
        }
        .buttonStyle(.bordered)
        .tint(prominent ? .accentColor : .secondary)
    }

    private var directionsURL: URL? {
        guard !menu.restaurantAddress.isEmpty else { return nil }
        var components = URLComponents(string: "https://maps.apple.com/")
        components?.queryItems = [URLQueryItem(name: "daddr", value: "\(menu.restaurantName), \(menu.restaurantAddress)")]
        return components?.url
    }

    private var phoneURL: URL? {
        guard let phone = menu.restaurantPhone else { return nil }
        let digits = phone.filter { $0.isNumber || $0 == "+" }
        guard digits.count >= 7 else { return nil }
        return URL(string: "tel:\(digits)")
    }

    /// The restaurant's own site; a Facebook or Yelp listing is not one.
    private var websiteURL: URL? {
        guard let url = menu.restaurantWebsite.flatMap(URL.init(string:)),
              !MenuDiscoveryService.isThirdPartyListing(url) else { return nil }
        return url
    }
}
