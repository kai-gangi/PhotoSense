//
//  PhotosDeletedAnimation.swift
//  PhotoSense
//
//  Created by GitHub Copilot
//

import SwiftUI

struct PhotosDeletedAnimation: View {
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0
    @State private var checkmarkScale: CGFloat = 0
    
    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.red.opacity(0.2))
                    .frame(width: 80, height: 80)
                    .scaleEffect(scale)
                    .opacity(opacity)
                
                Image(systemName: "checkmark")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundColor(.green)
                    .scaleEffect(checkmarkScale)
            }
            
            Text("Photos Deleted")
                .font(.caption)
                .foregroundColor(.white)
                .opacity(opacity)
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
                scale = 1.0
                opacity = 1.0
            }
            
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8).delay(0.2)) {
                checkmarkScale = 1.0
            }
        }
    }
}
