import SwiftUI

/// Workspace modules planned after the core planner (roadmap stages 6–9).
enum PlannerModule: String, CaseIterable, Identifiable, Hashable {
    case work, language, organize, results, future, memo, devDiary

    var id: String { rawValue }

    var title: String {
        switch self {
        case .work: return "Work"
        case .language: return "Language Learning"
        case .organize: return "Organize"
        case .results: return "Results"
        case .future: return "Future"
        case .memo: return "Memo"
        case .devDiary: return "Development Diary"
        }
    }

    var systemImage: String {
        switch self {
        case .work: return "briefcase"
        case .language: return "character.book.closed"
        case .organize: return "tray.full"
        case .results: return "chart.bar"
        case .future: return "sparkles"
        case .memo: return "note.text"
        case .devDiary: return "book.pages"
        }
    }

    var plannedStage: Int {
        switch self {
        case .work: return 6
        case .language: return 7
        case .organize, .results, .future, .memo: return 8
        case .devDiary: return 9
        }
    }
}

/// Modules tab root. Push navigation; back returns to this list.
struct ModulesView: View {
    var body: some View {
        NavigationStack {
            List(PlannerModule.allCases) { module in
                NavigationLink(value: module) {
                    Label(module.title, systemImage: module.systemImage)
                }
                .accessibilityIdentifier("module-\(module.rawValue)")
            }
            .navigationTitle("Modules")
            .navigationDestination(for: PlannerModule.self) { module in
                EmptyStateView(
                    title: module.title,
                    systemImage: module.systemImage,
                    message: "This module is planned for roadmap stage \(module.plannedStage)."
                )
                .navigationTitle(module.title)
                .navigationBarTitleDisplayMode(.inline)
            }
        }
    }
}
