//
//  SettingsView.swift
//  Dishglance
//
//  Preferences (UserDefaults through @AppStorage) for how dish photos are
//  found, plus a developer section with the API Console.
//

import SwiftUI

struct SettingsView: View {
    @AppStorage("allowWebPhotos") private var allowWebPhotos = true
    @AppStorage("allowGeneratedImages") private var allowGeneratedImages = true
    @Environment(APILog.self) private var apiLog
    @State private var cacheCleared = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Find photos on the web", isOn: $allowWebPhotos)
                        .disabled(!AppConfig.hasGoogleSearch)
                    Toggle("Generate missing photos with AI", isOn: $allowGeneratedImages)
                } header: {
                    Text("Dish photos")
                } footer: {
                    Text(AppConfig.hasGoogleSearch
                         ? "Photos from the restaurant's own site always come first. Web photos and AI images only fill the gaps."
                         : "Web photo search is off because no Google Search key is set in Secrets.swift. Photos from the restaurant's own site and AI images still work.")
                }

                Section {
                    Button(cacheCleared ? "Photo cache cleared" : "Clear photo cache", systemImage: cacheCleared ? "checkmark" : "trash") {
                        ImageStore.shared.removeAll()
                        cacheCleared = true
                    }
                    .disabled(cacheCleared)
                } footer: {
                    Text("Saved menus keep their dishes. Photos are downloaded again when a menu is opened.")
                }

                Section {
                    NavigationLink {
                        APIConsoleView()
                    } label: {
                        LabeledContent("API Console") {
                            Text("\(apiLog.entries.count) requests")
                        }
                    }
                    LabeledContent("Menu reading", value: AppConfig.geminiModel)
                    LabeledContent("Image generation", value: AppConfig.geminiImageModel)
                    LabeledContent("Web search", value: AppConfig.hasGoogleSearch ? "Google Programmable Search" : "Not configured")
                    LabeledContent("Nutrition data", value: "USDA FoodData Central")
                } header: {
                    Text("Developer")
                } footer: {
                    Text("API keys are stored in Secrets.swift on this device and are never committed to GitHub.")
                }

                Section("About") {
                    LabeledContent("Version", value: appVersion)
                    LabeledContent("Made by", value: "Armin Nikpour")
                }
            }
            .navigationTitle("Settings")
        }
    }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}

#Preview {
    SettingsView()
        .environment(APILog.shared)
}
