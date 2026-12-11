import Foundation
import Observation

@MainActor
@Observable
final class RecipeDetailViewModel {

    struct DetailRow: Identifiable, Hashable {
        let title: String
        let value: String

        var id: String { title }
    }

    let recipe: Recipe
    private(set) var checkedIngredients: Set<Int> = []

    init(recipe: Recipe) {
        self.recipe = recipe
    }

    var subtitle: String {
        [recipe.cuisine, recipe.category.title]
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }

    var detailRows: [DetailRow] {
        var rows: [DetailRow] = []
        if !recipe.difficulty.isEmpty {
            rows.append(DetailRow(title: "Difficulty", value: recipe.difficulty))
        }
        rows.append(DetailRow(title: "Prep time", value: Self.formatMinutes(recipe.prepTimeMinutes)))
        rows.append(DetailRow(title: "Cook time", value: Self.formatMinutes(recipe.cookTimeMinutes)))
        rows.append(DetailRow(title: "Total time", value: Self.formatMinutes(recipe.totalTimeMinutes)))
        if recipe.servings > 0 {
            rows.append(DetailRow(title: "Servings", value: "\(recipe.servings)"))
        }
        if recipe.caloriesPerServing > 0 {
            rows.append(DetailRow(title: "Calories", value: "\(recipe.caloriesPerServing) kcal per serving"))
        }
        rows.append(DetailRow(title: "Rating", value: ratingText))
        if !recipe.mealType.isEmpty {
            rows.append(DetailRow(title: "Meal", value: recipe.mealType.joined(separator: ", ")))
        }
        if !recipe.tags.isEmpty {
            rows.append(DetailRow(title: "Tags", value: recipe.tags.joined(separator: ", ")))
        }
        return rows
    }

    var ratingText: String {
        let reviews = recipe.reviewCount == 1 ? "1 review" : "\(recipe.reviewCount) reviews"
        return String(format: "%.1f", recipe.rating) + " (\(reviews))"
    }

    func isIngredientChecked(_ index: Int) -> Bool {
        checkedIngredients.contains(index)
    }

    func toggleIngredient(_ index: Int) {
        if checkedIngredients.contains(index) {
            checkedIngredients.remove(index)
        } else {
            checkedIngredients.insert(index)
        }
    }

    var shareText: String {
        var lines: [String] = [recipe.name]
        if !subtitle.isEmpty { lines.append(subtitle) }
        lines.append("Serves \(recipe.servings) · \(Self.formatMinutes(recipe.totalTimeMinutes))")
        lines.append("")
        lines.append("Ingredients")
        lines.append(contentsOf: recipe.ingredients.map { "- \($0)" })
        lines.append("")
        lines.append("Instructions")
        lines.append(contentsOf: recipe.instructions.enumerated().map { "\($0.offset + 1). \($0.element)" })
        return lines.joined(separator: "\n")
    }

    static func formatMinutes(_ minutes: Int) -> String {
        guard minutes > 0 else { return "-" }
        let hours = minutes / 60
        let remainder = minutes % 60
        switch (hours, remainder) {
        case (0, _): return "\(minutes) min"
        case (_, 0): return "\(hours) h"
        default: return "\(hours) h \(remainder) min"
        }
    }
}
