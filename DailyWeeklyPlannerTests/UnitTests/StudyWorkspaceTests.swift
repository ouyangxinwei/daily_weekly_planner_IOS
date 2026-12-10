import XCTest
import SwiftData
@testable import DailyWeeklyPlanner

/// Written during the speed-first phase; not executed yet.
@MainActor
final class StudyWorkspaceTests: XCTestCase {
    func testExamDerivedFromWebID() {
        let exam = StudyExam.normalize(nil, id: "toeic-s06-t1-pt3-q044")
        XCTAssertEqual(exam?.set, 6)
        XCTAssertEqual(exam?.part, 3)
        XCTAssertEqual(exam?.groupStart, 44)
        XCTAssertEqual(exam?.groupEnd, 46)
        XCTAssertNil(StudyExam.normalize(nil, id: "plain-id"))
    }

    func testCorrectLetterRules() {
        XCTAssertEqual(StudyText.correctLetter("C"), "C")
        XCTAssertEqual(StudyText.correctLetter("C) on the desk"), "C")
        XCTAssertNil(StudyText.correctLetter("A man is walking"))
    }

    func testSplitPrompt() {
        let parts = StudyText.splitPrompt("【原文】Hello there【题目】Who is speaking?")
        XCTAssertEqual(parts.script, "Hello there")
        XCTAssertEqual(parts.question, "Who is speaking?")
    }

    func testImportV1BackupDerivesLastStudied() throws {
        let json = """
        {"schemaVersion":1,"items":[{"id":"a","title":"apple","status":"mistake"}],
         "records":[{"itemId":"a","result":"mistake","at":"2026-12-01T10:00:00.000Z"}]}
        """
        let backup = try StudyBackup.parse(Data(json.utf8))
        XCTAssertEqual(backup.items.first?.status, StudyStatus.review.rawValue)
        XCTAssertEqual(backup.records.first?.action, StudyAction.review.rawValue)
        XCTAssertNotNil(backup.items.first?.lastStudiedAt)
    }

    func testImportRejectsOtherModule() {
        let json = #"{"moduleType":"planner","schemaVersion":2,"items":[],"records":[]}"#
        XCTAssertThrowsError(try StudyBackup.parse(Data(json.utf8)))
    }

    func testRecordActionAndExportRoundTrip() throws {
        let container = try ModelContainerFactory.makeContainer(inMemory: true)
        let repository = StudyRepository(context: container.mainContext)
        var draft = StudyItemDraft()
        draft.title = "run"
        let item = try repository.save(draft, editing: nil)
        try repository.record(.master, on: item)
        XCTAssertEqual(item.status, .mastered)
        XCTAssertEqual(try repository.records().count, 1)

        let backup = try StudyBackup.parse(try repository.exportJSON())
        XCTAssertEqual(backup.items.count, 1)
        XCTAssertEqual(backup.items.first?.status, StudyStatus.mastered.rawValue)
        XCTAssertEqual(backup.records.count, 1)
    }
}
