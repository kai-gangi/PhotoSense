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
        ),
        MessageParameter.Tool(
            name: "search_photos_by_date",
            description: """
            Search for photos based on specific dates or date ranges.
            When to use: When user asks for photos from specific dates, relative dates, or date ranges.
            Examples:
            - \"photos from May 5, 2023\" → start_date: \"2023-05-05\"
            - \"photos from last week\" → start_date: \"2024-01-15\", end_date: \"2024-01-21\"
            - \"photos from yesterday\" → start_date: \"2024-01-22\"
            - \"photos from 2023\" → start_date: \"2023-01-01\", end_date: \"2023-12-31\"
            """,
            inputSchema: MessageParameter.Tool.JSONSchema(
                type: .object,
                properties: [
                    "start_date": .init(
                        type: .string,
                        description: "Start date in YYYY-MM-DD format. Required."
                    ),
                    "end_date": .init(
                            type: .string,
                            description: "End date in YYYY-MM-DD format. Optional - only include for date ranges."
                    )
                ]
            )
        ),
        
        // Maybe LLM response might be more robust than longitude/latitude calculations
        MessageParameter.Tool(
            name: "search_photos_by_location",
            description: "Find photos near a geographic coordinate within an optional radius in kilometers.",
            inputSchema: MessageParameter.Tool.JSONSchema(
                type: .object,
                properties: [
                    "latitude": .init(
                        type: .number,
                        description: "Latitude in decimal degrees"
                    ),
                    "longitude": .init(
                        type: .number,
                        description: "Longitude in decimal degrees"
                    ),
                    "radius_km": .init(
                        type: .number,
                        description: "Optional radius in kilometers (default 100 km)"
                    )
                ],
                required: ["latitude", "longitude"]
            )
        )
    ]
}
