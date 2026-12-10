import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct AIToolsScreen: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: AIToolsViewModel?

    var body: some View {
        Group {
            if let viewModel { AIToolsView(viewModel: viewModel) } else { ProgressView() }
        }
        .task {
            guard viewModel == nil else { return }
            let model = AIToolsViewModel(repository: AIToolRepository(context: modelContext))
            model.reload()
            viewModel = model
        }
    }
}

/// AI work management: tool list with categories, ratings, visibility, click counts and JSON backup.
/// Fully local (Web: LocalStorage `planner:ai-work-management:v1`, no backend).
struct AIToolsView: View {
    @Bindable var viewModel: AIToolsViewModel
    @Environment(\.openURL) private var openURL
    @State private var editing: AIToolEditTarget?
    @State private var pendingDelete: AITool?
    @State private var isImporting = false
    @State private var exportDocument: StudyBackupDocument?
    @State private var newCategory = ""
    @State private var isAddingCategory = false

    private enum AIToolEditTarget: Identifiable {
        case new
        case edit(AITool)
        var id: String {
            switch self {
            case .new: return "new"
            case .edit(let tool): return tool.toolID
            }
        }
    }

    var body: some View {
        List {
            ForEach(viewModel.visibleTools) { tool in
                toolRow(tool)
            }
        }
        .overlay {
            if viewModel.visibleTools.isEmpty {
                EmptyStateView(title: "没有符合条件的工具", systemImage: "sparkles",
                               message: "调整筛选，或新增一个 AI 工具。",
                               actionTitle: "新增工具", action: { editing = .new })
            }
        }
        .searchable(text: $viewModel.query, prompt: "搜索名称、网址、功能、备注")
        .navigationTitle("AI 工作管理")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { optionsMenu }
            ToolbarItem(placement: .topBarTrailing) {
                Button { editing = .new } label: { Image(systemName: "plus") }
                    .accessibilityLabel("新增工具")
                    .accessibilityIdentifier("addAIToolButton")
            }
        }
        .sheet(item: $editing) { target in
            switch target {
            case .new:
                AIToolEditor(draft: AIToolDraft(), categories: viewModel.categories, isEditing: false) {
                    viewModel.save($0, editing: nil)
                }
            case .edit(let tool):
                AIToolEditor(draft: AIToolDraft(tool: tool), categories: viewModel.categories, isEditing: true) {
                    viewModel.save($0, editing: tool)
                }
            }
        }
        .confirmationDialog("删除这个工具？", isPresented: Binding(isPresent: $pendingDelete),
                            titleVisibility: .visible, presenting: pendingDelete) { tool in
            Button("删除", role: .destructive) { viewModel.delete(tool) }
            Button("取消", role: .cancel) {}
        } message: { tool in
            Text("确定删除「\(tool.shortName)」？")
        }
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.json]) { result in
            if case .success(let url) = result { viewModel.prepareImport(from: url) }
        }
        .fileExporter(isPresented: Binding(isPresent: $exportDocument), document: exportDocument,
                      contentType: .json, defaultFilename: "ai-work-management") { result in
            if case .success = result { viewModel.feedbackMessage = "JSON 备份已导出" }
        }
        .confirmationDialog("导入 AI 工具数据？", isPresented: Binding(isPresent: $viewModel.pendingImport),
                            titleVisibility: .visible, presenting: viewModel.pendingImport) { _ in
            Button("按 ID 合并导入") { viewModel.confirmImport() }
            Button("取消", role: .cancel) { viewModel.pendingImport = nil }
        } message: { incoming in
            Text("文件中不存在的本地工具会保留；相同 ID 的工具会以文件内容更新。新增工具：\(incoming.newCount)，更新工具：\(incoming.updatedCount)。")
        }
        .alert("新增分类", isPresented: $isAddingCategory) {
            TextField("分类名称", text: $newCategory)
            Button("添加") {
                viewModel.addCategory(newCategory)
                newCategory = ""
            }
            Button("取消", role: .cancel) { newCategory = "" }
        }
        .errorAlert($viewModel.errorMessage)
        .feedbackToast($viewModel.feedbackMessage)
        .onAppear { viewModel.reload() }
    }

    private var optionsMenu: some View {
        Menu {
            Picker("排序", selection: $viewModel.sort) {
                ForEach(AIToolSort.allCases) { Text(LocalizedStringKey($0.label)).tag($0) }
            }
            Picker("分类", selection: $viewModel.categoryFilter) {
                Text("全部分类").tag(String?.none)
                ForEach(viewModel.categories, id: \.self) { Text($0).tag(String?.some($0)) }
            }
            Picker("评分", selection: $viewModel.ratingFilter) {
                Text("全部评分").tag(Int?.none)
                ForEach((1...5).reversed(), id: \.self) { Text(String(repeating: "★", count: $0)).tag(Int?.some($0)) }
                Text("未评价").tag(Int?.some(0))
            }
            Toggle("显示已隐藏（\(viewModel.hiddenCount)）", isOn: $viewModel.showHidden)
            Divider()
            Button("新增分类", systemImage: "tag") { isAddingCategory = true }
            Button("导出 JSON", systemImage: "square.and.arrow.up") { exportDocument = viewModel.exportBackup() }
            Button("导入 JSON", systemImage: "square.and.arrow.down") { isImporting = true }
        } label: {
            Image(systemName: "line.3.horizontal.decrease.circle")
        }
        .accessibilityLabel("选项")
    }

    private func toolRow(_ tool: AITool) -> some View {
        Button {
            guard let url = URL(string: tool.url) else { return }
            viewModel.recordClick(tool)
            openURL(url)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(tool.shortName).font(.body.weight(.medium)).foregroundStyle(.primary)
                    if !tool.visible { MetadataChip(text: "已隐藏") }
                    Spacer()
                    Text(tool.rating.map { String(repeating: "★", count: $0) } ?? "未评价")
                        .font(.caption)
                        .foregroundStyle(tool.rating == nil ? .secondary : .orange)
                }
                if !tool.primaryFunction.isEmpty || !tool.fullName.isEmpty {
                    Text([tool.fullName, tool.primaryFunction].filter { !$0.isEmpty }.joined(separator: " · "))
                        .font(.caption).foregroundStyle(.secondary).lineLimit(2)
                }
                HStack(spacing: 6) {
                    MetadataChip(text: tool.category)
                    MetadataChip(text: "语音：\(tool.voiceSupport.label)")
                    MetadataChip(text: "点击 \(tool.clickCount)")
                }
                if !tool.note.isEmpty {
                    Text(tool.note).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                }
            }
        }
        .accessibilityIdentifier("aiTool-\(tool.toolID)")
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button("删除", systemImage: "trash", role: .destructive) { pendingDelete = tool }
            Button(tool.visible ? "隐藏" : "显示", systemImage: tool.visible ? "eye.slash" : "eye") {
                viewModel.toggleVisible(tool)
            }
            .tint(.gray)
            Button("编辑", systemImage: "pencil") { editing = .edit(tool) }.tint(.blue)
        }
        .contextMenu {
            Button("编辑", systemImage: "pencil") { editing = .edit(tool) }
            Button(tool.visible ? "隐藏" : "显示", systemImage: tool.visible ? "eye.slash" : "eye") {
                viewModel.toggleVisible(tool)
            }
            ShareLink(item: tool.url)
            Button("删除", systemImage: "trash", role: .destructive) { pendingDelete = tool }
        }
    }
}

