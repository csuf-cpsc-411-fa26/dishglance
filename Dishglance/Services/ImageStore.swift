//
//  ImageStore.swift
//  Dishglance
//
//  Downloads and caches dish photos on disk (Caches/DishImages) and in
//  memory, so a menu opens with its pictures even offline and no photo is
//  fetched or generated twice.
//

import Foundation
import UIKit

@MainActor
final class ImageStore {
    static let shared = ImageStore()

    private let memory = NSCache<NSString, UIImage>()
    private let directory: URL
    private var inFlight: [String: Task<UIImage?, Never>] = [:]

    private init() {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        directory = caches.appendingPathComponent("DishImages", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        memory.countLimit = 300
    }

    func fileURL(for fileName: String) -> URL {
        directory.appendingPathComponent(fileName)
    }

    /// True when the dish has a photo file on disk (or in memory).
    func hasImage(for item: MenuItem) -> Bool {
        guard let file = item.localImageFile else { return false }
        return memory.object(forKey: file as NSString) != nil || FileManager.default.fileExists(atPath: fileURL(for: file).path)
    }

    /// Cached image for a dish, loading from disk if needed.
    func image(for item: MenuItem) -> UIImage? {
        guard let file = item.localImageFile else { return nil }
        if let cached = memory.object(forKey: file as NSString) { return cached }
        guard let image = UIImage(contentsOfFile: fileURL(for: file).path) else { return nil }
        memory.setObject(image, forKey: file as NSString)
        return image
    }

    /// Saves image bytes for a dish and returns the file name to store on the item.
    @discardableResult
    func save(_ data: Data, for id: UUID) throws -> String {
        guard let image = UIImage(data: data) else { throw APIError.decoding("Not an image") }
        let file = "\(id.uuidString).jpg"
        let jpeg = Self.downscaled(image, maxSide: 1024).jpegData(compressionQuality: 0.85) ?? data
        try jpeg.write(to: fileURL(for: file), options: .atomic)
        memory.setObject(image, forKey: file as NSString)
        return file
    }

    /// Downloads an image and checks it is really a usable picture.
    func download(_ url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue("Mozilla/5.0 (iPhone) Dishglance/1.0", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else { throw APIError.badStatus(status, "Image download failed") }
        guard let image = UIImage(data: data), image.size.width >= 120, image.size.height >= 120 else {
            throw APIError.decoding("Image too small or unreadable")
        }
        return data
    }

    func removeAll() {
        memory.removeAllObjects()
        try? FileManager.default.removeItem(at: directory)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    private static func downscaled(_ image: UIImage, maxSide: CGFloat) -> UIImage {
        let longest = max(image.size.width, image.size.height)
        guard longest > maxSide else { return image }
        let scale = maxSide / longest
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        return UIGraphicsImageRenderer(size: size).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
    }
}
