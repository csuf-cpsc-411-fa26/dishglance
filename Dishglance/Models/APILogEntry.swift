//
//  APILogEntry.swift
//  Dishglance
//
//  One recorded network request, shown in Settings > API Console.
//  Keys are masked before anything is stored here.
//

import Foundation

enum HTTPMethod: String {
    case get = "GET"
    case post = "POST"
}

struct APILogEntry: Identifiable, Hashable {
    let id: UUID
    let date: Date
    let service: String
    let method: HTTPMethod
    let displayURL: String          // API key masked
    let displayHeaders: [String: String]
    let requestBody: String?
    let statusCode: Int?
    let durationMs: Int
    let responseBody: String
    let errorMessage: String?

    var succeeded: Bool {
        guard let statusCode else { return false }
        return (200..<300).contains(statusCode)
    }
}
