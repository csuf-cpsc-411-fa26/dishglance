//
//  MenuView.swift
//  Dishglance
//
//  The visual menu: section chips on top, a two-column grid of dish photo
//  cards below. Tapping a card opens the dish.
//

import SwiftUI

/// Navigation value for a dish: the item plus the restaurant it belongs to.
struct DishContext: Hashable {
    let item: MenuItem
    let restaurantName: String
    let restaurantAddress: String
}

struct MenuView: View {
    let menu: MenuResult
    var progress: DiscoveryProgress? = nil
    var isResolvingPhotos = false
    /// Pull to refresh re-reads the menu online; nil for scanned or pasted menus.
    var onRefresh: (() async -> Void)? = nil

    @State private var selectedSection: String? = nil
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Two columns normally; one at accessibility text sizes so names stay whole.
    private var columns: [GridItem] {
        let count = dynamicTypeSize.isAccessibilitySize ? 1 : 2
        return Array(repeating: GridItem(.flexible(), spacing: 12), count: count)
    }

    /// Sections to show, in menu order, after applying the filter.
    private var visibleSections: [String] {
        guard let selected = selectedSection, menu.sectionNames.contains(selected) else { return menu.sectionNames }
        return [selected]
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 20) {
                RestaurantHeader(menu: menu)
                header
                ForEach(visibleSections, id: \.self) { section in
                    VStack(alignment: .leading, spacing: 10) {
                        Text(MenuItem.titleCased(section))
                            .font(.title3.weight(.semibold))
                            .padding(.horizontal)
                            .accessibilityAddTraits(.isHeader)
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(menu.itemsBySection[section] ?? []) { item in
                                NavigationLink(value: DishContext(item: item, restaurantName: menu.restaurantName, restaurantAddress: menu.restaurantAddress)) {
                                    DishCardView(item: item, isResolving: isResolvingPhotos && !item.hasImage)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal)
                    }
                }
            }
            .padding(.vertical)
            .animation(.snappy, value: selectedSection)
        }
        .sensoryFeedback(.selection, trigger: selectedSection)
        .refreshable {
            if let onRefresh { await onRefresh() }
        }
        .background(Color(.systemGroupedBackground))
        .safeAreaInset(edge: .top, spacing: 0) {
            if menu.sectionNames.count > 1 { sectionChips }
        }
    }

    private var header: some View {
        // One line when it fits, otherwise a short column without the dots.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) {
                Text("\(menu.items.count) dishes")
                Text("·").foregroundStyle(.tertiary)
                photosLine
                Text("·").foregroundStyle(.tertiary)
                Text(menu.origin.label)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("\(menu.items.count) dishes")
                photosLine
                Text(menu.origin.label)
            }
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .padding(.horizontal)
    }

    @ViewBuilder
    private var photosLine: some View {
        if isResolvingPhotos, let progress {
            HStack(spacing: 6) {
                ProgressView().controlSize(.mini)
                Text("Photos \(progress.photosDone) of \(progress.photosTotal)")
            }
        } else {
            Text("\(menu.itemsWithPhotos) photos")
        }
    }

    private var sectionChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip("All", isSelected: selectedSection == nil) { selectedSection = nil }
                ForEach(menu.sectionNames, id: \.self) { section in
                    chip(MenuItem.titleCased(section), isSelected: selectedSection == section) { selectedSection = section }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
        .background(.bar)
    }

    private func chip(_ title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .frame(minHeight: 36)
                .background(isSelected ? Color.accentColor : Color(.secondarySystemGroupedBackground), in: Capsule())
                .foregroundStyle(isSelected ? .white : .primary)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

#Preview {
    NavigationStack {
        MenuView(menu: MenuResult(restaurantName: SampleMenu.restaurantName, items: SampleMenu.previewItems))
    }
    .environment(APILog.shared)
}
