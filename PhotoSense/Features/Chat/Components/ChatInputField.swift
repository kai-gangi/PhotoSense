import SwiftUI

struct ChatInputField: View {
    @Binding var text: String
    @Binding var uploadedImage: UIImage?

    var isFocused: FocusState<Bool>.Binding
    var onShowLibrary: () -> Void
    var onShowCamera: () -> Void
    var onSend: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            addButton

            VStack {
                if let img = uploadedImage {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 80, height: 80)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(
                            Button {
                                uploadedImage = nil
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.white)
                            }
                            .padding(4),
                            alignment: .topTrailing
                        )
                }

                textField
            }

            sendButton
        }
    }

    private var addButton: some View {
        Menu {
            Button("Photo Library", action: onShowLibrary)
            Button("Camera", action: onShowCamera)
        } label: {
            Circle()
                .fill(Color.white.opacity(0.1))
                .frame(width: 40, height: 40)
                .overlay(Image(systemName: "plus").foregroundColor(.white))
        }
    }

    private var textField: some View {
        TextField("Message", text: $text)
            .padding(10)
            .background(Color.white) // Opaque background
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .focused(isFocused)
            .foregroundColor(.black)
    }

    private var sendButton: some View {
        Button(action: onSend) {
            Circle()
                .fill(Color.white)
                .frame(width: 40, height: 40)
                .overlay(Image(systemName: "arrow.up").foregroundColor(.black))
        }
        .disabled(text.isEmpty && uploadedImage == nil)
    }
}
