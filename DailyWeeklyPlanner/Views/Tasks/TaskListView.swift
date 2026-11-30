import SwiftUI
import SwiftData

struct TaskListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \\TaskItem.createdAt, order: .reverse) private var tasks: [TaskItem]
    @State private var newTaskTitle = ""

    var body: some View {
        NavigationStack {
            Group {
                if tasks.isEmpty {
                    ContentUnavailableView(
                        "No Tasks",
                        systemImage: "checklist",
                        description: Text("Your tasks will appear here.")
                    )
                } else {
                    List {
                        ForEach(tasks) { task in
                            Button {
                                task.isCompleted.toggle()
                                task.updatedAt = .now
                                task.syncState = "pending"
                                try? modelContext.save()
                            } label: {
                                HStack {
                                    Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                                    Text(task.title)
                                        .strikethrough(task.isCompleted)
                                    Spacer()
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        .onDelete(perform: deleteTasks)
                    }
                }
            }
            .navigationTitle("Tasks")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: addTask) {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add task")
                }
            }
        }
    }

    private func addTask() {
        let nextNumber = tasks.count + 1
        modelContext.insert(TaskItem(title: "New Task \\(nextNumber)"))
        try? modelContext.save()
    }

    private func deleteTasks(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(tasks[index])
        }
        try? modelContext.save()
    }
}
