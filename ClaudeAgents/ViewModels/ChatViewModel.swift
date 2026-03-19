import Foundation
import SwiftUI

@MainActor
@Observable
class ChatViewModel {
    var messages: [ChatMessage] = []
    var inputText: String = ""
    var isStreaming: Bool = false
    var error: String?
    var sessionId: String?
    var currentModel: String = "sonnet"

    // Accumulated stats
    var totalCostUsd: Double = 0
    var totalInputTokens: Int = 0
    var totalOutputTokens: Int = 0

    // Skills & tools from init
    var availableTools: [ToolInfo] = []
    var availableSkills: [SkillInfo] = []

    private let cliService: ClaudeCLIService
    private let persistence: PersistenceService
    private var currentProcessId: UUID?
    private var thread: ConversationThread?

    init(cliService: ClaudeCLIService, persistence: PersistenceService) {
        self.cliService = cliService
        self.persistence = persistence
    }

    func loadThread(_ thread: ConversationThread) {
        self.thread = thread
        self.messages = thread.messages
        self.sessionId = thread.sessionId
        self.totalCostUsd = thread.totalCostUsd
        self.currentModel = thread.model ?? "sonnet"
    }

    func sendMessage(projectPath: String) async {
        let prompt = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty, !isStreaming else { return }

        // Add user message
        let userMessage = ChatMessage(
            role: .user,
            blocks: [.text(id: UUID().uuidString, content: prompt)]
        )
        messages.append(userMessage)
        inputText = ""
        isStreaming = true
        error = nil

        // Create assistant message placeholder
        var assistantMessage = ChatMessage(role: .assistant, isStreaming: true, model: currentModel)
        let assistantIndex = messages.count
        messages.append(assistantMessage)

        // Start streaming
        let options = ClaudeCLIService.StreamOptions(
            prompt: prompt,
            workingDirectory: projectPath,
            model: currentModel,
            sessionId: sessionId
        )

        let (processId, stream) = await cliService.stream(options: options)
        currentProcessId = processId

        // Track current text block for delta accumulation
        var currentTextContent = ""
        var currentTextBlockId: String?

        for await event in stream {
            switch event {
            case .system(let sysEvent):
                if let sid = sysEvent.sessionId {
                    sessionId = sid
                }
                if let tools = sysEvent.tools {
                    availableTools = tools
                }
                if let skills = sysEvent.skills {
                    availableSkills = skills
                }

            case .streamEvent(let delta):
                switch delta.subtype {
                case "content_block_start":
                    // New content block starting
                    if let block = delta.contentBlock {
                        switch block {
                        case .text(let tb):
                            currentTextBlockId = tb.id
                            currentTextContent = tb.text
                        case .toolUse(let tu):
                            assistantMessage.blocks.append(
                                .toolUse(id: tu.id, name: tu.name, input: tu.input)
                            )
                        default:
                            break
                        }
                    }

                case "content_block_delta":
                    if let textDelta = delta.delta?.text {
                        currentTextContent += textDelta
                        // Update or add the text block
                        let blockId = currentTextBlockId ?? UUID().uuidString
                        if currentTextBlockId == nil { currentTextBlockId = blockId }

                        if let idx = assistantMessage.blocks.firstIndex(where: {
                            if case .text(let id, _) = $0 { return id == blockId }
                            return false
                        }) {
                            assistantMessage.blocks[idx] = .text(id: blockId, content: currentTextContent)
                        } else {
                            assistantMessage.blocks.append(.text(id: blockId, content: currentTextContent))
                        }
                        messages[assistantIndex] = assistantMessage
                    }
                    if let json = delta.delta?.partialJson {
                        // Accumulate tool input JSON
                        if let lastIdx = assistantMessage.blocks.indices.last,
                           case .toolUse(let id, let name, let existing) = assistantMessage.blocks[lastIdx] {
                            assistantMessage.blocks[lastIdx] = .toolUse(id: id, name: name, input: existing + json)
                            messages[assistantIndex] = assistantMessage
                        }
                    }

                case "content_block_stop":
                    currentTextBlockId = nil
                    currentTextContent = ""

                default:
                    break
                }

            case .assistant(let aEvent):
                // Full message snapshot — rebuild blocks from it
                var newBlocks: [DisplayBlock] = []
                for block in aEvent.message.content {
                    switch block {
                    case .text(let tb):
                        newBlocks.append(.text(id: tb.id, content: tb.text))
                    case .toolUse(let tu):
                        newBlocks.append(.toolUse(id: tu.id, name: tu.name, input: tu.input))
                    case .toolResult(let tr):
                        newBlocks.append(.toolResult(id: tr.id, toolUseId: tr.toolUseId ?? "", content: tr.content))
                    }
                }
                assistantMessage.blocks = newBlocks
                if let usage = aEvent.message.usage {
                    assistantMessage.inputTokens = usage.inputTokens
                    assistantMessage.outputTokens = usage.outputTokens
                }
                assistantMessage.model = aEvent.message.model
                messages[assistantIndex] = assistantMessage

            case .result(let resultEvent):
                if let cost = resultEvent.costUsd {
                    assistantMessage.costUsd = cost
                    totalCostUsd += cost
                }
                if let sid = resultEvent.sessionId {
                    sessionId = sid
                }
                if let usage = resultEvent.usage {
                    if let input = usage.inputTokens { totalInputTokens += input }
                    if let output = usage.outputTokens { totalOutputTokens += output }
                }
                assistantMessage.isStreaming = false
                messages[assistantIndex] = assistantMessage
            }
        }

        // Ensure streaming state is cleared
        if assistantIndex < messages.count {
            messages[assistantIndex].isStreaming = false
        }
        isStreaming = false
        currentProcessId = nil

        // Auto-save
        await saveThread()
    }

