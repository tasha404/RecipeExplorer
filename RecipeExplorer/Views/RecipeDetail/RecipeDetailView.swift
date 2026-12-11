import SwiftUI

struct RecipeDetailView: View {
    @State private var viewModel: RecipeDetailViewModel

    init(recipe: Recipe) {
        _viewModel = State(initialValue: RecipeDetailViewModel(recipe: recipe))
    }

    private var recipe: Recipe { viewModel.recipe }

    var body: some View {
        List {
            Section {
                Color.clear
                    .frame(height: 220)
                    .overlay { RecipeImageView(url: recipe.imageURL) }
                    .clipped()
                    .listRowInsets(EdgeInsets())

                VStack(alignment: .leading, spacing: 4) {
                    Text(recipe.name)
                        .font(.title2.weight(.semibold))
                    if !viewModel.subtitle.isEmpty {
                        Text(viewModel.subtitle)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
            }

            Section("Details") {
                ForEach(viewModel.detailRows) { row in
                    LabeledContent(row.title, value: row.value)
                }
            }

            Section("Ingredients") {
                if recipe.ingredients.isEmpty {
                    Text("No ingredients listed.")
                        .foregroundStyle(.secondary)
                }
                ForEach(Array(recipe.ingredients.enumerated()), id: \.offset) { index, ingredient in
                    let isChecked = viewModel.isIngredientChecked(index)
                    Button {
                        viewModel.toggleIngredient(index)
                    } label: {
                        HStack {
                            Text(ingredient)
                                .foregroundStyle(isChecked ? Color.secondary : Color.primary)
                            Spacer()
                            if isChecked {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityValue(isChecked ? "Checked" : "Not checked")
                }
            }

            Section("Instructions") {
                if recipe.instructions.isEmpty {
                    Text("No instructions listed.")
                        .foregroundStyle(.secondary)
                }
                ForEach(Array(recipe.instructions.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text("\(index + 1).")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                        Text(step)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(recipe.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: viewModel.shareText, subject: Text(recipe.name))
            }
        }
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        RecipeDetailView(recipe: PreviewData.recipes[0])
    }
}
#endif
