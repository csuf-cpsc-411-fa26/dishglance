//
//  MenuLineBuilder.swift
//  Dishglance
//
//  Turns the text fragments Vision finds on a photo of a menu board into
//  one line per dish with the dish's price on the same line, so Gemini
//  receives "2 EGGS   7.50" instead of a column of names followed by a
//  column of numbers.
//
//  Sorting fragments by height alone interleaves the columns of a board and
//  separates every dish from its price. Nearest-neighbor pairing is not
//  enough either: on a printed board the price column often sits half a
//  row above or below the names, so the geometrically closest price is the
//  wrong one. A reader resolves that by direction (the top price belongs to
//  the top dish), so for each price column both directions are tried and
//  the one that leaves fewer fragments unpaired wins.
//

import Foundation
import CoreGraphics

enum MenuLineBuilder {
    /// A recognized string and its normalized box (origin at the bottom left, as Vision reports it).
    struct Fragment {
        let text: String
        let box: CGRect
    }

    static func lines(from fragments: [Fragment]) -> [String] {
        let names = fragments.filter { !isPrice($0.text) }
        let prices = fragments.filter { isPrice($0.text) }
        var pricesForName: [Int: [Int]] = [:]
        var usedPrices = Set<Int>()

        for column in priceColumns(prices) {
            let pairs = bestPairing(column: column, names: names, prices: prices)
            for (price, name) in pairs {
                pricesForName[name, default: []].append(price)
                usedPrices.insert(price)
            }
        }

        // A leftover price right next to a paired one is a size option ("3.75 4.00").
        for (index, price) in prices.enumerated() where !usedPrices.contains(index) {
            let neighbor = pricesForName.first { entry in
                entry.value.contains { paired in
                    let box = prices[paired].box
                    let gap = price.box.minX - box.maxX
                    return gap >= -0.005 && gap <= box.height * 2 && abs(price.box.midY - box.midY) <= box.height * 0.6
                }
            }
            if let (name, _) = neighbor {
                pricesForName[name, default: []].append(index)
                usedPrices.insert(index)
            }
        }

        let topFirst = names.indices.sorted { names[$0].box.midY > names[$1].box.midY }
        return topFirst.map { index in
            guard let paired = pricesForName[index] else { return names[index].text }
            let ordered = paired.sorted { prices[$0].box.minX < prices[$1].box.minX }
            return names[index].text + "   " + ordered.map { prices[$0].text }.joined(separator: " ")
        }
    }

    // MARK: - Pairing

    private enum Direction: CaseIterable { case namesBelow, namesAbove }

    /// Price fragments grouped into vertical columns by their left edge, each column top first.
    private static func priceColumns(_ prices: [Fragment]) -> [[Int]] {
        var columns: [(meanX: CGFloat, members: [Int])] = []
        for index in prices.indices.sorted(by: { prices[$0].box.minX < prices[$1].box.minX }) {
            let x = prices[index].box.minX
            if let last = columns.indices.last, x - columns[last].meanX <= 0.06 {
                columns[last].members.append(index)
                let count = CGFloat(columns[last].members.count)
                columns[last].meanX += (x - columns[last].meanX) / count
            } else {
                columns.append((x, [index]))
            }
        }
        return columns.map { column in
            column.members.sorted { prices[$0].box.midY > prices[$1].box.midY }
        }
    }

    /// Pairs the prices of one column with names to their left, trying both
    /// vertical directions and keeping the one with fewer orphans.
    private static func bestPairing(column: [Int], names: [Fragment], prices: [Fragment]) -> [(price: Int, name: Int)] {
        var best: (pairs: [(Int, Int)], orphans: Int, distance: CGFloat)?
        for direction in Direction.allCases {
            var pairs: [(Int, Int)] = []
            var usedNames = Set<Int>()
            var distance: CGFloat = 0
            for price in column {
                let box = prices[price].box
                var candidate: (name: Int, score: CGFloat, dy: CGFloat)?
                for name in names.indices where !usedNames.contains(name) && !endsWithNumber(names[name].text) {
                    let nameBox = names[name].box
                    let gap = box.minX - nameBox.maxX
                    guard gap >= -box.height * 0.5, gap <= 0.35 else { continue }
                    let dy = nameBox.midY - box.midY
                    let window = max(nameBox.height, box.height) * 1.2
                    switch direction {
                    case .namesBelow: guard dy <= 0, -dy <= window else { continue }
                    case .namesAbove: guard dy >= 0, dy <= window else { continue }
                    }
                    // Vertical distance decides within a column. The distance from the
                    // name's left edge only separates columns, and is the same for every
                    // name in a left-aligned column whatever its length.
                    let score = abs(dy) + (box.minX - nameBox.minX) * 0.1
                    if candidate == nil || score < candidate!.score { candidate = (name, score, abs(dy)) }
                }
                if let candidate {
                    pairs.append((price, candidate.name))
                    usedNames.insert(candidate.name)
                    distance += candidate.dy
                }
            }
            let orphanPrices = column.count - pairs.count
            let orphanNames = names.indices.filter { name in
                guard !usedNames.contains(name), !endsWithNumber(names[name].text) else { return false }
                let nameBox = names[name].box
                return column.contains { price in
                    let box = prices[price].box
                    let gap = box.minX - nameBox.maxX
                    return gap >= -box.height * 0.5 && gap <= 0.35 && abs(nameBox.midY - box.midY) <= max(nameBox.height, box.height) * 1.2
                }
            }.count
            // The first and last price of a column nearly always belong to a dish,
            // so leaving either unpaired is a strong sign the direction is wrong.
            let pairedPrices = Set(pairs.map(\.0))
            let endOrphans = [column.first, column.last].compactMap { $0 }.filter { !pairedPrices.contains($0) }.count
            let orphans = orphanPrices + orphanNames + endOrphans
            if best == nil || orphans < best!.orphans || (orphans == best!.orphans && distance < best!.distance) {
                best = (pairs, orphans, distance)
            }
        }
        return best?.pairs ?? []
    }

    // MARK: - Classification

    /// "7.50", "$14", "725", "475-575", "3.75 4.00": digits and price punctuation only.
    static func isPrice(_ text: String) -> Bool {
        let allowed = Set("$0123456789.,-/ ")
        return text.contains(where: \.isNumber) && text.allSatisfy { allowed.contains($0) }
    }

    /// "HASH BROWNS & TOAST 9.50" already carries its price.
    static func endsWithNumber(_ text: String) -> Bool {
        guard let lastWord = text.split(separator: " ").last else { return false }
        return isPrice(String(lastWord))
    }
}
