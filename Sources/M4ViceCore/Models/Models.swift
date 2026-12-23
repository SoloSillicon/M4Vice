import Foundation

public enum PresetID: String, CaseIterable, Identifiable, Codable, Sendable {
    case balanced936p
    case balancedPerformance
    case detailed
    case fullPerformance
    case aliveFast
    case forThisMac
    case smoothCrisp
    case calmTrees
    case ab1FGHitchSkip
    case ab2TexHeapCache
    case ab3WaitForCull
    case alive
    case sharpSmooth
    case maxSmooth
    case custom

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .balanced936p: "Balanced (936p)"
        case .balancedPerformance: "Balanced Performance"
        case .detailed: "Detailed"
        case .fullPerformance: "Full Performance"
        case .aliveFast: "Alive Fast (720p Clean)"
        case .forThisMac: "For This Mac"
        case .smoothCrisp: "For M4 Mac"
        case .calmTrees: "M4 Mac Performance"
        case .ab1FGHitchSkip: "AB-1: FG Hitch Skip"
        case .ab2TexHeapCache: "AB-2: Tex Heap Cache"
        case .ab3WaitForCull: "AB-3: Wait For Cull"
        case .alive: "Alive (Balanced)"
        case .sharpSmooth: "Sharp & Smooth"
        case .maxSmooth: "Max Smooth"
        case .custom: "Custom"
        }
    }

    public var subtitle: String {
        switch self {
        case .balanced936p: "Official · Verified (step1-cull0) · 936p · linear · cull=0 · governor=0"
        case .balancedPerformance: "Official · Verified (175734 receipt) · 720p · metalfx · uncapped · cull=0"
        case .detailed: "Draft (unverified) · 936p · metalfx · higher density · cull=0 · governor=0"
        case .fullPerformance: "Draft (unverified) · 720p · linear · lighter crowds/draw · cull=0 · governor=0"
        case .aliveFast: "Baseline · 720p · Retina OFF · linear · xbox · governor=0"
        case .forThisMac: "Auto-tuned for your Mac's chip & unified memory (M4 16 GB verified golden preset)"
        case .smoothCrisp: "Verified on M4 16 GB · 720p MetalFX · 0.60/0.40/0.40 · cull=0 (locked 50 FPS golden preset)"
        case .calmTrees: "720p MetalFX · 0.50/0.30/0.30 · cull=1 (lower hitches & calm distant foliage; ~5 fewer real FPS)"
        case .ab1FGHitchSkip: "Baseline + WINMAC_METALFX_FG_HITCH_SKIP=1 only"
        case .ab2TexHeapCache: "Baseline + WINMAC_METAL_TEX_HEAP_CACHE=1 only"
        case .ab3WaitForCull: "Baseline + WINMAC_WAIT_FOR_CULL=1 only"
        case .alive: "720p crisp · stock shaders · Retina OFF · MetalFX scale · no FPS cap"
        case .sharpSmooth: "936p tuned · UI pool patch (inspect) · render scale 0.56"
        case .maxSmooth: "720p fast · low preset (30 FPS cap) · probe skip ON"
        case .custom: "Manual control over every flag supported by active backend"
        }
    }

    public var displayName: String {
        switch self {
        case .balanced936p: "Balanced (936p)"
        case .balancedPerformance: "Balanced Performance"
        case .detailed: "Detailed"
        case .fullPerformance: "Full Performance"
        case .aliveFast: "Baseline Clean"
        case .forThisMac: "For This Mac"
        case .smoothCrisp: "For M4 Mac"
        case .calmTrees: "M4 Mac Performance"
        case .ab1FGHitchSkip: "Lab: Hitch Skip"
        case .ab2TexHeapCache: "Lab: Texture Cache"
        case .ab3WaitForCull: "Lab: Cull Sync"
        case .alive: "Lab: Balanced"
        case .sharpSmooth: "Lab: Sharp 936p"
        case .maxSmooth: "Lab: Low Ceiling"
        case .custom: "Custom"
        }
    }

    public var compactSubtitle: String {
        switch self {
        case .balanced936p: "936p · linear · verified"
        case .balancedPerformance: "720p · metalfx · uncapped · verified"
        case .detailed: "936p · metalfx · draft (unverified)"
        case .fullPerformance: "720p · lighter world · draft (unverified)"
        case .aliveFast: "720p · linear · baseline"
        case .forThisMac: "Auto-tuned for your chip & unified memory"
        case .smoothCrisp: "720p · metalfx · 0.60/0.40/0.40 · cull=0 (golden 50 FPS)"
        case .calmTrees: "720p · metalfx · 0.50/0.30/0.30 · cull=1 (lower hitches / calm foliage)"
        case .ab1FGHitchSkip: "FG hitch skip only"
        case .ab2TexHeapCache: "Texture heap cache only"
        case .ab3WaitForCull: "Wait for cull sync"
        case .alive: "720p · stock shaders · metalfx"
        case .sharpSmooth: "936p · UI pool · scale 0.56"
        case .maxSmooth: "720p · low preset · 30 FPS cap"
        case .custom: "Manual flag overrides"
        }
    }

    public var isOfficial: Bool {
        Self.officialPresets.contains(self)
    }

    public var isVerifiedReceipt: Bool {
        self == .balanced936p || self == .balancedPerformance || self == .smoothCrisp
    }

    public static let m4RecommendedPresets: [PresetID] = [
        .smoothCrisp, .calmTrees
    ]
    public static let officialPresets: [PresetID] = [
        .balanced936p, .balancedPerformance, .detailed, .fullPerformance
    ]
    public static let labPresets: [PresetID] = [
        .aliveFast, .smoothCrisp, .ab1FGHitchSkip, .ab2TexHeapCache,
        .ab3WaitForCull, .alive, .sharpSmooth, .maxSmooth
    ]

    public var logTag: String {
        switch self {
        case .balanced936p: "balanced-936p"
        case .balancedPerformance: "balanced-performance"
        case .detailed: "detailed-draft"
        case .fullPerformance: "full-performance-draft"
        case .aliveFast: "baseline-720p"
        case .forThisMac: "for-this-mac"
        case .smoothCrisp: "smooth-crisp-720p-metalfx"
        case .calmTrees: "calm-trees-720p"
        case .ab1FGHitchSkip: "ab1-fg-hitch-skip"
        case .ab2TexHeapCache: "ab2-tex-heap-cache"
        case .ab3WaitForCull: "ab3-wait-for-cull"
        case .alive: "alive-720p"
        case .sharpSmooth: "sharp-936p"
        case .maxSmooth: "max-smooth-720p"
        case .custom: "custom"
        }
    }
}

