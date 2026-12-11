import Foundation

/// Builds URLs for the DummyJSON recipe API.
enum RecipeEndpoint: Equatable {
    case list(limit: Int, skip: Int)
    case search(query: String, limit: Int, skip: Int)

    static let baseURL = URL(string: "https://dummyjson.com")!

    var url: URL? {
        var components = URLComponents(url: Self.baseURL, resolvingAgainstBaseURL: false)

        switch self {
        case let .list(limit, skip):
            components?.path = "/recipes"
            components?.queryItems = [
                URLQueryItem(name: "limit", value: String(limit)),
                URLQueryItem(name: "skip", value: String(skip))
            ]
        case let .search(query, limit, skip):
            components?.path = "/recipes/search"
            components?.queryItems = [
                URLQueryItem(name: "q", value: query),
                URLQueryItem(name: "limit", value: String(limit)),
                URLQueryItem(name: "skip", value: String(skip))
            ]
        }

        return components?.url
    }
}
