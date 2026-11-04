//
//  APIConsoleView.swift
//  Dishglance
//
//  Developer screen that lists every API call the app has made (method,
//  endpoint, status, timing) and can fire test requests on demand.
//

import SwiftUI

struct APIConsoleView: View {
    @Environment(APILog.self) private var apiLog
    @State private var isRunning = false
    @State private var lastError: String?

    var body: some View {
        List {
            if let lastError {
                Section {
                    Label(lastError, systemImage: "exclamationmark.triangle")
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }

            if apiLog.entries.isEmpty {
                ContentUnavailableView(
                    "No requests yet",
                    systemImage: "network",
                    description: Text("Use the Run menu to send a test request, or build a menu.")
                )
                .listRowBackground(Color.clear)
            } else {
                Section("Recent requests") {
                    ForEach(apiLog.entries) { entry in
                        NavigationLink {
                            APILogDetailView(entry: entry)
                        } label: {
                            APILogRow(entry: entry)
                        }
                    }
                }
            }
        }
        .navigationTitle("API Console")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("GET · USDA food search", systemImage: "arrow.down.circle") {
                        run(.usdaSearch)
                    }
                    Button("POST · Gemini menu parse", systemImage: "arrow.up.circle") {
                        run(.geminiParse)
                    }
                    Divider()
                    Button("Clear log", systemImage: "trash", role: .destructive) {
                        apiLog.clear()
                        lastError = nil
                    }
                } label: {
                    if isRunning {
                        ProgressView()
                    } else {
                        Label("Run", systemImage: "play.circle")
                    }
                }
                .disabled(isRunning)
            }
        }
    }

    private enum TestRequest {
        case usdaSearch
        case geminiParse
    }

    private func run(_ test: TestRequest) {
        isRunning = true
        lastError = nil
        Task {
            do {
                switch test {
                case .usdaSearch:
                    _ = try await USDAService().searchFoods("cheese pizza", pageSize: 3)
                case .geminiParse:
                    _ = try await GeminiService().parseMenu(
                        text: SampleMenu.text,
                        restaurantName: SampleMenu.restaurantName
                    )
                }
            } catch {
                lastError = error.localizedDescription
            }
            isRunning = false
        }
    }
}

struct APILogRow: View {
    let entry: APILogEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                MethodBadge(method: entry.method)
                Text(entry.service)
                    .font(.subheadline.weight(.medium))
                Spacer()
                StatusBadge(entry: entry)
            }
            Text(entry.displayURL)
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)
                .lineLimit(2)
            Text("\(entry.durationMs) ms · \(entry.date.formatted(date: .omitted, time: .standard))")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 2)
    }
}

struct MethodBadge: View {
    let method: HTTPMethod

    var body: some View {
        Text(method.rawValue)
            .font(.caption.weight(.bold).monospaced())
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .foregroundStyle(.white)
            .background(method == .get ? Color.green : Color.blue, in: .rect(cornerRadius: 5))
    }
}

struct StatusBadge: View {
    let entry: APILogEntry

    var body: some View {
        Text(entry.statusCode.map { String($0) } ?? "ERR")
            .font(.caption.weight(.semibold).monospacedDigit())
            .foregroundStyle(entry.succeeded ? Color.green : Color.red)
    }
}

#Preview {
    NavigationStack {
        APIConsoleView()
    }
    .environment(APILog.shared)
}
