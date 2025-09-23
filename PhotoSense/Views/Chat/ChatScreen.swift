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
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack {
                ScrollView {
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
                            }
                        )
                    }

                }
                
                ChatInputField(
                    text: $inputText,
                    isFocused: _isInputFocused,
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
        }
    }
}

// MARK: - MessageBubble

struct MessageBubble: View {
    let message: ChatMessage
    let onViewPhotos: ([String]) -> Void
    let onDeletePhotos: ([String]) -> Void
    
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
                VStack(alignment: .leading, spacing: 8) {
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
                        AssistantPhotoResponse(
                            imageIds: Array(imageIds.prefix(3)),
                            onViewPhotos: onViewPhotos,
                            onDeletePhotos: onDeletePhotos
                        )
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }
}

// MARK: - AssistantPhotoResponse

struct AssistantPhotoResponse: View {
    let imageIds: [String]
    let onViewPhotos: ([String]) -> Void
    let onDeletePhotos: ([String]) -> Void
    @State private var isDeleting = false
    @State private var showDeletedAnimation = false
    
    var body: some View {
        HStack {
            Spacer()
            VStack(spacing: 12) {
                if !showDeletedAnimation {
                    PhotoStackView(ids: imageIds)
                        .scaleEffect(isDeleting ? 0.8 : 1.0)
                        .opacity(isDeleting ? 0.5 : 1.0)
                        .animation(.easeInOut(duration: 0.3), value: isDeleting)
                } else {
                    PhotosDeletedAnimation()
                }
                
                HStack(spacing: 16) {
                    Button("View") { onViewPhotos(imageIds) }
                        .buttonStyle(PhotoActionButtonStyle(color: .white))
                        .disabled(isDeleting)
                    
                    Button("Delete All") { 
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
                        .buttonStyle(PhotoActionButtonStyle(color: .red))
                        .disabled(isDeleting)
                }
            }
            .padding(16)
            .background(Color.black)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.white, lineWidth: 1.5)
            )
            Spacer()
        }
    }
}

// MARK: - PhotoStackView

struct PhotoStackView: View {
    let ids: [String]
    
    var body: some View {
        ZStack {
            ForEach(Array(ids.enumerated().reversed()), id: \.element) { idx, imageId in
                PhotoThumbnailView(localIdentifier: imageId)
                    .frame(width: 80, height: 80)
                    .cornerRadius(12)
                    .shadow(radius: 2)
                    .offset(x: CGFloat(idx - 1) * 16,
                            y: CGFloat(idx - 1) * -8)
            }
        }
        .frame(width: 80 + CGFloat((ids.count - 1) * 16),
               height: 80 + CGFloat((ids.count - 1) * 8))
    }
}

// MARK: - ChatInputField

struct ChatInputField: View {
    @Binding var text: String
    @FocusState var isFocused: Bool
    var onSend: () -> Void
    
    var body: some View {
        HStack {
            ZStack(alignment: .leading) {
                if text.isEmpty {
                    Text("Type a message")
                        .foregroundColor(Color(.systemGray2))
                        .padding(.horizontal, 22)
                }
                TextField("", text: $text)
                    .padding(.horizontal, 22)
                    .foregroundColor(.white)
                    .frame(height: 54)
                    .focused($isFocused)
            }
            .frame(height: 54)
            .background(Color(.systemGray6).opacity(0.18))
            .cornerRadius(27)
            .padding(.leading, 8)
            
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
            .padding(.trailing, 8)
        }
    }
}

struct PhotoActionButtonStyle: ButtonStyle {
    let color: Color
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(color)
            .font(.caption)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.gray.opacity(0.3))
            .cornerRadius(8)
            .opacity(configuration.isPressed ? 0.6 : 1.0)
    }
}