public enum ResolutionMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case titleDefault
    case upstreamOutput
    case forkOutputSize

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .titleDefault: "Title Default (1920x1080)"
        case .upstreamOutput: "Upstream (WINMAC_OUTPUT)"
        case .forkOutputSize: "Fork + UI Pool (WINMAC_OUTPUT_SIZE)"
        }
    }
}

public enum ConsoleProfile: String, CaseIterable, Identifiable, Codable, Sendable {
    case seriesS = "series-s"
    case seriesX = "series-x"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .seriesS: "Xbox Series S (Recommended)"
        case .seriesX: "Xbox Series X (Experimental)"
        }
    }
}

public enum RaysMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case off = "0"
    case compute = "compute"
    case hardware = "1"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .off: "Stand-in Lighting (RAYS=0)"
        case .compute: "Compute Ray Tracing (Experimental)"
        case .hardware: "Hardware RT w/ Replacements (Experimental)"
        }
    }
}

public enum GraphicsPresetTier: String, CaseIterable, Identifiable, Codable, Sendable {
    case none = ""
    case inspect = "inspect"
    case cap = "cap"
    case shadows = "shadows"
    case low = "low"
    case ultralow = "ultralow"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .none: "Off (Unset)"
        case .inspect: "Inspect (No changes; enables WINMAC_OUTPUT_SIZE)"
        case .cap: "Cap (30 FPS clamp + motion blur off)"
        case .shadows: "Shadows (Cap + 13 shadow reductions)"
        case .low: "Low (Shadows + 34 GI/water/lighting reductions)"
        case .ultralow: "UltraLow (Low + grass/detail/cull cuts)"
        }
    }

    public var summary: String {
        switch self {
        case .none:
            "Leaves frame_settings_mgr_apply untouched. No 30 FPS clamp."
        case .inspect:
            "Logs Series S defaults only — zero visual downgrade, zero FPS cap. Unlocks WINMAC_OUTPUT_SIZE + UI pool patch."
        case .cap:
            "Sets frame_rate=30 and motion_blur=false."
        case .shadows:
            "Includes cap (30 FPS) plus disables directional, local, RT, alpha, soft, grass, long, particle, and height shadows."
        case .low:
            "Includes shadows & cap (30 FPS) plus reduces GI, lighting, reflections, volumetrics, water (256x128, SSR/sim/tess off), hair, trees, tessellation, POM, particles, grass_lod=0.5, detail_dist=0.75. Keeps skin/boot fields stock."
        case .ultralow:
            "Includes low (30 FPS) plus grass_lod=0.25, detail_dist=0.5, small_cull=2.0."
        }
    }

    public var capsTo30FPS: Bool {
        switch self {
        case .cap, .shadows, .low, .ultralow: true
        case .none, .inspect: false
        }
    }
}

