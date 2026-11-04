//
//  DishglanceApp.swift
//  Dishglance
//
//  App entry point. Sets up SwiftData persistence and shares the API log
//  with every screen through the SwiftUI environment.
//

import SwiftUI
import SwiftData

@main
struct DishglanceApp: App {
    @State private var apiLog = APILog.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(apiLog)
        }
        .modelContainer(for: SavedMenu.self)
    }
}
