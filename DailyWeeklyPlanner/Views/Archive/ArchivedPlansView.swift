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
                ContentUnavailableView(
                    "No archived plans",
                    systemImage: "archivebox",
                    description: Text("Archived plans appear here and can be restored.")
                )
                .accessibilityIdentifier("emptyArchiveState")
            }
        }
        .navigationTitle("Archived Plans")
        .confirmationDialog(
            "Delete this plan permanently?",
            isPresented: Binding(
                get: { pendingDelete != nil },
                set: { if !$0 { pendingDelete = nil } }
            ),
            titleVisibility: .visible,
            presenting: pendingDelete
        ) { plan in
            Button("Delete", role: .destructive) { viewModel.delete(plan) }
            Button("Cancel", role: .cancel) {}
        } message: { plan in
            Text("\"\(plan.title)\" and its completion history will be removed. This cannot be undone.")
        }
        .alert(
            "Something went wrong",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )
        ) {
            Button("OK") { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }
}