struct AIToolEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State var draft: AIToolDraft
    let categories: [String]
    let isEditing: Bool
    let onSave: (AIToolDraft) -> String?
    @State private var errorText: String?

    private var categoryOptions: [String] {
        categories.contains(draft.category) ? categories : categories + [draft.category]
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("简称", text: $draft.shortName)
                        .accessibilityIdentifier("aiToolNameField")
                    TextField("全称（选填）", text: $draft.fullName)
                    TextField("网址 https://…", text: $draft.url)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("主要功能（选填）", text: $draft.primaryFunction)
                }
                Section {
                    Picker("分类", selection: $draft.category) {
                        ForEach(categoryOptions, id: \.self) { Text($0).tag($0) }
                    }
                    Picker("语音支持", selection: $draft.voiceSupport) {
                        ForEach(VoiceSupport.allCases) { Text(LocalizedStringKey($0.label)).tag($0) }
                    }
                    Picker("评分", selection: $draft.rating) {
                        Text("未评价").tag(Int?.none)
                        ForEach((1...5).reversed(), id: \.self) { Text(String(repeating: "★", count: $0)).tag(Int?.some($0)) }
                    }
                }
                Section("备注") {
                    TextField("备注", text: $draft.note, axis: .vertical).lineLimit(2...6)
                }
                if let errorText {
                    Section { Text(errorText).foregroundStyle(.red) }
                }
            }
            .navigationTitle(LocalizedStringKey(isEditing ? "编辑工具" : "新增工具"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        if let failure = onSave(draft) { errorText = failure } else { dismiss() }
                    }
                }
            }
        }
    }
}
