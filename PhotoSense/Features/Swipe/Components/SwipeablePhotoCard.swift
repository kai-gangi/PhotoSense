import SwiftUI

struct SwipeablePhotoCard: View {
    let photoId: String
    let onSwipe: (SwipeDirection) -> Void
    @Binding var manualSwipeDirection: SwipeDirection?
    var width: CGFloat?
    var height: CGFloat?
    @Binding var isUserDragging: Bool

    @State private var offset: CGSize = .zero
    @State private var rotation: Double = 0
    @State private var cardScale: CGFloat = 1.0
    @State private var glowOpacity: Double = 0
    @State private var hasAppeared = false

    init(
        photoId: String,
        onSwipe: @escaping (SwipeDirection) -> Void,
        manualSwipeDirection: Binding<SwipeDirection?> = .constant(nil),
        width: CGFloat? = nil,
        height: CGFloat? = nil,
        isUserDragging: Binding<Bool> = .constant(false)
    ) {
        self.photoId = photoId
        self.onSwipe = onSwipe
        _manualSwipeDirection = manualSwipeDirection
        self.width = width
        self.height = height
        _isUserDragging = isUserDragging
    }

    var body: some View {
        ZStack {
            // Glow effect behind card
            RoundedRectangle(cornerRadius: 24)
                .fill(swipeGlowColor)
                .blur(radius: 30)
                .opacity(glowOpacity)
                .scaleEffect(1.1)
            
            // Main card
            PhotoDetailView(localIdentifier: photoId)
                .scaledToFill()
                .frame(width: width, height: height)
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(
                            LinearGradient(
                                colors: [.white.opacity(0.3), .white.opacity(0.1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
                .shadow(color: .black.opacity(0.4), radius: 20, x: 0, y: 10)
                .offset(offset)
                .rotationEffect(.degrees(rotation))
                .rotation3DEffect(
                    .degrees(Double(offset.width) / 20),
                    axis: (x: 0, y: 1, z: 0)
                )
                .scaleEffect(cardScale)
                .gesture(dragGesture)

            // Swipe indicator overlay
            if abs(offset.width) > 50 {
                swipeIndicator
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .frame(width: width, height: height)
        .opacity(hasAppeared ? 1 : 0)
        .scaleEffect(hasAppeared ? 1 : 0.8)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                hasAppeared = true
            }
        }
        .onChange(of: manualSwipeDirection) { oldValue, newValue in
            if let direction = newValue { triggerSwipe(direction) }
        }
    }
    
    private var swipeGlowColor: Color {
        if offset.width > 50 {
            return .green
        } else if offset.width < -50 {
            return .red
        }
        return .clear
    }

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                if !isUserDragging {
                    isUserDragging = true
                    HapticManager.lightTap()
                }
                offset = value.translation
                rotation = Double(offset.width / 20)
                
                // Dynamic glow based on swipe distance
                let progress = min(abs(offset.width) / 150, 1.0)
                withAnimation(.easeOut(duration: 0.1)) {
                    glowOpacity = progress * 0.6
                    cardScale = 1.0 - (progress * 0.02)
                }
                
                // Haptic feedback at threshold
                if abs(offset.width) > 100 && abs(offset.width) < 105 {
                    HapticManager.selection()
                }
            }
            .onEnded { value in
                let threshold: CGFloat = 100
                if abs(value.translation.width) > threshold {
                    triggerSwipe(value.translation.width > 0 ? .right : .left)
                } else {
                    // Bounce back
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                        offset = .zero
                        rotation = 0
                        glowOpacity = 0
                        cardScale = 1.0
                    }
                    HapticManager.softTap()
                }
                isUserDragging = false
            }
    }

    private func triggerSwipe(_ direction: SwipeDirection) {
        // Strong haptic on swipe
        if direction == .right {
            HapticManager.success()
        } else {
            HapticManager.warning()
        }
        
        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
            offset.width = direction == .right ? 600 : -600
            rotation = direction == .right ? 20 : -20
            glowOpacity = 0.8
            cardScale = 0.9
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            onSwipe(direction)
            
            // Reset for next card
            offset = .zero
            rotation = 0
            glowOpacity = 0
            cardScale = 1.0
            hasAppeared = false
            manualSwipeDirection = nil
            isUserDragging = false
            
            // Animate in new card
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                hasAppeared = true
            }
        }
    }

    private var swipeIndicator: some View {
        ZStack {
            // Background blur
            Capsule()
                .fill(.ultraThinMaterial)
                .frame(width: 120, height: 44)
            
            // Content
            HStack(spacing: 8) {
                Image(systemName: offset.width > 0 ? "hand.thumbsup.fill" : "trash.fill")
                    .font(.system(size: 18, weight: .bold))
                
                Text(offset.width > 0 ? "Keep" : "Delete")
                    .font(.system(size: 16, weight: .bold))
            }
            .foregroundColor(offset.width > 0 ? .green : .red)
        }
        .shadow(color: .black.opacity(0.3), radius: 10)
    }
}

