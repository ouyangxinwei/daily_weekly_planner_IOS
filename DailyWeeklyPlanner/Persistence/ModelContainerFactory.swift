import SwiftData

enum ModelContainerFactory {
    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([TaskItem.self, PlanCompletion.self, PlannerCategory.self, ModuleItem.self, ModuleCategory.self,
            StudyItem.self, StudyRecord.self, StudyNote.self,
            DiaryEntry.self, AITool.self, AIToolCategory.self
        ])
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}
