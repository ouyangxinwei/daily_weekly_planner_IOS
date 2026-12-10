import Foundation

// Language-learning workspace rules, mirroring Web `src/language-learning/language-workspace.js` (V2.1.0, schemaVersion 2).
// Independent from the planner modules; no Supabase.

enum StudyLimits {
    static let title = 160
    static let language = 30
    static let category = 60
    static let unit = 60
    static let level = 30
    static let note = 3000
    static let importBytes = 5 * 1024 * 1024
    static let schemaVersion = 2
    static let workspaceVersion = "2.1.0"
}

enum StudyLanguage {
    static let all = ["英语", "日语", "德语", "俄语", "其他"]
    static let fallback = "其他"
}

enum StudyType: String, CaseIterable, Identifiable, Codable, Sendable {
    case vocabulary, grammar, reading, listening, question, other

    var id: String { rawValue }

    var label: String {
        switch self {
        case .vocabulary: return "词汇"
        case .grammar: return "语法"
        case .reading: return "阅读"
        case .listening: return "听力"
        case .question: return "练习题"
        case .other: return "其他"
        }
    }

    /// Section titles on the detail page (Web `TYPE_LABELS`).
    var promptLabel: String {
        switch self {
        case .vocabulary: return "单词 / 词组"
        case .grammar: return "知识点"
        case .reading: return "原文"
        case .listening: return "听力原文"
        case .question: return "题干"
        case .other: return "内容"
        }
    }

    var answerLabel: String {
        switch self {
        case .vocabulary: return "释义"
        case .grammar: return "说明"
        case .reading, .listening: return "翻译 / 答案"
        case .question: return "答案"
        case .other: return "答案 / 释义"
        }
    }
}

enum StudyStatus: String, CaseIterable, Identifiable, Codable, Sendable {
    case notStarted = "not_started"
    case learning
    case completed
    case review
    case mastered

    var id: String { rawValue }

    var label: String {
        switch self {
        case .notStarted: return "未学习"
        case .learning: return "学习中"
        case .completed: return "已完成"
        case .review: return "需要复习"
        case .mastered: return "已掌握"
        }
    }

    /// V1 status values (`new`, `mistake`, `mastered`).
    static func parse(_ raw: String?) -> StudyStatus {
        guard let raw else { return .notStarted }
        if let status = StudyStatus(rawValue: raw) { return status }
        switch raw {
        case "mistake": return .review
        default: return .notStarted
        }
    }
}

enum StudyAction: String, CaseIterable, Identifiable, Codable, Sendable {
    case start, complete, review, master, relearn

    var id: String { rawValue }

    var label: String {
        switch self {
        case .start: return "开始学习"
        case .complete: return "完成本次学习"
        case .review: return "标记为需要复习"
        case .master: return "标记为已掌握"
        case .relearn: return "重新学习"
        }
    }

    var resultingStatus: StudyStatus {
        switch self {
        case .start, .relearn: return .learning
        case .complete: return .completed
        case .review: return .review
        case .master: return .mastered
        }
    }

    /// Actions offered for an item in `status` (Web `statusActions`).
    /// Opening a not-started item records `start` automatically (Web `ensureStarted`).
    static func available(for status: StudyStatus) -> [StudyAction] {
        status == .mastered ? [.relearn] : [.complete, .review, .master]
    }
}

enum StudySort: String, CaseIterable, Identifiable, Sendable {
    case studied, updated, created, title

    var id: String { rawValue }

    var label: String {
        switch self {
        case .studied: return "最近学习"
        case .updated: return "最近更新"
        case .created: return "创建时间"
        case .title: return "名称"
        }
    }
}

/// TOEIC position of a question item (Web `exam`).
struct StudyExam: Codable, Equatable, Hashable, Sendable {
    var set: Int
    var test: Int
    var part: Int
    var number: Int
    var groupStart: Int?
    var groupEnd: Int?

    static let partNames = [1: "照片题", 2: "应答题", 3: "对话", 4: "独白"]
    static let pageSize = [1: 6, 2: 5]
    static let groupBase = [3: 32, 4: 71]

    /// Web `normalizeExam`: uses the explicit exam object, or derives it from ids like `toeic-s06-t1-pt3-q044`.
    static func normalize(_ exam: StudyExam?, id: String) -> StudyExam? {
        var result: StudyExam
        if let exam {
            result = exam
        } else {
            let pattern = #"^toeic-s(\d+)-t(\d+)-pt(\d)-q(\d+)$"#
            guard let regex = try? NSRegularExpression(pattern: pattern),
                  let match = regex.firstMatch(in: id, range: NSRange(id.startIndex..., in: id)),
                  match.numberOfRanges == 5
            else { return nil }
            let values = (1...4).compactMap { index -> Int? in
                guard let range = Range(match.range(at: index), in: id) else { return nil }
                return Int(id[range])
            }
            guard values.count == 4 else { return nil }
            result = StudyExam(set: values[0], test: values[1], part: values[2], number: values[3])
        }
        guard result.set > 0, result.test > 0, partNames[result.part] != nil, result.number > 0 else { return nil }
        if result.part >= 3 {
            let base = groupBase[result.part] ?? 0
            let start = (result.groupStart ?? 0) > 0
                ? result.groupStart!
                : base + Int((Double(result.number - base) / 3).rounded(.down)) * 3
            let end = (result.groupEnd ?? 0) > 0 ? result.groupEnd! : start + 2
            guard result.number >= start, result.number <= end else { return nil }
            result.groupStart = start
            result.groupEnd = end
        } else {
            result.groupStart = nil
            result.groupEnd = nil
        }
        return result
    }
}

enum StudyText {
    static let scriptMark = "【原文】"
    static let questionMark = "【题目】"
    static let letters = ["A", "B", "C", "D"]

    /// Splits TOEIC prompts of the form `【原文】…【题目】…`.
    static func splitPrompt(_ prompt: String) -> (script: String, question: String) {
        guard prompt.hasPrefix(scriptMark), let range = prompt.range(of: questionMark),
              range.lowerBound > prompt.startIndex
        else { return ("", prompt) }
        let script = prompt[prompt.index(prompt.startIndex, offsetBy: scriptMark.count)..<range.lowerBound]
        let question = prompt[range.upperBound...]
        return (script.trimmingCharacters(in: .whitespacesAndNewlines), question.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    struct Option: Hashable {
        let letter: String
        let text: String
        let isMissing: Bool
    }

    /// Web `parseOptions`: "C) text" → letter C; otherwise A–D by position.
    static func parseOptions(_ options: [String]) -> [Option] {
        options.enumerated().map { index, raw in
            var letter = index < letters.count ? letters[index] : ""
            var text = raw
            if raw.count >= 2, let first = raw.first, letters.contains(String(first)),
               raw[raw.index(after: raw.startIndex)] == ")" {
                letter = String(first)
                text = String(raw.dropFirst(2)).trimmingCharacters(in: .whitespaces)
            }
            return Option(letter: letter, text: text, isMissing: text.hasPrefix("[待补充"))
        }
    }

    /// Web `correctLetter`: answer must start with A–D followed by end or punctuation.
    static func correctLetter(_ answer: String) -> String? {
        let trimmed = answer.trimmingCharacters(in: .whitespaces)
        guard let first = trimmed.first, letters.contains(String(first)) else { return nil }
        let rest = trimmed.dropFirst().trimmingCharacters(in: .whitespaces)
        guard let next = rest.first else { return String(first) }
        return ").．。:：、,，".contains(next) ? String(first) : nil
    }
}
