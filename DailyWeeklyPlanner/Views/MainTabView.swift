import SwiftUI
import SwiftData

/// Top-level tabs. iPhone: bottom tab bar. iPad: tab bar, adaptable to a sidebar on iOS 18+.
enum AppTab: String, Hashable {
    case planner, modules, more
}

struct MainTabView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var plannerViewModel: PlannerViewModel?
    @SceneStorage("main.selectedTab") private var selectedTab: AppTab = .planner

    var body: some View {
        Group {
            if let plannerViewModel {
                tabs(plannerViewModel)
            } else {
                ProgressView()
                    .accessibilityIdentifier("appLoadingIndicator")
            }
        }
        .task {
            guard plannerViewModel == nil else { return }
            // Settings > Open On Launch; `last` keeps the scene-restored tab.
            let preferred = UserDefaults.standard.string(forKey: SettingsKeys.defaultTab)
            if let tab = preferred.flatMap(DefaultTab.init(rawValue:))?.tab { selectedTab = tab }
            let viewModel = PlannerViewModel(repository: SwiftDataPlannerRepository(context: modelContext))
            viewModel.reload()
            plannerViewModel = viewModel
        }
    }

    @ViewBuilder
    private func tabs(_ viewModel: PlannerViewModel) -> some View {
        let view = TabView(selection: $selectedTab) {
            PlannerHomeView(viewModel: viewModel)
                .tabItem { Label("Tasks", systemImage: "checklist") }
                .tag(AppTab.planner)

            ModulesView(onOpenPlan: { plan in
                viewModel.open(plan)
                selectedTab = .planner
            })
                .tabItem { Label("Modules", systemImage: "square.grid.2x2") }
                .tag(AppTab.modules)

            MoreView(viewModel: viewModel)
                .tabItem { Label("More", systemImage: "ellipsis.circle") }
                .tag(AppTab.more)
        }
        .feedbackToast(Binding(
            get: { viewModel.feedbackMessage },
            set: { viewModel.feedbackMessage = $0 }
        ))
        .errorAlert(Binding(
            get: { viewModel.errorMessage },
            set: { viewModel.errorMessage = $0 }
        ))

        if #available(iOS 18.0, *) {
            view.tabViewStyle(.sidebarAdaptable)
        } else {
            view
        }
    }
}
