import SwiftUI

/// Shared create / edit form for scheduled plans.
struct PlanEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let isEditing: Bool
    let isSaving: Bool
    let availableCategories: [String]
    let reminderAuthorization: ReminderAuthorization
    let onRequestReminderAuthorization: () async -> Void
    /// Returns true when the plan was saved and the sheet may close.
    let onSave: (PlanDraft) -> Bool

    @State private var draft: PlanDraft
    @State private var validationMessage: String?

    init(
        draft: PlanDraft,
        isEditing: Bool,
        isSaving: Bool = false,
        availableCategories: [String] = PlanCategory.defaults,
        reminderAuthorization: ReminderAuthorization = .notDetermined,
        onRequestReminderAuthorization: @escaping () async -> Void = {},
        onSave: @escaping (PlanDraft) -> Bool
    ) {
        _draft = State(initialValue: draft)
        self.isEditing = isEditing
        self.isSaving = isSaving
        self.availableCategories = availableCategories.isEmpty ? PlanCategory.defaults : availableCategories
        self.reminderAuthorization = reminderAuthorization
        self.onRequestReminderAuthorization = onRequestReminderAuthorization
        self.onSave = onSave
    }

    private var categories: [String] {
        availableCategories.contains(draft.category)
            ? availableCategories
            : availableCategories + [draft.category]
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

                Section {
                    Picker("Period", selection: $draft.period) {
                        ForEach(PlanPeriod.allCases) { period in
                            Text(period.displayName).tag(period)
                        }
                    }
                    .accessibilityIdentifier("planPeriodPicker")

                    Toggle("Date & reminder time", isOn: $draft.hasDueAt.animation())
                        .accessibilityIdentifier("planDueToggle")
                    if draft.hasDueAt {
                        DatePicker("Due", selection: $draft.dueAt)
                            .accessibilityIdentifier("planDuePicker")
                        reminderStatus
                    }
                } header: {
                    Text("Schedule")
                } footer: {
                    Text("The period decides where the plan appears. The optional date & time is a deadline and reminder only.")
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

    @ViewBuilder
    private var reminderStatus: some View {
        switch reminderAuthorization {
        case .authorized:
            Label("A reminder will be sent at this time.", systemImage: "bell")
                .font(.caption)
                .foregroundStyle(.secondary)
        case .denied:
            Label("Notifications are off for this app. Enable them in Settings to get reminders.", systemImage: "bell.slash")
                .font(.caption)
                .foregroundStyle(.orange)
                .accessibilityIdentifier("reminderDeniedNotice")
        case .notDetermined:
            Button("Allow reminders") {
                Task { await onRequestReminderAuthorization() }
            }
            .font(.caption)
            .accessibilityIdentifier("allowRemindersButton")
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
