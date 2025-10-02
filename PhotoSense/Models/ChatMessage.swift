//
//  ChatMessage.swift
//  PhotoSense
//
//  Purpose:
//  Immutable value type representing one entry in the chat transcript.
//
//  Responsibilities:
//  - Store author role ("user" / "assistant")
//  - Carry primary textual content (may be empty when only images are shown)
//  - Optionally reference a set of image (PHAsset) local identifiers
//
//  Notes:
//  - Existing code constructs with raw `role: String`; a Role enum is added for
//    safer future use without breaking current call sites.
//  - Use the convenience factories (ChatMessage.user / ChatMessage.assistant)
//    for cleaner intent where desired.
//

import Foundation

struct ChatMessage: Identifiable {
    // MARK: - Role (Type-Safe Helper)
    enum Role: String {
        case user
        case assistant
    }
    
    // MARK: - Identity
    let id = UUID()
    
    // MARK: - Stored Properties
    /// Author role string ("user" or "assistant"). Kept as String for compatibility.
    let role: String
    /// Main textual body (may be empty if message only supplies images).
    let content: String
    /// Optional associated image asset identifiers.
    let imageIdentifiers: [String]?
    
    // MARK: - Computed Helpers
    var roleEnum: Role? { Role(rawValue: role) }
    var isUser: Bool { role == Role.user.rawValue }
    var isAssistant: Bool { role == Role.assistant.rawValue }
    var hasImages: Bool { (imageIdentifiers?.isEmpty == false) }
    
    // MARK: - Initializers
    init(role: String, content: String, imageIdentifiers: [String]? = nil) {
        self.role = role
        self.content = content
        self.imageIdentifiers = imageIdentifiers
    }
    
    init(role: Role, content: String, imageIdentifiers: [String]? = nil) {
        self.init(role: role.rawValue, content: content, imageIdentifiers: imageIdentifiers)
    }
    
    // MARK: - Convenience Factories
    static func user(_ text: String, images: [String]? = nil) -> ChatMessage {
        ChatMessage(role: .user, content: text, imageIdentifiers: images)
    }
    
    static func assistant(_ text: String, images: [String]? = nil) -> ChatMessage {
        ChatMessage(role: .assistant, content: text, imageIdentifiers: images)
    }
}