public enum UpscalerMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case temporal = "temporal"
    case spatial = "spatial"
    case bilinear = "bilinear"
    case titleOwn = "0"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .temporal: "MetalFX Temporal"
        case .spatial: "MetalFX Spatial"
        case .bilinear: "Bilinear"
        case .titleOwn: "Title FidelityFX (0)"
        }
    }

    public var settingsIniValue: String {
        switch self {
        case .temporal: "temporal"
        case .spatial: "spatial"
        case .bilinear: "bilinear"
        case .titleOwn: "default"
        }
    }
}

public enum PresentFilter: String, CaseIterable, Identifiable, Codable, Sendable {
    case nearest = "nearest"
    case linear = "linear"
    case metalfx = "metalfx"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .nearest: "Nearest"
        case .linear: "Linear"
        case .metalfx: "MetalFX Spatial"
        }
    }
}

public enum MouseSpeedOption: String, CaseIterable, Identifiable, Codable, Sendable {
    case keepDefault = "default"
    case x05 = "0.5x"
    case x075 = "0.75x"
    case x1 = "1x"
    case x125 = "1.25x"
    case x15 = "1.5x"
    case x2 = "2x"
    case x3 = "3x"

    public var id: String { rawValue }

    public var label: String {
        rawValue == "default" ? "Default (Launcher)" : rawValue
    }
}

public enum KeymapLayout: String, CaseIterable, Identifiable, Codable, Sendable {
    case auto = ""
    case xbox = "xbox"
    case pc = "pc"
    case legacy = "legacy"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .auto: "Auto (Recommended · pc + WINMAC_ONE_PAD=1)"
        case .xbox: "Xbox (pre-PR #21 · F8 · sets WINMAC_ONE_PAD=0)"
        case .pc: "PC (WASD + Mouse · WINMAC_ONE_PAD=1)"
        case .legacy: "Legacy"
        }
    }
}

public enum ButtonPromptStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    case auto = ""
    case xbox = "xbox"
    case playstation = "playstation"
    case nintendo = "nintendo"
    case keyboard = "keyboard"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .auto: "Auto (Follow Active Device)"
        case .xbox: "Xbox Icons"
        case .playstation: "PlayStation Icons"
        case .nintendo: "Nintendo Icons"
        case .keyboard: "Keyboard Caps"
        }
    }
}

public enum LaunchOverheadMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case minimizeToMenuBar
    case exitLauncher

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .minimizeToMenuBar: "Minimize to Menu Bar Agent (Recommended)"
        case .exitLauncher: "Fully Exit Launcher (Detached Wrapper)"
        }
    }

    public var detail: String {
        switch self {
        case .minimizeToMenuBar:
            "Switches to accessory mode, pauses heavy UI polling, keeps live PID watcher, lightweight FPS tailer, and instant Restore Display menu item."
        case .exitLauncher:
            "Spawns a detached shell wrapper in its own session so exiting M4Vice neither kills the game nor skips BetterDisplay restoration."
        }
    }
}

