import Foundation

struct Project: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var path: String
    var createdAt: Date
    var lastOpenedAt: Date

    init(id: UUID = UUID(), name: String, path: String) {
        self.id = id
        self.name = name
        self.path = path
        self.createdAt = Date()
        self.lastOpenedAt = Date()
    }

    var displayPath: String {
        (path as NSString).abbreviatingWithTildeInPath
    }

    var directoryURL: URL {
        URL(fileURLWithPath: path, isDirectory: true)
    }
}
