import SwiftUI

struct MainTabView: View {
    @State private var selectedTab = 1
    @StateObject private var swipeVM = SwipeViewModel()

    var body: some View {
        TabView(selection: $selectedTab) {

            // CLEAN TAB
            NavigationStack {
                CleanScreen()
            }
            .tabItem {
                Label("Clean", systemImage: "sparkles")
            }
            .tag(0)

            // SWIPE TAB
            SwipeScreen(viewModel: swipeVM)
                .tabItem {
                    Label("Swipe", systemImage: "calendar")
                }
                .tag(1)
        }
    }
}
