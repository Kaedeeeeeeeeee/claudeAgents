import Foundation

struct ChatMessage: Identifiable, Codable {
    let id: UUID
    let role: MessageRole
    var blocks: [DisplayBlock]
    var isStreaming: Bool
    var costUsd: Double?
    var inputTokens: Int?
    var outputTokens: Int?
    var model: String?
    let timestamp: Date

    init(
        id: UUID = UUID(),
        role: MessageRole,
        blocks: [DisplayBlock] = [],
        isStreaming: Bool = false,
        costUsd: Double? = nil,
        inputTokens: Int? = nil,
        outputTokens: Int? = nil,
        model: String? = nil,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.role = role
        self.blocks = blocks
        self.isStreaming = isStreaming
        self.costUsd = costUsd
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.model = model
        self.timestamp = timestamp
    }
}

enum MessageRole: String, Codable {
    case user
    case assistant
    case system
}
