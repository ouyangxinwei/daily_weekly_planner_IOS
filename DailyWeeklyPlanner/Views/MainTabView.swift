import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            PlannerHomeView()
                .tabItem {
                    Label("Tasks", systemImage: "checklist")
                }

            PlaceholderView(title: "More", systemImage: "square.grid.2x2")
                .tabItem {
                    Label("More", systemImage: "square.grid.2x2")
                }
        }
    }
}
