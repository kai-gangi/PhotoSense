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
    
    // New tool definition for searching photos by geographic location

    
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
            
        case "search_photos_by_date":
            // Parse JSON string to extract date range
            if let jsonData = inputJSON.data(using: .utf8),
               let json = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any],
               let startDateString = json["start_date"] as? String {
                
                let endDateString = json["end_date"] as? String
                handlePhotoSearchByDateRange(startDate: startDateString, endDate: endDateString)
                
            } else {
                print("Error: Could not parse date range from JSON: \(inputJSON)")
                messages.append(ChatMessage(role: "assistant", content: "Could not parse date range from your request."))
            }
            
        case "search_photos_by_location":
            if let data = inputJSON.data(using: .utf8),
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let latitude = json["latitude"] as? Double,
               let longitude = json["longitude"] as? Double {
                let radius = (json["radius_km"] as? Double) ?? 100
                handlePhotoSearchByLocation(latitude: latitude, longitude: longitude, radiusKm: radius)
            } else {
                messages.append(ChatMessage(role: "assistant", content: "Could not parse location search input."))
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

    private func handlePhotoSearchByDateRange(startDate: String, endDate: String?) {
    let formatter = DateFormatter()
    formatter.dateFormat = "yyyy-MM-dd"
    
    guard let startDateObj = formatter.date(from: startDate) else {
        messages.append(ChatMessage(role: "assistant", content: "Invalid start date format. Please use YYYY-MM-DD."))
        return
    }
    
    let endDateObj: Date
    if let endDateString = endDate, let parsedEndDate = formatter.date(from: endDateString) {
        endDateObj = parsedEndDate
    } else {
        // If no end date provided, search for photos from just that single day
        endDateObj = Calendar.current.date(byAdding: .day, value: 1, to: startDateObj) ?? startDateObj
    }
    
    // Convert to ISO8601 format for Core Data search
    let isoFormatter = ISO8601DateFormatter()
    let startISO = isoFormatter.string(from: startDateObj)
    let endISO = isoFormatter.string(from: endDateObj)
    
    // Fetch photos from Core Data
    let results = PersistenceController.shared.fetchPhotos(date: startDateObj)
    let filtered = results.filter { photo in
        if let dateString = photo.date, let photoDate = isoFormatter.date(from: dateString) {
            return photoDate >= startDateObj && photoDate < endDateObj
        }
        return false
    }
    
    print("Photo search from \(startDate) to \(endDate ?? startDate): found \(filtered.count) photos.")
    
    if filtered.isEmpty {
        let dateRange = endDate != nil ? "from \(startDate) to \(endDate!)" : "from \(startDate)"
        messages.append(ChatMessage(role: "assistant", content: "No photos found \(dateRange)."))
    } else {
        let dateRange = endDate != nil ? "from \(startDate) to \(endDate!)" : "from \(startDate)"
        messages.append(ChatMessage(role: "assistant", content: "Found \(filtered.count) photos \(dateRange):"))
        let ids = filtered.compactMap { $0.id }.filter { !$0.isEmpty }
        if !ids.isEmpty {
            messages.append(ChatMessage(role: "assistant", content: "", imageIdentifiers: ids))
        }
    }
}
    
    private func handlePhotoSearchByLocation(latitude: Double, longitude: Double, radiusKm: Double) {
        let context = PersistenceController.shared.context
        let request: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
        let allPhotos = (try? context.fetch(request)) ?? []
        
        func haversineKm(_ lat1: Double, _ lon1: Double, _ lat2: Double, _ lon2: Double) -> Double {
            let R = 6371.0
            let dLat = (lat2 - lat1) * .pi / 180
            let dLon = (lon2 - lon1) * .pi / 180
            let a =
                sin(dLat/2) * sin(dLat/2) +
                cos(lat1 * .pi / 180) * cos(lat2 * .pi / 180) *
                sin(dLon/2) * sin(dLon/2)
            let c = 2 * atan2(sqrt(a), sqrt(1-a))
            return R * c
        }
        
        let matches: [PhotoMetadata] = allPhotos.compactMap { photo in
            guard let locString = photo.location else { return nil }
            let parts = locString.split(separator: ",")
            guard parts.count == 2,
                  let plat = Double(parts[0]),
                  let plon = Double(parts[1]) else { return nil }
            let dist = haversineKm(latitude, longitude, plat, plon)
            return dist <= radiusKm ? photo : nil
        }
        
        if matches.isEmpty {
            messages.append(ChatMessage(role: "assistant",
                                        content: "No photos found within \(String(format: "%.2f", radiusKm)) km of (\(latitude), \(longitude))."))
        } else {
            messages.append(ChatMessage(role: "assistant",
                                        content: "Found \(matches.count) photos within \(String(format: "%.2f", radiusKm)) km of (\(latitude), \(longitude))."))
            let ids = matches.compactMap { $0.id }.filter { !$0.isEmpty }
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
    
    @MainActor
    func createAlbum(name: String, photoIds: [String]) async {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        do {
            let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: photoIds, options: nil)
            let assets = Array(0..<fetchResult.count).compactMap { fetchResult.object(at: $0) }
            
            guard !assets.isEmpty else {
                messages.append(ChatMessage(role: "assistant", content: "No valid photos found to add to album."))
                return
            }
            
            try await PHPhotoLibrary.shared().performChanges {
                let creationRequest = PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle: name)
                creationRequest.addAssets(assets as NSArray)
            }
            
            messages.append(ChatMessage(role: "assistant", content: "Successfully created album '\(name)' with \(assets.count) photos."))
            
        } catch {
            print("Failed to create album: \(error)")
            messages.append(ChatMessage(role: "assistant", content: "Failed to create album: \(error.localizedDescription)"))
        }
    }
}
