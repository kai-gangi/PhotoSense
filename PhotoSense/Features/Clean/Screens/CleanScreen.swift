import SwiftUI

@MainActor
struct CleanScreen: View {

    @StateObject private var viewModel = CleanViewModel()
    @State private var selectedCategory: CleanCategory?
    @State private var headerScale: CGFloat = 0.9
    @State private var headerOpacity: Double = 0

    var body: some View {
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

            VStack(spacing: 16) {
                headerSection
                
                // Quick stats row
                quickStatsRow
                
                // Category cards - 2x2 grid
                categoryGrid
                
                Spacer()
            }
            .padding(.horizontal)
            .padding(.top, 8)
        }
        .navigationBarHidden(true)
        .onAppear {
            viewModel.loadIfNeeded()
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                headerScale = 1.0
                headerOpacity = 1.0
            }
        }
        .sheet(item: $selectedCategory) { category in
            sheetDestination(for: category)
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(spacing: 8) {
            // Animated icon
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [.cyan.opacity(0.3), .clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: 50
                        )
                    )
                    .frame(width: 80, height: 80)
                    .blur(radius: 10)
                
                Image(systemName: "sparkles")
                    .font(.system(size: 36, weight: .medium))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.cyan, .purple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .symbolEffect(.pulse, options: .repeating)
            }
            
            Text("Free Up Space")
                .font(.title.bold())
                .foregroundColor(.white)

            if viewModel.isInitialLoading {
                HStack(spacing: 8) {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(.cyan)
                        .scaleEffect(0.8)

                    Text("Analyzing photos…")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.6))
                }
            } else {
                Text("\(viewModel.totalCleanablePhotos) items can be cleaned")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.6))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .scaleEffect(headerScale)
        .opacity(headerOpacity)
    }
    
    // MARK: - Quick Stats Row
    
    private var quickStatsRow: some View {
        HStack(spacing: 12) {
            StatCard(
                icon: "arrow.down.circle.fill",
                value: viewModel.totalCleanableStorage,
                label: "Reclaimable",
                color: .cyan
            )
            
            StatCard(
                icon: "photo.stack.fill",
                value: "\(viewModel.totalCleanablePhotos)",
                label: "Items",
                color: .purple
            )
        }
    }
    
    // MARK: - Category Grid (2x2)
    
    private var categoryGrid: some View {
        let categories = CleanCategory.allCases
        return VStack(spacing: 12) {
            HStack(spacing: 12) {
                ForEach(categories.prefix(2)) { category in
                    CleanCategoryCard(
                        category: category,
                        photoCount: viewModel.count(for: category),
                        storageSize: viewModel.storageSize(for: category),
                        isLoading: viewModel.isLoadingFor(category)
                    ) {
                        HapticManager.mediumTap()
                        selectedCategory = category
                    }
                }
            }
            HStack(spacing: 12) {
                ForEach(categories.dropFirst(2).prefix(2)) { category in
                    CleanCategoryCard(
                        category: category,
                        photoCount: viewModel.count(for: category),
                        storageSize: viewModel.storageSize(for: category),
                        isLoading: viewModel.isLoadingFor(category)
                    ) {
                        HapticManager.mediumTap()
                        selectedCategory = category
                    }
                }
            }
        }
    }

    // MARK: - Sheet Routing

    @ViewBuilder
    private func sheetDestination(for category: CleanCategory) -> some View {
        switch category {
        case .screenshots:
            NavigationStack {
                ScreenshotCleanupView()
                    .navigationTitle("Screenshots")
                    .navigationBarTitleDisplayMode(.inline)
            }

        case .blurry:
            NavigationStack {
                BlurryCleanupView()
                    .navigationTitle("Blurry Photos")
                    .navigationBarTitleDisplayMode(.inline)
            }

        case .similar:
            NavigationStack {
                SimilarityCleanupView()
                    .navigationTitle("Similar Photos")
                    .navigationBarTitleDisplayMode(.inline)
            }

        case .duplicates:
            NavigationStack {
                DuplicatesCleanupView()
                    .navigationTitle("Exact Duplicates")
                    .navigationBarTitleDisplayMode(.inline)
            }


        default:
            NavigationStack {
                PlaceholderCategoryDetail(category: "Photos")
                    .navigationTitle("Photos")
                    .navigationBarTitleDisplayMode(.inline)
            }
        }
    }
}

// MARK: - Stat Card

private struct StatCard: View {
    let icon: String
    let value: String
    let label: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.headline.monospacedDigit())
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                
                Text(label)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.5))
            }
            
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(color.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - Tip Card

private struct TipCard: View {
    let icon: String
    let title: String
    let description: String
    let color: Color
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
                .frame(width: 32)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white)
                
                Text(description)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            Spacer()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.03))
        )
    }
}
