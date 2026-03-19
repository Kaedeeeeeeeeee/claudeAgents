import SwiftUI

struct MessageBubbleView: View {
    let message: ChatMessage

    var body: some View {
        if message.role == .system {
            systemMessageView
        } else {
            chatMessageView
        }
    }

    private var systemMessageView: some View {
        HStack {
            Spacer()
            VStack(spacing: 4) {
                ForEach(message.blocks) { block in
                    if case .text(_, let content) = block {
                        TextContentView(text: content)
                            .font(.caption)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color(nsColor: .controlBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private var chatMessageView: some View {
        if message.role == .user {
            userMessageView
        } else {
            assistantMessageView
        }
    }

    // User message: right-aligned with bubble
    private var userMessageView: some View {
        HStack {
            Spacer(minLength: 60)
            VStack(alignment: .trailing, spacing: 6) {
                ForEach(message.blocks) { block in
                    switch block {
                    case .text(_, let content):
                        TextContentView(text: content)
                    case .toolUse(_, let name, let input):
                        ToolUseBlockView(name: name, input: input)
                    case .toolResult(_, _, let content):
                        ToolResultBlockView(content: content)
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color(nsColor: .controlBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 4)
    }

    // Claude message: left-aligned with avatar
    private var assistantMessageView: some View {
        HStack(alignment: .top, spacing: 10) {
            claudeAvatar

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Claude")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)

                    if message.isStreaming {
                        ProgressView()
                            .scaleEffect(0.5)
                            .frame(width: 12, height: 12)
                    }

                    Spacer()
                }

                ForEach(message.blocks) { block in
                    switch block {
                    case .text(_, let content):
                        TextContentView(text: content)
                    case .toolUse(_, let name, let input):
                        ToolUseBlockView(name: name, input: input)
                    case .toolResult(_, _, let content):
                        ToolResultBlockView(content: content)
                    }
                }
            }

            Spacer(minLength: 60)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private var claudeAvatar: some View {
        Circle()
            .fill(Color(red: 0.85, green: 0.55, blue: 0.35))
            .frame(width: 28, height: 28)
            .overlay {
                Image(systemName: "asterisk")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)
            }
    }
}
