//
//  ToolDefinitions.swift
//  PhotoSense
//
//  Created by Kai Gangi on 9/13/25.
//

import Foundation
import SwiftAnthropic

enum ToolDefinitions {
    static let all: [MessageParameter.Tool] = [
        MessageParameter.Tool(
            name: "count_photos",
            description: "Return the number of photos in the library",
            inputSchema: MessageParameter.Tool.JSONSchema(
                type: .object,
                properties: nil
            )
        )
    ]
}