    func cancelStreaming() async {
        if let processId = currentProcessId {
            await cliService.cancel(id: processId)
        }
        isStreaming = false
        currentProcessId = nil
    }

    func setThread(_ thread: ConversationThread) {
        self.thread = thread
        loadThread(thread)
    }

    func saveThread() async {
        guard var thread = self.thread else { return }
        thread.messages = messages
        thread.sessionId = sessionId
        thread.totalCostUsd = totalCostUsd
        thread.model = currentModel
        thread.updatedAt = Date()
        self.thread = thread

        do {
            try await persistence.saveThread(thread)
        } catch {
            print("[ChatVM] Failed to save thread: \(error)")
        }
    }

    func clear() {
        messages = []
        sessionId = nil
        isStreaming = false
        error = nil
        totalCostUsd = 0
        totalInputTokens = 0
        totalOutputTokens = 0
        availableTools = []
        availableSkills = []
        thread = nil
    }

    // MARK: - Slash Commands

    func handleSlashCommand(_ command: SlashCommand, projectPath: String) async {
        switch command.id {
        case "clear":
            messages = []
            addSystemMessage("Conversation cleared.")

        case "cost":
            let msg = """
            **Session Cost**: $\(String(format: "%.4f", totalCostUsd))
            **Input tokens**: \(totalInputTokens.formatted())
            **Output tokens**: \(totalOutputTokens.formatted())
            """
            addSystemMessage(msg)

        case "model":
            let msg = "Current model: **\(currentModel)**. Use the model picker in the toolbar to switch."
            addSystemMessage(msg)

        case "compact":
            // Send /compact as a prompt to CLI (it handles it)
            inputText = ""
            await sendCommandToCLI("/compact", projectPath: projectPath)

        default:
            // Send the slash command as-is to CLI
            inputText = ""
            await sendCommandToCLI("/\(command.id)", projectPath: projectPath)
        }
    }

    private func addSystemMessage(_ text: String) {
        let msg = ChatMessage(
            role: .system,
            blocks: [.text(id: UUID().uuidString, content: text)]
        )
        messages.append(msg)
    }

