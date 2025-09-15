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
                        } else if toolUse.name == "search_photos_by_characteristics" {
                                // Parse toolUse.input for tags, date, location
                                if let input = toolUse.input as? [String: Any] {
                                    let tags = input["tags"] as? [String]
                                    var date: Date? = nil
                                    var debugDateMsg = "No date provided."
                                    if let dateString = input["date"] as? String {
                                        let formatter = ISO8601DateFormatter()
                                        date = formatter.date(from: dateString)
                                        if date != nil {
                                            debugDateMsg = "Parsed date: \(date!)"
                                        } else if let yearInt = Int(dateString), dateString.count == 4 {
                                            date = Calendar.current.date(from: DateComponents(year: yearInt, month: 1, day: 1))
                                            debugDateMsg = date != nil ? "Parsed year: \(yearInt) as date: \(date!)" : "Failed to parse year from: \(dateString)"
                                        } else {
                                            debugDateMsg = "Failed to parse date from: \(dateString)"
                                        }
                                    } else if let userText = messages.last(where: { $0.role == "user" })?.content {
                                        // Fallback: extract year from user's raw text
                                        if let yearMatch = userText.range(of: "\\b(19|20)\\d{2}\\b", options: .regularExpression) {
                                            let yearString = String(userText[yearMatch])
                                            if let yearInt = Int(yearString) {
                                                date = Calendar.current.date(from: DateComponents(year: yearInt, month: 1, day: 1))
                                                debugDateMsg = "Extracted year from user text: \(yearInt) as date: \(date!)"
                                            } else {
                                                debugDateMsg = "Failed to parse year from user text: \(yearString)"
                                            }
                                        } else {
                                            debugDateMsg = "No year found in user text: \(userText)"
                                        }
                                    }
                                    messages.append(ChatMessage(role: "assistant", content: debugDateMsg))
                                    let location = input["location"] as? String
                                    handlePhotoSearchRequest(tags: tags, date: date, location: location)
                                }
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

    /// Fetch photos based on characteristics entered by user in chat
    func fetchPhotosByCharacteristics(tags: [String]? = nil, date: Date? = nil, location: String? = nil) -> [PhotoMetadata] {
        return PersistenceController.shared.fetchPhotos(tags: tags, date: date, location: location)
    }

    /// Example: Call this from chat logic when user requests photos by characteristics
    func handlePhotoSearchRequest(tags: [String]? = nil, date: Date? = nil, location: String? = nil) {
        let results = fetchPhotosByCharacteristics(tags: tags, date: date, location: location)
        if results.isEmpty {
            messages.append(ChatMessage(role: "assistant", content: "No photos found matching your criteria."))
        } else {
            messages.append(ChatMessage(role: "assistant", content: "Found \(results.count) photos matching your criteria:"))
            for photo in results {
                if let id = photo.id {
                    messages.append(ChatMessage(role: "assistant", content: "Photo preview:", imageIdentifier: id))
                }
            }
        }
    }
}
