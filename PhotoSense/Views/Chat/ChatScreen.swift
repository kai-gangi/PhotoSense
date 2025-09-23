//
//  ChatScreen.swift
//  PhotoSense
//
//  Created by Kai Gangi on 9/13/25.
//

import SwiftUI

// MARK: - ChatScreen

struct ChatScreen: View {
    @StateObject private var viewModel = ChatViewModel()
    @State private var inputText = ""
    @FocusState private var isInputFocused: Bool
    @State private var showingPhotoViewer = false
    @State private var selectedPhotoIds: [String] = []
    @State private var showingPhotoOptions = false
    @State private var showingImagePicker = false
    @State private var showingCamera = false
    @State private var showingAlbumCreation = false
    @State private var albumCreationPhotoIds: [String] = []
    @State private var albumName = ""
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack {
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
                                        Task {
                                            await viewModel.deletePhotos(ids)
                                        }
                                    },
                                    onCreateAlbum: { ids in
                                        albumCreationPhotoIds = ids
                                        showingAlbumCreation = true
                                    }
                                )
                                .id(msg.id)
                            }
                        }
                    }
                    .onChange(of: viewModel.messages.count) { _ in
                        // Auto-scroll to bottom when new message is added
                        if let lastMessage = viewModel.messages.last {
                            withAnimation(.easeOut(duration: 0.5)) {
                                proxy.scrollTo(lastMessage.id, anchor: .bottom)
                            }
                        }
                    }
                    .onChange(of: viewModel.streamingMessageIndex) { _ in
                        // Auto-scroll during streaming
                        if let lastMessage = viewModel.messages.last {
                            withAnimation(.easeOut(duration: 0.3)) {
                                proxy.scrollTo(lastMessage.id, anchor: .bottom)
                            }
                        }
                    }
                    .onAppear {
                        // Scroll to bottom on first load
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            if let lastMessage = viewModel.messages.last {
                                proxy.scrollTo(lastMessage.id, anchor: .bottom)
                            }
                        }
                    }
                }
                
                // Tool shortcuts
                ToolShortcuts(onToolTap: { toolText in
                    inputText = toolText
                })
                .padding(.horizontal, 16)
                
                ChatInputField(
                    text: $inputText,
                    isFocused: _isInputFocused,
                    showingPhotoOptions: $showingPhotoOptions,
                    onSend: {
                        let textToSend = inputText
                        inputText = ""
                        Task {
                            await viewModel.sendMessage(textToSend)
                        }
                    }
                )
                .padding(.vertical, 12)
            }
            .onAppear {
                viewModel.importPhotosToCoreData()
            }
            .sheet(isPresented: $showingPhotoViewer) {
                PhotoViewerScreen(photoIds: selectedPhotoIds)
            }
            .sheet(isPresented: $showingImagePicker) {
                ImagePicker(sourceType: .photoLibrary) { image in
                    // TODO: Handle selected image
                    inputText += " [Photo attached]"
                }
            }
            .sheet(isPresented: $showingCamera) {
                ImagePicker(sourceType: .camera) { image in
                    // TODO: Handle captured image
                    inputText += " [Photo captured]"
                }
            }
            .confirmationDialog("Add Photo", isPresented: $showingPhotoOptions, titleVisibility: .visible) {
                Button("Photo Library") {
                    showingImagePicker = true
                }
                Button("Camera") {
                    showingCamera = true
                }
                Button("Cancel", role: .cancel) { }
            }
            .alert("Create Album", isPresented: $showingAlbumCreation) {
                TextField("Album Name", text: $albumName)
                    .textInputAutocapitalization(.words)
                Button("Create") {
                    Task {
                        await viewModel.createAlbum(name: albumName, photoIds: albumCreationPhotoIds)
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
}

// MARK: - MessageBubble

struct MessageBubble: View {
    let message: ChatMessage
    let onViewPhotos: ([String]) -> Void
    let onDeletePhotos: ([String]) -> Void
    let onCreateAlbum: ([String]) -> Void
    
    var body: some View {
        HStack {
            if message.role == "user" {
                Spacer(minLength: 60)
                Text(message.content)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 16)
                    .background(Color.white)
                    .foregroundColor(.black)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .padding(.horizontal, 16)
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    if !message.content.isEmpty {
                        HStack {
                            Text(message.content)
                                .padding(.vertical, 12)
                                .padding(.horizontal, 16)
                                .background(Color(.systemGray6).opacity(0.15))
                                .foregroundColor(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                                .padding(.horizontal, 16)
                            Spacer(minLength: 60)
                        }
                    }
                    
                    if let imageIds = message.imageIdentifiers, !imageIds.isEmpty {
                        PhotoToolResultCard(
                            imageIds: Array(imageIds.prefix(6)),
                            totalCount: imageIds.count,
                            onViewPhotos: onViewPhotos,
                            onDeletePhotos: onDeletePhotos,
                            onCreateAlbum: onCreateAlbum
                        )
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }
}

// MARK: - PhotoToolResultCard

struct PhotoToolResultCard: View {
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
                // Header with count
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
                
                if !showDeletedAnimation {
                    // Photo preview grid (2x3 or stack depending on count)
                    PhotoPreviewGrid(ids: imageIds)
                        .scaleEffect(isDeleting ? 0.95 : 1.0)
                        .opacity(isDeleting ? 0.6 : 1.0)
                        .animation(.easeInOut(duration: 0.3), value: isDeleting)
                } else {
                    PhotosDeletedAnimation()
                }
                
                // Action buttons
                HStack(spacing: 12) {
                    Button("View All") { 
                        onViewPhotos(imageIds) 
                    }
                    .buttonStyle(ToolActionButtonStyle(style: .primary))
                    .disabled(isDeleting)
                    
                    Button("Delete All") { 
                        handleDeleteAll()
                    }
                    .buttonStyle(ToolActionButtonStyle(style: .destructive))
                    .disabled(isDeleting)
                    
                    Button("Create Album") {
                        onCreateAlbum(imageIds)
                    }
                    .buttonStyle(ToolActionButtonStyle(style: .secondary))
                    .disabled(isDeleting)
                }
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
    }
    
    private func handleDeleteAll() {
        withAnimation(.easeInOut(duration: 0.3)) {
            isDeleting = true
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            onDeletePhotos(imageIds)
            
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                showDeletedAnimation = true
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                withAnimation(.easeOut(duration: 0.5)) {
                    showDeletedAnimation = false
                }
            }
        }
    }
}

// MARK: - PhotoPreviewGrid

struct PhotoPreviewGrid: View {
    let ids: [String]
    
    var body: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: min(3, ids.count))
        
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(Array(ids.enumerated()), id: \.element) { idx, imageId in
                PhotoThumbnailView(localIdentifier: imageId)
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

struct ChatInputField: View {
    @Binding var text: String
    @FocusState var isFocused: Bool
    @Binding var showingPhotoOptions: Bool
    var onSend: () -> Void
    
    @State private var textHeight: CGFloat = 54
    
    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            // Plus button
            Button(action: {
                showingPhotoOptions = true
            }) {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.1))
                        .frame(width: 44, height: 44)
                        .overlay(
                            Circle()
                                .stroke(Color.white.opacity(0.2), lineWidth: 1)
                        )
                    Image(systemName: "plus")
                        .foregroundColor(.white)
                        .font(.system(size: 18, weight: .medium))
                }
            }
            .padding(.bottom, 5)
            
            // Text input
            ZStack(alignment: .leading) {
                if text.isEmpty {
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
                    .onSubmit {
                        if !text.isEmpty {
                            onSend()
                        }
                    }
            }
            .frame(minHeight: 54)
            .background(Color(.systemGray6).opacity(0.18))
            .cornerRadius(27)
            
            Button(action: onSend) {
                ZStack {
                    Circle()
                        .fill(text.isEmpty ? Color(.systemGray4) : Color.white)
                        .frame(width: 44, height: 44)
                    Image(systemName: "arrow.up")
                        .foregroundColor(Color.black)
                        .font(.system(size: 22, weight: .bold))
                }
            }
            .disabled(text.isEmpty)
            .padding(.bottom, 5)
        }
        .padding(.horizontal, 8)
    }
}

