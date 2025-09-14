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
                            Text(msg.content)
                                .padding()
                                .background(Color.gray.opacity(0.2))
                                .cornerRadius(12)
                                .padding(.horizontal)
                            Spacer()
                        }
                    }
                }
            }
            
            HStack {
                TextField("Type a message", text: $inputText)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                Button("Send") {
                    Task {
                        await viewModel.sendMessage(inputText)
                        inputText = ""
                    }
                }
                .padding(.horizontal)
            }
            .padding()
        }
    }
}
