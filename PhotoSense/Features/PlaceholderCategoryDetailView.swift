import SwiftUI

struct PlaceholderCategoryDetail: View {
    let category: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()
                Text("Coming soon: \(category)")
                    .foregroundColor(.white.opacity(0.7))
            }
            .navigationTitle(category)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button("Done") { dismiss() }
                    .foregroundColor(.white)
            }
        }
    }
}

