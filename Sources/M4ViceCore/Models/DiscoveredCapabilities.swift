import Foundation

public struct FlagCapability: Identifiable, Sendable, Equatable {
    public let id: String
    public let name: String
    public let category: String
    public let reason: String
    public let isHardBlocked: Bool

    public init(name: String, category: String, reason: String, isHardBlocked: Bool = false) {
        self.id = name
        self.name = name
        self.category = category
        self.reason = reason
        self.isHardBlocked = isHardBlocked
    }
}

public struct BackendProfile: Identifiable, Codable, Sendable, Equatable, Hashable {
    public var id: String { path }
    public let name: String
    public let path: String

    public init(name: String, path: String) {
        self.name = name
        self.path = path
    }
}

public enum DiscoveredCapabilities {
    public static let winMacCommit = "c5e5aa9"
    public static let winMacRepoPath = NSHomeDirectory() + "/WinMac-16GB"
    public static let defaultM4RepoPath = NSHomeDirectory() + "/WinMac-M4"
    public static let defaultUpstreamRepoPath = NSHomeDirectory() + "/WinMac-Upstream"
    public static let defaultGameExePath = NSHomeDirectory() + "/Downloads/GTA6_Extracted/GTA VI/game_scarlett_master.exe"
    public static let defaultDataDirPath = NSHomeDirectory() + "/WinMac-16GB/target/wineprefix-play/drive_c/users/crossover/AppData/Local/winmac/data/7952987A"
    public static let defaultSavesPath = defaultDataDirPath + "/saves"
    public static let defaultSettingsIniPath = defaultDataDirPath + "/settings.ini"
    public static let upstreamSharedSavesPath = NSHomeDirectory() + "/Library/Application Support/WinMac/Saves"
    public static let pixelRushLibraryPath = NSHomeDirectory() + "/Library/Application Support/PixelRush/Library.json"
    public static let betterDisplayCLIPath = "/Applications/BetterDisplay.app/Contents/MacOS/BetterDisplay"
    public static let nativeDesktopModeNumber = 61
    public static let nativeDesktopModeLabel = "1512x982 HiDPI ProMotion 10bpc Default Native"
    public static let drainBeforeMeshletHash = "4fb41636"

    /// The exact 8 settings applied by tools/macos/sets/16gb.txt
    public static let sixteenGBSetSummary: [(key: String, value: String, note: String)] = [
        ("WINMAC_PATCH_MASKED", "all", "Store rewriting needed for world runs on main"),
        ("WINMAC_FAULT_TRACKING", "1", "Tracks write faults on guarded title memory"),
        ("WINMAC_NO_HANG_WATCHDOG", "1", "Prevents title hang watchdog during 16 GB loads"),
        ("WINMAC_RAM_LOW", "0.15", "Gives up host textures below 15% free RAM"),
        ("WINMAC_RAM_FREE", "0.20", "Stops evicting once 20% RAM is free"),
        ("WINMAC_EVICT_HEAP_UAV", "1", "Gives up UAV textures until a shader writes them"),
        ("WINMAC_SPILL_SHADERS", "1", "Keeps shader containers on disk until translated"),
        ("WINMAC_KEPT_MIPS_MB", "320", "Raises streamed mip cache from 128 MiB to 320 MiB")
    ]