public enum DisplaySwitchMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case keepCurrent
    case autoSwitch16By9

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .keepCurrent: "Keep Current Display (No Switch)"
        case .autoSwitch16By9: "Auto-Switch via BetterDisplay CLI & Restore"
        }
    }
}

public enum DisplayRestoreTarget: String, CaseIterable, Identifiable, Codable, Sendable {
    case preLaunchMode
    case native1512x982

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .preLaunchMode: "Restore Pre-Launch Mode"
        case .native1512x982: "Restore Native Desktop (Mode 61 · 1512x982 HiDPI ProMotion)"
        }
    }
}

public struct DisplayMode: Identifiable, Codable, Sendable, Equatable, Hashable {
    public var id: Int { number }
    public let number: Int
    public let width: Int
    public let height: Int
    public let isHiDPI: Bool
    public let refreshLabel: String
    public let isCurrent: Bool
    public let isDefaultNative: Bool
    public let isUnsafe: Bool
    public let rawLine: String

    public var isSixteenByNine: Bool {
        guard height > 0 else { return false }
        let ratio = Double(width) / Double(height)
        return abs(ratio - (16.0 / 9.0)) < 0.02
    }

    public var shortLabel: String {
        var parts = ["\(number)", "·", "\(width)x\(height)"]
        if isHiDPI { parts.append("HiDPI") }
        parts.append(refreshLabel)
        if isDefaultNative { parts.append("Native") }
        return parts.joined(separator: " ")
    }

    public init(
        number: Int,
        width: Int,
        height: Int,
        isHiDPI: Bool,
        refreshLabel: String,
        isCurrent: Bool = false,
        isDefaultNative: Bool = false,
        isUnsafe: Bool = false,
        rawLine: String
    ) {
        self.number = number
        self.width = width
        self.height = height
        self.isHiDPI = isHiDPI
        self.refreshLabel = refreshLabel
        self.isCurrent = isCurrent
        self.isDefaultNative = isDefaultNative
        self.isUnsafe = isUnsafe
        self.rawLine = rawLine
    }
}

public enum LogCategory: String, Sendable, Codable {
    case info
    case error
    case memory
    case hitch
    case shader
    case fps
}

public enum LogFilter: String, CaseIterable, Identifiable, Sendable {
    case all = "All"
    case errors = "Errors"
    case memory = "Memory"
    case hitches = "Hitches >100 ms"
    case shaders = "Shaders"

    public var id: String { rawValue }
}

public struct LogEntry: Identifiable, Sendable, Equatable {
    public let id: UUID
    public let rawText: String
    public let category: LogCategory

    public init(id: UUID = UUID(), rawText: String, category: LogCategory) {
        self.id = id
        self.rawText = rawText
        self.category = category
    }
}

public struct LiveMetrics: Sendable, Equatable {
    public var realFPS: Double?
    public var generatedFPS: Double?
    public var estimatedShownFPS: Double?
    public var frameTimeMS: Double?
    public var gpuTimeMS: Double?
    public var maxFrameMS: Double?
    public var shadersLeft: Int?
    public var shadersBuilt: Int?
    public var hitchCount: Int
    public var lastSource: String
    public var frameSummarySamples: [FrameSummarySample]

    public init(
        realFPS: Double? = nil,
        generatedFPS: Double? = nil,
        estimatedShownFPS: Double? = nil,
        frameTimeMS: Double? = nil,
        gpuTimeMS: Double? = nil,
        maxFrameMS: Double? = nil,
        shadersLeft: Int? = nil,
        shadersBuilt: Int? = nil,
        hitchCount: Int = 0,
        lastSource: String = "Idle",
        frameSummarySamples: [FrameSummarySample] = []
    ) {
        self.realFPS = realFPS
        self.generatedFPS = generatedFPS
        self.estimatedShownFPS = estimatedShownFPS
        self.frameTimeMS = frameTimeMS
        self.gpuTimeMS = gpuTimeMS
        self.maxFrameMS = maxFrameMS
        self.shadersLeft = shadersLeft
        self.shadersBuilt = shadersBuilt
        self.hitchCount = hitchCount
        self.lastSource = lastSource
        self.frameSummarySamples = frameSummarySamples
    }

