//
//  DiscoveryProgress.swift
//  Dishglance
//
//  The visible steps of building a menu, so the loading screen can show
//  real progress instead of a bare spinner.
//

import Foundation

enum DiscoveryStep: Int, CaseIterable, Comparable {
    case findingPages = 0
    case readingMenu
    case findingPhotos
    case done

    static func < (lhs: DiscoveryStep, rhs: DiscoveryStep) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var title: String {
        switch self {
        case .findingPages: return "Finding the menu online"
        case .readingMenu: return "Reading the dishes"
        case .findingPhotos: return "Finding a photo for every dish"
        case .done: return "Menu ready"
        }
    }

    var symbol: String {
        switch self {
        case .findingPages: return "globe"
        case .readingMenu: return "doc.text.magnifyingglass"
        case .findingPhotos: return "photo.on.rectangle"
        case .done: return "checkmark.circle.fill"
        }
    }
}

struct DiscoveryProgress: Equatable {
    var step: DiscoveryStep = .findingPages
    var photosDone = 0
    var photosTotal = 0

    var fraction: Double {
        switch step {
        case .findingPages: return 0.1
        case .readingMenu: return 0.35
        case .findingPhotos:
            guard photosTotal > 0 else { return 0.5 }
            return 0.5 + 0.5 * Double(photosDone) / Double(photosTotal)
        case .done: return 1
        }
    }
}
