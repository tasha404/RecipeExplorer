# Recipe Explorer (SwiftUI)

A small iOS app for browsing, searching and filtering recipes from the [DummyJSON Recipes API](https://dummyjson.com/docs/recipes).

- **Language / UI:** Swift, SwiftUI
- **Architecture:** MVVM
- **Dependencies:** none (Foundation, SwiftUI and Observation only, no third-party libraries)
- **Minimum iOS:** 17.0

---

## Features

### Core requirements

| Requirement | Implementation |
|---|---|
| **Recipe list** (title + image) | Each row shows the image, name, cuisine, difficulty, rating, total time and calories per serving. |
| **Recipe details** | Image, cuisine and meal type, then a details section (difficulty, prep, cook and total time, servings, calories, rating and tags), an **ingredient list you can tick off** while cooking, and numbered instructions. You can share the recipe as text with the system share sheet. |
| **Search** | Uses the API's `q` parameter (`/recipes/search?q=`). Typing is debounced (400 ms) so the app doesn't send a request on every keystroke, and pressing *Search* on the keyboard runs it straight away. Clearing the field goes back to all recipes. |
| **Filter by difficulty** | A segmented control (All / Easy / Medium) filters **client-side** on the recipes already fetched, with no extra API calls. The options are built from the difficulty values actually in the data, ordered Easy → Medium → Hard. The filter also works on search results. |
| **Pull-to-refresh** | `.refreshable` on the list reloads page 1 for the current search. |

### Bonus features

| Bonus | Implementation |
|---|---|
| **Pagination** | 10 recipes per page using `limit` and `skip` (`/recipes?limit=10&skip=N`). Search results are paged the same way. |
| **Infinite scroll** | A footer row loads the next page when it scrolls into view, and shows "No more recipes" once all of them are loaded. If a difficulty filter leaves too few rows to fill the screen, it keeps loading until the screen is filled or every page has been fetched. |
| **Error handling** | See [Error handling](#error-handling) below. |

### Extras
- Unit tests for the view models, JSON decoding, endpoint URLs and error mapping (`RecipeExplorerTests`).
- Race-condition safety: responses from older searches are ignored when they arrive after a newer one.
- A larger `URLCache` so images aren't downloaded again when rows scroll back into view.
- Empty states built with `ContentUnavailableView` (no search results, no recipes for a filter).
- VoiceOver support on list rows and ingredient checkmarks.
- SwiftUI previews that run on mock data, with no network needed.

---

## Requirements

- **Xcode 16 or later** (the project uses Xcode 16's folder-synced project format)
- iOS 17+ Simulator or device
- An internet connection (the app calls `https://dummyjson.com`)

## Setup and running

1. Clone or download the project:
   ```bash
   git clone https://github.com/tasha404/RecipeExplorer.git
   cd RecipeExplorer
   ```
   Or, on GitHub, use **Code → Download ZIP** and unzip it.
2. Open the project:
   ```bash
   open RecipeExplorer.xcodeproj
   ```
3. Select the **RecipeExplorer** scheme and an iPhone simulator (e.g. iPhone 16).
4. Press **⌘R** to build and run.

There are no packages, CocoaPods or setup scripts. It should build as soon as you open it.

> **Running on a physical device:** select your team under *Signing & Capabilities* for the RecipeExplorer target. If the bundle ID `com.tasha404.RecipeExplorer` is taken, change it to a unique one.

### Running the tests

In Xcode press **⌘U**, or from the command line:

```bash
xcodebuild test \
  -project RecipeExplorer.xcodeproj \
  -scheme RecipeExplorer \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

(Replace the simulator name with any one installed on your machine. `xcrun simctl list devices` lists them.)

The tests use a mock service, so they don't need a network connection.

### Troubleshooting

| Problem | Fix |
|---|---|
| "Couldn't Load Recipes" on launch | Check your internet connection, then tap **Try Again**. |
| Build fails after pulling changes | **Product → Clean Build Folder** (⇧⌘K), then build again. |
| No simulators in the device list | Install an iOS runtime in **Xcode → Settings → Components**. |

---

## Project structure

```
RecipeExplorer/
├── App/
│   └── RecipeExplorerApp.swift          # Entry point, URLCache setup, owns the list VM
├── Models/
│   ├── Recipe.swift                     # Recipe model with fault-tolerant decoding
│   ├── RecipePage.swift                 # { recipes, total, skip, limit } envelope
│   └── Difficulty.swift                 # Known difficulty levels and their ordering
├── Networking/
│   ├── RecipeEndpoint.swift             # URL building for list and search
│   ├── RecipeService.swift              # RecipeServiceProtocol + URLSession implementation
│   └── APIError.swift                   # Typed errors with user-friendly messages
├── ViewModels/
│   ├── RecipeListViewModel.swift        # Loading, search, filter, refresh, pagination
│   └── RecipeDetailViewModel.swift      # Detail rows, ingredient checkmarks, share text
├── Views/
│   ├── RecipeList/
│   │   ├── RecipeListView.swift         # List, search bar, difficulty picker, states, infinite scroll
│   │   └── RecipeRowView.swift
│   ├── RecipeDetail/
│   │   └── RecipeDetailView.swift
│   └── Components/
│       └── RecipeImageView.swift        # AsyncImage with placeholders
├── Utilities/
│   └── PreviewData.swift                # Sample data and service for previews (DEBUG only)
└── Assets.xcassets

RecipeExplorerTests/
├── MockRecipeService.swift
├── RecipeListViewModelTests.swift
└── RecipeModelTests.swift
```

### MVVM

- **Model:** plain `Decodable` value types (`Recipe`, `RecipePage`).
- **Service:** `RecipeServiceProtocol` hides the networking. The live `RecipeService` uses `URLSession` with async/await. Tests use `MockRecipeService` instead.
- **ViewModel:** `@MainActor @Observable` classes. They hold all state and logic: what to fetch, pagination, filtering, and error and empty states. They contain no SwiftUI view code.
- **View:** SwiftUI views that render the view model's state and send user actions back to it. The views contain no networking or business logic.

The service is injected into the view model, which is how the tests replace the network with in-memory data.

---

## Error handling

| Situation | What the user sees |
|---|---|
| First load fails (e.g. offline) | A full-screen error with a plain-language message ("You appear to be offline…") and a **Try Again** button. Pull-to-refresh also works here. |
| Refresh fails while recipes are on screen | The existing recipes stay on screen and an alert offers **Retry**. |
| Loading the next page fails | The loaded recipes stay. The footer shows the error and a **Retry** button. |
| Search returns nothing | The system "No results for '…'" empty state. |
| Filter matches nothing | An empty state with a **Show All** button that clears the filter. |
| Server returns 5xx / bad JSON / timeout | A specific friendly message for each (see `APIError.userMessage`). |
| Request cancelled (newer search, view gone) | Ignored silently. It's never shown as an error. |

Decoding is tolerant: only `id` and `name` are required. If a recipe is missing optional fields, they fall back to defaults and the rest of the list still loads.

---

## Assumptions and design decisions

1. **The list response holds all the detail data.** `/recipes` returns every field (ingredients, instructions and so on), so the details screen uses the recipe it was given and doesn't call `/recipes/{id}`. This avoids an extra request and a loading spinner on every tap.
2. **The difficulty filter only covers recipes already fetched**, as the brief asks for client-side filtering. Infinite scroll keeps fetching pages while the filtered list is too short to fill the screen.
3. **The filter shows only difficulties that exist in the data.** The API currently returns Easy and Medium, so those are the options shown. A Hard option would appear automatically if the data had one.
4. **Search is paginated too.** `/recipes/search` accepts `limit` and `skip`, so search results load 10 at a time like the main list.
5. **The search and the filter work together.** A difficulty filter stays selected when you start a new search and is applied to its results.
6. **Pull-to-refresh reloads the current view.** If a search is active, it refreshes that search's first page rather than resetting to all recipes.
7. **Ingredient checkmarks are session-only.** They reset when you leave the screen. Saving them would need persistence, which is outside the scope of the brief.
8. **Images use `AsyncImage`** (no third-party image library) with a larger shared `URLCache`.
9. **iOS 17 minimum** so the app can use the Observation framework (`@Observable`), `ContentUnavailableView` and the latest `onChange` API.

## Possible improvements

- A custom image cache (an `NSCache`-backed loader) to make scrolling smoother on slow networks
- Favourites saved with SwiftData
- Sorting (by rating, time or calories)
- Snapshot / UI tests
- iPad split-view layout (`NavigationSplitView`)
