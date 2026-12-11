import SwiftUI

/// One row in the recipe list: image, title and key details.
struct RecipeRowView: View {
    let recipe: Recipe

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            RecipeImageView(url: recipe.imageURL)
                .frame(width: 84, height: 84)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 6) {
                Text(recipe.name)
                    .font(.headline)
                    .lineLimit(2)

                HStack(spacing: 6) {
                    if !recipe.cuisine.isEmpty {
                        Text(recipe.cuisine)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    DifficultyBadge(difficulty: recipe.difficulty)
                }

                HStack(spacing: 12) {
                    RatingLabel(rating: recipe.rating, reviewCount: recipe.reviewCount)
                    Label("\(recipe.totalTimeMinutes) min", systemImage: "clock")
                    Label("\(recipe.caloriesPerServing) kcal", systemImage: "flame")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .labelStyle(CompactLabelStyle())
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

/// Icon + title with tight spacing, for dense metadata rows.
private struct CompactLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 3) {
            configuration.icon
            configuration.title
        }
    }
}

#if DEBUG
#Preview {
    List(PreviewData.recipes) { RecipeRowView(recipe: $0) }
        .listStyle(.plain)
}
#endif
