import Foundation
import Observation

@MainActor
@Observable
final class SettingsViewModel {
    var errorMessage: String?
    var feedbackMessage: String?
    var preview: BackupPreview?
    var selectedSections: Set<BackupSection> = []
    var importMode: ImportMode = .merge
    private(set) var localCounts: [BackupSection: Int] = [:]

    /// Called after import or clearing so open screens reload.
    var onDataChanged: (() -> Void)?

    private let service: BackupService

    init(service: BackupService) {
        self.service = service
    }

    var totalLocalRecords: Int { localCounts.values.reduce(0, +) }

    func reloadCounts() {
        do {
            var counts: [BackupSection: Int] = [:]
            for section in BackupSection.allCases { counts[section] = try service.localCount(section) }
            localCounts = counts
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func exportDocument() -> StudyBackupDocument? {
        do {
            return StudyBackupDocument(data: try service.exportJSON())
        } catch {
            errorMessage = "整体备份导出失败；未生成不完整文件。\(error.localizedDescription)"
            return nil
        }
    }

    func prepareImport(from url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            // Check the size before reading the whole file into memory (10.7).
            let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            guard size <= BackupService.maxBytes else {
                throw AuxiliaryError.message("备份文件超过 \(BackupService.maxBytes / 1024 / 1024) MB，无法导入。")
            }
            let parsed = try service.parse(try Data(contentsOf: url))
            guard !parsed.sections.isEmpty else { throw AuxiliaryError.message("备份文件中没有可导入的数据。") }
            selectedSections = Set(parsed.sections.map(\.section))
            importMode = .merge
            preview = parsed
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            errorMessage = "找不到所选文件，可能已被移动或尚未下载到本机。"
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Returns nil on success, otherwise the error text for the preview sheet.
    func confirmImport() -> String? {
        guard let preview else { return nil }
        guard !selectedSections.isEmpty else { return "请至少选择一个要导入的部分。" }
        do {
            try service.apply(preview, sections: selectedSections, mode: importMode)
            self.preview = nil
            reloadCounts()
            onDataChanged?()
            feedbackMessage = "备份已导入"
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    func clear(_ sections: Set<BackupSection>) {
        guard !sections.isEmpty else { return }
        do {
            try service.clear(sections)
            reloadCounts()
            onDataChanged?()
            feedbackMessage = "已清除 \(sections.count) 个部分的本机数据"
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
