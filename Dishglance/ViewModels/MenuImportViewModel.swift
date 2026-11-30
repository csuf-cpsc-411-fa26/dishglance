//
//  MenuImportViewModel.swift
//  Dishglance
//
//  State for scanning a printed menu (camera or photo library, read with
//  Vision OCR) or pasting menu text, then turning it into a menu with
//  Gemini and saving it with SwiftData.
//

import Foundation
import Observation
import SwiftData
import UIKit

@MainActor
@Observable
final class MenuImportViewModel {
    let restaurant: Restaurant?
    var restaurantName: String
    var menuText = ""
    private(set) var scannedImage: UIImage?
    private(set) var isScanning = false
    private(set) var scanError: String?
    private(set) var state: LoadState<MenuResult> = .idle

    private let gemini = GeminiService()
    private let scanner = MenuScanService()

    init(restaurant: Restaurant?) {
        self.restaurant = restaurant
        self.restaurantName = restaurant?.name ?? ""
    }

    var canBuild: Bool {
        !menuText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !restaurantName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !state.isLoading && !isScanning
    }

    /// Reads the text off a menu photo and appends it to the text box.
    func scan(_ image: UIImage) async {
        scannedImage = image
        isScanning = true
        scanError = nil
        do {
            let text = try await scanner.recognizeText(in: image)
            menuText = menuText.isEmpty ? text : menuText + "\n\n" + text
        } catch {
            scanError = error.localizedDescription
        }
        isScanning = false
    }

    func useSampleMenu() {
        if restaurantName.isEmpty { restaurantName = SampleMenu.restaurantName }
        menuText = SampleMenu.text
    }

    /// Calls Gemini, saves the result on the device, and returns it for navigation.
    func buildMenu(context: ModelContext) async -> MenuResult? {
        state = .loading
        do {
            var result = try await gemini.parseMenu(text: menuText, restaurantName: restaurantName)
            guard !result.items.isEmpty else {
                state = .failed("No dishes were found in that text. Try a clearer photo or paste more of the menu.")
                return nil
            }
            result.restaurantName = restaurantName
            result.restaurantAddress = restaurant?.address ?? ""
            result.restaurantWebsite = restaurant?.website?.absoluteString
            result.restaurantPhone = restaurant?.phone
            result.origin = scannedImage == nil ? .pasted : .scan
            context.insert(SavedMenu(menu: result))
            try? context.save()
            state = .loaded(result)
            return result
        } catch {
            state = .failed(error.localizedDescription)
            return nil
        }
    }
}
