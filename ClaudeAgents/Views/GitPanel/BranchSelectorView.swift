import SwiftUI

struct BranchSelectorView: View {
    let currentBranch: String
    let branches: [String]
    var onCheckout: (String) -> Void

    var body: some View {
        Menu {
            ForEach(branches, id: \.self) { branch in
                Button {
                    onCheckout(branch)
                } label: {
                    HStack {
                        Text(branch)
                        if branch == currentBranch {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "arrow.triangle.branch")
                    .font(.caption)
                Text(currentBranch)
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color(nsColor: .controlBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 4))
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
    }
}