    /// All environment variable keys M4Vice knows how to evaluate per backend.
    public static let allKnownControllableFlags: [String] = [
        "WINMAC_SET",
        "WINMAC_CONSOLE",
        "RAYS",
        "WINMAC_OUTPUT",
        "WINMAC_OUTPUT_SIZE",
        "WINMAC_GRAPHICS_PRESET",
        "WINMAC_RENDER_SCALE",
        "WINMAC_SKIP_PROBE_RESOLVE",
        "WINMAC_SKIP_COMPUTE_HASHES",
        "WINMAC_GAME_EXE",
        "WINMAC_GAME_DIR",
        "WINMAC_DRAW_SCALE",
        "WINMAC_CROWD_DENSITY",
        "WINMAC_TRAFFIC_DENSITY",
        "WINMAC_METAL_RETINA",
        "WINMAC_METALFX_FG",
        "WINMAC_METALFX_FG_CLEAN",
        "WINMAC_FIDELITYFX_METALFX",
        "WINMAC_METAL_PRESENT_FILTER",
        "WINMAC_METAL_FPS_OVERLAY",
        "WINMAC_METAL_HUD_SCALE",
        "WINMAC_METAL_HITCH_MS",
        "WINMAC_METAL_RESIDENCY_DETACH",
        "WINMAC_METAL_RESIDENCY_KEEP",
        "WINMAC_METAL_GOVERNOR",
        "WINMAC_METAL_TARGET_EVICT",
        "WINMAC_METAL_ALIAS_SHARE",
        "WINMAC_METAL_TEX_MIP_DROP",
        "WINMAC_DRAIN_BEFORE",
        "WINMAC_KEYS",
        "WINMAC_KEYMAP",
        "WINMAC_PROMPTS",
        "PIXELRUSH_SHADER_STATUS",
        "PIXELRUSH_BINARY_ARCHIVE",
        // Upstream-only flags (automatically enabled if discovered in selected backend)
        "WINMAC_UPSCALER_MODE",
        "WINMAC_METAL_ASPECT_16_9",
        "WINMAC_FRAME_RATE",
        "WINMAC_PREWARM",
        "WINMAC_METALFX_FG_HITCH_SKIP",
        "WINMAC_METAL_TEX_HEAP_CACHE",
        "WINMAC_DEPTH_OF_FIELD",
        "WINMAC_HEAT_HAZE",
        "WINMAC_METAL_SINGLE_CLAMP",
        "WINMAC_METAL_F16_RNE",
        "WINMAC_WIRE_OVERLAY",
        "WINMAC_METAL_TARGET_EVICT_ANY",
        "WINMAC_WAIT_FOR_CULL",
        "WINMAC_METAL_CANONICAL_SPANS",
        "WINMAC_SAVES_FOLDER"
    ]

    /// Verified environment variables confirmed in ~/WinMac-16GB (commit c5e5aa9).
    public static let verifiedFlagNames: Set<String> = [
        "WINMAC_SET",
        "WINMAC_CONSOLE",
        "RAYS",
        "WINMAC_OUTPUT",
        "WINMAC_OUTPUT_SIZE",
        "WINMAC_GRAPHICS_PRESET",
        "WINMAC_RENDER_SCALE",
        "WINMAC_SKIP_PROBE_RESOLVE",
        "WINMAC_SKIP_COMPUTE_HASHES",
        "WINMAC_GAME_EXE",
        "WINMAC_GAME_DIR",
        "WINMAC_DRAW_SCALE",
        "WINMAC_CROWD_DENSITY",
        "WINMAC_TRAFFIC_DENSITY",
        "WINMAC_METAL_RETINA",
        "WINMAC_METALFX_FG",
        "WINMAC_METALFX_FG_CLEAN",
        "WINMAC_FIDELITYFX_METALFX",
        "WINMAC_METAL_PRESENT_FILTER",
        "WINMAC_METAL_FPS_OVERLAY",
        "WINMAC_METAL_HUD_SCALE",
        "WINMAC_METAL_HITCH_MS",
        "WINMAC_METAL_RESIDENCY_DETACH",
        "WINMAC_METAL_RESIDENCY_KEEP",
        "WINMAC_METAL_GOVERNOR",
        "WINMAC_METAL_TARGET_EVICT",
        "WINMAC_METAL_ALIAS_SHARE",
        "WINMAC_METAL_TEX_MIP_DROP",
        "WINMAC_DRAIN_BEFORE",
        "WINMAC_KEYS",
        "WINMAC_KEYMAP",
        "PIXELRUSH_SHADER_STATUS",
        "PIXELRUSH_BINARY_ARCHIVE"
    ]

