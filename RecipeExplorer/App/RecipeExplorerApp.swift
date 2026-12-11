import SwiftUI

@main
struct RecipeExplorerApp: App {
    @State private var listViewModel: RecipeListViewModel

    init() {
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
