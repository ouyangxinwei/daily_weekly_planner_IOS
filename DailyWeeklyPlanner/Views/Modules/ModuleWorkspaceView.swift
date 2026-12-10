import SwiftUI
import SwiftData

/// Creates the module view model from the environment's model context.
struct ModuleWorkspaceScreen: View {
    let module: WorkspaceModule
    /// Prefilled search text, e.g. when opened from global search.
    var initialQuery = ""
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: ModuleViewModel?

    var body: some View {
        Group {
            if let viewModel {
                ModuleWorkspaceView(viewModel: viewModel)
            } else {
                ProgressView()
            }
        }
        .task {
            guard viewModel == nil else { return }
            let model = ModuleViewModel(repository: SwiftDataModuleRepository(module: module, context: modelContext))
            model.listOptions.query = initialQuery
            model.reload()
            viewModel = model
        }
    }
}

/// List of one workspace module with search, category / status filters, sorting,
/// completion, edit, archive and delete.
struct ModuleWorkspaceView: View {
    @Bindable var viewModel: ModuleViewModel
    @State private var editorTarget: EditorTarget?
    @State private var pendingDelete: ModuleItem?
    @State private var confirmClearCompleted = false

    private enum EditorTarget: Identifiable {
        case new
        case edit(ModuleItem)

        var id: String {
            switch self {
            case .new: return "new"
            case .edit(let item): return item.id.uuidString
            }
        }
    }

