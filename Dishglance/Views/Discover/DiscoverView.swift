//
//  DiscoverView.swift
//  Dishglance
//
//  Screen 1: find a restaurant (Apple Maps) and open its menu with photos,
//  or reopen a menu saved earlier. A camera button scans a printed menu.
//

import SwiftUI
import SwiftData

struct DiscoverView: View {
    @State private var viewModel = DiscoverViewModel()
    @Query(sort: \SavedMenu.createdAt, order: .reverse) private var savedMenus: [SavedMenu]
    @Environment(\.modelContext) private var modelContext
    @State private var showScanner = false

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
            .task { SavedMenu.repairDuplicateIDs(in: modelContext) }
            .task(id: viewModel.query) {
                // Small delay so we search after the user pauses typing.
                do { try await Task.sleep(for: .milliseconds(400)) } catch { return }
                await viewModel.search()
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Scan a menu", systemImage: "camera") { showScanner = true }
                }
            }
            .navigationDestination(isPresented: $showScanner) {
                MenuImportView(restaurant: nil)
            }
            .navigationDestination(for: MenuSource.self) { source in
                MenuScreen(source: source)
            }
            .navigationDestination(for: DishContext.self) { context in
                DishDetailView(context: context)
            }
        }
    }

    // MARK: - Sections

    @ViewBuilder
    private var recentSection: some View {
        if savedMenus.isEmpty {
            Section {
                ContentUnavailableView {
                    Label("See the menu before you order", systemImage: "fork.knife.circle")
                } description: {
                    Text("Search for a restaurant and Dishglance finds its menu online, with a photo of every dish.")
                } actions: {
                    Button("Scan a printed menu", systemImage: "camera") { showScanner = true }
                        .buttonStyle(.bordered)
                }
            }
        } else {
            Section("Recent menus") {
                ForEach(savedMenus) { saved in
                    NavigationLink(value: MenuSource.menu(saved.menuResult)) {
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
                    NavigationLink(value: MenuSource.restaurant(restaurant)) {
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
                .frame(width: 44, height: 44)
                .background(Color.accentColor.gradient, in: .rect(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 2) {
                Text(restaurant.name)
                    .font(.body.weight(.medium))
                Text(restaurant.address)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                if restaurant.website == nil {
                    Text("No website listed, menu may need a scan")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(.vertical, 2)
    }
}

struct SavedMenuRow: View {
    let savedMenu: SavedMenu

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if let cover = savedMenu.coverItem {
                    DishPhotoView(item: cover)
                } else {
                    DishImagePlaceholder(section: "")
                }
            }
            .frame(width: 56, height: 56)
            .clipShape(.rect(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 2) {
                Text(savedMenu.restaurantName)
                    .font(.body.weight(.medium))
                let items = savedMenu.items
                let photos = items.filter(\.hasImage).count
                Text("\(items.count) dishes · \(photos) photos · \(savedMenu.origin.label)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    DiscoverView()
        .environment(APILog.shared)
        .modelContainer(for: [SavedMenu.self, FavoriteDish.self], inMemory: true)
}