    /// Fork-only flags from Dhwaj1108/WinMac (c5e5aa9) — must NOT be emitted on upstream builds lacking them.
    public static let forkOnlyFlagNames: Set<String> = [
        "WINMAC_GRAPHICS_PRESET",
        "WINMAC_OUTPUT_SIZE",
        "WINMAC_RENDER_SCALE",
        "WINMAC_SKIP_PROBE_RESOLVE",
        "WINMAC_SKIP_COMPUTE_HASHES"
    ]

    /// Upstream-only flags that should unlock dynamically when present in a selected backend.
    public static let upstreamFlagDescriptions: [(name: String, reason: String)] = [
        ("WINMAC_UPSCALER_MODE", "Not present in this build. Use WINMAC_FIDELITYFX_METALFX (temporal/spatial/bilinear) + WINMAC_RENDER_SCALE when on c5e5aa9."),
        ("WINMAC_METAL_ASPECT_16_9", "Not present in this build. Use Keep Current Display or optional BetterDisplay CLI 16:9 switching."),
        ("WINMAC_FRAME_RATE", "Not present as an env var in this build. Only WINMAC_GRAPHICS_PRESET=cap|shadows|low|ultralow clamps frame_rate to 30 on c5e5aa9."),
        ("WINMAC_PREWARM", "Not present in this build. Shader prewarm-only mode is unavailable."),
        ("WINMAC_SAVES_FOLDER", "Not present in this build. Saves live in the backend Wine prefix or ~/Library/Application Support/WinMac/Saves."),
        ("WINMAC_METALFX_FG_HITCH_SKIP", "Not present in this backend build."),
        ("WINMAC_METAL_TEX_HEAP_CACHE", "Not present in this backend build."),
        ("WINMAC_METAL_SINGLE_CLAMP", "Not present in this backend build."),
        ("WINMAC_METAL_F16_RNE", "Not present in this backend build."),
        ("WINMAC_WIRE_OVERLAY", "Not present in this backend build (upstream default ON where =0 disables)."),
        ("WINMAC_METAL_TARGET_EVICT_ANY", "Not present in this backend build. Closest c5e5aa9 equivalent is WINMAC_METAL_TARGET_EVICT (default ON)."),
        ("WINMAC_WAIT_FOR_CULL", "Not present in this backend build. M4Vice uses WINMAC_DRAIN_BEFORE=4fb41636 when available."),
        ("WINMAC_METAL_CANONICAL_SPANS", "Not present in this backend build (can cause black squares on water).")
    ]

    /// Hard-blocked M4 safety flags — never emitted in any preset or custom config.
    public static let hardBlockedFlagNames: Set<String> = [
        "WINMAC_DSTORAGE_ZLIB",
        "WINMAC_METALFX_FG_PROJECT",
        "WINMAC_METALFX_FG_SPACING"
    ]

    /// Static unavailable flags list for default c5e5aa9 (kept for convenience/reference).
    public static var unavailableFlags: [FlagCapability] {
        unavailableFlags(supportedFlags: verifiedFlagNames, commitLabel: winMacCommit)
    }

    /// Computes unavailable & hard-blocked flags dynamically for the active backend.
    public static func unavailableFlags(supportedFlags: Set<String>, commitLabel: String) -> [FlagCapability] {
        var result: [FlagCapability] = [
            FlagCapability(
                name: "WINMAC_DSTORAGE_ZLIB",
                category: "M4 Hard Block",
                reason: "Hard-blocked on M4 (open Rosetta AVX2 crash, WinMac #345).",
                isHardBlocked: true
            ),
            FlagCapability(
                name: "WINMAC_METALFX_FG_PROJECT",
                category: "M4 Hard Block",
                reason: "Hard-blocked on M4 (Apple 10 / M5-only experimental feature).",
                isHardBlocked: true
            ),
            FlagCapability(
                name: "WINMAC_METALFX_FG_SPACING",
                category: "M4 Hard Block",
                reason: "Hard-blocked on M4 (causes pacing/FPS drop, WinMac #250).",
                isHardBlocked: true
            )
        ]

        for item in upstreamFlagDescriptions where !supportedFlags.contains(item.name) {
            result.append(FlagCapability(
                name: item.name,
                category: "Missing in \(commitLabel)",
                reason: item.reason
            ))
        }

        for forkFlag in forkOnlyFlagNames.sorted() where !supportedFlags.contains(forkFlag) {
            result.append(FlagCapability(
                name: forkFlag,
                category: "Fork-only (missing in \(commitLabel))",
                reason: "Dhwaj1108/WinMac fork flag not present in this upstream build."
            ))
        }

        if !supportedFlags.contains("useResidencySet") {
            result.append(FlagCapability(
                name: "MTL4 useResidencySet",
                category: "Missing in \(commitLabel)",
                reason: "Not present in \(commitLabel). Uses MTLResidencySet with WINMAC_METAL_RESIDENCY_DETACH=1."
            ))
        }
        return result
    }
}

