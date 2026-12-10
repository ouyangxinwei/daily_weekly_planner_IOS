import Foundation

// MARK: - Development diary (Web src/diary/diary.js)

/// Web `cats`.
enum DiaryCategory: String, CaseIterable, Identifiable, Codable, Sendable {
    case tech, invest, language, life, other

    var id: String { rawValue }

    var label: String {
        switch self {
        case .tech: return "技术"
        case .invest: return "投资"
        case .language: return "语言"
        case .life: return "生活"
        case .other: return "其他"
        }
    }
}

enum DiaryRules {
    static let titleMax = 200
    static let maxTags = 5
    static let durationRange = 0...1440

    /// Web `tagList`: split on Chinese / English commas and whitespace, de-duplicate, keep 5.
    static func tags(from text: String) -> [String] {
        var seen: [String] = []
        let separators = CharacterSet(charactersIn: "，,").union(.whitespacesAndNewlines)
        for part in text.components(separatedBy: separators) {
            let tag = part.trimmingCharacters(in: .whitespaces)
            if !tag.isEmpty && !seen.contains(tag) { seen.append(tag) }
        }
        return Array(seen.prefix(maxTags))
    }

    static func validate(title: String, duration: String) throws -> (title: String, duration: Int?) {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { throw AuxiliaryError.message("标题不能为空。") }
        guard clean.count <= titleMax else { throw AuxiliaryError.message("标题最多 \(titleMax) 个字符。") }
        let rawDuration = duration.trimmingCharacters(in: .whitespaces)
        guard !rawDuration.isEmpty else { return (clean, nil) }
        guard let minutes = Int(rawDuration), durationRange.contains(minutes) else {
            throw AuxiliaryError.message("时长请输入 0 到 1440 的整数。")
        }
        return (clean, minutes)
    }
}

// MARK: - AI work management (Web src/ai-management/ai-management-workspace.js, schema 2)

enum VoiceSupport: String, CaseIterable, Identifiable, Codable, Sendable {
    case yes, no, pending

    var id: String { rawValue }

    var label: String {
        switch self {
        case .yes: return "是"
        case .no: return "否"
        case .pending: return "待确认"
        }
    }
}

enum AIToolSort: String, CaseIterable, Identifiable, Sendable {
    case rating, name, clicks, recent

    var id: String { rawValue }

    var label: String {
        switch self {
        case .rating: return "评分"
        case .name: return "名称"
        case .clicks: return "点击次数"
        case .recent: return "最近使用"
        }
    }
}

enum AIToolDefaults {
    static let schemaVersion = 2
    static let backupFormat = "planner-ai-work-management-backup"
    static let categories = ["通用助手", "搜索与研究", "代码开发", "办公与效率", "内容创作", "其他"]
    /// Web `seeds` (id, short name, URL).
    static let seeds: [(id: String, name: String, url: String)] = [
        ("chatgpt", "ChatGPT", "https://chatgpt.com/"),
        ("claude", "Claude", "https://claude.ai/"),
        ("gemini", "Gemini", "https://gemini.google.com/"),
        ("meta-ai", "Meta AI", "https://www.meta.ai/"),
        ("perplexity", "Perplexity", "https://www.perplexity.ai/"),
        ("deepseek", "DeepSeek", "https://chat.deepseek.com/"),
        ("qwen", "Qwen", "https://chat.qwen.ai/"),
        ("workbuddy", "WorkBuddy", "https://www.workbuddy.ai/"),
        ("dola-ai", "Dola AI", "https://www.dola.com/"),
        ("kimi-ai", "Kimi AI", "https://www.kimi.com/")
    ]
}

enum AuxiliaryError: LocalizedError {
    case message(String)

    var errorDescription: String? {
        switch self {
        case .message(let text): return text
        }
    }
}
