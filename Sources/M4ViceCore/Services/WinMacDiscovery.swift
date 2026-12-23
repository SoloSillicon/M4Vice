import Foundation

public enum WinMacDiscovery {
    private struct PixelRushLibrary: Decodable {
        struct Game: Decodable {
            let path: String?
            let saves: String?
        }
        let engine: String?
        let games: [Game]?
    }

    public static func preferredDefaultRepoPath() -> String {
        let fm = FileManager.default
        if fm.fileExists(atPath: DiscoveredCapabilities.defaultM4RepoPath) {
            return DiscoveredCapabilities.defaultM4RepoPath
        }
        return DiscoveredCapabilities.winMacRepoPath
    }

    public static func defaultBackendProfiles(additional: [BackendProfile] = []) -> [BackendProfile] {
        var profiles: [BackendProfile] = []
        let fm = FileManager.default
        if fm.fileExists(atPath: DiscoveredCapabilities.defaultM4RepoPath) {
            profiles.append(BackendProfile(
                name: "WinMac-M4 (54821e1 · main + PR #546)",
                path: DiscoveredCapabilities.defaultM4RepoPath
            ))
        }
        profiles.append(BackendProfile(
            name: "WinMac-16GB (Dhwaj1108 c5e5aa9)",
            path: DiscoveredCapabilities.winMacRepoPath
        ))
        if fm.fileExists(atPath: DiscoveredCapabilities.defaultUpstreamRepoPath) {
            profiles.append(BackendProfile(
                name: "WinMac-Upstream (sahib453)",
                path: DiscoveredCapabilities.defaultUpstreamRepoPath
            ))
        }
        var seen = Set(profiles.map(\.path))
        for item in additional where !item.path.isEmpty && seen.insert(item.path).inserted {
            profiles.append(item)
        }
        return profiles
    }

    /// Reads the commit/tag label of a WinMac backend (read-only).
    public static func readCommitLabel(repoPath: String) -> String {
        let fm = FileManager.default
        guard fm.fileExists(atPath: repoPath) else { return "missing" }

        // Check git describe first (strictly read-only)
        if fm.fileExists(atPath: repoPath + "/.git") {
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/usr/bin/git")
            proc.arguments = ["-C", repoPath, "describe", "--tags", "--always"]
            let pipe = Pipe()
            proc.standardOutput = pipe
            proc.standardError = Pipe()
            if (try? proc.run()) != nil {
                proc.waitUntilExit()
                if proc.terminationStatus == 0,
                   let out = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
                    .trimmingCharacters(in: .whitespacesAndNewlines),
                   !out.isEmpty {
                    return out
                }
            }
        }
        return URL(fileURLWithPath: repoPath).lastPathComponent
    }

    /// Scans a backend directory (strictly read-only) to determine which known flags actually exist.
    public static func scanSupportedFlags(repoPath: String) -> Set<String> {
        let fm = FileManager.default
        guard fm.fileExists(atPath: repoPath) else {
            return []
        }

        // Fast path: git grep across repo source/scripts (strictly read-only).
        // Avoid `\b` because macOS BSD `git grep -E` does not treat `\b` as a word boundary.
        // Instead, extract full identifier tokens with relevant prefixes and match exact names in Swift.
        if fm.fileExists(atPath: repoPath + "/.git") {
            var found = Set<String>()
            let candidates = Set(DiscoveredCapabilities.allKnownControllableFlags + ["useResidencySet"])
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/usr/bin/git")
            proc.arguments = ["-C", repoPath, "grep", "-hoE", "(WINMAC_|PIXELRUSH_|RAYS|useResidencySet)[A-Za-z0-9_]*", "--", "crates", "apps", "tools"]
            let pipe = Pipe()
            proc.standardOutput = pipe
            proc.standardError = Pipe()
            if (try? proc.run()) != nil {
                // Read stdout to EOF before waitUntilExit() so large git grep output can never deadlock the 64 KB pipe buffer.
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                proc.waitUntilExit()
                if let out = String(data: data, encoding: .utf8), !out.isEmpty {
                    for line in out.split(whereSeparator: \.isNewline) {
                        let token = line.trimmingCharacters(in: .whitespaces)
                        if candidates.contains(token) {
                            found.insert(token)
                        }
                    }
                    // play-logged.sh / play-main-mac.sh always handle RAYS & WINMAC_GAME_EXE when present
                    if fm.fileExists(atPath: repoPath + "/tools/macos/play-logged.sh") {
                        found.insert("WINMAC_GAME_EXE")
                        found.insert("RAYS")
                    }
                    return found
                }
            }
        }

        // Non-git fallback (e.g., extracted prebuilt release archive): inspect scripts & binaries safely
        var found = Set<String>()
        let candidatePaths = [
            repoPath + "/tools/macos/play-logged.sh",
            repoPath + "/tools/macos/play-main-mac.sh",
            repoPath + "/tools/macos/repro-native.sh",
            repoPath + "/tools/macos/metal-bridge.sh",
            repoPath + "/tools/macos/winmac.sh"
        ]
        var combined = ""
        for p in candidatePaths {
            if let text = try? String(contentsOfFile: p, encoding: .utf8) {
                combined.append(text)
                combined.append("\n")
            }
        }
        if !combined.isEmpty {
            for key in DiscoveredCapabilities.allKnownControllableFlags {
                if combined.contains(key) {
                    found.insert(key)
                }
            }
        }
        // If it looks like a prebuilt release without source, expose the standard base set conservatively.
        if found.isEmpty {
            let base: Set<String> = [
                "WINMAC_SET", "WINMAC_CONSOLE", "RAYS", "WINMAC_OUTPUT",
                "WINMAC_GAME_EXE", "WINMAC_GAME_DIR", "WINMAC_DRAW_SCALE",
                "WINMAC_CROWD_DENSITY", "WINMAC_TRAFFIC_DENSITY",
                "WINMAC_METAL_RETINA", "WINMAC_METALFX_FG", "WINMAC_METALFX_FG_CLEAN",
                "WINMAC_FIDELITYFX_METALFX", "WINMAC_METAL_PRESENT_FILTER",
                "WINMAC_METAL_FPS_OVERLAY", "WINMAC_METAL_HITCH_MS",
                "WINMAC_METAL_RESIDENCY_DETACH", "WINMAC_METAL_RESIDENCY_KEEP",
                "WINMAC_METAL_TARGET_EVICT", "WINMAC_METAL_ALIAS_SHARE",
                "WINMAC_METAL_TEX_MIP_DROP", "WINMAC_KEYS"
            ]
            found = base
        }
        return found
    }

