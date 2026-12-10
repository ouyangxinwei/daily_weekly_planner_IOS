import SwiftUI

/// Add, rename, reorder and delete plan categories (Web category dialog equivalent).
struct CategoryManagerView: View {
    @Bindable var viewModel: PlannerViewModel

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
        .alert("Rename category", isPresented: Binding(
            get: { renaming != nil },
            set: { if !$0 { renaming = nil } }
        )) {
            TextField("Name", text: $renameText)
            Button("Save") {
                if let old = renaming { _ = viewModel.renameCategory(old, to: renameText) }
                renaming = nil
            }
            Button("Cancel", role: .cancel) { renaming = nil }
        }
        .sheet(isPresented: Binding(
            get: { deleting != nil },
            set: { if !$0 { deleting = nil } }
        )) {
            if let name = deleting {
                deleteSheet(for: name)
            }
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
        .onAppear { viewModel.reload() }
    }

    private func deleteSheet(for name: String) -> some View {
        let targets = viewModel.categories.filter { $0 != name }
        return NavigationStack {
            Form {
                Section {
                    Text("\(viewModel.planCount(inCategory: name)) plan(s) in \"\(name)\" will be moved.")
                    Picker("Move plans to", selection: $deleteTarget) {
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
