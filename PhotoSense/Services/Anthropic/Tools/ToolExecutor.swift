import UIKit

actor ToolExecutor {

    static let shared = ToolExecutor()

    func execute(tool: ToolCall) async -> (output: String, ids: [String]) {
        print("🔧 Executing tool: \(tool.name)")
        
        switch tool.name {

        case "find_person_matches":
            return await runFindPerson(input: tool.input)

        case "search_by_text":
            return await runTextSearch(input: tool.input)

        case "semantic_search":
            return await runSemanticSearch(input: tool.input)

        default:
            print("❌ Unknown tool: \(tool.name)")
            return ("Unknown tool.", [])
        }
    }

    // MARK: Tool implementations
    private func runFindPerson(input: [String: String]) async -> (String, [String]) {
        print("👤 Running find_person_matches...")
        
        guard let base64 = input["image_base64"] else {
            print("❌ No image_base64 in input")
            return ("No image provided.", [])
        }
        
        guard let data = Data(base64Encoded: base64) else {
            print("❌ Failed to decode base64")
            return ("Invalid image data.", [])
        }
        
        guard let img = UIImage(data: data) else {
            print("❌ Failed to create UIImage")
            return ("Could not process image.", [])
        }
        
        print("✅ Image decoded, searching for faces...")
        let matches = await FaceSearchService.shared.findSimilarFaces(uploadedImage: img)
        let ids = matches.map(\.id)
        
        print("✅ Found \(ids.count) matches")
        
        if ids.isEmpty {
            return ("I couldn't find any photos with similar faces. This could be because your photos haven't been fully indexed yet, or there are no matching faces in your library.", [])
        }

        return ("Found \(ids.count) photos with similar faces!", ids)
    }

    private func runTextSearch(input: [String: String]) async -> (String, [String]) {
        let query = input["query"] ?? ""
        print("🔍 Searching for text: \(query)")
        
        let matches = await TextSearchService.shared.search(query: query)
        let ids = matches.map(\.id)

        if ids.isEmpty {
            return ("No photos found containing '\(query)'.", [])
        }
        return ("Found \(ids.count) photos containing '\(query)'.", ids)
    }

    private func runSemanticSearch(input: [String: String]) async -> (String, [String]) {
        let query = input["query"] ?? ""
        print("🔍 Semantic search for: \(query)")
        
        let matches = await SemanticSearchService.shared.search(query: query)
        let ids = matches.map(\.id)

        if ids.isEmpty {
            return ("No photos found matching '\(query)'.", [])
        }
        return ("Found \(ids.count) photos matching '\(query)'.", ids)
    }
}
