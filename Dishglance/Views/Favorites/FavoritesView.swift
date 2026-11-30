//
//  FavoritesView.swift
//  Dishglance
//
//  Dishes the user hearted, grouped by restaurant. Stored with SwiftData.
//

import SwiftUI
import SwiftData

struct FavoritesView: View {
    @Query(sort: \FavoriteDish.addedAt, order: .reverse) private var favorites: [FavoriteDish]
    @Environment(\.modelContext) private var modelContext

    private var byRestaurant: [(name: String, dishes: [FavoriteDish])] {
        var order: [String] = []
        var groups: [String: [FavoriteDish]] = [:]
        for favorite in favorites {
            if groups[favorite.restaurantName] == nil { order.append(favorite.restaurantName) }
            groups[favorite.restaurantName, default: []].append(favorite)
        }
        return order.map { ($0, groups[$0] ?? []) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if favorites.isEmpty {
                    ContentUnavailableView(
                        "No favorites yet",
                        systemImage: "heart",
                        description: Text("Tap the heart on any dish to keep it here.")
                    )
                } else {
                    List {
                        ForEach(byRestaurant, id: \.name) { group in
                            Section(group.name) {
                                ForEach(group.dishes) { favorite in
                                    if let item = favorite.item {
                                        NavigationLink(value: DishContext(item: item, restaurantName: favorite.restaurantName, restaurantAddress: favorite.restaurantAddress)) {
                                            FavoriteRow(item: item)
                                        }
                                    }
                                }
                                .onDelete { offsets in delete(offsets, in: group.dishes) }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Favorites")
            .navigationDestination(for: DishContext.self) { context in
                DishDetailView(context: context)
            }
        }
    }

    private func delete(_ offsets: IndexSet, in dishes: [FavoriteDish]) {
        for index in offsets { modelContext.delete(dishes[index]) }
        try? modelContext.save()
    }
}

private struct FavoriteRow: View {
    let item: MenuItem

    var body: some View {
        HStack(spacing: 12) {
            DishPhotoView(item: item)
                .frame(width: 56, height: 56)
                .clipShape(.rect(cornerRadius: 10))
                .aiBadge(for: item, size: 16, inset: 3)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.displayName).font(.body.weight(.medium))
                HStack(spacing: 6) {
                    if let price = item.displayPrice { Text(price) }
                    if let calories = item.approximateCalorieText {
                        Text("·").foregroundStyle(.tertiary)
                        Text(calories)
                    }
                }
                .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    FavoritesView()
        .modelContainer(for: [SavedMenu.self, FavoriteDish.self], inMemory: true)
}
