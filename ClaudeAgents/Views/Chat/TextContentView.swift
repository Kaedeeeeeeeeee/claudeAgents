import SwiftUI

struct TextContentView: View {
    let text: String

    var body: some View {
        if #available(macOS 15.0, *) {
            // Use AttributedString markdown rendering
            if let attributed = try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)) {
                Text(attributed)
                    .textSelection(.enabled)
                    .font(.body)
            } else {
                Text(text)
                    .textSelection(.enabled)
                    .font(.body)
            }
        } else {
            Text(markdownToAttributed(text))
                .textSelection(.enabled)
                .font(.body)
        }
    }

    private func markdownToAttributed(_ text: String) -> AttributedString {
        (try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
            ?? AttributedString(text)
    }
}
