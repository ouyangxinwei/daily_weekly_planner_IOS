import Foundation
import SwiftData

/// Learning content item (Web `items[]`). `itemID` keeps Web string ids such as `toeic-s06-t1-pt3-q044`.
@Model
final class StudyItem {
    @Attribute(.unique) var itemID: String
    var title: String
    var language: String
    var typeRaw: String
    var category: String
    var unit: String
    var level: String
    var prompt: String
    var answer: String
    var options: [String]
    var notes: String
    var statusRaw: String
    var lastStudiedAt: Date?
    var createdAt: Date
    var updatedAt: Date
    var examSet: Int?
    var examTest: Int?
    var examPart: Int?
    var examNumber: Int?
    var examGroupStart: Int?
    var examGroupEnd: Int?
    /// Selected TOEIC option (Web `settings.toeic.picks[id]`).
    var pick: String?
    var syncState: String = "pending"

    init(
        itemID: String = UUID().uuidString.lowercased(),
        title: String,
        language: String = StudyLanguage.all[0],
        type: StudyType = .vocabulary,
        category: String = "未分类",
        unit: String = "",
        level: String = "",
        prompt: String = "",
        answer: String = "",
        options: [String] = [],
        notes: String = "",
        status: StudyStatus = .notStarted,
        lastStudiedAt: Date? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now,
        exam: StudyExam? = nil
    ) {
        self.itemID = itemID
        self.title = title
        self.language = language
        self.typeRaw = type.rawValue
        self.category = category
        self.unit = unit
        self.level = level
        self.prompt = prompt
        self.answer = answer
        self.options = options
        self.notes = notes
        self.statusRaw = status.rawValue
        self.lastStudiedAt = lastStudiedAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.exam = exam
    }

    var type: StudyType {
        get { StudyType(rawValue: typeRaw) ?? .other }
        set { typeRaw = newValue.rawValue }
    }

    var status: StudyStatus {
        get { StudyStatus.parse(statusRaw) }
        set { statusRaw = newValue.rawValue }
    }

    var exam: StudyExam? {
        get {
            guard let examSet, let examTest, let examPart, let examNumber else { return nil }
            return StudyExam(set: examSet, test: examTest, part: examPart, number: examNumber,
                             groupStart: examGroupStart, groupEnd: examGroupEnd)
        }
        set {
            examSet = newValue?.set
            examTest = newValue?.test
            examPart = newValue?.part
            examNumber = newValue?.number
            examGroupStart = newValue?.groupStart
            examGroupEnd = newValue?.groupEnd
        }
    }

    var correctLetter: String? { StudyText.correctLetter(answer) }

    /// Card preview text (Web `cardPreview`).
    var preview: String {
        let question = exam != nil ? StudyText.splitPrompt(prompt).question : ""
        if !question.isEmpty { return question }
        return prompt.isEmpty ? answer : prompt
    }
}

/// One study action (Web `records[]`). Kept when the item is deleted.
@Model
final class StudyRecord {
    @Attribute(.unique) var recordID: String
    var itemID: String
    var title: String
    var language: String
    var typeRaw: String?
    var actionRaw: String
    var statusRaw: String
    var at: Date

    init(recordID: String = UUID().uuidString.lowercased(), item: StudyItem, action: StudyAction, at: Date = .now) {
        self.recordID = recordID
        self.itemID = item.itemID
        self.title = item.title
        self.language = item.language
        self.typeRaw = item.typeRaw
        self.actionRaw = action.rawValue
        self.statusRaw = action.resultingStatus.rawValue
        self.at = at
    }

    init(recordID: String, itemID: String, title: String, language: String, typeRaw: String?,
         actionRaw: String, statusRaw: String, at: Date) {
        self.recordID = recordID
        self.itemID = itemID
        self.title = title
        self.language = language
        self.typeRaw = typeRaw
        self.actionRaw = actionRaw
        self.statusRaw = statusRaw
        self.at = at
    }

    var action: StudyAction? { StudyAction(rawValue: actionRaw) }
    var status: StudyStatus { StudyStatus.parse(statusRaw) }
}

/// Personal note on an item (Web `notes[]`, ≤3000 characters). Kept when the item is deleted.
@Model
final class StudyNote {
    @Attribute(.unique) var noteID: String
    var itemID: String
    var text: String
    var createdAt: Date
    var updatedAt: Date

    init(noteID: String = UUID().uuidString.lowercased(), itemID: String, text: String,
         createdAt: Date = .now, updatedAt: Date = .now) {
        self.noteID = noteID
        self.itemID = itemID
        self.text = text
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
