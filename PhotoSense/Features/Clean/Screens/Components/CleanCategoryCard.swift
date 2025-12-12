import SwiftUI

struct CleanCategoryCard: View {
    let category: CleanCategory
    let photoCount: Int
    let storageSize: String
    let isLoading: Bool
    let onTap: () -> Void
    
    @State private var isPressed = false
    @State private var hasAppeared = false
    @State private var glowPulse: Double = 0.3

    var body: some View {
        Button {
            onTap()
        } label: {
            VStack(spacing: 12) {
                // Icon with animated glow
                ZStack {
                    Circle()
                        .fill(category.color.opacity(glowPulse))
                        .frame(width: 50, height: 50)
                        .blur(radius: 12)
                    
                    Image(systemName: category.icon)
                        .font(.system(size: 26, weight: .medium))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [category.color, category.color.opacity(0.7)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                
                VStack(spacing: 4) {
                    Text(category.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    if isLoading {
                        HStack(spacing: 4) {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .scaleEffect(0.6)
                            Text("...")
                                .font(.caption2)
                                .foregroundColor(.white.opacity(0.5))
                        }
                    } else {
                        Text("\(photoCount)")
                            .font(.caption.weight(.bold).monospacedDigit())
                            .foregroundColor(.cyan)
                        + Text(" items")
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.5))
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.white.opacity(0.06))
                    
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    category.color.opacity(isPressed ? 0.5 : 0.2),
                                    Color.white.opacity(0.05)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                }
            )
            .scaleEffect(isPressed ? 0.95 : 1.0)
        }
        .buttonStyle(.plain)
        .opacity(hasAppeared ? 1 : 0)
        .offset(y: hasAppeared ? 0 : 15)
        .onAppear {
            let idx = CleanCategory.allCases.firstIndex(of: category) ?? 0
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(Double(idx) * 0.08)) {
                hasAppeared = true
            }
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                glowPulse = 0.5
            }
        }
        .pressEvents {
            withAnimation(.easeInOut(duration: 0.1)) { isPressed = true }
        } onRelease: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { isPressed = false }
        }
    }
}

// MARK: - Press Events Modifier

extension View {
    func pressEvents(onPress: @escaping () -> Void, onRelease: @escaping () -> Void) -> some View {
        self.simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in onPress() }
                .onEnded { _ in onRelease() }
        )
    }
}
