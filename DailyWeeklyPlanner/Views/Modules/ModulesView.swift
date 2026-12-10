import SwiftUI
import SwiftData

/// Entries of the Modules tab: six workspace modules (stage 6) and later modules.
enum ModuleDestination: Hashable {
    case workspace(WorkspaceModule)
    /// Opened from global search with the query prefilled.
    case workspaceSearch(WorkspaceModule, String)
    case languageLearning
    case devDiary
    case aiTools
}

/// Modules tab root. Push navigation; the system back button returns to this list.
struct ModulesView: View {
    @Query(filter: #Predicate<ModuleItem> { $0.archivedAt == nil }) private var activeItems: [ModuleItem]
    @Environment(\.modelContext) private var modelContext
    @State private var searchText = ""
    /// Opens a plan in the Tasks tab (set by `MainTabView`).
    var onOpenPlan: (TaskItem) -> Void = { _ in }

    private var searchResults: GlobalSearchResults {
        (try? GlobalSearch.search(searchText, in: modelContext)) ?? GlobalSearchResults()
    }

    var body: some View {
        NavigationStack {
            Group {
                if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    moduleList
                } else {
                    searchList
                }
            }
            .searchable(text: $searchText, prompt: "Search plans and all modules")
            .navigationTitle("Modules")
            .navigationDestination(for: ModuleDestination.self) { destination in
                switch destination {
                case .workspace(let module):
                    ModuleWorkspaceScreen(module: module)
                case .workspaceSearch(let module, let query):
                    ModuleWorkspaceScreen(module: module, initialQuery: query)
                case .languageLearning:
                    LanguageStudyScreen()
                case .devDiary:
                    DiaryScreen()
                case .aiTools:
                    AIToolsScreen()
                }
            }
        }
    }

    // MARK: - Global search (stage 8.9)

    private var searchList: some View {
        let results = searchResults
        return List {
            if !results.plans.isEmpty {
                Section("Plans") {
                    ForEach(results.plans) { plan in
                        Button {
                            onOpenPlan(plan)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(plan.title).foregroundStyle(.primary)
                                Text(plan.period?.displayName ?? "Unscheduled")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .accessibilityIdentifier("searchPlan-\(plan.id.uuidString)")
                    }
                }
            }
            ForEach(results.modules, id: \.module) { group in
                Section(group.module.title) {
                    ForEach(group.items) { item in
                        NavigationLink(value: ModuleDestination.workspaceSearch(group.module, item.title)) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                Text([item.category, item.status.displayName].joined(separator: " · "))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .overlay {
            if results.isEmpty {
                ContentUnavailableView.search(text: searchText)
            }
        }
    }

    // MARK: - Module list

    private var moduleList: some View {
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
                Section {
                    NavigationLink(value: ModuleDestination.devDiary) {
                        Label("Development Diary", systemImage: "book.pages")
                    }
                    .accessibilityIdentifier("module-devDiary")
                    NavigationLink(value: ModuleDestination.aiTools) {
                        Label("AI Tools", systemImage: "sparkles.rectangle.stack")
                    }
                    .accessibilityIdentifier("module-aiTools")
                } header: {
                    Text("Tools")
                } footer: {
                    Text("Stored on this device only. Company and admin features of the Web app are not available on iOS.")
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
        .navigationTitle(LocalizedStringKey(title))
        .navigationBarTitleDisplayMode(.inline)
    }
}
