import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct SettingsScreen: View {
    @Environment(\.modelContext) private var modelContext
    var onDataChanged: () -> Void = {}
    @State private var viewModel: SettingsViewModel?

    var body: some View {
        Group {
            if let viewModel { SettingsView(viewModel: viewModel) } else { ProgressView() }
        }
        .task {
            guard viewModel == nil else { return }
            let model = SettingsViewModel(service: BackupService(context: modelContext))
            model.onDataChanged = onDataChanged
            model.reloadCounts()
            viewModel = model
        }
    }
}

/// App settings (roadmap 10.1–10.2) and local data management (10.3–10.8).
struct SettingsView: View {
    @Bindable var viewModel: SettingsViewModel
    @AppStorage(SettingsKeys.language) private var languageRaw = ""
    @AppStorage(SettingsKeys.appearance) private var appearanceRaw = AppearanceMode.system.rawValue
    @AppStorage(SettingsKeys.defaultTab) private var defaultTabRaw = DefaultTab.last.rawValue
    @State private var exportDocument: StudyBackupDocument?
    @State private var isImporting = false

    private var language: Binding<AppLanguage> {
        Binding(
            get: { AppLanguage(rawValue: languageRaw) ?? .systemDefault },
            set: { languageRaw = $0.rawValue }
        )
    }

    var body: some View {
        Form {
            Section("General") {
                Picker("Language", selection: language) {
                    ForEach(AppLanguage.allCases) { Text(LocalizedStringKey($0.displayName)).tag($0) }
                }
                Picker("Appearance", selection: $appearanceRaw) {
                    ForEach(AppearanceMode.allCases) { Text(LocalizedStringKey($0.label)).tag($0.rawValue) }
                }
                Picker("Open On Launch", selection: $defaultTabRaw) {
                    ForEach(DefaultTab.allCases) { Text(LocalizedStringKey($0.label)).tag($0.rawValue) }
                }
            }

            Section {
                Button("导出整体备份", systemImage: "square.and.arrow.up") {
                    exportDocument = viewModel.exportDocument()
                }
                .accessibilityIdentifier("exportFullBackupButton")
                Button("导入备份…", systemImage: "square.and.arrow.down") { isImporting = true }
                    .accessibilityIdentifier("importBackupButton")
                NavigationLink {
                    LocalDataView(viewModel: viewModel)
                } label: {
                    LabeledContent { Text("\(viewModel.totalLocalRecords) 条") } label: { Text("本机数据") }
                }
            } header: {
                Text("Data")
            } footer: {
                Text("整体备份与 Web「整体导出」格式兼容（计划和六个工作区），另含语言学习、AI 工作管理和开发日记。导入前会显示预览，并可选择合并或覆盖。")
            }

            Section("About") {
                LabeledContent("Version", value: BackupService.appVersion)
                LabeledContent("存储", value: "仅本机（云同步未接入）")
            }
        }
        .navigationTitle("Settings")
        .fileExporter(isPresented: Binding(isPresent: $exportDocument), document: exportDocument,
                      contentType: .json, defaultFilename: BackupService.exportFileName) { result in
            switch result {
            case .success: viewModel.feedbackMessage = "整体备份已导出"
            case .failure(let error): viewModel.errorMessage = error.localizedDescription
            }
        }
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.json]) { result in
            switch result {
            case .success(let url): viewModel.prepareImport(from: url)
            case .failure(let error): viewModel.errorMessage = error.localizedDescription
            }
        }
        .sheet(isPresented: Binding(isPresent: $viewModel.preview)) {
            ImportPreviewSheet(viewModel: viewModel)
        }
        .errorAlert($viewModel.errorMessage)
        .feedbackToast($viewModel.feedbackMessage)
        .onAppear { viewModel.reloadCounts() }
    }
}

