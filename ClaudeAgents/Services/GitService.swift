import Foundation

actor GitService {
    func run(_ args: [String], in directory: String) async throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        process.arguments = args
        process.currentDirectoryURL = URL(fileURLWithPath: directory)

        let stdout = Pipe()
        let stderr = Pipe()
        process.standardOutput = stdout
        process.standardError = stderr

        try process.run()
        process.waitUntilExit()

        let outputData = stdout.fileHandleForReading.readDataToEndOfFile()
        let output = String(data: outputData, encoding: .utf8) ?? ""

        if process.terminationStatus != 0 {
            let errorData = stderr.fileHandleForReading.readDataToEndOfFile()
            let errorOutput = String(data: errorData, encoding: .utf8) ?? ""
            throw GitError.commandFailed(status: process.terminationStatus, output: errorOutput)
        }

        return output.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func isGitRepo(at path: String) async -> Bool {
        do {
            _ = try await run(["rev-parse", "--git-dir"], in: path)
            return true
        } catch {
            return false
        }
    }

    func currentBranch(in directory: String) async throws -> String {
        try await run(["branch", "--show-current"], in: directory)
    }

    func branches(in directory: String) async throws -> [String] {
        let output = try await run(["branch", "--format=%(refname:short)"], in: directory)
        return output.components(separatedBy: "\n").filter { !$0.isEmpty }
    }

    func status(in directory: String) async throws -> String {
        try await run(["status", "--short"], in: directory)
    }

    func diff(in directory: String, staged: Bool = false) async throws -> String {
        var args = ["diff"]
        if staged { args.append("--staged") }
        return try await run(args, in: directory)
    }

    func checkout(branch: String, in directory: String) async throws {
        _ = try await run(["checkout", branch], in: directory)
    }

    func commit(message: String, in directory: String) async throws {
        _ = try await run(["add", "-A"], in: directory)
        _ = try await run(["commit", "-m", message], in: directory)
    }

    func log(count: Int = 20, in directory: String) async throws -> String {
        try await run(["log", "--oneline", "-\(count)"], in: directory)
    }

    enum GitError: LocalizedError {
        case commandFailed(status: Int32, output: String)

        var errorDescription: String? {
            switch self {
            case .commandFailed(let status, let output):
                return "Git command failed (exit \(status)): \(output)"
            }
        }
    }
}
