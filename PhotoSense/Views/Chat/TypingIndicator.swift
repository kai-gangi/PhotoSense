//
//  TypingIndicator.swift
//  PhotoSense
//
//  Created by GitHub Copilot
//

import SwiftUI

struct TypingIndicator: View {
    @State private var animatingDots = 0
    
    var body: some View {
        HStack {
            HStack(spacing: 8) {
                ForEach(0..<3) { index in
                    Circle()
                        .fill(Color.white.opacity(0.6))
                        .frame(width: 8, height: 8)
                        .scaleEffect(animatingDots == index ? 1.2 : 0.8)
                        .animation(.easeInOut(duration: 0.6).repeatForever().delay(Double(index) * 0.2), value: animatingDots)
                }
            }
            .padding(.vertical, 16)
            .padding(.horizontal, 20)
            .background(Color(.systemGray6).opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .padding(.horizontal, 16)
            
            Spacer(minLength: 60)
        }
        .onAppear {
            startAnimation()
        }
    }
    
    private func startAnimation() {
        Timer.scheduledTimer(withTimeInterval: 0.6, repeats: true) { _ in
            animatingDots = (animatingDots + 1) % 3
        }
    }
}