    public var isCompilingShaders: Bool {
        (shadersLeft ?? 0) > 0
    }
}

public struct FrameSummarySample: Sendable, Equatable, Codable {
    public let fps: Double
    public let frameMS: Double
    public let gpuMS: Double

    public init(fps: Double, frameMS: Double, gpuMS: Double) {
        self.fps = fps
        self.frameMS = frameMS
        self.gpuMS = gpuMS
    }
}

public struct BenchmarkRecord: Identifiable, Codable, Sendable, Equatable {
    public let id: UUID
    public let date: Date
    public let presetTitle: String
    public let resolutionSummary: String
    public let logFileName: String
    public let sampleCount: Int
    public let minFPS: Double
    public let p5FPS: Double
    public let p10FPS: Double
    public let medianFPS: Double
    public let meanFPS: Double
    public let pct20: Double
    public let pct25: Double
    public let pct30: Double
    public let hitchCount: Int
    public let peakRAMGB: Double
    public let source: String

    public init(
        id: UUID = UUID(),
        date: Date = Date(),
        presetTitle: String,
        resolutionSummary: String,
        logFileName: String,
        sampleCount: Int,
        minFPS: Double,
        p5FPS: Double,
        p10FPS: Double,
        medianFPS: Double,
        meanFPS: Double,
        pct20: Double,
        pct25: Double,
        pct30: Double,
        hitchCount: Int,
        peakRAMGB: Double,
        source: String
    ) {
        self.id = id
        self.date = date
        self.presetTitle = presetTitle
        self.resolutionSummary = resolutionSummary
        self.logFileName = logFileName
        self.sampleCount = sampleCount
        self.minFPS = minFPS
        self.p5FPS = p5FPS
        self.p10FPS = p10FPS
        self.medianFPS = medianFPS
        self.meanFPS = meanFPS
        self.pct20 = pct20
        self.pct25 = pct25
        self.pct30 = pct30
        self.hitchCount = hitchCount
        self.peakRAMGB = peakRAMGB
        self.source = source
    }
}

public enum MemoryPressureLevel: String, Sendable, Equatable {
    case nominal = "Normal"
    case warning = "Warning"
    case critical = "Critical"
}

public struct MemorySnapshot: Sendable, Equatable {
    public let totalGB: Double
    public let usedGB: Double
    public let wiredGB: Double
    public let compressedGB: Double
    public let activeGB: Double
    public let freeGB: Double
    public let swapUsedGB: Double
    public let pressure: MemoryPressureLevel
    public let thermalStateLabel: String
    public let isLowPowerMode: Bool
    public let onBattery: Bool
    public let timestamp: Date

    public var isOverIdleRiskThreshold: Bool {
        usedGB > 7.5
    }

    public init(
        totalGB: Double = 16.0,
        usedGB: Double = 0,
        wiredGB: Double = 0,
        compressedGB: Double = 0,
        activeGB: Double = 0,
        freeGB: Double = 16.0,
        swapUsedGB: Double = 0,
        pressure: MemoryPressureLevel = .nominal,
        thermalStateLabel: String = "Nominal",
        isLowPowerMode: Bool = false,
        onBattery: Bool = false,
        timestamp: Date = Date()
    ) {
        self.totalGB = totalGB
        self.usedGB = usedGB
        self.wiredGB = wiredGB
        self.compressedGB = compressedGB
        self.activeGB = activeGB
        self.freeGB = freeGB
        self.swapUsedGB = swapUsedGB
        self.pressure = pressure
        self.thermalStateLabel = thermalStateLabel
        self.isLowPowerMode = isLowPowerMode
        self.onBattery = onBattery
        self.timestamp = timestamp
    }
}

