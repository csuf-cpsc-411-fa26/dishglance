//
//  DishPhotoView.swift
//  Dishglance
//
//  The picture for one dish: the cached photo when there is one, a remote
//  image while it downloads, or a quiet placeholder with a progress hint
//  while the photo pipeline is still working on it.
//

import SwiftUI
import UIKit

struct DishPhotoView: View {
    let item: MenuItem
    var isResolving = false

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                if let image = ImageStore.shared.image(for: item) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .transition(.opacity.combined(with: .scale(scale: 1.04)))
                } else if let urlString = item.imageURL, let url = URL(string: urlString) {
                    AsyncImage(url: url) { phase in
                        if let image = phase.image {
                            image.resizable().scaledToFill()
                        } else {
                            placeholder
                        }
                    }
                } else {
                    placeholder
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
            // Photos fade in as the pipeline finds them, so the grid fills
            // visibly instead of popping.
            .animation(.easeOut(duration: 0.45), value: item.localImageFile)
        }
    }

    private var placeholder: some View {
        ZStack {
            DishImagePlaceholder(section: item.section)
            if isResolving {
                VStack(spacing: 6) {
                    ProgressView()
                    Text("Finding photo")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .padding(8)
                .background(.thinMaterial, in: .rect(cornerRadius: 8))
            }
        }
    }
}

/// Soft tile with an icon picked from the menu section, used when a dish
/// has no photo yet.
struct DishImagePlaceholder: View {
    let section: String

    private var symbol: String {
        let name = section.lowercased()
        if name.contains("drink") || name.contains("beverage") || name.contains("coffee") || name.contains("tea") { return "cup.and.saucer.fill" }
        if name.contains("dessert") || name.contains("sweet") { return "birthday.cake.fill" }
        if name.contains("salad") { return "leaf.fill" }
        if name.contains("start") || name.contains("appet") || name.contains("small") { return "takeoutbag.and.cup.and.straw.fill" }
        return "fork.knife"
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.accentColor.opacity(0.28), Color.accentColor.opacity(0.10)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: symbol)
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(Color.accentColor.opacity(0.8))
        }
    }
}
