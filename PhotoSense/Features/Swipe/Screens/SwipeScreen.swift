import SwiftUI
import Photos

struct SwipeScreen: View {
    @ObservedObject var viewModel: SwipeViewModel

    @State private var isLoading = true
    @State private var showMonthPicker = false
    @State private var showArchive = false
    @State private var isSelectingArchive = false
    @State private var selectedArchiveIds: Set<String> = []
    @State private var manualSwipeDirection: SwipeDirection?
    @State private var isCardBeingDragged = false

    private let archiveColumns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)

    private var viewArchiveButtonTitle: String {
        let count = viewModel.archivedPhotos.count
        return count > 0 ? "View Archive (\(count))" : "View Archive"
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()
                mainContent
            }
            .navigationBarHidden(true)
            .task {
                if viewModel.months.isEmpty {
                    await viewModel.loadMonthsAsync()
                    isLoading = false
                }
            }
        }
        .sheet(isPresented: $showMonthPicker) { monthSelectionSheet }
        .sheet(isPresented: $showArchive) { archiveSheet }
    }

    // MAIN CONTENT
    @ViewBuilder
    private var mainContent: some View {
        if isLoading {
            ProgressView().tint(.white)
        }
        else if viewModel.months.isEmpty {
            emptyState
        }
        else if let month = viewModel.currentMonth {
            monthView(month)
        }
        else if let emptyName = viewModel.emptySelectionDisplayName {
            emptyMonthState(emptyName)
        }
        else {
            emptyMonthState(nil)
        }
    }

    // MARK: ————————————————
    // MONTH VIEW (clean, stable, no clipping)
    // MARK: ————————————————
    private func monthView(_ month: PhotoMonth) -> some View {
        GeometryReader { geo in
            let cardWidth = min(geo.size.width - 48, 320)
            let cardHeight = min(geo.size.height * 0.75, 520)
            let hasPhoto = month.photoIds.indices.contains(viewModel.currentPhotoIndex)

            VStack(spacing: 24) {
                // TOP INFO
                VStack(spacing: 6) {
                    footerInfo
                    footerButtons
                }
                .padding(.top, 20)

                ZStack {
                    // PHOTO CARD
                    if hasPhoto {
                        SwipeablePhotoCard(
                            photoId: month.photoIds[viewModel.currentPhotoIndex],
                            onSwipe: viewModel.handleSwipe,
                            manualSwipeDirection: $manualSwipeDirection,
                            width: cardWidth,
                            height: cardHeight,
                            isUserDragging: $isCardBeingDragged
                        )
                        .id(month.photoIds[viewModel.currentPhotoIndex])
                    } else {
                        Text("No photos available")
                            .foregroundColor(.white.opacity(0.7))
                            .frame(width: cardWidth, height: cardHeight)
                    }
                }
                .frame(width: cardWidth, height: cardHeight)
                .overlay(alignment: .bottomLeading) {
                    Button { manualSwipeDirection = .left } label: {
                        Image(systemName: "xmark")
                            .font(.title.bold())
                            .foregroundColor(.white)
                            .frame(width: 64, height: 64)
                            .background(Circle().fill(Color.red))
                    }
                    .disabled(!hasPhoto)
                    .opacity(hasPhoto && !isCardBeingDragged ? 1 : 0)
                    .padding(.leading, 8)
                    .padding(.bottom, 12)
                }
                .overlay(alignment: .bottomTrailing) {
                    Button { manualSwipeDirection = .right } label: {
                        Image(systemName: "hand.thumbsup.fill")
                            .font(.title.bold())
                            .foregroundColor(.white)
                            .frame(width: 64, height: 64)
                            .background(Circle().fill(Color.green))
                    }
                    .disabled(!hasPhoto)
                    .opacity(hasPhoto && !isCardBeingDragged ? 1 : 0)
                    .padding(.trailing, 8)
                    .padding(.bottom, 12)
                }

                Spacer(minLength: 40)  // keeps tab bar from covering buttons
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
        }
    }

    // MARK: — FOOTER INFO AT TOP —
    @ViewBuilder
    private var footerInfo: some View {
        if let month = viewModel.currentMonth {
            HStack(spacing: 12) {
                ProgressRingView(
                    progress: viewModel.progressFraction(for: month),
                    isComplete: viewModel.isMonthComplete(month),
                    isActive: true,
                    size: 38
                )
                VStack(spacing: 2) {
                    Text(month.displayName)
                        .font(.title3.bold())
                        .foregroundColor(.white)
                    Text("\(viewModel.currentPhotoIndex + 1) of \(month.photoIds.count)")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.6))
                }
            }
        } else if let name = viewModel.emptySelectionDisplayName {
            Text("Nothing found for \(name)")
                .font(.caption)
                .foregroundColor(.white.opacity(0.6))
        } else {
            Text("No photos available.")
                .font(.caption)
                .foregroundColor(.white.opacity(0.6))
        }
    }

    private var footerButtons: some View {
        HStack(spacing: 12) {

            Button("Select Month") { showMonthPicker = true }
                .font(.caption.bold())
                .foregroundColor(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Color.white.opacity(0.15))
                .cornerRadius(10)

            Button(viewArchiveButtonTitle) { showArchive = true }
                .font(.caption.bold())
                .foregroundColor(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Color.red.opacity(0.9))
                .cornerRadius(10)
        }
    }

    // EMPTY STATES
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 64))
                .foregroundColor(.green)
            Text("All Done!")
                .font(.title.bold())
                .foregroundColor(.white)
            Text("You've reviewed all your photos")
                .foregroundColor(.white.opacity(0.7))
        }
    }

    private func emptyMonthState(_ name: String?) -> some View {
        VStack(spacing: 24) {
            VStack(spacing: 6) {
                footerInfo
                footerButtons
            }
            .padding(.top, 20)

            Spacer()

            VStack(spacing: 8) {
                Text("No photos")
                    .font(.headline)
                    .foregroundColor(.white)
                if let name {
                    Text("Nothing found for \(name).")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.7))
                } else {
                    Text("Try another month or refresh your library.")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.7))
                }
            }

            Spacer()
        }
        .padding(.horizontal, 24)
    }

    // MARK: ————————————————
    // MONTH SELECTION SHEET
    // MARK: ————————————————
    @ViewBuilder
    private var monthSelectionSheet: some View {
        NavigationView {
            List {
                ForEach(viewModel.monthSelectionOptions) { option in
                    MonthSelectionRow(
                        option: option,
                        progressInfo: viewModel.progressInfo(for: option),
                        isCurrent: viewModel.isCurrentMonth(option)
                    ) {
                        viewModel.selectMonth(option)
                        showMonthPicker = false
                    }
                }
            }
            .navigationTitle("Select Month")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { showMonthPicker = false }
                }
            }
        }
    }

    // MARK: ————————————————
    // ARCHIVE SHEET (unchanged)
    // MARK: ————————————————
    @ViewBuilder
    private var archiveSheet: some View {
        NavigationView {
            VStack(spacing: 0) {
                archiveHeader
                archiveGrid
                if isSelectingArchive {
                    archiveSelectionBar
                }
            }
            .navigationBarHidden(true)
            .onChange(of: viewModel.archivedPhotos.map(\.id)) { ids in
                selectedArchiveIds = selectedArchiveIds.intersection(Set(ids))
                if ids.isEmpty { isSelectingArchive = false }
            }
        }
    }

    private var archiveHeader: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Archive")
                    .font(.title.bold())
                Spacer()
                Button(selectButtonLabel, action: handleSelectButtonTap)
                    .font(.caption.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.blue)
                    .cornerRadius(999)
                    .disabled(viewModel.archivedPhotos.isEmpty)
            }
            HStack {
                Text(archiveSummaryText)
                    .foregroundColor(.secondary)
                Spacer()
                Button("Delete All", action: deleteAllArchivedPhotos)
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.red)
                    .cornerRadius(999)
                    .opacity(viewModel.archivedPhotos.isEmpty ? 0.5 : 1)
                    .disabled(viewModel.archivedPhotos.isEmpty)
            }
        }
        .padding()
    }

    private var archiveGrid: some View {
        GeometryReader { geo in
            let tileSize = (geo.size.width - 32 - 16) / 3
            ScrollView {
                LazyVGrid(columns: archiveColumns, spacing: 8) {
                    ForEach(viewModel.archivedPhotos) { photo in
                        archiveTile(photo: photo, tileSize: tileSize)
                    }
                }
                .padding(.horizontal)
                .padding(.top, 12)
                .padding(.bottom, isSelectingArchive ? 60 : 20)
            }
        }
    }

    private func archiveTile(photo: ArchivedPhoto, tileSize: CGFloat) -> some View {
        let isSelected = selectedArchiveIds.contains(photo.id)

        return ZStack {
            CleanupThumbnailImage(photoId: photo.id, size: tileSize)

            if isSelectingArchive {
                VStack {
                    HStack {
                        Spacer()
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(isSelected ? .blue : .white)
                    }
                    Spacer()
                }
                .padding(6)
            }
        }
        .frame(width: tileSize, height: tileSize)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 3)
        )
        .onTapGesture {
            if isSelectingArchive {
                if isSelected { selectedArchiveIds.remove(photo.id) }
                else { selectedArchiveIds.insert(photo.id) }
            }
        }
    }

    private var archiveSelectionBar: some View {
        VStack(spacing: 10) {
            Text("Selected: \(selectedArchiveIds.count)")
            HStack {
                Button("Delete") {
                    Task { await viewModel.deleteArchivedPhotos(ids: Array(selectedArchiveIds)) }
                    resetArchiveSelectionState()
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.red)
                .foregroundColor(.white)
                .cornerRadius(10)

                Button("Recover") {
                    viewModel.recoverArchivedPhotos(ids: Array(selectedArchiveIds))
                    resetArchiveSelectionState()
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.green)
                .foregroundColor(.white)
                .cornerRadius(10)
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
    }

    private var archiveSummaryText: String {
        let summary = viewModel.archiveSummary()
        let noun = summary.count == 1 ? "photo" : "photos"
        return "\(summary.count) \(noun) • \(viewModel.formattedByteCount(summary.totalBytes))"
    }

    private var selectButtonLabel: String {
        if !isSelectingArchive { return "Select" }
        return selectedArchiveIds.isEmpty ? "Select All" : "Deselect All"
    }

    private func handleSelectButtonTap() {
        if !isSelectingArchive {
            isSelectingArchive = true
            selectedArchiveIds.removeAll()
        } else if selectedArchiveIds.isEmpty {
            selectedArchiveIds = Set(viewModel.archivedPhotos.map(\.id))
        } else {
            selectedArchiveIds.removeAll()
        }
    }

    private func deleteAllArchivedPhotos() {
        Task {
            await viewModel.deleteArchivedPhotos()
            resetArchiveSelectionState()
        }
    }

    private func resetArchiveSelectionState() {
        selectedArchiveIds.removeAll()
        isSelectingArchive = false
    }
}


private struct ProgressRingView: View {
    var progress: Double
    var isComplete: Bool
    var isActive: Bool
    var size: CGFloat = 32
    var lineWidth: CGFloat = 5

    var body: some View {
        let clamped = min(max(progress, 0), 1)
        let tint = isComplete ? Color.green : Color.green.opacity(isActive ? 1 : 0.3)
        let base = Color.white.opacity(isActive ? 0.25 : 0.1)

        ZStack {
            Circle()
                .stroke(base, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(clamped))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            if isComplete {
                Image(systemName: "checkmark")
                    .font(.system(size: size * 0.45, weight: .bold))
                    .foregroundColor(.green)
            }
        }
        .frame(width: size, height: size)
    }
}

private struct MonthSelectionRow: View {
    let option: MonthSelectionOption
    let progressInfo: MonthProgressInfo
    let isCurrent: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                ProgressRingView(
                    progress: progressInfo.progress,
                    isComplete: progressInfo.isComplete,
                    isActive: progressInfo.hasData,
                    size: 28,
                    lineWidth: 4
                )
                Text(option.displayName)
                Spacer()
                if isCurrent {
                    Image(systemName: "checkmark")
                        .foregroundColor(.green)
                }
            }
        }
    }
}
