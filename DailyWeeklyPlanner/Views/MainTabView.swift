import SwiftUI
import SwiftData

struct MainTabView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var plannerViewModel: PlannerViewModel?

    var body: some View {
        Group {
            if let plannerViewModel {
                TabView {
                    PlannerHomeView(viewModel: plannerViewModel)
                        .tabItem {
                            Label("Tasks", systemImage: "checklist")
                        }

                    PlaceholderView(title: "More", systemImage: "square.grid.2x2")
                        .tabItem {
                            Label("More", systemImage: "square.grid.2x2")
                        }
                }
            } else {
                ProgressView()
            }
        }
        .task {
            guard plannerViewModel == nil else { return }
            let viewModel = PlannerViewModel(repository: SwiftDataPlannerRepository(context: modelContext))
            viewModel.reload()
            plannerViewModel = viewModel
        }
    }
}
