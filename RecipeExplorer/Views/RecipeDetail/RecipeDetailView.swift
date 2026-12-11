import SwiftUI

/// Details screen: hero image, key stats, tags, an ingredient checklist
/// and step-by-step instructions you can tick off while cooking.
struct RecipeDetailView: View {
    @State private var viewModel: RecipeDetailViewModel

    init(recipe: Recipe) {
        _viewModel = State(initialValue: RecipeDetailViewModel(recipe: recipe))
    }

    private var recipe: Recipe { viewModel.recipe }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                heroImage
                header
                    .padding(.horizontal)
                statsGrid
                    .padding(.horizontal)
                if !recipe.tags.isEmpty {
                    tagsSection
                        .padding(.horizontal)
                }
                ingredientsSection
                    .padding(.horizontal)
                instructionsSection
                    .padding(.horizontal)
            }
            .padding(.bottom, 32)
        }
        .navigationTitle(recipe.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if viewModel.hasProgress {
                    Button {
                        withAnimation { viewModel.resetProgress() }
                    } label: {
                        Label("Reset Progress", systemImage: "arrow.counterclockwise")
                    }
                }
                ShareLink(item: viewModel.shareText, subject: Text(recipe.name)) {
                    Label("Share Recipe", systemImage: "square.and.arrow.up")
                }
            }
        }
    }

    // MARK: - Sections

    private var heroImage: some View {
        Color.clear
            .frame(height: 280)
            .overlay { RecipeImageView(url: recipe.imageURL) }
            .clipped()
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !viewModel.subtitle.isEmpty {
                Text(viewModel.subtitle.uppercased())
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            Text(recipe.name)
                .font(.largeTitle.bold())
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 12) {
                RatingLabel(rating: recipe.rating, reviewCount: recipe.reviewCount)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                DifficultyBadge(difficulty: recipe.difficulty)
            }
        }
    }

    private var statsGrid: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3),
            spacing: 12
        ) {
            ForEach(viewModel.stats) { stat in
                StatTile(stat: stat)
            }
        }
    }

    private var tagsSection: some View {
        FlowLayout(spacing: 8) {
            ForEach(recipe.tags, id: \.self) { tag in
                Text("#\(tag)")
                    .font(.footnote.weight(.medium))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.accentColor.opacity(0.12), in: Capsule())
                    .foregroundStyle(Color.accentColor)
            }
        }
    }

    private var ingredientsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(
                title: "Ingredients",
                detail: viewModel.ingredientProgressText,
                isComplete: viewModel.allIngredientsChecked
            )

            if recipe.ingredients.isEmpty {
                Text("No ingredients listed.")
                    .foregroundStyle(.secondary)
            }

            ForEach(Array(recipe.ingredients.enumerated()), id: \.offset) { index, ingredient in
                let isChecked = viewModel.isIngredientChecked(index)
                Button {
                    withAnimation(.snappy) { viewModel.toggleIngredient(index) }
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Image(systemName: isChecked ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(isChecked ? Color.green : Color.secondary)
                            .font(.title3)
                        Text(ingredient)
                            .strikethrough(isChecked)
                            .foregroundStyle(isChecked ? Color.secondary : Color.primary)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(ingredient)
                .accessibilityValue(isChecked ? "Checked" : "Not checked")
                .accessibilityHint("Double-tap to toggle")
            }
        }
    }

    private var instructionsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader(
                title: "Instructions",
                detail: viewModel.stepProgressText,
                isComplete: !recipe.instructions.isEmpty
                    && viewModel.completedSteps.count == recipe.instructions.count
            )

            if recipe.instructions.isEmpty {
                Text("No instructions listed.")
                    .foregroundStyle(.secondary)
            }

            ForEach(Array(recipe.instructions.enumerated()), id: \.offset) { index, step in
                let isDone = viewModel.isStepCompleted(index)
                Button {
                    withAnimation(.snappy) { viewModel.toggleStep(index) }
                } label: {
                    HStack(alignment: .top, spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(isDone ? Color.green : Color.accentColor)
                                .frame(width: 28, height: 28)
                            if isDone {
                                Image(systemName: "checkmark")
                                    .font(.footnote.bold())
                            } else {
                                Text("\(index + 1)")
                                    .font(.footnote.bold())
                            }
                        }
                        .foregroundStyle(.white)

                        Text(step)
                            .foregroundStyle(isDone ? Color.secondary : Color.primary)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Step \(index + 1): \(step)")
                .accessibilityValue(isDone ? "Done" : "Not done")
                .accessibilityHint("Double-tap to toggle")
            }
        }
    }
}

// MARK: - Supporting views

private struct StatTile: View {
    let stat: RecipeDetailViewModel.Stat

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: stat.systemImage)
                .font(.title3)
                .foregroundStyle(Color.accentColor)
            Text(stat.value)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(stat.title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

private struct SectionHeader: View {
    let title: String
    let detail: String
    let isComplete: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.title2.bold())
            Spacer()
            Label(detail, systemImage: isComplete ? "checkmark.seal.fill" : "checklist")
                .font(.footnote)
                .foregroundStyle(isComplete ? Color.green : Color.secondary)
                .contentTransition(.numericText())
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
