import SwiftUI

struct SidebarView: View {
    @Bindable var viewModel: SidebarViewModel

    var body: some View {
        VStack(spacing: 0) {
            // Top action buttons
            topActions

            // Section header
            threadsSectionHeader

            // Scrollable project groups with nested threads
            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(viewModel.projects) { project in
                        projectGroup(project)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
            }

            Spacer(minLength: 0)

            // Bottom actions
            bottomActions
        }
        .frame(minWidth: 220)
    }

    // MARK: - Top Actions

    private var topActions: some View {
        HStack(spacing: 12) {
            Button {
                Task { _ = await viewModel.createThread() }
            } label: {
                Label("New thread", systemImage: "square.and.pencil")
                    .font(.callout)
            }
            .buttonStyle(.plain)
            .disabled(viewModel.selectedProjectId == nil)
            .help("New Thread (⌘N)")

            Spacer()

            Button {} label: {
                Image(systemName: "clock")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("Automations")

            Button {} label: {
                Image(systemName: "square.grid.2x2")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("Skills")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    // MARK: - Threads Section Header

    private var threadsSectionHeader: some View {
        HStack {
            Text("Threads")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }

    // MARK: - Project Group (collapsible)

    private func projectGroup(_ project: Project) -> some View {
        let isExpanded = viewModel.expandedProjectIds.contains(project.id)
        let isSelected = viewModel.selectedProjectId == project.id

        return VStack(spacing: 0) {
            // Project header row
            HStack(spacing: 6) {
                Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .frame(width: 12)

                ProjectRowView(project: project, isSelected: isSelected)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                viewModel.selectProject(project.id)
            }
            .contextMenu {
                Button("Remove Project") {
                    Task { await viewModel.deleteProject(project.id) }
                }
            }

            // Nested threads
            if isExpanded && isSelected {
                if viewModel.threads.isEmpty {
                    Text("No threads yet")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .padding(.leading, 28)
                        .padding(.vertical, 4)
                } else {
                    VStack(spacing: 1) {
                        ForEach(viewModel.threads) { thread in
                            ThreadRowView(
                                thread: thread,
                                isSelected: viewModel.selectedThreadId == thread.id
                            )
                            .padding(.leading, 18)
                            .onTapGesture {
                                viewModel.selectThread(thread.id)
                            }
                            .contextMenu {
                                Button("Delete Thread") {
                                    Task { await viewModel.deleteThread(thread.id) }
                                }
                            }
                        }
                    }
                    .padding(.top, 2)
                }
            }
        }
    }

    // MARK: - Bottom Actions

    private var bottomActions: some View {
        VStack(spacing: 0) {
            Button {
                Task {
                    if let folder = await viewModel.pickFolder() {
                        await viewModel.addProject(name: folder.name, path: folder.path)
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "plus.circle")
                        .font(.callout)
                    Text("New project")
                        .font(.callout)
                }
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
            }
            .buttonStyle(.plain)

            Button {
                // Settings action — handled by menu bar / settings window
                NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "gearshape")
                        .font(.callout)
                    Text("Settings")
                        .font(.callout)
                }
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }
}
