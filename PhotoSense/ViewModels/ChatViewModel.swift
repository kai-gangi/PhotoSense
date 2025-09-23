//
//  ChatViewModel.swift
//  PhotoSense
//
//  Created by Kai Gangi on 9/13/25.
//
import SwiftUI
import SwiftAnthropic
import CoreData
import Photos

@MainActor
class ChatViewModel: ObservableObject {
    /// Import all photos from user's library into Core Data if not already present
    func importPhotosToCoreData() {
        let fetchOptions = PHFetchOptions()
        let allPhotos = PHAsset.fetchAssets(with: .image, options: fetchOptions)
        let context = PersistenceController.shared.context

        for i in 0..<allPhotos.count {
            let asset = allPhotos.object(at: i)
            // Check if already imported
            let fetchRequest: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
            fetchRequest.predicate = NSPredicate(format: "id == %@", asset.localIdentifier)
            if let existing = try? context.fetch(fetchRequest), !existing.isEmpty {
                continue
            }
            let photoMeta = PhotoMetadata(context: context)
            photoMeta.id = asset.localIdentifier
            if let creationDate = asset.creationDate {
                let formatter = DateFormatter()
                formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
                photoMeta.date = formatter.string(from: creationDate) as NSString as String
            } else {
                photoMeta.date = nil
            }
            photoMeta.fileType = "image"
            photoMeta.title = nil
            photoMeta.text = nil
            // Tags and location can be set later or extracted if available
            // Save location if available
            if let loc = asset.location {
                let coordString = "\(loc.coordinate.latitude),\(loc.coordinate.longitude)"
                photoMeta.location = coordString
            }
            // Save tags as empty string for now
            photoMeta.tags = "" as NSString
        }
        do {
            try context.save()
        } catch {
            print("Error saving imported photos: \(error)")
        }
    }
    @Published var messages: [ChatMessage] = [
        ChatMessage(role: "assistant", content: "Hello! how can I help?")
    ]
    
    @Published var streamingMessageIndex: Int? = nil
    
    private let service = AnthropicServiceFactory.service(
        apiKey: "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",
        betaHeaders: nil
    )
    
    func sendMessage(_ text: String) async {
        messages.append(ChatMessage(role: "user", content: text))
        
        // Add placeholder for streaming response
        messages.append(ChatMessage(role: "assistant", content: ""))
        streamingMessageIndex = messages.count - 1

        let anthropicMessages = messages.dropLast().map { msg in
            MessageParameter.Message(role: msg.role == "user" ? .user : .assistant, content: .text(msg.content))
        }

        do {
            let parameters = MessageParameter(
                model: .claude35Sonnet,
                messages: Array(anthropicMessages),
                maxTokens: 512,
                stream: true,
                tools: ToolDefinitions.all
            )

            let stream = try await service.streamMessage(parameters)
            
            var currentContent = ""
            var currentToolUse: (name: String, id: String, input: String) = ("", "", "")
            var isCollectingToolInput = false
            
            for try await chunk in stream {
                print("Chunk type: \(chunk.type)")
                
                switch chunk.type {
                case "content_block_start":
                    if let contentBlock = chunk.contentBlock, contentBlock.type == "tool_use" {
                        currentToolUse.name = contentBlock.name ?? ""
                        currentToolUse.id = contentBlock.id ?? ""
                        isCollectingToolInput = true
                        currentToolUse.input = ""
                        print("Starting tool collection: \(currentToolUse.name)")
                    }
                case "content_block_delta":
                    if let delta = chunk.delta {
                        if let text = delta.text {
                            currentContent += text
                            if let index = streamingMessageIndex {
                                messages[index] = ChatMessage(role: "assistant", content: currentContent)
                            }
                        } else if isCollectingToolInput {
                            // Try different possible property names for tool input
                            if let inputJSON = delta.partialJson {
                                currentToolUse.input += inputJSON
                            }
                        }
                    }
                case "content_block_stop":
                    if isCollectingToolInput {
                        print("Tool input collected: \(currentToolUse.input)")
                        // Parse the complete JSON input and execute tool
                        await handleToolUse(toolName: currentToolUse.name, inputJSON: currentToolUse.input)
                        isCollectingToolInput = false
                        currentToolUse = ("", "", "")
                    }
                case "message_stop":
                    break
                default:
                    break
                }
            }
            
        } catch {
            print("API error: \(error)")
            if let index = streamingMessageIndex {
                messages[index] = ChatMessage(role: "assistant", content: "Error: \(error.localizedDescription)")
            }
        }
        
        streamingMessageIndex = nil
    }
    
