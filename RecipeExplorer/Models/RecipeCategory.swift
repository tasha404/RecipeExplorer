import Foundation

enum RecipeCategory: String, CaseIterable, Identifiable, Sendable {
    case appetizers
    case mainDishes
    case desserts
    case drinks

    var id: String { rawValue }

    var title: String {
        switch self {
        case .appetizers: return "Appetizers"
        case .mainDishes: return "Main Dishes"
        case .desserts: return "Desserts"
        case .drinks: return "Drinks"
        }
    }

    init(mealTypes: [String]) {
        let types = Set(mealTypes.map { $0.trimmingCharacters(in: .whitespaces).lowercased() })

        if types.contains("beverage") {
            self = .drinks
        } else if types.contains("dessert") {
            self = .desserts
        } else if types.contains("appetizer") {
            self = .appetizers
        } else if !types.isDisjoint(with: ["breakfast", "lunch", "dinner"]) {
            self = .mainDishes
        } else if !types.isDisjoint(with: ["snack", "snacks", "side dish"]) {
            self = .appetizers
        } else {
            self = .mainDishes
        }
    }
}

