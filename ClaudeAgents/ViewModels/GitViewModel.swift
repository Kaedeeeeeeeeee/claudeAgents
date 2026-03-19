import Foundation

@MainActor
@Observable
class GitViewModel {
    var isGitRepo = false
    var currentBranch = ""
    var branches: [String] = []
    var statusOutput = ""
    var diffOutput = ""
    var showStagedDiff = false
    var commitMessage = ""
    var isLoading = false
    var error: String?

    private let gitService: GitService
    private var projectPath: String?

    init(gitService: GitService) {
        self.gitService = gitService
    }

    func setProject(path: String) {
        projectPath = path
        Task { await refresh() }
    }

    func refresh() async {
        guard let path = projectPath else { return }
        isLoading = true
        defer { isLoading = false }

        isGitRepo = await gitService.isGitRepo(at: path)
        guard isGitRepo else { return }

        do {
            currentBranch = try await gitService.currentBranch(in: path)
            branches = try await gitService.branches(in: path)
            statusOutput = try await gitService.status(in: path)
            diffOutput = try await gitService.diff(in: path, staged: showStagedDiff)
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }

    func toggleDiffType() async {
        showStagedDiff.toggle()
        guard let path = projectPath else { return }
        do {
            diffOutput = try await gitService.diff(in: path, staged: showStagedDiff)
        } catch {
            self.error = error.localizedDescription
        }
    }

    func checkoutBranch(_ branch: String) async {
        guard let path = projectPath else { return }
        do {
            try await gitService.checkout(branch: branch, in: path)
            await refresh()
        } catch {
            self.error = error.localizedDescription
        }
    }

    func commit() async {
        guard let path = projectPath, !commitMessage.isEmpty else { return }
        do {
            try await gitService.commit(message: commitMessage, in: path)
            commitMessage = ""
            await refresh()
        } catch {
            self.error = error.localizedDescription
        }
    }
}
