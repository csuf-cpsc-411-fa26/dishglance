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
    case today
    case settings
}

struct ContentView: View {
    @State private var selectedTab: AppTab = .discover

    var body: some View {
        TabView(selection: $selectedTab) {
            DiscoverView()
                .tabItem { Label("Discover", systemImage: "magnifyingglass") }
                .tag(AppTab.discover)

            TodayView()
                .tabItem { Label("Today", systemImage: "fork.knife") }
                .tag(AppTab.today)

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
                .tag(AppTab.settings)
        }
    }
}

#Preview {
    ContentView()
        .environment(APILog.shared)
        .modelContainer(for: SavedMenu.self, inMemory: true)
}
