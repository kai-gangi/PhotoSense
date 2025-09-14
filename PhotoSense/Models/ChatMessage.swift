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
}
