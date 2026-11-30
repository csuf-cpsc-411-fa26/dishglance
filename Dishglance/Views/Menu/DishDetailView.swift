//
//  DishDetailView.swift
//  Dishglance
//
//  Screen 3: one dish, photo first. Heart it to save it to Favorites
//  (SwiftData). An optional USDA FoodData Central lookup (GET request)
//  shows verified nutrition for similar foods.
//

import SwiftUI
import SwiftData

struct DishDetailView: View {
    let context: DishContext
    @Environment(\.modelContext) private var modelContext
    @State private var isFavorite = false
    @State private var nutrition = NutritionCheckViewModel()
    @State private var showNutrition = false

    private var item: MenuItem { context.item }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                DishPhotoView(item: item)
                    .frame(height: 260)
                    .clipShape(.rect(cornerRadius: 18))
                    .accessibilityLabel(item.imageSource == .generated ? "AI generated image of \(item.displayName)" : "Photo of \(item.displayName)")
                    .aiBadge(for: item, size: 30, inset: 10)
                    .overlay(alignment: .bottomLeading) {
                        if let source = item.imageSource {
                            Text(source.label)
                                .font(.caption2.weight(.medium))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(.thinMaterial, in: Capsule())
                                .padding(10)
                        }
                    }

                header
                if !item.ingredients.isEmpty || !item.allergens.isEmpty { detailsCard }
                nutritionSection
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(item.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                shareLink
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    toggleFavorite()
                } label: {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .contentTransition(.symbolEffect(.replace))
                        .symbolEffect(.bounce, value: isFavorite)
                }
                .accessibilityLabel(isFavorite ? "Remove from favorites" : "Add to favorites")
                .tint(isFavorite ? .red : .accentColor)
                .sensoryFeedback(.success, trigger: isFavorite)
            }
        }
        .task { isFavorite = fetchFavorite() != nil }
    }

    // MARK: - Share

    private var shareText: String {
        var line = "\(item.displayName) at \(context.restaurantName)"
        if let price = item.displayPrice { line += ", \(price)" }
        if item.hasCalorieEstimate { line += ", about \((item.calorieLow + item.calorieHigh) / 2) cal" }
        return line
    }

    @ViewBuilder
    private var shareLink: some View {
        if let photo = ImageStore.shared.image(for: item) {
            ShareLink(
                item: Image(uiImage: photo),
                subject: Text(item.displayName),
                message: Text(shareText),
                preview: SharePreview(item.displayName, image: Image(uiImage: photo))
            )
        } else {
            ShareLink(item: shareText, subject: Text(item.displayName))
        }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(item.displayName)
                    .font(.title2.weight(.bold))
                Spacer()
                if let price = item.displayPrice {
                    Text(price).font(.title3.weight(.semibold))
                }
            }
            Text("\(item.displaySection) · \(context.restaurantName)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            if !item.itemDescription.isEmpty {
                Text(item.itemDescription)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var detailsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !item.ingredients.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Ingredients").font(.subheadline.weight(.semibold))
                    Text(item.ingredients.joined(separator: ", "))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            if !item.allergens.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Contains").font(.subheadline.weight(.semibold))
                    HStack(spacing: 6) {
                        ForEach(Array(item.allergens).sorted { $0.label < $1.label }, id: \.self) { allergen in
                            Text(allergen.label)
                                .font(.caption.weight(.medium))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.orange.opacity(0.15), in: Capsule())
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 16))
    }

    private var nutritionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Nutrition").font(.subheadline.weight(.semibold))
                Spacer()
                if !showNutrition {
                    Button("Look up") {
                        showNutrition = true
                        Task { await nutrition.lookUp(item.name) }
                    }
                    .font(.subheadline)
                }
            }
            if item.hasCalorieEstimate {
                HStack(spacing: 10) {
                    Image(systemName: "flame.fill")
                        .foregroundStyle(.orange)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.calorieText).font(.subheadline.weight(.semibold))
                        Text("Estimated for one serving from the ingredients.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            if showNutrition {
                switch nutrition.state {
                case .idle, .loading:
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text("Checking USDA FoodData Central…").foregroundStyle(.secondary)
                    }
                    .font(.subheadline)
                case .loaded(let foods) where foods.isEmpty:
                    Text("No similar food found in the USDA database.")
                        .font(.subheadline).foregroundStyle(.secondary)
                case .loaded(let foods):
                    ForEach(foods) { food in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(food.description).font(.subheadline)
                            Text(food.summaryLine).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Text("Per 100 g, from USDA FoodData Central.")
                        .font(.caption2).foregroundStyle(.tertiary)
                case .failed(let message):
                    Text(message).font(.subheadline).foregroundStyle(.red)
                }
            } else {
                Text(item.hasCalorieEstimate
                     ? "Check the estimate against verified USDA data for similar foods."
                     : "Compare with verified USDA data for similar foods.")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 16))
    }

    // MARK: - Favorites (SwiftData)

    private func fetchFavorite() -> FavoriteDish? {
        let id = item.id
        let descriptor = FetchDescriptor<FavoriteDish>(predicate: #Predicate { $0.dishID == id })
        return try? modelContext.fetch(descriptor).first
    }

    private func toggleFavorite() {
        withAnimation(.snappy) {
            if let existing = fetchFavorite() {
                modelContext.delete(existing)
                isFavorite = false
            } else {
                modelContext.insert(FavoriteDish(item: item, restaurantName: context.restaurantName, restaurantAddress: context.restaurantAddress))
                isFavorite = true
            }
        }
        try? modelContext.save()
    }
}

#Preview {
    NavigationStack {
        DishDetailView(context: DishContext(item: SampleMenu.previewItems[0], restaurantName: SampleMenu.restaurantName, restaurantAddress: ""))
    }
    .environment(APILog.shared)
    .modelContainer(for: [SavedMenu.self, FavoriteDish.self], inMemory: true)
}
