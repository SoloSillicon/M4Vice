import Foundation

public struct LaunchConfig: Codable, Sendable, Equatable {
    public var preset: PresetID
    public var useSixteenGBSet: Bool
    public var consoleProfile: ConsoleProfile
    public var raysMode: RaysMode
    public var resolutionMode: ResolutionMode
    public var outputResolution: String // e.g. "1280x720", "1664x936", "1920x1080"
    public var graphicsPreset: GraphicsPresetTier
    public var useRenderScale: Bool
    public var renderScale: Double // 0.25..1.0
    public var skipProbeResolve: Bool
    public var skipComputeHashes: String
    public var drawScale: Double // 0.2..1.5
    public var crowdDensity: Double // 0.0..1.5
    public var trafficDensity: Double // 0.0..1.5
    public var metalRetina: Bool
    public var frameGeneration: Bool
    public var frameGenerationClean: Bool
    public var upscaler: UpscalerMode
    public var presentFilter: PresentFilter
    public var fpsOverlay: Bool
    public var hudScale: Int // 1..6
    public var hitchMS: Int
    public var residencyDetach: Bool
    public var residencyKeepMS: Int // 0 or >=1 (launcher default 250)
    public var targetEvict: Bool
    public var aliasShare: Bool
    public var texMipDrop: Int // 0..3
    public var fixBlinkingTrees: Bool // Emits WINMAC_WAIT_FOR_CULL=1 OR WINMAC_DRAIN_BEFORE=4fb41636
    public var autoEnterKeys: Bool
    public var customKeys: String
    public var enableShaderStatus: Bool
    public var enableBinaryArchive: Bool
    public var mouseSpeed: MouseSpeedOption
    public var keymapLayout: KeymapLayout
    public var buttonPromptStyle: ButtonPromptStyle

    // Upstream-only optional controls (only emitted when supported by active backend)
    public var upstreamWireOverlay: Bool       // default ON (`=0` disables)
    public var upstreamTargetEvictAny: Bool    // default ON (`=0` disables)
    public var upstreamMetalAspect16By9: Bool
    public var upstreamFGHitchSkip: Bool
    public var upstreamTexHeapCache: Bool
    public var disableDoFAndHeatHaze: Bool
    public var upstreamSingleClamp: Bool
    public var upstreamF16RNE: Bool
    public var upstreamUpscalerMode: String    // e.g. "", "quality", "balanced", "55%"
    public var upstreamFrameRateCap: Int       // 0 = unset, else 10..240
    public var upstreamPrewarmOnly: Bool
    public var upstreamCanonicalSpans: Bool

    // Experimental gate
    public var allowExperimentalFlags: Bool

    // Launch behavior
    public var overheadMode: LaunchOverheadMode
    public var displaySwitchMode: DisplaySwitchMode
    public var targetDisplayModeNumber: Int
    public var restoreTarget: DisplayRestoreTarget
    public var autoBackupBeforeLaunch: Bool

    // Paths & Backends
    public var winMacRepoPath: String
    public var additionalBackends: [BackendProfile]
    public var gameExePath: String
    public var savesPath: String
    public var settingsIniPath: String

    public static let commonResolutions = ["1280x720", "1664x936", "1920x1080"]
    public static let defaultAutoEnterKeys = "20:Enter,30:Enter,40:Enter"

    public init(
        preset: PresetID,
        useSixteenGBSet: Bool,
        consoleProfile: ConsoleProfile,
        raysMode: RaysMode,
        resolutionMode: ResolutionMode,
        outputResolution: String,
        graphicsPreset: GraphicsPresetTier,
        useRenderScale: Bool,
        renderScale: Double,
        skipProbeResolve: Bool,
        skipComputeHashes: String,
        drawScale: Double,
        crowdDensity: Double,
        trafficDensity: Double,
        metalRetina: Bool,
        frameGeneration: Bool,
        frameGenerationClean: Bool,
        upscaler: UpscalerMode,
        presentFilter: PresentFilter,
        fpsOverlay: Bool,
        hudScale: Int,
        hitchMS: Int,
        residencyDetach: Bool,
        residencyKeepMS: Int,
        targetEvict: Bool,
        aliasShare: Bool,
        texMipDrop: Int,
        fixBlinkingTrees: Bool,
        autoEnterKeys: Bool,
        customKeys: String,
        enableShaderStatus: Bool,
        enableBinaryArchive: Bool,
        mouseSpeed: MouseSpeedOption,
        keymapLayout: KeymapLayout,
        buttonPromptStyle: ButtonPromptStyle,
        upstreamWireOverlay: Bool,
        upstreamTargetEvictAny: Bool,
        upstreamMetalAspect16By9: Bool,
        upstreamFGHitchSkip: Bool,
        upstreamTexHeapCache: Bool,
        disableDoFAndHeatHaze: Bool,
        upstreamSingleClamp: Bool,
        upstreamF16RNE: Bool,
        upstreamUpscalerMode: String,
        upstreamFrameRateCap: Int,
        upstreamPrewarmOnly: Bool,
        upstreamCanonicalSpans: Bool,
        allowExperimentalFlags: Bool,
        overheadMode: LaunchOverheadMode,
        displaySwitchMode: DisplaySwitchMode,
        targetDisplayModeNumber: Int,
        restoreTarget: DisplayRestoreTarget,
        autoBackupBeforeLaunch: Bool,
        winMacRepoPath: String,
        additionalBackends: [BackendProfile],
        gameExePath: String,
        savesPath: String,
        settingsIniPath: String
    ) {
        self.preset = preset
        self.useSixteenGBSet = useSixteenGBSet
        self.consoleProfile = consoleProfile
        self.raysMode = raysMode
        self.resolutionMode = resolutionMode
        self.outputResolution = outputResolution
        self.graphicsPreset = graphicsPreset
        self.useRenderScale = useRenderScale
        self.renderScale = renderScale
        self.skipProbeResolve = skipProbeResolve
        self.skipComputeHashes = skipComputeHashes
        self.drawScale = drawScale
        self.crowdDensity = crowdDensity
        self.trafficDensity = trafficDensity
        self.metalRetina = metalRetina
        self.frameGeneration = frameGeneration
        self.frameGenerationClean = frameGenerationClean
        self.upscaler = upscaler
        self.presentFilter = presentFilter
        self.fpsOverlay = fpsOverlay
        self.hudScale = hudScale
        self.hitchMS = hitchMS
        self.residencyDetach = residencyDetach
        self.residencyKeepMS = residencyKeepMS
        self.targetEvict = targetEvict
        self.aliasShare = aliasShare
        self.texMipDrop = texMipDrop
        self.fixBlinkingTrees = fixBlinkingTrees
        self.autoEnterKeys = autoEnterKeys
        self.customKeys = customKeys
        self.enableShaderStatus = enableShaderStatus
        self.enableBinaryArchive = enableBinaryArchive
        self.mouseSpeed = mouseSpeed
        self.keymapLayout = keymapLayout
        self.buttonPromptStyle = buttonPromptStyle
        self.upstreamWireOverlay = upstreamWireOverlay
        self.upstreamTargetEvictAny = upstreamTargetEvictAny
        self.upstreamMetalAspect16By9 = upstreamMetalAspect16By9
        self.upstreamFGHitchSkip = upstreamFGHitchSkip
        self.upstreamTexHeapCache = upstreamTexHeapCache
        self.disableDoFAndHeatHaze = disableDoFAndHeatHaze
        self.upstreamSingleClamp = upstreamSingleClamp
        self.upstreamF16RNE = upstreamF16RNE
        self.upstreamUpscalerMode = upstreamUpscalerMode
        self.upstreamFrameRateCap = upstreamFrameRateCap
        self.upstreamPrewarmOnly = upstreamPrewarmOnly
        self.upstreamCanonicalSpans = upstreamCanonicalSpans
        self.allowExperimentalFlags = allowExperimentalFlags
        self.overheadMode = overheadMode
        self.displaySwitchMode = displaySwitchMode
        self.targetDisplayModeNumber = targetDisplayModeNumber
        self.restoreTarget = restoreTarget
        self.autoBackupBeforeLaunch = autoBackupBeforeLaunch
        self.winMacRepoPath = winMacRepoPath
        self.additionalBackends = additionalBackends
        self.gameExePath = gameExePath
        self.savesPath = savesPath
        self.settingsIniPath = settingsIniPath
    }

