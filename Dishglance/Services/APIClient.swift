//
//  APIClient.swift
//  Dishglance
//
//  The single place the app talks to the network. Every request is timed
//  and recorded in APILog with secrets masked.
//

import Foundation

struct APIRequest {
    let service: String
    let method: HTTPMethod
    let url: URL
    var headers: [String: String] = [:]
    var body: Data? = nil
    /// Header names whose values must never be shown (e.g. API keys).
    var secretHeaders: Set<String> = []
    /// Query parameters whose values must never be shown.
    var secretQueryItems: Set<String> = []
}

enum APIError: LocalizedError {
    case missingKey(String)
    case badStatus(Int, String)
    case emptyResponse
    case decoding(String)
    case network(String)

    var errorDescription: String? {
        switch self {
        case .missingKey(let service):
            return "Add your \(service) API key in Secrets.swift."
        case .badStatus(let code, let message):
            return "Server returned \(code): \(message)"
        case .emptyResponse:
            return "The server returned an empty response."
        case .decoding(let detail):
            return "Couldn't read the response. \(detail)"
        case .network(let detail):
            return "Network error: \(detail)"
        }
    }
}

@MainActor
struct APIClient {
    var session: URLSession = .shared
    var log: APILog = .shared

    /// Sends the request and returns the raw body for 2xx responses.
    func send(_ request: APIRequest) async throws -> Data {
        var urlRequest = URLRequest(url: request.url)
        urlRequest.httpMethod = request.method.rawValue
        urlRequest.timeoutInterval = 60
        urlRequest.httpBody = request.body
        for (name, value) in request.headers {
            urlRequest.setValue(value, forHTTPHeaderField: name)
        }

        let start = Date()
        do {
            let (data, response) = try await session.data(for: urlRequest)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            record(request, status: status, data: data, start: start, error: nil)

            guard (200..<300).contains(status) else {
                throw APIError.badStatus(status, Self.errorMessage(from: data))
            }
            guard !data.isEmpty else { throw APIError.emptyResponse }
            return data
        } catch let error as APIError {
            throw error
        } catch {
            // A request cancelled because the user left the screen is not a
            // failure, so keep it out of the console.
            if (error as? URLError)?.code == .cancelled || error is CancellationError {
                throw APIError.network("Cancelled")
            }
            record(request, status: nil, data: Data(), start: start, error: error.localizedDescription)
            throw APIError.network(error.localizedDescription)
        }
    }

    /// Sends the request and decodes the JSON body into `T`.
    func send<T: Decodable>(_ request: APIRequest, decoding type: T.Type) async throws -> T {
        let data = try await send(request)
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw APIError.decoding(error.localizedDescription)
        }
    }

    // MARK: - Logging

    private func record(_ request: APIRequest, status: Int?, data: Data, start: Date, error: String?) {
        let maskedHeaders = request.headers.reduce(into: [String: String]()) { result, pair in
            result[pair.key] = request.secretHeaders.contains(pair.key) ? "••••••" : pair.value
        }
        let entry = APILogEntry(
            id: UUID(),
            date: start,
            service: request.service,
            method: request.method,
            displayURL: Self.maskedURL(request.url, secrets: request.secretQueryItems),
            displayHeaders: maskedHeaders,
            requestBody: request.body.map { JSONFormatting.pretty($0) },
            statusCode: status,
            durationMs: Int(Date().timeIntervalSince(start) * 1000),
            responseBody: JSONFormatting.pretty(data),
            errorMessage: error
        )
        log.record(entry)
    }

    private static func maskedURL(_ url: URL, secrets: Set<String>) -> String {
        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return url.absoluteString
        }
        components.queryItems = components.queryItems?.map { item in
            secrets.contains(item.name) ? URLQueryItem(name: item.name, value: "••••••") : item
        }
        return components.string ?? url.absoluteString
    }

    /// Both Gemini and USDA wrap errors as `{ "error": { "message": ... } }`.
    /// Only the message is decoded because the `code` field is an Int for
    /// Gemini but a String (e.g. "OVER_RATE_LIMIT") for USDA.
    private struct ErrorEnvelope: Decodable {
        let error: Detail
        struct Detail: Decodable { let message: String }
    }

    private static func errorMessage(from data: Data) -> String {
        if let envelope = try? JSONDecoder().decode(ErrorEnvelope.self, from: data) {
            return envelope.error.message
        }
        let text = String(data: data, encoding: .utf8) ?? ""
        return text.isEmpty ? "No details" : String(text.prefix(300))
    }
}
