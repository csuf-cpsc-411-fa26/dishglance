//
//  MenuImportView.swift
//  Dishglance
//
//  Screen 2: paste a restaurant's menu text, then Gemini turns it into a
//  visual menu. (Camera scanning and website import come in a later build.)
//

import SwiftUI
import SwiftData

struct MenuImportView: View {
    @State private var viewModel: MenuImportViewModel
    @State private var builtMenu: MenuResult?
    @State private var showError = false
    @FocusState private var editorFocused: Bool
    @Environment(\.modelContext) private var modelContext

    init(restaurant: Restaurant) {
        _viewModel = State(initialValue: MenuImportViewModel(restaurant: restaurant))
    }

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(viewModel.restaurant.name)
                        .font(.title3.weight(.semibold))
                    if !viewModel.restaurant.address.isEmpty {
                        Text(viewModel.restaurant.address)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    if let website = viewModel.restaurant.website {
                        Link(destination: website) {
                            Label("Open website menu", systemImage: "safari")
                                .font(.footnote)
                        }
                        .padding(.top, 4)
                    }
                }
                .padding(.vertical, 4)
            }

            Section {
                TextEditor(text: $viewModel.menuText)
                    .frame(minHeight: 220)
                    .font(.callout.monospaced())
                    .focused($editorFocused)
                    .overlay(alignment: .topLeading) {
                        if viewModel.menuText.isEmpty {
                            Text("Paste the menu text here…")
                                .foregroundStyle(.tertiary)
                                .padding(.top, 8)
                                .padding(.leading, 5)
                                .allowsHitTesting(false)
                        }
                    }
            } header: {
                Text("Menu text")
            } footer: {
                Text("Copy the menu from the restaurant's website, or try the sample menu.")
            }

            Section {
                Button {
                    editorFocused = false
                    Task { await build() }
                } label: {
                    HStack {
                        Spacer()
                        if viewModel.state.isLoading {
                            ProgressView()
                                .padding(.trailing, 6)
                            Text("Reading the menu…")
                        } else {
                            Label("Build visual menu", systemImage: "sparkles")
                        }
                        Spacer()
                    }
                    .font(.headline)
                }
                .disabled(!viewModel.canBuild)

                Button("Use sample menu", systemImage: "doc.text") {
                    withAnimation { viewModel.useSampleMenu() }
                }
                .disabled(viewModel.state.isLoading)
            }
        }
        .navigationTitle("Import Menu")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $builtMenu) { menu in
            MenuView(menu: menu)
        }
        .alert("Couldn't build the menu", isPresented: $showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.state.errorMessage ?? "Something went wrong.")
        }
    }

    private func build() async {
        if let menu = await viewModel.buildMenu(context: modelContext) {
            builtMenu = menu
        } else {
            showError = true
        }
    }
}

#Preview {
    NavigationStack {
        MenuImportView(restaurant: Restaurant(
            name: SampleMenu.restaurantName,
            address: "123 Harbor Blvd, Newport Beach, CA",
            latitude: 33.6,
            longitude: -117.9
        ))
    }
    .environment(APILog.shared)
    .modelContainer(for: SavedMenu.self, inMemory: true)
}
