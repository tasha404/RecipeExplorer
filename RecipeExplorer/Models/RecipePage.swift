import Foundation

/// Paginated envelope returned by `/recipes` and `/recipes/search`.
struct RecipePage: Decodable, Equatable, Sendable {
    let recipes: [Recipe]
    let total: Int
    let skip: Int
    let limit: Int
}
