import SwiftUI
import SwiftData
import UniformTypeIdentifiers

/// Push destinations inside the language-learning workspace.
enum StudyRoute: Hashable {
    case item(String)
    case toeicSet(Int)
    case toeicTest(set: Int, test: Int)
    case toeicPart(set: Int, test: Int, part: Int)
}

/// Creates the view model; pushed from the Modules tab.
struct LanguageStudyScreen: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: LanguageStudyViewModel?

    var body: some View {
        Group {
            if let viewModel {
                LanguageStudyView(viewModel: viewModel)
            } else {
                ProgressView()
            }
        }
        .task {
            guard viewModel == nil else { return }
            let model = LanguageStudyViewModel(repository: StudyRepository(context: modelContext))
            model.reload()
            viewModel = model
        }
    }
}

/// Language-learning workspace (Web 外语学习区 V2.1.0): tabs for home, content, TOEIC,
/// practice, review, records and data management.
struct LanguageStudyView: View {
    @Bindable var viewModel: LanguageStudyViewModel
    @State private var editorTarget: StudyEditorTarget?
    @State private var pendingDelete: StudyItem?
    @State private var isImporting = false
    @State private var exportDocument: StudyBackupDocument?

    var body: some View {
        VStack(spacing: 0) {
            tabBar
            Divider()
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .navigationTitle("外语学习")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    editorTarget = .new
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("新增内容")
                .accessibilityIdentifier("addStudyItemButton")
            }
        }
        .navigationDestination(for: StudyRoute.self) { route in
            destination(route)
        }
        .sheet(item: $editorTarget) { target in
            StudyItemEditor(target: target, viewModel: viewModel)
        }
        .confirmationDialog(
            "删除学习内容？",
            isPresented: Binding(isPresent: $pendingDelete),
            titleVisibility: .visible,
            presenting: pendingDelete
        ) { item in
            Button("删除", role: .destructive) { viewModel.delete(item) }
            Button("取消", role: .cancel) {}
        } message: { item in
            Text("确定删除「\(item.title)」？相关学习记录和笔记会保留。")
        }
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.json]) { result in
            if case .success(let url) = result { viewModel.prepareImport(from: url) }
        }
        .fileExporter(
            isPresented: Binding(isPresent: $exportDocument),
            document: exportDocument,
            contentType: .json,
            defaultFilename: viewModel.exportFileName
        ) { result in
            if case .success = result { viewModel.feedbackMessage = "学习数据备份已导出" }
        }
        .confirmationDialog(
            "导入学习数据？",
            isPresented: Binding(isPresent: $viewModel.pendingImport),
            titleVisibility: .visible,
            presenting: viewModel.pendingImport
        ) { _ in
            Button("导入并替换", role: .destructive) { viewModel.confirmImport() }
            Button("取消", role: .cancel) { viewModel.pendingImport = nil }
        } message: { backup in
            Text("将导入 \(backup.items.count) 条学习内容、\(backup.records.count) 条记录和 \(backup.notes.count) 条笔记，并替换当前工作区数据。")
        }
        .errorAlert($viewModel.errorMessage)
        .feedbackToast($viewModel.feedbackMessage)
        .onAppear { viewModel.reload() }
    }

    // MARK: - Tabs

    private var tabBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(StudyTab.allCases) { tab in
                    Button {
                        viewModel.tab = tab
                        if tab == .practice && viewModel.practiceItem == nil { viewModel.nextPractice() }
                    } label: {
                        Label(LocalizedStringKey(tab.title), systemImage: tab.systemImage)
                            .font(.subheadline)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(
                                viewModel.tab == tab ? Color.accentColor.opacity(0.18) : Color.clear,
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("studyTab-\(tab.rawValue)")
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.tab {
        case .home: homeTab
        case .content: contentTab
        case .toeic: toeicTab
        case .practice: practiceTab
        case .review: reviewTab
        case .records: recordsTab
        case .data: dataTab
        }
    }

    // MARK: Home

    private var homeTab: some View {
        List {
            Section("概况") {
                LabeledContent("学习内容", value: "\(viewModel.items.count)")
                ForEach(StudyStatus.allCases) { status in
                    LabeledContent(LocalizedStringKey(status.label), value: "\(viewModel.count(status))")
                }
            }
            Section("最近学习内容") {
                if viewModel.recentItems.isEmpty {
                    Text("还没有学习内容。")
                        .foregroundStyle(.secondary)
                }
                ForEach(viewModel.recentItems) { item in
                    itemLink(item)
                }
            }
            Section {
                Button("新增内容", systemImage: "plus") { editorTarget = .new }
                Button("开始练习", systemImage: "pencil") {
                    viewModel.tab = .practice
                    viewModel.nextPractice()
                }
            } footer: {
                Text("学习记录累计 \(viewModel.records.count) 条。")
            }
        }
    }

    // MARK: Content

    private var contentTab: some View {
        List {
            ForEach(viewModel.filteredContent) { item in
                itemLink(item)
            }
        }
        .searchable(text: $viewModel.query, prompt: "搜索名称、内容、释义、单元")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { filterMenu }
        }
        .overlay {
            if viewModel.filteredContent.isEmpty {
                if viewModel.items.isEmpty {
                    EmptyStateView(title: "还没有学习内容", systemImage: "character.book.closed",
                                   message: "新增词汇、语法、阅读、听力或练习题。",
                                   actionTitle: "新增内容", action: { editorTarget = .new })
                } else {
                    EmptyStateView(title: "没有符合条件的内容", systemImage: "magnifyingglass",
                                   message: "调整搜索或筛选条件。")
                }
            }
        }
    }

    private var filterMenu: some View {
        Menu {
            Picker("语言", selection: $viewModel.languageFilter) {
                Text("全部语言").tag(String?.none)
                ForEach(StudyLanguage.all, id: \.self) { Text($0).tag(String?.some($0)) }
            }
            Picker("类型", selection: $viewModel.typeFilter) {
                Text("全部类型").tag(StudyType?.none)
                ForEach(StudyType.allCases) { Text(LocalizedStringKey($0.label)).tag(StudyType?.some($0)) }
            }
            Picker("单元", selection: $viewModel.unitFilter) {
                Text("全部单元").tag(String?.none)
                ForEach(viewModel.unitOptions, id: \.self) { Text($0).tag(String?.some($0)) }
                if viewModel.hasItemsWithoutUnit { Text("未分单元").tag(String?.some("")) }
            }
            Picker("状态", selection: $viewModel.statusFilter) {
                Text("全部状态").tag(StudyStatus?.none)
                ForEach(StudyStatus.allCases) { Text(LocalizedStringKey($0.label)).tag(StudyStatus?.some($0)) }
            }
            Picker("排序", selection: $viewModel.sort) {
                ForEach(StudySort.allCases) { Text(LocalizedStringKey($0.label)).tag($0) }
            }
        } label: {
            Image(systemName: viewModel.isFiltering
                  ? "line.3.horizontal.decrease.circle.fill"
                  : "line.3.horizontal.decrease.circle")
        }
        .accessibilityLabel("筛选与排序")
    }

    // MARK: TOEIC

    private var toeicTab: some View {
        List {
            if viewModel.toeicSets.isEmpty {
                Text("还没有托业题。导入包含 exam 字段（或 toeic-sNN-tN-ptN-qNNN 编号）的备份后在这里按套、Test、Part 浏览。")
                    .foregroundStyle(.secondary)
            }
            ForEach(viewModel.toeicSets, id: \.self) { set in
                NavigationLink(value: StudyRoute.toeicSet(set)) {
                    Label("第 \(set) 套", systemImage: "books.vertical")
                }
            }
        }
    }

    // MARK: Practice

    @ViewBuilder
    private var practiceTab: some View {
        if let item = viewModel.practiceItem {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("从未掌握的内容中抽取，需要复习的内容优先。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    StudyBodyView(item: item, viewModel: viewModel)
                    Button("下一题 →") { viewModel.nextPractice() }
                        .buttonStyle(.bordered)
                        .accessibilityIdentifier("nextPracticeButton")
                }
                .padding()
                .frame(maxWidth: 760, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .id(item.itemID)
        } else {
            EmptyStateView(
                title: viewModel.items.isEmpty ? "请先新增学习内容" : "所有内容都已标记掌握",
                systemImage: "checkmark.seal",
                message: "新增内容后即可开始练习。",
                actionTitle: "新增内容",
                action: { editorTarget = .new }
            )
        }
    }

    // MARK: Review / records

    private var reviewTab: some View {
        List {
            Section {
                ForEach(viewModel.reviewItems) { item in
                    itemLink(item)
                }
            } footer: {
                Text("集中复习标记为需要复习的内容，共 \(viewModel.reviewItems.count) 条。")
            }
        }
        .overlay {
            if viewModel.reviewItems.isEmpty {
                EmptyStateView(title: "没有需要复习的内容", systemImage: "checkmark.circle", message: "标记为“需要复习”的内容会出现在这里。")
            }
        }
    }

    private var recordsTab: some View {
        List(viewModel.records) { record in
            VStack(alignment: .leading, spacing: 2) {
                Text(record.title)
                Text([record.language,
                      record.typeRaw.flatMap(StudyType.init(rawValue:))?.label ?? "",
                      "\(record.action?.label ?? record.actionRaw) → \(record.status.label)",
                      record.at.formatted(date: .abbreviated, time: .shortened)]
                    .filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .overlay {
            if viewModel.records.isEmpty {
                EmptyStateView(title: "还没有学习记录", systemImage: "clock", message: "每次学习操作及操作后的状态会记录在这里。")
            }
        }
    }

    // MARK: Data management

    private var dataTab: some View {
        List {
            Section {
                Button("导出学习数据", systemImage: "square.and.arrow.up") {
                    exportDocument = viewModel.exportBackup()
                }
                .accessibilityIdentifier("exportStudyDataButton")
                Button("导入学习数据", systemImage: "square.and.arrow.down") { isImporting = true }
                    .accessibilityIdentifier("importStudyDataButton")
            } footer: {
                Text("与 Web 外语学习区的备份格式兼容（V1、V2 JSON，最大 5 MB）。导入会在确认后替换当前工作区数据。")
            }
            Section("存储") {
                LabeledContent("位置", value: "本机 SwiftData（独立于计划与工作区模块）")
                LabeledContent("内容 / 记录 / 笔记", value: "\(viewModel.items.count) / \(viewModel.records.count) / \(viewModel.noteCount)")
                LabeledContent("版本", value: "V\(StudyLimits.workspaceVersion) · schemaVersion \(StudyLimits.schemaVersion)")
                LabeledContent("云同步", value: "不参与")
            }
        }
    }

    // MARK: - Shared pieces

    private func itemLink(_ item: StudyItem) -> some View {
        NavigationLink(value: StudyRoute.item(item.itemID)) {
            StudyItemRow(item: item)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button("删除", systemImage: "trash", role: .destructive) { pendingDelete = item }
            Button("编辑", systemImage: "pencil") { editorTarget = .edit(item) }
                .tint(.blue)
        }
        .contextMenu {
            Button("编辑", systemImage: "pencil") { editorTarget = .edit(item) }
            Button("删除", systemImage: "trash", role: .destructive) { pendingDelete = item }
        }
    }

    @ViewBuilder
    private func destination(_ route: StudyRoute) -> some View {
        switch route {
        case .item(let id):
            if let item = viewModel.item(withID: id) {
                StudyItemDetailView(
                    item: item,
                    viewModel: viewModel,
                    onEdit: { editorTarget = .edit(item) },
                    onDelete: { pendingDelete = item }
                )
            } else {
                EmptyStateView(title: "内容已删除", systemImage: "trash", message: "这条学习内容已不存在。")
            }
        case .toeicSet(let set):
            List(viewModel.toeicTests(set: set), id: \.self) { test in
                NavigationLink(value: StudyRoute.toeicTest(set: set, test: test)) { Text("Test \(test)") }
            }
            .navigationTitle("第 \(set) 套")
        case .toeicTest(let set, let test):
            List(viewModel.toeicParts(set: set, test: test), id: \.self) { part in
                NavigationLink(value: StudyRoute.toeicPart(set: set, test: test, part: part)) {
                    LabeledContent("Part \(part) · \(StudyExam.partNames[part] ?? "")",
                                   value: viewModel.progressText(viewModel.toeicItems(set: set, test: test, part: part)))
                }
            }
            .navigationTitle("第 \(set) 套 · Test \(test)")
        case .toeicPart(let set, let test, let part):
            ToeicPartView(set: set, test: test, part: part, viewModel: viewModel)
        }
    }
}

/// JSON document used by `fileExporter`.
struct StudyBackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
