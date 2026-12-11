import Foundation

struct RecipePage: Decodable, Equatable, Sendable {
    let recipes: [Recipe]
    let total: Int
    let skip: Int
    let limit: Int
}
