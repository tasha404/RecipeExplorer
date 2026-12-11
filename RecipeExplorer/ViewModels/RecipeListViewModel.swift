import Foundation
import Observation

/// Drives the recipe list: initial load, search (server-side via `q`),
/// difficulty filter (client-side), pull-to-refresh and pagination.
@MainActor
@Observable
final class RecipeListViewModel {

    enum LoadState: Equatable {
        case idle
        case loading
        case loaded
        case failed(String)
    }

    // MARK: - State read by the views

    /// Every recipe fetched so far for the active query (all pages).
    private(set) var recipes: [Recipe] = []
    private(set) var state: LoadState = .idle
    private(set) var total = 0
    private(set) var isLoadingMore = false
    /// Error from fetching the next page. Existing results stay visible.
    private(set) var loadMoreError: String?
    /// Error from a refresh while results are already on screen.
    var refreshError: String?

    /// Bound to the search field.
    var searchText = ""
    /// The query the current results belong to (trimmed `searchText`).
    private(set) var activeQuery = ""
    /// `nil` means "All".
    var selectedDifficulty: String?

    // MARK: - Dependencies

    let pageSize: Int
    private let service: RecipeServiceProtocol
    private let searchDebounce: Duration
    @ObservationIgnored private var searchTask: Task<Void, Never>?
    /// Bumped on every reload so responses from superseded requests
    /// (e.g. an older search) are ignored.
    @ObservationIgnored private var generation = 0

    init(
        service: RecipeServiceProtocol = RecipeService(),
        pageSize: Int = 10,
        searchDebounce: Duration = .milliseconds(400)
    ) {
        self.service = service
        self.pageSize = pageSize
        self.searchDebounce = searchDebounce
    }

    // MARK: - Derived state

    /// Recipes after the client-side difficulty filter.
    var filteredRecipes: [Recipe] {
        guard let selectedDifficulty else { return recipes }
        return recipes.filter {
            $0.difficulty.caseInsensitiveCompare(selectedDifficulty) == .orderedSame
        }
    }

    /// Difficulty values present in the fetched data, ordered Easy → Medium → Hard.
    /// The selected value is always kept so the user can see and clear it.
    var availableDifficulties: [String] {
        var values = Set(recipes.map(\.difficulty).filter { !$0.isEmpty })
        if let selectedDifficulty { values.insert(selectedDifficulty) }
        return values.sorted {
            let lhs = Difficulty.sortIndex(for: $0)
            let rhs = Difficulty.sortIndex(for: $1)
            return lhs == rhs ? $0 < $1 : lhs < rhs
        }
    }

    /// How many fetched recipes have a given difficulty (shown on the chips).
    func count(for difficulty: String?) -> Int {
        guard let difficulty else { return recipes.count }
        return recipes.filter { $0.difficulty.caseInsensitiveCompare(difficulty) == .orderedSame }.count
    }

    var hasMore: Bool { recipes.count < total }

    var isSearching: Bool { !activeQuery.isEmpty }

    // MARK: - Loading

    /// Called from the view's `.task`. Only loads once.
    func loadInitialIfNeeded() async {
        guard state == .idle else { return }
        await reload()
    }

    /// Pull-to-refresh. Runs in an unstructured task so the request isn't
    /// cancelled when SwiftUI re-renders the list mid-refresh.
    func refresh() async {
        let task = Task { await self.reload() }
        await task.value
    }

    /// Fetches the first page for the active query, replacing current results.
    func reload() async {
        generation += 1
        let requestGeneration = generation
        let query = activeQuery

        isLoadingMore = false
        loadMoreError = nil
        refreshError = nil
        if recipes.isEmpty { state = .loading }

        do {
            let page = try await fetchPage(query: query, skip: 0)
            guard requestGeneration == generation else { return }
            recipes = page.recipes
            total = page.total
            state = .loaded
        } catch {
            guard requestGeneration == generation else { return }
            if error.isCancellation {
                state = recipes.isEmpty ? .idle : .loaded
                return
            }
            let message = APIError.message(for: error)
            if recipes.isEmpty {
                state = .failed(message)
            } else {
                // Keep showing what we have; just tell the user the refresh failed.
                refreshError = message
                state = .loaded
            }
        }
    }

    /// Fetches the next page (infinite scroll / "Load More").
    func loadMore() async {
        guard hasMore, !isLoadingMore, state == .loaded else { return }

        let requestGeneration = generation
        let query = activeQuery
        isLoadingMore = true
        loadMoreError = nil
        defer {
            if requestGeneration == generation { isLoadingMore = false }
        }

        do {
            let page = try await fetchPage(query: query, skip: recipes.count)
            guard requestGeneration == generation else { return }

            let existingIDs = Set(recipes.map(\.id))
            let newRecipes = page.recipes.filter { !existingIDs.contains($0.id) }
            recipes.append(contentsOf: newRecipes)
            // If the server returns nothing new, stop paginating instead of looping forever.
            total = newRecipes.isEmpty ? recipes.count : page.total
        } catch {
            guard requestGeneration == generation, !error.isCancellation else { return }
            loadMoreError = APIError.message(for: error)
        }
    }

    // MARK: - Search

    /// Called whenever the search text changes. Debounced so we don't hit the
    /// API on every keystroke.
    func searchTextDidChange() {
        searchTask?.cancel()
        let query = normalized(searchText)
        guard query != activeQuery else { return }

        let delay = searchDebounce
        searchTask = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            await self?.applySearch(query)
        }
    }

    /// Called when the user taps Search on the keyboard: skip the debounce.
    func submitSearch() {
        searchTask?.cancel()
        let query = normalized(searchText)
        searchTask = Task { [weak self] in
            await self?.applySearch(query)
        }
    }

    /// Switches results to a new query (empty query = all recipes).
    func applySearch(_ query: String) async {
        let query = normalized(query)
        // Same query and data already loaded: nothing to do.
        if query == activeQuery, state == .loaded { return }

        activeQuery = query
        recipes = []
        total = 0
        await reload()
    }

    func clearFilters() {
        selectedDifficulty = nil
    }

    // MARK: - Private

    private func fetchPage(query: String, skip: Int) async throws -> RecipePage {
        if query.isEmpty {
            return try await service.fetchRecipes(limit: pageSize, skip: skip)
        } else {
            return try await service.searchRecipes(query: query, limit: pageSize, skip: skip)
        }
    }

    private func normalized(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
