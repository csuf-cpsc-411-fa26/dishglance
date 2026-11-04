//
//  DishCardView.swift
//  Dishglance
//
//  A card for one dish in the menu grid. The image area is a placeholder
//  until AI dish images are added in the next checkpoint.
//

import SwiftUI
import UIKit

struct DishCardView: View {
    let item: MenuItem

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            DishImagePlaceholder(section: item.section)
                .frame(height: 110)
                .clipped()

            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2, reservesSpace: true)
                HStack {
                    Text(item.calorieText)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                    Spacer()
                    if let price = item.price {
                        Text(price)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.primary)
                    }
                }
            }
            .padding(10)
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .contentShape(.rect(cornerRadius: 14))
    }
}

/// Gradient tile with an icon picked from the menu section.
struct DishImagePlaceholder: View {
    let section: String

    private var symbol: String {
        let name = section.lowercased()
        if name.contains("drink") || name.contains("beverage") || name.contains("coffee") { return "cup.and.saucer.fill" }
        if name.contains("dessert") || name.contains("sweet") { return "birthday.cake.fill" }
        if name.contains("salad") { return "leaf.fill" }
        if name.contains("start") || name.contains("appet") || name.contains("small") { return "takeoutbag.and.cup.and.straw.fill" }
        return "fork.knife"
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.accentColor.opacity(0.35), Color.accentColor.opacity(0.12)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: symbol)
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(Color.accentColor)
        }
    }
}

#Preview {
    DishCardView(item: SampleMenu.previewItems[1])
        .frame(width: 180)
        .padding()
}
