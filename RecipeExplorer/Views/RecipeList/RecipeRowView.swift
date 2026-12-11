import SwiftUI

struct RecipeRowView: View {
    let recipe: Recipe

    private var subtitle: String {
        [recipe.cuisine, recipe.difficulty]
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }

    private var details: String {
        let rating = String(format: "%.1f", recipe.rating)
        return "★ \(rating) · \(recipe.totalTimeMinutes) min · \(recipe.caloriesPerServing) kcal"
    }

    var body: some View {
        HStack(spacing: 12) {
            RecipeImageView(url: recipe.imageURL)
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(recipe.name)
                    .font(.body.weight(.medium))
                    .lineLimit(2)
                if !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Text(details)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview {
    List(PreviewData.recipes) { RecipeRowView(recipe: $0) }
        .listStyle(.plain)
}
#endif
