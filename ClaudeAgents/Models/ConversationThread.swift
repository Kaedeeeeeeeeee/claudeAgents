import Foundation

struct ConversationThread: Identifiable, Codable, Hashable {
    let id: UUID
    let projectId: UUID
    var title: String
    var sessionId: String?
    var messages: [ChatMessage]
    var createdAt: Date
    var updatedAt: Date
    var model: String?
    var totalCostUsd: Double

    init(
        id: UUID = UUID(),
        projectId: UUID,
        title: String = "New Thread",
        sessionId: String? = nil,
        model: String? = nil
    ) {
        self.id = id
        self.projectId = projectId
        self.title = title
        self.sessionId = sessionId
        self.messages = []
        self.createdAt = Date()
        self.updatedAt = Date()
        self.model = model
        self.totalCostUsd = 0
    }

    static func == (lhs: ConversationThread, rhs: ConversationThread) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    var lastMessage: ChatMessage? {
        messages.last
    }

    var preview: String {
        if let first = messages.first(where: { $0.role == .user }),
           let text = first.blocks.compactMap(\.textContent).first {
            return String(text.prefix(80))
        }
        return "Empty conversation"
    }

    var relativeTimeString: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: updatedAt, relativeTo: Date())
    }
}
