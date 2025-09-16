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
                case .toolUse(let toolUse):
                    print("Tool use received: \(toolUse.name), input: \(toolUse.input)")
                    if toolUse.name == "count_photos" {
                        let count = countPhotos()
                        let reply = "You have \(count) photos in your library"
                        messages.append(ChatMessage(role: "assistant", content: reply))
                    } else if toolUse.name == "search_photos_by_year" {
                        if let input = toolUse.input as? [String: Any], let dateValue = input["date"] {
                            var yearInt: Int? = nil
                            if let yearString = dateValue as? String {
                                yearInt = Int(yearString)
                            } else if let dynamicString = dateValue as? SwiftAnthropic.MessageResponse.Content.DynamicContent,
                                      case let .string(yearStr) = dynamicString {
                                yearInt = Int(yearStr)
                            }
                            if let year = yearInt {
                                handlePhotoSearchByYear(year: year)
                            } else {
                                print("Error: Could not parse year from tool input: \(toolUse.input)")
                                messages.append(ChatMessage(role: "assistant", content: "Could not parse year from your request."))
                            }
                        } else {
                            print("Error: Could not parse year from tool input: \(toolUse.input)")
                            messages.append(ChatMessage(role: "assistant", content: "Could not parse year from your request."))
                        }
                    }
                case .text(let replyText):
                    messages.append(ChatMessage(role: "assistant", content: replyText))
                default:
                    break
                }
            }
        } catch {
            print("API error: \(error)")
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
            let ids = filtered.compactMap { $0.id }
            if !ids.isEmpty {
                messages.append(ChatMessage(role: "assistant", content: "", imageIdentifiers: ids))
            }
        }
    }
}
