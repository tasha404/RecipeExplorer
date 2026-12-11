import SwiftUI

@main
struct RecipeExplorerApp: App {
    @State private var listViewModel: RecipeListViewModel

    init() {
        // A bigger shared cache so AsyncImage doesn't re-download recipe
        // images every time a row scrolls back on screen. Set before
        // anything touches URLSession.shared.
        URLCache.shared = URLCache(
            memoryCapacity: 50 * 1024 * 1024,
            diskCapacity: 200 * 1024 * 1024
        )
        _listViewModel = State(initialValue: RecipeListViewModel())
    }

    var body: some Scene {
        WindowGroup {
            RecipeListView(viewModel: listViewModel)
        }
    }
}
