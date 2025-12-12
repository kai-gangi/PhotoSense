import SwiftUI

/// Onboarding screen for first-time users.
struct OnboardingScreen: View {
    let onComplete: () -> Void

    @State private var currentPage = 0
    @State private var animateGradient = false
    @State private var particleOffset: CGFloat = 0
    @State private var showContent = false

    private let pages: [OnboardingPage] = [
        OnboardingPage(
            icon: "sparkles.rectangle.stack",
            title: "AI-Powered\nPhoto Magic",
            subtitle: "Smart organization powered by cutting-edge machine learning",
            gradient: [.cyan, .blue]
        ),
        OnboardingPage(
            icon: "brain.head.profile",
            title: "Understands\nYour Photos",
            subtitle: "Find photos by describing them in natural language",
            gradient: [.purple, .pink]
        ),
        OnboardingPage(
            icon: "heart.circle",
            title: "100% Free\nNo Ads. Ever.",
            subtitle: "Your photos stay on your device. No subscriptions, no catches.",
            gradient: [.orange, .red]
        )
    ]

    var body: some View {
        ZStack {
            animatedBackground
            floatingParticles

            VStack(spacing: 0) {
                Spacer()

                TabView(selection: $currentPage) {
                    ForEach(0..<pages.count, id: \.self) { index in
                        pageView(pages[index])
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(height: 400)

                pageIndicator
                    .padding(.top, 20)

                Spacer()

                actionButton
                    .padding(.horizontal, 32)
                    .padding(.bottom, 60)
            }
        }
        .opacity(showContent ? 1 : 0)
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                showContent = true
            }
            withAnimation(.linear(duration: 8).repeatForever(autoreverses: true)) {
                animateGradient = true
            }
            withAnimation(.linear(duration: 20).repeatForever(autoreverses: false)) {
                particleOffset = 1000
            }
        }
    }
    
    // MARK: - Animated Background
    
    private var animatedBackground: some View {
        ZStack {
            // Base gradient
            LinearGradient(
                colors: [Color.black, Color(white: 0.05)],
                startPoint: .top,
                endPoint: .bottom
            )
            
            // Moving color orbs
            Circle()
                .fill(
                    RadialGradient(
                        colors: [.cyan.opacity(0.3), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 200
                    )
                )
                .frame(width: 400, height: 400)
                .blur(radius: 60)
                .offset(
                    x: animateGradient ? 100 : -100,
                    y: animateGradient ? -150 : 150
                )
            
            Circle()
                .fill(
                    RadialGradient(
                        colors: [.purple.opacity(0.25), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 180
                    )
                )
                .frame(width: 350, height: 350)
                .blur(radius: 50)
                .offset(
                    x: animateGradient ? -80 : 120,
                    y: animateGradient ? 200 : -100
                )
            
            Circle()
                .fill(
                    RadialGradient(
                        colors: [.orange.opacity(0.15), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 150
                    )
                )
                .frame(width: 300, height: 300)
                .blur(radius: 40)
                .offset(
                    x: animateGradient ? 50 : -50,
                    y: animateGradient ? 100 : -200
                )
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 8).repeatForever(autoreverses: true), value: animateGradient)
    }
    
    // MARK: - Floating Particles
    
    private var floatingParticles: some View {
        GeometryReader { geo in
            ForEach(0..<20, id: \.self) { i in
                Circle()
                    .fill(
                        [Color.cyan, .purple, .white.opacity(0.5)][i % 3]
                    )
                    .frame(width: CGFloat.random(in: 2...6))
                    .blur(radius: CGFloat.random(in: 0...2))
                    .offset(
                        x: CGFloat(i * 50).truncatingRemainder(dividingBy: geo.size.width),
                        y: (CGFloat(i * 80) + particleOffset).truncatingRemainder(dividingBy: geo.size.height + 200) - 100
                    )
                    .opacity(0.4)
            }
        }
        .ignoresSafeArea()
    }
    
    // MARK: - Page View
    
    private func pageView(_ page: OnboardingPage) -> some View {
        VStack(spacing: 32) {
            // Icon with glow
            ZStack {
                // Glow
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [page.gradient[0].opacity(0.4), .clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: 80
                        )
                    )
                    .frame(width: 160, height: 160)
                    .blur(radius: 20)
                
                // Icon background
                Circle()
                    .fill(
                        LinearGradient(
                            colors: page.gradient,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 100, height: 100)
                    .shadow(color: page.gradient[0].opacity(0.5), radius: 20)
                
                Image(systemName: page.icon)
                    .font(.system(size: 44, weight: .medium))
                    .foregroundColor(.white)
            }
            
            VStack(spacing: 16) {
                Text(page.title)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.white, .white.opacity(0.9)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                
                Text(page.subtitle)
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.white.opacity(0.7))
                    .padding(.horizontal, 40)
            }
        }
    }
    
    // MARK: - Page Indicator
    
    private var pageIndicator: some View {
        HStack(spacing: 10) {
            ForEach(0..<pages.count, id: \.self) { index in
                Capsule()
                    .fill(
                        index == currentPage
                        ? LinearGradient(colors: [.cyan, .purple], startPoint: .leading, endPoint: .trailing)
                        : LinearGradient(colors: [.white.opacity(0.3), .white.opacity(0.2)], startPoint: .leading, endPoint: .trailing)
                    )
                    .frame(width: index == currentPage ? 24 : 8, height: 8)
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: currentPage)
            }
        }
    }
    
    // MARK: - Action Button
    
    private var actionButton: some View {
        Button {
            HapticManager.mediumTap()
            if currentPage < pages.count - 1 {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                    currentPage += 1
                }
            } else {
                withAnimation(.easeOut(duration: 0.3)) {
                    onComplete()
                }
            }
        } label: {
            HStack(spacing: 8) {
                Text(currentPage < pages.count - 1 ? "Continue" : "Get Started")
                    .font(.headline)
                
                Image(systemName: currentPage < pages.count - 1 ? "arrow.right" : "sparkles")
                    .font(.system(size: 14, weight: .bold))
            }
            .foregroundColor(.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [.cyan, .white],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .shadow(color: .cyan.opacity(0.4), radius: 15, y: 5)
            )
        }
        .scaleEffect(currentPage == pages.count - 1 ? 1.02 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: currentPage)
    }
}

// MARK: - Onboarding Page Model

private struct OnboardingPage {
    let icon: String
    let title: String
    let subtitle: String
    let gradient: [Color]
}

#Preview {
    OnboardingScreen {
        print("Onboarding complete!")
    }
}
