//
//  DishDetailView.swift
//  Dishglance
//
//  Screen 4: one dish in detail, with the AI calorie estimate, macros,
//  allergens, and a USDA FoodData Central comparison (GET request).
//

import SwiftUI
import UIKit

struct DishDetailView: View {
    let item: MenuItem
    @State private var nutrition = NutritionCheckViewModel()
    @AppStorage("showMacros") private var showMacros = true

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                DishImagePlaceholder(section: item.section)
                    .frame(height: 220)
                    .clipShape(.rect(cornerRadius: 18))

                header
                calorieCard
                if !item.allergens.isEmpty { allergenSection }
                if !item.ingredients.isEmpty { ingredientSection }
                usdaSection
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(item.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(item.name)
                    .font(.title2.weight(.bold))
                Spacer()
                if let price = item.price {
                    Text(price).font(.title3.weight(.semibold))
                }
            }
            Text(item.section.uppercased())
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            if !item.itemDescription.isEmpty {
                Text(item.itemDescription)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var calorieCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(item.calorieText)
                    .font(.title.weight(.bold).monospacedDigit())
                Text("AI estimate")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Toggle("Show macros", isOn: $showMacros.animation(.snappy))
                .font(.subheadline)
            if showMacros {
                HStack(spacing: 10) {
                    MacroPill(label: "Protein", grams: item.proteinGrams)
                    MacroPill(label: "Carbs", grams: item.carbsGrams)
                    MacroPill(label: "Fat", grams: item.fatGrams)
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 16))
    }

    private var allergenSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Contains").font(.headline)
            FlowRow(items: item.allergens.sorted { $0.label < $1.label }.map(\.label), tint: .orange)
        }
    }

    private var ingredientSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Main ingredients").font(.headline)
            FlowRow(items: item.ingredients, tint: .accentColor)
        }
    }

    private var usdaSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Compare with USDA").font(.headline)
                Spacer()
                Button {
                    Task { await nutrition.lookUp(item.name) }
                } label: {
                    if nutrition.state.isLoading {
                        ProgressView()
                    } else {
                        Text("Look up")
                    }
                }
                .buttonStyle(.bordered)
                .disabled(nutrition.state.isLoading)
            }

            switch nutrition.state {
            case .idle:
                Text("Checks USDA FoodData Central for verified nutrition on similar foods (per 100 g).")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            case .loading:
                EmptyView()
            case .loaded(let foods) where foods.isEmpty:
                Text("No close USDA match for this dish.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            case .loaded(let foods):
                ForEach(foods) { food in
                    USDAFoodRow(food: food)
                }
            case .failed(let message):
                Label(message, systemImage: "exclamationmark.triangle")
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 16))
    }
}

// MARK: - Small components

private struct MacroPill: View {
    let label: String
    let grams: Int?

    var body: some View {
        VStack(spacing: 2) {
            Text(grams.map { "\($0) g" } ?? "–")
                .font(.headline.monospacedDigit())
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color(.tertiarySystemGroupedBackground), in: .rect(cornerRadius: 12))
    }
}

private struct USDAFoodRow: View {
    let food: USDAFood

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(food.description.capitalized)
                .font(.subheadline.weight(.medium))
                .lineLimit(2)
            HStack(spacing: 12) {
                if let calories = food.calories {
                    Text("\(Int(calories)) kcal")
                }
                if let protein = food.protein {
                    Text("P \(protein, specifier: "%.0f") g")
                }
                if let carbs = food.carbs {
                    Text("C \(carbs, specifier: "%.0f") g")
                }
                if let fat = food.fat {
                    Text("F \(fat, specifier: "%.0f") g")
                }
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(.secondary)
            Text("FDC ID \(String(food.fdcId)) · per 100 g")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
    }
}

/// Simple wrapping row of capsule tags.
struct FlowRow: View {
    let items: [String]
    let tint: Color

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) { tags }
            VStack(alignment: .leading, spacing: 6) {
                ForEach(chunked(), id: \.self) { row in
                    HStack(spacing: 6) {
                        ForEach(row, id: \.self) { tag($0) }
                    }
                }
            }
        }
    }

    private var tags: some View {
        ForEach(items, id: \.self) { tag($0) }
    }

    private func tag(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.medium))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(tint.opacity(0.15), in: .capsule)
            .foregroundStyle(tint)
    }

    /// Rows of three tags each, used when one line doesn't fit.
    private func chunked() -> [[String]] {
        stride(from: 0, to: items.count, by: 3).map {
            Array(items[$0..<min($0 + 3, items.count)])
        }
    }
}

#Preview {
    NavigationStack {
        DishDetailView(item: SampleMenu.previewItems[1])
    }
    .environment(APILog.shared)
}
