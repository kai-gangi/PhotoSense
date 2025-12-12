import SwiftUI

@MainActor
struct ChatScreen: View {

    @StateObject private var viewModel = ChatViewModel()

    // Image picker state
    @State private var showPhotoOptions = false
    @State private var showCamera = false
    @State private var showLibrary = false
    
    // Photo results sheet state
    @State private var showResultsSheet = false
    @State private var resultsPhotoIds: [String] = []
    
    // Animation states
    @State private var sendButtonRotation: Double = 0

    @FocusState private var isFocused: Bool

    var body: some View {
        ZStack {
            // Animated gradient background
            LinearGradient(
                colors: [
                    Color.black,
                    Color(white: 0.05)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            // Messages list - full screen, with bottom padding for input bar
            messagesList
            
            // Floating input bar at bottom
            VStack(spacing: 0) {
                Spacer()
                inputBar
            }
        }
        .sheet(isPresented: $showCamera) {
            ImagePicker(sourceType: .camera) { img in
                viewModel.attachedImage = img
                HapticManager.success()
            }
        }
        .sheet(isPresented: $showLibrary) {
            ImagePicker(sourceType: .photoLibrary) { img in
                viewModel.attachedImage = img
                HapticManager.success()
            }
        }
        .sheet(isPresented: $showResultsSheet) {
            PhotoResultsSheet(photoIds: resultsPhotoIds, isPresented: $showResultsSheet)
        }
        .confirmationDialog("Add Photo", isPresented: $showPhotoOptions, titleVisibility: .visible) {
            Button("Camera") { showCamera = true }
            Button("Photo Library") { showLibrary = true }
            Button("Cancel", role: .cancel) {}
        }
    }
}

extension ChatScreen {

    // MARK: - Messages List (with scroll to dismiss keyboard)
    private var messagesList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(viewModel.messages) { msg in
                        MessageRow(
                            message: msg,
                            onViewPhotos: { ids in
                                resultsPhotoIds = ids
                                showResultsSheet = true
                            }
                        )
                        .id(msg.id)
                    }
                }
                .padding(.top, 12)
                .padding(.bottom, 80)
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollContentBackground(.hidden)
            .onChange(of: viewModel.messages.count) {
                scrollToBottom(proxy)
            }
            .onChange(of: viewModel.streamingIndex) {
                scrollToBottom(proxy, force: true)
            }
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy, force: Bool = false) {
        guard let last = viewModel.messages.last else { return }
        DispatchQueue.main.async {
            withAnimation(.easeOut(duration: 0.2)) {
                proxy.scrollTo(last.id, anchor: .bottom)
            }
        }
    }

    // MARK: - Input Bar (Creative Floating Design)
    private var inputBar: some View {
        VStack(spacing: 0) {
            // Photo preview
            if let preview = viewModel.attachedImage {
                HStack {
                    ZStack(alignment: .topTrailing) {
                        Image(uiImage: preview)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 80, height: 80)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(
                                        LinearGradient(
                                            colors: [.cyan.opacity(0.5), .purple.opacity(0.5)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        lineWidth: 2
                                    )
                            )
                        
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                viewModel.attachedImage = nil
                            }
                            HapticManager.lightTap()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(.white, Color.black.opacity(0.6))
                                .shadow(radius: 2)
                        }
                        .offset(x: 6, y: -6)
                    }
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 10)
                .transition(.scale.combined(with: .opacity))
            }

            // Main input container - floating pill design
            HStack(spacing: 12) {
                // Photo button
                Button {
                    showPhotoOptions = true
                    HapticManager.mediumTap()
                } label: {
                    Image(systemName: "photo.badge.plus")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.cyan, .purple],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                
                // Text field
                TextField("Ask about your photos...", text: $viewModel.inputText, axis: .vertical)
                    .lineLimit(1...4)
                    .font(.body)
                    .foregroundColor(.white)
                    .focused($isFocused)
                    .tint(.cyan)
                
                // Send button
                Button {
                    HapticManager.mediumTap()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                        sendButtonRotation += 360
                    }
                    viewModel.send()
                    isFocused = false
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(
                            viewModel.canSend
                            ? LinearGradient(colors: [.cyan, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
                            : LinearGradient(colors: [.white.opacity(0.2), .white.opacity(0.15)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .rotationEffect(.degrees(sendButtonRotation))
                        .shadow(color: viewModel.canSend ? .cyan.opacity(0.4) : .clear, radius: 6)
                }
                .disabled(!viewModel.canSend)
                .scaleEffect(viewModel.canSend ? 1.0 : 0.9)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: viewModel.canSend)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(Color.white.opacity(0.08))
                    .overlay(
                        Capsule()
                            .stroke(
                                isFocused
                                ? LinearGradient(colors: [.cyan.opacity(0.4), .purple.opacity(0.4)], startPoint: .leading, endPoint: .trailing)
                                : LinearGradient(colors: [.white.opacity(0.1), .white.opacity(0.05)], startPoint: .leading, endPoint: .trailing),
                                lineWidth: 1
                            )
                    )
            )
            .padding(.horizontal, 12)
            .padding(.bottom, 8)
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: viewModel.attachedImage != nil)
        .animation(.easeInOut(duration: 0.2), value: isFocused)
    }
}
