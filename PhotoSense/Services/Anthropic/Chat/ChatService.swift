// ChatService.swift

import Foundation

final class ChatService: NSObject, URLSessionDataDelegate {

    static let shared = ChatService()
    private override init() {}

    private let apiKey = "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"
    private let model = "claude-sonnet-4-20250514"

    private var onText: ((String) -> Void)?
    private var onToolCall: ((ToolCall) -> Void)?
    private var onComplete: (() -> Void)?
    
    private var buffer = ""
    private var currentToolName: String?
    private var currentToolInput: String = ""
    private var currentToolId: String?

    private lazy var session = URLSession(configuration: .default, delegate: self, delegateQueue: nil)

    struct OutgoingMessage {
        let role: String
        let content: String
        let imageBase64: String?
        
        init(role: String, content: String, imageBase64: String? = nil) {
            self.role = role
            self.content = content
            self.imageBase64 = imageBase64
        }
    }

    func stream(
        messages: [OutgoingMessage],
        onText: @escaping (String) -> Void,
        onToolCall: @escaping (ToolCall) -> Void,
        onComplete: @escaping () -> Void
    ) {
        self.onText = onText
        self.onToolCall = onToolCall
        self.onComplete = onComplete
        self.buffer = ""
        self.currentToolName = nil
        self.currentToolInput = ""
        self.currentToolId = nil

        var req = URLRequest(url: URL(string:"https://api.anthropic.com/v1/messages")!)
        req.httpMethod = "POST"
        req.addValue(apiKey, forHTTPHeaderField: "x-api-key")
        req.addValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        req.addValue("application/json", forHTTPHeaderField: "content-type")

        // Build messages array with proper image support
        let apiMessages = messages.map { msg -> [String: Any] in
            if let base64 = msg.imageBase64, !base64.isEmpty {
                // Message with image
                return [
                    "role": msg.role,
                    "content": [
                        [
                            "type": "image",
                            "source": [
                                "type": "base64",
                                "media_type": "image/jpeg",
                                "data": base64
                            ]
                        ],
                        [
                            "type": "text",
                            "text": msg.content.isEmpty ? "Find photos of this person" : msg.content
                        ]
                    ]
                ]
            } else {
                return ["role": msg.role, "content": msg.content]
            }
        }

        let body: [String: Any] = [
            "model": model,
            "stream": true,
            "max_tokens": 1024,
            "messages": apiMessages,
            "system": SYSTEM_PROMPT.prompt,
            "tools": toolDefinitions
        ]

        req.httpBody = try! JSONSerialization.data(withJSONObject: body)
        
        print("📤 Sending request to Claude API...")
        session.dataTask(with: req).resume()
    }
    
    // Tool definitions in Anthropic API format
    private var toolDefinitions: [[String: Any]] {
        [
            [
                "name": "find_person_matches",
                "description": "Find photos containing faces similar to the person in the user's uploaded photo. Call this when the user uploads a photo and wants to find similar faces or photos of that person. You do not need to provide any parameters - the system will use the uploaded image automatically.",
                "input_schema": [
                    "type": "object",
                    "properties": [:] as [String: Any],
                    "required": [] as [String]
                ]
            ],
            [
                "name": "search_by_text",
                "description": "Search photos by text found in the image (via OCR). Use when user asks about photos containing specific text, signs, documents, etc.",
                "input_schema": [
                    "type": "object",
                    "properties": [
                        "query": [
                            "type": "string",
                            "description": "The text to search for in photos"
                        ]
                    ],
                    "required": ["query"]
                ]
            ],
            [
                "name": "semantic_search",
                "description": "Search photos by scene type, objects, or description. Use when user asks for photos of places, things, activities, etc.",
                "input_schema": [
                    "type": "object",
                    "properties": [
                        "query": [
                            "type": "string",
                            "description": "Natural language description of what to search for (e.g., 'beach sunset', 'birthday party', 'dog playing')"
                        ]
                    ],
                    "required": ["query"]
                ]
            ]
        ]
    }

    // receive streaming chunks
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        guard let s = String(data: data, encoding: .utf8) else { return }
        
        print("📥 Received chunk: \(s.prefix(200))...")
        
        buffer += s
        
        // Process complete lines
        while let newlineRange = buffer.range(of: "\n") {
            let line = String(buffer[..<newlineRange.lowerBound])
            buffer = String(buffer[newlineRange.upperBound...])
            processLine(line)
        }
    }
    
    // Handle errors
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error = error {
            print("❌ API Error: \(error.localizedDescription)")
            DispatchQueue.main.async { [weak self] in
                self?.onText?("Sorry, there was an error connecting to the AI service.")
                self?.onComplete?()
            }
        }
    }
    
    private func processLine(_ line: String) {
        guard line.hasPrefix("data: ") else { return }
        let jsonStr = String(line.dropFirst(6))
        
        if jsonStr == "[DONE]" {
            DispatchQueue.main.async { [weak self] in
                self?.onComplete?()
            }
            return
        }
        
        guard let data = jsonStr.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return
        }
        
        // Check for errors in response
        if let errorInfo = json["error"] as? [String: Any],
           let errorMessage = errorInfo["message"] as? String {
            print("❌ API returned error: \(errorMessage)")
            DispatchQueue.main.async { [weak self] in
                self?.onText?("Error: \(errorMessage)")
                self?.onComplete?()
            }
            return
        }
        
        let eventType = json["type"] as? String ?? ""
        
        switch eventType {
        case "content_block_start":
            if let contentBlock = json["content_block"] as? [String: Any],
               let blockType = contentBlock["type"] as? String {
                if blockType == "tool_use" {
                    currentToolName = contentBlock["name"] as? String
                    currentToolId = contentBlock["id"] as? String
                    currentToolInput = ""
                    print("🔧 Tool call started: \(currentToolName ?? "unknown")")
                }
            }
            
        case "content_block_delta":
            if let delta = json["delta"] as? [String: Any] {
                if let text = delta["text"] as? String {
                    DispatchQueue.main.async { [weak self] in
                        self?.onText?(text)
                    }
                } else if let partialJson = delta["partial_json"] as? String {
                    currentToolInput += partialJson
                }
            }
            
        case "content_block_stop":
            if let toolName = currentToolName {
                print("🔧 Tool call complete: \(toolName), input: \(currentToolInput)")
                
                // Parse the accumulated tool input (may be empty for no-param tools)
                var inputDict: [String: String] = [:]
                if !currentToolInput.isEmpty,
                   let inputData = currentToolInput.data(using: .utf8),
                   let parsed = try? JSONSerialization.jsonObject(with: inputData) as? [String: String] {
                    inputDict = parsed
                }
                
                let toolCall = ToolCall(type: "tool_use", name: toolName, input: inputDict)
                DispatchQueue.main.async { [weak self] in
                    self?.onToolCall?(toolCall)
                }
                
                currentToolName = nil
                currentToolInput = ""
                currentToolId = nil
            }
            
        case "message_stop":
            DispatchQueue.main.async { [weak self] in
                self?.onComplete?()
            }
            
        default:
            break
        }
    }
}
