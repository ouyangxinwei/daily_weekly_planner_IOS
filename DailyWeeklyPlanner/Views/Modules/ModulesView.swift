import SwiftUI
import SwiftData

/// Entries of the Modules tab: six workspace modules (stage 6) and later modules.
enum ModuleDestination: Hashable {
    case workspace(WorkspaceModule)
    case languageLearning
    case devDiary
}

/// Modules tab root. Push navigation; the system back button returns to this list.
struct ModulesView: View {
    @Query(filter: #Predicate<ModuleItem> { $0.archivedAt == nil }) private var activeItems: [ModuleItem]

    var body: some View {
        NavigationStack {
            List {
                Section("Workspaces") {
                    ForEach(WorkspaceModule.allCases) { module in
                        NavigationLink(value: ModuleDestination.workspace(module)) {
                            moduleRow(module)
                        }
                        .accessibilityIdentifier("module-\(module.rawValue)")
                    }
                }
                Section("Study") {
                    NavigationLink(value: ModuleDestination.languageLearning) {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Language Learning Workspace")
                                Text("Vocabulary, grammar, reading, TOEIC, practice and review")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "globe")
                        }
                    }
                    .accessibilityIdentifier("module-languageLearning")
                }
                Section("Coming later") {
                    NavigationLink(value: ModuleDestination.devDiary) {
                        Label("Development Diary", systemImage: "book.pages")
                    }
                    .accessibilityIdentifier("module-devDiary")
                }
            }
            .navigationTitle("Modules")
            .navigationDestination(for: ModuleDestination.self) { destination in
                switch destination {
                case .workspace(let module):
                    ModuleWorkspaceScreen(module: module)
                case .languageLearning:
                    LanguageStudyScreen()
                case .devDiary:
                    laterModule("Development Diary", systemImage: "book.pages", stage: 9)
                }
            }
        }
    }

    private func moduleRow(_ module: WorkspaceModule) -> some View {
        let items = activeItems.filter { $0.moduleRaw == module.rawValue }
        let open = items.filter { !$0.isCompleted(on: .now) }.count
        return HStack {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(module.title)
                    Text(module.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: module.systemImage)
            }
            Spacer()
            if open > 0 {
                Text("\(open)")
                    .font(.callout.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("\(open) open items")
            }
        }
    }

    private func laterModule(_ title: String, systemImage: String, stage: Int) -> some View {
        EmptyStateView(
            title: title,
            systemImage: systemImage,
            message: "This module is planned for roadmap stage \(stage)."
        )
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
