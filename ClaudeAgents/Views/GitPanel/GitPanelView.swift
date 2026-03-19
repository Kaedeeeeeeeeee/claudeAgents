import SwiftUI

struct GitPanelView: View {
    @Bindable var viewModel: GitViewModel

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Git")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)

                Spacer()

                if viewModel.isGitRepo {
                    BranchSelectorView(
                        currentBranch: viewModel.currentBranch,
                        branches: viewModel.branches
                    ) { branch in
                        Task { await viewModel.checkoutBranch(branch) }
                    }
                }

                Button {
                    Task { await viewModel.refresh() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.caption)
                }
                .buttonStyle(.plain)
                .help("Refresh")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            Divider()

            if !viewModel.isGitRepo {
                VStack {
                    Spacer()
                    Image(systemName: "arrow.triangle.branch")
                        .font(.title2)
                        .foregroundStyle(.quaternary)
                    Text("Not a Git repository")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                // Status
                if !viewModel.statusOutput.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Status")
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 12)
                            .padding(.top, 8)

                        Text(viewModel.statusOutput)
                            .font(.system(.caption2, design: .monospaced))
                            .padding(.horizontal, 12)
                            .textSelection(.enabled)
                    }

                    Divider()
                        .padding(.vertical, 4)
                }

                // Diff toggle
                HStack {
                    Picker("", selection: Binding(
                        get: { viewModel.showStagedDiff },
                        set: { _ in Task { await viewModel.toggleDiffType() } }
                    )) {
                        Text("Unstaged").tag(false)
                        Text("Staged").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .controlSize(.small)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 4)

                // Diff
                if viewModel.diffOutput.isEmpty {
                    VStack {
                        Spacer()
                        Text("No changes")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    DiffView(diff: viewModel.diffOutput)
                }

                Divider()

                // Commit
                CommitView(message: $viewModel.commitMessage) {
                    Task { await viewModel.commit() }
                }
            }

            if let error = viewModel.error {
                Text(error)
                    .font(.caption2)
                    .foregroundStyle(.red)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 4)
            }
        }
        .frame(minWidth: 250)
    }
}
