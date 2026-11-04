//
//  DiscoverView.swift
//  Dishglance
//
//  Screen 1: search restaurants (Apple Maps) and reopen saved menus.
//

import SwiftUI
import SwiftData

struct DiscoverView: View {
    @State private var viewModel = DiscoverViewModel()
    @Query(sort: \SavedMenu.createdAt, order: .reverse) private var savedMenus: [SavedMenu]
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        NavigationStack {
            List {
                if viewModel.query.isEmpty {
                    recentSection
                } else {
                    resultsSection
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Dishglance")
            .searchable(text: $viewModel.query, prompt: "Search restaurants")
            .task(id: viewModel.query) {
                // Small delay so we search after the user pauses typing.
                do { try await Task.sleep(for: .milliseconds(400)) } catch { return }
                await viewModel.search()
            }
            .navigationDestination(for: Restaurant.self) { restaurant in
                MenuImportView(restaurant: restaurant)
            }
            .navigationDestination(for: MenuResult.self) { menu in
                MenuView(menu: menu)
            }
            .navigationDestination(for: MenuItem.self) { item in
                DishDetailView(item: item)
            }
        }
    }

    // MARK: - Sections

    @ViewBuilder
    private var recentSection: some View {
        if savedMenus.isEmpty {
            Section {
                ContentUnavailableView(
                    "Find a restaurant",
                    systemImage: "fork.knife.circle",
                    description: Text("Search for a restaurant to turn its menu into dishes you can see before you order.")
                )
            }
        } else {
            Section("Recent menus") {
                ForEach(savedMenus) { saved in
                    NavigationLink(value: saved.menuResult) {
                        SavedMenuRow(savedMenu: saved)
                    }
                }
                .onDelete(perform: deleteMenus)
            }
        }
    }

    @ViewBuilder
    private var resultsSection: some View {
        switch viewModel.results {
        case .idle:
            EmptyView()
        case .loading:
            Section {
                HStack(spacing: 12) {
                    ProgressView()
                    Text("Searching nearby…").foregroundStyle(.secondary)
                }
            }
        case .loaded(let restaurants) where restaurants.isEmpty:
            Section {
                ContentUnavailableView.search(text: viewModel.query)
            }
        case .loaded(let restaurants):
            Section("Restaurants") {
                ForEach(restaurants) { restaurant in
                    NavigationLink(value: restaurant) {
                        RestaurantRow(restaurant: restaurant)
                    }
                }
            }
        case .failed(let message):
            Section {
                Label(message, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.red)
                Button("Try again") {
                    Task { await viewModel.search() }
                }
            }
        }
    }

    private func deleteMenus(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(savedMenus[index])
        }
        try? modelContext.save()
    }
}

// MARK: - Rows

struct RestaurantRow: View {
    let restaurant: Restaurant

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "fork.knife")
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(Color.accentColor.gradient, in: .rect(cornerRadius: 9))
            VStack(alignment: .leading, spacing: 2) {
                Text(restaurant.name)
                    .font(.body.weight(.medium))
                Text(restaurant.address)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 2)
    }
}

struct SavedMenuRow: View {
    let savedMenu: SavedMenu

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(savedMenu.restaurantName)
                .font(.body.weight(.medium))
            Text("\(savedMenu.items.count) dishes · \(savedMenu.createdAt.formatted(date: .abbreviated, time: .shortened))")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    DiscoverView()
        .environment(APILog.shared)
        .modelContainer(for: SavedMenu.self, inMemory: true)
}
