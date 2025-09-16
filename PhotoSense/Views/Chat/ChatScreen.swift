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
    
    var body: some View {
        VStack {
            // Import photos at launch, after viewModel is installed

            ScrollView {
                ForEach(viewModel.messages) { msg in
                    HStack {
                        if msg.role == "user" {
                            Spacer()
                            Text(msg.content)
                                .padding()
                                .background(Color.blue.opacity(0.2))
                                .cornerRadius(12)
                                .padding(.horizontal)
                        } else {
                            VStack(alignment: .center) {
                                if !msg.content.isEmpty {
                                    Text(msg.content)
                                        .padding()
                                        .background(Color.gray.opacity(0.2))
                                        .cornerRadius(12)
                                        .padding(.horizontal)
                                }
                                if let imageIds = msg.imageIdentifiers {
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 16) {
                                            ForEach(imageIds, id: \ .self) { imageId in
                                                PhotoThumbnailView(localIdentifier: imageId)
                                                    .frame(width: 140, height: 140)
                                            }
                                        }
                                        .padding(.vertical, 8)
                                    }
                                }
                            }
                            Spacer()
                        }
                    }
                }
            }
            
            HStack {
                TextField("Type a message", text: $inputText)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                Button("Send") {
                    let textToSend = inputText
                    inputText = "" // Clear immediately
                    Task {
                        await viewModel.sendMessage(textToSend)
                    }
                }
                .padding(.horizontal)
            }
            .padding()
        }
                    .onAppear {
                viewModel.importPhotosToCoreData()
            }
    }
}
