import XCTest
import SwiftData
@testable import DailyWeeklyPlanner

/// Written during the speed-first phase; not executed yet.
@MainActor
final class BackupServiceTests: XCTestCase {
    func testNonUUIDWebIDsMapToStableUUID() {
        XCTAssertEqual(BackupService.uuid(for: "plan-1"), BackupService.uuid(for: "plan-1"))
        XCTAssertNotEqual(BackupService.uuid(for: "plan-1"), BackupService.uuid(for: "plan-2"))
        let real = UUID()
        XCTAssertEqual(BackupService.uuid(for: real.uuidString.lowercased()), real)
    }

    func testExportThenReplaceImportRoundTrip() throws {
        let container = try ModelContainerFactory.makeContainer(inMemory: true)
        let context = container.mainContext
        let plan = TaskItem(title: "Read", period: .weekly, category: "学习", priority: 3)
        context.insert(plan)
        context.insert(PlanCompletion(planID: plan.id, period: .weekly, periodKey: "2026-12-07"))
        context.insert(ModuleItem(module: .work, title: "Meeting", category: "会议"))
        try context.save()

        let service = BackupService(context: context)
        let data = try service.exportJSON()
        try service.clear(Set(BackupSection.allCases))
        XCTAssertEqual(try service.localCount(.plan), 0)

        let preview = try service.parse(data)
        XCTAssertEqual(preview.source, "iOS")
        XCTAssertEqual(preview.sections.first { $0.section == .plan }?.recordCount, 1)
        try service.apply(preview, sections: [.plan, .work], mode: .replace)

        let plans = try context.fetch(FetchDescriptor<TaskItem>())
        XCTAssertEqual(plans.first?.id, plan.id)
        XCTAssertEqual(plans.first?.periodRaw, PlanPeriod.weekly.rawValue)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<PlanCompletion>()), 1)
        XCTAssertEqual(try service.localCount(.work), 1)
    }

    func testWebSingleModuleBackupMergesWithoutTouchingOtherSections() throws {
        let container = try ModelContainerFactory.makeContainer(inMemory: true)
        let context = container.mainContext
        context.insert(ModuleItem(module: .memo, title: "Keep me", category: "其他"))
        try context.save()
        let json = """
        {"schemaVersion":1,"categories":["学习"],"completions":{"web-1|daily|2026-12-10":true},
         "plans":[{"id":"web-1","title":"Web plan","period":"daily","category":"学习","priority":2}],"trash":[]}
        """
        let service = BackupService(context: context)
        let preview = try service.parse(Data(json.utf8))
        XCTAssertEqual(preview.source, "Web")
        XCTAssertEqual(preview.sections.map(\.section), [.plan])
        try service.apply(preview, sections: [.plan], mode: .merge)
        try service.apply(try service.parse(Data(json.utf8)), sections: [.plan], mode: .merge)

        XCTAssertEqual(try service.localCount(.plan), 1, "re-import updates in place")
        XCTAssertEqual(try service.localCount(.memo), 1)
        let key = PlannerCalendar.completionKey(planID: BackupService.uuid(for: "web-1"), period: .daily, periodKey: "2026-12-10")
        XCTAssertEqual(try context.fetch(FetchDescriptor<PlanCompletion>()).map(\.key), [key])
    }

    func testRejectsUnknownFile() throws {
        let container = try ModelContainerFactory.makeContainer(inMemory: true)
        let service = BackupService(context: container.mainContext)
        XCTAssertThrowsError(try service.parse(Data(#"{"hello":1}"#.utf8)))
        XCTAssertThrowsError(try service.parse(Data("not json".utf8)))
    }
}