public struct BackupItem: Identifiable, Sendable, Equatable {
    public var id: String { url.path }
    public let url: URL
    public let fileName: String
    public let createdAt: Date
    public let sizeBytes: Int64

    public init(url: URL, fileName: String, createdAt: Date, sizeBytes: Int64) {
        self.url = url
        self.fileName = fileName
        self.createdAt = createdAt
        self.sizeBytes = sizeBytes
    }
}

public struct HeavyAppInfo: Identifiable, Sendable, Equatable {
    public var id: Int32 { pid }
    public let pid: Int32
    public let name: String
    public let bundleIdentifier: String?
    public let rssMB: Double
    public let isProtected: Bool

    public init(pid: Int32, name: String, bundleIdentifier: String?, rssMB: Double, isProtected: Bool) {
        self.pid = pid
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.rssMB = rssMB
        self.isProtected = isProtected
    }
}

public struct RunningGameProcess: Identifiable, Sendable, Equatable {
    public var id: Int32 { pid }
    public let pid: Int32
    public let commandLine: String

    public init(pid: Int32, commandLine: String) {
        self.pid = pid
        self.commandLine = commandLine
    }
}

public struct SettingsIniValues: Sendable, Equatable, Codable {
    public var upscaler: String
    public var frameGeneration: String
    public var frameGenerationCleanup: String
    public var presentFilter: String
    public var frameCounter: String
    public var mouseSpeed: String

    public init(
        upscaler: String = "default",
        frameGeneration: String = "default",
        frameGenerationCleanup: String = "default",
        presentFilter: String = "default",
        frameCounter: String = "default",
        mouseSpeed: String = "default"
    ) {
        self.upscaler = upscaler
        self.frameGeneration = frameGeneration
        self.frameGenerationCleanup = frameGenerationCleanup
        self.presentFilter = presentFilter
        self.frameCounter = frameCounter
        self.mouseSpeed = mouseSpeed
    }
}

public struct DryRunPlan: Sendable, Equatable {
    public let workingDirectory: String
    public let scriptPath: String
    public let logTag: String
    public let logPath: String
    public let envVars: [(key: String, value: String)]
    public let shellCommand: String
    public let betterDisplayCommands: [String]
    public let settingsIniDiff: [(key: String, oldValue: String, newValue: String)]
    public let warnings: [String]

    public static func == (lhs: DryRunPlan, rhs: DryRunPlan) -> Bool {
        lhs.workingDirectory == rhs.workingDirectory &&
        lhs.scriptPath == rhs.scriptPath &&
        lhs.logTag == rhs.logTag &&
        lhs.logPath == rhs.logPath &&
        lhs.shellCommand == rhs.shellCommand &&
        lhs.betterDisplayCommands == rhs.betterDisplayCommands &&
        lhs.warnings == rhs.warnings &&
        lhs.envVars.count == rhs.envVars.count &&
        zip(lhs.envVars, rhs.envVars).allSatisfy { $0.key == $1.key && $0.value == $1.value } &&
        lhs.settingsIniDiff.count == rhs.settingsIniDiff.count &&
        zip(lhs.settingsIniDiff, rhs.settingsIniDiff).allSatisfy {
            $0.key == $1.key && $0.oldValue == $1.oldValue && $0.newValue == $1.newValue
        }
    }

    public init(
        workingDirectory: String,
        scriptPath: String,
        logTag: String,
        logPath: String,
        envVars: [(key: String, value: String)],
        shellCommand: String,
        betterDisplayCommands: [String],
        settingsIniDiff: [(key: String, oldValue: String, newValue: String)],
        warnings: [String]
    ) {
        self.workingDirectory = workingDirectory
        self.scriptPath = scriptPath
        self.logTag = logTag
        self.logPath = logPath
        self.envVars = envVars
        self.shellCommand = shellCommand
        self.betterDisplayCommands = betterDisplayCommands
        self.settingsIniDiff = settingsIniDiff
        self.warnings = warnings
    }
}
