import Foundation

struct SlashCommand: Identifiable, Hashable {
    let id: String
    let name: String
    let description: String
    let icon: String
    let category: Category

    enum Category: String, CaseIterable {
        case conversation = "Conversation"
        case session = "Session"
        case config = "Configuration"
        case tools = "Tools"
        case skill = "Skill"
    }

    /// Whether this command is handled locally in the app vs sent to CLI
    var isLocal: Bool {
        switch id {
        case "clear", "cost", "model": return true
        default: return false
        }
    }

    static let builtIn: [SlashCommand] = [
        // Conversation
        SlashCommand(id: "clear", name: "/clear", description: "Clear conversation history", icon: "trash", category: .conversation),
        SlashCommand(id: "compact", name: "/compact", description: "Compact conversation context", icon: "arrow.down.right.and.arrow.up.left", category: .conversation),
        SlashCommand(id: "cost", name: "/cost", description: "Show token usage and cost", icon: "dollarsign.circle", category: .conversation),

        // Session
        SlashCommand(id: "resume", name: "/resume", description: "Resume a previous session", icon: "arrow.clockwise", category: .session),
        SlashCommand(id: "status", name: "/status", description: "Show session status info", icon: "info.circle", category: .session),
        SlashCommand(id: "login", name: "/login", description: "Switch Anthropic account", icon: "person.circle", category: .session),
        SlashCommand(id: "logout", name: "/logout", description: "Sign out of Anthropic", icon: "person.slash", category: .session),

        // Configuration
        SlashCommand(id: "config", name: "/config", description: "View/modify configuration", icon: "gearshape", category: .config),
        SlashCommand(id: "model", name: "/model", description: "Switch Claude model", icon: "cpu", category: .config),
        SlashCommand(id: "permissions", name: "/permissions", description: "View/modify permissions", icon: "lock.shield", category: .config),
        SlashCommand(id: "memory", name: "/memory", description: "Edit CLAUDE.md memory files", icon: "brain", category: .config),

        // Tools
        SlashCommand(id: "init", name: "/init", description: "Initialize project with CLAUDE.md", icon: "doc.badge.plus", category: .tools),
        SlashCommand(id: "review", name: "/review", description: "Review a pull request", icon: "eyes", category: .tools),
        SlashCommand(id: "doctor", name: "/doctor", description: "Check Claude Code health", icon: "stethoscope", category: .tools),
        SlashCommand(id: "bug", name: "/bug", description: "Report a bug", icon: "ladybug", category: .tools),
        SlashCommand(id: "terminal-setup", name: "/terminal-setup", description: "Install shell integration", icon: "terminal", category: .tools),
        SlashCommand(id: "vim", name: "/vim", description: "Toggle vim keybindings", icon: "keyboard", category: .tools),
    ]

    /// Filter commands by query (the text after "/")
    static func matching(_ query: String) -> [SlashCommand] {
        if query.isEmpty { return builtIn }
        let lower = query.lowercased()
        return builtIn.filter {
            $0.id.lowercased().contains(lower)
            || $0.description.lowercased().contains(lower)
        }
    }
}
