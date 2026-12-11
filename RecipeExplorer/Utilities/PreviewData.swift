#if DEBUG
import Foundation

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
            id: 7,
            name: "Tomato Basil Bruschetta",
            ingredients: ["Baguette", "Tomatoes", "Fresh basil", "Garlic", "Olive oil", "Balsamic glaze"],
            instructions: [
                "Slice and toast the baguette.",
                "Dice the tomatoes and chop the basil.",
                "Mix tomatoes, basil, garlic and olive oil.",
                "Spoon onto the toast and drizzle with balsamic glaze."
            ],
            prepTimeMinutes: 15,
            cookTimeMinutes: 10,
            servings: 6,
            difficulty: "Easy",
            cuisine: "Italian",
            caloriesPerServing: 120,
            tags: ["Bruschetta", "Italian"],
            image: "https://cdn.dummyjson.com/recipe-images/7.webp",
            rating: 4.7,
            reviewCount: 95,
            mealType: ["Appetizer"]
        ),
        Recipe(
            id: 22,
            name: "Mango Lassi",
            ingredients: ["Ripe mangoes", "Plain yogurt", "Milk", "Sugar", "Cardamom", "Ice cubes"],
            instructions: [
                "Blend mangoes, yogurt, milk, sugar and cardamom until smooth.",
                "Add ice cubes and blend again.",
                "Serve chilled."
            ],
            prepTimeMinutes: 10,
            cookTimeMinutes: 0,
            servings: 2,
            difficulty: "Easy",
            cuisine: "Indian",
            caloriesPerServing: 180,
            tags: ["Lassi", "Mango"],
            image: "https://cdn.dummyjson.com/recipe-images/22.webp",
            rating: 4.7,
            reviewCount: 44,
            mealType: ["Beverage"]
        )
    ]
}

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
