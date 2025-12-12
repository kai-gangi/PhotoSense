import Foundation
import CoreML
import Vision
import UIKit

final class CoreMLSceneModel {
    private let model: MobileFaceNet?
    
    init() {
        do {
            self.model = try MobileFaceNet(configuration: MLModelConfiguration())
            print("✅ Core ML model loaded successfully")
        } catch {
            print("❌ Failed to load Core ML model: \(error)")
            self.model = nil
        }
    }
    
    func classify(image: CGImage) -> [Float]? {
        guard let model = model else { return nil }
        guard let pixelBuffer = pixelBuffer(from: image, width: image.width, height: image.height) else { return nil }
        
        do {
            let input = MobileFaceNetInput(input: pixelBuffer)
            let output = try model.prediction(input: input)
            return multiArrayToFloatArray(output.var_839) // embedding is typically MLMultiArray
        } catch {
            print("❌ Prediction failed: \(error)")
            return nil
        }
    }

    
    private func getInputName(from model: MLModel) -> String {
        let commonNames = ["image", "input", "inputImage", "imageTensor"]
        for name in commonNames { if model.modelDescription.inputDescriptionsByName[name] != nil { return name } }
        return model.modelDescription.inputDescriptionsByName.keys.first ?? "image"
    }
    
    private func extractClassificationResults(from prediction: MLFeatureProvider, model: MLModel) -> [(label: String, confidence: Float)]? {
        let outputs = model.modelDescription.outputDescriptionsByName
        for (name, _) in outputs {
            if let multiArray = prediction.featureValue(for: name)?.multiArrayValue {
                return extractFromMultiArray(multiArray)
            } else if let dict = prediction.featureValue(for: name)?.dictionaryValue as? [AnyHashable: NSNumber] {
                return dict.map { (String(describing: $0.key), Float(truncating: $0.value)) }
                    .filter { $0.1 > 0.1 }
                    .sorted { $0.1 > $1.1 }
                    .prefix(5)
                    .map { (label: $0.0, confidence: $0.1) }
            } else if let stringValue = prediction.featureValue(for: name)?.stringValue {
                return [(label: stringValue, confidence: 1.0)]
            }
        }
        return nil
    }
    
    private func extractFromMultiArray(_ array: MLMultiArray) -> [(label: String, confidence: Float)] {
        var results: [(label: String, confidence: Float)] = []
        for i in 0..<array.count {
            let confidence = Float(truncating: array[i])
            if confidence > 0.1 {
                let label = "Class \(i)"
                results.append((label: label, confidence: confidence))
            }
        }
        return results.sorted { $0.confidence > $1.confidence }.prefix(5).map { $0 }
    }
}

private extension CGImage {
    func ps_toPixelBuffer() -> CVPixelBuffer? {
        let attrs = [kCVPixelBufferCGImageCompatibilityKey: true,
                     kCVPixelBufferCGBitmapContextCompatibilityKey: true] as CFDictionary
        var pixelBuffer: CVPixelBuffer?
        let width = self.width
        let height = self.height
        let status = CVPixelBufferCreate(kCFAllocatorDefault, width, height, kCVPixelFormatType_32BGRA, attrs, &pixelBuffer)
        guard status == kCVReturnSuccess, let pb = pixelBuffer else { return nil }
        CVPixelBufferLockBaseAddress(pb, [])
        defer { CVPixelBufferUnlockBaseAddress(pb, []) }
        guard let context = CGContext(data: CVPixelBufferGetBaseAddress(pb),
                                      width: width,
                                      height: height,
                                      bitsPerComponent: 8,
                                      bytesPerRow: CVPixelBufferGetBytesPerRow(pb),
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue) else { return nil }
        context.draw(self, in: CGRect(x: 0, y: 0, width: width, height: height))
        return pb
    }
}

func pixelBuffer(from image: CGImage, width: Int, height: Int) -> CVPixelBuffer? {
    let attrs: [CFString: Any] = [
        kCVPixelBufferCGImageCompatibilityKey: true,
        kCVPixelBufferCGBitmapContextCompatibilityKey: true
    ]

    var pixelBuffer: CVPixelBuffer?
    let status = CVPixelBufferCreate(
        kCFAllocatorDefault,
        width,
        height,
        kCVPixelFormatType_32ARGB,
        attrs as CFDictionary,
        &pixelBuffer
    )

    guard status == kCVReturnSuccess, let buffer = pixelBuffer else { return nil }

    CVPixelBufferLockBaseAddress(buffer, .readOnly)
    let pixelData = CVPixelBufferGetBaseAddress(buffer)
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let context = CGContext(
        data: pixelData,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue
    )

    context?.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
    CVPixelBufferUnlockBaseAddress(buffer, .readOnly)

    return buffer
}

func multiArrayToFloatArray(_ multiArray: MLMultiArray) -> [Float] {
    let count = multiArray.count
    var array = [Float](repeating: 0, count: count)
    
    for i in 0..<count {
        array[i] = multiArray[i].floatValue
    }
    
    return array
}
