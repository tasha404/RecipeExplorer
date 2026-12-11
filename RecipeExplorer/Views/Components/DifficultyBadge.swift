import SwiftUI

/// Small coloured capsule showing a recipe's difficulty.
struct DifficultyBadge: View {
    let difficulty: String

    private var tint: Color {
        Difficulty(apiValue: difficulty)?.color ?? .secondary
    }

    var body: some View {
        if !difficulty.isEmpty {
            Text(difficulty)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .foregroundStyle(tint)
                .background(tint.opacity(0.15), in: Capsule())
                .accessibilityLabel("Difficulty: \(difficulty)")
        }
    }
}

#Preview {
    HStack {
        DifficultyBadge(difficulty: "Easy")
        DifficultyBadge(difficulty: "Medium")
        DifficultyBadge(difficulty: "Hard")
    }
}
