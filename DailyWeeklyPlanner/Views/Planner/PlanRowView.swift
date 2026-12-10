import SwiftUI

/// One plan row: completion toggle, title, and metadata (period, category, priority, due time).
struct PlanRowView: View {
    let plan: TaskItem
    let isCompleted: Bool
    let onToggle: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isCompleted ? Color.accentColor : Color.secondary)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(isCompleted ? "Mark as not completed" : "Mark as completed")
            .accessibilityIdentifier("toggle-\(plan.id.uuidString)")

            VStack(alignment: .leading, spacing: 4) {
                Text(plan.title)
                    .font(.body)
                    .strikethrough(isCompleted)
                    .foregroundStyle(isCompleted ? .secondary : .primary)

                if !plan.notes.isEmpty {
                    Text(plan.notes)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                metadata
            }

            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
        .accessibilityIdentifier("plan-\(plan.id.uuidString)")
    }

    @ViewBuilder
    private var metadata: some View {
        let items = metadataItems
        if !items.isEmpty {
            HStack(spacing: 8) {
                ForEach(items, id: \.self) { item in
                    Text(item)
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.quaternary, in: Capsule())
                        .foregroundStyle(item.hasPrefix("Overdue") ? Color.red : Color.secondary)
                }
            }
        }
    }

    private var metadataItems: [String] {
        var items: [String] = []
        if let period = plan.period, period.isRandom { items.append("One-off") }
        if let category = plan.category { items.append(category) }
        if plan.priority > 1 { items.append(String(repeating: "★", count: plan.priority)) }
        if let dueAt = plan.dueAt {
            let prefix = (!isCompleted && dueAt < .now) ? "Overdue · " : ""
            items.append(prefix + dueAt.formatted(date: .abbreviated, time: .shortened))
        }
        if plan.referenceURL != nil { items.append("Link") }
        return items
    }
}
