//
//  ChatScreen.swift
//  PhotoSense
//
//  Created by Kai Gangi on 9/13/25.
//

import SwiftUI

struct ChatScreen: View {
    @StateObject private var viewModel = ChatViewModel()
    @State private var inputText = ""
    @FocusState private var isInputFocused: Bool
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack {
                ScrollView {
                    ForEach(viewModel.messages) { msg in
                        HStack {
                            if msg.role == "user" {
                                Spacer()
                                Text(msg.content)
                                    .padding(14)
                                    .background(Color(.systemGray6).opacity(0.18))
                                    .foregroundColor(.white)
                                    .cornerRadius(20)
                                    .padding(.horizontal)
                            } else {
                                VStack(alignment: .center) {
                                    if !msg.content.isEmpty {
                                        Text(msg.content)
                                            .padding(14)
                                            .background(Color(.systemGray6).opacity(0.12))
                                            .foregroundColor(.white)
                                            .cornerRadius(20)
                                            .padding(.horizontal)
                                    }
                                    if let imageIds = msg.imageIdentifiers, !imageIds.isEmpty {
                                        let displayIds = Array(imageIds.prefix(3))
                                        HStack {
                                            Spacer()
                                            VStack(spacing: 200) {
                                                ZStack {
                                                    ForEach(Array(displayIds.enumerated()), id: \ .element) { idx, imageId in
                                                        PhotoThumbnailView(localIdentifier: imageId)
                                                            .frame(width: 19, height: 19)
                                                            .offset(x: CGFloat(idx) * 7)
                                                    }
                                                }
                                                .frame(width: 19 + CGFloat((displayIds.count-1) * 7), height: 19)
                                                // Padding below photos for text
                                                Text("lorem ipsum")
                                                    .foregroundColor(.white)
                                                    .font(.caption)
                                                    .padding(.top, 10)
                                            }
                                            .padding(16)
                                            .background(
                                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                    .stroke(Color.white, lineWidth: 1.5)
                                            )
                                            Spacer()
                                        }
                                        .padding(.vertical, 8)
                                    }
                                }
                                Spacer()
                            }
                        }
                    }
                }
                HStack {
                    ZStack {
                        Color(.systemGray6).opacity(0.18)
                            .frame(height: 54)
                            .cornerRadius(27)
                        ZStack(alignment: .leading) {
                            if inputText.isEmpty {
                                Text("Type a message")
                                    .foregroundColor(Color(.systemGray2))
                                    .padding(.horizontal, 22)
                            }
                            TextField("", text: $inputText)
                                .padding(.horizontal, 22)
                                .foregroundColor(.white)
                                .frame(height: 54)
                                .background(Color.clear)
                                .cornerRadius(27)
                                .focused($isInputFocused)
                                .onAppear {
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                        self.isInputFocused = true
                                    }
                                }
                        }
                    }
                    .frame(height: 54)
                    .padding(.leading, 8)
                    Button(action: {
                        let textToSend = inputText
                        inputText = ""
                        Task {
                            await viewModel.sendMessage(textToSend)
                        }
                    }) {
                        ZStack {
                            Circle()
                                .fill(inputText.isEmpty ? Color(.systemGray4) : Color.white)
                                .frame(width: 44, height: 44)
                            Image(systemName: "arrow.up")
                                .foregroundColor(Color.black)
                                .font(.system(size: 22, weight: .bold))
                        }
                    }
                    .disabled(inputText.isEmpty)
                    .padding(.trailing, 8)
                }
                .padding(.vertical, 12)
            }
            .onAppear {
                viewModel.importPhotosToCoreData()
            }
        }
    }
}
