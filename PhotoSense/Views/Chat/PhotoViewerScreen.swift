//
//  PhotoViewerScreen.swift
//  PhotoSense
//
//  Created by GitHub Copilot
//

import SwiftUI

struct PhotoViewerScreen: View {
    let photoIds: [String]
    @Environment(\.dismiss) private var dismiss
    
    let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()
                
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(photoIds, id: \.self) { photoId in
                            PhotoDetailView(localIdentifier: photoId)
                                .frame(width: 120, height: 120)
                                .cornerRadius(12)
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Photos")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(.white)
                }
            }
        }
    }
}

