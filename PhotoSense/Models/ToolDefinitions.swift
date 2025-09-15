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
            ,
            MessageParameter.Tool(
                name: "search_photos_by_characteristics",
                description: "Search for photos by tags, date, and location.\n- 'tags': List of keywords or phrases describing the photo (e.g. ['beach', 'family']).\n- 'date': Year (e.g. '2012'), month/year (e.g. '2012-06'), or full date (YYYY-MM-DD).\n- 'location': City name, country, or GPS coordinates (e.g. 'Paris', '40.7128,-74.0060').\nReturn the number of matching photos.",
                inputSchema: MessageParameter.Tool.JSONSchema(
                    type: .object,
                    properties: [
                        "tags": .init(type: .array, description: "List of keywords or phrases describing the photo (e.g. ['beach', 'family'])", items: .init(type: .string),),
                        "date": .init(type: .string, description: "Year (e.g. '2012'), month/year (e.g. '2012-06'), or full date (YYYY-MM-DD)"),
                        "location": .init(type: .string, description: "City name, country, or GPS coordinates (e.g. 'Paris', '40.7128,-74.0060')")
                    ]
                )
            )
    ]
}
