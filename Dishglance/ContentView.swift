//
//  ContentView.swift
//  Dishglance
//
//  Root of the app: a TabView with the three main areas.
//

import SwiftUI
import SwiftData

enum AppTab: Hashable {
    case discover
    case favorites
    case settings
}

struct ContentView: View {
    @State private var selectedTab: AppTab = .discover

    var body: some View {
        TabView(selection: $selectedTab) {
            DiscoverView()
                .tabItem { Label("Discover", systemImage: "magnifyingglass") }
                .tag(AppTab.discover)

            FavoritesView()
                .tabItem { Label("Favorites", systemImage: "heart") }
                .tag(AppTab.favorites)

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
                .tag(AppTab.settings)
        }
    }
}

#Preview {
    ContentView()
        .environment(APILog.shared)
        .modelContainer(for: [SavedMenu.self, FavoriteDish.self], inMemory: true)
}