// MARK: - ImagePicker

struct ImagePicker: UIViewControllerRepresentable {
    enum SourceType {
        case camera
        case photoLibrary
    }
    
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
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        
        init(_ parent: ImagePicker) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.onImageSelected(image)
            }
            parent.dismiss()
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

// MARK: - ToolActionButtonStyle

struct ToolActionButtonStyle: ButtonStyle {
    enum Style {
        case primary, secondary, destructive
    }
    
    let style: Style
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.caption.weight(.medium))
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(backgroundColor)
            .foregroundColor(foregroundColor)
            .cornerRadius(20)
            .opacity(configuration.isPressed ? 0.7 : 1.0)
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
    
    private var backgroundColor: Color {
        switch style {
        case .primary: return Color.white
        case .secondary: return Color.white.opacity(0.15)
        case .destructive: return Color.red.opacity(0.8)
        }
    }
    
    private var foregroundColor: Color {
        switch style {
        case .primary: return Color.black
        case .secondary: return Color.white
        case .destructive: return Color.white
        }
    }
}

// MARK: - ToolShortcuts

struct ToolShortcuts: View {
    let onToolTap: (String) -> Void
    
    private let tools = [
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
                ForEach(Array(tools.enumerated()), id: \.offset) { _, tool in
                    Button(action: {
                        onToolTap(tool.1)
                    }) {
                        HStack(spacing: 8) {
                            Text(tool.0)
                                .font(.system(size: 16))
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
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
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

// MARK: - ToolPillButtonStyle

struct ToolPillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .opacity(configuration.isPressed ? 0.8 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}
