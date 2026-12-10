import SwiftUI

enum StudyEditorTarget: Identifiable {
    case new
    case edit(StudyItem)

    var id: String {
        switch self {
        case .new: return "new"
        case .edit(let item): return item.itemID
        }
    }
}

// MARK: - Row

struct StudyItemRow: View {
    let item: StudyItem

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(item.title)
                    .lineLimit(1)
                Spacer()
                StudyStatusBadge(status: item.status)
            }
            if !item.preview.isEmpty {
                Text(item.preview)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            HStack(spacing: 6) {
                MetadataChip(text: item.language)
                MetadataChip(text: item.type.label)
                if !item.unit.isEmpty { MetadataChip(text: item.unit) }
                if !item.level.isEmpty { MetadataChip(text: item.level) }
            }
        }
        .accessibilityIdentifier("studyItem-\(item.itemID)")
    }
}

struct StudyStatusBadge: View {
    let status: StudyStatus

    private var color: Color {
        switch status {
        case .notStarted: return .gray
        case .learning: return .blue
        case .completed: return .teal
        case .review: return .orange
        case .mastered: return .green
        }
    }

    var body: some View {
        Text(LocalizedStringKey(status.label))
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(color.opacity(0.15), in: Capsule())
            .foregroundStyle(color)
    }
}

// MARK: - Study body (detail + practice)

/// Prompt, options / TOEIC question, revealable answer and status actions (Web `studyBody`).
struct StudyBodyView: View {
    let item: StudyItem
    let viewModel: LanguageStudyViewModel
    @State private var revealAnswer = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text([item.language, item.type.label, item.unit].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                StudyStatusBadge(status: item.status)
            }
            Text(item.title)
                .font(.title3.weight(.semibold))
                .textSelection(.enabled)

            if item.exam != nil {
                ToeicQuestionView(item: item, viewModel: viewModel)
            } else {
                standardBody
            }

            actions
        }
    }

    private var standardBody: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(item.type.promptLabel)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(item.prompt.isEmpty ? "（尚未填写学习内容）" : item.prompt)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10))
            if !item.options.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(item.options, id: \.self) { Text($0) }
                }
            }
            if revealAnswer {
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.type.answerLabel).font(.caption.weight(.semibold))
                    Text(item.answer.isEmpty ? "尚未填写" : item.answer).textSelection(.enabled)
                    if !item.notes.isEmpty {
                        Text("解析").font(.caption.weight(.semibold))
                        Text(item.notes).textSelection(.enabled)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(Color.accentColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
            }
            Button(revealAnswer ? "隐藏\(item.type.answerLabel)" : "显示\(item.type.answerLabel)") {
                withAnimation { revealAnswer.toggle() }
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("revealAnswerButton")
        }
    }

    private var actions: some View {
        ViewThatFits {
            HStack { actionButtons }
            VStack(alignment: .leading) { actionButtons }
        }
    }

    @ViewBuilder
    private var actionButtons: some View {
        ForEach(StudyAction.available(for: item.status)) { action in
            if action == .master {
                Button(LocalizedStringKey(action.label)) { viewModel.act(action, on: item) }
                    .buttonStyle(.borderedProminent)
            } else {
                Button(LocalizedStringKey(action.label)) { viewModel.act(action, on: item) }
                    .buttonStyle(.bordered)
            }
        }
    }
}

/// TOEIC question: collapsible script and selectable A–D options with correctness (Web `toeicQuestion`).
struct ToeicQuestionView: View {
    let item: StudyItem
    let viewModel: LanguageStudyViewModel
    @State private var showScript = false
    @State private var showAnswer = false

