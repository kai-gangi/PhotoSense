import Foundation

enum ToolCallParser {

    static func parse(_ jsonString: String) -> ToolCall? {
        guard let data = jsonString.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(ToolCall.self, from: data)
    }
}
