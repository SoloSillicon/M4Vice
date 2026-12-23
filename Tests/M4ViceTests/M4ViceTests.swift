import Foundation
import Testing
@testable import M4ViceCore

@Suite("M4ViceCore Unit Tests")
struct M4ViceCoreTests {

    @Test("All 4 presets emit only verified flags, never hard-blocked flags, and never default WINMAC_DRAIN_BEFORE")
    func presetsEmitOnlyVerifiedFlags() {
        for presetID in [PresetID.aliveFast, .alive, .sharpSmooth, .maxSmooth] {
            let cfg = LaunchConfig.preset(presetID)
            let env = cfg.buildEnvironment(supportedFlags: DiscoveredCapabilities.verifiedFlagNames)
            let dict = Dictionary(uniqueKeysWithValues: env)

            for (key, _) in env {
                #expect(DiscoveredCapabilities.verifiedFlagNames.contains(key), "Unverified flag emitted: \(key)")
                #expect(!DiscoveredCapabilities.hardBlockedFlagNames.contains(key), "Blocked flag emitted: \(key)")
            }

            // WINMAC_DRAIN_BEFORE=4fb41636 must NOT be enabled by default on any preset
            #expect(dict["WINMAC_DRAIN_BEFORE"] == nil, "Preset \(presetID) must not enable WINMAC_DRAIN_BEFORE by default")

            // Never emit both WINMAC_OUTPUT and WINMAC_OUTPUT_SIZE
            let hasOutput = dict["WINMAC_OUTPUT"] != nil
            let hasOutputSize = dict["WINMAC_OUTPUT_SIZE"] != nil
            #expect(!(hasOutput && hasOutputSize), "Preset \(presetID) emitted both WINMAC_OUTPUT and WINMAC_OUTPUT_SIZE")

            // If WINMAC_OUTPUT_SIZE is set, WINMAC_GRAPHICS_PRESET must also be set
            if hasOutputSize {
                #expect(dict["WINMAC_GRAPHICS_PRESET"] != nil && !dict["WINMAC_GRAPHICS_PRESET"]!.isEmpty)
            }

            // Always 16gb + series-s + RAYS=0 by default
            #expect(dict["WINMAC_SET"] == "16gb")
            #expect(dict["WINMAC_CONSOLE"] == "series-s")
            #expect(dict["RAYS"] == "0")
            #expect(dict["PIXELRUSH_SHADER_STATUS"] == "1")
            // All 4 presets default Retina OFF for 16 GB M4 throughput
            #expect(dict["WINMAC_METAL_RETINA"] == "0")
        }

        // Alive Fast (720p Clean) exact checks
        let af = Dictionary(uniqueKeysWithValues: LaunchConfig.preset(.aliveFast).buildEnvironment())
        #expect(af["WINMAC_GRAPHICS_PRESET"] == nil) // Full stock shadows — no shadows preset artifacts
        #expect(af["WINMAC_OUTPUT"] == "1280x720")
        #expect(af["WINMAC_METAL_RETINA"] == "0")
        #expect(af["WINMAC_METAL_TEX_MIP_DROP"] == "0")
        #expect(af["WINMAC_DRAW_SCALE"] == "0.60")
        #expect(af["WINMAC_CROWD_DENSITY"] == "0.40")
        #expect(af["WINMAC_TRAFFIC_DENSITY"] == "0.40")
        #expect(af["WINMAC_METAL_RESIDENCY_DETACH"] == "1")
        #expect(af["WINMAC_METAL_TARGET_EVICT"] == "1")
        #expect(af["WINMAC_METAL_ALIAS_SHARE"] == "1")
        #expect(af["WINMAC_METAL_PRESENT_FILTER"] == "linear")
        #expect(af["WINMAC_DRAIN_BEFORE"] == nil)

        let afIni = LaunchConfig.preset(.aliveFast).expectedSettingsIni()
        #expect(afIni.upscaler == "temporal")
        #expect(afIni.frameGeneration == "on")
        #expect(afIni.frameGenerationCleanup == "on")
        #expect(afIni.presentFilter == "linear")
        #expect(afIni.frameCounter == "on")

        let alive = Dictionary(uniqueKeysWithValues: LaunchConfig.preset(.alive).buildEnvironment())
        #expect(alive["WINMAC_OUTPUT"] == "1280x720")
        #expect(alive["WINMAC_GRAPHICS_PRESET"] == nil)
        #expect(alive["WINMAC_METAL_RETINA"] == "0")

        let sharp = Dictionary(uniqueKeysWithValues: LaunchConfig.preset(.sharpSmooth).buildEnvironment())
        #expect(sharp["WINMAC_OUTPUT_SIZE"] == "1664x936")
        #expect(sharp["WINMAC_GRAPHICS_PRESET"] == "inspect")
        #expect(sharp["WINMAC_RENDER_SCALE"] == "0.56")

        let smooth = Dictionary(uniqueKeysWithValues: LaunchConfig.preset(.maxSmooth).buildEnvironment())
        #expect(smooth["WINMAC_OUTPUT_SIZE"] == "1280x720")
        #expect(smooth["WINMAC_GRAPHICS_PRESET"] == "low")
        #expect(smooth["WINMAC_SKIP_PROBE_RESOLVE"] == "1")
    }

    @Test("Distant trees fix routes to WINMAC_DRAIN_BEFORE=4fb41636 on c5e5aa9 and WINMAC_WAIT_FOR_CULL=1 on upstream")
    func distantTreesFixRouting() {
        var cfg = LaunchConfig.preset(.aliveFast)
        cfg.fixBlinkingTrees = true

        // c5e5aa9 has WINMAC_DRAIN_BEFORE but not WINMAC_WAIT_FOR_CULL
        let forkEnv = Dictionary(uniqueKeysWithValues: cfg.buildEnvironment(supportedFlags: DiscoveredCapabilities.verifiedFlagNames))
        #expect(forkEnv["WINMAC_DRAIN_BEFORE"] == "4fb41636")
        #expect(forkEnv["WINMAC_WAIT_FOR_CULL"] == nil)
        #expect(cfg.validationWarnings(supportedFlags: DiscoveredCapabilities.verifiedFlagNames).contains { $0.contains("10.9") })

        // Upstream build with WINMAC_WAIT_FOR_CULL prefers WINMAC_WAIT_FOR_CULL=1
        var upstreamFlags = DiscoveredCapabilities.verifiedFlagNames
        upstreamFlags.insert("WINMAC_WAIT_FOR_CULL")
        let upstreamEnv = Dictionary(uniqueKeysWithValues: cfg.buildEnvironment(supportedFlags: upstreamFlags))
        #expect(upstreamEnv["WINMAC_WAIT_FOR_CULL"] == "1")
        #expect(upstreamEnv["WINMAC_DRAIN_BEFORE"] == nil)
    }

