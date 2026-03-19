import SwiftUI

struct MainToolbar: ToolbarContent {
    @Bindable var terminalVM: TerminalViewModel
    @Bindable var gitVM: GitViewModel
    @Binding var showGitPanel: Bool

    var body: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            HStack(spacing: 4) {
                if !gitVM.statusOutput.isEmpty {
                    Text(diffStatsSummary)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Button {
                    showGitPanel.toggle()
                } label: {
                    Image(systemName: "arrow.triangle.branch")
                }
                .help("Toggle Git Panel (⌘⇧G)")
            }
        }

        ToolbarItem(placement: .primaryAction) {
            Button {
                terminalVM.toggle()
            } label: {
                Image(systemName: "terminal")
            }
            .help("Toggle Terminal (⌘J)")
        }
    }

    private var diffStatsSummary: String {
        let lines = gitVM.statusOutput.components(separatedBy: "\n").filter { !$0.isEmpty }
        let count = lines.count
        if count == 0 { return "" }
        return "\(count) changed"
    }
}