    private func sendCommandToCLI(_ command: String, projectPath: String) async {
        let userMessage = ChatMessage(
            role: .user,
            blocks: [.text(id: UUID().uuidString, content: command)]
        )
        messages.append(userMessage)
        isStreaming = true
        error = nil

        var assistantMessage = ChatMessage(role: .assistant, isStreaming: true, model: currentModel)
        let assistantIndex = messages.count
        messages.append(assistantMessage)

        let options = ClaudeCLIService.StreamOptions(
            prompt: command,
            workingDirectory: projectPath,
            model: currentModel,
            sessionId: sessionId
        )

        let (processId, stream) = await cliService.stream(options: options)
        currentProcessId = processId

        var currentTextContent = ""
        var currentTextBlockId: String?

        for await event in stream {
            switch event {
            case .system(let sysEvent):
                if let sid = sysEvent.sessionId { sessionId = sid }
                if let tools = sysEvent.tools { availableTools = tools }
                if let skills = sysEvent.skills { availableSkills = skills }

            case .streamEvent(let delta):
                switch delta.subtype {
                case "content_block_start":
                    if let block = delta.contentBlock {
                        if case .text(let tb) = block {
                            currentTextBlockId = tb.id
                            currentTextContent = tb.text
                        } else if case .toolUse(let tu) = block {
                            assistantMessage.blocks.append(.toolUse(id: tu.id, name: tu.name, input: tu.input))
                        }
                    }
                case "content_block_delta":
                    if let textDelta = delta.delta?.text {
                        currentTextContent += textDelta
                        let blockId = currentTextBlockId ?? UUID().uuidString
                        if currentTextBlockId == nil { currentTextBlockId = blockId }
                        if let idx = assistantMessage.blocks.firstIndex(where: {
                            if case .text(let id, _) = $0 { return id == blockId }; return false
                        }) {
                            assistantMessage.blocks[idx] = .text(id: blockId, content: currentTextContent)
                        } else {
                            assistantMessage.blocks.append(.text(id: blockId, content: currentTextContent))
                        }
                        messages[assistantIndex] = assistantMessage
                    }
                    if let json = delta.delta?.partialJson {
                        if let lastIdx = assistantMessage.blocks.indices.last,
                           case .toolUse(let id, let name, let existing) = assistantMessage.blocks[lastIdx] {
                            assistantMessage.blocks[lastIdx] = .toolUse(id: id, name: name, input: existing + json)
                            messages[assistantIndex] = assistantMessage
                        }
                    }
                case "content_block_stop":
                    currentTextBlockId = nil
                    currentTextContent = ""
                default: break
                }

            case .assistant(let aEvent):
                var newBlocks: [DisplayBlock] = []
                for block in aEvent.message.content {
                    switch block {
                    case .text(let tb): newBlocks.append(.text(id: tb.id, content: tb.text))
                    case .toolUse(let tu): newBlocks.append(.toolUse(id: tu.id, name: tu.name, input: tu.input))
                    case .toolResult(let tr): newBlocks.append(.toolResult(id: tr.id, toolUseId: tr.toolUseId ?? "", content: tr.content))
                    }
                }
                assistantMessage.blocks = newBlocks
                if let usage = aEvent.message.usage {
                    assistantMessage.inputTokens = usage.inputTokens
                    assistantMessage.outputTokens = usage.outputTokens
                }
                assistantMessage.model = aEvent.message.model
                messages[assistantIndex] = assistantMessage

            case .result(let resultEvent):
                if let cost = resultEvent.costUsd { assistantMessage.costUsd = cost; totalCostUsd += cost }
                if let sid = resultEvent.sessionId { sessionId = sid }
                if let usage = resultEvent.usage {
                    if let input = usage.inputTokens { totalInputTokens += input }
                    if let output = usage.outputTokens { totalOutputTokens += output }
                }
                assistantMessage.isStreaming = false
                messages[assistantIndex] = assistantMessage
            }
        }

        if assistantIndex < messages.count { messages[assistantIndex].isStreaming = false }
        isStreaming = false
        currentProcessId = nil
        await saveThread()
    }
}
