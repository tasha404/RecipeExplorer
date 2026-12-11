#if DEBUG
import Foundation

/// Sample data for SwiftUI previews (excluded from Release builds).
enum PreviewData {
    static let recipes: [Recipe] = [
        Recipe(
            id: 1,
            name: "Classic Margherita Pizza",
            ingredients: [
                "Pizza dough", "Tomato sauce", "Fresh mozzarella cheese",
                "Fresh basil leaves", "Olive oil", "Salt and pepper to taste"
            ],
            instructions: [
                "Preheat the oven to 475°F (245°C).",
                "Roll out the pizza dough and spread tomato sauce evenly.",
                "Top with slices of fresh mozzarella and fresh basil leaves.",
                "Drizzle with olive oil and season with salt and pepper.",
                "Bake for 12-15 minutes or until the crust is golden brown.",
                "Slice and serve hot."
            ],
            prepTimeMinutes: 20,
            cookTimeMinutes: 15,
            servings: 4,
            difficulty: "Easy",
            cuisine: "Italian",
            caloriesPerServing: 300,
            tags: ["Pizza", "Italian"],
            image: "https://cdn.dummyjson.com/recipe-images/1.webp",
            rating: 4.6,
            reviewCount: 98,
            mealType: ["Dinner"]
        ),
        Recipe(
            id: 2,
            name: "Vegetarian Stir-Fry",
            ingredients: [
                "Tofu, cubed", "Broccoli florets", "Carrots, sliced", "Bell peppers, sliced",
                "Soy sauce", "Ginger, minced", "Garlic, minced", "Sesame oil", "Cooked rice for serving"
            ],
            instructions: [
                "In a wok, heat sesame oil over medium-high heat.",
                "Add minced ginger and garlic, sauté until fragrant.",
                "Add cubed tofu and stir-fry until golden brown.",
                "Add broccoli, carrots, and bell peppers. Cook until vegetables are tender.",
                "Pour soy sauce over the mixture and toss to combine.",
                "Serve over cooked rice."
            ],
            prepTimeMinutes: 15,
            cookTimeMinutes: 20,
            servings: 3,
            difficulty: "Medium",
            cuisine: "Asian",
            caloriesPerServing: 250,
            tags: ["Vegetarian", "Stir-fry", "Asian"],
            image: "https://cdn.dummyjson.com/recipe-images/2.webp",
            rating: 4.7,
            reviewCount: 26,
            mealType: ["Lunch"]
        )
    ]
}

/// Offline service for previews.
struct PreviewRecipeService: RecipeServiceProtocol {
    var failing = false

    func fetchRecipes(limit: Int, skip: Int) async throws -> RecipePage {
        if failing { throw APIError.network(URLError(.notConnectedToInternet)) }
        let page = Array(PreviewData.recipes.dropFirst(skip).prefix(limit))
        return RecipePage(recipes: page, total: PreviewData.recipes.count, skip: skip, limit: limit)
    }

    func searchRecipes(query: String, limit: Int, skip: Int) async throws -> RecipePage {
        if failing { throw APIError.network(URLError(.notConnectedToInternet)) }
        let matches = PreviewData.recipes.filter { $0.name.localizedCaseInsensitiveContains(query) }
        let page = Array(matches.dropFirst(skip).prefix(limit))
        return RecipePage(recipes: page, total: matches.count, skip: skip, limit: limit)
    }
}
#endif
