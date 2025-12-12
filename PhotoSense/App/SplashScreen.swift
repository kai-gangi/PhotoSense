import SwiftUI

/// Animated splash screen for app launch.
struct SplashScreen: View {
    @State private var ringScale: CGFloat = 0.3
    @State private var ringOpacity: Double = 0
    @State private var outerRingRotation: Double = 0
    @State private var innerRingRotation: Double = 0
    @State private var logoScale: CGFloat = 0.5
    @State private var logoOpacity: Double = 0
    @State private var titleOpacity: Double = 0
    @State private var titleOffset: CGFloat = 20
    @State private var particlesVisible = false
    @State private var glowIntensity: Double = 0
    @State private var particles: [Particle] = []

    var body: some View {
        ZStack {
            RadialGradient(
                colors: [Color(white: 0.08), Color.black],
                center: .center,
                startRadius: 50,
                endRadius: 400
            )
            .ignoresSafeArea()

            ForEach(particles) { particle in
                Circle()
                    .fill(particle.color)
                    .frame(width: particle.size, height: particle.size)
                    .blur(radius: particle.blur)
                    .offset(x: particle.x, y: particle.y)
                    .opacity(particlesVisible ? particle.opacity : 0)
            }

            // Outer rotating ring
            Circle()
                .stroke(
                    AngularGradient(
                        colors: [
                            .purple.opacity(0.8),
                            .blue.opacity(0.6),
                            .cyan.opacity(0.8),
                            .blue.opacity(0.6),
                            .purple.opacity(0.8)
                        ],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [8, 12])
                )
                .frame(width: 200, height: 200)
                .scaleEffect(ringScale)
                .opacity(ringOpacity)
                .rotationEffect(.degrees(outerRingRotation))
                .blur(radius: 1)
            
            // Inner rotating ring (counter-rotation)
            Circle()
                .stroke(
                    AngularGradient(
                        colors: [
                            .cyan.opacity(0.9),
                            .white.opacity(0.4),
                            .purple.opacity(0.9),
                            .white.opacity(0.4),
                            .cyan.opacity(0.9)
                        ],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [4, 8])
                )
                .frame(width: 150, height: 150)
                .scaleEffect(ringScale)
                .opacity(ringOpacity)
                .rotationEffect(.degrees(innerRingRotation))
            
            // Glow effect behind logo
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            .cyan.opacity(0.4 * glowIntensity),
                            .purple.opacity(0.2 * glowIntensity),
                            .clear
                        ],
                        center: .center,
                        startRadius: 20,
                        endRadius: 100
                    )
                )
                .frame(width: 200, height: 200)
                .blur(radius: 20)
            
            // Main logo icon
            ZStack {
                // Camera/lens icon with AI sparkle
                Image(systemName: "camera.aperture")
                    .font(.system(size: 60, weight: .thin))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.white, .cyan.opacity(0.9)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                
                // Sparkle overlay
                Image(systemName: "sparkle")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.cyan)
                    .offset(x: 25, y: -25)
                    .opacity(glowIntensity)
            }
            .scaleEffect(logoScale)
            .opacity(logoOpacity)
            
            // App title
            VStack(spacing: 8) {
                Text("PhotoSense")
                    .font(.system(size: 32, weight: .semibold, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.white, .white.opacity(0.8)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                
                Text("AI-Powered Photo Management")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white.opacity(0.5))
                    .tracking(1.5)
            }
            .offset(y: 140 + titleOffset)
            .opacity(titleOpacity)
        }
        .onAppear {
            generateParticles()
            startAnimations()
        }
    }
    
    private func generateParticles() {
        particles = (0..<30).map { _ in
            Particle(
                x: CGFloat.random(in: -200...200),
                y: CGFloat.random(in: -400...400),
                size: CGFloat.random(in: 2...6),
                opacity: Double.random(in: 0.1...0.5),
                blur: CGFloat.random(in: 0...2),
                color: [Color.cyan, Color.purple, Color.white.opacity(0.8)].randomElement()!
            )
        }
    }
    
    private func startAnimations() {
        // Particles fade in
        withAnimation(.easeOut(duration: 0.8)) {
            particlesVisible = true
        }
        
        // Rings expand and fade in
        withAnimation(.spring(response: 0.8, dampingFraction: 0.7)) {
            ringScale = 1.0
            ringOpacity = 0.8
        }
        
        // Continuous ring rotation
        withAnimation(.linear(duration: 20).repeatForever(autoreverses: false)) {
            outerRingRotation = 360
        }
        withAnimation(.linear(duration: 15).repeatForever(autoreverses: false)) {
            innerRingRotation = -360
        }
        
        // Logo appears with spring
        withAnimation(.spring(response: 0.6, dampingFraction: 0.6).delay(0.2)) {
            logoScale = 1.0
            logoOpacity = 1.0
        }
        
        // Glow pulse
        withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true).delay(0.3)) {
            glowIntensity = 1.0
        }
        
        // Title slides up and fades in
        withAnimation(.spring(response: 0.7, dampingFraction: 0.8).delay(0.5)) {
            titleOpacity = 1.0
            titleOffset = 0
        }
    }
}

// MARK: - Particle Model

private struct Particle: Identifiable {
    let id = UUID()
    let x: CGFloat
    let y: CGFloat
    let size: CGFloat
    let opacity: Double
    let blur: CGFloat
    let color: Color
}

#Preview {
    SplashScreen()
}
