//
//  ChatViewModel.swift
//  PhotoSense
//
//  Created by Kai Gangi on 9/13/25.
//
import SwiftUI
import SwiftAnthropic
import Photos

@MainActor
class ChatViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = [
        ChatMessage(role: "assistant", content: "Hello! how can I help?")
    ]
    
    private let service = AnthropicServiceFactory.service(
        apiKey: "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",
        betaHeaders: nil
    )
    
    func sendMessage(_ text: String) async {
        messages.append(ChatMessage(role: "user", content: text))
        
        let anthropicMessages = messages.map { msg in
            MessageParameter.Message(role: msg.role == "user" ? .user : .assistant, content: .text(msg.content))
        }
        
        do {
            let parameters = MessageParameter(
                model: .claude35Sonnet,
                messages: anthropicMessages,
                maxTokens: 512,
                tools: ToolDefinitions.all
            )
            
            let response = try await service.createMessage(parameters)
            
            for content in response.content {
                switch content {
                case .text(let replyText):
                    messages.append(ChatMessage(role: "assistant", content: replyText))
                    
                case .toolUse(let toolUse):
                    if toolUse.name == "count_photos" {
                        let count = countPhotos()
                        let reply = "You have \(count) photosw in your library"
                        messages.append(ChatMessage(role: "assistant", content: reply))
                    }
                    
                default:
                    break
                }
            }
        } catch {
            messages.append(ChatMessage(role: "assistant", content: "Error: \(error.localizedDescription)"))
        }
    }
    
    private func countPhotos() -> Int {
        let fetchOptions = PHFetchOptions()
        let allPhotos = PHAsset.fetchAssets(with: .image, options: fetchOptions)
        return allPhotos.count
    }
}
