import Foundation
import Photos

@MainActor
final class SwipeViewModel: ObservableObject {

    @Published var months: [PhotoMonth] = []
    @Published var currentMonthIndex = 0
    @Published var currentPhotoIndex = 0
    @Published var archivedPhotos: [ArchivedPhoto] = [] {
        didSet { if !isRestoringArchive { persistArchivedPhotos() } }
    }
    @Published private(set) var monthProgress: [String: MonthProgressRecord] = [:] {
        didSet { if !isRestoringProgress { persistMonthProgress() } }
    }
    @Published var emptySelectionDisplayName: String? = nil
    let monthSelectionOptions = SwipeViewModel.buildMonthSelectionOptions()

    private static let byteFormatter: ByteCountFormatter = {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter
    }()
    private var hasLoaded = false

    private let archiveStoreKey = "SwipeArchivedPhotosStore"
    private let progressStoreKey = "SwipeMonthProgressStore"
    private var isRestoringArchive = false
    private var isRestoringProgress = false

    var currentMonth: PhotoMonth? {
        months.indices.contains(currentMonthIndex) ? months[currentMonthIndex] : nil
    }
    
    func skipMonth() {
        guard let month = currentMonth else { return }
        updateProgress(for: month, processed: currentPhotoIndex)
        finishMonth(markComplete: false)
    }

    // MARK: Load months
    func loadMonthsAsync() async {
        guard !hasLoaded else { return }
        hasLoaded = true

        months = await Self.loadMonthsOffMainThread()
        refreshProgressTotals()
        currentMonthIndex = months.isEmpty ? -1 : 0
        applySavedProgressToCurrentMonth()
        emptySelectionDisplayName = nil
    }

    // MARK: Swipe actions
    func handleSwipe(_ direction: SwipeDirection) {
        guard let month = currentMonth else { return }

        if direction == .left,
           month.photoIds.indices.contains(currentPhotoIndex) {
            archivePhoto(month.photoIds[currentPhotoIndex])
        }

        currentPhotoIndex += 1
        updateProgress(for: month, processed: currentPhotoIndex)

        if currentPhotoIndex >= month.photoIds.count {
            finishMonth(markComplete: true)
        }
    }

    private func finishMonth(markComplete: Bool = true) {
        if let month = currentMonth {
            if markComplete {
                updateProgress(for: month, processed: month.photoIds.count)
            } else {
                updateProgress(for: month, processed: currentPhotoIndex)
            }
        }

        currentMonthIndex += 1
        if currentMonthIndex >= months.count {
            currentMonthIndex = max(0, months.count - 1)
        }
        applySavedProgressToCurrentMonth()
        emptySelectionDisplayName = nil
    }

    func selectMonth(_ option: MonthSelectionOption) {
        if let month = currentMonth {
            updateProgress(for: month, processed: currentPhotoIndex)
        }

        if let index = months.firstIndex(where: { $0.year == option.year && $0.month == option.month }) {
            currentMonthIndex = index
            applySavedProgressToCurrentMonth()
        } else {
            currentMonthIndex = -1
            currentPhotoIndex = 0
            emptySelectionDisplayName = option.displayName
        }
    }

    func isCurrentMonth(_ option: MonthSelectionOption) -> Bool {
        guard let month = currentMonth else { return false }
        return month.year == option.year && month.month == option.month
    }

    // MARK: Progress helpers
    func progressFraction(for month: PhotoMonth) -> Double {
        let record = monthProgress[monthKey(for: month)]
        let total = record?.total ?? month.photoIds.count
        guard total > 0 else { return 0 }
        return min(Double(record?.processed ?? 0) / Double(total), 1)
    }

    func isMonthComplete(_ month: PhotoMonth) -> Bool {
        let record = monthProgress[monthKey(for: month)]
        let total = record?.total ?? month.photoIds.count
        guard total > 0 else { return false }
        return (record?.processed ?? 0) >= total
    }

