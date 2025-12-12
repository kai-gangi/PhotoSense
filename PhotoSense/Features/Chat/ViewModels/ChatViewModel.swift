////
////  ChatViewModel.swift
////  PhotoSense
////
//
//import SwiftUI
//import SwiftAnthropic
//import os.log
//
//@MainActor
//class ChatViewModel: ObservableObject {
//    // MARK: - Properties
//    private lazy var chatService = ChatService.default
//    private lazy var toolHandler = ToolHandler()
//    private let services = Services.shared
//    
//    private let logger = Logger(subsystem: "com.photosense", category: "ChatViewModel")
//    
//    @Published var messages: [ChatMessage] = [
//        ChatMessage(role: "assistant", content: "Hello! how can I help?")
//    ]
//    
//    @Published var streamingMessageIndex: Int? = nil
//    @Published var uploadedPhotoId: String? = nil
//    
//    // MARK: - Message Handling
//    
//    func sendMessage(_ text: String) async {
//        messages.append(ChatMessage(role: "user", content: text))
//        messages.append(ChatMessage(role: "assistant", content: ""))
//        streamingMessageIndex = messages.count - 1
//        await chatService.streamMessage(
//            messages: messages.dropLast(),
//            onTextDelta: { [weak self] delta in
//                await self?.handleTextDelta(delta)
//            },
//            onToolUse: { [weak self] toolName, inputJSON in
////                await self?.toolHandler.handleToolUse(toolName: toolName, inputJSON: inputJSON)
//                print("test")
//            },
//            onComplete: { [weak self] in
//                await self?.handleStreamComplete()
//            },
//            onError: { [weak self] error in
//                await self?.handleStreamError(error)
//            }
//        )
//        
//        streamingMessageIndex = nil
//    }
//    
//    func sendMessageWithPhoto(_ text: String, uploadedImage: UIImage) async {
//        let displayText = text.isEmpty ? "Search for similar photos" : text
//        messages.append(ChatMessage(role: "user", content: displayText))
//        messages.append(ChatMessage(role: "assistant", content: "🔍 Finding similar photos..."))
//        streamingMessageIndex = messages.count - 1
//        
//        let matches = await services.faceSearchService.findSimilarFaces(uploadedImage: uploadedImage)
//        await updateWithSearchResults(matches)
//        
//        streamingMessageIndex = nil
//    }
//    
//    func handleUploadedUIImage(_ image: UIImage, assetIdentifier: String?) {
//        Task {
//            let matches: [PhotoMetadata]
//            
//            if let id = assetIdentifier, services.photoSearchService.photoExists(id) {
//                matches = await services.faceSearchService.findMatchingFaces(for: id)
//            } else {
//                matches = await services.faceSearchService.findSimilarFaces(uploadedImage: image)
//            }
//            
//            await updateWithSearchResults(matches)
//        }
//    }
//    
//    // MARK: - Photo Management
//    
//    func deletePhotos(_ photoIds: [String]) async {
//        do {
//            try await services.photoSearchService.deletePhotos(photoIds)
//            await updateMessagesAfterDeletion(photoIds)
//        } catch {
//            logger.error("Failed to delete photos: \(error)")
//            messages.append(ChatMessage(
//                role: "assistant",
//                content: "Failed to delete photos: \(error.localizedDescription)"
//            ))
//        }
//    }
//    
//    func createAlbum(name: String, photoIds: [String]) async {
//        do {
//            let count = try await services.photoSearchService.createAlbum(name: name, photoIds: photoIds)
//            messages.append(ChatMessage(
//                role: "assistant",
//                content: "Successfully created album '\(name)' with \(count) photos."
//            ))
//        } catch {
//            logger.error("Failed to create album: \(error)")
//            messages.append(ChatMessage(
//                role: "assistant",
//                content: "Failed to create album: \(error.localizedDescription)"
//            ))
//        }
//    }
//    
//    // MARK: - Private Helpers
//    
//    private func handleTextDelta(_ delta: String) async {
//        guard let index = streamingMessageIndex else { return }
//        let currentContent = messages[index].content + delta
//        messages[index] = ChatMessage(role: "assistant", content: currentContent)
//    }
//    
//    private func handleStreamComplete() async {
//        // Cleanup if needed
//    }
//    
//    private func handleStreamError(_ error: Error) async {
//        if let index = streamingMessageIndex {
//            messages[index] = ChatMessage(
//                role: "assistant",
//                content: "Error: \(error.localizedDescription)"
//            )
//        }
//    }
//    
//    private func updateWithSearchResults(_ matches: [PhotoMetadata]) async {
//        let ids = matches.compactMap { $0.id }
//
//        messages.append(ChatMessage(
//            role: "assistant",
//            content: "Found \(matches.count) similar photos.",
//            imageIdentifiers: ids
//        ))
//    }
//
//    
//    private func updateMessagesAfterDeletion(_ deletedIds: [String]) async {
//        messages = messages.map { message in
//            guard let imageIds = message.imageIdentifiers else { return message }
//            let filteredIds = imageIds.filter { !deletedIds.contains($0) }
//            
//            if imageIds.count != filteredIds.count {
//                return ChatMessage(
//                    role: message.role,
//                    content: message.content.isEmpty ? "Photos deleted successfully" : message.content,
//                    imageIdentifiers: nil
//                )
//            }
//            
//            return ChatMessage(
//                role: message.role,
//                content: message.content,
//                imageIdentifiers: filteredIds.isEmpty ? nil : filteredIds
//            )
//        }
//    }
//}
//
//// MARK: - ToolHandlerDelegate
//
//extension ChatViewModel: ToolHandlerDelegate {
//    func appendMessage(_ message: ChatMessage) {
//        messages.append(message)
//    }
//    
//    func updateStreamingMessage(_ message: ChatMessage) {
//        if let index = streamingMessageIndex {
//            messages[index] = message
//        }
//    }
//}
//
