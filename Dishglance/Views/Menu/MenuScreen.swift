//
//  MenuScreen.swift
//  Dishglance
//
//  Screen 2: the menu for one restaurant. Shows live progress while the
//  menu is found online, a clear fallback when nothing is found (scan or
//  paste), and the photo grid once dishes are ready.
//

import SwiftUI
import SwiftData

struct MenuScreen: View {
    @State private var viewModel: MenuScreenViewModel
    @Environment(\.modelContext) private var modelContext
    @State private var showSources = false

    init(source: MenuSource) {
        _viewModel = State(initialValue: MenuScreenViewModel(source: source))
    }

    var body: some View {
        Group {
            switch viewModel.phase {
            case .idle, .loading:
                DiscoveryProgressView(restaurantName: viewModel.restaurantName, progress: viewModel.progress)
            case .failed(let message):
                failedView(message)
            case .loaded:
                if let menu = viewModel.menu {
                    MenuView(
                        menu: menu,
                        progress: viewModel.progress,
                        isResolvingPhotos: viewModel.isResolvingPhotos,
                        onRefresh: viewModel.restaurant == nil ? nil : { await viewModel.load(context: modelContext, force: true) }
                    )
                }
            }
        }
        .navigationTitle(viewModel.restaurantName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    if let restaurant = viewModel.restaurant {
                        Button("Refresh from website", systemImage: "arrow.clockwise") {
                            Task { await viewModel.load(context: modelContext, force: true) }
                        }
                        NavigationLink {
                            MenuImportView(restaurant: restaurant)
                        } label: {
                            Label("Scan or paste the menu", systemImage: "camera")
                        }
                    }
                    if let menu = viewModel.menu, !menu.sourceURLs.isEmpty {
                        Button("Sources", systemImage: "link") { showSources = true }
                    }
                    if let mapsURL = viewModel.mapsURL {
                        Link(destination: mapsURL) { Label("Open in Maps", systemImage: "map") }
                    }
                } label: {
                    Label("More", systemImage: "ellipsis.circle")
                }
                .disabled(viewModel.phase == .loading)
            }
        }
        .sheet(isPresented: $showSources) {
            if let menu = viewModel.menu { SourcesSheet(urls: menu.sourceURLs) }
        }
        .task { await viewModel.load(context: modelContext) }
        .onDisappear { viewModel.cancel() }
        // A light tap when the menu finishes building, and one when the last photo lands.
        .sensoryFeedback(.success, trigger: viewModel.phase) { old, new in old == .loading && new == .loaded }
        .sensoryFeedback(.success, trigger: viewModel.isResolvingPhotos) { old, new in old && !new }
        .sensoryFeedback(.error, trigger: viewModel.phase) { old, new in
            if case .failed = new, old == .loading { return true }
            return false
        }
    }

    private func failedView(_ message: String) -> some View {
        ContentUnavailableView {
            Label("No menu found online", systemImage: "globe.badge.chevron.backward")
        } description: {
            Text(message)
        } actions: {
            if let restaurant = viewModel.restaurant {
                NavigationLink {
                    MenuImportView(restaurant: restaurant)
                } label: {
                    Label("Scan or paste the menu", systemImage: "camera")
                }
                .buttonStyle(.borderedProminent)
                Button("Try again") {
                    Task { await viewModel.load(context: modelContext, force: true) }
                }
                .buttonStyle(.bordered)
            }
        }
    }
}

/// Step list shown while the menu is being built. Finished steps get a
/// check, the current step a spinner, so the wait feels like progress.
struct DiscoveryProgressView: View {
    let restaurantName: String
    let progress: DiscoveryProgress

    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            VStack(spacing: 8) {
                Text(restaurantName)
                    .font(.title2.weight(.bold))
                    .multilineTextAlignment(.center)
                Text("Building the menu")
                    .foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 14) {
                ForEach([DiscoveryStep.findingPages, .readingMenu, .findingPhotos], id: \.self) { step in
                    HStack(spacing: 12) {
                        stepIcon(step)
                            .frame(width: 24)
                        Text(step.title)
                            .foregroundStyle(step <= progress.step ? .primary : .tertiary)
                        Spacer()
                    }
                }
            }
            .padding(20)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 16))
            .padding(.horizontal, 24)
            ProgressView(value: progress.fraction)
                .padding(.horizontal, 48)
            Text("Usually 10 to 30 seconds")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
        .animation(.snappy, value: progress)
    }

    @ViewBuilder
    private func stepIcon(_ step: DiscoveryStep) -> some View {
        if step < progress.step {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
                .transition(.scale.combined(with: .opacity))
        } else if step == progress.step {
            ProgressView().controlSize(.small)
        } else {
            Image(systemName: "circle").foregroundStyle(.tertiary)
        }
    }
}

struct SourcesSheet: View {
    let urls: [String]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(urls, id: \.self) { urlString in
                if let url = URL(string: urlString) {
                    Link(destination: url) {
                        Label(url.host ?? urlString, systemImage: "safari")
                            .badge(url.path.isEmpty || url.path == "/" ? "" : url.path)
                    }
                }
            }
            .navigationTitle("Menu read from")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
        .presentationDetents([.medium])
    }
}
