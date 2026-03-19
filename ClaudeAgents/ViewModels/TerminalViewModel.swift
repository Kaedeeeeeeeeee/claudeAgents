import Foundation

@MainActor
@Observable
class TerminalViewModel {
    var isVisible = false
    var projectPath: String?

    func toggle() {
        isVisible.toggle()
    }

    func show() {
        isVisible = true
    }

    func hide() {
        isVisible = false
    }

    func setProject(path: String) {
        projectPath = path
    }
}
