import SwiftUI

/// Main screen: searchable, filterable, infinitely-scrolling recipe list.
struct RecipeListView: View {
    @Bindable var viewModel: RecipeListViewModel

    var body: some View {
        NavigationStack {
            List {
                ForEach(viewModel.filteredRecipes) { recipe in
                    NavigationLink(value: recipe) {
                        RecipeRowView(recipe: recipe)
                    }
                }

                if viewModel.state == .loaded {
                    paginationFooter
                }
            }
            .listStyle(.plain)
            .safeAreaInset(edge: .top, spacing: 0) {
                if showsFilterBar {
                    DifficultyFilterBar(
                        options: viewModel.availableDifficulties,
                        selection: $viewModel.selectedDifficulty,
                        count: { viewModel.count(for: $0) }
                    )
                }
            }
            .overlay { overlayContent }
            .navigationTitle("Recipes")
            .navigationDestination(for: Recipe.self) { recipe in
                RecipeDetailView(recipe: recipe)
            }
            .searchable(
                text: $viewModel.searchText,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Search recipes, e.g. pizza"
            )
            .autocorrectionDisabled()
            .onChange(of: viewModel.searchText) {
                viewModel.searchTextDidChange()
            }
            .onSubmit(of: .search) {
                viewModel.submitSearch()
            }
            .refreshable {
                await viewModel.refresh()
            }
            .task {
                await viewModel.loadInitialIfNeeded()
            }
            .alert("Couldn't refresh", isPresented: refreshErrorBinding) {
                Button("OK", role: .cancel) {}
                Button("Retry") {
                    Task { await viewModel.refresh() }
                }
            } message: {
                Text(viewModel.refreshError ?? "")
            }
        }
    }

    // MARK: - Subviews

    private var showsFilterBar: Bool {
        !viewModel.recipes.isEmpty || viewModel.selectedDifficulty != nil
    }

    /// Loading / error / empty states shown over the (empty) list.
    /// The list stays underneath so pull-to-refresh keeps working.
    @ViewBuilder
    private var overlayContent: some View {
        switch viewModel.state {
        case .idle, .loading:
            if viewModel.recipes.isEmpty {
                ProgressView(viewModel.isSearching ? "Searching…" : "Loading recipes…")
            }

        case .failed(let message):
            ContentUnavailableView {
                Label("Couldn't Load Recipes", systemImage: "wifi.exclamationmark")
            } description: {
                Text(message)
            } actions: {
                Button("Try Again") {
                    Task { await viewModel.reload() }
                }
                .buttonStyle(.borderedProminent)
            }

        case .loaded:
            if viewModel.recipes.isEmpty {
                if viewModel.isSearching {
                    ContentUnavailableView.search(text: viewModel.activeQuery)
                } else {
                    ContentUnavailableView(
                        "No Recipes",
                        systemImage: "fork.knife",
                        description: Text("Pull down to refresh.")
                    )
                }
            } else if viewModel.filteredRecipes.isEmpty, !viewModel.hasMore {
                // Only shown once every page has been checked for matches.
                ContentUnavailableView {
                    Label("No \(viewModel.selectedDifficulty ?? "") Recipes", systemImage: "line.3.horizontal.decrease.circle")
                } description: {
                    Text(viewModel.isSearching
                         ? "None of the results for “\(viewModel.activeQuery)” match this difficulty."
                         : "No recipes match this difficulty.")
                } actions: {
                    Button("Show All") {
                        withAnimation { viewModel.clearFilters() }
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
    }

    /// Infinite scroll: when this row appears, the next page is fetched.
    /// `.task(id:)` re-runs whenever more recipes arrive, so if the filtered
    /// list is still too short to fill the screen it keeps loading.
    @ViewBuilder
    private var paginationFooter: some View {
        if let error = viewModel.loadMoreError {
            VStack(spacing: 8) {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button("Retry") {
                    Task { await viewModel.loadMore() }
                }
                .buttonStyle(.bordered)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .listRowSeparator(.hidden)
        } else if viewModel.hasMore {
            HStack(spacing: 8) {
                ProgressView()
                Text("Loading more…")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .listRowSeparator(.hidden)
            .task(id: viewModel.recipes.count) {
                await viewModel.loadMore()
            }
        } else if !viewModel.filteredRecipes.isEmpty {
            Text("You've reached the end · \(viewModel.recipes.count) recipes")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .listRowSeparator(.hidden)
        }
    }

    private var refreshErrorBinding: Binding<Bool> {
        Binding(
            get: { viewModel.refreshError != nil },
            set: { if !$0 { viewModel.refreshError = nil } }
        )
    }
}

#if DEBUG
#Preview("Loaded") {
    RecipeListView(viewModel: RecipeListViewModel(service: PreviewRecipeService()))
}

#Preview("Error") {
    RecipeListView(viewModel: RecipeListViewModel(service: PreviewRecipeService(failing: true)))
}
#endif
