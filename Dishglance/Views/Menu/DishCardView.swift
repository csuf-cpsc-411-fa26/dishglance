//
//  DishCardView.swift
//  Dishglance
//
//  A card for one dish in the menu grid: photo first, then name and price.
//

import SwiftUI

struct DishCardView: View {
    let item: MenuItem
    var isResolving = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            DishPhotoView(item: item, isResolving: isResolving)
                .frame(height: 140)
                .overlay(alignment: .bottomTrailing) {
                    if item.imageSource == .generated {
                        Text("AI")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(.thinMaterial, in: Capsule())
                            .padding(6)
                            .accessibilityLabel("AI generated image")
                    }
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2, reservesSpace: true)
                if let price = item.price, !price.isEmpty {
                    Text(price)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(10)
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .contentShape(.rect(cornerRadius: 14))
    }
}

#Preview {
    DishCardView(item: SampleMenu.previewItems[1])
        .frame(width: 180)
        .padding()
}
