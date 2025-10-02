//
//  ChatScreen.swift
//  PhotoSense
//
//  Purpose:
//  Main conversational interface displaying streamed assistant responses,
//  user messages, and photo tool result cards with actions.
//
//  Responsibilities:
//  - Render message list with auto-scroll during new messages & streaming
//  - Provide quick tool shortcut entry
//  - Handle photo viewing, deletion, and album creation flows
//  - Manage media picker & camera presentation
//
//  Concurrency:
//  All view-model interactions occur on the main actor (ChatViewModel is @MainActor).
//
//  Accessibility:
//  Core interactive elements include identifiers for UI testing.
//
//  NOTE: Keep logic here UI-focused; business logic stays in ChatViewModel.
//

import SwiftUI

@MainActor
struct ChatScreen: View {
    // MARK: - State / Dependencies
    @StateObject private var viewModel: ChatViewModel
    @State private var inputText = ""
    @FocusState private var isInputFocused: Bool
    
    // REMOVE ActiveSheet + related state, RESTORE original booleans/arrays
    // Re-added simple presentation state:
    @State private var showingPhotoViewer = false
    @State private var selectedPhotoIds: [String] = []
    @State private var showingImagePicker = false
    @State private var showingCamera = false
    @State private var showingAlbumCreation = false
    @State private var albumCreationPhotoIds: [String] = []
    @State private var albumName = ""
    @State private var showingPhotoOptions = false
    
    // Remove: activeSheet, albumName reset in onDismiss
    /// Restored convenience initializer with default view model.
    init(viewModel: ChatViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }
    
    // MARK: - Body
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack {
                messageList
                toolShortcuts
                inputBar
            }
            .onAppear { viewModel.importPhotosToCoreData() }
            // RESTORE per-sheet modifiers
            .sheet(isPresented: $showingPhotoViewer) {
                PhotoViewerScreen(photoIds: selectedPhotoIds)
            }
            .sheet(isPresented: $showingImagePicker) {
                ImagePicker(sourceType: .photoLibrary) { _ in
                    inputText += " [Photo attached]"
                }
            }
            .sheet(isPresented: $showingCamera) {
                ImagePicker(sourceType: .camera) { _ in
                    inputText += " [Photo captured]"
                }
            }
            .confirmationDialog("Add Photo", isPresented: $showingPhotoOptions, titleVisibility: .visible) {
                Button("Photo Library") { showingImagePicker = true }
                Button("Camera") { showingCamera = true }
                Button("Cancel", role: .cancel) { }
            }
            .alert("Create Album", isPresented: $showingAlbumCreation) {
                TextField("Album Name", text: $albumName)
                    .textInputAutocapitalization(.words)
                Button("Create") {
                    let name = albumName.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !name.isEmpty else { return }
                    Task {
                        await viewModel.createAlbum(name: name, photoIds: albumCreationPhotoIds)
                        albumName = ""
                        albumCreationPhotoIds = []
                    }
                }
                .disabled(albumName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                Button("Cancel", role: .cancel) {
                    albumName = ""
                    albumCreationPhotoIds = []
                }
            } message: {
                Text("Enter a name for your new album with \(albumCreationPhotoIds.count) photos.")
            }
        }
    }
    
    // MARK: - Subviews
    
    /// Scrollable message list with auto-scrolling on changes.
    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack {
                    ForEach(viewModel.messages) { msg in
                        MessageBubble(
                            message: msg,
                            onViewPhotos: { ids in
                                selectedPhotoIds = ids
                                showingPhotoViewer = true
                            },
                            onDeletePhotos: { ids in
                                Task { await viewModel.deletePhotos(ids) }
                            },
                            onCreateAlbum: { ids in
                                albumCreationPhotoIds = ids
                                showingAlbumCreation = true
                            }
                        )
                        .id(msg.id)
                        .padding(.top, 2)
                    }
                }
            }
            .onChange(of: viewModel.messages.count) { _ in
                scrollToBottom(proxy, duration: 0.5)
            }
            .onChange(of: viewModel.streamingMessageIndex) { _ in
                scrollToBottom(proxy, duration: 0.3)
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    scrollToBottom(proxy, duration: 0.25)
                }
            }
        }
    }
    
    /// Horizontal quick tool buttons.
    private var toolShortcuts: some View {
        ToolShortcuts(onToolTap: { inputText = $0 })
            .padding(.horizontal, 16)
            .accessibilityIdentifier("ToolShortcuts")
    }
    
    /// Chat input bar (text field + actions).
    private var inputBar: some View {
        ChatInputField(
            text: $inputText,
            isFocused: _isInputFocused,
            showingPhotoOptions: $showingPhotoOptions,
            onSend: handleSend
        )
        .padding(.vertical, 12)
        .accessibilityIdentifier("ChatInputBar")
    }
    
    // MARK: - Actions
    
    /// Handles sending current input text via the view model.
    private func handleSend() {
        let trimmed = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        inputText = ""
        Task {
            await viewModel.sendMessage(trimmed)
        }
    }
    
    /// Smooth scroll to last message if available.
    private func scrollToBottom(_ proxy: ScrollViewProxy, duration: Double) {
        guard let last = viewModel.messages.last else { return }
        withAnimation(.easeOut(duration: duration)) {
            proxy.scrollTo(last.id, anchor: .bottom)
        }
    }
}

