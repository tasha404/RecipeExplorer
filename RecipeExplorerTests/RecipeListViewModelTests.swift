import XCTest
@testable import RecipeExplorer

@MainActor
final class RecipeListViewModelTests: XCTestCase {

    private func makeViewModel(service: MockRecipeService) -> RecipeListViewModel {
        RecipeListViewModel(service: service, pageSize: 10, searchDebounce: .zero)
    }

    // MARK: - Initial load

    func testInitialLoadFetchesFirstPageOfTen() async {
        let service = MockRecipeService()
        let viewModel = makeViewModel(service: service)

        await viewModel.loadInitialIfNeeded()

        XCTAssertEqual(service.calls, [.list(limit: 10, skip: 0)])
        XCTAssertEqual(viewModel.recipes.count, 10)
        XCTAssertEqual(viewModel.total, 25)
        XCTAssertEqual(viewModel.state, .loaded)
        XCTAssertTrue(viewModel.hasMore)
    }

    func testInitialLoadOnlyRunsOnce() async {
        let service = MockRecipeService()
        let viewModel = makeViewModel(service: service)

        await viewModel.loadInitialIfNeeded()
        await viewModel.loadInitialIfNeeded()

        XCTAssertEqual(service.calls.count, 1)
    }

    func testInitialLoadFailureShowsErrorState() async {
        let service = MockRecipeService(error: URLError(.notConnectedToInternet))
        let viewModel = makeViewModel(service: service)

        await viewModel.loadInitialIfNeeded()

        guard case .failed(let message) = viewModel.state else {
            return XCTFail("Expected failed state, got \(viewModel.state)")
        }
        XCTAssertTrue(message.contains("offline"))
        XCTAssertTrue(viewModel.recipes.isEmpty)
    }

    func testRetryAfterFailureLoadsRecipes() async {
        let service = MockRecipeService(error: URLError(.timedOut))
        let viewModel = makeViewModel(service: service)
        await viewModel.loadInitialIfNeeded()

        service.error = nil
        await viewModel.reload()

        XCTAssertEqual(viewModel.state, .loaded)
        XCTAssertEqual(viewModel.recipes.count, 10)
    }

    // MARK: - Pagination

    func testLoadMoreAppendsNextPageUsingSkip() async {
        let service = MockRecipeService()
        let viewModel = makeViewModel(service: service)
        await viewModel.loadInitialIfNeeded()

        await viewModel.loadMore()

        XCTAssertEqual(service.calls.last, .list(limit: 10, skip: 10))
        XCTAssertEqual(viewModel.recipes.count, 20)
        XCTAssertEqual(viewModel.recipes.map(\.id), Array(1...20))
    }

    func testLoadMoreStopsAtTotal() async {
        let service = MockRecipeService()
        let viewModel = makeViewModel(service: service)
        await viewModel.loadInitialIfNeeded()

        await viewModel.loadMore()
        await viewModel.loadMore()
        XCTAssertEqual(viewModel.recipes.count, 25)
        XCTAssertFalse(viewModel.hasMore)

        let callsBefore = service.calls.count
        await viewModel.loadMore()
        XCTAssertEqual(service.calls.count, callsBefore, "No request once everything is loaded")
    }

    func testLoadMoreFailureKeepsExistingRecipes() async {
        let service = MockRecipeService()
        let viewModel = makeViewModel(service: service)
        await viewModel.loadInitialIfNeeded()

        service.error = APIError.badStatus(503)
        await viewModel.loadMore()

        XCTAssertEqual(viewModel.recipes.count, 10)
        XCTAssertNotNil(viewModel.loadMoreError)
        XCTAssertEqual(viewModel.state, .loaded)
        XCTAssertFalse(viewModel.isLoadingMore)
    }

    // MARK: - Refresh

    func testRefreshResetsToFirstPage() async {
        let service = MockRecipeService()
        let viewModel = makeViewModel(service: service)
        await viewModel.loadInitialIfNeeded()
        await viewModel.loadMore()
        XCTAssertEqual(viewModel.recipes.count, 20)

        await viewModel.refresh()

        XCTAssertEqual(service.calls.last, .list(limit: 10, skip: 0))
        XCTAssertEqual(viewModel.recipes.count, 10)
    }

    func testRefreshFailureKeepsExistingRecipesAndReportsError() async {
        let service = MockRecipeService()
        let viewModel = makeViewModel(service: service)
        await viewModel.loadInitialIfNeeded()

        service.error = URLError(.notConnectedToInternet)
        await viewModel.refresh()

        XCTAssertEqual(viewModel.recipes.count, 10)
        XCTAssertEqual(viewModel.state, .loaded)
        XCTAssertNotNil(viewModel.refreshError)
    }

    // MARK: - Search

