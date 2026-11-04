//
//  APILogDetailView.swift
//  Dishglance
//
//  Full detail of one API call: method, endpoint URL, headers (keys masked),
//  request body, status code and the formatted JSON response.
//

import SwiftUI

struct APILogDetailView: View {
    let entry: APILogEntry

    var body: some View {
        List {
            Section("Request") {
                HStack {
                    MethodBadge(method: entry.method)
                    Text(entry.service).font(.subheadline.weight(.medium))
                }
                Text(entry.displayURL)
                    .font(.footnote.monospaced())
                    .textSelection(.enabled)
                ForEach(entry.displayHeaders.sorted(by: { $0.key < $1.key }), id: \.key) { header in
                    LabeledContent(header.key) {
                        Text(header.value).font(.footnote.monospaced())
                    }
                    .font(.footnote)
                }
            }

            if let requestBody = entry.requestBody, !requestBody.isEmpty {
                Section("Request body") {
                    CodeBlock(text: requestBody, maxLines: 18)
                }
            }

            Section("Response") {
                LabeledContent("Status") {
                    StatusBadge(entry: entry)
                }
                LabeledContent("Time", value: "\(entry.durationMs) ms")
                if let error = entry.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }

            Section("Response body") {
                CodeBlock(text: entry.responseBody.isEmpty ? "(empty)" : entry.responseBody, maxLines: nil)
            }
        }
        .navigationTitle("\(entry.method.rawValue) \(entry.service)")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct CodeBlock: View {
    let text: String
    let maxLines: Int?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            Text(text)
                .font(.caption.monospaced())
                .lineLimit(maxLines)
                .textSelection(.enabled)
                .fixedSize(horizontal: true, vertical: false)
                .padding(.vertical, 4)
        }
    }
}
