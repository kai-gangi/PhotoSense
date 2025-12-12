// ChatViewModel.swift

import Foundation
import Photos
import SwiftUI
import Combine

@MainActor
class ChatViewModel: ObservableObject {

    @Published var messages: [ChatMessage] = [
        ChatMessage(role: "assistant", content: "Hello! How can I help you with your photos?")
    ]

    @Published var attachedImage: UIImage?
    @Published var inputText: String = ""
    
    // Embedding progress - observed from EmbeddingProgressManager
    @Published private(set) var embeddingProgress: Double = 1.0
    @Published private(set) var isIndexing: Bool = false
    
    private var cancellables = Set<AnyCancellable>()
    
    // Track the last sent image base64 for tool use
    private var lastSentImageBase64: String?
    
    init() {
        // Observe embedding progress via processedCount changes
        EmbeddingProgressManager.shared.$processedCount
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.embeddingProgress = EmbeddingProgressManager.shared.progress
            }
            .store(in: &cancellables)
        
        EmbeddingProgressManager.shared.$isProcessing
            .receive(on: DispatchQueue.main)
            .assign(to: &$isIndexing)
    }
    
    var indexingStatusMessage: String {
        EmbeddingProgressManager.shared.statusMessage
    }

    func send(text: String) {
        let userText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !userText.isEmpty || attachedImage != nil else { return }
        
        var base64Image: String? = nil
        
        // If user attached an image → convert to base64
        if let img = attachedImage {
            base64Image = img.jpegData(compressionQuality: 0.7)?.base64EncodedString()
            lastSentImageBase64 = base64Image
            
            // Add message with image preview
            messages.append(ChatMessage(
                role: "user",
                content: userText.isEmpty ? "Find photos of this person" : userText,
                imageBase64: base64Image
            ))
            attachedImage = nil
        } else {
            messages.append(ChatMessage(role: "user", content: userText))
        }

        inputText = ""
        stream(withImageBase64: base64Image)
    }


    private func stream(withImageBase64 imageBase64: String? = nil) {
        // Build outgoing messages with image support
        let outgoing = messages.map { msg in
            ChatService.OutgoingMessage(
                role: msg.role,
                content: msg.content,
                imageBase64: msg.imageBase64
            )
        }
        
        ChatService.shared.stream(
            messages: outgoing,
            onText: { [weak self] delta in
                self?.appendStreamingText(delta)
            },
            onToolCall: { [weak self] tool in
                Task { await self?.handleTool(tool) }
            },
            onComplete: { }
        )
    }

    private func appendStreamingText(_ delta: String) {
        if let last = messages.last, last.role == "assistant" {
            messages[messages.count - 1].content += delta
        } else {
            messages.append(ChatMessage(role:"assistant", content: delta))
        }
    }

    private func appendAssistant(_ text: String) {
        messages.append(ChatMessage(role:"assistant", content:text))
    }

    private func appendAssistantWithPhotos(_ text: String, ids: [String]) {
        messages.append(ChatMessage(role:"assistant", content:text, imageIdentifiers: ids))
    }

    private func handleTool(_ tool: ToolCall) async {
        print("🔧 Handling tool: \(tool.name)")
        
        // If the tool needs an image but doesn't have one, inject the last sent image
        var modifiedTool = tool
        if tool.name == "find_person_matches" {
            if let base64 = lastSentImageBase64 {
                var newInput = tool.input
                newInput["image_base64"] = base64
                modifiedTool = ToolCall(type: tool.type, name: tool.name, input: newInput)
                print("🖼️ Injected image into find_person_matches tool")
            } else {
                print("⚠️ No image available for find_person_matches")
                appendAssistant("Please upload a photo first so I can search for similar faces.")
                return
            }
        }
        
        let (text, ids) = await ToolExecutor.shared.execute(tool: modifiedTool)
        print("✅ Tool result: \(text), found \(ids.count) photos")
        
        // Build response with progress info if still indexing
        var responseText = text
        if isIndexing {
            let percent = Int(embeddingProgress * 100)
            responseText += "\n\n⏳ *Note: Photo indexing is \(percent)% complete. More results may appear as indexing finishes.*"
        }

        appendAssistantWithPhotos(responseText, ids: ids)
    }
    
    // MARK: - Computed Properties
    
    var canSend: Bool {
        !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || attachedImage != nil
    }
    
    var streamingIndex: Int {
        messages.count
    }
    
    // Convenience send without parameter
    func send() {
        send(text: inputText)
    }
}
