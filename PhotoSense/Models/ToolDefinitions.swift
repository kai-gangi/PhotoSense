//
//  ToolDefinitions.swift
//  PhotoSense
//
//  Purpose:
//  Central registry of LLM-exposed tool specifications.
//
//  Responsibilities:
//  - Provide a single authoritative list (`all`) of tools the assistant may call.
//  - Keep JSON schema definitions consistent & DRY via key constants.
//  - Encapsulate creation logic for each tool in small private factories.
//
//  Notes:
//  - Extend by adding another factory + include it inside `all`.
//  - Keep names stable (tool dispatch in ChatViewModel relies on `name`).
//

import Foundation
import SwiftAnthropic

enum ToolDefinitions {
    // MARK: - Public Aggregate
    static let all: [MessageParameter.Tool] = [
        makeCountPhotos(),
        makeSearchByDate(),
        makeSearchByLocation()
    ]
    
    // MARK: - Schema Keys
    private enum SchemaKeys {
        static let startDate = "start_date"
        static let endDate   = "end_date"
        static let latitude  = "latitude"
        static let longitude = "longitude"
        static let radiusKm  = "radius_km"
    }
    
    // MARK: - Factories
    
    /// Counts total photos (simple, no input schema).
    private static func makeCountPhotos() -> MessageParameter.Tool {
        MessageParameter.Tool(
            name: "count_photos",
            description: "Return the total number of photos in the user's photo library.",
            inputSchema: .init(type: .object, properties: nil)
        )
    }
    
    /// Searches photos by a concrete date or inclusive date range.
    private static func makeSearchByDate() -> MessageParameter.Tool {
        MessageParameter.Tool(
            name: "search_photos_by_date",
            description: """
            Search photos by a specific date or an inclusive date range.
            Provide at minimum \(SchemaKeys.startDate) (YYYY-MM-DD). Include \(SchemaKeys.endDate) for a range.
            Examples:
            - Single day:  \(SchemaKeys.startDate)=2023-05-05
            - Date range:  \(SchemaKeys.startDate)=2023-01-01, \(SchemaKeys.endDate)=2023-12-31
            """,
            inputSchema: .init(
                type: .object,
                properties: [
                    SchemaKeys.startDate: .init(
                        type: .string,
                        description: "Start date in YYYY-MM-DD format (required)."
                    ),
                    SchemaKeys.endDate: .init(
                        type: .string,
                        description: "End date in YYYY-MM-DD format (optional)."
                    )
                ]
            )
        )
    }
    
    /// Searches photos near a coordinate, optional radius (km, default 100).
    private static func makeSearchByLocation() -> MessageParameter.Tool {
        MessageParameter.Tool(
            name: "search_photos_by_location",
            description: "Find photos near a coordinate. Provide latitude & longitude; optionally set \(SchemaKeys.radiusKm) (km, default 100).",
            inputSchema: .init(
                type: .object,
                properties: [
                    SchemaKeys.latitude: .init(
                        type: .number,
                        description: "Latitude in decimal degrees."
                    ),
                    SchemaKeys.longitude: .init(
                        type: .number,
                        description: "Longitude in decimal degrees."
                    ),
                    SchemaKeys.radiusKm: .init(
                        type: .number,
                        description: "Search radius in kilometers (default 100)."
                    )
                ],
                required: [SchemaKeys.latitude, SchemaKeys.longitude]
            )
        )
    }
}