    func progressInfo(for option: MonthSelectionOption) -> MonthProgressInfo {
        if let month = months.first(where: { $0.year == option.year && $0.month == option.month }) {
            return MonthProgressInfo(
                progress: progressFraction(for: month),
                isComplete: isMonthComplete(month),
                hasData: true
            )
        }

        let key = monthKey(year: option.year, month: option.month)
        guard let record = monthProgress[key], record.total > 0 else {
            return MonthProgressInfo(progress: 0, isComplete: false, hasData: false)
        }
        let progress = min(Double(record.processed) / Double(record.total), 1)
        return MonthProgressInfo(progress: progress, isComplete: record.processed >= record.total, hasData: true)
    }

    // MARK: Persistence
    private func persistArchivedPhotos() {
        guard let data = try? JSONEncoder().encode(archivedPhotos) else { return }
        UserDefaults.standard.set(data, forKey: archiveStoreKey)
    }

    private func restoreArchivedPhotos() {
        guard let data = UserDefaults.standard.data(forKey: archiveStoreKey),
              let decoded = try? JSONDecoder().decode([ArchivedPhoto].self, from: data) else { return }
        isRestoringArchive = true
        archivedPhotos = decoded
        isRestoringArchive = false
    }

    private func persistMonthProgress() {
        guard let data = try? JSONEncoder().encode(monthProgress) else { return }
        UserDefaults.standard.set(data, forKey: progressStoreKey)
    }

    private func restoreMonthProgress() {
        guard let data = UserDefaults.standard.data(forKey: progressStoreKey),
              let decoded = try? JSONDecoder().decode([String: MonthProgressRecord].self, from: data) else { return }
        isRestoringProgress = true
        monthProgress = decoded
        isRestoringProgress = false
    }

    private func refreshProgressTotals() {
        for month in months {
            let key = monthKey(for: month)
            if var record = monthProgress[key] {
                if record.total != month.photoIds.count {
                    record.total = month.photoIds.count
                    monthProgress[key] = record
                }
            }
        }
    }

    private func applySavedProgressToCurrentMonth() {
        guard let month = currentMonth else {
            currentPhotoIndex = 0
            return
        }
        let saved = savedIndex(for: month)
        currentPhotoIndex = min(saved, max(month.photoIds.count - 1, 0))
        updateProgress(for: month, processed: saved)
    }

    private func updateProgress(for month: PhotoMonth, processed: Int) {
        let total = month.photoIds.count
        let clamped = max(0, min(processed, total))
        monthProgress[monthKey(for: month)] = MonthProgressRecord(processed: clamped, total: total)
    }

    private func savedIndex(for month: PhotoMonth) -> Int {
        let record = monthProgress[monthKey(for: month)]
        let total = month.photoIds.count
        guard total > 0 else { return 0 }
        let processed = min(record?.processed ?? 0, total)
        return processed >= total ? max(0, total - 1) : processed
    }

    private func monthKey(for month: PhotoMonth) -> String {
        "\(month.year)-\(month.month)"
    }

    private func monthKey(year: Int, month: Int) -> String {
        "\(year)-\(month)"
    }

    func archiveSummary() -> ArchiveSummary {
        let totalBytes = archivedPhotos.compactMap(\.sizeBytes).reduce(0, +)
        return ArchiveSummary(count: archivedPhotos.count, totalBytes: totalBytes)
    }

    func formattedSize(for bytes: Int64?) -> String {
        guard let bytes else { return "Calculating size..." }
        return SwipeViewModel.byteFormatter.string(fromByteCount: bytes)
    }

    func formattedByteCount(_ bytes: Int64) -> String {
        SwipeViewModel.byteFormatter.string(fromByteCount: bytes)
    }

    func deleteArchivedPhotos(ids: [String]? = nil) async {
        let targetIds = ids ?? archivedPhotos.map(\.id)
        guard !targetIds.isEmpty else { return }
        await deletePhotos(targetIds)
        archivedPhotos.removeAll { targetIds.contains($0.id) }
    }

    func recoverArchivedPhotos(ids: [String]) {
        guard !ids.isEmpty else { return }
        archivedPhotos.removeAll { ids.contains($0.id) }
    }

