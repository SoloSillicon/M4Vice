import Foundation

public enum HealthCheckStatus: String, Sendable, Equatable {
    case pass = "Pass"
    case warning = "Warning"
    case fail = "Fail"
}

public struct HealthCheckItem: Identifiable, Sendable, Equatable {
    public let id: String
    public let title: String
    public let status: HealthCheckStatus
    public let detail: String
    public let fixSuggestion: String?

    public init(
        id: String,
        title: String,
        status: HealthCheckStatus,
        detail: String,
        fixSuggestion: String? = nil
    ) {
        self.id = id
        self.title = title
        self.status = status
        self.detail = detail
        self.fixSuggestion = fixSuggestion
    }
}

public struct HealthCheckReport: Sendable, Equatable {
    public let items: [HealthCheckItem]
    public let checkedAt: Date

    public var hasFailures: Bool {
        items.contains { $0.status == .fail }
    }

    public var hasWarnings: Bool {
        items.contains { $0.status == .warning }
    }

    public var overallStatus: HealthCheckStatus {
        if hasFailures { return .fail }
        if hasWarnings { return .warning }
        return .pass
    }

    public init(items: [HealthCheckItem], checkedAt: Date = Date()) {
        self.items = items
        self.checkedAt = checkedAt
    }
}

public enum PresetHealthCheckService {
    /// Runs all pre-flight checks off the main thread.
    public static func run(
        config: LaunchConfig,
        supportedFlags: Set<String>,
        backupFolderURL: URL = SaveBackupManager.backupFolderURL,
        settingsIniValues: SettingsIniValues? = nil,
        backendCommit: String? = nil
    ) async -> HealthCheckReport {
        await Task.detached(priority: .userInitiated) {
            runSync(
                config: config,
                supportedFlags: supportedFlags,
                backupFolderURL: backupFolderURL,
                settingsIniValues: settingsIniValues,
                backendCommit: backendCommit
            )
        }.value
    }

    public static func runSync(
        config: LaunchConfig,
        supportedFlags: Set<String>,
        backupFolderURL: URL = SaveBackupManager.backupFolderURL,
        homeDirectory: String = FileManager.default.homeDirectoryForCurrentUser.path,
        settingsIniValues: SettingsIniValues? = nil,
        backendCommit: String? = nil
    ) -> HealthCheckReport {
        let fm = FileManager.default
        var items: [HealthCheckItem] = []

        // 1. Selected game .exe exists and is readable
        let exeDisplay = PathDisplayFormatter.displayPath(config.gameExePath, homeDirectory: homeDirectory)
        if config.gameExePath.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            items.append(HealthCheckItem(
                id: "game-exe",
                title: "Game Executable",
                status: .fail,
                detail: "No executable path configured.",
                fixSuggestion: "Click Choose… on Dashboard or Setup to locate your game_scarlett_master.exe file."
            ))
        } else if !fm.fileExists(atPath: config.gameExePath) {
            items.append(HealthCheckItem(
                id: "game-exe",
                title: "Game Executable",
                status: .fail,
                detail: "File not found: \(exeDisplay)",
                fixSuggestion: "Make sure the game folder is mounted and pick the .exe again."
            ))
        } else if !fm.isReadableFile(atPath: config.gameExePath) {
            items.append(HealthCheckItem(
                id: "game-exe",
                title: "Game Executable",
                status: .fail,
                detail: "File is not readable: \(exeDisplay)",
                fixSuggestion: "Check file permissions or grant access in System Settings > Privacy & Security."
            ))
        } else {
            items.append(HealthCheckItem(
                id: "game-exe",
                title: "Game Executable",
                status: .pass,
                detail: "Readable: \(exeDisplay)"
            ))
        }

        // 2. Active backend folder exists and contains play-logged.sh
        let backendDisplay = PathDisplayFormatter.displayPath(config.winMacRepoPath, homeDirectory: homeDirectory)
        let runnerPath = config.winMacRepoPath + "/tools/macos/play-logged.sh"
        var isDir: ObjCBool = false
        if !fm.fileExists(atPath: config.winMacRepoPath, isDirectory: &isDir) || !isDir.boolValue {
            items.append(HealthCheckItem(
                id: "backend",
                title: "WinMac Backend",
                status: .fail,
                detail: "Folder not found: \(backendDisplay)",
                fixSuggestion: "Select a valid WinMac-M4 or WinMac-16GB folder from the backend switcher."
            ))
        } else if !fm.fileExists(atPath: runnerPath) {
            items.append(HealthCheckItem(
                id: "backend",
                title: "WinMac Backend",
                status: .fail,
                detail: "Missing tools/macos/play-logged.sh inside \(backendDisplay)",
                fixSuggestion: "Choose a complete WinMac checkout that includes tools/macos/play-logged.sh."
            ))
        } else if !fm.isReadableFile(atPath: runnerPath) {
            items.append(HealthCheckItem(
                id: "backend",
                title: "WinMac Backend",
                status: .fail,
                detail: "Runner script is not readable: \(PathDisplayFormatter.displayPath(runnerPath, homeDirectory: homeDirectory))",
                fixSuggestion: "Restore read/execute permissions on tools/macos/play-logged.sh."
            ))
        } else {
            items.append(HealthCheckItem(
                id: "backend",
                title: "WinMac Backend",
                status: .pass,
                detail: "Runner ready in \(backendDisplay)"
            ))
        }

