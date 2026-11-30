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
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            DishPhotoView(item: item, isResolving: isResolving)
                .frame(height: dynamicTypeSize.isAccessibilitySize ? 200 : 140)
                .aiBadge(for: item, size: 24, inset: 8)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(item.displayName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2, reservesSpace: true)
                HStack(alignment: .firstTextBaseline) {
                    if let price = item.displayPrice {
                        Text(price)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 4)
                    if let calories = item.approximateCalorieText {
                        Text(calories)
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
            }
            .padding(10)
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .contentShape(.rect(cornerRadius: 14))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilitySummary)
    }

    private var accessibilitySummary: String {
        var parts = [item.displayName]
        if let price = item.displayPrice { parts.append(price) }
        if item.hasCalorieEstimate { parts.append("about \((item.calorieLow + item.calorieHigh) / 2) calories") }
        if item.imageSource == .generated { parts.append("AI generated image") }
        return parts.joined(separator: ", ")
    }
}

#Preview {
    DishCardView(item: SampleMenu.previewItems[1])
        .frame(width: 180)
        .padding()
}
