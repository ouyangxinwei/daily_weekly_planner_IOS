import SwiftUI

/// "More" tab root. v1 has archive but no trash.
struct MoreView: View {
    @Bindable var viewModel: PlannerViewModel

    var body: some View {
        NavigationStack {
            List {
                NavigationLink {
                    ArchivedPlansView(viewModel: viewModel)
                } label: {
                    LabeledContent {
                        Text("\(viewModel.archived.count)")
                    } label: {
                        Label("Archived Plans", systemImage: "archivebox")
                    }
                }
                .accessibilityIdentifier("archivedPlansLink")

                NavigationLink {
                    CategoryManagerView(viewModel: viewModel)
                } label: {
                    LabeledContent {
                        Text("\(viewModel.categories.count)")
                    } label: {
                        Label("Categories", systemImage: "tag")
                    }
                }
                .accessibilityIdentifier("categoriesLink")

                Section {
                    NavigationLink {
                        SettingsScreen(onDataChanged: { viewModel.reload() })
                    } label: {
                        Label("Settings", systemImage: "gearshape")
                    }
                    .accessibilityIdentifier("settingsLink")
                }
            }
            .navigationTitle("More")
            .onAppear { viewModel.reload() }
        }
    }
}

/// Lists archived plans with restore and permanent delete.
struct ArchivedPlansView: View {
    @Bindable var viewModel: PlannerViewModel
    @State private var pendingDelete: TaskItem?

    var body: some View {
        List {
            ForEach(viewModel.archived) { plan in
                VStack(alignment: .leading, spacing: 4) {
                    Text(plan.title)
                    HStack(spacing: 8) {
                        Text(plan.period?.displayName ?? "Unscheduled")
                        if let archivedAt = plan.archivedAt {
                            Text("Archived \(archivedAt.formatted(date: .abbreviated, time: .omitted))")
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                .accessibilityIdentifier("archived-\(plan.id.uuidString)")
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button("Delete", systemImage: "trash", role: .destructive) { pendingDelete = plan }
                    Button("Restore", systemImage: "arrow.uturn.backward") { viewModel.unarchive(plan) }
                        .tint(.green)
                }
                .contextMenu {
                    Button("Restore", systemImage: "arrow.uturn.backward") { viewModel.unarchive(plan) }
                    Button("Delete", systemImage: "trash", role: .destructive) { pendingDelete = plan }
                }
            }
        }
        .overlay {
            if viewModel.archived.isEmpty {
                EmptyStateView(
                    title: "No archived plans",
                    systemImage: "archivebox",
                    message: "Archived plans appear here and can be restored."
                )
                .accessibilityIdentifier("emptyArchiveState")
            }
        }
        .navigationTitle("Archived Plans")
        .deletePlanConfirmation($pendingDelete) { viewModel.delete($0) }
    }
}
