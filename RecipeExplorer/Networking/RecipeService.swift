import Foundation

/// Abstraction over the recipe API so view models can be tested with a mock.
protocol RecipeServiceProtocol: Sendable {
    func fetchRecipes(limit: Int, skip: Int) async throws -> RecipePage
    func searchRecipes(query: String, limit: Int, skip: Int) async throws -> RecipePage
}

/// Live implementation backed by `URLSession` (no third-party libraries).
struct RecipeService: RecipeServiceProtocol {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchRecipes(limit: Int, skip: Int) async throws -> RecipePage {
        try await request(.list(limit: limit, skip: skip))
    }

    func searchRecipes(query: String, limit: Int, skip: Int) async throws -> RecipePage {
        try await request(.search(query: query, limit: limit, skip: skip))
    }

    // MARK: - Private

    private func request<T: Decodable>(_ endpoint: RecipeEndpoint) async throws -> T {
        guard let url = endpoint.url else { throw APIError.invalidURL }

        var urlRequest = URLRequest(url: url)
        urlRequest.timeoutInterval = 15
        urlRequest.setValue("application/json", forHTTPHeaderField: "Accept")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: urlRequest)
        } catch let urlError as URLError {
            throw APIError.network(urlError)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.unknown
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            throw APIError.badStatus(httpResponse.statusCode)
        }

        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw APIError.decoding
        }
    }
}
