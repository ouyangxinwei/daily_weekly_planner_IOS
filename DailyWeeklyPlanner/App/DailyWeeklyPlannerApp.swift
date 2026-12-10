import SwiftUI
import SwiftData

@main
struct DailyWeeklyPlannerApp: App {
    private let modelContainer: ModelContainer
    @State private var loginViewModel = LoginViewModel()
    @AppStorage(SettingsKeys.language) private var languageRaw = ""
    @AppStorage(SettingsKeys.appearance) private var appearanceRaw = AppearanceMode.system.rawValue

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
            .environment(\.locale, (AppLanguage(rawValue: languageRaw) ?? loginViewModel.language).locale)
            .preferredColorScheme(AppearanceMode(rawValue: appearanceRaw)?.colorScheme)
            .modelContainer(modelContainer)
        }
    }
}
