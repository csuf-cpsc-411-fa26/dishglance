//
//  TodayView.swift
//  Dishglance
//
//  Screen 5 (in progress): today's logged meals. Apple Health logging is
//  planned for the next checkpoint.
//

import SwiftUI

struct TodayView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label("No meals logged yet", systemImage: "fork.knife")
            } description: {
                Text("Open a dish and tap \u{201C}I\u{2019}m having this\u{201D} to log it to Apple Health. Meal logging arrives in the next build.")
            }
            .navigationTitle("Today")
        }
    }
}

#Preview {
    TodayView()
}
