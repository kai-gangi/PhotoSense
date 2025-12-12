import Foundation

struct ChatMessageBubble: View {
    let message: ChatMessage
    let onViewPhotos: ([String]) -> Void
    let onDeletePhotos: ([String]) -> Void
    let onCreateAlbum: ([String]) -> Void

    var body: some View {
        HStack {
            if message.isUser {
                Spacer(minLength: 40)
                userBubble
            } else {
                assistantBubble
                Spacer(minLength: 40)
            }
        }
        .padding(.horizontal)
    }

    private var userBubble: some View {
        VStack(alignment: .trailing, spacing: 8) {
            if let ids = message.imageIdentifiers {
                ForEach(ids, id: \.self) { id in
                    PhotoThumbnailView(localIdentifier: id, size: 120)
                }
            }
            if !message.content.isEmpty {
                Text(message.content)
                    .foregroundColor(.white)
                    .padding(12)
                    .background(Color.white.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 18))
            }
        }
    }

    private var assistantBubble: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !message.content.isEmpty {
                Text(message.content)
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
            }

            if let ids = message.imageIdentifiers {
                PhotoToolResultCard(
                    imageIds: ids,
                    totalCount: ids.count,
                    onViewPhotos: { _ in onViewPhotos(ids) },
                    onDeletePhotos: { _ in onDeletePhotos(ids) },
                    onCreateAlbum: { _ in onCreateAlbum(ids) }
                )
            }
        }
    }
}
