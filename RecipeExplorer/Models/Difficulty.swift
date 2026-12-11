import Foundation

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

    static func sortIndex(for value: String) -> Int {
        guard let level = Difficulty(apiValue: value),
              let index = allCases.firstIndex(of: level) else {
            return allCases.count
        }
        return index
    }
}
