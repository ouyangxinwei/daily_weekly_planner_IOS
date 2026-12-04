import SwiftUI
import SwiftData

@main
struct DailyWeeklyPlannerApp: App {
    private let modelContainer: ModelContainer
    @State private var loginViewModel = LoginViewModel()

    init() {
        do {
            modelContainer = try ModelContainerFactory.makeContainer()
        } catch {
            fatalError("Failed to create local data container: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if loginViewModel.isAuthenticated {
                    MainTabView()
                } else {
                    LoginView(viewModel: loginViewModel)
                }
            }
            .environment(\.locale, loginViewModel.language.locale)
            .modelContainer(modelContainer)
        }
    }
}