// MARK: - MessageBubble

/// Single chat message rendering (user vs assistant) with optional photo results.
private struct MessageBubble: View {
    let message: ChatMessage
    let onViewPhotos: ([String]) -> Void
    let onDeletePhotos: ([String]) -> Void
    let onCreateAlbum: ([String]) -> Void
    
    var body: some View {
        HStack {
            if message.role == "user" {
                Spacer(minLength: 60)
                Text(message.content)
                    .chatBubbleStyle(isUser: true)
                    .padding(.horizontal, 16)
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    if !message.content.isEmpty {
                        HStack {
                            Text(message.content)
                                .chatBubbleStyle(isUser: false)
                                .padding(.horizontal, 16)
                            Spacer(minLength: 60)
                        }
                    }
                    if let ids = message.imageIdentifiers, !ids.isEmpty {
                        PhotoToolResultCard(
                            imageIds: Array(ids.prefix(6)),
                            totalCount: ids.count,
                            onViewPhotos: onViewPhotos,
                            onDeletePhotos: onDeletePhotos,
                            onCreateAlbum: onCreateAlbum
                        )
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .accessibilityIdentifier("MessageBubble-\(message.id)")
    }
}

// MARK: - PhotoToolResultCard

/// Card summarizing a photo search result (preview grid + actions).
private struct PhotoToolResultCard: View {
    let imageIds: [String]
    let totalCount: Int
    let onViewPhotos: ([String]) -> Void
    let onDeletePhotos: ([String]) -> Void
    let onCreateAlbum: ([String]) -> Void
    
    @State private var isDeleting = false
    @State private var showDeletedAnimation = false
    
    var body: some View {
        HStack {
            Spacer()
            VStack(spacing: 16) {
                header
                content
                actions
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.black)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.white.opacity(0.2), lineWidth: 1)
                    )
            )
            .shadow(color: Color.black.opacity(0.3), radius: 8, x: 0, y: 4)
            Spacer()
        }
        .padding(.horizontal, 16)
        .accessibilityIdentifier("PhotoToolResultCard")
    }
    
    private var header: some View {
        HStack {
            Text("\(totalCount) photos found")
                .font(.caption)
                .foregroundColor(.white.opacity(0.8))
            Spacer()
            if totalCount > imageIds.count {
                Text("Showing \(imageIds.count)")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.6))
            }
        }
    }
    
    @ViewBuilder
    private var content: some View {
        if !showDeletedAnimation {
            PhotoPreviewGrid(ids: imageIds)
                .scaleEffect(isDeleting ? 0.95 : 1.0)
                .opacity(isDeleting ? 0.6 : 1.0)
                .animation(.easeInOut(duration: 0.3), value: isDeleting)
        } else {
            PhotosDeletedAnimation()
        }
    }
    
    private var actions: some View {
        HStack(spacing: 12) {
            Button("View All") { onViewPhotos(imageIds) }
                .buttonStyle(ToolActionButtonStyle(style: .primary))
                .disabled(isDeleting)
            
            Button("Delete All") { handleDeleteAll() }
                .buttonStyle(ToolActionButtonStyle(style: .destructive))
                .disabled(isDeleting)
            
            Button("Create Album") { onCreateAlbum(imageIds) }
                .buttonStyle(ToolActionButtonStyle(style: .secondary))
                .disabled(isDeleting)
        }
    }
    
    /// Animated delete -> feedback -> revert state.
    private func handleDeleteAll() {
        withAnimation(.easeInOut(duration: 0.3)) { isDeleting = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            onDeletePhotos(imageIds)
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                showDeletedAnimation = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                withAnimation(.easeOut(duration: 0.5)) {
                    showDeletedAnimation = false
                    isDeleting = false
                }
            }
        }
    }
}

// MARK: - PhotoPreviewGrid

/// Small grid of photo thumbnails (up to 3 columns wide).
private struct PhotoPreviewGrid: View {
    let ids: [String]
    var body: some View {
        let cols = Array(repeating: GridItem(.flexible(), spacing: 8), count: min(3, ids.count))
        LazyVGrid(columns: cols, spacing: 8) {
            ForEach(Array(ids.enumerated()), id: \.element) { _, id in
                PhotoThumbnailView(localIdentifier: id)
                    .frame(width: 60, height: 60)
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.white.opacity(0.1), lineWidth: 0.5)
                    )
            }
        }
        .frame(maxWidth: 200)
    }
}