    @Test("Multi-backend capability gating strips fork-only flags on upstream and upstream-only flags on c5e5aa9")
    func multiBackendCapabilityGating() {
        var cfg = LaunchConfig.preset(.maxSmooth)
        cfg.fixBlinkingTrees = true
        cfg.skipComputeHashes = "deadbeef"
        cfg.upstreamWireOverlay = false
        cfg.upstreamTargetEvictAny = false
        cfg.upstreamMetalAspect16By9 = true
        cfg.upstreamUpscalerMode = "55%"
        cfg.upstreamFrameRateCap = 40
        cfg.upstreamPrewarmOnly = true
        cfg.upstreamFGHitchSkip = true

        // On c5e5aa9: NO upstream-only flags may appear
        let forkEnv = Dictionary(uniqueKeysWithValues: cfg.buildEnvironment(supportedFlags: DiscoveredCapabilities.verifiedFlagNames))
        for flag in ["WINMAC_WIRE_OVERLAY", "WINMAC_METAL_TARGET_EVICT_ANY", "WINMAC_METAL_ASPECT_16_9", "WINMAC_UPSCALER_MODE", "WINMAC_FRAME_RATE", "WINMAC_PREWARM", "WINMAC_METALFX_FG_HITCH_SKIP"] {
            #expect(forkEnv[flag] == nil, "Upstream flag \(flag) leaked onto c5e5aa9!")
        }

        // On upstream (no fork flags): NO fork-only flags may appear, and upstream default-ON flags emit =0 when disabled
        let upstreamOnlyFlags: Set<String> = [
            "WINMAC_SET", "WINMAC_CONSOLE", "RAYS", "WINMAC_OUTPUT", "WINMAC_GAME_EXE",
            "WINMAC_WIRE_OVERLAY", "WINMAC_METAL_TARGET_EVICT_ANY", "WINMAC_METAL_ASPECT_16_9",
            "WINMAC_UPSCALER_MODE", "WINMAC_FRAME_RATE", "WINMAC_PREWARM", "WINMAC_METALFX_FG_HITCH_SKIP",
            "WINMAC_WAIT_FOR_CULL"
        ]
        let upEnv = Dictionary(uniqueKeysWithValues: cfg.buildEnvironment(supportedFlags: upstreamOnlyFlags))
        for forkFlag in DiscoveredCapabilities.forkOnlyFlagNames {
            #expect(upEnv[forkFlag] == nil, "Fork flag \(forkFlag) leaked onto upstream!")
        }
        #expect(upEnv["WINMAC_OUTPUT"] == "1280x720") // Graceful fallback from WINMAC_OUTPUT_SIZE
        #expect(upEnv["WINMAC_WIRE_OVERLAY"] == "0")
        #expect(upEnv["WINMAC_METAL_TARGET_EVICT_ANY"] == "0")
        #expect(upEnv["WINMAC_METAL_ASPECT_16_9"] == nil) // Default ON omitted (zero flag soup)
        #expect(upEnv["WINMAC_CONSOLE"] == nil) // Default series-s omitted on upstream main
        #expect(upEnv["RAYS"] == nil) // Default 0 omitted on upstream main
        #expect(upEnv["WINMAC_UPSCALER_MODE"] == "55%")
        #expect(upEnv["WINMAC_FRAME_RATE"] == "40")
        #expect(upEnv["WINMAC_PREWARM"] == "only")
        #expect(upEnv["WINMAC_METALFX_FG_HITCH_SKIP"] == "1")
        #expect(upEnv["WINMAC_WAIT_FOR_CULL"] == "1")

        // When user explicitly disables Aspect 16:9 (stretch), emit =0
        cfg.upstreamMetalAspect16By9 = false
        let stretchEnv = Dictionary(uniqueKeysWithValues: cfg.buildEnvironment(supportedFlags: upstreamOnlyFlags))
        #expect(stretchEnv["WINMAC_METAL_ASPECT_16_9"] == "0")
    }

    @Test("Benchmark preset inference from log filename, Markdown card, and row deletion")
    func benchmarkPresetInferenceAndDeletion() {
        #expect(BenchScorer.inferPresetTitle(fromLogFileName: "20261223-150000-alive-fast-720p.log") == PresetID.aliveFast.title)
        #expect(BenchScorer.inferPresetTitle(fromLogFileName: "20261223-150000-alive-720p.log") == PresetID.alive.title)
        #expect(BenchScorer.inferPresetTitle(fromLogFileName: "20261223-150500-sharp-936p.log") == PresetID.sharpSmooth.title)
        #expect(BenchScorer.inferPresetTitle(fromLogFileName: "20261223-151000-m4-potential-720p.log") == "M4 Potential (Legacy)")
        #expect(BenchScorer.inferPresetTitle(fromLogFileName: "20261223-151500-max-smooth-720p.log") == PresetID.maxSmooth.title)
        #expect(BenchScorer.inferPresetTitle(fromLogFileName: "20261223-152000-smooth-720p.log") == PresetID.maxSmooth.title)
        #expect(BenchScorer.inferPresetTitle(fromLogFileName: "20261223-152500-manual.log") == PresetID.custom.title)

        let r1 = BenchmarkRecord(presetTitle: "Alive Fast (720p Clean)", resolutionSummary: "1280x720", logFileName: "20261223-alive-fast-720p.log", sampleCount: 12, minFPS: 18.2, p5FPS: 18.5, p10FPS: 19.0, medianFPS: 21.4, meanFPS: 21.2, pct20: 75, pct25: 0, pct30: 0, hitchCount: 4, peakRAMGB: 12.1, source: "score-bench.sh")
        let card = BenchScorer.markdownBenchmarkCard(
            record: r1,
            macOSVersion: "Version 27.3.1",
            backendLabel: "WinMac-16GB",
            commit: "c5e5aa9",
            flagsSummary: "WINMAC_SET=16gb WINMAC_OUTPUT=1280x720"
        )
        #expect(card.contains("Apple M4"))
        #expect(card.contains("16 GB unified memory"))
        #expect(card.contains("c5e5aa9"))
        #expect(card.contains("21.4"))
        #expect(card.contains("12.1 GB"))
        #expect(card.contains("20261223-alive-fast-720p.log"))

        let r2 = BenchmarkRecord(presetTitle: "B", resolutionSummary: "936p", logFileName: "b.log", sampleCount: 3, minFPS: 18, p5FPS: 18, p10FPS: 18, medianFPS: 19, meanFPS: 19, pct20: 0, pct25: 0, pct30: 0, hitchCount: 1, peakRAMGB: 11, source: "test")
        let remaining = BenchScorer.removeRecord(id: r1.id, from: [r1, r2])
        #expect(remaining.count == 1)
        #expect(remaining.first?.id == r2.id)
    }

    @Test("Default-ON flags emit explicit 0 when disabled and WINMAC_KEYS respects toggle")
    func defaultOnFlagsAndKeys() {
        var cfg = LaunchConfig.preset(.alive)
        cfg.fpsOverlay = false
        cfg.residencyDetach = false
        cfg.targetEvict = false
        cfg.aliasShare = false
        cfg.autoEnterKeys = false

        let dict = Dictionary(uniqueKeysWithValues: cfg.buildEnvironment())
        #expect(dict["WINMAC_METAL_FPS_OVERLAY"] == "0")
        #expect(dict["WINMAC_METAL_RESIDENCY_DETACH"] == "0")
        #expect(dict["WINMAC_METAL_TARGET_EVICT"] == "0")
        #expect(dict["WINMAC_METAL_ALIAS_SHARE"] == "0")
        #expect(dict["WINMAC_KEYS"] == "")
        #expect(cfg.validationWarnings().contains { $0.contains("WINMAC_METAL_ALIAS_SHARE=0") })
    }

    @Test("Shell escaping preserves GTA VI path with space")
    func shellEscapingWithSpaces() {
        let cfg = LaunchConfig.preset(.alive)
        let cmd = cfg.buildShellCommand(logTag: "20261223-test-alive")
        #expect(cmd.contains("WINMAC_GAME_EXE='\(DiscoveredCapabilities.defaultGameExePath)'"))
        #expect(cmd.contains("tools/macos/play-logged.sh 20261223-test-alive"))
        #expect(cmd.hasPrefix("cd \(cfg.winMacRepoPath) && "))
    }

    @Test("Keymap defaults to xbox on Alive Fast, stays omitted on Auto, and respects backend support")
    func keymapAndPromptsBehavior() {
        var cfg = LaunchConfig.preset(.aliveFast)
        #expect(cfg.keymapLayout == .xbox)
        #expect(cfg.upstreamFGHitchSkip == false)
        #expect(cfg.upstreamTexHeapCache == false)
        #expect(cfg.fixBlinkingTrees == false)

        let defaultEnv = Dictionary(uniqueKeysWithValues: cfg.buildEnvironment(supportedFlags: DiscoveredCapabilities.verifiedFlagNames))
        #expect(defaultEnv["WINMAC_KEYMAP"] == "xbox")
        #expect(defaultEnv["WINMAC_DRAIN_BEFORE"] == nil)
        #expect(defaultEnv["WINMAC_METAL_GOVERNOR"] == "0")
        #expect(defaultEnv["WINMAC_METALFX_FG_HITCH_SKIP"] == nil)
        #expect(defaultEnv["WINMAC_METAL_TEX_HEAP_CACHE"] == nil)

        cfg.keymapLayout = .auto
        let autoEnv = Dictionary(uniqueKeysWithValues: cfg.buildEnvironment(supportedFlags: DiscoveredCapabilities.verifiedFlagNames))
        #expect(autoEnv["WINMAC_KEYMAP"] == nil)
        #expect(autoEnv["WINMAC_PROMPTS"] == nil)

        cfg.keymapLayout = .xbox
        cfg.buttonPromptStyle = .playstation
        let forkEnv = Dictionary(uniqueKeysWithValues: cfg.buildEnvironment(supportedFlags: DiscoveredCapabilities.verifiedFlagNames))
        #expect(forkEnv["WINMAC_KEYMAP"] == "xbox")
        #expect(forkEnv["WINMAC_PROMPTS"] == nil) // Not in c5e5aa9

        var m4Flags = DiscoveredCapabilities.verifiedFlagNames
        m4Flags.insert("WINMAC_PROMPTS")
        m4Flags.insert("WINMAC_METALFX_FG_HITCH_SKIP")
        m4Flags.insert("WINMAC_METAL_TEX_HEAP_CACHE")
        m4Flags.insert("WINMAC_WAIT_FOR_CULL")
        let m4EnvDefault = Dictionary(uniqueKeysWithValues: cfg.buildEnvironment(supportedFlags: m4Flags))
        #expect(m4EnvDefault["WINMAC_KEYMAP"] == "xbox")
        #expect(m4EnvDefault["WINMAC_PROMPTS"] == "playstation")
        #expect(m4EnvDefault["WINMAC_METALFX_FG_HITCH_SKIP"] == nil)
        #expect(m4EnvDefault["WINMAC_METAL_TEX_HEAP_CACHE"] == nil)
        #expect(m4EnvDefault["WINMAC_WAIT_FOR_CULL"] == nil)

        cfg.upstreamFGHitchSkip = true
        cfg.upstreamTexHeapCache = true
        cfg.fixBlinkingTrees = true
        let m4EnvAB = Dictionary(uniqueKeysWithValues: cfg.buildEnvironment(supportedFlags: m4Flags))
        #expect(m4EnvAB["WINMAC_METALFX_FG_HITCH_SKIP"] == "1")
        #expect(m4EnvAB["WINMAC_METAL_TEX_HEAP_CACHE"] == "1")
        #expect(m4EnvAB["WINMAC_WAIT_FOR_CULL"] == "1")
    }

