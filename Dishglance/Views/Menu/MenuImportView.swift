//
//  MenuImportView.swift
//  Dishglance
//
//  Fallback when a menu is not online: photograph the printed menu (or
//  pick a photo), Vision reads the text, Gemini structures it, and every
//  dish still gets a picture. Pasting text works too.
//

import SwiftUI
import SwiftData
import PhotosUI

struct MenuImportView: View {
    @State private var viewModel: MenuImportViewModel
    @State private var builtMenu: MenuResult?
    @State private var showError = false
    @State private var showCamera = false
    @State private var pickedPhoto: PhotosPickerItem?
    @FocusState private var editorFocused: Bool
    @Environment(\.modelContext) private var modelContext

    init(restaurant: Restaurant?) {
        _viewModel = State(initialValue: MenuImportViewModel(restaurant: restaurant))
    }

    var body: some View {
        Form {
            if viewModel.restaurant == nil {
                Section("Restaurant") {
                    TextField("Restaurant name", text: $viewModel.restaurantName)
                        .textInputAutocapitalization(.words)
                }
            } else {
                Section {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(viewModel.restaurantName).font(.headline)
                        if let address = viewModel.restaurant?.address, !address.isEmpty {
                            Text(address).font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Section {
                if let image = viewModel.scannedImage {
                    HStack(spacing: 12) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 72, height: 72)
                            .clipShape(.rect(cornerRadius: 10))
                            .accessibilityLabel("Scanned menu photo")
                        if viewModel.isScanning {
                            HStack(spacing: 8) {
                                ProgressView().controlSize(.small)
                                Text("Reading the text…")
                            }
                            .foregroundStyle(.secondary)
                        } else if let error = viewModel.scanError {
                            Text(error).font(.footnote).foregroundStyle(.red)
                        } else {
                            Text("Text added below. Check it, then build the menu.")
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                }
                if CameraPicker.isAvailable {
                    Button("Take a photo of the menu", systemImage: "camera") { showCamera = true }
                }
                PhotosPicker(selection: $pickedPhoto, matching: .images) {
                    Label("Choose a photo", systemImage: "photo.on.rectangle")
                }
            } header: {
                Text("Scan the printed menu")
            } footer: {
                Text("Hold the camera straight above the page. One page at a time works best.")
            }
            .disabled(viewModel.isScanning || viewModel.state.isLoading)

            Section {
                TextEditor(text: $viewModel.menuText)
                    .frame(minHeight: 160)
                    .font(.callout.monospaced())
                    .focused($editorFocused)
                    .accessibilityLabel("Menu text")
                    .overlay(alignment: .topLeading) {
                        if viewModel.menuText.isEmpty {
                            Text("Or paste the menu text here…")
                                .foregroundStyle(.tertiary)
                                .padding(.top, 8)
                                .padding(.leading, 5)
                                .allowsHitTesting(false)
                        }
                    }
            } header: {
                Text("Menu text")
            }

            Section {
                Button {
                    editorFocused = false
                    Task { await build() }
                } label: {
                    HStack {
                        Spacer()
                        if viewModel.state.isLoading {
                            ProgressView().padding(.trailing, 6)
                            Text("Building the menu…")
                        } else {
                            Label("Build menu with photos", systemImage: "sparkles")
                        }
                        Spacer()
                    }
                    .font(.headline)
                    .frame(minHeight: 32)
                }
                .disabled(!viewModel.canBuild)

                Button("Use sample menu", systemImage: "doc.text") {
                    withAnimation { viewModel.useSampleMenu() }
                }
                .disabled(viewModel.state.isLoading)
            }
        }
        .navigationTitle("Scan a menu")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $builtMenu) { menu in
            MenuScreen(source: .menu(menu))
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { image in Task { await viewModel.scan(image) } }
                .ignoresSafeArea()
        }
        .onChange(of: pickedPhoto) { _, newValue in
            guard let newValue else { return }
            Task {
                if let data = try? await newValue.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    await viewModel.scan(image)
                }
                pickedPhoto = nil
            }
        }
        .sensoryFeedback(.success, trigger: builtMenu) { _, new in new != nil }
        .sensoryFeedback(.error, trigger: showError) { old, new in !old && new }
        .sensoryFeedback(.success, trigger: viewModel.isScanning) { old, new in old && !new && viewModel.scanError == nil }
        .alert("Couldn't build the menu", isPresented: $showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.state.errorMessage ?? "Something went wrong. Your text is still here, so you can try again.")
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
        MenuImportView(restaurant: nil)
    }
    .environment(APILog.shared)
    .modelContainer(for: [SavedMenu.self, FavoriteDish.self], inMemory: true)
}
