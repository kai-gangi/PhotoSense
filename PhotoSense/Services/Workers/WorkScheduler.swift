import Foundation

actor WorkScheduler {

    static let shared = WorkScheduler()

    private var queue: [WorkItem] = []
    private var running = false
    private let maxConcurrent = 2

    func enqueue(_ item: WorkItem) {
        queue.append(item)
        startIfNeeded()
    }

    func enqueueMany(_ items: [WorkItem]) {
        queue.append(contentsOf: items)
        startIfNeeded()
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
    }

    private func workerLoop() async {
        let ctx = PersistenceController.shared.newBackgroundContext()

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
            }

            // prevent thermal load
            try? await Task.sleep(nanoseconds: 5_000_000)
        }
    }
}

private extension Array {
    mutating func popFirst() -> Element? {
        isEmpty ? nil : removeFirst()
    }
}
