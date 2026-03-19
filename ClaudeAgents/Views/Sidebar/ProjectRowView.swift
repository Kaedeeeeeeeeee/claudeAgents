import SwiftUI

struct ProjectRowView: View {
    let project: Project
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "folder.fill")
                .foregroundColor(isSelected ? .accentColor : .secondary)
                .font(.callout)
            Text(project.name)
                .font(.callout)
                .fontWeight(isSelected ? .medium : .regular)
                .foregroundStyle(.primary)
                .lineLimit(1)
            Spacer()
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(isSelected ? Color.primary.opacity(0.06) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}
