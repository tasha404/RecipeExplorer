import Foundation
import Observation

/// Presentation logic for the recipe details screen.
///
/// The list endpoint already returns the full recipe, so no extra request
/// is needed here. The view model formats values and tracks the
/// "cooking mode" checklist (ingredients gathered / steps done).
@MainActor
@Observable
final class RecipeDetailViewModel {

    struct Stat: Identifiable, Hashable {
        let id: String
        let title: String
        let value: String
        let systemImage: String
    }

    let recipe: Recipe
    private(set) var checkedIngredients: Set<Int> = []
    private(set) var completedSteps: Set<Int> = []

    init(recipe: Recipe) {
        self.recipe = recipe
    }

    // MARK: - Formatted values

    var stats: [Stat] {
        [
            Stat(id: "prep", title: "Prep", value: Self.formatMinutes(recipe.prepTimeMinutes), systemImage: "timer"),
            Stat(id: "cook", title: "Cook", value: Self.formatMinutes(recipe.cookTimeMinutes), systemImage: "flame"),
            Stat(id: "total", title: "Total", value: Self.formatMinutes(recipe.totalTimeMinutes), systemImage: "clock"),
            Stat(id: "servings", title: "Servings", value: "\(recipe.servings)", systemImage: "person.2"),
            Stat(id: "calories", title: "Calories", value: "\(recipe.caloriesPerServing) kcal", systemImage: "bolt.heart"),
            Stat(id: "difficulty", title: "Difficulty", value: recipe.difficulty.isEmpty ? "—" : recipe.difficulty,
                 systemImage: recipe.difficultyLevel?.symbolName ?? "gauge.with.dots.needle.50percent")
        ]
    }

    var subtitle: String {
        [recipe.cuisine, recipe.mealType.joined(separator: " · ")]
            .filter { !$0.isEmpty }
            .joined(separator: " • ")
    }

    var ratingText: String {
        String(format: "%.1f", recipe.rating)
    }

    var reviewText: String {
        recipe.reviewCount == 1 ? "1 review" : "\(recipe.reviewCount) reviews"
    }

    // MARK: - Ingredient checklist

    var ingredientProgressText: String {
        "\(checkedIngredients.count) of \(recipe.ingredients.count) ready"
    }

    var allIngredientsChecked: Bool {
        !recipe.ingredients.isEmpty && checkedIngredients.count == recipe.ingredients.count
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

    // MARK: - Step checklist

    var stepProgressText: String {
        "\(completedSteps.count) of \(recipe.instructions.count) done"
    }

    func isStepCompleted(_ index: Int) -> Bool {
        completedSteps.contains(index)
    }

    func toggleStep(_ index: Int) {
        if completedSteps.contains(index) {
            completedSteps.remove(index)
        } else {
            completedSteps.insert(index)
        }
    }

    func resetProgress() {
        checkedIngredients.removeAll()
        completedSteps.removeAll()
    }

    var hasProgress: Bool {
        !checkedIngredients.isEmpty || !completedSteps.isEmpty
    }

    // MARK: - Sharing

    /// Plain-text version of the recipe for the share sheet.
    var shareText: String {
        var lines: [String] = [recipe.name]
        if !subtitle.isEmpty { lines.append(subtitle) }
        lines.append("Serves \(recipe.servings) • \(Self.formatMinutes(recipe.totalTimeMinutes)) • \(recipe.difficulty)")
        lines.append("")
        lines.append("Ingredients")
        lines.append(contentsOf: recipe.ingredients.map { "• \($0)" })
        lines.append("")
        lines.append("Instructions")
        lines.append(contentsOf: recipe.instructions.enumerated().map { "\($0.offset + 1). \($0.element)" })
        return lines.joined(separator: "\n")
    }

    // MARK: - Helpers

    static func formatMinutes(_ minutes: Int) -> String {
        guard minutes > 0 else { return "—" }
        let hours = minutes / 60
        let remainder = minutes % 60
        switch (hours, remainder) {
        case (0, _): return "\(minutes) min"
        case (_, 0): return "\(hours) h"
        default: return "\(hours) h \(remainder) min"
        }
    }
}
