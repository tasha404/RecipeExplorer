import Foundation
import Observation

struct RecipeSection: Identifiable, Equatable {
    let category: RecipeCategory
    let recipes: [Recipe]

    var id: RecipeCategory { category }
}

@MainActor
@Observable
final class RecipeListViewModel {

    enum LoadState: Equatable {
        case idle
        case loading
        case loaded
        case failed(String)
    }

    private(set) var recipes: [Recipe] = []
    private(set) var state: LoadState = .idle
    private(set) var total = 0
    private(set) var isLoadingMore = false
    private(set) var loadMoreError: String?
    var refreshError: String?

    var searchText = ""
    private(set) var activeQuery = ""
    var selectedDifficulty: String?

    let pageSize: Int
    private let service: RecipeServiceProtocol
    private let searchDebounce: Duration
    @ObservationIgnored private var searchTask: Task<Void, Never>?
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

    var filteredRecipes: [Recipe] {
        guard let selectedDifficulty else { return recipes }
        return recipes.filter {
            $0.difficulty.caseInsensitiveCompare(selectedDifficulty) == .orderedSame
        }
    }

    var sections: [RecipeSection] {
        let grouped = Dictionary(grouping: filteredRecipes, by: \.category)
        return RecipeCategory.allCases.compactMap { category in
            guard let recipes = grouped[category], !recipes.isEmpty else { return nil }
            return RecipeSection(category: category, recipes: recipes)
        }
    }

    var availableDifficulties: [String] {
        var values = Set(recipes.map(\.difficulty).filter { !$0.isEmpty })
        if let selectedDifficulty { values.insert(selectedDifficulty) }
        return values.sorted {
            let lhs = Difficulty.sortIndex(for: $0)
            let rhs = Difficulty.sortIndex(for: $1)
            return lhs == rhs ? $0 < $1 : lhs < rhs
        }
    }

    var hasMore: Bool { recipes.count < total }

    var isSearching: Bool { !activeQuery.isEmpty }

    func loadInitialIfNeeded() async {
        guard state == .idle else { return }
        await reload()
    }

    func refresh() async {
        let task = Task { await self.reload() }
        await task.value
    }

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
                refreshError = message
                state = .loaded
            }
        }
    }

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
            total = newRecipes.isEmpty ? recipes.count : page.total
        } catch {
            guard requestGeneration == generation, !error.isCancellation else { return }
            loadMoreError = APIError.message(for: error)
        }
    }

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

    func submitSearch() {
        searchTask?.cancel()
        let query = normalized(searchText)
        searchTask = Task { [weak self] in
            await self?.applySearch(query)
        }
    }

    func applySearch(_ query: String) async {
        let query = normalized(query)
        if query == activeQuery, state == .loaded { return }

        activeQuery = query
        recipes = []
        total = 0
        await reload()
    }

    func clearFilters() {
        selectedDifficulty = nil
    }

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
