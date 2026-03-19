import SwiftUI

struct ContentView: View {
    @State var sidebarVM: SidebarViewModel
    @State var chatVM: ChatViewModel
    @State var gitVM: GitViewModel
    @State var terminalVM: TerminalViewModel
    @State var settings: AppSettings

    @State private var showGitPanel = false

    init(
        cliService: ClaudeCLIService,
        persistence: PersistenceService,
        gitService: GitService,
        settings: AppSettings
    ) {
        _sidebarVM = State(initialValue: SidebarViewModel(persistence: persistence))
        _chatVM = State(initialValue: ChatViewModel(cliService: cliService, persistence: persistence))
        _gitVM = State(initialValue: GitViewModel(gitService: gitService))
        _terminalVM = State(initialValue: TerminalViewModel())
        _settings = State(initialValue: settings)
    }

    var body: some View {
        NavigationSplitView {
            SidebarView(viewModel: sidebarVM)
                .navigationSplitViewColumnWidth(min: 240, ideal: 260, max: 300)
                .navigationTitle("")
                .toolbarBackground(.hidden, for: .windowToolbar)
        } detail: {
            HSplitView {
                // Center: Chat
                chatPanel
                    .frame(minWidth: 400)

                // Right: Git panel (togglable)
                if showGitPanel {
                    GitPanelView(viewModel: gitVM)
                        .frame(minWidth: 250, maxWidth: 350)
                }
            }
            .safeAreaInset(edge: .bottom) {
                if terminalVM.isVisible {
                    TerminalPanelView(viewModel: terminalVM)
                        .transition(.move(edge: .bottom))
                }
            }
        }
        .toolbar {
            MainToolbar(
                terminalVM: terminalVM,
                gitVM: gitVM,
                showGitPanel: $showGitPanel
            )
        }
        .frame(minWidth: 800, minHeight: 500)
        .task {
            await sidebarVM.loadProjects()
        }
        .onChange(of: sidebarVM.selectedProjectId) {
            if let project = sidebarVM.selectedProject {
                gitVM.setProject(path: project.path)
                terminalVM.setProject(path: project.path)
            }
        }
        .onChange(of: sidebarVM.selectedThreadId) {
            if let thread = sidebarVM.selectedThread {
                chatVM.setThread(thread)
            } else {
                chatVM.clear()
            }
        }
        .onAppear {
            NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
                if event.modifierFlags.contains(.command) {
                    switch event.charactersIgnoringModifiers {
                    case "j":
                        terminalVM.toggle()
                        return nil
                    case "n":
                        Task { _ = await sidebarVM.createThread(model: settings.defaultModel) }
                        return nil
                    default:
                        break
                    }
                }
                if event.modifierFlags.contains([.command, .shift]) {
                    if event.charactersIgnoringModifiers == "g" {
                        showGitPanel.toggle()
                        return nil
                    }
                }
                return event
            }
        }
    }

    @ViewBuilder
    private var chatPanel: some View {
        if let project = sidebarVM.selectedProject {
            if sidebarVM.selectedThreadId != nil {
                ChatView(
                    viewModel: chatVM,
                    projectPath: project.path,
                    projectName: project.name,
                    currentBranch: gitVM.currentBranch,
                    permissionMode: Binding(
                        get: { settings.permissionMode },
                        set: { settings.permissionMode = $0 }
                    )
                )
            } else {
                noThreadSelected
            }
        } else {
            noProjectSelected
        }
    }

    private var noProjectSelected: some View {
        VStack(spacing: 16) {
            Image(systemName: "folder.badge.plus")
                .font(.system(size: 48))
                .foregroundStyle(.quaternary)
            Text("Let's build something")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundStyle(.primary)
            Text("Add a project folder to get started")
                .font(.callout)
                .foregroundStyle(.secondary)
            if #available(macOS 26.0, *) {
                Button {
                    Task {
                        if let folder = await sidebarVM.pickFolder() {
                            await sidebarVM.addProject(name: folder.name, path: folder.path)
                        }
                    }
                } label: {
                    Label("Add Project", systemImage: "plus")
                }
                .buttonStyle(.glassProminent)
            } else {
                Button {
                    Task {
                        if let folder = await sidebarVM.pickFolder() {
                            await sidebarVM.addProject(name: folder.name, path: folder.path)
                        }
                    }
                } label: {
                    Label("Add Project", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var noThreadSelected: some View {
        VStack(spacing: 16) {
            Text("Let's build")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundStyle(.primary)

            if let project = sidebarVM.selectedProject {
                Text(project.name)
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }

            Button("New Thread") {
                Task { _ = await sidebarVM.createThread(model: settings.defaultModel) }
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut("n", modifiers: .command)

            Text("or press ⌘N")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
