import SwiftUI
import SwiftData

struct DiaryScreen: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: DiaryViewModel?

    var body: some View {
        Group {
            if let viewModel { DiaryView(viewModel: viewModel) } else { ProgressView() }
        }
        .task {
            guard viewModel == nil else { return }
            let model = DiaryViewModel(repository: DiaryRepository(context: modelContext))
            model.reload()
            viewModel = model
        }
    }
}

/// Development diary: week / day browsing, keyword + category search, simple weekly review.
/// Local only on iOS for now; Web keeps diary entries in Supabase.
struct DiaryView: View {
    @Bindable var viewModel: DiaryViewModel
    @State private var editing: DiaryEditTarget?
    @State private var pendingDelete: DiaryEntry?

    private enum DiaryEditTarget: Identifiable {
        case new
        case edit(DiaryEntry)
        var id: String {
            switch self {
            case .new: return "new"
            case .edit(let entry): return entry.id.uuidString
            }
        }
    }

    var body: some View {
        List {
            if !viewModel.isSearching {
                Section {
                    Picker("视图", selection: $viewModel.mode) {
                        ForEach(DiaryMode.allCases) { Text(LocalizedStringKey($0.rawValue)).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    HStack {
                        Button { viewModel.move(-1) } label: { Image(systemName: "chevron.left") }
                            .accessibilityLabel("上一段")
                        Spacer()
                        Text(viewModel.title).font(.headline)
                        Spacer()
                        Button { viewModel.move(1) } label: { Image(systemName: "chevron.right") }
                            .accessibilityLabel("下一段")
                    }
                    .buttonStyle(.borderless)
                }
                if viewModel.mode == .week && !viewModel.entries.isEmpty {
                    Section("本周回顾") {
                        LabeledContent { Text("\(viewModel.entries.count) 篇") } label: { Text("日记") }
                        LabeledContent { Text("\(viewModel.totalMinutes) 分钟") } label: { Text("时长") }
                        ForEach(viewModel.categoryCounts, id: \.category) { item in
                            LabeledContent(LocalizedStringKey(item.category.label), value: "\(item.count)")
                        }
                    }
                }
            }
            ForEach(viewModel.groupedEntries, id: \.dayKey) { group in
                Section(viewModel.dayTitle(group.dayKey)) {
                    ForEach(group.entries) { entry in
                        entryRow(entry)
                    }
                }
            }
        }
        .overlay {
            if viewModel.entries.isEmpty {
                EmptyStateView(
                    title: viewModel.isSearching ? "没有找到符合条件的日记" : "这段时间还没有日记",
                    systemImage: "book.pages",
                    message: "记录开发过程、学习和想法。",
                    actionTitle: "记一笔",
                    action: { editing = .new }
                )
            }
        }
        .searchable(text: $viewModel.keyword, prompt: "关键词（标题、内容、标签）")
        .navigationTitle("开发日记")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("分类", selection: $viewModel.categoryFilter) {
                        Text("全部分类").tag(DiaryCategory?.none)
                        ForEach(DiaryCategory.allCases) { Text(LocalizedStringKey($0.label)).tag(DiaryCategory?.some($0)) }
                    }
                    Button("回到今天", systemImage: "calendar") { viewModel.goToToday() }
                } label: {
                    Image(systemName: viewModel.categoryFilter == nil
                          ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
                }
                .accessibilityLabel("筛选")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { editing = .new } label: { Image(systemName: "square.and.pencil") }
                    .accessibilityLabel("记一笔")
                    .accessibilityIdentifier("addDiaryEntryButton")
            }
        }
        .sheet(item: $editing) { target in
            switch target {
            case .new:
                DiaryEditor(draft: viewModel.newDraft(), isEditing: false) { viewModel.save($0, editing: nil) }
            case .edit(let entry):
                DiaryEditor(draft: DiaryDraft(entry: entry), isEditing: true) { viewModel.save($0, editing: entry) }
            }
        }
        .confirmationDialog("删除这篇日记？", isPresented: Binding(isPresent: $pendingDelete),
                            titleVisibility: .visible, presenting: pendingDelete) { entry in
            Button("删除", role: .destructive) { viewModel.delete(entry) }
            Button("取消", role: .cancel) {}
        }
        .errorAlert($viewModel.errorMessage)
        .feedbackToast($viewModel.feedbackMessage)
        .onAppear { viewModel.reload() }
    }

    private func entryRow(_ entry: DiaryEntry) -> some View {
        DisclosureGroup {
            if entry.content.isEmpty {
                Text("（无内容）").foregroundStyle(.secondary)
            } else {
                Text(entry.content).textSelection(.enabled)
            }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.title).font(.body.weight(.medium))
                HStack(spacing: 6) {
                    MetadataChip(text: entry.category.label)
                    if let minutes = entry.durationMinutes { MetadataChip(text: "\(minutes) 分钟") }
                    ForEach(entry.tags, id: \.self) { MetadataChip(text: "#\($0)") }
                }
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button("删除", systemImage: "trash", role: .destructive) { pendingDelete = entry }
            Button("编辑", systemImage: "pencil") { editing = .edit(entry) }.tint(.blue)
        }
        .contextMenu {
            Button("编辑", systemImage: "pencil") { editing = .edit(entry) }
            Button("删除", systemImage: "trash", role: .destructive) { pendingDelete = entry }
        }
    }
}

struct DiaryEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State var draft: DiaryDraft
    let isEditing: Bool
    let onSave: (DiaryDraft) -> String?
    @State private var errorText: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("日期", selection: $draft.date, displayedComponents: .date)
                    TextField("标题（最多 \(DiaryRules.titleMax) 字）", text: $draft.title)
                        .accessibilityIdentifier("diaryTitleField")
                    Picker("分类", selection: $draft.category) {
                        ForEach(DiaryCategory.allCases) { Text(LocalizedStringKey($0.label)).tag($0) }
                    }
                    TextField("标签（逗号或空格分隔，最多 5 个）", text: $draft.tagsText)
                    TextField("时长（分钟，选填）", text: $draft.durationText)
                        .keyboardType(.numberPad)
                }
                Section("内容") {
                    TextField("内容", text: $draft.content, axis: .vertical)
                        .lineLimit(5...20)
                }
                if let errorText {
                    Section { Text(errorText).foregroundStyle(.red) }
                }
            }
            .navigationTitle(LocalizedStringKey(isEditing ? "编辑日记" : "记一笔"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        if let failure = onSave(draft) { errorText = failure } else { dismiss() }
                    }
                    .accessibilityIdentifier("saveDiaryButton")
                }
            }
        }
    }
}