    var body: some View {
        List {
            if !viewModel.showArchived && !viewModel.items.isEmpty {
                Section {
                    LabeledContent("Completed", value: "\(viewModel.completedCount) of \(viewModel.items.count)")
                        .accessibilityIdentifier("moduleProgress")
                }
            }
            Section {
                ForEach(viewModel.visibleItems) { item in
                    NavigationLink(value: ModuleItemRoute(id: item.id)) {
                        row(for: item)
                    }
                }
            }
        }
        .overlay { emptyState }
        .navigationTitle(viewModel.showArchived ? "\(viewModel.module.title) · Archived" : viewModel.module.title)
        .searchable(text: $viewModel.listOptions.query, prompt: "Search title, notes, link")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { optionsMenu }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    editorTarget = .new
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add item")
                .accessibilityIdentifier("addModuleItemButton")
                .disabled(viewModel.showArchived)
            }
        }
        .sheet(item: $editorTarget) { target in
            editor(for: target)
        }
        .navigationDestination(for: ModuleItemRoute.self) { route in
            if let item = viewModel.item(withID: route.id) {
                ModuleItemDetailView(
                    item: item,
                    viewModel: viewModel,
                    onEdit: { editorTarget = .edit(item) },
                    onDelete: { pendingDelete = item }
                )
            } else {
                EmptyStateView(title: "Item removed", systemImage: "trash", message: "This item no longer exists.")
            }
        }
        .confirmationDialog(
            "Delete this item?",
            isPresented: Binding(isPresent: $pendingDelete),
            titleVisibility: .visible,
            presenting: pendingDelete
        ) { item in
            Button("Delete", role: .destructive) { viewModel.delete(item) }
            Button("Cancel", role: .cancel) {}
        } message: { item in
            Text("\"\(item.title)\" will be removed. This cannot be undone.")
        }
        .confirmationDialog("Remove all completed items?", isPresented: $confirmClearCompleted, titleVisibility: .visible) {
            Button("Remove \(viewModel.completedCount) item(s)", role: .destructive) { viewModel.clearCompleted() }
            Button("Cancel", role: .cancel) {}
        }
        .errorAlert($viewModel.errorMessage)
        .feedbackToast($viewModel.feedbackMessage)
        .onAppear { viewModel.reload() }
    }

    // MARK: - Pieces

    @ViewBuilder
    private var emptyState: some View {
        if viewModel.visibleItems.isEmpty {
            if viewModel.isFiltering {
                ContentUnavailableView.search(text: viewModel.listOptions.query)
            } else if viewModel.showArchived {
                EmptyStateView(title: "No archived items", systemImage: "archivebox", message: "Archived items appear here.")
            } else {
                EmptyStateView(
                    title: "No items yet",
                    systemImage: viewModel.module.systemImage,
                    message: viewModel.module.subtitle,
                    actionTitle: "Add Item",
                    action: { editorTarget = .new }
                )
                .accessibilityIdentifier("emptyModuleState")
            }
        }
    }

    private var optionsMenu: some View {
        Menu {
            Picker("Sort", selection: $viewModel.listOptions.sort) {
                ForEach(PlanSortMode.allCases) { Text(LocalizedStringKey($0.displayName)).tag($0) }
            }
            Picker("Category", selection: $viewModel.listOptions.category) {
                Text("All categories").tag(PlanListOptions.allCategories)
                ForEach(viewModel.categories, id: \.self) { Text($0).tag($0) }
            }
            Picker("Status", selection: $viewModel.statusFilter) {
                Text("All statuses").tag(ItemStatus?.none)
                ForEach(ItemStatus.allCases) { Text(LocalizedStringKey($0.displayName)).tag(ItemStatus?.some($0)) }
            }
            Divider()
            Toggle("Show archived", isOn: $viewModel.showArchived)
            NavigationLink {
                CategoryManagerView(viewModel: viewModel, showsErrorAlert: true)
            } label: {
                Label("Manage categories", systemImage: "tag")
            }
            if !viewModel.showArchived && viewModel.completedCount > 0 {
                Button("Remove completed", systemImage: "checkmark.circle.badge.xmark", role: .destructive) {
                    confirmClearCompleted = true
                }
            }
        } label: {
            Image(systemName: viewModel.isFiltering || viewModel.showArchived
                  ? "line.3.horizontal.decrease.circle.fill"
                  : "line.3.horizontal.decrease.circle")
        }
        .accessibilityLabel("Options")
        .accessibilityIdentifier("moduleOptionsMenu")
    }

    private func row(for item: ModuleItem) -> some View {
        let done = viewModel.isCompleted(item)
        return HStack(alignment: .top, spacing: 12) {
            Button {
                viewModel.toggle(item)
            } label: {
                Image(systemName: done ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(done ? Color.accentColor : Color.secondary)
            }
            .buttonStyle(.borderless)
            .disabled(item.isArchived)
            .accessibilityLabel(LocalizedStringKey(done ? "Mark as not completed" : "Mark as completed"))

            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .strikethrough(done)
                    .foregroundStyle(done ? .secondary : .primary)
                if !item.notes.isEmpty {
                    Text(item.notes)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                HStack(spacing: 8) {
                    MetadataChip(text: item.category)
                    if item.status != .pending { MetadataChip(text: item.status.displayName) }
                    if item.priority > 1 { MetadataChip(text: String(repeating: "★", count: item.priority)) }
                    if let source = item.memoSourceLabel { MetadataChip(text: source) }
                    if let dueAt = item.dueAt {
                        MetadataChip(
                            text: dueAt.formatted(date: .abbreviated, time: .shortened),
                            isWarning: !done && dueAt < .now
                        )
                    }
                    if let link = item.referenceURL, let url = URL(string: link) {
                        Link(destination: url) { Image(systemName: "link") }
                            .font(.caption)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .accessibilityIdentifier("moduleItem-\(item.id.uuidString)")
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button("Delete", systemImage: "trash", role: .destructive) { pendingDelete = item }
            if item.isArchived {
                Button("Restore", systemImage: "arrow.uturn.backward") { viewModel.unarchive(item) }
                    .tint(.green)
            } else {
                Button("Archive", systemImage: "archivebox") { viewModel.archive(item) }
                    .tint(.orange)
            }
        }
        .contextMenu {
            if item.isArchived {
                Button("Restore", systemImage: "arrow.uturn.backward") { viewModel.unarchive(item) }
            } else {
                Button("Edit", systemImage: "pencil") { editorTarget = .edit(item) }
                Button("Archive", systemImage: "archivebox") { viewModel.archive(item) }
            }
            Button("Delete", systemImage: "trash", role: .destructive) { pendingDelete = item }
        }
    }

    @ViewBuilder
    private func editor(for target: EditorTarget) -> some View {
        switch target {
        case .new:
            ModuleItemEditorSheet(
                module: viewModel.module,
                draft: viewModel.newDraft(),
                categories: viewModel.categories,
                isEditing: false,
                isSaving: viewModel.isSaving
            ) { viewModel.save($0, editing: nil) }
        case .edit(let item):
            ModuleItemEditorSheet(
                module: viewModel.module,
                draft: ModuleItemDraft(item: item),
                categories: viewModel.categories,
                isEditing: true,
                isSaving: viewModel.isSaving
            ) { viewModel.save($0, editing: item) }
        }
    }
}

/// Create / edit form for a module item.
struct ModuleItemEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    let module: WorkspaceModule
    @State var draft: ModuleItemDraft
    let categories: [String]
    let isEditing: Bool
    let isSaving: Bool
    let onSave: (ModuleItemDraft) -> String?
    @State private var errorText: String?

    private var categoryOptions: [String] {
        categories.contains(draft.category) ? categories : categories + [draft.category]
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title", text: $draft.title)
                        .accessibilityIdentifier("moduleItemTitleField")
                    TextField("Notes", text: $draft.notes, axis: .vertical)
                        .lineLimit(2...6)
                }
                Section {
                    Picker("Category", selection: $draft.category) {
                        ForEach(categoryOptions, id: \.self) { Text($0).tag($0) }
                    }
                    Picker("Status", selection: $draft.status) {
                        ForEach(ItemStatus.allCases) { Text(LocalizedStringKey($0.displayName)).tag($0) }
                    }
                    Picker("Priority", selection: $draft.priority) {
                        ForEach(PlanLimits.priorityRange.reversed(), id: \.self) { value in
                            Text(value == 1 ? "1 (default)" : "\(value)").tag(value)
                        }
                    }
                    Toggle("Date & time", isOn: $draft.hasDueAt.animation())
                    if draft.hasDueAt {
                        DatePicker("Due", selection: $draft.dueAt)
                    }
                    TextField("Reference link (https://…)", text: $draft.referenceURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                if let errorText {
                    Section { Text(errorText).foregroundStyle(.red) }
                }
            }
            .navigationTitle(LocalizedStringKey(isEditing ? "Edit Item" : "New \(module.title) Item"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    SubmitButton(
                        title: "Save",
                        isSubmitting: isSaving,
                        isDisabled: draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ) {
                        if let failure = onSave(draft) {
                            errorText = failure
                        } else {
                            dismiss()
                        }
                    }
                    .accessibilityIdentifier("saveModuleItemButton")
                }
            }
        }
    }
}

struct ModuleItemRoute: Hashable {
    let id: UUID
}

/// Read-only detail of a module item with link, completion and actions (stage 8.1).
struct ModuleItemDetailView: View {
    let item: ModuleItem
    let viewModel: ModuleViewModel
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        let done = viewModel.isCompleted(item)
        Form {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.title)
                        .font(.title3.weight(.semibold))
                        .strikethrough(done)
                        .textSelection(.enabled)
                    if !item.notes.isEmpty {
                        Text(item.notes).textSelection(.enabled)
                    }
                }
                Button(done ? "Mark as not completed" : "Mark as completed",
                       systemImage: done ? "arrow.uturn.backward.circle" : "checkmark.circle") {
                    viewModel.toggle(item)
                }
                .disabled(item.isArchived)
                .accessibilityIdentifier("moduleDetailToggle")
            }
            Section("Details") {
                LabeledContent("Category", value: item.category)
                LabeledContent("Status", value: item.status.displayName)
                LabeledContent("Priority", value: item.priority > 1 ? String(repeating: "★", count: item.priority) : "1")
                if let dueAt = item.dueAt {
                    LabeledContent("Date & time", value: dueAt.formatted(date: .abbreviated, time: .shortened))
                }
                if let source = item.memoSourceLabel {
                    LabeledContent("Source", value: source)
                }
            }
            if let link = item.referenceURL, let url = URL(string: link) {
                Section("Link") {
                    Link(destination: url) {
                        Label(link, systemImage: "safari")
                            .lineLimit(2)
                    }
                    ShareLink(item: url) {
                        Label("Share link", systemImage: "square.and.arrow.up")
                    }
                }
            }
            Section {
                LabeledContent("Created", value: item.createdAt.formatted(date: .abbreviated, time: .shortened))
                LabeledContent("Updated", value: item.updatedAt.formatted(date: .abbreviated, time: .shortened))
                if let archivedAt = item.archivedAt {
                    LabeledContent("Archived", value: archivedAt.formatted(date: .abbreviated, time: .shortened))
                }
            }
        }
        .navigationTitle(LocalizedStringKey(viewModel.module.title))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if item.isArchived {
                    Button("Restore", systemImage: "arrow.uturn.backward") { viewModel.unarchive(item) }
                } else {
                    Button("Edit", action: onEdit)
                    Button("Archive", systemImage: "archivebox") { viewModel.archive(item) }
                }
                Button("Delete", systemImage: "trash", role: .destructive, action: onDelete)
            }
        }
    }
}
