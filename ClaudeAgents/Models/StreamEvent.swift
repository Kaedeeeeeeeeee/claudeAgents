import Foundation

// MARK: - Top-level NDJSON event

enum StreamEvent: Decodable {
    case system(SystemEvent)
    case assistant(AssistantEvent)
    case streamEvent(StreamDeltaEvent)
    case result(ResultEvent)

    private enum CodingKeys: String, CodingKey {
        case type
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)

        switch type {
        case "system":
            self = .system(try SystemEvent(from: decoder))
        case "assistant":
            self = .assistant(try AssistantEvent(from: decoder))
        case "stream_event":
            self = .streamEvent(try StreamDeltaEvent(from: decoder))
        case "result":
            self = .result(try ResultEvent(from: decoder))
        default:
            throw DecodingError.dataCorruptedError(
                forKey: .type, in: container,
                debugDescription: "Unknown event type: \(type)"
            )
        }
    }
}

// MARK: - System Event

struct SystemEvent: Decodable {
    let type: String
    let subtype: String?
    let sessionId: String?
    let tools: [ToolInfo]?
    let model: String?
    let skills: [SkillInfo]?
    let permissionMode: String?

    enum CodingKeys: String, CodingKey {
        case type, subtype
        case sessionId = "session_id"
        case tools, model, skills
        case permissionMode = "permission_mode"
    }
}

struct ToolInfo: Decodable, Identifiable {
    let name: String
    var id: String { name }
}

struct SkillInfo: Decodable, Identifiable {
    let name: String
    let description: String?
    var id: String { name }
}

// MARK: - Assistant Event

struct AssistantEvent: Decodable {
    let type: String
    let message: AssistantMessage

    struct AssistantMessage: Decodable {
        let id: String?
        let role: String
        let content: [ContentBlock]
        let model: String?
        let stopReason: String?
        let usage: Usage?

        enum CodingKeys: String, CodingKey {
            case id, role, content, model
            case stopReason = "stop_reason"
            case usage
        }
    }
}

// MARK: - Content Blocks

enum ContentBlock: Decodable, Identifiable {
    case text(TextBlock)
    case toolUse(ToolUseBlock)
    case toolResult(ToolResultBlock)

    var id: String {
        switch self {
        case .text(let b): return b.id
        case .toolUse(let b): return b.id
        case .toolResult(let b): return b.id
        }
    }

    private enum CodingKeys: String, CodingKey {
        case type
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)

        switch type {
        case "text":
            self = .text(try TextBlock(from: decoder))
        case "tool_use":
            self = .toolUse(try ToolUseBlock(from: decoder))
        case "tool_result":
            self = .toolResult(try ToolResultBlock(from: decoder))
        default:
            // Fallback: treat unknown as text
            self = .text(TextBlock(id: UUID().uuidString, text: "[Unknown block type: \(type)]"))
        }
    }
}

struct TextBlock: Decodable {
    let id: String
    let text: String

    enum CodingKeys: String, CodingKey {
        case text
    }

    init(id: String = UUID().uuidString, text: String) {
        self.id = id
        self.text = text
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.text = try container.decode(String.self, forKey: .text)
        self.id = UUID().uuidString
    }
}

struct ToolUseBlock: Decodable {
    let id: String
    let name: String
    let input: String  // Raw JSON string

    enum CodingKeys: String, CodingKey {
        case id, name, input
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.name = try container.decode(String.self, forKey: .name)
        // input can be any JSON, store as string
        if let inputValue = try? container.decode(AnyCodable.self, forKey: .input) {
            if let data = try? JSONEncoder().encode(inputValue),
               let str = String(data: data, encoding: .utf8) {
                self.input = str
            } else {
                self.input = "{}"
            }
        } else {
            self.input = "{}"
        }
    }
}

struct ToolResultBlock: Decodable {
    let id: String
    let toolUseId: String?
    let content: String

    enum CodingKeys: String, CodingKey {
        case toolUseId = "tool_use_id"
        case content
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = UUID().uuidString
        self.toolUseId = try container.decodeIfPresent(String.self, forKey: .toolUseId)
        // content can be string or array
        if let str = try? container.decode(String.self, forKey: .content) {
            self.content = str
        } else if let arr = try? container.decode([AnyCodable].self, forKey: .content),
                  let data = try? JSONEncoder().encode(arr),
                  let str = String(data: data, encoding: .utf8) {
            self.content = str
        } else {
            self.content = ""
        }
    }
}

// MARK: - Stream Delta Event

struct StreamDeltaEvent: Decodable {
    let type: String
    let subtype: String
    let delta: StreamDelta?
    let contentBlock: ContentBlock?
    let index: Int?

    enum CodingKeys: String, CodingKey {
        case type, subtype, delta
        case contentBlock = "content_block"
        case index
    }
}

struct StreamDelta: Decodable {
    let type: String?
    let text: String?
    let partialJson: String?

    enum CodingKeys: String, CodingKey {
        case type, text
        case partialJson = "partial_json"
    }
}

// MARK: - Result Event

struct ResultEvent: Decodable {
    let type: String
    let subtype: String?
    let result: String?
    let costUsd: Double?
    let duration: Double?  // seconds
    let isError: Bool?
    let totalCostUsd: Double?
    let usage: Usage?
    let sessionId: String?

    enum CodingKeys: String, CodingKey {
        case type, subtype, result
        case costUsd = "cost_usd"
        case duration
        case isError = "is_error"
        case totalCostUsd = "total_cost_usd"
        case usage
        case sessionId = "session_id"
    }
}

// MARK: - Usage

struct Usage: Decodable {
    let inputTokens: Int?
    let outputTokens: Int?
    let cacheReadInputTokens: Int?
    let cacheCreationInputTokens: Int?

    enum CodingKeys: String, CodingKey {
        case inputTokens = "input_tokens"
        case outputTokens = "output_tokens"
        case cacheReadInputTokens = "cache_read_input_tokens"
        case cacheCreationInputTokens = "cache_creation_input_tokens"
    }
}

// MARK: - AnyCodable helper

struct AnyCodable: Codable {
    let value: Any

    init(_ value: Any) {
        self.value = value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let b = try? container.decode(Bool.self) { value = b }
        else if let i = try? container.decode(Int.self) { value = i }
        else if let d = try? container.decode(Double.self) { value = d }
        else if let s = try? container.decode(String.self) { value = s }
        else if let a = try? container.decode([AnyCodable].self) { value = a.map(\.value) }
        else if let d = try? container.decode([String: AnyCodable].self) { value = d.mapValues(\.value) }
        else if container.decodeNil() { value = NSNull() }
        else { throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported type") }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch value {
        case let b as Bool: try container.encode(b)
        case let i as Int: try container.encode(i)
        case let d as Double: try container.encode(d)
        case let s as String: try container.encode(s)
        case let a as [Any]: try container.encode(a.map { AnyCodable($0) })
        case let d as [String: Any]: try container.encode(d.mapValues { AnyCodable($0) })
        case is NSNull: try container.encodeNil()
        default: try container.encodeNil()
        }
    }
}