    private func deletePhotos(_ ids: [String]) async {
        let fetch = PHAsset.fetchAssets(withLocalIdentifiers: ids, options: nil)
        var assets: [PHAsset] = []
        fetch.enumerateObjects { asset, _, _ in assets.append(asset) }

        try? await PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.deleteAssets(assets as NSArray)
        }
    }

    private func archivePhoto(_ id: String) {
        guard !archivedPhotos.contains(where: { $0.id == id }) else { return }
        archivedPhotos.append(ArchivedPhoto(id: id, sizeBytes: nil))
        Task { [weak self] in
            guard let bytes = await Self.fetchSizeBytes(for: id) else { return }
            self?.updateArchivedPhotoSize(id: id, bytes: bytes)
        }
    }
    
    private func updateArchivedPhotoSize(id: String, bytes: Int64) {
        guard let idx = archivedPhotos.firstIndex(where: { $0.id == id }) else { return }
        archivedPhotos[idx].sizeBytes = bytes
    }

    private static func fetchSizeBytes(for id: String) async -> Int64? {
        await withCheckedContinuation { cont in
            DispatchQueue.global(qos: .utility).async {
                let fetch = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil)
                guard let asset = fetch.firstObject else {
                    cont.resume(returning: nil)
                    return
                }
                let size = PHAssetResource.assetResources(for: asset)
                    .compactMap { ($0.value(forKey: "fileSize") as? NSNumber)?.int64Value }
                    .max()
                cont.resume(returning: size)
            }
        }
    }

    // MARK: Background loading
    private static func loadMonthsOffMainThread() async -> [PhotoMonth] {
        await withCheckedContinuation { cont in
            DispatchQueue.global(qos: .userInitiated).async {
                let opts = PHFetchOptions()
                opts.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]

                let result = PHAsset.fetchAssets(with: .image, options: opts)
                var groups: [String: [String]] = [:]

                result.enumerateObjects { asset, _, _ in
                    guard let date = asset.creationDate else { return }
                    let comps = Calendar.current.dateComponents([.year, .month], from: date)
                    let key = "\(comps.year!)-\(comps.month!)"
                    groups[key, default: []].append(asset.localIdentifier)
                }

                var months = groups.map { key, ids in
                    let parts = key.split(separator: "-")
                    return PhotoMonth(
                        year: Int(parts[0]) ?? 0,
                        month: Int(parts[1]) ?? 0,
                        photoIds: ids
                    )
                }

                months.sort { ($0.year, $0.month) > ($1.year, $1.month) }
                cont.resume(returning: months)
            }
        }
    }

    private static func buildMonthSelectionOptions() -> [MonthSelectionOption] {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"

        guard var cursor = calendar.date(from: calendar.dateComponents([.year, .month], from: Date())),
              let earliest = calendar.date(from: DateComponents(year: 2000, month: 1)) else { return [] }

        var options: [MonthSelectionOption] = []
        while cursor >= earliest {
            let comps = calendar.dateComponents([.year, .month], from: cursor)
            if let year = comps.year, let month = comps.month {
                options.append(MonthSelectionOption(year: year, month: month, displayName: formatter.string(from: cursor)))
            }
            guard let next = calendar.date(byAdding: .month, value: -1, to: cursor) else { break }
            cursor = next
        }

        return options
    }

    init() {
        restoreArchivedPhotos()
        restoreMonthProgress()
    }
}

// MARK: Model
struct PhotoMonth: Identifiable {
    let id = UUID()
    let year: Int
    let month: Int
    let photoIds: [String]

    var displayName: String {
        let date = Calendar.current.date(from: DateComponents(year: year, month: month)) ?? Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: date)
    }
}

struct ArchivedPhoto: Identifiable, Hashable, Codable {
    let id: String
    var sizeBytes: Int64?
}

struct MonthProgressRecord: Codable, Hashable {
    var processed: Int
    var total: Int
}

struct MonthProgressInfo {
    let progress: Double
    let isComplete: Bool
    let hasData: Bool
}

enum SwipeDirection { case left, right }

struct MonthSelectionOption: Identifiable, Hashable {
    var id: String { "\(year)-\(month)" }
    let year: Int
    let month: Int
    let displayName: String
}

struct ArchiveSummary {
    let count: Int
    let totalBytes: Int64
}
