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
            description: "Return the number of photos in the user's photo library.",
            inputSchema: MessageParameter.Tool.JSONSchema(
                type: .object,
                properties: nil
            )
        )
            ,
            MessageParameter.Tool(
                name: "search_photos_by_year",
                description: "Search for photos by year.",
                inputSchema: MessageParameter.Tool.JSONSchema(
                    type: .object,
                    properties: [
                        "date": .init(type: .string, description: "The year, e.g. 2025"),
                    ]
                )
            )
    ]
}
