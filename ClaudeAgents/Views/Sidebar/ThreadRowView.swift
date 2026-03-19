import SwiftUI

struct ThreadRowView: View {
    let thread: ConversationThread
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 0) {
            // Leading accent bar for selected state
            RoundedRectangle(cornerRadius: 1.5)
                .fill(isSelected ? Color.accentColor : Color.clear)
                .frame(width: 3)
                .padding(.vertical, 2)

            HStack(spacing: 8) {
                Text(thread.title)
                    .font(.callout)
                    .fontWeight(isSelected ? .medium : .regular)
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Spacer()

                Text(thread.relativeTimeString)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 8)
        }
        .background(isSelected ? Color.primary.opacity(0.08) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}
