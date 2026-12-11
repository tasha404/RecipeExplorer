import SwiftUI

/// Star rating with review count, e.g. "★ 4.6 (98)".
struct RatingLabel: View {
    let rating: Double
    let reviewCount: Int

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "star.fill")
                .foregroundStyle(.yellow)
            Text(rating, format: .number.precision(.fractionLength(1)))
                .foregroundStyle(.primary)
            Text("(\(reviewCount))")
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Rated \(rating, specifier: "%.1f") from \(reviewCount) reviews"))
    }
}