    public static func detectSavesAndIni(for repoPath: String) -> (savesPath: String, settingsIniPath: String, usesUpstreamShared: Bool) {
        let fm = FileManager.default
        let prefixData = repoPath + "/target/wineprefix-play/drive_c/users/crossover/AppData/Local/winmac/data/7952987A"
        let prefixSaves = prefixData + "/saves"
        let prefixIni = prefixData + "/settings.ini"

        if fm.fileExists(atPath: prefixSaves) || fm.fileExists(atPath: prefixIni) {
            return (prefixSaves, prefixIni, false)
        }

        let sharedSaves = DiscoveredCapabilities.upstreamSharedSavesPath
        let sharedTitleSaves = sharedSaves + "/7952987A/saves"
        let sharedTitleIni = sharedSaves + "/7952987A/settings.ini"
        if fm.fileExists(atPath: sharedTitleSaves) || fm.fileExists(atPath: sharedTitleIni) {
            return (sharedTitleSaves, sharedTitleIni, true)
        }
        let sharedIni = sharedSaves + "/settings.ini"
        if fm.fileExists(atPath: sharedSaves) || fm.fileExists(atPath: sharedIni) {
            return (sharedSaves, sharedIni, true)
        }

        // Fall back to existing WinMac-16GB prefix data if present so saves stay discoverable
        if fm.fileExists(atPath: DiscoveredCapabilities.defaultSavesPath) {
            return (DiscoveredCapabilities.defaultSavesPath, DiscoveredCapabilities.defaultSettingsIniPath, false)
        }

        return (prefixSaves, prefixIni, false)
    }

    public static func discover(
        repoPath: String = DiscoveredCapabilities.winMacRepoPath,
        betterDisplayRunning: Bool = false,
        scanFlags: Bool = true
    ) -> DiscoverySnapshot {
        let fm = FileManager.default
        var exePath = DiscoveredCapabilities.defaultGameExePath

        // Read PixelRush Library.json strictly read-only if present (for exe path).
        if let data = try? Data(contentsOf: URL(fileURLWithPath: DiscoveredCapabilities.pixelRushLibraryPath)),
           let lib = try? JSONDecoder().decode(PixelRushLibrary.self, from: data),
           let game = lib.games?.first,
           let p = game.path, !p.isEmpty {
            exePath = p
        }

        let detected = detectSavesAndIni(for: repoPath)
        let commitLabel = readCommitLabel(repoPath: repoPath)
        let flags: Set<String>
        if scanFlags {
            let scanned = scanSupportedFlags(repoPath: repoPath)
            flags = scanned.isEmpty ? DiscoveredCapabilities.verifiedFlagNames : scanned
        } else {
            flags = DiscoveredCapabilities.verifiedFlagNames
        }

        return DiscoverySnapshot(
            winMacRepoPath: repoPath,
            winMacCommit: commitLabel,
            playLoggedExists: fm.fileExists(atPath: repoPath + "/tools/macos/play-logged.sh"),
            scoreBenchExists: fm.fileExists(atPath: repoPath + "/tools/macos/score-bench.sh"),
            sixteenGBSetExists: fm.fileExists(atPath: repoPath + "/tools/macos/sets/16gb.txt"),
            pixelRushMarkerExists: fm.fileExists(atPath: repoPath + "/.pixelrush-studio"),
            gameExePath: exePath,
            gameExeExists: fm.fileExists(atPath: exePath),
            savesPath: detected.savesPath,
            savesExists: fm.fileExists(atPath: detected.savesPath),
            settingsIniPath: detected.settingsIniPath,
            settingsIniExists: fm.fileExists(atPath: detected.settingsIniPath),
            betterDisplayInstalled: fm.isExecutableFile(atPath: DiscoveredCapabilities.betterDisplayCLIPath),
            betterDisplayRunning: betterDisplayRunning,
            supportedFlags: flags,
            usesUpstreamSharedSaves: detected.usesUpstreamShared
        )
    }

    public static func directorySizeBytes(path: String) -> Int64 {
        let fm = FileManager.default
        guard let enumerator = fm.enumerator(
            at: URL(fileURLWithPath: path),
            includingPropertiesForKeys: [.fileSizeKey],
            options: []
        ) else { return 0 }
        var total: Int64 = 0
        for case let fileURL as URL in enumerator {
            if let size = try? fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                total += Int64(size)
            }
        }
        return total
    }

    public static func latestLogURL(repoPath: String) -> URL? {
        let fm = FileManager.default
        let logsDir = URL(fileURLWithPath: repoPath + "/bench-logs", isDirectory: true)
        guard let items = try? fm.contentsOfDirectory(
            at: logsDir,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else { return nil }

        return items
            .filter { $0.pathExtension.lowercased() == "log" }
            .sorted { lhs, rhs in
                let ld = (try? lhs.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                let rd = (try? rhs.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                return ld > rd
            }
            .first
    }
}
