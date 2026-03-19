import Foundation

@Observable
class AppSettings {
    var claudePath: String = "/Users/user/.local/bin/claude"
    var defaultModel: String = "sonnet"
    var permissionMode: PermissionMode = .default
    var showCostBadges: Bool = true
    var terminalFontSize: Int = 13
    var editorFontSize: Int = 13

    static let availableModels = ["haiku", "sonnet", "opus"]

    enum PermissionMode: String, Codable, CaseIterable {
        case `default` = "default"
        case plan = "plan"
        case acceptEdits = "accept-edits"
        case full = "full"

        var displayName: String {
            switch self {
            case .default: return "Default"
            case .plan: return "Plan"
            case .acceptEdits: return "Accept Edits"
            case .full: return "Full Auto"
            }
        }

        var cliFlag: String? {
            switch self {
            case .default: return nil
            case .plan: return "plan"
            case .acceptEdits: return "accept-edits"
            case .full: return "full"
            }
        }
    }
}