    /// Resilient decoder so older SavedLaunchConfig payloads (e.g. v6 missing `disableDoFAndHeatHaze`)
    /// preserve `winMacRepoPath`, `savesPath`, `settingsIniPath`, `preset`, and `presentFilter`
    /// while filling defaults only for missing keys.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let decodedPreset = (try? c.decodeIfPresent(PresetID.self, forKey: .preset)) ?? .smoothCrisp
        let d = LaunchConfig.preset(decodedPreset)

        let repo = try c.decodeIfPresent(String.self, forKey: .winMacRepoPath) ?? d.winMacRepoPath
        let detected = WinMacDiscovery.detectSavesAndIni(for: repo)

        self.preset = decodedPreset
        self.useSixteenGBSet = try c.decodeIfPresent(Bool.self, forKey: .useSixteenGBSet) ?? d.useSixteenGBSet
        self.consoleProfile = try c.decodeIfPresent(ConsoleProfile.self, forKey: .consoleProfile) ?? d.consoleProfile
        self.raysMode = try c.decodeIfPresent(RaysMode.self, forKey: .raysMode) ?? d.raysMode
        self.resolutionMode = try c.decodeIfPresent(ResolutionMode.self, forKey: .resolutionMode) ?? d.resolutionMode
        self.outputResolution = try c.decodeIfPresent(String.self, forKey: .outputResolution) ?? d.outputResolution
        self.graphicsPreset = try c.decodeIfPresent(GraphicsPresetTier.self, forKey: .graphicsPreset) ?? d.graphicsPreset
        self.useRenderScale = try c.decodeIfPresent(Bool.self, forKey: .useRenderScale) ?? d.useRenderScale
        self.renderScale = try c.decodeIfPresent(Double.self, forKey: .renderScale) ?? d.renderScale
        self.skipProbeResolve = try c.decodeIfPresent(Bool.self, forKey: .skipProbeResolve) ?? d.skipProbeResolve
        self.skipComputeHashes = try c.decodeIfPresent(String.self, forKey: .skipComputeHashes) ?? d.skipComputeHashes
        self.drawScale = try c.decodeIfPresent(Double.self, forKey: .drawScale) ?? d.drawScale
        self.crowdDensity = try c.decodeIfPresent(Double.self, forKey: .crowdDensity) ?? d.crowdDensity
        self.trafficDensity = try c.decodeIfPresent(Double.self, forKey: .trafficDensity) ?? d.trafficDensity
        self.metalRetina = try c.decodeIfPresent(Bool.self, forKey: .metalRetina) ?? d.metalRetina
        self.frameGeneration = try c.decodeIfPresent(Bool.self, forKey: .frameGeneration) ?? d.frameGeneration
        self.frameGenerationClean = try c.decodeIfPresent(Bool.self, forKey: .frameGenerationClean) ?? d.frameGenerationClean
        self.upscaler = try c.decodeIfPresent(UpscalerMode.self, forKey: .upscaler) ?? d.upscaler
        self.presentFilter = try c.decodeIfPresent(PresentFilter.self, forKey: .presentFilter) ?? d.presentFilter
        self.fpsOverlay = try c.decodeIfPresent(Bool.self, forKey: .fpsOverlay) ?? d.fpsOverlay
        self.hudScale = try c.decodeIfPresent(Int.self, forKey: .hudScale) ?? d.hudScale
        self.hitchMS = try c.decodeIfPresent(Int.self, forKey: .hitchMS) ?? d.hitchMS
        self.residencyDetach = try c.decodeIfPresent(Bool.self, forKey: .residencyDetach) ?? d.residencyDetach
        self.residencyKeepMS = try c.decodeIfPresent(Int.self, forKey: .residencyKeepMS) ?? d.residencyKeepMS
        self.targetEvict = try c.decodeIfPresent(Bool.self, forKey: .targetEvict) ?? d.targetEvict
        self.aliasShare = try c.decodeIfPresent(Bool.self, forKey: .aliasShare) ?? d.aliasShare
        self.texMipDrop = try c.decodeIfPresent(Int.self, forKey: .texMipDrop) ?? d.texMipDrop
        self.fixBlinkingTrees = try c.decodeIfPresent(Bool.self, forKey: .fixBlinkingTrees) ?? d.fixBlinkingTrees
        self.autoEnterKeys = try c.decodeIfPresent(Bool.self, forKey: .autoEnterKeys) ?? d.autoEnterKeys
        self.customKeys = try c.decodeIfPresent(String.self, forKey: .customKeys) ?? d.customKeys
        self.enableShaderStatus = try c.decodeIfPresent(Bool.self, forKey: .enableShaderStatus) ?? d.enableShaderStatus
        self.enableBinaryArchive = try c.decodeIfPresent(Bool.self, forKey: .enableBinaryArchive) ?? d.enableBinaryArchive
        self.mouseSpeed = try c.decodeIfPresent(MouseSpeedOption.self, forKey: .mouseSpeed) ?? d.mouseSpeed
        self.keymapLayout = try c.decodeIfPresent(KeymapLayout.self, forKey: .keymapLayout) ?? d.keymapLayout
        self.buttonPromptStyle = try c.decodeIfPresent(ButtonPromptStyle.self, forKey: .buttonPromptStyle) ?? d.buttonPromptStyle
        self.upstreamWireOverlay = try c.decodeIfPresent(Bool.self, forKey: .upstreamWireOverlay) ?? d.upstreamWireOverlay
        self.upstreamTargetEvictAny = try c.decodeIfPresent(Bool.self, forKey: .upstreamTargetEvictAny) ?? d.upstreamTargetEvictAny
        self.upstreamMetalAspect16By9 = try c.decodeIfPresent(Bool.self, forKey: .upstreamMetalAspect16By9) ?? d.upstreamMetalAspect16By9
        self.upstreamFGHitchSkip = try c.decodeIfPresent(Bool.self, forKey: .upstreamFGHitchSkip) ?? d.upstreamFGHitchSkip
        self.upstreamTexHeapCache = try c.decodeIfPresent(Bool.self, forKey: .upstreamTexHeapCache) ?? d.upstreamTexHeapCache
        self.disableDoFAndHeatHaze = try c.decodeIfPresent(Bool.self, forKey: .disableDoFAndHeatHaze) ?? false
        self.upstreamSingleClamp = try c.decodeIfPresent(Bool.self, forKey: .upstreamSingleClamp) ?? d.upstreamSingleClamp
        self.upstreamF16RNE = try c.decodeIfPresent(Bool.self, forKey: .upstreamF16RNE) ?? d.upstreamF16RNE
        self.upstreamUpscalerMode = try c.decodeIfPresent(String.self, forKey: .upstreamUpscalerMode) ?? d.upstreamUpscalerMode
        self.upstreamFrameRateCap = try c.decodeIfPresent(Int.self, forKey: .upstreamFrameRateCap) ?? d.upstreamFrameRateCap
        self.upstreamPrewarmOnly = try c.decodeIfPresent(Bool.self, forKey: .upstreamPrewarmOnly) ?? d.upstreamPrewarmOnly
        self.upstreamCanonicalSpans = try c.decodeIfPresent(Bool.self, forKey: .upstreamCanonicalSpans) ?? d.upstreamCanonicalSpans
        self.allowExperimentalFlags = try c.decodeIfPresent(Bool.self, forKey: .allowExperimentalFlags) ?? d.allowExperimentalFlags
        self.overheadMode = try c.decodeIfPresent(LaunchOverheadMode.self, forKey: .overheadMode) ?? d.overheadMode
        self.displaySwitchMode = try c.decodeIfPresent(DisplaySwitchMode.self, forKey: .displaySwitchMode) ?? d.displaySwitchMode
        self.targetDisplayModeNumber = try c.decodeIfPresent(Int.self, forKey: .targetDisplayModeNumber) ?? d.targetDisplayModeNumber
        self.restoreTarget = try c.decodeIfPresent(DisplayRestoreTarget.self, forKey: .restoreTarget) ?? d.restoreTarget
        self.autoBackupBeforeLaunch = try c.decodeIfPresent(Bool.self, forKey: .autoBackupBeforeLaunch) ?? d.autoBackupBeforeLaunch
        self.winMacRepoPath = repo
        self.additionalBackends = try c.decodeIfPresent([BackendProfile].self, forKey: .additionalBackends) ?? d.additionalBackends
        self.gameExePath = try c.decodeIfPresent(String.self, forKey: .gameExePath) ?? d.gameExePath
        self.savesPath = try c.decodeIfPresent(String.self, forKey: .savesPath) ?? detected.savesPath
        self.settingsIniPath = try c.decodeIfPresent(String.self, forKey: .settingsIniPath) ?? detected.settingsIniPath
    }

    public static func preset(_ id: PresetID, base: LaunchConfig? = nil) -> LaunchConfig {
        let repo = base?.winMacRepoPath ?? WinMacDiscovery.preferredDefaultRepoPath()
        let detectedPaths = WinMacDiscovery.detectSavesAndIni(for: repo)
        let extraBackends = base?.additionalBackends ?? []
        let exe = base?.gameExePath ?? DiscoveredCapabilities.defaultGameExePath
        let saves = base?.savesPath ?? detectedPaths.savesPath
        let ini = base?.settingsIniPath ?? detectedPaths.settingsIniPath
        let mouse = base?.mouseSpeed ?? .keepDefault
        let keymap = base?.keymapLayout ?? .auto
        let prompts = base?.buttonPromptStyle ?? .auto
        let overhead = base?.overheadMode ?? .minimizeToMenuBar
        let dispSwitch = base?.displaySwitchMode ?? .keepCurrent
        let targetMode = base?.targetDisplayModeNumber ?? 68
        let restore = base?.restoreTarget ?? .native1512x982
        let autoBackup = base?.autoBackupBeforeLaunch ?? true

        func make(
            preset: PresetID,
            resMode: ResolutionMode,
            outRes: String,
            gfxPreset: GraphicsPresetTier,
            useRS: Bool,
            rs: Double,
            skipProbe: Bool,
            draw: Double,
            crowd: Double,
            traffic: Double,
            retina: Bool,
            presentFilter: PresentFilter,
            mipDrop: Int,
            fixTrees: Bool
        ) -> LaunchConfig {
            LaunchConfig(
                preset: preset,
                useSixteenGBSet: true,
                consoleProfile: .seriesS,
                raysMode: .off,
                resolutionMode: resMode,
                outputResolution: outRes,
                graphicsPreset: gfxPreset,
                useRenderScale: useRS,
                renderScale: rs,
                skipProbeResolve: skipProbe,
                skipComputeHashes: "",
                drawScale: draw,
                crowdDensity: crowd,
                trafficDensity: traffic,
                metalRetina: retina,
                frameGeneration: true,
                frameGenerationClean: true,
                upscaler: .temporal,
                presentFilter: presentFilter,
                fpsOverlay: true,
                hudScale: 2,
                hitchMS: 100,
                residencyDetach: true,
                residencyKeepMS: 250,
                targetEvict: true,
                aliasShare: true,
                texMipDrop: mipDrop,
                fixBlinkingTrees: fixTrees,
                autoEnterKeys: true,
                customKeys: defaultAutoEnterKeys,
                enableShaderStatus: true,
                enableBinaryArchive: false,
                mouseSpeed: mouse,
                keymapLayout: keymap,
                buttonPromptStyle: prompts,
                upstreamWireOverlay: true,
                upstreamTargetEvictAny: true,
                upstreamMetalAspect16By9: true,
                upstreamFGHitchSkip: false,
                upstreamTexHeapCache: false,
                disableDoFAndHeatHaze: false,
                upstreamSingleClamp: true,
                upstreamF16RNE: false,
                upstreamUpscalerMode: "",
                upstreamFrameRateCap: 0,
                upstreamPrewarmOnly: false,
                upstreamCanonicalSpans: false,
                allowExperimentalFlags: false,
                overheadMode: overhead,
                displaySwitchMode: dispSwitch,
                targetDisplayModeNumber: targetMode,
                restoreTarget: restore,
                autoBackupBeforeLaunch: autoBackup,
                winMacRepoPath: repo,
                additionalBackends: extraBackends,
                gameExePath: exe,
                savesPath: saves,
                settingsIniPath: ini
            )
        }

        switch id {
        case .balanced936p:
            // Official verified preset (exact 20261223-step1-cull0 flags):
            // 936p, linear, WINMAC_WAIT_FOR_CULL=0, WINMAC_METAL_SINGLE_CLAMP=1, WINMAC_METAL_GOVERNOR=0, WINMAC_KEYMAP=xbox.
            var cfg = make(
                preset: .balanced936p,
                resMode: .upstreamOutput,
                outRes: "1664x936",
                gfxPreset: .none,
                useRS: false,
                rs: 0.70,
                skipProbe: false,
                draw: 0.60,
                crowd: 0.40,
                traffic: 0.40,
                retina: false,
                presentFilter: .linear,
                mipDrop: 0,
                fixTrees: false
            )
            cfg.keymapLayout = .xbox
            cfg.upstreamSingleClamp = true
            if let base { cfg.disableDoFAndHeatHaze = base.disableDoFAndHeatHaze }
            return cfg
        case .balancedPerformance:
            // Official verified preset (matches receipt "smooth, shimmer-free 720p MetalFX.md",
            // 20261223-175734-smooth-crisp-720p-metalfx.log): 720p, metalfx, uncapped (no 57 FPS cap), cull=0, governor=0.
            var cfg = make(
                preset: .balancedPerformance,
                resMode: .upstreamOutput,
                outRes: "1280x720",
                gfxPreset: .none,
                useRS: false,
                rs: 0.70,
                skipProbe: false,
                draw: 0.60,
                crowd: 0.40,
                traffic: 0.40,
                retina: false,
                presentFilter: .metalfx,
                mipDrop: 0,
                fixTrees: false
            )
            cfg.keymapLayout = .xbox
            cfg.upstreamSingleClamp = true
            if let base { cfg.disableDoFAndHeatHaze = base.disableDoFAndHeatHaze }
            return cfg
        case .detailed:
            // Unverified draft mapped strictly to existing verified flags (no invented env vars).
            var cfg = make(
                preset: .detailed,
                resMode: .upstreamOutput,
                outRes: "1664x936",
                gfxPreset: .none,
                useRS: false,
                rs: 0.70,
                skipProbe: false,
                draw: 0.70,
                crowd: 0.50,
                traffic: 0.50,
                retina: false,
                presentFilter: .metalfx,
                mipDrop: 0,
                fixTrees: false
            )
            cfg.keymapLayout = .xbox
            cfg.upstreamSingleClamp = true
            if let base { cfg.disableDoFAndHeatHaze = base.disableDoFAndHeatHaze }
            return cfg
        case .fullPerformance:
            // Unverified draft mapped strictly to existing verified flags (lighter world detail, no FPS cap, no DRAIN_BEFORE).
            var cfg = make(
                preset: .fullPerformance,
                resMode: .upstreamOutput,
                outRes: "1280x720",
                gfxPreset: .none,
                useRS: false,
                rs: 0.50,
                skipProbe: false,
                draw: 0.45,
                crowd: 0.30,
                traffic: 0.30,
                retina: false,
                presentFilter: .linear,
                mipDrop: 1,
                fixTrees: false
            )
            cfg.keymapLayout = .xbox
            cfg.upstreamSingleClamp = true
            if let base { cfg.disableDoFAndHeatHaze = base.disableDoFAndHeatHaze }
            return cfg
        case .aliveFast:
            // Locked clean baseline: 720p, Retina OFF, linear, xbox keymap, governor=0 guard,
            // WINMAC_DRAIN_BEFORE=4fb41636 strictly OFF, all 3 A/B toggles OFF.
            var cfg = make(
                preset: .aliveFast,
                resMode: .upstreamOutput,
                outRes: "1280x720",
                gfxPreset: .none,
                useRS: false,
                rs: 0.70,
                skipProbe: false,
                draw: 0.60,
                crowd: 0.40,
                traffic: 0.40,
                retina: false,
                presentFilter: .linear,
                mipDrop: 0,
                fixTrees: false
            )
            cfg.keymapLayout = .xbox
            return cfg
        case .forThisMac:
            return forThisMac(profile: MacHardwareDetector.detect(), base: base)
        case .smoothCrisp:
            // LOCKED Golden 50 FPS preset ("For M4 Mac"):
            // 1280x720, metalfx, draw=0.60, crowd=0.40, traffic=0.40, Retina OFF,
            // WINMAC_WAIT_FOR_CULL=0 (4fb41636:cut), WINMAC_METAL_SINGLE_CLAMP=1,
            // WINMAC_METAL_TARGET_EVICT_ANY=1, WINMAC_METAL_GOVERNOR=0, WINMAC_SET=16gb,
            // WINMAC_KEYMAP unset (auto -> play-main-mac.sh uses pc + WINMAC_ONE_PAD=1).
            var cfg = preset(.aliveFast, base: base)
            cfg.preset = .smoothCrisp
            cfg.outputResolution = "1280x720"
            cfg.drawScale = 0.60
            cfg.crowdDensity = 0.40
            cfg.trafficDensity = 0.40
            cfg.metalRetina = false
            cfg.presentFilter = .metalfx
            cfg.upstreamSingleClamp = true
            cfg.upstreamTargetEvictAny = true
            cfg.keymapLayout = .auto
            cfg.fixBlinkingTrees = false
            // Preserve current A/B flags from base if provided
            if let base {
                cfg.upstreamFGHitchSkip = base.upstreamFGHitchSkip
                cfg.upstreamTexHeapCache = base.upstreamTexHeapCache
                cfg.disableDoFAndHeatHaze = base.disableDoFAndHeatHaze
            }
            return cfg
        case .calmTrees:
            // "M4 Mac Performance": same 720p MetalFX base with lighter 0.50/0.30/0.30 density
            // and WINMAC_WAIT_FOR_CULL=1 (4fb41636, wait=true) for lower hitches & calm distant foliage.
            var cfg = preset(.smoothCrisp, base: base)
            cfg.preset = .calmTrees
            cfg.drawScale = 0.50
            cfg.crowdDensity = 0.30
            cfg.trafficDensity = 0.30
            cfg.keymapLayout = .auto
            cfg.fixBlinkingTrees = true
            return cfg
        case .ab1FGHitchSkip:
            var cfg = preset(.aliveFast, base: base)
            cfg.preset = .ab1FGHitchSkip
            cfg.upstreamFGHitchSkip = true
            return cfg
        case .ab2TexHeapCache:
            var cfg = preset(.aliveFast, base: base)
            cfg.preset = .ab2TexHeapCache
            cfg.upstreamTexHeapCache = true
            return cfg
        case .ab3WaitForCull:
            var cfg = preset(.aliveFast, base: base)
            cfg.preset = .ab3WaitForCull
            cfg.fixBlinkingTrees = true
            return cfg
        case .alive:
            return make(
                preset: .alive,
                resMode: .upstreamOutput,
                outRes: "1280x720",
                gfxPreset: .none,
                useRS: false,
                rs: 0.70,
                skipProbe: false,
                draw: 0.70,
                crowd: 0.50,
                traffic: 0.50,
                retina: false, // Default OFF so 720p Alive isn't bottlenecked by 2x Retina backing
                presentFilter: .metalfx,
                mipDrop: 0,
                fixTrees: false
            )
        case .sharpSmooth:
            // Uses WINMAC_GRAPHICS_PRESET=inspect so WINMAC_OUTPUT_SIZE=1664x936 applies
            // output res + UI pool patch with zero 30 FPS clamp or visual downgrades.
            return make(
                preset: .sharpSmooth,
                resMode: .forkOutputSize,
                outRes: "1664x936",
                gfxPreset: .inspect,
                useRS: true,
                rs: 0.56,
                skipProbe: false,
                draw: 0.60,
                crowd: 0.40,
                traffic: 0.40,
                retina: false,
                presentFilter: .metalfx,
                mipDrop: 1,
                fixTrees: false
            )
        case .maxSmooth:
            return make(
                preset: .maxSmooth,
                resMode: .forkOutputSize,
                outRes: "1280x720",
                gfxPreset: .low,
                useRS: true,
                rs: 0.50,
                skipProbe: true,
                draw: 0.45,
                crowd: 0.30,
                traffic: 0.30,
                retina: false,
                presentFilter: .linear,
                mipDrop: 1,
                fixTrees: false
            )
        case .custom:
            var copy = base ?? preset(.aliveFast)
            copy.preset = .custom
            return copy
        }
    }

    /// Generates the auto-detected "For This Mac" preset across unified-memory tiers:
    /// - `<= 12 GB` (8 GB class): lowest safe `16gb` 720p (`0.50/0.30/0.30`, `cull=0`)
    /// - `16 GB`: exact locked golden 50 FPS preset (`1280x720`, `metalfx`, `0.60/0.40/0.40`, `cull=0`)
    /// - `24–32 GB`: `1664x936`, `metalfx`, `Retina=0`, `0.60/0.40/0.40`, `cull=0`, `RAYS=0`
    /// - `36 GB+`: `1920x1080`, `metalfx`, `Retina=0`, `0.70/0.50/0.50`, `cull=1`, `RAYS=0`
    public static func forThisMac(profile: MacHardwareProfile, base: LaunchConfig? = nil) -> LaunchConfig {
        var cfg = preset(.smoothCrisp, base: base)
        cfg.preset = .forThisMac
        cfg.useSixteenGBSet = true
        cfg.raysMode = .off
        cfg.metalRetina = false
        cfg.presentFilter = .metalfx
        cfg.upstreamSingleClamp = true
        cfg.upstreamTargetEvictAny = true
        cfg.keymapLayout = .auto

        if profile.memoryGB > 0 && profile.memoryGB <= 12 {
            cfg.outputResolution = "1280x720"
            cfg.drawScale = 0.50
            cfg.crowdDensity = 0.30
            cfg.trafficDensity = 0.30
            cfg.fixBlinkingTrees = false
        } else if profile.memoryGB >= 36 {
            cfg.outputResolution = "1920x1080"
            cfg.drawScale = 0.70
            cfg.crowdDensity = 0.50
            cfg.trafficDensity = 0.50
            cfg.fixBlinkingTrees = true
        } else if profile.memoryGB >= 24 {
            cfg.outputResolution = "1664x936"
            cfg.drawScale = 0.60
            cfg.crowdDensity = 0.40
            cfg.trafficDensity = 0.40
            cfg.fixBlinkingTrees = false
        } else {
            // 16 GB (or unrecognized fallback): exact locked golden 50 FPS preset
            cfg.outputResolution = "1280x720"
            cfg.drawScale = 0.60
            cfg.crowdDensity = 0.40
            cfg.trafficDensity = 0.40
            cfg.fixBlinkingTrees = false
        }
        return cfg
    }

    public var resolutionSummary: String {
        switch resolutionMode {
        case .titleDefault:
            return "1920x1080 (stock)"
        case .upstreamOutput:
            return outputResolution + " (WINMAC_OUTPUT)"
        case .forkOutputSize:
            let rs = useRenderScale ? String(format: " @ %.2fx", renderScale) : ""
            return "\(outputResolution)\(rs) (UI pool)"
        }
    }

    /// Generates ONLY environment variables confirmed supported by `supportedFlags`.
    /// Hard-blocked M4 flags and conflicting WINMAC_OUTPUT / WINMAC_OUTPUT_SIZE are never emitted.
    public func buildEnvironment(supportedFlags: Set<String> = DiscoveredCapabilities.verifiedFlagNames) -> [(key: String, value: String)] {
        var env: [(key: String, value: String)] = []

        func append(_ key: String, _ value: String) {
            guard supportedFlags.contains(key) else { return }
            guard !DiscoveredCapabilities.hardBlockedFlagNames.contains(key) else { return }
            env.append((key, value))
        }

        if useSixteenGBSet {
            append("WINMAC_SET", "16gb")
            // Governor guard: tools/macos/sets/16gb.txt turns on WINMAC_METAL_GOVERNOR=1 unless explicitly overridden to 0.
            append("WINMAC_METAL_GOVERNOR", "0")
        }

        let isUpstreamMain = supportedFlags.contains("WINMAC_WIRE_OVERLAY")
            || supportedFlags.contains("WINMAC_METAL_ASPECT_16_9")
            || supportedFlags.contains("WINMAC_UPSCALER_MODE")

        let effectiveConsole: ConsoleProfile = allowExperimentalFlags ? consoleProfile : .seriesS
        if !(isUpstreamMain && effectiveConsole == .seriesS) {
            append("WINMAC_CONSOLE", effectiveConsole.rawValue)
        }

        let effectiveRays: RaysMode = allowExperimentalFlags ? raysMode : .off
        if !(isUpstreamMain && effectiveRays == .off) {
            append("RAYS", effectiveRays.rawValue)
        }

        let supportsForkRes = supportedFlags.contains("WINMAC_OUTPUT_SIZE") && supportedFlags.contains("WINMAC_GRAPHICS_PRESET")

        // Never emit both WINMAC_OUTPUT and WINMAC_OUTPUT_SIZE.
        switch resolutionMode {
        case .titleDefault:
            if graphicsPreset != .none {
                append("WINMAC_GRAPHICS_PRESET", graphicsPreset.rawValue)
            }
        case .upstreamOutput:
            append("WINMAC_OUTPUT", outputResolution)
            if graphicsPreset != .none {
                append("WINMAC_GRAPHICS_PRESET", graphicsPreset.rawValue)
            }
        case .forkOutputSize:
            if supportsForkRes {
                // hooks.rs requires WINMAC_GRAPHICS_PRESET to be set for WINMAC_OUTPUT_SIZE to take effect.
                let requiredPreset: GraphicsPresetTier = (graphicsPreset == .none) ? .inspect : graphicsPreset
                append("WINMAC_GRAPHICS_PRESET", requiredPreset.rawValue)
                append("WINMAC_OUTPUT_SIZE", outputResolution)
            } else {
                // Graceful fallback on upstream backends without fork output flags
                append("WINMAC_OUTPUT", outputResolution)
            }
        }

        if useRenderScale {
            let clamped = min(max(renderScale, 0.25), 1.0)
            append("WINMAC_RENDER_SCALE", String(format: "%.2f", clamped))
        }

        // WINMAC_SKIP_PROBE_RESOLVE only works when ambient estimate is active (RAYS=0).
        if skipProbeResolve && effectiveRays == .off {
            append("WINMAC_SKIP_PROBE_RESOLVE", "1")
        }

        let trimmedHashes = skipComputeHashes
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: ",")
        if !trimmedHashes.isEmpty {
            append("WINMAC_SKIP_COMPUTE_HASHES", trimmedHashes)
        }

        append("WINMAC_DRAW_SCALE", String(format: "%.2f", min(max(drawScale, 0.2), 1.5)))
        append("WINMAC_CROWD_DENSITY", String(format: "%.2f", min(max(crowdDensity, 0.0), 1.5)))
        append("WINMAC_TRAFFIC_DENSITY", String(format: "%.2f", min(max(trafficDensity, 0.0), 1.5)))

        if !(isUpstreamMain && metalRetina) {
            append("WINMAC_METAL_RETINA", metalRetina ? "1" : "0")
        }
        append("WINMAC_FIDELITYFX_METALFX", upscaler.rawValue)
        append("WINMAC_METALFX_FG", frameGeneration ? "1" : "0")
        append("WINMAC_METALFX_FG_CLEAN", frameGenerationClean ? "1" : "0")
        append("WINMAC_METAL_PRESENT_FILTER", presentFilter.rawValue)
        append("WINMAC_METAL_FPS_OVERLAY", fpsOverlay ? "1" : "0")
        append("WINMAC_METAL_HUD_SCALE", String(min(max(hudScale, 1), 6)))
        append("WINMAC_METAL_HITCH_MS", String(max(hitchMS, 0)))

        // On upstream main, these memory/residency switches are already launcher-default ON — omit to avoid flag soup.
        if !(isUpstreamMain && residencyDetach) {
            append("WINMAC_METAL_RESIDENCY_DETACH", residencyDetach ? "1" : "0")
        }
        if residencyKeepMS >= 0 && !(isUpstreamMain && residencyKeepMS == 250) {
            append("WINMAC_METAL_RESIDENCY_KEEP", String(residencyKeepMS))
        }
        if !(isUpstreamMain && targetEvict) {
            append("WINMAC_METAL_TARGET_EVICT", targetEvict ? "1" : "0")
        }
        if !(isUpstreamMain && aliasShare) {
            append("WINMAC_METAL_ALIAS_SHARE", aliasShare ? "1" : "0")
        }
        if !(isUpstreamMain && texMipDrop == 0) {
            append("WINMAC_METAL_TEX_MIP_DROP", String(min(max(texMipDrop, 0), 3)))
        }

        // Fix Blinking Distant Trees (Apple M4): prefer WINMAC_WAIT_FOR_CULL=1 if supported, else WINMAC_DRAIN_BEFORE=4fb41636.
        // Official presets, For M4 Mac (smoothCrisp), and For This Mac explicitly emit WINMAC_WAIT_FOR_CULL=0 when off.
        if fixBlinkingTrees {
            if supportedFlags.contains("WINMAC_WAIT_FOR_CULL") {
                append("WINMAC_WAIT_FOR_CULL", "1")
            } else if supportedFlags.contains("WINMAC_DRAIN_BEFORE") {
                append("WINMAC_DRAIN_BEFORE", DiscoveredCapabilities.drainBeforeMeshletHash)
            }
        } else if (preset.isOfficial || preset == .smoothCrisp || preset == .forThisMac) && supportedFlags.contains("WINMAC_WAIT_FOR_CULL") {
            append("WINMAC_WAIT_FOR_CULL", "0")
        }

        // Upstream-only flags (only emitted when discovered in active backend)
        if !upstreamWireOverlay {
            append("WINMAC_WIRE_OVERLAY", "0") // default ON; =0 disables
        }
        if !upstreamTargetEvictAny {
            append("WINMAC_METAL_TARGET_EVICT_ANY", "0") // default ON; =0 disables
        }
        if !upstreamMetalAspect16By9 {
            append("WINMAC_METAL_ASPECT_16_9", "0") // default ON (Fit); =0 stretches
        }
        if upstreamFGHitchSkip {
            append("WINMAC_METALFX_FG_HITCH_SKIP", "1")
        }
        if upstreamTexHeapCache {
            append("WINMAC_METAL_TEX_HEAP_CACHE", "1")
        }
        if disableDoFAndHeatHaze {
            append("WINMAC_DEPTH_OF_FIELD", "0")
            append("WINMAC_HEAT_HAZE", "0")
        }
        if upstreamSingleClamp {
            append("WINMAC_METAL_SINGLE_CLAMP", "1")
        }
        if upstreamF16RNE {
            append("WINMAC_METAL_F16_RNE", "1")
        }
        let trimmedUpscalerMode = upstreamUpscalerMode.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedUpscalerMode.isEmpty && trimmedUpscalerMode.lowercased() != "balanced" {
            append("WINMAC_UPSCALER_MODE", trimmedUpscalerMode)
        }
        if upstreamFrameRateCap >= 10 && upstreamFrameRateCap <= 240 {
            append("WINMAC_FRAME_RATE", String(upstreamFrameRateCap))
        }
        if upstreamPrewarmOnly {
            append("WINMAC_PREWARM", "only")
        }
        if allowExperimentalFlags && upstreamCanonicalSpans {
            append("WINMAC_METAL_CANONICAL_SPANS", "1")
        }

        if autoEnterKeys {
            let trimmed = customKeys.trimmingCharacters(in: .whitespacesAndNewlines)
            append("WINMAC_KEYS", trimmed.isEmpty ? Self.defaultAutoEnterKeys : trimmed)
        } else {
            append("WINMAC_KEYS", "")
        }

        if enableShaderStatus {
            append("PIXELRUSH_SHADER_STATUS", "1")
        }
        if enableBinaryArchive {
            append("PIXELRUSH_BINARY_ARCHIVE", "1")
        }

        // Only emit WINMAC_KEYMAP / WINMAC_PROMPTS when explicitly chosen (Auto leaves backend default untouched).
        if keymapLayout != .auto {
            append("WINMAC_KEYMAP", keymapLayout.rawValue)
        }
        if buttonPromptStyle != .auto {
            append("WINMAC_PROMPTS", buttonPromptStyle.rawValue)
        }

        append("WINMAC_GAME_EXE", gameExePath)
        return env
    }

    /// Generates explicit matching settings.ini values (since non-default values override WINMAC_*).
    public func expectedSettingsIni(preservingMouseSpeed existingMouseSpeed: String? = nil) -> SettingsIniValues {
        let resolvedMouse: String
        if mouseSpeed == .keepDefault, let existingMouseSpeed, !existingMouseSpeed.isEmpty {
            resolvedMouse = existingMouseSpeed
        } else {
            resolvedMouse = mouseSpeed.rawValue
        }
        return SettingsIniValues(
            upscaler: upscaler.settingsIniValue,
            frameGeneration: frameGeneration ? "on" : "off",
            frameGenerationCleanup: frameGenerationClean ? "on" : "off",
            presentFilter: presentFilter.rawValue,
            frameCounter: fpsOverlay ? "on" : "off",
            mouseSpeed: resolvedMouse
        )
    }

    /// Warnings shown before launching or in Dry Run.
    public func validationWarnings(supportedFlags: Set<String> = DiscoveredCapabilities.verifiedFlagNames) -> [String] {
        var warnings: [String] = []
        if !aliasShare {
            warnings.append("WINMAC_METAL_ALIAS_SHARE=0 uses ~1 GiB extra unified GPU memory on 16 GB M4.")
        }
        if consoleProfile == .seriesX && allowExperimentalFlags {
            warnings.append("WINMAC_CONSOLE=series-x increases memory and GPU load significantly on 16 GB M4.")
        }
        if raysMode != .off && allowExperimentalFlags {
            warnings.append("Ray tracing (\(raysMode.rawValue)) increases shader translation time and lowers FPS on M4.")
        }
        if resolutionMode == .forkOutputSize {
            if !supportedFlags.contains("WINMAC_OUTPUT_SIZE") {
                warnings.append("Selected backend does not support fork WINMAC_OUTPUT_SIZE; falling back to WINMAC_OUTPUT=\(outputResolution).")
            } else if graphicsPreset == .none {
                warnings.append("WINMAC_OUTPUT_SIZE requires WINMAC_GRAPHICS_PRESET; M4Vice automatically sets inspect (no visual change, no FPS cap).")
            }
        }
        if supportedFlags.contains("WINMAC_GRAPHICS_PRESET") && graphicsPreset.capsTo30FPS {
            warnings.append("WINMAC_GRAPHICS_PRESET=\(graphicsPreset.rawValue) clamps title frame_rate to 30 FPS (MetalFX FG can still double shown rate).")
        }
        if fixBlinkingTrees && !supportedFlags.contains("WINMAC_WAIT_FOR_CULL") && supportedFlags.contains("WINMAC_DRAIN_BEFORE") {
            warnings.append("WINMAC_DRAIN_BEFORE=4fb41636 waits for the GPU before meshlet cull — stalled base M4 to ~10.9 real FPS / 250 hitches. Keep OFF unless testing!")
        }
        if skipProbeResolve && raysMode != .off {
            warnings.append("WINMAC_SKIP_PROBE_RESOLVE only applies when RAYS=0; omitted automatically.")
        }
        if frameGeneration && upscaler != .temporal {
            warnings.append("MetalFX frame generation requires WINMAC_FIDELITYFX_METALFX=temporal.")
        }
        if enableBinaryArchive && supportedFlags.contains("PIXELRUSH_BINARY_ARCHIVE") {
            warnings.append("PIXELRUSH_BINARY_ARCHIVE=1 overrides PixelRush's default hang workaround for mesh pipeline archives.")
        }
        if disableDoFAndHeatHaze && (supportedFlags.contains("WINMAC_DEPTH_OF_FIELD") || supportedFlags.contains("WINMAC_HEAT_HAZE")) {
            warnings.append("Disabling depth_of_field + heat_haze changes the shader cache key — expect one-time shader re-translation on next launch.")
        }
        if texMipDrop >= 2 {
            warnings.append("WINMAC_METAL_TEX_MIP_DROP=\(texMipDrop) may cause colored noise on character skin textures.")
        }
        return warnings
    }

    public static func shellQuote(_ value: String) -> String {
        if value.isEmpty { return "''" }
        let safe = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "_-./:=,@%"))
        if value.unicodeScalars.allSatisfy({ safe.contains($0) }) {
            return value
        }
        return "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    public func makeLogTag(date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return "\(formatter.string(from: date))-\(preset.logTag)"
    }

    public func buildShellCommand(
        logTag: String,
        includeCD: Bool = true,
        supportedFlags: Set<String> = DiscoveredCapabilities.verifiedFlagNames
    ) -> String {
        let envPrefix = buildEnvironment(supportedFlags: supportedFlags)
            .map { "\($0.key)=\(Self.shellQuote($0.value))" }
            .joined(separator: " ")
        let invocation = "\(envPrefix) tools/macos/play-logged.sh \(Self.shellQuote(logTag))"
        if includeCD {
            return "cd \(Self.shellQuote(winMacRepoPath)) && \(invocation)"
        }
        return invocation
    }

    public static func fullUserPATH(inherited: String = ProcessInfo.processInfo.environment["PATH"] ?? "") -> String {
        let base = ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin", "/usr/sbin", "/sbin"]
        var seen = Set<String>()
        var result: [String] = []
        for entry in base + inherited.split(separator: ":").map(String.init) {
            guard !entry.isEmpty, seen.insert(entry).inserted else { continue }
            result.append(entry)
        }
        return result.joined(separator: ":")
    }
}
