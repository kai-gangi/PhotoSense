// ChatMessage.swift

import Foundation

struct ChatMessage: Identifiable {
    let id = UUID()
    let role: String
    var content: String
    var imageIdentifiers: [String]? = nil
    var imageBase64: String? = nil   // NEW
}
