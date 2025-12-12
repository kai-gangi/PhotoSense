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
                // Animated gradient background
                LinearGradient(
                    colors: [
                        Color.black,
                        Color(white: 0.03)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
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
                    Button {
                        HapticManager.warning()
                        manualSwipeDirection = .left
                    } label: {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [.red, .orange.opacity(0.8)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .shadow(color: .red.opacity(0.5), radius: 10)
                            
                            Image(systemName: "xmark")
                                .font(.title.bold())
                                .foregroundColor(.white)
                        }
                        .frame(width: 64, height: 64)
                    }
                    .disabled(!hasPhoto)
                    .opacity(hasPhoto && !isCardBeingDragged ? 1 : 0)
                    .scaleEffect(hasPhoto && !isCardBeingDragged ? 1 : 0.8)
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isCardBeingDragged)
                    .padding(.leading, 8)
                    .padding(.bottom, 12)
                }
                .overlay(alignment: .bottomTrailing) {
                    Button {
                        HapticManager.success()
                        manualSwipeDirection = .right
                    } label: {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [.green, .cyan.opacity(0.7)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .shadow(color: .green.opacity(0.5), radius: 10)
                            
                            Image(systemName: "hand.thumbsup.fill")
                                .font(.title.bold())
                                .foregroundColor(.white)
                        }
                        .frame(width: 64, height: 64)
                    }
                    .disabled(!hasPhoto)
                    .opacity(hasPhoto && !isCardBeingDragged ? 1 : 0)
                    .scaleEffect(hasPhoto && !isCardBeingDragged ? 1 : 0.8)
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isCardBeingDragged)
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
        HStack(spacing: 10) {

            Button {
                HapticManager.mediumTap()
                showMonthPicker = true
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "calendar")
                        .font(.system(size: 11, weight: .semibold))
                    Text("Month")
                        .font(.caption2.bold())
                }
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.1))
                )
            }

            Button {
                HapticManager.mediumTap()
                showArchive = true
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "archivebox.fill")
                        .font(.system(size: 11, weight: .semibold))
                    Text(viewArchiveButtonTitle)
                        .font(.caption2.bold())
                }
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [.red.opacity(0.7), .orange.opacity(0.6)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                )
                .shadow(color: .red.opacity(0.3), radius: 6)
            }
        }
    }

    // EMPTY STATES
    private var emptyState: some View {
        VStack(spacing: 24) {
            // Show buttons at top like other states
            VStack(spacing: 6) {
                footerInfo
                footerButtons
            }
            .padding(.top, 20)
            
            Spacer()
            
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [.green.opacity(0.3), .clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: 60
                        )
                    )
                    .frame(width: 120, height: 120)
                    .blur(radius: 10)
                
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.green, .cyan],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .symbolEffect(.bounce, options: .nonRepeating)
            }
            
            VStack(spacing: 8) {
                Text("All Done!")
                    .font(.title.bold())
                    .foregroundColor(.white)
                
                Text("You've reviewed all your photos")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.6))
            }
            
            Spacer()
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
    // ARCHIVE SHEET
    // MARK: ————————————————
    @ViewBuilder
    private var archiveSheet: some View {
        NavigationView {
            ZStack {
                // Dark gradient background
                LinearGradient(
                    colors: [Color.black, Color(white: 0.05)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    archiveHeader
                    archiveGrid
                    if isSelectingArchive && !selectedArchiveIds.isEmpty {
                        archiveSelectionBar
                    }
                }
            }
            .navigationBarHidden(true)
            .onChange(of: viewModel.archivedPhotos.map(\.id)) { oldIds, ids in
                selectedArchiveIds = selectedArchiveIds.intersection(Set(ids))
                if ids.isEmpty { isSelectingArchive = false }
            }
        }
    }

    private var archiveHeader: some View {
        VStack(spacing: 16) {
            // Title row
            HStack {
                Text("Archive")
                    .font(.title.bold())
                    .foregroundColor(.white)
                Spacer()
                Button {
                    HapticManager.lightTap()
                    handleSelectButtonTap()
                } label: {
                    Text(selectButtonLabel)
                        .font(.subheadline.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [.cyan, .blue],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                        )
                }
                .disabled(viewModel.archivedPhotos.isEmpty)
                .opacity(viewModel.archivedPhotos.isEmpty ? 0.5 : 1)
            }
            
            // Summary row
            HStack {
                Text(archiveSummaryText)
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.6))
                Spacer()
                
                if !viewModel.archivedPhotos.isEmpty {
                    Button {
                        HapticManager.warning()
                        deleteAllArchivedPhotos()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "trash.fill")
                                .font(.caption)
                            Text("Delete All")
                                .font(.subheadline.bold())
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [.red, .orange.opacity(0.8)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                        )
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }

    private var archiveGrid: some View {
        GeometryReader { geo in
            let tileSize = (geo.size.width - 32 - 16) / 3
            ScrollView(showsIndicators: false) {
                if viewModel.archivedPhotos.isEmpty {
                    // Empty state
                    VStack(spacing: 16) {
                        Spacer()
                        Image(systemName: "archivebox")
                            .font(.system(size: 56))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.gray, .gray.opacity(0.5)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        Text("No Archived Photos")
                            .font(.title3.bold())
                            .foregroundColor(.white)
                        Text("Photos you swipe left will appear here")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.6))
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, minHeight: geo.size.height - 100)
                } else {
                    LazyVGrid(columns: archiveColumns, spacing: 8) {
                        ForEach(viewModel.archivedPhotos) { photo in
                            archiveTile(photo: photo, tileSize: tileSize)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .padding(.bottom, isSelectingArchive ? 120 : 20)
                }
            }
        }
    }

    private func archiveTile(photo: ArchivedPhoto, tileSize: CGFloat) -> some View {
        let isSelected = selectedArchiveIds.contains(photo.id)

        return ZStack(alignment: .topTrailing) {
            CleanupThumbnailImage(photoId: photo.id, size: tileSize)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            if isSelectingArchive {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundStyle(isSelected ? .cyan : .white.opacity(0.7))
                    .shadow(color: .black.opacity(0.5), radius: 3)
                    .padding(8)
            }
        }
        .frame(width: tileSize, height: tileSize)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(isSelected ? Color.cyan : Color.clear, lineWidth: 3)
        )
        .onTapGesture {
            HapticManager.lightTap()
            if isSelectingArchive {
                if isSelected { selectedArchiveIds.remove(photo.id) }
                else { selectedArchiveIds.insert(photo.id) }
            }
        }
    }

    private var archiveSelectionBar: some View {
        VStack(spacing: 12) {
            Text("\(selectedArchiveIds.count) selected")
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.white.opacity(0.7))
            
            HStack(spacing: 12) {
                Button {
                    HapticManager.warning()
                    Task { await viewModel.deleteArchivedPhotos(ids: Array(selectedArchiveIds)) }
                    resetArchiveSelectionState()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "trash.fill")
                        Text("Delete")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [.red, .orange.opacity(0.8)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                    )
                    .foregroundColor(.white)
                }

                Button {
                    HapticManager.success()
                    viewModel.recoverArchivedPhotos(ids: Array(selectedArchiveIds))
                    resetArchiveSelectionState()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.uturn.backward")
                        Text("Recover")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [.cyan, .blue.opacity(0.8)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                    )
                    .foregroundColor(.white)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .background(
            Rectangle()
                .fill(.ultraThinMaterial)
                .environment(\.colorScheme, .dark)
                .ignoresSafeArea(edges: .bottom)
        )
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
    
    @State private var rotation: Double = 0

    var body: some View {
        let clamped = min(max(progress, 0), 1)
        let tint = isComplete 
            ? LinearGradient(colors: [.green, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing)
            : LinearGradient(colors: [.cyan, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
        let base = Color.white.opacity(isActive ? 0.15 : 0.1)

        ZStack {
            // Background ring
            Circle()
                .stroke(base, lineWidth: lineWidth)
            
            // Progress ring with gradient
            Circle()
                .trim(from: 0, to: CGFloat(clamped))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: isComplete ? .green.opacity(0.5) : .cyan.opacity(0.5), radius: 4)
            
            // Checkmark or percentage
            if isComplete {
                Image(systemName: "checkmark")
                    .font(.system(size: size * 0.4, weight: .bold))
                    .foregroundStyle(
                        LinearGradient(colors: [.green, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
            }
        }
        .frame(width: size, height: size)
        .animation(.spring(response: 0.5, dampingFraction: 0.7), value: clamped)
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
