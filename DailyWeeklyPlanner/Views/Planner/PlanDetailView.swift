import SwiftUI

/// Detail column used by the iPad two-column layout.
struct PlanDetailView: View {
    let plan: TaskItem
    let isCompleted: Bool
    let periodTitle: String
    let onToggle: () -> Void
    let onEdit: () -> Void
    let onArchive: () -> Void
    let onDelete: () -> Void

    var body: some View {
        Form {
            Section {
                HStack(alignment: .top, spacing: 12) {
                    Button(action: onToggle) {
                        Image(systemName: isCompleted ? "checkmark.circle.fill" : "circle")
                            .font(.title2)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityIdentifier("detailToggleButton")
                    .disabled(plan.isArchived)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(plan.title)
                            .font(.title3.weight(.semibold))
                            .strikethrough(isCompleted)
                        if plan.isScheduled {
                            Text(isCompleted ? "Completed · \(periodTitle)" : "Not completed · \(periodTitle)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Section("Details") {
                LabeledContent("Period", value: plan.period?.displayName ?? "Unscheduled")
                if let cycleId = plan.cycleId {
                    LabeledContent("Cycle", value: cycleId)
                }
                LabeledContent("Category", value: plan.category ?? PlanCategory.fallback)
                LabeledContent("Priority", value: "\(plan.priority)")
                if let dueAt = plan.dueAt {
                    LabeledContent("Due", value: dueAt.formatted(date: .abbreviated, time: .shortened))
                }
                if let link = plan.referenceURL, let url = URL(string: link) {
                    Link(destination: url) {
                        Label(link, systemImage: "link")
                            .lineLimit(1)
                    }
                }
            }

            if !plan.notes.isEmpty {
                Section("Notes") {
                    Text(plan.notes)
                }
            }

            Section {
                LabeledContent("Created", value: plan.createdAt.formatted(date: .abbreviated, time: .shortened))
                LabeledContent("Updated", value: plan.updatedAt.formatted(date: .abbreviated, time: .shortened))
                if let archivedAt = plan.archivedAt {
                    LabeledContent("Archived", value: archivedAt.formatted(date: .abbreviated, time: .shortened))
                }
            }
        }
        .navigationTitle("Plan")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if !plan.isArchived {
                    Button("Edit", action: onEdit)
                        .accessibilityIdentifier("detailEditButton")
                    Button("Archive", systemImage: "archivebox", action: onArchive)
                        .accessibilityIdentifier("detailArchiveButton")
                }
                Button("Delete", systemImage: "trash", role: .destructive, action: onDelete)
                    .accessibilityIdentifier("detailDeleteButton")
            }
        }
    }
}
