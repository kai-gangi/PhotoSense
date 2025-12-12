import SwiftUI

struct ToolShortcuts: View {

    let onToolTap: (String) -> Void

    private let tools = [
        "Find similar photos",
        "Show my screenshots",
        "Show blurry photos",
        "Find duplicates",
        "Photos by year"
    ]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(tools, id: \.self) { tool in
                    Text(tool)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Color.white.opacity(0.1))
                        .clipShape(Capsule())
                        .onTapGesture { onToolTap(tool) }
                }
            }
            .padding(.horizontal)
        }
    }
}
