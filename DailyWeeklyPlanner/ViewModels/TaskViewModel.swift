import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class TaskViewModel {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func addTask(title: String, notes: String = "") throws {
        let normalizedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedTitle.isEmpty else { return }

        let normalizedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        modelContext.insert(
            TaskItem(
                title: normalizedTitle,
                notes: normalizedNotes
            )
        )
        try modelContext.save()
    }

    func toggleCompletion(for task: TaskItem) throws {
        task.isCompleted.toggle()
        task.updatedAt = .now
        task.syncState = "pending"
        try modelContext.save()
    }

    func delete(_ task: TaskItem) throws {
        modelContext.delete(task)
        try modelContext.save()
    }
}