    @Test("December holiday snowfall gating disables on Off, non-holiday, Reduce Motion, and Low Power Mode")
    func snowfallGating() {
        #expect(SnowfallMode.isActive(mode: .subtle, theme: .holiday, reduceMotion: false, lowPowerMode: false) == true)
        #expect(SnowfallMode.isActive(mode: .off, theme: .holiday, reduceMotion: false, lowPowerMode: false) == false)
        #expect(SnowfallMode.isActive(mode: .subtle, theme: .none, reduceMotion: false, lowPowerMode: false) == false)
        #expect(SnowfallMode.isActive(mode: .subtle, theme: .holiday, reduceMotion: true, lowPowerMode: false) == false)
        #expect(SnowfallMode.isActive(mode: .subtle, theme: .holiday, reduceMotion: false, lowPowerMode: true) == false)
    }

    @Test("SetupStateStore persists HasCompletedSetup.v1 across launches")
    func setupStatePersistence() {
        let suiteName = "M4ViceTests.Setup.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        #expect(SetupStateStore.hasCompleted(in: defaults) == false)
        #expect(SetupStateStore.shouldAutoOpenOnLaunch(in: defaults) == true)

        SetupStateStore.markCompleted(in: defaults)
        #expect(SetupStateStore.hasCompleted(in: defaults) == true)
        #expect(SetupStateStore.shouldAutoOpenOnLaunch(in: defaults) == false)
    }

