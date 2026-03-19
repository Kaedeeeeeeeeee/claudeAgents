import SwiftUI
import SwiftTerm

struct TerminalViewWrapper: NSViewRepresentable {
    let projectPath: String?

    func makeNSView(context: Context) -> LocalProcessTerminalView {
        let terminalView = LocalProcessTerminalView(frame: NSRect(x: 0, y: 0, width: 600, height: 300))
        let shell = ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/zsh"

        var env = Terminal.getEnvironmentVariables(termName: "xterm-256color")
        env.append("NO_COLOR=1")

        let workDir = projectPath ?? FileManager.default.homeDirectoryForCurrentUser.path

        terminalView.startProcess(
            executable: shell,
            args: [],
            environment: env,
            execName: "-" + (shell as NSString).lastPathComponent,
            currentDirectory: workDir
        )

        // Style
        terminalView.font = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)

        return terminalView
    }

    func updateNSView(_ nsView: LocalProcessTerminalView, context: Context) {
        // Terminal manages itself once started
    }
}

struct TerminalPanelView: View {
    @Bindable var viewModel: TerminalViewModel

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Terminal")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                Spacer()
                Button {
                    viewModel.hide()
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)

            Divider()

            TerminalViewWrapper(projectPath: viewModel.projectPath)
                .frame(minHeight: 200, maxHeight: 400)
        }
    }
}
