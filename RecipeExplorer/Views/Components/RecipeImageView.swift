import SwiftUI

/// Remote recipe image with loading and failure placeholders.
/// Uses `AsyncImage`; responses are cached by the enlarged `URLCache`
/// configured in `RecipeExplorerApp`.
struct RecipeImageView: View {
    let url: URL?

    var body: some View {
        AsyncImage(url: url, transaction: Transaction(animation: .easeInOut(duration: 0.25))) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .scaledToFill()
            case .failure:
                placeholder(systemImage: "photo")
            case .empty:
                placeholder(systemImage: "fork.knife")
                    .overlay { ProgressView() }
            @unknown default:
                placeholder(systemImage: "photo")
            }
        }
        .accessibilityHidden(true)
    }

    private func placeholder(systemImage: String) -> some View {
        ZStack {
            Rectangle()
                .fill(Color(.secondarySystemBackground))
            Image(systemName: systemImage)
                .font(.title2)
                .foregroundStyle(.tertiary)
        }
    }
}
