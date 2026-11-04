//
//  SettingsView.swift
//  Dishglance
//
//  Screen 6: preferences (saved with UserDefaults through @AppStorage) and a
//  developer section with the API Console.
//

import SwiftUI

struct SettingsView: View {
    @AppStorage("dailyCalorieGoal") private var dailyCalorieGoal = 2200
    @AppStorage("showMacros") private var showMacros = true
    @Environment(APILog.self) private var apiLog

    var body: some View {
        NavigationStack {
            Form {
                Section("Goals") {
                    Stepper(value: $dailyCalorieGoal, in: 1200...4000, step: 50) {
                        HStack {
                            Text("Daily calories")
                            Spacer()
                            Text("\(dailyCalorieGoal)")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }
                    Toggle("Show macros on dishes", isOn: $showMacros)
                }

                Section {
                    NavigationLink {
                        APIConsoleView()
                    } label: {
                        LabeledContent("API Console") {
                            Text("\(apiLog.entries.count) requests")
                        }
                    }
                    LabeledContent("Gemini model", value: AppConfig.geminiModel)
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
