import Foundation

struct PhotoTool: Codable {
    let name: String
    let description: String
    let inputSchema: [String: String]
}

struct ToolCall: Codable {
    let type: String       // "tool_call"
    let name: String
    let input: [String: String]
}

let FIND_PERSON_TOOL = PhotoTool(
    name: "find_person_matches",
    description: "Find similar faces based on an uploaded photo.",
    inputSchema: ["image_base64": "Base64 encoded image."]
)

let SEARCH_BY_TEXT_TOOL = PhotoTool(
    name: "search_by_text",
    description: "Search photos by OCR-text or metadata.",
    inputSchema: ["query": "Text to search."]
)

let SEMANTIC_SEARCH_TOOL = PhotoTool(
    name: "semantic_search",
    description: "Search by meaning: scene, objects, or description.",
    inputSchema: ["query": "Natural language description."]
)
