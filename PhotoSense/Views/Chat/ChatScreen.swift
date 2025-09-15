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
                            VStack(alignment: .leading) {
                                Text(msg.content)
                                    .padding()
                                    .background(Color.gray.opacity(0.2))
                                    .cornerRadius(12)
                                    .padding(.horizontal)
                                if let imageId = msg.imageIdentifier {
                                    PhotoThumbnailView(localIdentifier: imageId)
                                        .frame(width: 120, height: 120)
                                        .cornerRadius(8)
                                        .padding(.horizontal)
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
