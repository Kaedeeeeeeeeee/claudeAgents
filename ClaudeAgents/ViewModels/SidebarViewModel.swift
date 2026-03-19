import Foundation
import SwiftUI

@MainActor
@Observable
class SidebarViewModel {
    var projects: [Project] = []
    var selectedProjectId: UUID?
    var selectedThreadId: UUID?
    var threads: [ConversationThread] = []
    var isLoading = false
    var expandedProjectIds: Set<UUID> = []

    private let persistence: PersistenceService

    init(persistence: PersistenceService) {
        self.persistence = persistence
    }

    var selectedProject: Project? {
        projects.first { $0.id == selectedProjectId }
    }

    var selectedThread: ConversationThread? {
        threads.first { $0.id == selectedThreadId }
    }

    // MARK: - Load

    func loadProjects() async {
        do {
            projects = try await persistence.loadProjects()
        } catch {
            print("[Sidebar] Failed to load projects: \(error)")
        }
    }

    func loadThreads() async {
        guard let projectId = selectedProjectId else {
            threads = []
            return
        }
        do {
            threads = try await persistence.loadThreads(forProject: projectId)
        } catch {
            print("[Sidebar] Failed to load threads: \(error)")
        }
    }

    // MARK: - Projects

    func addProject(name: String, path: String) async {
        let project = Project(name: name, path: path)
        projects.insert(project, at: 0)
        do {
            try await persistence.saveProject(project)
        } catch {
            print("[Sidebar] Failed to save project: \(error)")
        }
        selectProject(project.id)
    }

    func selectProject(_ id: UUID) {
        selectedProjectId = id
        selectedThreadId = nil
        expandedProjectIds.insert(id)
        Task { await loadThreads() }
    }

    func toggleProjectExpanded(_ id: UUID) {
        if expandedProjectIds.contains(id) {
            expandedProjectIds.remove(id)
        } else {
            expandedProjectIds.insert(id)
        }
    }

    func deleteProject(_ id: UUID) async {
        projects.removeAll { $0.id == id }
        if selectedProjectId == id {
            selectedProjectId = nil
            selectedThreadId = nil
            threads = []
        }
        do {
            try await persistence.deleteProject(id)
        } catch {
            print("[Sidebar] Failed to delete project: \(error)")
        }
    }

    // MARK: - Threads

    func createThread(model: String? = nil) async -> ConversationThread? {
        guard let projectId = selectedProjectId else { return nil }
        let thread = ConversationThread(projectId: projectId, model: model)
        threads.insert(thread, at: 0)
        selectedThreadId = thread.id
        do {
            try await persistence.saveThread(thread)
        } catch {
            print("[Sidebar] Failed to save thread: \(error)")
        }
        return thread
    }

    func selectThread(_ id: UUID) {
        selectedThreadId = id
    }

    func deleteThread(_ id: UUID) async {
        threads.removeAll { $0.id == id }
        if selectedThreadId == id {
            selectedThreadId = nil
        }
        do {
            try await persistence.deleteThread(id)
        } catch {
            print("[Sidebar] Failed to delete thread: \(error)")
        }
    }

    func updateThread(_ thread: ConversationThread) {
        if let idx = threads.firstIndex(where: { $0.id == thread.id }) {
            threads[idx] = thread
        }
    }

    // MARK: - Folder Picker

    func pickFolder() async -> (name: String, path: String)? {
        await withCheckedContinuation { continuation in
            DispatchQueue.main.async {
                let panel = NSOpenPanel()
                panel.canChooseDirectories = true
                panel.canChooseFiles = false
                panel.allowsMultipleSelection = false
                panel.message = "Select a project folder"

                if panel.runModal() == .OK, let url = panel.url {
                    continuation.resume(returning: (url.lastPathComponent, url.path))
                } else {
                    continuation.resume(returning: nil)
                }
            }
        }
    }
}
