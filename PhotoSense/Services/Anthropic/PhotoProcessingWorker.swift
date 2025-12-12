import Foundation

final class PhotoProcessingWorker {
    static let shared = PhotoProcessingWorker()

    private let queue = DispatchQueue(label: "ai.processing.queue",
                                      qos: .utility,
                                      attributes: .concurrent)

    func schedule(_ block: @escaping () -> Void) {
        queue.async(execute: block)
    }
}
