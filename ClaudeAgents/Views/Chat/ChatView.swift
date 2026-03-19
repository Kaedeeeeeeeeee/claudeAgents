import SwiftUI

struct ChatView: View {
    @Bindable var viewModel: ChatViewModel
    let projectPath: String
    let projectName: String
    var currentBranch: String = ""
    @Binding var permissionMode: AppSettings.PermissionMode

    private let suggestions: [(emoji: String, description: String, prompt: String)] = [
        ("🐛", "Find and fix bugs in my code", "Find and fix any bugs in this project"),
        ("✨", "Add a new feature", "Help me add a new feature to this project"),
        ("🔍", "Explain how this codebase works", "Give me an overview of how this codebase is structured and works"),
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            chatToolbar

            // Messages
            if viewModel.messages.isEmpty {
                emptyState
            } else {
                messageList
            }

            // Input
            ChatInputView(
                viewModel: viewModel,
                onSend: {
                    Task {
                        await viewModel.sendMessage(projectPath: projectPath)
                    }
                },
                onSlashCommand: { command in
                    Task {
                        await viewModel.handleSlashCommand(command, projectPath: projectPath)
                    }
                },
                currentBranch: currentBranch,
                permissionMode: $permissionMode,
                selectedModel: $viewModel.currentModel
            )
        }
    }

    private var chatToolbar: some View {
        HStack {
            // Thread title on left
            Text(viewModel.messages.isEmpty ? "New Thread" : (viewModel.messages.first(where: { $0.role == .user })?.blocks.compactMap(\.textContent).first.map { String($0.prefix(40)) } ?? "Thread"))
                .font(.callout)
                .fontWeight(.medium)
                .lineLimit(1)

            Spacer()

            if viewModel.totalCostUsd > 0 {
                CostBadgeView(cost: viewModel.totalCostUsd)
            }

            if viewModel.sessionId != nil {
                Image(systemName: "link")
                    .font(.caption)
                    .foregroundStyle(.green)
                    .help("Session active")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()

            VStack(spacing: 4) {
                Text("Let's build")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)

                Text(projectName)
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 8) {
                ForEach(suggestions, id: \.prompt) { suggestion in
                    SuggestionCardView(
                        emoji: suggestion.emoji,
                        description: suggestion.description
                    ) {
                        viewModel.inputText = suggestion.prompt
                        Task {
                            await viewModel.sendMessage(projectPath: projectPath)
                        }
                    }
                }
            }
            .frame(maxWidth: 400)
            .padding(.horizontal, 16)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .center, spacing: 12) {
                    ForEach(viewModel.messages) { message in
                        MessageBubbleView(message: message)
                            .id(message.id)
                    }
                }
                .padding(.vertical, 12)
                .padding(.horizontal, 16)
            }
            .onChange(of: viewModel.messages.count) {
                if let last = viewModel.messages.last {
                    withAnimation {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
            .onChange(of: viewModel.messages.last?.blocks.count) {
                if let last = viewModel.messages.last {
                    withAnimation {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
        }
    }
}
