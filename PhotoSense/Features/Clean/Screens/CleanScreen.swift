import SwiftUI

@MainActor
struct CleanScreen: View {

    @StateObject private var viewModel = CleanViewModel()
    @State private var selectedCategory: CleanCategory?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 28) {
                    headerSection

                    ForEach(CleanCategory.allCases) { category in
                        CleanCategoryCard(
                            category: category,
                            photoCount: viewModel.count(for: category),
                            storageSize: viewModel.storageSize(for: category),
                            isLoading: viewModel.isLoadingFor(category)
                        ) {
                            selectedCategory = category
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
        }
        .navigationTitle("Clean")
        .navigationBarTitleDisplayMode(.large)
        .onAppear {
            viewModel.loadIfNeeded()
        }
        .sheet(item: $selectedCategory) { category in
            sheetDestination(for: category)
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(spacing: 8) {
            Text("Free Up Space")
                .font(.title2.bold())
                .foregroundColor(.white)

            if viewModel.isInitialLoading {
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(.white)

                Text("Analyzing photos…")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
            } else {
                Text("\(viewModel.totalCleanablePhotos) items • \(viewModel.totalCleanableStorage)")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.7))
                    .transition(.opacity.combined(with: .scale))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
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
                    .navigationTitle("Duplicates")
                    .navigationBarTitleDisplayMode(.inline)
            }

        case .duplicates:
            NavigationStack {
                DuplicatesCleanupView()
                    .navigationTitle("Duplicates")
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
