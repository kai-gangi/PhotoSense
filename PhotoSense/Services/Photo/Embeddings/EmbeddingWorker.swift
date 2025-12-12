import CoreData

enum EmbeddingWorker {

    static func processScene(id: String, context: NSManagedObjectContext) async {
        // TODO: Generate CLIP embedding lazily
    }

    static func processFace(id: String, context: NSManagedObjectContext) async {
        // TODO: run face recognition lazily
    }
}

