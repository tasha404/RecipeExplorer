import SwiftUI

struct RecipeListView: View {
    @Bindable var viewModel: RecipeListViewModel

    var body: some View {
        NavigationStack {
            List {
                ForEach(viewModel.sections) { section in
                    Section(section.category.title) {
                        ForEach(section.recipes) { recipe in
                            NavigationLink(value: recipe) {
                                RecipeRowView(recipe: recipe)
                            }
                        }
                    }
                }

                if viewModel.state == .loaded {
                    paginationFooter
                }
            }
            .listStyle(.plain)
            .overlay { overlayContent }
            .navigationTitle("Recipes")
            .navigationDestination(for: Recipe.self) { recipe in
                RecipeDetailView(recipe: recipe)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    difficultyMenu
                }
            }
            .searchable(
                text: $viewModel.searchText,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Search recipes"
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

    private var difficultyMenu: some View {
        Menu {
            Picker("Difficulty", selection: $viewModel.selectedDifficulty) {
                Text("All").tag(String?.none)
                ForEach(viewModel.availableDifficulties, id: \.self) { difficulty in
                    Text(difficulty).tag(Optional(difficulty))
                }
            }
            .pickerStyle(.inline)
        } label: {
            Label(
                "Difficulty",
                systemImage: viewModel.selectedDifficulty == nil
                    ? "line.3.horizontal.decrease.circle"
                    : "line.3.horizontal.decrease.circle.fill"
            )
        }
        .disabled(viewModel.recipes.isEmpty && viewModel.selectedDifficulty == nil)
    }

    @ViewBuilder
    private var overlayContent: some View {
        switch viewModel.state {
        case .idle, .loading:
            if viewModel.recipes.isEmpty {
                ProgressView()
            }

        case .failed(let message):
            ContentUnavailableView {
                Label("Couldn't Load Recipes", systemImage: "wifi.slash")
            } description: {
                Text(message)
            } actions: {
                Button("Try Again") {
                    Task { await viewModel.reload() }
                }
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
                ContentUnavailableView {
                    Label("No \(viewModel.selectedDifficulty ?? "") Recipes", systemImage: "fork.knife")
                } description: {
                    Text("Try a different difficulty.")
                } actions: {
                    Button("Show All") {
                        viewModel.clearFilters()
                    }
                }
            }
        }
    }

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
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .listRowSeparator(.hidden)
        } else if viewModel.hasMore {
            ProgressView()
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .listRowSeparator(.hidden)
                .task(id: viewModel.recipes.count) {
                    await viewModel.loadMore()
                }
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
