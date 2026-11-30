//
//  RestaurantAvatar.swift
//  Dishglance
//
//  The square thumbnail for a restaurant: its logo when the site has one,
//  otherwise a Contacts-style monogram with a color derived from the name.
//

import SwiftUI
import UIKit

struct RestaurantAvatar: View {
    let name: String
    var logoFile: String? = nil
    var logoURL: String? = nil
    var size: CGFloat = 56

    var body: some View {
        Group {
            if let image = ImageStore.shared.image(fileName: logoFile) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else if let urlString = logoURL, let url = URL(string: urlString) {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else {
                        monogram
                    }
                }
            } else {
                monogram
            }
        }
        .frame(width: size, height: size)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: size * 0.22))
        .accessibilityHidden(true)
    }

    private var monogram: some View {
        ZStack {
            Rectangle().fill(Self.color(for: name).gradient)
            Text(Self.initials(for: name))
                .font(.system(size: size * 0.4, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
        }
    }

    /// Up to two initials, like Contacts: "Din Tai Fung" gives "DT", "Darya" gives "D".
    static func initials(for name: String) -> String {
        // Drop apostrophes first so "Javier's" gives "J", not "JS".
        let words = name
            .replacingOccurrences(of: "'", with: "")
            .replacingOccurrences(of: "\u{2019}", with: "")
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty && $0.lowercased() != "the" }
        let letters = words.prefix(2).compactMap { $0.first.map(String.init) }
        return letters.joined().uppercased()
    }

    /// A stable color per name, so the same restaurant always gets the same tile.
    static func color(for name: String) -> Color {
        let palette: [Color] = [.blue, .indigo, .teal, .orange, .pink, .purple, .green, .red, .mint, .brown]
        let hash = name.lowercased().unicodeScalars.reduce(5381) { ($0 << 5) &+ $0 &+ Int($1.value) }
        return palette[abs(hash) % palette.count]
    }
}

#Preview {
    HStack {
        RestaurantAvatar(name: "Din Tai Fung")
        RestaurantAvatar(name: "Darya")
        RestaurantAvatar(name: "The Cheesecake Factory")
    }
    .padding()
}