/// Import preview with per-section counts, id conflicts and merge / replace choice (10.5, 10.6).
struct ImportPreviewSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: SettingsViewModel
    @State private var errorText: String?
    @State private var confirmReplace = false

    var body: some View {
        NavigationStack {
            Form {
                if let preview = viewModel.preview {
                    Section("文件") {
                        LabeledContent("来源", value: preview.source)
                        if let version = preview.appVersion { LabeledContent("版本", value: version) }
                        if let date = preview.exportedAt {
                            LabeledContent("导出时间", value: date.formatted(date: .abbreviated, time: .shortened))
                        }
                    }
                    Section {
                        ForEach(preview.sections) { item in
                            Toggle(isOn: selection(item.section)) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(LocalizedStringKey(item.section.label))
                                    Text("文件 \(item.recordCount) 条 · 本机 \(item.localCount) 条 · 同 ID \(item.conflictCount) 条")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    } header: {
                        Text("导入哪些部分")
                    } footer: {
                        Text("未选择的部分、以及文件里没有的部分，本机数据保持不变。")
                    }
                    Section {
                        Picker("方式", selection: $viewModel.importMode) {
                            ForEach(ImportMode.allCases) { Text(LocalizedStringKey($0.label)).tag($0) }
                        }
                        .pickerStyle(.inline)
                        .labelsHidden()
                    } header: {
                        Text("导入方式")
                    } footer: {
                        Text(viewModel.importMode == .replace
                             ? "覆盖会先删除所选部分在本机的全部记录，再写入文件内容。建议先导出整体备份。"
                             : "同 ID 的记录以文件内容更新；本机独有的记录保留。语言学习部分始终整体覆盖。")
                    }
                    if let errorText {
                        Section { Text(errorText).foregroundStyle(.red) }
                    }
                }
            }
            .navigationTitle("导入预览")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { viewModel.preview = nil; dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("导入") {
                        if viewModel.importMode == .replace { confirmReplace = true } else { run() }
                    }
                    .disabled(viewModel.selectedSections.isEmpty)
                    .accessibilityIdentifier("confirmImportButton")
                }
            }
            .confirmationDialog("覆盖所选部分的本机数据？", isPresented: $confirmReplace, titleVisibility: .visible) {
                Button("覆盖并导入", role: .destructive) { run() }
                Button("取消", role: .cancel) {}
            } message: {
                Text("将删除：" + viewModel.selectedSections.sorted { $0.rawValue < $1.rawValue }.map(\.label).joined(separator: "、") + "。此操作无法撤销。")
            }
        }
        .interactiveDismissDisabled()
    }

    private func selection(_ section: BackupSection) -> Binding<Bool> {
        Binding(
            get: { viewModel.selectedSections.contains(section) },
            set: { isOn in
                if isOn { viewModel.selectedSections.insert(section) } else { viewModel.selectedSections.remove(section) }
            }
        )
    }

    private func run() {
        if let failure = viewModel.confirmImport() { errorText = failure } else { dismiss() }
    }
}

/// Local record counts and data clearing with confirmation (10.8).
struct LocalDataView: View {
    @Bindable var viewModel: SettingsViewModel
    @State private var selected: Set<BackupSection> = []
    @State private var confirmClear = false
    @State private var confirmText = ""
    @State private var confirmAll = false

    private static let confirmWord = "删除"

    var body: some View {
        Form {
            Section {
                ForEach(BackupSection.allCases) { section in
                    Toggle(isOn: Binding(
                        get: { selected.contains(section) },
                        set: { if $0 { selected.insert(section) } else { selected.remove(section) } }
                    )) {
                        LabeledContent { Text("\(viewModel.localCounts[section] ?? 0) 条") } label: { Text(LocalizedStringKey(section.label)) }
                    }
                }
            } header: {
                Text("选择要清除的部分")
            } footer: {
                Text("清除只影响本机，且无法撤销。建议先在设置中导出整体备份。AI 工作管理清除后，下次打开会恢复默认工具列表。")
            }
            Section {
                Button("清除所选数据", role: .destructive) { confirmClear = true }
                    .disabled(selected.isEmpty)
                Button("清除全部本机数据", role: .destructive) {
                    confirmText = ""
                    confirmAll = true
                }
            }
        }
        .navigationTitle("本机数据")
        .confirmationDialog("清除所选部分？", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("清除", role: .destructive) {
                viewModel.clear(selected)
                selected = []
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("将永久删除本机的：" + selected.sorted { $0.rawValue < $1.rawValue }.map(\.label).joined(separator: "、") + "。")
        }
        .alert("清除全部本机数据", isPresented: $confirmAll) {
            TextField("输入「\(Self.confirmWord)」确认", text: $confirmText)
            Button("清除全部", role: .destructive) {
                guard confirmText == Self.confirmWord else {
                    viewModel.errorMessage = "确认文字不正确，未清除任何数据。"
                    return
                }
                viewModel.clear(Set(BackupSection.allCases))
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("计划、六个工作区、语言学习、AI 工作管理和开发日记都会从本机删除，无法撤销。")
        }
        .onAppear { viewModel.reloadCounts() }
    }
}
