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
    let imageIdentifier: String?

    init(role: String, content: String, imageIdentifier: String? = nil) {
        self.role = role
        self.content = content
        self.imageIdentifier = imageIdentifier
    }
}
