//
//  MenuView.swift
//  Dishglance
//
//  Screen 3: the visual menu. A grid of dish cards, filterable by section.
//

import SwiftUI
import UIKit

struct MenuView: View {
    let menu: MenuResult
    @State private var selectedSection: String = MenuView.allSections

    private static let allSections = "All"

    private let columns = [GridItem(.adaptive(minimum: 160), spacing: 12)]

    private var sectionOptions: [String] {
        [Self.allSections] + menu.sectionNames
    }

    /// Sections to show, in menu order, after applying the filter.
    private var visibleSections: [String] {
        selectedSection == Self.allSections ? menu.sectionNames : [selectedSection]
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24, pinnedViews: []) {
                summary

                ForEach(visibleSections, id: \.self) { section in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(section)
                            .font(.title3.weight(.semibold))
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(menu.itemsBySection[section] ?? []) { item in
                                NavigationLink(value: item) {
                                    DishCardView(item: item)
                                }
                                .buttonStyle(.plain)
                                .transition(.scale(scale: 0.92).combined(with: .opacity))
                            }
                        }
                    }
                }
            }
            .padding()
            .animation(.snappy, value: selectedSection)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(menu.restaurantName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Section", selection: $selectedSection) {
                        ForEach(sectionOptions, id: \.self) { section in
                            Text(section).tag(section)
                        }
                    }
                } label: {
                    Label("Filter", systemImage: "line.3.horizontal.decrease.circle")
                }
            }
        }
    }

    private var summary: some View {
        let calories = menu.items.map(\.calorieLow)
        let lightest = calories.min() ?? 0
        let heaviest = menu.items.map(\.calorieHigh).max() ?? 0
        return HStack(spacing: 16) {
            SummaryStat(value: "\(menu.items.count)", label: "dishes")
            SummaryStat(value: "\(menu.sectionNames.count)", label: "sections")
            SummaryStat(value: "\(lightest)–\(heaviest)", label: "cal range")
        }
    }
}

private struct SummaryStat: View {
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.headline.monospacedDigit())
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 12))
    }
}

#Preview {
    NavigationStack {
        MenuView(menu: MenuResult(restaurantName: SampleMenu.restaurantName, items: SampleMenu.previewItems))
            .navigationDestination(for: MenuItem.self) { DishDetailView(item: $0) }
    }
    .environment(APILog.shared)
}
