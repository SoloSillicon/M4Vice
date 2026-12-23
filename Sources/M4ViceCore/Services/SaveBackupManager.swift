import Foundation

public enum SaveBackupError: LocalizedError, Sendable {
    case savesNotFound(String)
    case gameRunning
    case dittoFailed(String)

    public var errorDescription: String? {
        switch self {
        case .savesNotFound(let p): "Save folder not found at \(p)"
        case .gameRunning: "Cannot restore saves while the game or Wine is running."
        case .dittoFailed(let msg): "Backup operation failed: \(msg)"
        }
    }
}

public enum SaveBackupManager {
    public static var backupFolderURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Documents", isDirectory: true)
            .appendingPathComponent("M4Vice-Backups", isDirectory: true)
    }

    public static let maxAutoBackups = 10

    public static func ensureBackupFolder() throws -> URL {
        let url = backupFolderURL
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    public static func listBackups() -> [BackupItem] {
        let fm = FileManager.default
        let url = backupFolderURL
        guard let items = try? fm.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: [.creationDateKey, .contentModificationDateKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        return items.compactMap { fileURL -> BackupItem? in
            guard fileURL.pathExtension.lowercased() == "zip" else { return nil }
            let vals = try? fileURL.resourceValues(forKeys: [.creationDateKey, .contentModificationDateKey, .fileSizeKey])
            let date = vals?.contentModificationDate ?? vals?.creationDate ?? Date.distantPast
            let size = Int64(vals?.fileSize ?? 0)
            return BackupItem(url: fileURL, fileName: fileURL.lastPathComponent, createdAt: date, sizeBytes: size)
        }.sorted { $0.createdAt > $1.createdAt }
    }

    public static func totalBackupsSizeBytes() -> Int64 {
        listBackups().reduce(0) { $0 + $1.sizeBytes }
    }

    /// Creates a zip backup containing `saves/` and (if present) `settings.ini` using `/usr/bin/ditto`.
    @discardableResult
    public static func createBackup(
        savesPath: String,
        settingsIniPath: String,
        label: String,
        isAuto: Bool = false
    ) throws -> BackupItem {
        let fm = FileManager.default
        guard fm.fileExists(atPath: savesPath) else {
            throw SaveBackupError.savesNotFound(savesPath)
        }
        let backupDir = try ensureBackupFolder()

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let safeLabel = label
            .lowercased()
            .replacingOccurrences(of: " ", with: "-")
            .filter { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }
        let prefix = isAuto ? "auto-" : ""
        let fileName = "\(formatter.string(from: Date()))-\(prefix)\(safeLabel.isEmpty ? "backup" : safeLabel).zip"
        let zipURL = backupDir.appendingPathComponent(fileName)

        // Stage saves + settings.ini in a temporary directory so both are captured cleanly without modifying originals.
        let stageDir = fm.temporaryDirectory.appendingPathComponent("m4vice-backup-\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(at: stageDir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: stageDir) }

        let stagedSaves = stageDir.appendingPathComponent("saves", isDirectory: true)
        try fm.copyItem(at: URL(fileURLWithPath: savesPath), to: stagedSaves)

        if fm.fileExists(atPath: settingsIniPath) {
            try? fm.copyItem(
                at: URL(fileURLWithPath: settingsIniPath),
                to: stageDir.appendingPathComponent("settings.ini")
            )
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        process.arguments = ["-c", "-k", "--sequesterRsrc", "--keepParent", stageDir.path, zipURL.path]
        let errPipe = Pipe()
        process.standardError = errPipe
        process.standardOutput = Pipe()
        try process.run()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            let err = String(data: errPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? "ditto exit \(process.terminationStatus)"
            throw SaveBackupError.dittoFailed(err)
        }

        if isAuto {
            pruneAutoBackups()
        }

        let vals = try? zipURL.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])
        return BackupItem(
            url: zipURL,
            fileName: fileName,
            createdAt: vals?.contentModificationDate ?? Date(),
            sizeBytes: Int64(vals?.fileSize ?? 0)
        )
    }

    public static func pruneAutoBackups(keep: Int = maxAutoBackups) {
        let autos = listBackups().filter { $0.fileName.contains("-auto-") }
        guard autos.count > keep else { return }
        for old in autos.dropFirst(keep) {
            try? FileManager.default.removeItem(at: old.url)
        }
    }

    /// Always creates a safety backup of current saves before restoring.
    public static func restore(
        backup: BackupItem,
        toSavesPath savesPath: String,
        settingsIniPath: String,
        isGameRunning: Bool
    ) throws -> BackupItem {
        if isGameRunning {
            throw SaveBackupError.gameRunning
        }

        let fm = FileManager.default
        let safety = try createBackup(
            savesPath: savesPath,
            settingsIniPath: settingsIniPath,
            label: "pre-restore-safety",
            isAuto: false
        )

        let extractDir = fm.temporaryDirectory.appendingPathComponent("m4vice-restore-\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(at: extractDir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: extractDir) }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        process.arguments = ["-x", "-k", backup.url.path, extractDir.path]
        let errPipe = Pipe()
        process.standardError = errPipe
        process.standardOutput = Pipe()
        try process.run()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            let err = String(data: errPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? "ditto extract failed"
            throw SaveBackupError.dittoFailed(err)
        }

        // Locate extracted saves directory
        let extractedItems = (try? fm.contentsOfDirectory(at: extractDir, includingPropertiesForKeys: nil)) ?? []
        let candidateSaves: URL?
        if let rootFolder = extractedItems.first(where: { $0.hasDirectoryPath }),
           fm.fileExists(atPath: rootFolder.appendingPathComponent("saves").path) {
            candidateSaves = rootFolder.appendingPathComponent("saves")
        } else if fm.fileExists(atPath: extractDir.appendingPathComponent("saves").path) {
            candidateSaves = extractDir.appendingPathComponent("saves")
        } else {
            candidateSaves = nil
        }

        guard let restoredSaves = candidateSaves else {
            throw SaveBackupError.dittoFailed("Archive does not contain a saves/ folder.")
        }

        let targetURL = URL(fileURLWithPath: savesPath)
        if fm.fileExists(atPath: savesPath) {
            try fm.removeItem(at: targetURL)
        }
        try fm.copyItem(at: restoredSaves, to: targetURL)

        return safety
    }
}
