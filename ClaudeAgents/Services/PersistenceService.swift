import Foundation

actor PersistenceService {
    private let baseURL: URL

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        baseURL = appSupport.appendingPathComponent("ClaudeAgents", isDirectory: true)

        // Ensure directories exist
        let fm = FileManager.default
        try? fm.createDirectory(at: baseURL, withIntermediateDirectories: true)
        try? fm.createDirectory(at: projectsURL, withIntermediateDirectories: true)
        try? fm.createDirectory(at: threadsURL, withIntermediateDirectories: true)
    }

    private var projectsURL: URL { baseURL.appendingPathComponent("projects", isDirectory: true) }
    private var threadsURL: URL { baseURL.appendingPathComponent("threads", isDirectory: true) }
    private var settingsURL: URL { baseURL.appendingPathComponent("settings.json") }

    // MARK: - Projects

    func saveProject(_ project: Project) throws {
        let url = projectsURL.appendingPathComponent("\(project.id.uuidString).json")
        let data = try JSONEncoder.pretty.encode(project)
        try data.write(to: url)
    }

    func loadProjects() throws -> [Project] {
        let fm = FileManager.default
        guard fm.fileExists(atPath: projectsURL.path) else { return [] }
        let files = try fm.contentsOfDirectory(at: projectsURL, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "json" }

        return files.compactMap { url in
            guard let data = try? Data(contentsOf: url) else { return nil }
            return try? JSONDecoder().decode(Project.self, from: data)
        }.sorted { $0.lastOpenedAt > $1.lastOpenedAt }
    }

    func deleteProject(_ id: UUID) throws {
        let url = projectsURL.appendingPathComponent("\(id.uuidString).json")
        try? FileManager.default.removeItem(at: url)

        // Delete associated threads
        let threads = try loadThreads(forProject: id)
        for thread in threads {
            try? deleteThread(thread.id)
        }
    }

    // MARK: - Threads

    func saveThread(_ thread: ConversationThread) throws {
        let url = threadsURL.appendingPathComponent("\(thread.id.uuidString).json")
        let data = try JSONEncoder.pretty.encode(thread)
        try data.write(to: url)
    }

    func loadThreads(forProject projectId: UUID) throws -> [ConversationThread] {
        let fm = FileManager.default
        guard fm.fileExists(atPath: threadsURL.path) else { return [] }
        let files = try fm.contentsOfDirectory(at: threadsURL, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "json" }

        return files.compactMap { url in
            guard let data = try? Data(contentsOf: url),
                  let thread = try? JSONDecoder().decode(ConversationThread.self, from: data),
                  thread.projectId == projectId else { return nil }
            return thread
        }.sorted { $0.updatedAt > $1.updatedAt }
    }

    func loadThread(_ id: UUID) throws -> ConversationThread? {
        let url = threadsURL.appendingPathComponent("\(id.uuidString).json")
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(ConversationThread.self, from: data)
    }

    func deleteThread(_ id: UUID) throws {
        let url = threadsURL.appendingPathComponent("\(id.uuidString).json")
        try? FileManager.default.removeItem(at: url)
    }
}

extension JSONEncoder {
    static let pretty: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()
}
