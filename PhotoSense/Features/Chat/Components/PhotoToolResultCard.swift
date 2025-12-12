import SwiftUI

struct PhotoToolResultCard: View {
    let photoIds: [String]
    let onViewPhotos: () -> Void
    
    @State private var isPressed = false
    @State private var hasAppeared = false
    @State private var thumbnailsAppeared = false
    
    private var previewIds: [String] {
        Array(photoIds.prefix(3))
    }
    
    private var extraCount: Int {
        max(0, photoIds.count - 3)
    }

    var body: some View {
        VStack(alignment: .center, spacing: 12) {
            // Thumbnail row - show up to 3 photos with staggered animation
            HStack(spacing: 6) {
                ForEach(Array(previewIds.enumerated()), id: \.element) { index, id in
                    PhotoThumbnailView(localIdentifier: id, size: 60)
                        .frame(width: 60, height: 60)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.white.opacity(0.2), lineWidth: 1)
                        )
                        .shadow(color: .black.opacity(0.3), radius: 4)
                        .scaleEffect(thumbnailsAppeared ? 1 : 0.5)
                        .opacity(thumbnailsAppeared ? 1 : 0)
                        .animation(
                            .spring(response: 0.4, dampingFraction: 0.7)
                                .delay(Double(index) * 0.1),
                            value: thumbnailsAppeared
                        )
                }
                
                // Show +N if more photos
                if extraCount > 0 {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.2), Color.white.opacity(0.1)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        Text("+\(extraCount)")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .frame(width: 60, height: 60)
                    .scaleEffect(thumbnailsAppeared ? 1 : 0.5)
                    .opacity(thumbnailsAppeared ? 1 : 0)
                    .animation(
                        .spring(response: 0.4, dampingFraction: 0.7)
                            .delay(Double(previewIds.count) * 0.1),
                        value: thumbnailsAppeared
                    )
                }
            }
            
            // View Photos button with gradient
            Button {
                HapticManager.mediumTap()
                onViewPhotos()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "photo.stack")
                        .font(.system(size: 14, weight: .semibold))
                    Text("View \(photoIds.count) Photos")
                        .font(.subheadline.weight(.semibold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(
                    LinearGradient(
                        colors: [.cyan, .purple],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .shadow(color: .cyan.opacity(0.3), radius: 6)
            }
            .scaleEffect(isPressed ? 0.95 : 1.0)
            .pressEvents {
                withAnimation(.easeInOut(duration: 0.1)) { isPressed = true }
            } onRelease: {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { isPressed = false }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(
                            LinearGradient(
                                colors: [Color.white.opacity(0.2), Color.white.opacity(0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
        )
        .frame(maxWidth: 260)
        .scaleEffect(hasAppeared ? 1 : 0.8)
        .opacity(hasAppeared ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                hasAppeared = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                thumbnailsAppeared = true
            }
        }
    }
}

