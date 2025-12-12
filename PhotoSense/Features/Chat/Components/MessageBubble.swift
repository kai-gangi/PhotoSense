import SwiftUI

struct MessageRow: View {
    let message: ChatMessage
    let onViewPhotos: ([String]) -> Void
    
    @State private var hasAppeared = false

    var body: some View {
        HStack {
            if message.role == "user" { Spacer() }

            VStack(alignment: message.role == "user" ? .trailing : .leading, spacing: 8) {
                
                // User's attached image
                if let base64 = message.imageBase64,
                   let imgData = Data(base64Encoded: base64),
                   let img = UIImage(data: imgData) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 140, height: 140)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(Color.white.opacity(0.2), lineWidth: 1)
                        )
                        .shadow(color: .black.opacity(0.3), radius: 8)
                }

                // Text content with gradient bubble
                if !message.content.isEmpty {
                    Text(message.content)
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(
                            Group {
                                if message.role == "user" {
                                    RoundedRectangle(cornerRadius: 18)
                                        .fill(
                                            LinearGradient(
                                                colors: [
                                                    Color.cyan.opacity(0.3),
                                                    Color.purple.opacity(0.2)
                                                ],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 18)
                                                .stroke(Color.white.opacity(0.15), lineWidth: 1)
                                        )
                                } else {
                                    RoundedRectangle(cornerRadius: 18)
                                        .fill(Color.white.opacity(0.08))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 18)
                                                .stroke(Color.white.opacity(0.1), lineWidth: 1)
                                        )
                                }
                            }
                        )
                }
                
                // Photo results card (for assistant messages with photos) - centered
                if let ids = message.imageIdentifiers, !ids.isEmpty {
                    HStack {
                        Spacer()
                        PhotoToolResultCard(
                            photoIds: ids,
                            onViewPhotos: { onViewPhotos(ids) }
                        )
                        Spacer()
                    }
                }
            }

            if message.role == "assistant" { Spacer() }
        }
        .padding(.horizontal)
        .opacity(hasAppeared ? 1 : 0)
        .offset(x: hasAppeared ? 0 : (message.role == "user" ? 30 : -30))
        .onAppear {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                hasAppeared = true
            }
        }
    }
}
