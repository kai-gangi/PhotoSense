import Foundation
import Vision
import UIKit

actor OCRService {

    static let shared = OCRService()

    private init() {}

    /// Extract text from a UIImage (max 512px).
    func extractText(from image: UIImage) async -> String? {
        guard let cg = image.cgImage else { return nil }

        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true

        let handler = VNImageRequestHandler(cgImage: cg, orientation: .up)

        do {
            try handler.perform([request])
            let observations = request.results ?? []
            return observations.compactMap { $0.topCandidates(1).first?.string }
                .joined(separator: "\n")
        } catch {
            print("OCR failed:", error)
            return nil
        }
    }
}

