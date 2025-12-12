import Foundation
import SwiftUI

enum CleanCategory: String, CaseIterable, Identifiable {
    case duplicates
    case similar
    case screenshots
    case blurry

    var id: String { title }

    var title: String {
        switch self {
        case .duplicates: return "Duplicates"
        case .similar: return "Similar Photos"
        case .screenshots: return "Screenshots"
        case .blurry: return "Blurry Photos"
        }
    }

    var icon: String {
        switch self {
        case .duplicates: return "photo.on.rectangle.angled"
        case .similar: return "rectangle.on.rectangle"
        case .screenshots: return "iphone"
        case .blurry: return "eye.slash"
        }
    }

    var color: Color {
        switch self {
        case .duplicates: return .blue
        case .similar: return .purple
        case .screenshots: return .orange
        case .blurry: return .red
        }
    }
}

extension CleanCategory {
    static func from(fileType: String?) -> CleanCategory? {
        switch fileType {
        case "screenshot":
            return .screenshots
        default:
            return nil // other categories come from analysis pipeline
        }
    }
}


