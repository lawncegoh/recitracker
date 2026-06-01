import Foundation

enum QuantityUnit: String, CaseIterable, Identifiable, Codable {
    case grams = "g"
    case milliliters = "ml"
    case count = "count"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .grams:
            return "g"
        case .milliliters:
            return "ml"
        case .count:
            return "count"
        }
    }
}

enum MacroBasisUnit: String, CaseIterable, Identifiable, Codable {
    case grams = "g"
    case milliliters = "ml"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .grams:
            return "per 100 g"
        case .milliliters:
            return "per 100 ml"
        }
    }
}

extension Double {
    var cleanAmount: String {
        if rounded() == self {
            return formatted(.number.precision(.fractionLength(0)))
        }

        return formatted(.number.precision(.fractionLength(0...1)))
    }
}
