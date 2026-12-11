import Foundation
@testable import RecipeExplorer

/// Test double that serves recipes from memory and records every request.
final class MockRecipeService: RecipeServiceProtocol, @unchecked Sendable {

    enum Call: Equatable {
        case list(limit: Int, skip: Int)
        case search(query: String, limit: Int, skip: Int)
    }

    private let lock = NSLock()
    private var _calls: [Call] = []
    var calls: [Call] { lock.withLock { _calls } }

    /// All recipes the "server" knows about.
    var allRecipes: [Recipe]
    /// When set, every request throws this error.
    var error: Error?

    init(recipes: [Recipe] = MockRecipeService.makeRecipes(count: 25), error: Error? = nil) {
        self.allRecipes = recipes
        self.error = error
    }

    func fetchRecipes(limit: Int, skip: Int) async throws -> RecipePage {
        lock.withLock { _calls.append(.list(limit: limit, skip: skip)) }
        if let error { throw error }
        return page(from: allRecipes, limit: limit, skip: skip)
    }

    func searchRecipes(query: String, limit: Int, skip: Int) async throws -> RecipePage {
        lock.withLock { _calls.append(.search(query: query, limit: limit, skip: skip)) }
        if let error { throw error }
        let matches = allRecipes.filter { $0.name.localizedCaseInsensitiveContains(query) }
        return page(from: matches, limit: limit, skip: skip)
    }

    private func page(from recipes: [Recipe], limit: Int, skip: Int) -> RecipePage {
        let slice = Array(recipes.dropFirst(skip).prefix(limit))
        return RecipePage(recipes: slice, total: recipes.count, skip: skip, limit: limit)
    }

    // MARK: - Fixtures

    /// Recipes named "Recipe 1…n", cycling Easy / Medium / Hard,
    /// with every 5th one called "Pizza n" for search tests.
    static func makeRecipes(count: Int) -> [Recipe] {
        let difficulties = ["Easy", "Medium", "Hard"]
        return (1...count).map { id in
            makeRecipe(
                id: id,
                name: id % 5 == 0 ? "Pizza \(id)" : "Recipe \(id)",
                difficulty: difficulties[(id - 1) % difficulties.count]
            )
        }
    }

    static func makeRecipe(id: Int, name: String, difficulty: String = "Easy") -> Recipe {
        Recipe(
            id: id,
            name: name,
            ingredients: ["Ingredient A", "Ingredient B"],
            instructions: ["Step 1", "Step 2"],
            prepTimeMinutes: 10,
            cookTimeMinutes: 20,
            servings: 2,
            difficulty: difficulty,
            cuisine: "Test",
            caloriesPerServing: 100,
            tags: ["Tag"],
            image: "https://example.com/\(id).webp",
            rating: 4.5,
            reviewCount: 10,
            mealType: ["Dinner"]
        )
    }
}
