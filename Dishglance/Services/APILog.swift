//
//  APILog.swift
//  Dishglance
//
//  Keeps the most recent API calls in memory so the API Console screen can
//  show the method, endpoint, status and raw response of each request.
//

import Foundation
import Observation

@MainActor
@Observable
final class APILog {
    static let shared = APILog()

    private(set) var entries: [APILogEntry] = []
    private let maxEntries = 50

    func record(_ entry: APILogEntry) {
        entries.insert(entry, at: 0)
        if entries.count > maxEntries {
            entries.removeLast(entries.count - maxEntries)
        }
    }

    func clear() {
        entries.removeAll()
    }
}
