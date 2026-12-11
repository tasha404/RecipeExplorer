import XCTest
@testable import RecipeExplorer

final class RecipeModelTests: XCTestCase {

    // MARK: - Decoding

    func testDecodesRecipePage() throws {
        let json = """
        {
          "recipes": [
            {
              "id": 1,
              "name": "Classic Margherita Pizza",
              "ingredients": ["Pizza dough", "Tomato sauce"],
              "instructions": ["Preheat the oven.", "Bake."],
              "prepTimeMinutes": 20,
              "cookTimeMinutes": 15,
              "servings": 4,
              "difficulty": "Easy",
              "cuisine": "Italian",
              "caloriesPerServing": 300,
              "tags": ["Pizza", "Italian"],
              "userId": 166,
              "image": "https://cdn.dummyjson.com/recipe-images/1.webp",
              "rating": 4.6,
              "reviewCount": 98,
              "mealType": ["Dinner"]
            }
          ],
          "total": 50,
          "skip": 0,
          "limit": 10
        }
        """

        let page = try JSONDecoder().decode(RecipePage.self, from: Data(json.utf8))

        XCTAssertEqual(page.total, 50)
        XCTAssertEqual(page.limit, 10)
        let recipe = try XCTUnwrap(page.recipes.first)
        XCTAssertEqual(recipe.id, 1)
        XCTAssertEqual(recipe.name, "Classic Margherita Pizza")
        XCTAssertEqual(recipe.difficulty, "Easy")
        XCTAssertEqual(recipe.difficultyLevel, .easy)
        XCTAssertEqual(recipe.totalTimeMinutes, 35)
        XCTAssertEqual(recipe.rating, 4.6, accuracy: 0.001)
        XCTAssertEqual(recipe.imageURL?.absoluteString, "https://cdn.dummyjson.com/recipe-images/1.webp")
    }

    func testDecodingToleratesMissingOptionalFields() throws {
        let json = #"{ "id": 7, "name": "Mystery Dish" }"#

        let recipe = try JSONDecoder().decode(Recipe.self, from: Data(json.utf8))

        XCTAssertEqual(recipe.id, 7)
        XCTAssertTrue(recipe.ingredients.isEmpty)
        XCTAssertEqual(recipe.difficulty, "")
        XCTAssertNil(recipe.difficultyLevel)
        XCTAssertNil(recipe.imageURL)
    }

    // MARK: - Endpoints

    func testListEndpointURL() throws {
        let url = try XCTUnwrap(RecipeEndpoint.list(limit: 10, skip: 20).url)
        XCTAssertEqual(url.absoluteString, "https://dummyjson.com/recipes?limit=10&skip=20")
    }

    func testSearchEndpointURLEncodesQuery() throws {
        let url = try XCTUnwrap(RecipeEndpoint.search(query: "chicken curry", limit: 10, skip: 0).url)
        XCTAssertEqual(url.absoluteString, "https://dummyjson.com/recipes/search?q=chicken%20curry&limit=10&skip=0")
    }

    // MARK: - Difficulty

    func testDifficultyParsingIsCaseInsensitive() {
        XCTAssertEqual(Difficulty(apiValue: "medium"), .medium)
        XCTAssertEqual(Difficulty(apiValue: " HARD "), .hard)
        XCTAssertNil(Difficulty(apiValue: "Expert"))
    }

    func testDifficultySortOrder() {
        let sorted = ["Hard", "Expert", "Easy", "Medium"].sorted {
            Difficulty.sortIndex(for: $0) < Difficulty.sortIndex(for: $1)
        }
        XCTAssertEqual(sorted, ["Easy", "Medium", "Hard", "Expert"])
    }

    // MARK: - Errors

    func testOfflineErrorHasFriendlyMessage() {
        let message = APIError.message(for: URLError(.notConnectedToInternet))
        XCTAssertTrue(message.contains("offline"))
    }

    func testCancellationIsDetected() {
        XCTAssertTrue(CancellationError().isCancellation)
        XCTAssertTrue(URLError(.cancelled).isCancellation)
        XCTAssertTrue(APIError.network(URLError(.cancelled)).isCancellation)
        XCTAssertFalse(APIError.badStatus(500).isCancellation)
    }

    // MARK: - Detail view model

    @MainActor
    func testDetailViewModelFormatsAndTracksProgress() {
        let recipe = MockRecipeService.makeRecipe(id: 1, name: "Test")
        let viewModel = RecipeDetailViewModel(recipe: recipe)

        XCTAssertEqual(RecipeDetailViewModel.formatMinutes(45), "45 min")
        XCTAssertEqual(RecipeDetailViewModel.formatMinutes(60), "1 h")
        XCTAssertEqual(RecipeDetailViewModel.formatMinutes(95), "1 h 35 min")
        XCTAssertEqual(RecipeDetailViewModel.formatMinutes(0), "—")

        XCTAssertEqual(viewModel.ingredientProgressText, "0 of 2 ready")
        viewModel.toggleIngredient(0)
        viewModel.toggleIngredient(1)
        XCTAssertTrue(viewModel.allIngredientsChecked)
        viewModel.toggleStep(0)
        XCTAssertTrue(viewModel.hasProgress)

        viewModel.resetProgress()
        XCTAssertFalse(viewModel.hasProgress)
        XCTAssertTrue(viewModel.shareText.contains("Ingredients"))
    }
}