        // 3. Guardrail & hard-blocked flag conflicts
        let env = config.buildEnvironment(supportedFlags: supportedFlags)
        let envDict = Dictionary(uniqueKeysWithValues: env)
        let blockedConflicts = envDict.keys.filter { DiscoveredCapabilities.hardBlockedFlagNames.contains($0) }.sorted()

        if !blockedConflicts.isEmpty {
            items.append(HealthCheckItem(
                id: "guardrails",
                title: "Flag Guardrails",
                status: .fail,
                detail: "Hard-blocked flag(s) detected: \(blockedConflicts.joined(separator: ", "))",
                fixSuggestion: "Click Reset to Safe Defaults on the Dashboard to restore verified safe flags."
            ))
        } else if envDict["WINMAC_DRAIN_BEFORE"] == DiscoveredCapabilities.drainBeforeMeshletHash {
            items.append(HealthCheckItem(
                id: "guardrails",
                title: "Flag Guardrails",
                status: .warning,
                detail: "WINMAC_DRAIN_BEFORE=4fb41636 is active and can heavily reduce FPS.",
                fixSuggestion: "Disable Fix Blinking Distant Trees unless specifically debugging distant foliage."
            ))
        } else if config.useSixteenGBSet && supportedFlags.contains("WINMAC_METAL_GOVERNOR") && envDict["WINMAC_METAL_GOVERNOR"] != "0" {
            items.append(HealthCheckItem(
                id: "guardrails",
                title: "Flag Guardrails",
                status: .warning,
                detail: "WINMAC_METAL_GOVERNOR is not locked to 0.",
                fixSuggestion: "Click Reset to Safe Defaults so 16 GB runs keep WINMAC_METAL_GOVERNOR=0."
            ))
        } else if config.allowExperimentalFlags || envDict["RAYS"] == "compute" || envDict["RAYS"] == "1" || envDict["WINMAC_CONSOLE"] == "series-x" {
            items.append(HealthCheckItem(
                id: "guardrails",
                title: "Flag Guardrails",
                status: .warning,
                detail: "Experimental flags are unlocked for this session.",
                fixSuggestion: "Turn off experimental overrides in Advanced if you hit stutters or crashes."
            ))
        } else {
            items.append(HealthCheckItem(
                id: "guardrails",
                title: "Flag Guardrails",
                status: .pass,
                detail: "No hard-blocked flag conflicts detected."
            ))
        }

        // 4. Backup directory exists or can be created and is writable
        let backupDisplay = PathDisplayFormatter.displayPath(backupFolderURL.path, homeDirectory: homeDirectory)
        do {
            try fm.createDirectory(at: backupFolderURL, withIntermediateDirectories: true)
            let probeURL = backupFolderURL.appendingPathComponent(".m4vice-health-probe-\(UUID().uuidString)")
            let probeData = Data("ok".utf8)
            try probeData.write(to: probeURL, options: .atomic)
            try? fm.removeItem(at: probeURL)
            items.append(HealthCheckItem(
                id: "backups",
                title: "Backup Directory",
                status: .pass,
                detail: "Writable: \(backupDisplay)"
            ))
        } catch {
            items.append(HealthCheckItem(
                id: "backups",
                title: "Backup Directory",
                status: .fail,
                detail: "Not writable: \(backupDisplay)",
                fixSuggestion: "Check folder permissions for ~/Documents/M4Vice-Backups/ in Finder or System Settings."
            ))
        }

        // 5. settings.ini present_filter override check
        let resolvedIni = settingsIniValues ?? (try? SettingsIniManager.read(from: config.settingsIniPath))
        if let ini = resolvedIni {
            let iniFilter = ini.presentFilter.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let presetFilter = config.presentFilter.rawValue.lowercased()
            if !iniFilter.isEmpty && iniFilter != "default" && iniFilter != presetFilter {
                items.append(HealthCheckItem(
                    id: "settings-ini-override",
                    title: "settings.ini Override",
                    status: .warning,
                    detail: "settings.ini sets present_filter = \(iniFilter), silently overriding preset's \(presetFilter).",
                    fixSuggestion: "Click \"Set present_filter = default\" so the active preset controls window scaling."
                ))
            } else {
                items.append(HealthCheckItem(
                    id: "settings-ini-override",
                    title: "settings.ini Override",
                    status: .pass,
                    detail: iniFilter == "default"
                        ? "present_filter = default (preset env var takes effect)."
                        : "settings.ini matches preset (\(presetFilter))."
                ))
            }
        }

        // 6. Legacy WinMac-16GB (c5e5aa9) backend compatibility check
        let backendName = URL(fileURLWithPath: config.winMacRepoPath).lastPathComponent
        let isLegacy16GB = backendName.lowercased() == "winmac-16gb"
            || backendCommit == DiscoveredCapabilities.winMacCommit
            || (!supportedFlags.isEmpty && !supportedFlags.contains("WINMAC_WAIT_FOR_CULL") && supportedFlags.contains("WINMAC_DRAIN_BEFORE"))
        if isLegacy16GB {
            items.append(HealthCheckItem(
                id: "backend-compat",
                title: "Backend Compatibility",
                status: .warning,
                detail: "\(backendName) (\(backendCommit ?? DiscoveredCapabilities.winMacCommit)) ignores WINMAC_OUTPUT (forcing 1920x1080 MetalFX output), queues 5,259 early pipelines, and runs slower than WinMac-M4 (54821e1).",
                fixSuggestion: "Switch to WinMac-M4 (54821e1 · main + PR #546) for verified 720p/936p FPS and WINMAC_WAIT_FOR_CULL support."
            ))
        }

        return HealthCheckReport(items: items)
    }
}