    var body: some View {
        let parts = StudyText.splitPrompt(item.prompt)
        let correct = item.correctLetter
        VStack(alignment: .leading, spacing: 8) {
            if let exam = item.exam {
                Text("第 \(exam.set) 套 · Test \(exam.test) · Part \(exam.part) · Q\(exam.number)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if !parts.script.isEmpty {
                DisclosureGroup("原文", isExpanded: $showScript) {
                    Text(parts.script)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            if !parts.question.isEmpty {
                Text(parts.question).textSelection(.enabled)
            }
            ForEach(StudyText.parseOptions(item.options), id: \.self) { option in
                let picked = item.pick == option.letter
                let isRight = correct == option.letter
                Button {
                    viewModel.pick(option.letter, for: item)
                } label: {
                    HStack(alignment: .top) {
                        Text(option.letter).bold()
                        Text(option.isMissing ? "（选项待补充）" : option.text)
                            .foregroundStyle(option.isMissing ? .secondary : .primary)
                        Spacer()
                        if item.pick != nil && (picked || isRight) && correct != nil {
                            Image(systemName: isRight ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .foregroundStyle(isRight ? .green : .red)
                        }
                    }
                    .padding(10)
                    .background(
                        picked ? Color.accentColor.opacity(0.15) : Color.secondary.opacity(0.08),
                        in: RoundedRectangle(cornerRadius: 8)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("toeicOption-\(item.itemID)-\(option.letter)")
            }
            if item.pick != nil, correct == nil {
                Text("该题未提供可判定的答案字母。").font(.caption).foregroundStyle(.secondary)
            }
            DisclosureGroup("查看答案", isExpanded: $showAnswer) {
                Text(item.answer.isEmpty ? "尚未填写" : item.answer).textSelection(.enabled)
                if !item.notes.isEmpty {
                    Text(item.notes).font(.callout).foregroundStyle(.secondary).textSelection(.enabled)
                }
            }
        }
    }
}

/// One TOEIC part, paged like the Web (Part 1–2 fixed size, Part 3–4 by question group).
struct ToeicPartView: View {
    let set: Int
    let test: Int
    let part: Int
    let viewModel: LanguageStudyViewModel
    @State private var pageIndex = 0

    var body: some View {
        let pages = viewModel.toeicPages(set: set, test: test, part: part)
        let index = min(pageIndex, max(pages.count - 1, 0))
        let items = pages.isEmpty ? [] : pages[index].itemIDs.compactMap(viewModel.item(withID:))
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text(viewModel.progressText(viewModel.toeicItems(set: set, test: test, part: part)))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(items) { item in
                    ToeicQuestionView(item: item, viewModel: viewModel)
                    Divider()
                }
            }
            .padding()
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Part \(part) · \(pages.isEmpty ? "" : pages[index].label)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .bottomBar) {
                Button("上一页", systemImage: "chevron.left") { pageIndex = max(index - 1, 0) }
                    .disabled(index == 0)
                Spacer()
                Text(pages.isEmpty ? "" : "\(index + 1) / \(pages.count)").font(.caption)
                Spacer()
                Button("下一页", systemImage: "chevron.right") { pageIndex = min(index + 1, pages.count - 1) }
                    .disabled(index >= pages.count - 1)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("清除本页作答") { viewModel.clearPicks(items) }
                    .disabled(!items.contains { $0.pick != nil })
            }
        }
    }
}

// MARK: - Detail

struct StudyItemDetailView: View {
    let item: StudyItem
    let viewModel: LanguageStudyViewModel
    let onEdit: () -> Void
    let onDelete: () -> Void
    @State private var newNote = ""
    @State private var editingNote: StudyNote?
    @State private var editText = ""

    var body: some View {
        List {
            Section {
                StudyBodyView(item: item, viewModel: viewModel)
            }
            Section("信息") {
                LabeledContent("分类", value: item.category)
                if !item.level.isEmpty { LabeledContent("等级", value: item.level) }
                if let last = item.lastStudiedAt {
                    LabeledContent("最近学习", value: last.formatted(date: .abbreviated, time: .shortened))
                }
                LabeledContent("更新", value: item.updatedAt.formatted(date: .abbreviated, time: .shortened))
            }
            Section("笔记") {
                ForEach(viewModel.notes(for: item)) { note in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(note.text).textSelection(.enabled)
                        Text(note.updatedAt.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .swipeActions {
                        Button("删除", role: .destructive) { viewModel.deleteNote(note) }
                        Button("编辑") {
                            editText = note.text
                            editingNote = note
                        }
                        .tint(.blue)
                    }
                }
                TextField("添加笔记（最多 \(StudyLimits.note) 字）", text: $newNote, axis: .vertical)
                    .lineLimit(1...6)
                    .accessibilityIdentifier("newStudyNoteField")
                Button("添加笔记") {
                    if viewModel.addNote(newNote, to: item) { newNote = "" }
                }
                .disabled(newNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button("编辑", action: onEdit)
                Button("删除", systemImage: "trash", role: .destructive, action: onDelete)
            }
        }
        .alert("编辑笔记", isPresented: Binding(isPresent: $editingNote)) {
            TextField("笔记", text: $editText, axis: .vertical)
            Button("保存") {
                if let note = editingNote { _ = viewModel.updateNote(note, text: editText) }
                editingNote = nil
            }
            Button("取消", role: .cancel) { editingNote = nil }
        }
        .onAppear { viewModel.ensureStarted(item) }
    }
}

// MARK: - Editor

struct StudyItemEditor: View {
    @Environment(\.dismiss) private var dismiss
    let target: StudyEditorTarget
    let viewModel: LanguageStudyViewModel
    @State private var draft = StudyItemDraft()
    @State private var errorText: String?
    @State private var loaded = false

    private var editingItem: StudyItem? {
        if case .edit(let item) = target { return item }
        return nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("名称", text: $draft.title)
                        .accessibilityIdentifier("studyTitleField")
                    Picker("语言", selection: $draft.language) {
                        ForEach(languageOptions, id: \.self) { Text($0).tag($0) }
                    }
                    Picker("类型", selection: $draft.type) {
                        ForEach(StudyType.allCases) { Text(LocalizedStringKey($0.label)).tag($0) }
                    }
                    TextField("学习单元（选填）", text: $draft.unit)
                    TextField("等级（选填）", text: $draft.level)
                    TextField("分类（默认 未分类）", text: $draft.category)
                }
                Section(draft.type.promptLabel) {
                    TextField(draft.type.promptLabel, text: $draft.prompt, axis: .vertical)
                        .lineLimit(3...12)
                }
                Section {
                    TextField("每行一个选项，例如 A) …", text: $draft.optionsText, axis: .vertical)
                        .lineLimit(2...8)
                } header: {
                    Text("选项（选填）")
                }
                Section(draft.type.answerLabel) {
                    TextField(draft.type.answerLabel, text: $draft.answer, axis: .vertical)
                        .lineLimit(2...10)
                }
                Section("解析（选填）") {
                    TextField("解析", text: $draft.notes, axis: .vertical)
                        .lineLimit(2...10)
                }
                if let errorText {
                    Section { Text(errorText).foregroundStyle(.red) }
                }
            }
            .navigationTitle(editingItem == nil ? "新增学习内容" : "编辑学习内容")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        if let failure = viewModel.save(draft, editing: editingItem) {
                            errorText = failure
                        } else {
                            dismiss()
                        }
                    }
                    .disabled(draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityIdentifier("saveStudyItemButton")
                }
            }
            .onAppear {
                guard !loaded else { return }
                loaded = true
                if let editingItem { draft = StudyItemDraft(item: editingItem) }
            }
        }
    }

    private var languageOptions: [String] {
        StudyLanguage.all.contains(draft.language) ? StudyLanguage.all : StudyLanguage.all + [draft.language]
    }
}
