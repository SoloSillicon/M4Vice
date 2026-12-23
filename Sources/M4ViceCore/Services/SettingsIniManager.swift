import Foundation

public enum SettingsIniError: LocalizedError, Sendable {
    case fileNotFound(String)
    case gameRunning
    case invalidValue(key: String, value: String)

    public var errorDescription: String? {
        switch self {
        case .fileNotFound(let path): "settings.ini not found at \(path)"
        case .gameRunning: "Cannot modify settings.ini while the game or Wine is running."
        case .invalidValue(let key, let value): "Invalid value '\(value)' for settings.ini key '\(key)'."
        }
    }
}

public struct SettingsIniManager: Sendable {
    public static let allowedValues: [String: Set<String>] = [
        "upscaler": ["default", "temporal", "spatial", "bilinear"],
        "frame_generation": ["default", "off", "on"],
        "frame_generation_cleanup": ["default", "off", "on"],
        "present_filter": ["default", "nearest", "linear", "metalfx"],
        "frame_counter": ["default", "off", "on"],
        "mouse_speed": ["default", "0.5x", "0.75x", "1x", "1.25x", "1.5x", "2x", "3x"]
    ]

    public static let sectionForKey: [String: String] = [
        "upscaler": "picture",
        "frame_generation": "picture",
        "frame_generation_cleanup": "picture",
        "present_filter": "picture",
        "frame_counter": "picture",
        "mouse_speed": "controls"
    ]

