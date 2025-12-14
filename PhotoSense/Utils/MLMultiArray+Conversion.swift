import Photos
import UIKit
import CoreML

extension MLMultiArray {
    func toFloatArray() -> [Float] {
        let count = self.count
        var output = [Float](repeating: 0, count: count)
        for i in 0..<count {
            output[i] = self[i].floatValue
        }
        return output
    }
}

