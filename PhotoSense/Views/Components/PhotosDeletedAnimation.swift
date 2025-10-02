//
//  PhotosDeletedAnimation.swift
//  PhotoSense
//
//  Purpose:
//  Lightweight success feedback after bulk photo deletion.
//
//  Responsibilities:
//  - Play a quick expanding circle + checkmark animation
//  - Optionally show a caption label
//  - Expose simple configuration for size, colors, timings, label text
//
//  Configuration (init):
//  - size: Base diameter of the background circle (default 80)
//  - circleColor: Fill color of the expanding circle
//  - checkmarkColor: Color of the checkmark glyph
//  - label: Optional caption text (nil hides text)
//  - animateOnAppear: Whether to auto-run animation once on appear
//  - springResponse / springDamping: Tuning for primary expansion
//  - checkDelay: Delay before checkmark pops in
//
//  Accessibility:
//  - Combined element with label (defaults to label text or a fallback)
//  - Adds identifiable accessibility identifiers for UI tests
//
//  Notes:
//  - Idempotent animation: re-appearing view won’t reanimate unless a new instance
//    is created or animateOnAppear is toggled.
//
import SwiftUI

struct PhotosDeletedAnimation: View {
    // MARK: - Configuration
    private let size: CGFloat
    private let circleColor: Color
    private let checkmarkColor: Color
    private let label: String?
    private let animateOnAppear: Bool
    private let springResponse: Double
    private let springDamping: Double
    private let checkDelay: Double
    
    // MARK: - Animation State
    @State private var circleScale: CGFloat = 0.5
    @State private var circleOpacity: Double = 0
    @State private var checkScale: CGFloat = 0
    @State private var hasAnimated = false
    
    // MARK: - Init
    init(
        size: CGFloat = 80,
        circleColor: Color = Color.red.opacity(0.2),
        checkmarkColor: Color = .green,
        label: String? = "Photos Deleted",
        animateOnAppear: Bool = true,
        springResponse: Double = 0.5,
        springDamping: Double = 0.6,
        checkDelay: Double = 0.2
    ) {
        self.size = size
        self.circleColor = circleColor
        self.checkmarkColor = checkmarkColor
        self.label = label
        self.animateOnAppear = animateOnAppear
        self.springResponse = springResponse
        self.springDamping = springDamping
        self.checkDelay = checkDelay
    }
    
    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(circleColor)
                    .frame(width: size, height: size)
                    .scaleEffect(circleScale)
                    .opacity(circleOpacity)
                    .accessibilityIdentifier("DeletedAnimationCircle")
                
                Image(systemName: "checkmark")
                    .font(.system(size: size * 0.38, weight: .bold))
                    .foregroundColor(checkmarkColor)
                    .scaleEffect(checkScale)
                    .accessibilityIdentifier("DeletedAnimationCheckmark")
            }
            
            if let label {
                Text(label)
                    .font(.caption)
                    .foregroundColor(.white)
                    .opacity(circleOpacity)
                    .accessibilityIdentifier("DeletedAnimationLabel")
            }
        }
        .onAppear {
            guard animateOnAppear, !hasAnimated else { return }
            hasAnimated = true
            runAnimation()
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(label ?? "Deletion complete")
    }
    
    // MARK: - Animation
    private func runAnimation() {
        withAnimation(.spring(response: springResponse, dampingFraction: springDamping)) {
            circleScale = 1.0
            circleOpacity = 1.0
        }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8).delay(checkDelay)) {
            checkScale = 1.0
        }
    }
}

// MARK: - Preview
#if DEBUG
struct PhotosDeletedAnimation_Previews: PreviewProvider {
    static var previews: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            PhotosDeletedAnimation()
        }
        .preferredColorScheme(.dark)
    }
}
#endif