    private func handleToolUse(toolName: String, inputJSON: String) async {
        print("Tool use: \(toolName) with input: \(inputJSON)")
        
        switch toolName {
        case "count_photos":
            let count = countPhotos()
            let reply = "You have \(count) photos in your library"
            messages.append(ChatMessage(role: "assistant", content: reply))
            
        case "search_photos_by_year":
            // Parse JSON string to extract year
            if let jsonData = inputJSON.data(using: .utf8),
               let json = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any],
               let dateValue = json["date"] {
                
                var yearInt: Int? = nil
                
                if let yearString = dateValue as? String {
                    yearInt = Int(yearString)
                } else if let yearNumber = dateValue as? Int {
                    yearInt = yearNumber
                }
                
                if let year = yearInt {
                    handlePhotoSearchByYear(year: year)
                } else {
                    print("Error: Could not parse year from JSON: \(json)")
                    messages.append(ChatMessage(role: "assistant", content: "Could not parse year from your request."))
                }
            } else {
                print("Error: Could not parse JSON input: \(inputJSON)")
                // If JSON parsing fails, try to extract year directly from string
                if let year = Int(inputJSON.trimmingCharacters(in: .whitespacesAndNewlines)) {
                    handlePhotoSearchByYear(year: year)
                } else {
                    messages.append(ChatMessage(role: "assistant", content: "Could not parse your request."))
                }
            }
            
        default:
            print("Unknown tool: \(toolName)")
        }
    }
    
    private func countPhotos() -> Int {
        let fetchOptions = PHFetchOptions()
        let allPhotos = PHAsset.fetchAssets(with: .image, options: fetchOptions)
        return allPhotos.count
    }

    /// Fetch photos based on characteristics entered by user in chat
    func fetchPhotosByCharacteristics(tags: [String]? = nil, date: Date? = nil, location: String? = nil) -> [PhotoMetadata] {
        return PersistenceController.shared.fetchPhotos(tags: tags, date: date, location: location)
    }

    /// Handle photo search by year and display results as a single centered row
    func handlePhotoSearchByYear(year: Int) {
        let calendar = Calendar.current
        let startOfYear = calendar.date(from: DateComponents(year: year, month: 1, day: 1))!
        let endOfYear = calendar.date(from: DateComponents(year: year + 1, month: 1, day: 1))!
        let results = PersistenceController.shared.fetchPhotos(date: startOfYear)
        let filtered = results.filter { photo in
            if let dateString = photo.date, let date = ISO8601DateFormatter().date(from: dateString) {
                return date >= startOfYear && date < endOfYear
            }
            return false
        }
        print("Photo search by year \(year): found \(filtered.count) photos.")
        if filtered.isEmpty {
            messages.append(ChatMessage(role: "assistant", content: "No photos found from year \(year)."))
        } else {
            messages.append(ChatMessage(role: "assistant", content: "Found \(filtered.count) photos from year \(year):"))
            let ids = filtered.compactMap { $0.id }.filter { !$0.isEmpty }
            if !ids.isEmpty {
                messages.append(ChatMessage(role: "assistant", content: "", imageIdentifiers: ids))
            }
        }
    }
    
    @MainActor
    func deletePhotos(_ photoIds: [String]) async {
        // Delete photos from camera roll
        let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: photoIds, options: nil)
        let assetsToDelete = Array(0..<fetchResult.count).compactMap { fetchResult.object(at: $0) }
        
        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.deleteAssets(assetsToDelete as NSArray)
            }
            
            // Update messages to show photos were deleted but keep the message
            messages = messages.map { message in
                guard let imageIds = message.imageIdentifiers else { return message }
                let filteredIds = imageIds.filter { !photoIds.contains($0) }
                
                // If this message had the deleted photos, update it to show deletion
                if imageIds.count != filteredIds.count {
                    return ChatMessage(
                        role: message.role,
                        content: message.content.isEmpty ? "Photos deleted successfully" : message.content,
                        imageIdentifiers: nil // Remove all photos from this message
                    )
                }
                
                return ChatMessage(
                    role: message.role,
                    content: message.content,
                    imageIdentifiers: filteredIds.isEmpty ? nil : filteredIds
                )
            }
        } catch {
            print("Failed to delete photos: \(error)")
            // Show error message
            messages.append(ChatMessage(role: "assistant", content: "Failed to delete photos: \(error.localizedDescription)"))
        }
    }
}