    func testSearchUsesSearchEndpointWithQuery() async {
        let service = MockRecipeService()
        let viewModel = makeViewModel(service: service)
        await viewModel.loadInitialIfNeeded()

        await viewModel.applySearch("  pizza ")

        XCTAssertEqual(service.calls.last, .search(query: "pizza", limit: 10, skip: 0))
        XCTAssertEqual(viewModel.activeQuery, "pizza")
        XCTAssertEqual(viewModel.recipes.map(\.name), ["Pizza 5", "Pizza 10", "Pizza 15", "Pizza 20", "Pizza 25"])
        XCTAssertEqual(viewModel.total, 5)
        XCTAssertFalse(viewModel.hasMore)
    }

    func testClearingSearchGoesBackToAllRecipes() async {
        let service = MockRecipeService()
        let viewModel = makeViewModel(service: service)
        await viewModel.applySearch("pizza")

        await viewModel.applySearch("")

        XCTAssertEqual(service.calls.last, .list(limit: 10, skip: 0))
        XCTAssertEqual(viewModel.total, 25)
    }

    func testSearchWithNoResults() async {
        let service = MockRecipeService()
        let viewModel = makeViewModel(service: service)

        await viewModel.applySearch("sushi")

        XCTAssertEqual(viewModel.state, .loaded)
        XCTAssertTrue(viewModel.recipes.isEmpty)
        XCTAssertTrue(viewModel.isSearching)
    }

    func testPaginationWithinSearchUsesSearchEndpoint() async {
        let recipes = (1...15).map { MockRecipeService.makeRecipe(id: $0, name: "Pasta \($0)") }
        let service = MockRecipeService(recipes: recipes)
        let viewModel = makeViewModel(service: service)

        await viewModel.applySearch("pasta")
        await viewModel.loadMore()

        XCTAssertEqual(service.calls.last, .search(query: "pasta", limit: 10, skip: 10))
        XCTAssertEqual(viewModel.recipes.count, 15)
    }

    // MARK: - Difficulty filter (client-side)

    func testDifficultyFilterIsClientSide() async {
        let service = MockRecipeService()
        let viewModel = makeViewModel(service: service)
        await viewModel.loadInitialIfNeeded()
        let callsBefore = service.calls.count

        viewModel.selectedDifficulty = "Hard"

        XCTAssertEqual(service.calls.count, callsBefore, "Filtering must not hit the API")
        XCTAssertFalse(viewModel.filteredRecipes.isEmpty)
        XCTAssertTrue(viewModel.filteredRecipes.allSatisfy { $0.difficulty == "Hard" })
        XCTAssertEqual(viewModel.recipes.count, 10, "Underlying data is untouched")
    }

    func testFilterIsCaseInsensitive() async {
        let service = MockRecipeService()
        let viewModel = makeViewModel(service: service)
        await viewModel.loadInitialIfNeeded()

        viewModel.selectedDifficulty = "easy"

        XCTAssertEqual(viewModel.filteredRecipes.count, viewModel.count(for: "Easy"))
        XCTAssertGreaterThan(viewModel.filteredRecipes.count, 0)
    }

    func testClearFiltersShowsAllRecipes() async {
        let service = MockRecipeService()
        let viewModel = makeViewModel(service: service)
        await viewModel.loadInitialIfNeeded()
        viewModel.selectedDifficulty = "Medium"

        viewModel.clearFilters()

        XCTAssertNil(viewModel.selectedDifficulty)
        XCTAssertEqual(viewModel.filteredRecipes.count, viewModel.recipes.count)
    }

    func testAvailableDifficultiesAreOrdered() async {
        let recipes = [
            MockRecipeService.makeRecipe(id: 1, name: "A", difficulty: "Hard"),
            MockRecipeService.makeRecipe(id: 2, name: "B", difficulty: "Easy"),
            MockRecipeService.makeRecipe(id: 3, name: "C", difficulty: "Medium"),
            MockRecipeService.makeRecipe(id: 4, name: "D", difficulty: "Easy")
        ]
        let viewModel = makeViewModel(service: MockRecipeService(recipes: recipes))
        await viewModel.loadInitialIfNeeded()

        XCTAssertEqual(viewModel.availableDifficulties, ["Easy", "Medium", "Hard"])
        XCTAssertEqual(viewModel.count(for: "Easy"), 2)
        XCTAssertEqual(viewModel.count(for: nil), 4)
    }

    func testFilterSurvivesNewSearch() async {
        let service = MockRecipeService()
        let viewModel = makeViewModel(service: service)
        await viewModel.loadInitialIfNeeded()
        viewModel.selectedDifficulty = "Medium"

        await viewModel.applySearch("pizza")

        XCTAssertEqual(viewModel.selectedDifficulty, "Medium")
        XCTAssertTrue(viewModel.filteredRecipes.allSatisfy { $0.difficulty == "Medium" })
    }
}