    public static func parse(text: String) -> SettingsIniValues {
        var values = SettingsIniValues()
        for rawLine in text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            let trimmed = rawLine.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty || trimmed.hasPrefix(";") || trimmed.hasPrefix("#") || trimmed.hasPrefix("[") {
                continue
            }
            guard let eq = trimmed.firstIndex(of: "=") else { continue }
            let key = trimmed[..<eq].trimmingCharacters(in: .whitespaces).lowercased()
            let afterEq = trimmed[trimmed.index(after: eq)...]
            let noComment = afterEq.split(whereSeparator: { $0 == ";" || $0 == "#" }).first.map(String.init) ?? String(afterEq)
            let value = noComment.trimmingCharacters(in: .whitespaces).lowercased()

            switch key {
            case "upscaler": values.upscaler = value
            case "frame_generation": values.frameGeneration = value
            case "frame_generation_cleanup": values.frameGenerationCleanup = value
            case "present_filter": values.presentFilter = value
            case "frame_counter": values.frameCounter = value
            case "mouse_speed": values.mouseSpeed = value
            default: break
            }
        }
        return values
    }

    public static func read(from path: String) throws -> SettingsIniValues {
        let url = URL(fileURLWithPath: path)
        guard FileManager.default.fileExists(atPath: path) else {
            throw SettingsIniError.fileNotFound(path)
        }
        let text = try String(contentsOf: url, encoding: .utf8)
        return parse(text: text)
    }

    public static func diff(old: SettingsIniValues, new: SettingsIniValues) -> [(key: String, oldValue: String, newValue: String)] {
        let pairs: [(String, String, String)] = [
            ("upscaler", old.upscaler, new.upscaler),
            ("frame_generation", old.frameGeneration, new.frameGeneration),
            ("frame_generation_cleanup", old.frameGenerationCleanup, new.frameGenerationCleanup),
            ("present_filter", old.presentFilter, new.presentFilter),
            ("frame_counter", old.frameCounter, new.frameCounter),
            ("mouse_speed", old.mouseSpeed, new.mouseSpeed)
        ]
        return pairs.compactMap { key, oldV, newV in
            oldV.lowercased() == newV.lowercased() ? nil : (key, oldV, newV)
        }
    }

    /// Updates the given keys in place while preserving all comments, blank lines, and unknown keys.
    public static func apply(values: SettingsIniValues, to text: String) throws -> String {
        let updates: [(String, String)] = [
            ("upscaler", values.upscaler),
            ("frame_generation", values.frameGeneration),
            ("frame_generation_cleanup", values.frameGenerationCleanup),
            ("present_filter", values.presentFilter),
            ("frame_counter", values.frameCounter),
            ("mouse_speed", values.mouseSpeed)
        ]

        for (key, value) in updates {
            let normalized = value.lowercased()
            if let allowed = allowedValues[key], !allowed.contains(normalized) {
                throw SettingsIniError.invalidValue(key: key, value: value)
            }
        }

        var lines = text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).map(String.init)
        // Drop a trailing empty element caused by a final newline so we don't double-newline.
        if text.hasSuffix("\n") && lines.last == "" {
            lines.removeLast()
        }

        func entryKey(_ line: String) -> String? {
            let t = line.trimmingCharacters(in: .whitespaces)
            if t.isEmpty || t.hasPrefix(";") || t.hasPrefix("#") || t.hasPrefix("[") {
                return nil
            }
            guard let eq = t.firstIndex(of: "=") else { return nil }
            return t[..<eq].trimmingCharacters(in: .whitespaces).lowercased()
        }

        for (key, value) in updates {
            let replacement = "\(key) = \(value)"
            if let idx = lines.lastIndex(where: { entryKey($0) == key }) {
                lines[idx] = replacement
                continue
            }
            let sectionName = sectionForKey[key] ?? "picture"
            let header = "[\(sectionName)]"
            if let start = lines.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces).lowercased() == header }) {
                let end = lines[(start + 1)...].firstIndex(where: { $0.trimmingCharacters(in: .whitespaces).hasPrefix("[") }) ?? lines.endIndex
                var insertAt = start + 1
                for i in (start + 1)..<end where entryKey(lines[i]) != nil {
                    insertAt = i + 1
                }
                lines.insert(replacement, at: insertAt)
            } else {
                if !lines.isEmpty && !lines.last!.trimmingCharacters(in: .whitespaces).isEmpty {
                    lines.append("")
                }
                lines.append(header)
                lines.append(replacement)
            }
        }

        return lines.joined(separator: "\n") + "\n"
    }

    public static func defaultTemplate() -> String {
        """
        ; WinMac's settings for this title: the native Metal backend's picture options and the mouse.
        [picture]
        upscaler = default
        frame_generation = default
        frame_generation_cleanup = default
        present_filter = default
        frame_counter = default

        [controls]
        mouse_speed = default
        """
    }

    /// Creates a timestamped backup and writes updated settings.ini atomically.
    @discardableResult
    public static func writeAtomically(
        values: SettingsIniValues,
        to path: String,
        backupDirectory: URL? = nil,
        isGameRunning: Bool
    ) throws -> URL? {
        if isGameRunning {
            throw SettingsIniError.gameRunning
        }

        let fm = FileManager.default
        let targetURL = URL(fileURLWithPath: path)
        let dir = targetURL.deletingLastPathComponent()
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)

        var backupURL: URL?
        let existingText: String
        if fm.fileExists(atPath: path) {
            existingText = try String(contentsOf: targetURL, encoding: .utf8)
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = "yyyyMMdd-HHmmss-SSS"
            let backupDir = backupDirectory ?? dir
            try fm.createDirectory(at: backupDir, withIntermediateDirectories: true)
            let dest = backupDir.appendingPathComponent("settings.ini.\(formatter.string(from: Date())).bak")
            try fm.copyItem(at: targetURL, to: dest)
            backupURL = dest
        } else {
            existingText = defaultTemplate()
        }

        let updated = try apply(values: values, to: existingText)
        let tempURL = dir.appendingPathComponent(".settings.ini.tmp.\(UUID().uuidString)")
        guard let data = updated.data(using: .utf8) else {
            throw SettingsIniError.invalidValue(key: "encoding", value: "utf8")
        }
        try data.write(to: tempURL, options: .atomic)
        if fm.fileExists(atPath: path) {
            _ = try fm.replaceItemAt(targetURL, withItemAt: tempURL)
        } else {
            try fm.moveItem(at: tempURL, to: targetURL)
        }
        return backupURL
    }
}
