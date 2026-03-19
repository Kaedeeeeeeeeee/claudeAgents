import SwiftUI

struct ChatInputView: View {
    @Bindable var viewModel: ChatViewModel
    var onSend: () -> Void
    var onSlashCommand: ((SlashCommand) -> Void)?

    var currentBranch: String = ""
    @Binding var permissionMode: AppSettings.PermissionMode
    @Binding var selectedModel: String

    @FocusState private var isFocused: Bool
    @State private var showSlashMenu = false
    @State private var slashQuery = ""
    @State private var selectedCommandIndex = 0

    private var filteredCommands: [SlashCommand] {
        SlashCommand.matching(slashQuery)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Slash command popup (above input)
            if showSlashMenu && !filteredCommands.isEmpty {
                SlashCommandPopupView(
                    commands: filteredCommands,
                    selectedIndex: selectedCommandIndex
                ) { cmd in
                    selectCommand(cmd)
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 4)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            // Unified input container — text + controls + send all inside one rounded box
            VStack(spacing: 0) {
                // Text editor area
                ZStack(alignment: .topLeading) {
                    if viewModel.inputText.isEmpty {
                        Text("Ask Claude or type / for commands...")
                            .foregroundStyle(.placeholder)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 8)
                    }
                    TextEditor(text: $viewModel.inputText)
                        .font(.body)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 36, maxHeight: 120)
                        .fixedSize(horizontal: false, vertical: true)
                        .focused($isFocused)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                }

                // Controls row inside the box
                HStack(spacing: 8) {
                    Button {} label: {
                        Image(systemName: "plus")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("Attach file")

                    modelPill
                    permissionPill

                    Spacer()

                    if viewModel.isStreaming {
                        Button {
                            Task { await viewModel.cancelStreaming() }
                        } label: {
                            Image(systemName: "stop.circle.fill")
                                .font(.title3)
                                .foregroundStyle(.red)
                        }
                        .buttonStyle(.plain)
                        .help("Cancel")
                    } else {
                        Text("⌘↩")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                        Button(action: {
                            if showSlashMenu, !filteredCommands.isEmpty {
                                let cmd = filteredCommands[selectedCommandIndex]
                                selectCommand(cmd)
                            } else {
                                onSend()
                            }
                        }) {
                            Image(systemName: "arrow.up.circle.fill")
                                .font(.title2)
                                .foregroundColor(viewModel.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? .secondary : .accentColor)
                        }
                        .buttonStyle(.plain)
                        .disabled(viewModel.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !showSlashMenu)
                        .help("Send (⌘↩)")
                        .keyboardShortcut(.return, modifiers: .command)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 10)
                .padding(.top, 4)
            }
            .background(Color(nsColor: .controlBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
            )
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            // Status bar below the box
            HStack(spacing: 12) {
                Label("Local", systemImage: "folder")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)

                Text(permissionMode.displayName + " perms")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)

                Spacer()

                if !currentBranch.isEmpty {
                    HStack(spacing: 3) {
                        Image(systemName: "arrow.triangle.branch")
                            .font(.caption2)
                        Text(currentBranch)
                            .font(.caption2)
                    }
                    .foregroundStyle(.tertiary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 6)
        }
        .onAppear { isFocused = true }
        .onChange(of: viewModel.inputText) {
            updateSlashMenu()
        }
        .onKeyPress(.upArrow) {
            guard showSlashMenu else { return .ignored }
            selectedCommandIndex = max(0, selectedCommandIndex - 1)
            return .handled
        }
        .onKeyPress(.downArrow) {
            guard showSlashMenu else { return .ignored }
            selectedCommandIndex = min(filteredCommands.count - 1, selectedCommandIndex + 1)
            return .handled
        }
        .onKeyPress(.return) {
            guard showSlashMenu, !filteredCommands.isEmpty else { return .ignored }
            let cmd = filteredCommands[selectedCommandIndex]
            selectCommand(cmd)
            return .handled
        }
        .onKeyPress(.escape) {
            guard showSlashMenu else { return .ignored }
            showSlashMenu = false
            return .handled
        }
        .onKeyPress(.tab) {
            guard showSlashMenu, !filteredCommands.isEmpty else { return .ignored }
            let cmd = filteredCommands[selectedCommandIndex]
            viewModel.inputText = cmd.name + " "
            showSlashMenu = false
            return .handled
        }
    }

    // MARK: - Model Pill

    private var modelPill: some View {
        Menu {
            ForEach(AppSettings.availableModels, id: \.self) { model in
                Button {
                    selectedModel = model
                } label: {
                    HStack {
                        Text(model.capitalized)
                        if model == selectedModel {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "cpu")
                    .font(.caption2)
                Text(selectedModel.capitalized)
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Color.primary.opacity(0.06))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Permission Pill

    private var permissionPill: some View {
        Menu {
            ForEach(AppSettings.PermissionMode.allCases, id: \.self) { mode in
                Button {
                    permissionMode = mode
                } label: {
                    HStack {
                        Text(mode.displayName)
                        if mode == permissionMode {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "lock.shield")
                    .font(.caption2)
                Text(permissionMode.displayName)
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Color.primary.opacity(0.06))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Helpers

    private func updateSlashMenu() {
        let text = viewModel.inputText
        if text.hasPrefix("/") {
            let query = String(text.dropFirst())
            if !query.contains(" ") {
                slashQuery = query
                selectedCommandIndex = 0
                withAnimation(.easeOut(duration: 0.15)) {
                    showSlashMenu = true
                }
                return
            }
        }
        withAnimation(.easeOut(duration: 0.1)) {
            showSlashMenu = false
        }
    }

    private func selectCommand(_ cmd: SlashCommand) {
        withAnimation(.easeOut(duration: 0.1)) {
            showSlashMenu = false
        }
        viewModel.inputText = ""
        onSlashCommand?(cmd)
    }
}
