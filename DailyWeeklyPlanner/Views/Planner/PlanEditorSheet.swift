import SwiftUI

/// Shared create / edit form for scheduled plans.
struct PlanEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let isEditing: Bool
    let isSaving: Bool
    /// Returns true when the plan was saved and the sheet may close.
    let onSave: (PlanDraft) -> Bool

    @State private var draft: PlanDraft
    @State private var validationMessage: String?

    init(draft: PlanDraft, isEditing: Bool, isSaving: Bool = false, onSave: @escaping (PlanDraft) -> Bool) {
        _draft = State(initialValue: draft)
        self.isEditing = isEditing
        self.isSaving = isSaving
        self.onSave = onSave
    }

    private var categories: [String] {
        PlanCategory.defaults.contains(draft.category)
            ? PlanCategory.defaults
            : PlanCategory.defaults + [draft.category]
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Plan") {
                    TextField("Title", text: $draft.title)
                        .accessibilityIdentifier("newPlanTitleField")
                    TextField("Notes", text: $draft.notes, axis: .vertical)
                        .lineLimit(2...6)
                        .accessibilityIdentifier("newPlanNotesField")
                }

                Section("Schedule") {
                    Picker("Period", selection: $draft.period) {
                        ForEach(PlanPeriod.allCases) { period in
                            Text(period.displayName).tag(period)
                        }
                    }
                    .accessibilityIdentifier("planPeriodPicker")

                    Toggle("Due time", isOn: $draft.hasDueAt.animation())
                    if draft.hasDueAt {
                        DatePicker("Due", selection: $draft.dueAt)
                    }
                }

                Section("Details") {
                    Picker("Category", selection: $draft.category) {
                        ForEach(categories, id: \.self) { Text($0).tag($0) }
                    }
                    Picker("Priority", selection: $draft.priority) {
                        ForEach(PlanLimits.priorityRange.reversed(), id: \.self) { value in
                            Text(value == 1 ? "1 (default)" : "\(value)").tag(value)
                        }
                    }
                    TextField("Reference link (https://…)", text: $draft.referenceURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                if let validationMessage {
                    Section {
                        Text(validationMessage)
                            .foregroundStyle(.red)
                            .accessibilityIdentifier("planEditorError")
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Plan" : "New Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(isSaving || draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .accessibilityIdentifier("saveNewPlanButton")
                }
            }
        }
    }

    private func save() {
        do {
            let clean = try draft.validated()
            validationMessage = nil
            if onSave(clean) { dismiss() }
        } catch {
            validationMessage = error.localizedDescription
        }
    }
}
