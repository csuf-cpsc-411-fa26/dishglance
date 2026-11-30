//
//  MenuScanService.swift
//  Dishglance
//
//  Reads the text off a photo of a printed menu with Apple's Vision
//  framework (on device, no network). Gemini then structures the text.
//

import Foundation
import UIKit
import Vision

struct MenuScanService {
    enum ScanError: LocalizedError {
        case noText
        var errorDescription: String? { "No readable text was found in that photo. Try a sharper, closer shot of the menu." }
    }

    /// Recognized lines, top to bottom, joined with newlines.
    func recognizeText(in image: UIImage) async throws -> String {
        guard let cgImage = image.cgImage else { throw ScanError.noText }
        let orientation = CGImagePropertyOrientation(image.imageOrientation)
        let lines: [String] = try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error { continuation.resume(throwing: error); return }
                let observations = (request.results as? [VNRecognizedTextObservation]) ?? []
                continuation.resume(returning: Self.lines(from: observations))
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation)
            DispatchQueue.global(qos: .userInitiated).async {
                do { try handler.perform([request]) } catch { continuation.resume(throwing: error) }
            }
        }
        let text = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.count >= 20 else { throw ScanError.noText }
        return text
    }

    /// Hands the fragments to MenuLineBuilder, which keeps each dish and its price on one line.
    static func lines(from observations: [VNRecognizedTextObservation]) -> [String] {
        let fragments = observations.compactMap { observation -> MenuLineBuilder.Fragment? in
            guard let text = observation.topCandidates(1).first?.string.trimmingCharacters(in: .whitespaces),
                  !text.isEmpty else { return nil }
            return MenuLineBuilder.Fragment(text: text, box: observation.boundingBox)
        }
        return MenuLineBuilder.lines(from: fragments)
    }
}

private extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .down: self = .down
        case .left: self = .left
        case .right: self = .right
        case .upMirrored: self = .upMirrored
        case .downMirrored: self = .downMirrored
        case .leftMirrored: self = .leftMirrored
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