// MARK: - ChatInputField

/// Text input + media + send controls.
private struct ChatInputField: View {
    @Binding var text: String
    @FocusState var isFocused: Bool
    @Binding var showingPhotoOptions: Bool
    var onSend: () -> Void
    
    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            addButton
            textField
            sendButton
        }
        .padding(.horizontal, 8)
    }
    
    private var addButton: some View {
        Button { showingPhotoOptions = true } label: {
            Circle()
                .fill(Color.white.opacity(0.1))
                .frame(width: 44, height: 44)
                .overlay(
                    Circle().stroke(Color.white.opacity(0.2), lineWidth: 1)
                )
                .overlay(
                    Image(systemName: "plus")
                        .foregroundColor(.white)
                        .font(.system(size: 18, weight: .medium))
                )
        }
        .padding(.bottom, 5)
        .accessibilityIdentifier("AddMediaButton")
    }
    
    private var textField: some View {
        ZStack(alignment: .leading) {
            if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text("Type a message")
                    .foregroundColor(Color(.systemGray2))
                    .padding(.horizontal, 22)
                    .padding(.vertical, 15)
            }
            TextField("", text: $text, axis: .vertical)
                .padding(.horizontal, 22)
                .padding(.vertical, 15)
                .foregroundColor(.white)
                .focused($isFocused)
                .lineLimit(1...5)
                .submitLabel(.send)
                .onSubmit { attemptSend() }
                .accessibilityIdentifier("ChatTextField")
        }
        .frame(minHeight: 54)
        .background(Color(.systemGray6).opacity(0.18))
        .cornerRadius(27)
    }
    
    private var sendButton: some View {
        Button(action: attemptSend) {
            Circle()
                .fill(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color(.systemGray4) : Color.white)
                .frame(width: 44, height: 44)
                .overlay(
                    Image(systemName: "arrow.up")
                        .foregroundColor(.black)
                        .font(.system(size: 22, weight: .bold))
                )
        }
        .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        .padding(.bottom, 5)
        .accessibilityIdentifier("SendButton")
    }
    
    private func attemptSend() {
        if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            onSend()
        }
    }
}

// MARK: - ImagePicker

/// Minimal UIImagePicker bridge (camera / library).
private struct ImagePicker: UIViewControllerRepresentable {
    enum SourceType { case camera, photoLibrary }
    let sourceType: SourceType
    let onImageSelected: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = sourceType == .camera ? .camera : .photoLibrary
        picker.allowsEditing = false
        return picker
    }
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let img = info[.originalImage] as? UIImage { parent.onImageSelected(img) }
            parent.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

// MARK: - ToolShortcuts & Styles

/// Horizontal tool suggestion list.
private struct ToolShortcuts: View {
    let onToolTap: (String) -> Void
    private let tools: [(String, String)] = [
        ("📸", "Count my photos"),
        ("📅", "Photos by year"),
        ("🏖️", "Find beach photos"),
        ("🎄", "Find holiday photos"),
        ("📱", "Show screenshots"),
        ("🌅", "Find sunrise photos")
    ]
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(tools, id: \.1) { tool in
                    Button {
                        onToolTap(tool.1)
                    } label: {
                        HStack(spacing: 8) {
                            Text(tool.0).font(.system(size: 16))
                            Text(tool.1)
                                .font(.system(size: 14, weight: .medium))
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(Color.white.opacity(0.1))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20)
                                        .stroke(Color.white.opacity(0.2), lineWidth: 1)
                                )
                        )
                        .foregroundColor(.white)
                    }
                    .buttonStyle(ToolPillButtonStyle())
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.bottom, 8)
    }
}

private struct ToolPillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .opacity(configuration.isPressed ? 0.8 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

private struct ToolActionButtonStyle: ButtonStyle {
    enum Style { case primary, secondary, destructive }
    let style: Style
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.caption.weight(.medium))
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(background)
            .foregroundColor(foreground)
            .cornerRadius(20)
            .opacity(configuration.isPressed ? 0.7 : 1.0)
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
    private var background: Color {
        switch style {
        case .primary: return .white
        case .secondary: return Color.white.opacity(0.15)
        case .destructive: return Color.red.opacity(0.8)
        }
    }
    private var foreground: Color {
        switch style {
        case .primary: return .black
        case .secondary: return .white
        case .destructive: return .white
        }
    }
}

// MARK: - Styling Helpers

private extension View {
    /// Standard chat bubble styling based on speaker role.
    func chatBubbleStyle(isUser: Bool) -> some View {
        self
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .background(isUser ? Color.white : Color(.systemGray6).opacity(0.15))
            .foregroundColor(isUser ? .black : .white)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}
