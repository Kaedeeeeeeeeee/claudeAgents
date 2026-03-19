import Foundation

actor ClaudeCLIService {
    private var activeProcesses: [UUID: Process] = [:]

    private let claudePath: String

    init(claudePath: String = "/Users/user/.local/bin/claude") {
        self.claudePath = claudePath
    }

    struct StreamOptions {
        var prompt: String
        var workingDirectory: String
        var model: String = "sonnet"
        var sessionId: String?  // for --resume
        var permissionMode: String?
        var verbose: Bool = true
    }

    func stream(options: StreamOptions) -> (id: UUID, stream: AsyncStream<StreamEvent>) {
        let processId = UUID()

        let stream = AsyncStream<StreamEvent> { continuation in
            Task {
                await self.runProcess(id: processId, options: options, continuation: continuation)
            }
        }

        return (processId, stream)
    }

    func cancel(id: UUID) {
        if let process = activeProcesses[id], process.isRunning {
            process.terminate()
        }
        activeProcesses.removeValue(forKey: id)
    }

    func cancelAll() {
        for (_, process) in activeProcesses where process.isRunning {
            process.terminate()
        }
        activeProcesses.removeAll()
    }

    private func runProcess(id: UUID, options: StreamOptions, continuation: AsyncStream<StreamEvent>.Continuation) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: claudePath)
        process.currentDirectoryURL = URL(fileURLWithPath: options.workingDirectory)

        var args = [
            "-p", options.prompt,
            "--output-format", "stream-json",
            "--verbose",
            "--model", options.model
        ]

        if let sessionId = options.sessionId {
            args += ["--resume", sessionId]
        }

        if let mode = options.permissionMode {
            args += ["--permission-mode", mode]
        }

        process.arguments = args

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        // Set environment to inherit user's PATH
        var env = ProcessInfo.processInfo.environment
        env["NO_COLOR"] = "1"
        process.environment = env

        activeProcesses[id] = process

        let decoder = JSONDecoder()
        var buffer = Data()

        stdoutPipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            guard !data.isEmpty else { return }

            buffer.append(data)

            // Split on newlines and parse each complete line
            while let newlineRange = buffer.range(of: Data([0x0A])) {
                let lineData = buffer.subdata(in: buffer.startIndex..<newlineRange.lowerBound)
                buffer.removeSubrange(buffer.startIndex...newlineRange.lowerBound)

                guard !lineData.isEmpty else { continue }

                do {
                    let event = try decoder.decode(StreamEvent.self, from: lineData)
                    continuation.yield(event)
                } catch {
                    // Skip unparseable lines (debug output, etc.)
                    #if DEBUG
                    if let line = String(data: lineData, encoding: .utf8) {
                        print("[ClaudeCLI] Skipping unparseable line: \(line.prefix(200))")
                    }
                    #endif
                }
            }
        }

        process.terminationHandler = { [weak self] _ in
            stdoutPipe.fileHandleForReading.readabilityHandler = nil
            continuation.finish()
            Task { [weak self] in
                await self?.removeProcess(id: id)
            }
        }

        do {
            try process.run()
        } catch {
            print("[ClaudeCLI] Failed to launch: \(error)")
            continuation.finish()
            activeProcesses.removeValue(forKey: id)
        }
    }

    private func removeProcess(id: UUID) {
        activeProcesses.removeValue(forKey: id)
    }
}
