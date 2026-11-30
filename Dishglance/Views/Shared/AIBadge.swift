//
//  AIBadge.swift
//  Dishglance
//
//  Small sparkles mark placed on the top right corner of any image the
//  Gemini image model generated, so an AI rendering is never mistaken for
//  a photo of the real dish.
//

import SwiftUI

struct AIBadge: View {
    var size: CGFloat = 24

    var body: some View {
        Image(systemName: "sparkles")
            .font(.system(size: size * 0.5, weight: .semibold))
            .foregroundStyle(.primary)
            .frame(width: size, height: size)
            .background(.thinMaterial, in: Circle())
            .accessibilityLabel("AI generated image")
    }
}

extension View {
    /// Overlays the sparkles mark when the dish's picture was generated.
    func aiBadge(for item: MenuItem, size: CGFloat = 24, inset: CGFloat = 8) -> some View {
        overlay(alignment: .topTrailing) {
            if item.imageSource == .generated {
                AIBadge(size: size).padding(inset)
            }
        }
    }
}
