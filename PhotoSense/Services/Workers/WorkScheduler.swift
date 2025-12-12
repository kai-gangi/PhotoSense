import Foundation

actor WorkScheduler {

    static let shared = WorkScheduler()

    private var queue: [WorkItem] = []
    private var running = false
    private let maxConcurrent = 2
    
    // Progress tracking
    private(set) var totalEnqueued = 0
    private(set) var processedCount = 0
    
    var progress: Double {
        guard totalEnqueued > 0 else { return 1.0 }
        return Double(processedCount) / Double(totalEnqueued)
    }

    func enqueue(_ item: WorkItem) {
        queue.append(item)
        totalEnqueued += 1
        startIfNeeded()
    }

    func enqueueMany(_ items: [WorkItem]) {
        queue.append(contentsOf: items)
        totalEnqueued += items.count
        startIfNeeded()
    }
    
    func resetProgress() {
        totalEnqueued = 0
        processedCount = 0
    }

    private func startIfNeeded() {
        guard !running else { return }
        running = true

        Task.detached(priority: .utility) {
            await self.run()
        }
    }

    private func run() async {
        let workerCount = maxConcurrent

        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<workerCount {
                group.addTask { await self.workerLoop() }
            }
            await group.waitForAll()
        }

        running = false
        
        // Reset when complete
        totalEnqueued = 0
        processedCount = 0
    }

    private func workerLoop() async {
        let ctx = PersistenceController.shared.newBackgroundContext()
        ctx.undoManager = nil

        while true {
            guard let next = queue.popFirst() else { break }

            switch next {
            case .blur(let id):
                await BlurWorker.process(id: id, context: ctx)

            case .sceneEmbedding(let id):
                await EmbeddingWorker.processScene(id: id, context: ctx)

            case .faceEmbedding(let id):
                await EmbeddingWorker.processFace(id: id, context: ctx)

            case .perceptualHash(let id):
                await SimilarityWorker.process(id: id, context: ctx)
                
            case .duplicateHash(let id):
                await DuplicateWorker.process(id: id, context: ctx)
                
            case .ocr(let id):
                await EmbeddingWorker.processOCR(id: id, context: ctx)
                
            case .fullAnalysis(let id):
                await EmbeddingWorker.processFullAnalysis(id: id, context: ctx)
            }
            
            processedCount += 1

            // Prevent thermal load
            try? await Task.sleep(nanoseconds: 5_000_000)
        }
    }
}

private extension Array {
    mutating func popFirst() -> Element? {
        isEmpty ? nil : removeFirst()
    }
}

