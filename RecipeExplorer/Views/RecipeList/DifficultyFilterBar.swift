import SwiftUI

/// Horizontal row of chips for filtering the list by difficulty.
/// Filtering itself happens client-side in `RecipeListViewModel`.
struct DifficultyFilterBar: View {
    let options: [String]
    @Binding var selection: String?
    let count: (String?) -> Int

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(
                    title: "All",
                    count: count(nil),
                    tint: .accentColor,
                    isSelected: selection == nil
                ) {
                    select(nil)
                }

                ForEach(options, id: \.self) { option in
                    FilterChip(
                        title: option,
                        count: count(option),
                        tint: Difficulty(apiValue: option)?.color ?? .accentColor,
                        isSelected: selection == option
                    ) {
                        // Tapping the selected chip again clears the filter.
                        select(selection == option ? nil : option)
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
        .background(.bar)
    }

    private func select(_ value: String?) {
        withAnimation(.snappy) { selection = value }
    }
}

private struct FilterChip: View {
    let title: String
    let count: Int
    let tint: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Text(title)
                Text("\(count)")
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(
                        (isSelected ? Color.white.opacity(0.25) : tint.opacity(0.15)),
                        in: Capsule()
                    )
            }
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .foregroundStyle(isSelected ? Color.white : tint)
            .background(isSelected ? tint : tint.opacity(0.1), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title), \(count) recipes")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
