import SwiftUI

/// Known difficulty levels. The API returns these as plain strings
/// ("Easy", "Medium"), so the raw string is kept on `Recipe` and this enum
/// is only used for ordering and styling.
enum Difficulty: String, CaseIterable, Sendable {
    case easy = "Easy"
    case medium = "Medium"
    case hard = "Hard"

    init?(apiValue: String) {
        let normalized = apiValue.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard let match = Difficulty.allCases.first(where: { $0.rawValue.lowercased() == normalized }) else {
            return nil
        }
        self = match
    }

    var color: Color {
        switch self {
        case .easy: return .green
        case .medium: return .orange
        case .hard: return .red
        }
    }

    var symbolName: String {
        switch self {
        case .easy: return "gauge.with.dots.needle.0percent"
        case .medium: return "gauge.with.dots.needle.50percent"
        case .hard: return "gauge.with.dots.needle.100percent"
        }
    }

    /// Sort key so filter chips always read Easy → Medium → Hard,
    /// with any unknown values placed after them.
    static func sortIndex(for value: String) -> Int {
        guard let level = Difficulty(apiValue: value),
              let index = allCases.firstIndex(of: level) else {
            return allCases.count
        }
        return index
    }
}
