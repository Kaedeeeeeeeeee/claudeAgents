import SwiftUI

struct CommitView: View {
    @Binding var message: String
    var onCommit: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            TextField("Commit message...", text: $message)
                .textFieldStyle(.roundedBorder)
                .font(.caption)

            Button("Commit", action: onCommit)
                .disabled(message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .font(.caption)
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
        }
        .padding(8)
    }
}