    @Test("Exactly 4 official presets exist with no FG-Off variants and preserve governor/drain invariants")
    func fourOfficialPresetsInvariants() {
        var m4Flags = DiscoveredCapabilities.verifiedFlagNames
        m4Flags.insert("WINMAC_METAL_GOVERNOR")
        m4Flags.insert("WINMAC_WAIT_FOR_CULL")
        m4Flags.insert("WINMAC_METAL_SINGLE_CLAMP")

        #expect(PresetID.officialPresets.count == 4)
        #expect(PresetID.officialPresets.map(\.title) == [
            "Balanced (936p)",
            "Balanced Performance",
            "Detailed",
            "Full Performance"
        ])
        #expect(!PresetID.allCases.contains { $0.title.localizedCaseInsensitiveContains("FG-Off") })

        #expect(PresetID.balanced936p.isVerifiedReceipt == true)
        #expect(PresetID.balancedPerformance.isVerifiedReceipt == true)
        #expect(PresetID.detailed.isVerifiedReceipt == false)
        #expect(PresetID.fullPerformance.isVerifiedReceipt == false)

        for id in PresetID.officialPresets {
            let env = Dictionary(uniqueKeysWithValues: LaunchConfig.preset(id).buildEnvironment(supportedFlags: m4Flags))
            #expect(env["WINMAC_METAL_GOVERNOR"] == "0")
            #expect(env["WINMAC_WAIT_FOR_CULL"] == "0")
            #expect(env["WINMAC_DRAIN_BEFORE"] == nil)
            #expect(env["WINMAC_FRAME_RATE"] == nil) // No invented 57 FPS cap
            #expect(env["WINMAC_KEYMAP"] == "xbox")
        }

        let b936 = Dictionary(uniqueKeysWithValues: LaunchConfig.preset(.balanced936p).buildEnvironment(supportedFlags: m4Flags))
        #expect(b936["WINMAC_OUTPUT"] == "1664x936")
        #expect(b936["WINMAC_METAL_PRESENT_FILTER"] == "linear")

        let bPerf = Dictionary(uniqueKeysWithValues: LaunchConfig.preset(.balancedPerformance).buildEnvironment(supportedFlags: m4Flags))
        #expect(bPerf["WINMAC_OUTPUT"] == "1280x720")
        #expect(bPerf["WINMAC_METAL_PRESENT_FILTER"] == "metalfx")

        #expect(BenchScorer.inferPresetTitle(fromLogFileName: "20261223-step1-cull0.log") == PresetID.balanced936p.title)
        #expect(BenchScorer.inferPresetTitle(fromLogFileName: "20261223-190000-safe-57fps-16gb.log") == PresetID.balancedPerformance.title)
    }

    @Test("For This Mac hardware detection falls back safely on unrecognized Macs")
    func forThisMacDetectionAndFallback() {
        let m4 = MacHardwareDetector.recommend(chipBrand: "Apple M4", memoryGB: 16)
        #expect(m4.recommendedPreset == .smoothCrisp)
        #expect(m4.fallbackPreset == .calmTrees)
        #expect(m4.tierLabel == "Verified on M4 16 GB")
        #expect(m4.badgeText == "Apple M4 · 16 GB")
        #expect(m4.isFallback == false)

        let lowMem = MacHardwareDetector.recommend(chipBrand: "Apple M2", memoryGB: 8)
        #expect(lowMem.recommendedPreset == .forThisMac)
        #expect(lowMem.tierLabel == "8 GB Safe Fallback")
        #expect(lowMem.isFallback == false)

        let unknown = MacHardwareDetector.recommend(chipBrand: "Unknown CPU", memoryGB: 0)
        #expect(unknown.recommendedPreset == .balancedPerformance)
        #expect(unknown.isFallback == true)
    }

    @Test("SeasonalTheme defaults to holiday in December, supports overrides, and OnboardingChecklist gates launch")
    func seasonalThemeAndOnboarding() {
        #expect(M4VicePalette.midnightTeal.hex == "#0B1D24")
        #expect(M4VicePalette.coastalSlate.hex == "#132E38")
        #expect(M4VicePalette.sunsetCoral.hex == "#E06D53")
        #expect(M4VicePalette.warmCharcoal.hex == "#161A1D")
        #expect(M4VicePalette.offWhite.hex == "#E6EAEB")
        #expect(M4VicePalette.pineSpruce.hex == "#1E3F35")
        #expect(M4VicePalette.mutedCranberry.hex == "#B84A4A")
        #expect(M4VicePalette.warmCandlelight.hex == "#E5C07B")

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let dec = cal.date(from: DateComponents(year: 2026, month: 12, day: 23))!
        let jun = cal.date(from: DateComponents(year: 2026, month: 6, day: 15))!

        #expect(SeasonalTheme.defaultForDate(dec, calendar: cal) == .holiday)
        #expect(SeasonalTheme.defaultForDate(jun, calendar: cal) == .none)
        #expect(SeasonalThemePreference.auto.resolved(date: dec, calendar: cal) == .holiday)
        #expect(SeasonalThemePreference.autumn.resolved(date: dec, calendar: cal) == .autumn)
        #expect(SeasonalTheme.holiday.borderToken == M4VicePalette.pineSpruce)
        #expect(SeasonalTheme.holiday.accentToken == M4VicePalette.warmCandlelight)
        #expect(SeasonalTheme.holiday.secondaryAccentToken == M4VicePalette.mutedCranberry)

        #expect(OnboardingChecklist(backendConfigured: true, executableConfigured: true, backupFolderReady: true).isReadyToLaunch == true)
        #expect(OnboardingChecklist(backendConfigured: false, executableConfigured: true, backupFolderReady: true).isReadyToLaunch == false)

        #expect(PathDisplayFormatter.displayPath("/Users/demo/WinMac-M4", homeDirectory: "/Users/demo") == "~/WinMac-M4")
        #expect(PathDisplayFormatter.displayPath("", homeDirectory: "/Users/demo") == "Not configured")
    }

    @Test("Official presets Balanced (936p) and Balanced Performance emit exact flags without DRAIN_BEFORE")
    func officialPresetsKeeperAndSafe57() {
        var m4Flags = DiscoveredCapabilities.verifiedFlagNames
        m4Flags.insert("WINMAC_METAL_GOVERNOR")
        m4Flags.insert("WINMAC_WAIT_FOR_CULL")
        m4Flags.insert("WINMAC_METAL_SINGLE_CLAMP")
        m4Flags.insert("WINMAC_DEPTH_OF_FIELD")
        m4Flags.insert("WINMAC_HEAT_HAZE")

        let keeper = LaunchConfig.preset(.balanced936p)
        let kEnv = Dictionary(uniqueKeysWithValues: keeper.buildEnvironment(supportedFlags: m4Flags))
        #expect(kEnv["WINMAC_SET"] == "16gb")
        #expect(kEnv["WINMAC_METAL_GOVERNOR"] == "0")
        #expect(kEnv["WINMAC_OUTPUT"] == "1664x936")
        #expect(kEnv["WINMAC_DRAW_SCALE"] == "0.60")
        #expect(kEnv["WINMAC_CROWD_DENSITY"] == "0.40")
        #expect(kEnv["WINMAC_TRAFFIC_DENSITY"] == "0.40")
        #expect(kEnv["WINMAC_METAL_RETINA"] == "0")
        #expect(kEnv["WINMAC_FIDELITYFX_METALFX"] == "temporal")
        #expect(kEnv["WINMAC_METALFX_FG"] == "1")
        #expect(kEnv["WINMAC_METALFX_FG_CLEAN"] == "1")
        #expect(kEnv["WINMAC_METAL_PRESENT_FILTER"] == "linear")
        #expect(kEnv["WINMAC_WAIT_FOR_CULL"] == "0")
        #expect(kEnv["WINMAC_METAL_SINGLE_CLAMP"] == "1")
        #expect(kEnv["WINMAC_KEYMAP"] == "xbox")
        #expect(kEnv["WINMAC_DRAIN_BEFORE"] == nil)

        let safe = LaunchConfig.preset(.balancedPerformance)
        let sEnv = Dictionary(uniqueKeysWithValues: safe.buildEnvironment(supportedFlags: m4Flags))
        #expect(sEnv["WINMAC_SET"] == "16gb")
        #expect(sEnv["WINMAC_METAL_GOVERNOR"] == "0")
        #expect(sEnv["WINMAC_OUTPUT"] == "1280x720")
        #expect(sEnv["WINMAC_METAL_PRESENT_FILTER"] == "metalfx")
        #expect(sEnv["WINMAC_WAIT_FOR_CULL"] == "0")
        #expect(sEnv["WINMAC_METAL_SINGLE_CLAMP"] == "1")
        #expect(sEnv["WINMAC_KEYMAP"] == "xbox")
        #expect(sEnv["WINMAC_FRAME_RATE"] == nil) // No hard-coded 57 FPS cap
        #expect(sEnv["WINMAC_DRAIN_BEFORE"] == nil)

        #expect(BenchScorer.inferPresetTitle(fromLogFileName: "20261223-step1-cull0.log") == PresetID.balanced936p.title)
        #expect(BenchScorer.inferPresetTitle(fromLogFileName: "20261223-190000-safe-57fps-16gb.log") == PresetID.balancedPerformance.title)
    }

    @Test("Reversible DoF + Heat Haze toggle emits =0 only when ON and supported")
    func dofAndHeatHazeToggle() {
        var m4Flags = DiscoveredCapabilities.verifiedFlagNames
        m4Flags.insert("WINMAC_METAL_GOVERNOR")
        m4Flags.insert("WINMAC_DEPTH_OF_FIELD")
        m4Flags.insert("WINMAC_HEAT_HAZE")

        var cfg = LaunchConfig.preset(.aliveFast)
        let offEnv = Dictionary(uniqueKeysWithValues: cfg.buildEnvironment(supportedFlags: m4Flags))
        #expect(offEnv["WINMAC_DEPTH_OF_FIELD"] == nil)
        #expect(offEnv["WINMAC_HEAT_HAZE"] == nil)

        cfg.disableDoFAndHeatHaze = true
        let onEnv = Dictionary(uniqueKeysWithValues: cfg.buildEnvironment(supportedFlags: m4Flags))
        #expect(onEnv["WINMAC_DEPTH_OF_FIELD"] == "0")
        #expect(onEnv["WINMAC_HEAT_HAZE"] == "0")
        #expect(onEnv["WINMAC_METAL_GOVERNOR"] == "0")
        #expect(onEnv["WINMAC_DRAIN_BEFORE"] == nil)
        #expect(onEnv["WINMAC_KEYMAP"] == "xbox")
        #expect(cfg.validationWarnings(supportedFlags: m4Flags).contains { $0.contains("depth_of_field") })

        // Stripped on c5e5aa9
        let forkEnv = Dictionary(uniqueKeysWithValues: cfg.buildEnvironment(supportedFlags: DiscoveredCapabilities.verifiedFlagNames))
        #expect(forkEnv["WINMAC_DEPTH_OF_FIELD"] == nil)
        #expect(forkEnv["WINMAC_HEAT_HAZE"] == nil)
    }

    @Test("Smooth Crisp switches only present_filter to metalfx while preserving A/B flags and baseline guards")
    func smoothCrispPreset() {
        var m4Flags = DiscoveredCapabilities.verifiedFlagNames
        m4Flags.insert("WINMAC_METAL_GOVERNOR")
        m4Flags.insert("WINMAC_METALFX_FG_HITCH_SKIP")
        m4Flags.insert("WINMAC_METAL_TEX_HEAP_CACHE")
        m4Flags.insert("WINMAC_WAIT_FOR_CULL")

        var current = LaunchConfig.preset(.aliveFast)
        current.upstreamFGHitchSkip = true
        current.upstreamTexHeapCache = true

        let crisp = LaunchConfig.preset(.smoothCrisp, base: current)
        let env = Dictionary(uniqueKeysWithValues: crisp.buildEnvironment(supportedFlags: m4Flags))
        #expect(env["WINMAC_OUTPUT"] == "1280x720")
        #expect(env["WINMAC_METAL_RETINA"] == "0")
        #expect(env["WINMAC_METAL_PRESENT_FILTER"] == "metalfx")
        #expect(env["WINMAC_KEYMAP"] == nil) // auto -> play-main-mac.sh selects pc + WINMAC_ONE_PAD=1
        #expect(env["WINMAC_METAL_GOVERNOR"] == "0")
        #expect(env["WINMAC_DRAIN_BEFORE"] == nil)
        #expect(env["WINMAC_METALFX_FG_HITCH_SKIP"] == "1")
        #expect(env["WINMAC_METAL_TEX_HEAP_CACHE"] == "1")
        #expect(crisp.expectedSettingsIni().presentFilter == "metalfx")
        #expect(BenchScorer.inferPresetTitle(fromLogFileName: "20261223-180500-smooth-crisp-720p-metalfx.log") == PresetID.smoothCrisp.title)
    }

    @Test("Governor guard emits WINMAC_METAL_GOVERNOR=0, AB presets isolate exactly one flag, and RunReceipt formats cleanly")
    func governorGuardABPresetsAndReceipt() {
        var m4Flags = DiscoveredCapabilities.verifiedFlagNames
        m4Flags.insert("WINMAC_METAL_GOVERNOR")
        m4Flags.insert("WINMAC_METALFX_FG_HITCH_SKIP")
        m4Flags.insert("WINMAC_METAL_TEX_HEAP_CACHE")
        m4Flags.insert("WINMAC_WAIT_FOR_CULL")
        m4Flags.insert("WINMAC_WIRE_OVERLAY")

        let baseline = LaunchConfig.preset(.aliveFast)
        let baseEnv = Dictionary(uniqueKeysWithValues: baseline.buildEnvironment(supportedFlags: m4Flags))
        #expect(baseEnv["WINMAC_SET"] == "16gb")
        #expect(baseEnv["WINMAC_METAL_GOVERNOR"] == "0")
        #expect(baseEnv["WINMAC_OUTPUT"] == "1280x720")
        #expect(baseEnv["WINMAC_METAL_RETINA"] == "0")
        #expect(baseEnv["WINMAC_METAL_PRESENT_FILTER"] == "linear")
        #expect(baseEnv["WINMAC_KEYMAP"] == "xbox")
        #expect(baseEnv["WINMAC_DRAIN_BEFORE"] == nil)
        #expect(baseEnv["WINMAC_METALFX_FG_HITCH_SKIP"] == nil)
        #expect(baseEnv["WINMAC_METAL_TEX_HEAP_CACHE"] == nil)
        #expect(baseEnv["WINMAC_WAIT_FOR_CULL"] == nil)

        let ab1 = LaunchConfig.preset(.ab1FGHitchSkip)
        let ab2 = LaunchConfig.preset(.ab2TexHeapCache)
        let ab3 = LaunchConfig.preset(.ab3WaitForCull)

        #expect(RunReceiptManager.envDiff(current: ab1, supportedFlags: m4Flags) == ["WINMAC_METALFX_FG_HITCH_SKIP: <unset> → 1"])
        #expect(RunReceiptManager.envDiff(current: ab2, supportedFlags: m4Flags) == ["WINMAC_METAL_TEX_HEAP_CACHE: <unset> → 1"])
        #expect(RunReceiptManager.envDiff(current: ab3, supportedFlags: m4Flags) == ["WINMAC_WAIT_FOR_CULL: <unset> → 1"])

        #expect(BenchScorer.inferPresetTitle(fromLogFileName: "20261223-180000-baseline-720p.log") == PresetID.aliveFast.title)
        #expect(BenchScorer.inferPresetTitle(fromLogFileName: "20261223-180100-ab1-fg-hitch-skip.log") == PresetID.ab1FGHitchSkip.title)
        #expect(BenchScorer.inferPresetTitle(fromLogFileName: "20261223-180200-ab2-tex-heap-cache.log") == PresetID.ab2TexHeapCache.title)
        #expect(BenchScorer.inferPresetTitle(fromLogFileName: "20261223-180300-ab3-wait-for-cull.log") == PresetID.ab3WaitForCull.title)

        let receipt = RunReceipt(
            profileName: ab1.preset.title,
            backendName: "WinMac-M4",
            commit: "54821e1",
            logFileName: "20261223-180100-ab1-fg-hitch-skip.log",
            envDiffVsBaseline: RunReceiptManager.envDiff(current: ab1, supportedFlags: m4Flags),
            startRAMGB: 6.2,
            endRAMGB: 11.4,
            shaderDoneTimestamp: "2026-12-23T12:35:00Z",
            userNotes: "Standing at beach",
            receiptFileName: "test-receipt.md"
        )
        let md = RunReceiptManager.formatMarkdown(receipt)
        #expect(md.contains("AB-1: FG Hitch Skip"))
        #expect(md.contains("WINMAC_METALFX_FG_HITCH_SKIP: <unset> → 1"))
        #expect(md.contains("6.2 GB"))
        #expect(md.contains("11.4 GB"))
        #expect(md.contains("2026-12-23T12:35:00Z"))
        #expect(md.contains("Standing at beach"))
    }

    @Test("Experimental flags stay locked unless allowExperimentalFlags is true")
    func experimentalGateLocked() {
        var cfg = LaunchConfig.preset(.custom)
        cfg.consoleProfile = .seriesX
        cfg.raysMode = .compute
        cfg.skipProbeResolve = true
        cfg.allowExperimentalFlags = false

        let lockedEnv = Dictionary(uniqueKeysWithValues: cfg.buildEnvironment())
        #expect(lockedEnv["WINMAC_CONSOLE"] == "series-s")
        #expect(lockedEnv["RAYS"] == "0")

        cfg.allowExperimentalFlags = true
        let unlockedEnv = Dictionary(uniqueKeysWithValues: cfg.buildEnvironment())
        #expect(unlockedEnv["WINMAC_CONSOLE"] == "series-x")
        #expect(unlockedEnv["RAYS"] == "compute")
        // WINMAC_SKIP_PROBE_RESOLVE must be omitted when RAYS != 0
        #expect(unlockedEnv["WINMAC_SKIP_PROBE_RESOLVE"] == nil)
    }

    @Test("settings.ini atomic write creates backup, preserves comments, and refuses when running")
    func settingsIniAtomicWriteAndBackup() throws {
        let fm = FileManager.default
        let tempDir = fm.temporaryDirectory.appendingPathComponent("m4vice-ini-test-\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: tempDir) }

        let iniURL = tempDir.appendingPathComponent("settings.ini")
        let initial = """
        ; Keep this comment!
        [picture]
        upscaler = default
        frame_generation = default
        frame_generation_cleanup = on
        present_filter = metalfx
        frame_counter = default

        [controls]
        mouse_speed = 1.25x
        """
        try initial.write(to: iniURL, atomically: true, encoding: .utf8)

        let cfg = LaunchConfig.preset(.maxSmooth)
        let oldValues = try SettingsIniManager.read(from: iniURL.path)
        let newValues = cfg.expectedSettingsIni(preservingMouseSpeed: oldValues.mouseSpeed)

        // Preserves existing mouse_speed when preset uses default
        #expect(newValues.mouseSpeed == "1.25x")
        #expect(newValues.presentFilter == "linear")

        // Must refuse while game is running
        #expect(throws: SettingsIniError.self) {
            try SettingsIniManager.writeAtomically(values: newValues, to: iniURL.path, isGameRunning: true)
        }

        // Write when stopped
        let backupURL = try SettingsIniManager.writeAtomically(values: newValues, to: iniURL.path, isGameRunning: false)
        #expect(backupURL != nil)
        #expect(fm.fileExists(atPath: backupURL!.path))

        let written = try String(contentsOf: iniURL, encoding: .utf8)
        #expect(written.contains("; Keep this comment!"))
        let reparsed = SettingsIniManager.parse(text: written)
        #expect(reparsed.upscaler == "temporal")
        #expect(reparsed.frameGeneration == "on")
        #expect(reparsed.frameGenerationCleanup == "on")
        #expect(reparsed.presentFilter == "linear")
        #expect(reparsed.frameCounter == "on")
        #expect(reparsed.mouseSpeed == "1.25x")
    }

    @Test("BetterDisplay mode list parsing identifies mode 61 native and 16:9 HiDPI ProMotion modes")
    func betterDisplayParsing() {
        let sample = """
        60 - 1512x982 ProMotion 10bpc
        61 - 1512x982 HiDPI ProMotion 10bpc Default Native
        68 - 1600x900 HiDPI ProMotion 10bpc
        71 - 1600x900 HiDPI 60Hz 10bpc
        84 - 1920x1080 ProMotion 10bpc
        85 - 1920x1080 HiDPI ProMotion 10bpc Current
        144 - 800x450 HiDPI ProMotion 10bpc Unsafe
        """
        let modes = DisplayController.parseModeList(sample)
        #expect(modes.count == 7)

        let native = DisplayController.nativeMode(from: modes)
        #expect(native?.number == 61)
        #expect(native?.isDefaultNative == true)
        #expect(native?.isHiDPI == true)

        let current = modes.first(where: { $0.isCurrent })
        #expect(current?.number == 85)

        let rec = DisplayController.recommendedSixteenByNineModes(from: modes)
        #expect(rec.first?.number == 68)
        #expect(rec.contains { $0.number == 85 })
        #expect(!rec.contains { $0.number == 144 }) // Unsafe excluded
    }

    @Test("Live log parser handles FPS_SAMPLE, SHADER_SAMPLE, metal frame summary, and hitches")
    func logParsingAndBenchMath() {
        let mockLog = """
        SHADER_SAMPLE t=10.100000 queue=42 built=120
        FPS_SAMPLE t=11.100000 duration=1.000000 real=22 generated=22 queue=10 built=152 max_ms=54.20
        \u{1B}[2m2026-12-23T09:00:00Z\u{1B}[0m INFO winmac_gpu: frame=100 fps=20.00 frame_ms=50.0 gpu_ms=42.1 hitches=1 metal frame summary
        \u{1B}[2m2026-12-23T09:00:05Z\u{1B}[0m INFO winmac_gpu: frame=220 fps=24.00 frame_ms=41.7 gpu_ms=36.0 hitches=0 metal frame summary
        \u{1B}[2m2026-12-23T09:00:10Z\u{1B}[0m INFO winmac_gpu: frame=330 fps=22.00 frame_ms=45.5 gpu_ms=39.5 hitches=0 metal frame summary
        INFO winmac_gpu: frame=331 ms=145 metal hitch: a frame longer than WINMAC_METAL_HITCH_MS
        """

        var metrics = LiveMetrics()
        for line in mockLog.split(whereSeparator: \.isNewline) {
            LogLineParser.ingest(line: String(line), into: &metrics, frameGenerationEnabled: true)
        }

        #expect(metrics.realFPS == 22.0)
        #expect(metrics.generatedFPS == 22.0)
        #expect(metrics.estimatedShownFPS == 44.0)
        #expect(metrics.shadersLeft == 10)
        #expect(metrics.shadersBuilt == 152)
        #expect(metrics.maxFrameMS == 54.20)
        #expect(metrics.hitchCount == 1)
        #expect(metrics.frameSummarySamples.count == 3)

        let swiftScore = BenchScorer.score(samples: metrics.frameSummarySamples)!
        #expect(swiftScore.sampleCount == 3)
        #expect(swiftScore.minFPS == 20.0)
        #expect(swiftScore.medianFPS == 22.0)
        #expect(abs(swiftScore.meanFPS - 22.0) < 0.001)
    }

    @Test("For This Mac <=8 GB, M1 Air, translated, and unknown fallbacks report limited memory headroom and allow manual override")
    func hardwareFallbackAndManualOverride() {
        let m4 = MacHardwareDetector.recommend(chipBrand: "Apple M4", memoryGB: 16, physicalCores: 10, logicalCores: 10)
        #expect(m4.recommendedPreset == .smoothCrisp)
        #expect(m4.fallbackPreset == .calmTrees)
        #expect(m4.hasLimitedMemoryHeadroom == false)

        let air8 = MacHardwareDetector.recommend(chipBrand: "Apple M1", memoryGB: 8, cpuFamily: 0x1B58_8BB3, physicalCores: 8, logicalCores: 8)
        #expect(air8.recommendedPreset == .forThisMac)
        #expect(air8.fallbackPreset == .calmTrees)
        #expect(air8.hasLimitedMemoryHeadroom == true)
        #expect(air8.reason.lowercased().contains("limited memory headroom"))

        let translated = MacHardwareDetector.recommend(chipBrand: "Apple M4", memoryGB: 16, isTranslated: true)
        #expect(translated.isTranslated == true)
        #expect(translated.isFallback == true)
        #expect(translated.hasLimitedMemoryHeadroom == true)
        #expect(translated.recommendedPreset == .fullPerformance)

        let unknown = MacHardwareDetector.recommend(chipBrand: "Intel Core i9", memoryGB: 16)
        #expect(unknown.isFallback == true)
        #expect(unknown.hasLimitedMemoryHeadroom == true)
        #expect(unknown.recommendedPreset == .balancedPerformance)
        #expect(unknown.reason.lowercased().contains("limited memory headroom"))

        // Manual override works regardless of recommended preset
        var cfg = LaunchConfig.preset(air8.recommendedPreset)
        cfg = LaunchConfig.preset(.balanced936p)
        #expect(cfg.preset == .balanced936p)
        #expect(cfg.outputResolution == "1664x936")
    }

    @Test("Swap badge threshold states evaluate deterministically across swap and thermal levels")
    func swapBadgeThresholds() {
        #expect(SwapBadgeLevel.evaluate(swapUsedGB: 0.0, thermalState: "Nominal") == .normal)
        #expect(SwapBadgeLevel.evaluate(swapUsedGB: 3.99, thermalState: "Fair") == .normal)
        #expect(SwapBadgeLevel.evaluate(swapUsedGB: 4.0, thermalState: "Nominal") == .elevated)
        #expect(SwapBadgeLevel.evaluate(swapUsedGB: 7.5, thermalState: "Nominal") == .elevated)
        #expect(SwapBadgeLevel.evaluate(swapUsedGB: 7.51, thermalState: "Nominal") == .warning)
        #expect(SwapBadgeLevel.evaluate(swapUsedGB: 0.2, thermalState: "Serious") == .warning)
        #expect(SwapBadgeLevel.evaluate(swapUsedGB: 0.0, thermalState: "Critical") == .warning)
    }

    @Test("Public path redaction replaces current home with ~ and strips foreign /Users/<name> prefixes")
    func publicPathRedaction() {
        #expect(PathDisplayFormatter.displayPath("", homeDirectory: "/Users/demo") == "Not configured")
        #expect(PathDisplayFormatter.displayPath("/Users/demo", homeDirectory: "/Users/demo") == "~")
        #expect(PathDisplayFormatter.displayPath("/Users/demo/Library/Application Support/WinMac/Saves", homeDirectory: "/Users/demo") == "~/Library/Application Support/WinMac/Saves")

        let foreign = PathDisplayFormatter.displayPath("/Users/alice/Documents/Saves", homeDirectory: "/Users/demo")
        #expect(foreign == "<home>/Documents/Saves")
        #expect(!foreign.contains("/Users/"))
        #expect(!foreign.contains("alice"))

        #expect(PathDisplayFormatter.displayPath("/Users/bob", homeDirectory: "/Users/demo") == "<home>")
        #expect(PathDisplayFormatter.displayPath("/Applications/BetterDisplay.app", homeDirectory: "/Users/demo") == "/Applications/BetterDisplay.app")
    }

    @Test("UpdateCheckerService parses semantic versions with leading v and throttles automatic checks to 24h")
    func updateCheckerSemverAndThrottle() {
        #expect(UpdateCheckerService.isNewer(remoteTag: "v1.1.0", thanCurrent: "1.0.0") == true)
        #expect(UpdateCheckerService.isNewer(remoteTag: "1.0.1", thanCurrent: "1.0.0") == true)
        #expect(UpdateCheckerService.isNewer(remoteTag: "v1.0.0", thanCurrent: "1.0.0") == false)
        #expect(UpdateCheckerService.isNewer(remoteTag: "0.9.9", thanCurrent: "1.0.0") == false)
        #expect(UpdateCheckerService.isNewer(remoteTag: "v2.0.0-beta.1", thanCurrent: "1.9.5") == true)

        let suiteName = "M4ViceTests.Updates.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let now = Date()
        #expect(UpdateCheckerService.shouldPerformAutomaticCheck(defaults: defaults, now: now) == true)
        defaults.set(now, forKey: UpdateCheckerService.lastCheckedDefaultsKey)
        #expect(UpdateCheckerService.shouldPerformAutomaticCheck(defaults: defaults, now: now.addingTimeInterval(3600)) == false)
        #expect(UpdateCheckerService.shouldPerformAutomaticCheck(defaults: defaults, now: now.addingTimeInterval(86_401)) == true)
    }

    @Test("CrashDiagnosticsExporter redacts /Users/<name>/ paths and caps relevant logs at 150 lines")
    func crashDiagnosticsExporterPrivacyAndCap() {
        let entries = (1...200).map { idx in
            LogEntry(
                rawText: "ERR \(idx): failed loading /Users/alice/Downloads/GTA6/file\(idx).bin",
                category: .error
            )
        }
        let input = CrashDiagnosticsInput(
            appVersion: "1.0.0",
            backendName: "WinMac-M4",
            commitHash: "54821e1",
            macHardwareBadge: "Apple M4 · 16 GB",
            macOSVersion: "Version 27.3.1",
            presetTitle: "Balanced (936p)",
            resolutionSummary: "1664x936",
            drawScale: 0.60,
            upscalerLabel: "MetalFX Temporal",
            frameGenerationEnabled: true,
            envVars: [("WINMAC_GAME_EXE", "/Users/alice/Downloads/GTA6/game.exe")],
            realFPS: 19.0,
            estimatedShownFPS: 38.0,
            hitchCount: 3,
            errorCount: 200,
            logEntries: entries
        )

        let report = CrashDiagnosticsExporter.generateReport(input, homeDirectory: "/Users/alice")
        #expect(report.contains("# M4Vice Crash Diagnostics Report"))
        #expect(report.contains("WinMac-M4"))
        #expect(report.contains("54821e1"))
        #expect(report.contains("~/Downloads/GTA6/game.exe"))
        #expect(!report.contains("/Users/alice/"))
        #expect(report.contains("last 150 of max 150"))
        #expect(!report.contains("ERR 50:"))
        #expect(report.contains("ERR 51:"))
        #expect(report.contains("ERR 200:"))
    }

    @Test("PresetHealthCheckService detects missing exe/backend, drain warning, and writable backup dir")
    func presetHealthCheckValidation() throws {
        let fm = FileManager.default
        let tempDir = fm.temporaryDirectory.appendingPathComponent("m4vice-health-\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: tempDir) }

        var cfg = LaunchConfig.preset(.balanced936p)
        cfg.gameExePath = tempDir.appendingPathComponent("missing.exe").path
        cfg.winMacRepoPath = tempDir.appendingPathComponent("missing-backend").path
        cfg.fixBlinkingTrees = true

        let backupDir = tempDir.appendingPathComponent("backups", isDirectory: true)
        let report = PresetHealthCheckService.runSync(
            config: cfg,
            supportedFlags: DiscoveredCapabilities.verifiedFlagNames,
            backupFolderURL: backupDir,
            homeDirectory: tempDir.path
        )

        #expect(report.hasFailures == true)
        #expect(report.items.first(where: { $0.id == "game-exe" })?.status == .fail)
        #expect(report.items.first(where: { $0.id == "game-exe" })?.fixSuggestion != nil)
        #expect(report.items.first(where: { $0.id == "backend" })?.status == .fail)
        #expect(report.items.first(where: { $0.id == "guardrails" })?.status == .warning)
        #expect(report.items.first(where: { $0.id == "backups" })?.status == .pass)
    }

    @Test("Legacy v6 JSON migration preserves repo, saves, settingsIni, preset, and presentFilter when new keys are absent")
    func legacyV6ConfigMigrationPreservesFields() throws {
        let fixture = """
        {
          "preset": "custom",
          "winMacRepoPath": "/Users/ss/WinMac-M4",
          "savesPath": "/Users/ss/Library/Application Support/WinMac/Saves/7952987A/saves",
          "settingsIniPath": "/Users/ss/Library/Application Support/WinMac/Saves/7952987A/settings.ini",
          "presentFilter": "metalfx",
          "outputResolution": "1664x936",
          "drawScale": 0.6,
          "crowdDensity": 0.4,
          "trafficDensity": 0.4
        }
        """
        let decoded = try JSONDecoder().decode(LaunchConfig.self, from: Data(fixture.utf8))
        #expect(decoded.preset == .custom)
        #expect(decoded.winMacRepoPath == "/Users/ss/WinMac-M4")
        #expect(decoded.savesPath == "/Users/ss/Library/Application Support/WinMac/Saves/7952987A/saves")
        #expect(decoded.settingsIniPath == "/Users/ss/Library/Application Support/WinMac/Saves/7952987A/settings.ini")
        #expect(decoded.presentFilter == .metalfx)
        #expect(decoded.disableDoFAndHeatHaze == false)
    }

    @Test("WinMac-M4 (54821e1) emits exact env vars for Smooth Crisp (cull=0) and Calm Trees (cull=1)")
    func winMacM4RecommendedPresetsEnv() {
        var m4Flags = DiscoveredCapabilities.verifiedFlagNames
        m4Flags.insert("WINMAC_METAL_GOVERNOR")
        m4Flags.insert("WINMAC_WAIT_FOR_CULL")
        m4Flags.insert("WINMAC_METAL_SINGLE_CLAMP")
        m4Flags.insert("WINMAC_METAL_TARGET_EVICT_ANY")
        m4Flags.insert("WINMAC_WIRE_OVERLAY")

        let smooth = LaunchConfig.preset(.smoothCrisp)
        let sEnv = Dictionary(uniqueKeysWithValues: smooth.buildEnvironment(supportedFlags: m4Flags))
        #expect(sEnv["WINMAC_SET"] == "16gb")
        #expect(sEnv["WINMAC_METAL_GOVERNOR"] == "0")
        #expect(sEnv["WINMAC_OUTPUT"] == "1280x720")
        #expect(sEnv["WINMAC_METAL_RETINA"] == "0")
        #expect(sEnv["WINMAC_METAL_PRESENT_FILTER"] == "metalfx")
        #expect(sEnv["WINMAC_DRAW_SCALE"] == "0.60")
        #expect(sEnv["WINMAC_CROWD_DENSITY"] == "0.40")
        #expect(sEnv["WINMAC_TRAFFIC_DENSITY"] == "0.40")
        #expect(sEnv["WINMAC_METAL_SINGLE_CLAMP"] == "1")
        #expect(sEnv["WINMAC_METAL_TARGET_EVICT_ANY"] == nil) // Default ON (1) omitted on upstream main
        #expect(sEnv["WINMAC_WAIT_FOR_CULL"] == "0")
        #expect(sEnv["WINMAC_DRAIN_BEFORE"] == nil)
        #expect(sEnv["WINMAC_KEYMAP"] == nil)
        #expect(sEnv["WINMAC_METAL_CACHE"] == nil)
        #expect(sEnv["PIXELRUSH_BINARY_ARCHIVE"] == nil)

        let calm = LaunchConfig.preset(.calmTrees)
        let cEnv = Dictionary(uniqueKeysWithValues: calm.buildEnvironment(supportedFlags: m4Flags))
        #expect(cEnv["WINMAC_SET"] == "16gb")
        #expect(cEnv["WINMAC_METAL_GOVERNOR"] == "0")
        #expect(cEnv["WINMAC_OUTPUT"] == "1280x720")
        #expect(cEnv["WINMAC_METAL_RETINA"] == "0")
        #expect(cEnv["WINMAC_METAL_PRESENT_FILTER"] == "metalfx")
        #expect(cEnv["WINMAC_DRAW_SCALE"] == "0.50")
        #expect(cEnv["WINMAC_CROWD_DENSITY"] == "0.30")
        #expect(cEnv["WINMAC_TRAFFIC_DENSITY"] == "0.30")
        #expect(cEnv["WINMAC_METAL_SINGLE_CLAMP"] == "1")
        #expect(cEnv["WINMAC_METAL_TARGET_EVICT_ANY"] == nil) // Default ON (1) omitted on upstream main
        #expect(cEnv["WINMAC_WAIT_FOR_CULL"] == "1")
        #expect(cEnv["WINMAC_DRAIN_BEFORE"] == nil)
        #expect(cEnv["WINMAC_KEYMAP"] == nil)
        #expect(BenchScorer.inferPresetTitle(fromLogFileName: "20261223-220000-calm-trees-720p.log") == PresetID.calmTrees.title)
    }

    @Test("PresetHealthCheckService warns on settings.ini present_filter conflict and legacy WinMac-16GB backend")
    func healthCheckSettingsIniAndLegacyBackendWarnings() {
        var cfg = LaunchConfig.preset(.smoothCrisp)
        cfg.winMacRepoPath = "/Users/demo/WinMac-16GB"
        cfg.presentFilter = .metalfx

        let conflictIni = SettingsIniValues(presentFilter: "linear")
        let conflictReport = PresetHealthCheckService.runSync(
            config: cfg,
            supportedFlags: DiscoveredCapabilities.verifiedFlagNames,
            homeDirectory: "/Users/demo",
            settingsIniValues: conflictIni,
            backendCommit: "c5e5aa9"
        )
        #expect(conflictReport.items.first(where: { $0.id == "settings-ini-override" })?.status == .warning)
        #expect(conflictReport.items.first(where: { $0.id == "backend-compat" })?.status == .warning)

        let cleanIni = SettingsIniValues(presentFilter: "default")
        var m4Flags = DiscoveredCapabilities.verifiedFlagNames
        m4Flags.insert("WINMAC_WAIT_FOR_CULL")
        cfg.winMacRepoPath = "/Users/demo/WinMac-M4"
        let cleanReport = PresetHealthCheckService.runSync(
            config: cfg,
            supportedFlags: m4Flags,
            homeDirectory: "/Users/demo",
            settingsIniValues: cleanIni,
            backendCommit: "54821e1"
        )
        #expect(cleanReport.items.first(where: { $0.id == "settings-ini-override" })?.status == .pass)
        #expect(cleanReport.items.first(where: { $0.id == "backend-compat" }) == nil)
    }

    @Test("Golden M4 50 FPS preset env vars stay locked verbatim (zero silent drift)")
    func goldenM4PresetEnvLocked() {
        var m4Flags = DiscoveredCapabilities.verifiedFlagNames
        m4Flags.insert("WINMAC_METAL_GOVERNOR")
        m4Flags.insert("WINMAC_WAIT_FOR_CULL")
        m4Flags.insert("WINMAC_METAL_SINGLE_CLAMP")
        m4Flags.insert("WINMAC_METAL_TARGET_EVICT_ANY")
        m4Flags.insert("WINMAC_WIRE_OVERLAY")

        let cfg = LaunchConfig.preset(.smoothCrisp)
        let env = Dictionary(uniqueKeysWithValues: cfg.buildEnvironment(supportedFlags: m4Flags))

        let expected: [String: String] = [
            "WINMAC_SET": "16gb",
            "WINMAC_METAL_GOVERNOR": "0",
            "WINMAC_OUTPUT": "1280x720",
            "WINMAC_DRAW_SCALE": "0.60",
            "WINMAC_CROWD_DENSITY": "0.40",
            "WINMAC_TRAFFIC_DENSITY": "0.40",
            "WINMAC_METAL_RETINA": "0",
            "WINMAC_FIDELITYFX_METALFX": "temporal",
            "WINMAC_METALFX_FG": "1",
            "WINMAC_METALFX_FG_CLEAN": "1",
            "WINMAC_METAL_PRESENT_FILTER": "metalfx",
            "WINMAC_METAL_FPS_OVERLAY": "1",
            "WINMAC_METAL_HUD_SCALE": "2",
            "WINMAC_METAL_HITCH_MS": "100",
            "WINMAC_WAIT_FOR_CULL": "0",
            "WINMAC_METAL_SINGLE_CLAMP": "1",
            "WINMAC_KEYS": "20:Enter,30:Enter,40:Enter",
            "PIXELRUSH_SHADER_STATUS": "1",
        ]
        for (k, v) in expected {
            #expect(env[k] == v, "Golden flag drifted: \(k) expected \(v), got \(env[k] ?? "<nil>")")
        }
        #expect(env["WINMAC_KEYMAP"] == nil) // auto -> play-main-mac.sh selects pc + WINMAC_ONE_PAD=1
        #expect(env["WINMAC_DRAIN_BEFORE"] == nil)
        #expect(env["WINMAC_METAL_CACHE"] == nil)
        #expect(env["PIXELRUSH_BINARY_ARCHIVE"] == nil)
        #expect(env["WINMAC_METAL_TARGET_EVICT_ANY"] == nil) // Default ON (1) on WinMac-M4
    }

    @Test("Preset display names, For This Mac RAM tiers, and legacy Codable decoding match spec")
    func forThisMacDisplayNamesAndAllRAMTiers() throws {
        #expect(PresetID.smoothCrisp.title == "For M4 Mac")
        #expect(PresetID.smoothCrisp.displayName == "For M4 Mac")
        #expect(PresetID.calmTrees.title == "M4 Mac Performance")
        #expect(PresetID.calmTrees.displayName == "M4 Mac Performance")
        #expect(PresetID.forThisMac.title == "For This Mac")
        #expect(PresetID.forThisMac.displayName == "For This Mac")
        // Dashboard Recommended row shows exactly the 2 M4 cards (For This Mac stays in Graphics & Presets banner)
        #expect(PresetID.m4RecommendedPresets == [.smoothCrisp, .calmTrees])

        // 8 GB safe fallback
        let p8 = MacHardwareDetector.recommend(chipBrand: "Apple M1", memoryGB: 8)
        let c8 = LaunchConfig.forThisMac(profile: p8)
        #expect(c8.outputResolution == "1280x720")
        #expect(c8.presentFilter == .metalfx)
        #expect(c8.drawScale == 0.50)
        #expect(c8.crowdDensity == 0.30)
        #expect(c8.trafficDensity == 0.30)
        #expect(c8.fixBlinkingTrees == false)
        #expect(c8.keymapLayout == .auto)

        // 16 GB M4 vs other 16 GB Apple Silicon
        let p16M4 = MacHardwareDetector.recommend(chipBrand: "Apple M4", memoryGB: 16)
        #expect(p16M4.tierLabel == "Verified on M4 16 GB")
        let c16 = LaunchConfig.forThisMac(profile: p16M4)
        #expect(c16.outputResolution == "1280x720")
        #expect(c16.drawScale == 0.60)
        #expect(c16.crowdDensity == 0.40)
        #expect(c16.trafficDensity == 0.40)
        #expect(c16.fixBlinkingTrees == false)
        #expect(c16.keymapLayout == .auto)

        let p16M3 = MacHardwareDetector.recommend(chipBrand: "Apple M3", memoryGB: 16)
        #expect(p16M3.tierLabel == "Auto-Tuned (16 GB)")

        // 24-32 GB tier
        let p24 = MacHardwareDetector.recommend(chipBrand: "Apple M4 Pro", memoryGB: 24)
        let c24 = LaunchConfig.forThisMac(profile: p24)
        #expect(c24.outputResolution == "1664x936")
        #expect(c24.presentFilter == .metalfx)
        #expect(c24.metalRetina == false)
        #expect(c24.drawScale == 0.60)
        #expect(c24.crowdDensity == 0.40)
        #expect(c24.trafficDensity == 0.40)
        #expect(c24.fixBlinkingTrees == false)
        #expect(c24.raysMode == .off)

        // 36 GB+ tier
        let p36 = MacHardwareDetector.recommend(chipBrand: "Apple M4 Max", memoryGB: 36)
        let c36 = LaunchConfig.forThisMac(profile: p36)
        #expect(c36.outputResolution == "1920x1080")
        #expect(c36.presentFilter == .metalfx)
        #expect(c36.metalRetina == false)
        #expect(c36.drawScale == 0.70)
        #expect(c36.crowdDensity == 0.50)
        #expect(c36.trafficDensity == 0.50)
        #expect(c36.fixBlinkingTrees == true)
        #expect(c36.raysMode == .off)

        // Codable backward compatibility for raw values
        let decSmooth = try JSONDecoder().decode(LaunchConfig.self, from: Data(#"{"preset":"smoothCrisp","winMacRepoPath":"/Users/ss/WinMac-M4"}"#.utf8))
        #expect(decSmooth.preset == .smoothCrisp)
        #expect(decSmooth.winMacRepoPath == "/Users/ss/WinMac-M4")
        let decCalm = try JSONDecoder().decode(LaunchConfig.self, from: Data(#"{"preset":"calmTrees","winMacRepoPath":"/Users/ss/WinMac-M4"}"#.utf8))
        #expect(decCalm.preset == .calmTrees)
        #expect(decCalm.winMacRepoPath == "/Users/ss/WinMac-M4")
    }

    @Test("WinMacDiscovery BSD-safe git grep discovers WinMac-M4 flags directly")
    func winMacDiscoveryFindsM4Flags() {
        let m4Path = DiscoveredCapabilities.defaultM4RepoPath
        guard FileManager.default.fileExists(atPath: m4Path + "/.git") else { return }
        let found = WinMacDiscovery.scanSupportedFlags(repoPath: m4Path)
        for required in [
            "WINMAC_OUTPUT",
            "WINMAC_WAIT_FOR_CULL",
            "WINMAC_METAL_SINGLE_CLAMP",
            "WINMAC_METAL_TARGET_EVICT_ANY",
            "WINMAC_METAL_GOVERNOR",
            "WINMAC_WIRE_OVERLAY",
        ] {
            #expect(found.contains(required), "WinMacDiscovery missed flag on WinMac-M4: \(required)")
        }
    }

    @Test("tools/macos/score-bench.sh ignores FPS_SAMPLE and SHADER_SAMPLE cleanly")
    func scoreBenchScriptIgnoresPixelRushSamples() throws {
        let scriptPath = DiscoveredCapabilities.winMacRepoPath + "/tools/macos/score-bench.sh"
        guard FileManager.default.isExecutableFile(atPath: scriptPath) else { return }

        let tempLog = FileManager.default.temporaryDirectory.appendingPathComponent("m4vice-bench-\(UUID().uuidString).log")
        defer { try? FileManager.default.removeItem(at: tempLog) }

        let content = """
        SHADER_SAMPLE t=1.000000 queue=5 built=100
        FPS_SAMPLE t=2.000000 duration=1.000000 real=99 generated=99 queue=0 built=105 max_ms=10.00
        INFO winmac_gpu: frame=100 fps=20.00 frame_ms=50.0 gpu_ms=42.1 metal frame summary
        INFO winmac_gpu: frame=200 fps=26.00 frame_ms=38.5 gpu_ms=33.0 metal frame summary
        INFO winmac_gpu: frame=300 fps=23.00 frame_ms=43.5 gpu_ms=37.0 metal frame summary
        """
        try content.write(to: tempLog, atomically: true, encoding: .utf8)

        let parsed = BenchScorer.runScoreBenchScript(repoPath: DiscoveredCapabilities.winMacRepoPath, logPath: tempLog.path)
        #expect(parsed != nil)
        #expect(parsed?.sampleCount == 3) // FPS_SAMPLE real=99 MUST be ignored!
        #expect(parsed?.minFPS == 20.0)
        #expect(parsed?.medianFPS == 23.0)
        #expect(abs((parsed?.meanFPS ?? 0) - 23.0) < 0.1)
    }
}
