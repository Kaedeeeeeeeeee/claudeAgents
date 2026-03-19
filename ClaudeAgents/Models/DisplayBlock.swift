import Foundation

enum DisplayBlock: Identifiable, Codable {
    case text(id: String, content: String)
    case toolUse(id: String, name: String, input: String)
    case toolResult(id: String, toolUseId: String, content: String)

    var id: String {
        switch self {
        case .text(let id, _): return id
        case .toolUse(let id, _, _): return id
        case .toolResult(let id, _, _): return id
        }
    }

    var textContent: String? {
        if case .text(_, let content) = self { return content }
        return nil
    }
}
