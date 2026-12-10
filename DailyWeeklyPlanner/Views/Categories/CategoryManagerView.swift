import SwiftUI

/// Add, rename, reorder and delete categories (Web category dialog equivalent).
/// Works for the planner and for every workspace module (`CategoryManaging`).
struct CategoryManagerView<Model: CategoryManaging>: View {
    @Bindable var viewModel: Model
    /// Module screens show their own error alert; the planner relies on the root alert.
    var showsErrorAlert = false

    @State private var newName = ""
    @State private var renaming: String?
    @State private var renameText = ""
    @State private var deleting: String?
    @State private var deleteTarget = ""

    var body: some View {
        List {
            Section {
                HStack {
                    TextField("New category", text: $newName)
                        .accessibilityIdentifier("newCategoryField")
                        .onSubmit(add)
                    Button("Add", action: add)
                        .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                        .accessibilityIdentifier("addCategoryButton")
                }
            } footer: {
                Text("Up to \(CategoryRules.maxLength) characters. Names are unique regardless of case.")
            }

            Section("Categories") {
                ForEach(viewModel.categories, id: \.self) { name in
                    HStack {
                        Text(name)
                        Spacer()
                        Text("\(viewModel.planCount(inCategory: name))")
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityIdentifier("category-\(name)")
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button("Delete", systemImage: "trash", role: .destructive) { beginDelete(name) }
                        Button("Rename", systemImage: "pencil") { beginRename(name) }
                            .tint(.blue)
                    }
                    .contextMenu {
                        Button("Rename", systemImage: "pencil") { beginRename(name) }
                        Button("Delete", systemImage: "trash", role: .destructive) { beginDelete(name) }
                    }
                }
                .onMove { viewModel.moveCategories(fromOffsets: $0, toOffset: $1) }
            }
        }
        .navigationTitle("Categories")
        .toolbar { EditButton() }
        .alert("Rename category", isPresented: Binding(isPresent: $renaming)) {
            TextField("Name", text: $renameText)
            Button("Save") {
                if let old = renaming { _ = viewModel.renameCategory(old, to: renameText) }
                renaming = nil
            }
            Button("Cancel", role: .cancel) { renaming = nil }
        }
        .sheet(isPresented: Binding(isPresent: $deleting)) {
            if let name = deleting {
                deleteSheet(for: name)
            }
        }
        .onAppear { viewModel.reload() }
        .modifier(OptionalErrorAlert(isEnabled: showsErrorAlert, message: $viewModel.errorMessage))
    }

    private func deleteSheet(for name: String) -> some View {
        let targets = viewModel.categories.filter { $0 != name }
        return NavigationStack {
            Form {
                Section {
                    Text("\(viewModel.planCount(inCategory: name)) item(s) in \"\(name)\" will be moved.")
                    Picker("Move items to", selection: $deleteTarget) {
                        ForEach(targets, id: \.self) { Text($0).tag($0) }
                    }
                    .accessibilityIdentifier("categoryDeleteTarget")
                }
            }
            .navigationTitle("Delete \"\(name)\"")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { deleting = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Delete", role: .destructive) {
                        if viewModel.deleteCategory(name, movingPlansTo: deleteTarget) {
                            deleting = nil
                        }
                    }
                    .disabled(targets.isEmpty || !targets.contains(deleteTarget))
                    .accessibilityIdentifier("confirmCategoryDeleteButton")
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func add() {
        if viewModel.addCategory(newName) { newName = "" }
    }

    private func beginRename(_ name: String) {
        renameText = name
        renaming = name
    }

    private func beginDelete(_ name: String) {
        guard viewModel.categories.count > 1 else {
            viewModel.errorMessage = PlannerError.lastCategory.errorDescription
            return
        }
        deleteTarget = viewModel.categories.first { $0 != name } ?? ""
        deleting = name
    }
}

private struct OptionalErrorAlert: ViewModifier {
    let isEnabled: Bool
    @Binding var message: String?

    func body(content: Content) -> some View {
        if isEnabled {
            content.errorAlert($message)
        } else {
            content
        }
    }
}
