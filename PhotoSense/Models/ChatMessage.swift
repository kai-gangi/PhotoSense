//
//  ChatMessage.swift
//  PhotoSense
//
//  Created by Kai Gangi on 9/13/25.
//

import Foundation

struct ChatMessage: Identifiable {
    let id = UUID()
    let role: String
    let content: String
    let imageIdentifiers: [String]?

    init(role: String, content: String, imageIdentifiers: [String]? = nil) {
        self.role = role
        self.content = content
        self.imageIdentifiers = imageIdentifiers
    }
}