public enum WinMacDiscoveryStatus: Sendable, Equatable {
    case ready
    case missing(String)
}

public struct DiscoverySnapshot: Sendable, Equatable {
    public var winMacRepoPath: String
    public var winMacCommit: String
    public var playLoggedExists: Bool
    public var scoreBenchExists: Bool
    public var sixteenGBSetExists: Bool
    public var pixelRushMarkerExists: Bool
    public var gameExePath: String
    public var gameExeExists: Bool
    public var savesPath: String
    public var savesExists: Bool
    public var settingsIniPath: String
    public var settingsIniExists: Bool
    public var betterDisplayInstalled: Bool
    public var betterDisplayRunning: Bool
    public var supportedFlags: Set<String>
    public var usesUpstreamSharedSaves: Bool

    public func supports(_ flag: String) -> Bool {
        supportedFlags.contains(flag)
    }

    public var isForkBackend: Bool {
        supportedFlags.contains("WINMAC_GRAPHICS_PRESET") ||
        supportedFlags.contains("WINMAC_OUTPUT_SIZE") ||
        supportedFlags.contains("WINMAC_RENDER_SCALE")
    }

    public var distantTreesFixFlag: String? {
        if supportedFlags.contains("WINMAC_WAIT_FOR_CULL") {
            return "WINMAC_WAIT_FOR_CULL=1"
        }
        if supportedFlags.contains("WINMAC_DRAIN_BEFORE") {
            return "WINMAC_DRAIN_BEFORE=\(DiscoveredCapabilities.drainBeforeMeshletHash)"
        }
        return nil
    }

    public init(
        winMacRepoPath: String = DiscoveredCapabilities.winMacRepoPath,
        winMacCommit: String = DiscoveredCapabilities.winMacCommit,
        playLoggedExists: Bool = false,
        scoreBenchExists: Bool = false,
        sixteenGBSetExists: Bool = false,
        pixelRushMarkerExists: Bool = false,
        gameExePath: String = DiscoveredCapabilities.defaultGameExePath,
        gameExeExists: Bool = false,
        savesPath: String = DiscoveredCapabilities.defaultSavesPath,
        savesExists: Bool = false,
        settingsIniPath: String = DiscoveredCapabilities.defaultSettingsIniPath,
        settingsIniExists: Bool = false,
        betterDisplayInstalled: Bool = false,
        betterDisplayRunning: Bool = false,
        supportedFlags: Set<String> = DiscoveredCapabilities.verifiedFlagNames,
        usesUpstreamSharedSaves: Bool = false
    ) {
        self.winMacRepoPath = winMacRepoPath
        self.winMacCommit = winMacCommit
        self.playLoggedExists = playLoggedExists
        self.scoreBenchExists = scoreBenchExists
        self.sixteenGBSetExists = sixteenGBSetExists
        self.pixelRushMarkerExists = pixelRushMarkerExists
        self.gameExePath = gameExePath
        self.gameExeExists = gameExeExists
        self.savesPath = savesPath
        self.savesExists = savesExists
        self.settingsIniPath = settingsIniPath
        self.settingsIniExists = settingsIniExists
        self.betterDisplayInstalled = betterDisplayInstalled
        self.betterDisplayRunning = betterDisplayRunning
        self.supportedFlags = supportedFlags
        self.usesUpstreamSharedSaves = usesUpstreamSharedSaves
    }
}
