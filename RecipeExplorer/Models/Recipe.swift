import Foundation

/// A single recipe as returned by the DummyJSON `/recipes` endpoints.
struct Recipe: Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
    let ingredients: [String]
    let instructions: [String]
    let prepTimeMinutes: Int
    let cookTimeMinutes: Int
    let servings: Int
    let difficulty: String
    let cuisine: String
    let caloriesPerServing: Int
    let tags: [String]
    let image: String
    let rating: Double
    let reviewCount: Int
    let mealType: [String]

    var imageURL: URL? { URL(string: image) }

    var totalTimeMinutes: Int { prepTimeMinutes + cookTimeMinutes }

    /// Typed difficulty, if the API value is one we recognise.
    var difficultyLevel: Difficulty? { Difficulty(apiValue: difficulty) }
}

// MARK: - Decodable

// Implemented in an extension so the synthesized memberwise initializer
// stays available (used by previews and tests).
extension Recipe: Decodable {
    private enum CodingKeys: String, CodingKey {
        case id, name, ingredients, instructions, prepTimeMinutes, cookTimeMinutes,
             servings, difficulty, cuisine, caloriesPerServing, tags, image,
             rating, reviewCount, mealType
    }

    /// Only `id` and `name` are required. Every other field falls back to a
    /// sensible default so one malformed recipe can't break the whole list.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        ingredients = try c.decodeIfPresent([String].self, forKey: .ingredients) ?? []
        instructions = try c.decodeIfPresent([String].self, forKey: .instructions) ?? []
        prepTimeMinutes = try c.decodeIfPresent(Int.self, forKey: .prepTimeMinutes) ?? 0
        cookTimeMinutes = try c.decodeIfPresent(Int.self, forKey: .cookTimeMinutes) ?? 0
        servings = try c.decodeIfPresent(Int.self, forKey: .servings) ?? 0
        difficulty = try c.decodeIfPresent(String.self, forKey: .difficulty) ?? ""
        cuisine = try c.decodeIfPresent(String.self, forKey: .cuisine) ?? ""
        caloriesPerServing = try c.decodeIfPresent(Int.self, forKey: .caloriesPerServing) ?? 0
        tags = try c.decodeIfPresent([String].self, forKey: .tags) ?? []
        image = try c.decodeIfPresent(String.self, forKey: .image) ?? ""
        rating = try c.decodeIfPresent(Double.self, forKey: .rating) ?? 0
        reviewCount = try c.decodeIfPresent(Int.self, forKey: .reviewCount) ?? 0
        mealType = try c.decodeIfPresent([String].self, forKey: .mealType) ?? []
    }
}
